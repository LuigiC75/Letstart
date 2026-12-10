#!/bin/bash
# Usage: ./check.sh <task-folder>
# Runs the checks we run first. All of them must pass before you submit.
set -u

task="${1:?Usage: ./check.sh <task-folder>}"
task="${task%/}"
[ -f "$task/task.toml" ] || { echo "No task.toml in $task"; exit 2; }
# The one Harbor version tasks are checked with locally and in grading.
harbor_version=0.25.0
command -v harbor >/dev/null || { echo "Harbor isn't installed. Run: uv tool install harbor==$harbor_version"; exit 2; }
found=$(harbor --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+[0-9A-Za-z.+-]*' | head -n 1)
if [ "$found" != "$harbor_version" ]; then
  echo "Tasks are checked with Harbor $harbor_version, and yours ($(command -v harbor)) is version ${found:-unknown}. Run: uv tool install harbor==$harbor_version"
  exit 2
fi
docker info >/dev/null 2>&1 || { echo "Docker isn't running."; exit 2; }
# Major versions of Docker and Docker Compose required locally and in grading.
docker_major=29
compose_major=5
IFS='|' read -r docker_engine docker_platform docker_kernel < <(
  docker version --format '{{.Server.Version}}|{{.Server.Platform.Name}}|{{.Server.KernelVersion}}' 2>/dev/null)
compose_version=$(docker compose version --short 2>/dev/null)
compose_version=${compose_version#v}
if [ "${docker_engine%%.*}" != "$docker_major" ]; then
  echo "Tasks are checked with Docker $docker_major, and yours is version ${docker_engine:-unknown}. Use a Docker Desktop that has Docker $docker_major, or install Docker Engine $docker_major."
  exit 2
fi
if [ "${compose_version%%.*}" != "$compose_major" ]; then
  echo "Tasks are checked with Docker Compose $compose_major, and yours is version ${compose_version:-unknown}. Use a Docker Desktop that has it, or install version $compose_major of the Compose plugin."
  exit 2
fi
echo "Checking with Harbor $harbor_version, Docker ${docker_engine:-(version unknown)} (${docker_platform:+$docker_platform, }kernel ${docker_kernel:-unknown}) and Docker Compose ${compose_version:-(version unknown)}."
# Only check kernel firewall support when task.toml restricts network access (no-network / allowlist).
if grep -qE '^[[:space:]]*network_mode[[:space:]]*=[[:space:]]*"(no-network|allowlist)"' "$task/task.toml"; then
  docker run --rm alpine:3.23.4@sha256:5b10f432ef3da1b8d4c7eb6c487f2f5a8f096bc91145e68878dd4a5019afde11 \
    sh -c "[ ! -f /proc/config.gz ] || zcat /proc/config.gz | grep -qE '^CONFIG_NFT_FIB_INET=[ym]'" >/dev/null 2>&1 \
    || { echo "Your Docker can't enforce network_mode = \"no-network\"/\"allowlist\". Update Docker and try again."; exit 2; }
fi

work=$(mktemp -d)
failed=0

# Runs one agent, optionally several times, and checks the score of every run.
expect() {
  local label="$1" path="$2" agent="$3" want="$4" runs="${5:-1}"
  harbor run -p "$path" -a "$agent" -k "$runs" -o "$work/jobs" --job-name "$label" -y > "$work/$label.log" 2>&1
  local scores shown matches every=""
  scores=$(find "$work/jobs/$label" -path '*/verifier/reward.txt' -exec sh -c 'tr -d "[:space:]" < "$1"; echo' _ {} \; 2>/dev/null)
  shown=$(printf '%s' "$scores" | tr '\n' ' ')
  matches=$(printf '%s\n' "$scores" | grep -cx "$want")
  [ "$runs" -gt 1 ] && every=" in all $runs runs"
  if [ -n "$(find "$work/jobs/$label" -name exception.txt 2>/dev/null)" ]; then
    echo "FAIL  $label crashed (log: $work/$label.log)"
    failed=1
  elif [ "$matches" = "$runs" ]; then
    echo "PASS  $label scored $want$every"
  else
    echo "FAIL  $label scored '${shown:-no score}', expected $want$every (log: $work/$label.log)"
    failed=1
  fi
}

if harbor lint "$task" > "$work/lint.log" 2>&1; then
  echo "PASS  lint"
else
  echo "FAIL  lint (see below)"
  cat "$work/lint.log"
  if grep -q "could not load this configuration" "$work/lint.log"; then
    echo "If docker-compose.yaml looks right, your Docker Compose may be too old. Update Docker and try again."
  fi
  failed=1
fi

# A model should fail because the task is hard, not because it ran out of time.
min_timeout=14400
timeout=$(awk '
  /^[[:space:]]*\[/ { in_agent = /^[[:space:]]*\[agent\][[:space:]]*(#.*)?$/ }
  in_agent && /^[[:space:]]*timeout_sec[[:space:]]*=/ { sub(/^[^=]*=/, ""); print $0 + 0; exit }
' "$task/task.toml")
if [ -z "$timeout" ]; then
  echo "FAIL  agent timeout isn't set. Set [agent] timeout_sec in task.toml to $min_timeout or more"
  failed=1
elif awk -v t="$timeout" -v min="$min_timeout" 'BEGIN { exit !(t + 0 >= min + 0) }'; then
  echo "PASS  agent timeout is ${timeout}s"
else
  echo "FAIL  agent timeout is ${timeout}s. Set [agent] timeout_sec in task.toml to $min_timeout or more"
  failed=1
fi

# Every Dockerfile must start with `# syntax=docker/dockerfile:1` at line 1 for build compatibility.
syntax_line='# syntax=docker/dockerfile:1'
directive='^#[[:space:]]*([A-Za-z][A-Za-z0-9]*)[[:space:]]*=[[:space:]]*(.*[^[:space:]])[[:space:]]*$'
parser='^(docker\.io/)?docker/dockerfile:1(\.[0-9]+){0,2}(-labs)?(@sha256:[0-9a-f]{64})?$'
dockerfiles=0
unasked=""
while IFS= read -r -d '' dockerfile; do
  dockerfiles=$((dockerfiles + 1))
  syntax=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    [[ $line =~ $directive ]] || break
    key="${BASH_REMATCH[1]}"
    value="${BASH_REMATCH[2]}"
    case "$(printf '%s' "$key" | tr '[:upper:]' '[:lower:]')" in
      syntax) syntax="$value"; break ;;
      escape|check) ;;
      *) break ;;
    esac
  done < <(LC_ALL=C sed $'1s/^\xEF\xBB\xBF//' "$dockerfile")
  [[ $syntax =~ $parser ]] || unasked="$unasked${dockerfile#"$task"/}"$'\n'
done < <(find "$task" -type f \( -iname Dockerfile -o -iname 'Dockerfile.*' -o -iname '*.Dockerfile' \) ! -iname '*.dockerignore' -print0)
if [ -n "$unasked" ]; then
  echo "FAIL  these Dockerfiles must start with $syntax_line on line 1:"
  printf '%s' "$unasked" | sed 's/^/        /'
  failed=1
elif [ "$dockerfiles" -gt 0 ]; then
  echo "PASS  every Dockerfile starts with $syntax_line"
fi

# The write-up goes beside instruction.md.
write_up="$task/SUBMISSION.md"
if [ -z "$(find "$task" -mindepth 1 -maxdepth 1 -type f -name SUBMISSION.md)" ]; then
  echo "FAIL  $write_up is missing. Copy the template from example-variant-triage and fill it in"
  failed=1
elif [ "$(wc -c < "$write_up")" -gt 100000 ]; then
  echo "FAIL  $write_up is over 100 KB"
  failed=1
elif [ "$(LC_ALL=C tr -d '\000' < "$write_up" | wc -c)" -ne "$(wc -c < "$write_up")" ] \
  || ! iconv -f UTF-8 -t UTF-8 < "$write_up" > /dev/null 2>&1; then
  echo "FAIL  $write_up isn't UTF-8 text"
  failed=1
elif ! LC_ALL=C grep -q '[^[:space:]]' "$write_up"; then
  echo "FAIL  $write_up is blank"
  failed=1
else
  echo "PASS  SUBMISSION.md"
fi
copies=$(find "$task/environment" -iname SUBMISSION.md 2>/dev/null)
if [ -n "$copies" ]; then
  echo "FAIL  keep SUBMISSION.md only beside instruction.md, never under environment/:"
  printf '%s\n' "$copies" | sed 's/^/        /'
  failed=1
fi

# RUN_ANALYSIS.md, beside the task folder, is a template for the run analysis you write on the
# portal after its model runs. It isn't uploaded, so this only warns.
analysis="$(cd "$task/.." && pwd)/RUN_ANALYSIS.md"
# SHA-256 of the blank RUN_ANALYSIS.md template. Update if the template changes:
#   tr -d '\r' < RUN_ANALYSIS.md | shasum -a 256
template_sha=a4f0a0a268317d510a23fab65e9b8271a43f439fc2d557c31c4cf7fc8b0d1707
sha256() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256 2>/dev/null; fi | cut -d' ' -f1; }
if [ ! -f "$analysis" ] || ! LC_ALL=C grep -q '[^[:space:]]' "$analysis" \
  || [ "$(tr -d '\r' < "$analysis" | sha256)" = "$template_sha" ]; then
  echo "WARN  RUN_ANALYSIS.md isn't filled in. That's fine for now: you write the run analysis on the portal, after its model runs, and this file is a template for it (README section 5)."
else
  echo "PASS  RUN_ANALYSIS.md"
fi
inside=$(find "$task" -iname RUN_ANALYSIS.md)
if [ -n "$inside" ]; then
  echo "WARN  Keep RUN_ANALYSIS.md beside the task folder, not in it. The portal takes the run analysis in its Run analysis box, not as a file:"
  printf '%s\n' "$inside" | sed 's/^/        /'
fi

# The portal's own script, which it compares byte for byte and refuses otherwise. This is the
# SHA-256 of example-variant-triage/environment/fetch_datasets.py. Update it when the script is
# copied again from the portal.
fetch_sha=c7e34f60ecefbdff1428d30bde4d00ff66c8591031992f7b7e10492b8b951dc6
fetch_script="$task/environment/fetch_datasets.py"
if [ -f "$fetch_script" ]; then
  if [ "$(sha256 < "$fetch_script")" = "$fetch_sha" ]; then
    echo "PASS  fetch_datasets.py is ours, unchanged"
  else
    echo "FAIL  $fetch_script isn't our script, byte for byte. Copy it again, unchanged, from the starter's example-variant-triage/environment/"
    failed=1
  fi
fi

# Optional Gemini Neon runs from ./run-neon.sh go beside the task folder, in trajectories/. They
# stay on your machine: they aren't uploaded.
top="$(cd "$task/.." && pwd)"
runs=$(find "$top/trajectories" -mindepth 3 -maxdepth 3 -name result.json 2>/dev/null | wc -l | tr -d ' ')
if [ "$runs" = 0 ]; then
  echo "WARN  trajectories/ has no Gemini Neon runs. They're optional practice: ./run-neon.sh saves them there (README section 3)."
else
  passes=$(find "$top/trajectories" -mindepth 4 -maxdepth 4 -path '*/verifier/reward.txt' \
    -exec sh -c 'tr -d "[:space:]" < "$1"; echo' _ {} \; 2>/dev/null | grep -cx 1)
  # A run can record your OpenRouter key, for example when the model lists its environment variables.
  keyed=$(cd "$top" && {
    grep -rlE 'sk-or-v1-[0-9A-Za-z]{32,}' trajectories
    [ -z "${OPENROUTER_API_KEY:-}" ] || grep -rlF -f <(printf '%s\n' "$OPENROUTER_API_KEY") trajectories
  } 2>/dev/null | sort -u)
  if [ -n "$keyed" ]; then
    echo "FAIL  these runs hold an OpenRouter key. Replace it with asterisks by running the line below, from the top of the repo. If you've committed it already, also revoke the key on OpenRouter, because git history keeps it:"
    printf '%s\n' "$keyed" | sed 's/^/        /'
    echo "        find trajectories -type f -exec perl -pi -e 's/(?<=sk-or-v1-)[0-9A-Za-z]{32,}/\"*\" x length \$&/ge' {} +"
    failed=1
  fi
  [ -n "$keyed" ] || echo "PASS  trajectories/ has $runs runs, and $passes of them scored 1"
fi

# The portal takes the task folder as your browser reads it, and Chrome leaves out symbolic links
# without a word, so warn about any link in the task folder.
links=$(find "$task" -type l 2>/dev/null)
if [ -n "$links" ]; then
  echo "WARN  your browser may leave out these symbolic links when you upload the folder, as Chrome does. Copy the real file in place of each one:"
  printf '%s\n' "$links" | sed 's/^/        /'
fi

# Three runs of the reference catch a flaky check.
expect reference "$task" oracle 1 3
expect do-nothing "$task" nop 0

if [ "$failed" = 0 ]; then
  echo "All checks passed. Next: upload your task folder to the portal, which runs the models (README section 5)."
else
  echo "Fix the failures above before you upload your task."
fi
exit "$failed"
