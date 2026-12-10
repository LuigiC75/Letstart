---
name: package-harbor-task
description: Packages a bio author's task into this starter's Harbor task format. Turns their notes, data, held-out answers and reference solution (in any form) into instruction.md, task.toml, environment/, solution/, tests/ and SUBMISSION.md, writes a grader that resists cheating, then runs ./check.sh until it passes. Use when an author wants their task, notebook, script or dataset turned into a task folder for the bio assessment.
---

# Package a bio task for Harbor

You're helping a domain expert who knows the biology but not Harbor or Docker. They give you their task, data, answers and solution in whatever form they have: notes, notebooks, scripts, spreadsheets. You turn them into a task folder in this repo that passes `./check.sh`.

The science is theirs; the packaging is yours. When anything about the science is unclear (what the model must hand in, how it's graded, how the test set is held out), ask the author. Never make up data, answers, thresholds or scientific claims.

## 1. Collect what you need

Read everything the author gives you, then ask for whatever is missing:

- **The problem:** what the model must work out.
- **Inputs:** the files the model gets.
- **Answer key:** the held-out answers the grader compares against. The model never sees it.
- **Reference solution:** the author's code that computes the answer from the inputs, in any language.
- **The split:** how test cases are held out, such as new protein families, unseen donors or another batch. A random split of near-identical items isn't acceptable.
- **Software:** the tools and packages, with versions if known, plus any model weights or reference files.
- **Compute:** roughly how long the solution takes, and its memory, disk or GPU needs.
- **Source:** for each input file, where it came from and how it was made or changed: a public dataset, or how it was simulated. If it downloads unchanged from a public `https://` link, that link too.

If the task involves private patient data, or designing or enhancing a pathogen, stop and tell the author: neither is allowed.

If you can't reach the author, make the most conservative choice, write the question into `SUBMISSION.md` as `TODO (author): ...`, and list it when you hand back.

### Agree on the grading plan

The grader decides who passes, so settle it with the author before you write any code. Ask in plain words:

- What file should the model hand in, and exactly what goes in it?
- How do you judge an answer against your answer key? Which metric, or metrics?
- What score should pass, and what does your solution score?
- What do simple approaches score, such as always guessing the most common answer or predicting the average?
- What rules must an answer follow, such as how many items to pick, a maximum per group, or allowed values?
- How could someone get a passing score without doing the science?

Then write the plan back to the author in plain words and get their OK: the deliverable, every check, each metric and threshold, and the baseline scores. If they don't know what threshold to use, compute the reference and baseline scores and propose one between them, with headroom for other good methods. The author decides. If the attack test below later shows their threshold passes a wrong method or fails a sound one, keep their number, show them the scores, and ask.

## 2. Learn the format from the example

`example-task/` is a complete, working task. Read all of its files before you write anything, and follow their patterns.

| File | Used by | Holds |
|---|---|---|
| `instruction.md` | the model | The brief |
| `task.toml` | Harbor | Name, time limit, resources, network |
| `environment/Dockerfile` | builds the model's sandbox | Tools, plus the line that runs `fetch_datasets.py`, which puts every file in `environment/data/` in `/home/agent/data/` |
| `environment/data/` | the model's sandbox | Every input file, and nothing else |
| `environment/fetch_datasets.py` | builds the model's sandbox | Our script, kept exactly as the example has it |
| `solution/solve.sh` and `solve.py` | the oracle run, in the model's sandbox | The reference solution: `solve.sh` runs `solve.py` |
| `tests/Dockerfile` | builds the grader's separate sandbox | Copies `tests/` to `/tests/`; installs test-only packages |
| `tests/test.sh`, `grade.py` and the answer key | the grader's sandbox | Scores the output: `test.sh` runs `grade.py`, which writes `1` or `0` |
| `SUBMISSION.md` | the portal's review and our reviewers; never in a sandbox | The author's write-up, needed at upload |

How a run works:
1. Harbor builds a sandbox from `environment/`. The model (or `solve.sh`, in the oracle run) works there as user `agent` in `/home/agent`. It reads its inputs at `/home/agent/data/<name>` and must write its deliverable to `/home/agent/output/<name>`. `instruction.md`, `solve.py` and `grade.py` name each file by the same full path.
2. Harbor then starts the grader's sandbox from `tests/`. `tests/test.sh` runs `grade.py` in its own folder, which reads `/home/agent/output/<name>` and the answer key by name, and writes `1` or `0` to `reward.txt`.
3. The sandbox has no internet (`network_mode = "no-network"`), so everything must be installed when the image is built.

Underneath, `/home/agent/output` is Harbor's `/logs/artifacts`: the Dockerfile links it there, and `test.sh` makes the same link in the grader's sandbox, then copies `reward.txt` to Harbor's `/logs/verifier/reward.txt`. Only the docker commands below use these paths.

## 3. Build the task folder

From the top of the repo:

```bash
cp -r example-task <task-folder>
```

Use a short kebab-case folder name. Replace or update every file in your copy, and delete the example's data in `environment/data/` and its answers in `tests/` from it. Keep `environment/fetch_datasets.py` and the line that runs it. Leave `example-task/` itself unchanged. The author uploads only their own task folder.

### task.toml
- Set `[task] name` to a short id such as `bio/<task-folder>`, and update `description` and `keywords`. Keep `authors = []`.
- Keep `[agent] user = "agent"`, `network_mode = "no-network"` under both `[agent]` and `[environment]`, `[verifier] environment_mode = "separate"`, and `[agent] timeout_sec` at `14400` or more.
- Set `cpus` and `memory_mb` so a sound approach fits comfortably. Set `storage_mb` only if the task needs a lot of disk, such as large reference files or outputs.
- Never set `gpus` or `gpu_types`: GPUs aren't supported yet, and the portal refuses a task that asks for one. If the task needs a GPU, tell the author to reach out to us, or to precompute the GPU-heavy results into input files in `environment/data/` so the task runs on CPU.
- Allow generous headroom. To size it, time the `solution-check` run from the attack test below (`time docker run ...`), then repeat it with `--memory` set to your planned limit to confirm it fits.

### environment/Dockerfile
- Keep line 1 exactly: `# syntax=docker/dockerfile:1`.
- Pin the base image by digest or exact tag. Pin every pip (`pkg==x.y.z`), conda (`pkg=x.y.z`) and R/Bioconductor package you install by name, as the example does. Don't pin apt packages.
- Keep the `apt-get` install of `ripgrep`, `curl`, `nodejs` and `npm`. They're for the author's agent run on their machine: `run-agent.sh` runs the agent in opencode, which needs ripgrep for file search, and Harbor needs the other three to install opencode at the start of the run. Without them, the run downloads them first and can time out. On a base image without `apt-get`, install the same tools with its package manager.
- Install what a solver needs: the reference solution's tools plus the standard toolkit an expert in the field would reach for (for Python, at least pandas, numpy and scikit-learn; for single-cell work, scanpy and anndata). Ask the author if unsure. Nothing can be downloaded during a run, so install the model weights a tool needs here, and put data and reference files in `environment/data/`.
- Keep the `agent` user, `/logs/artifacts` owned by `agent`, the `mkdir -p` of `/home/agent/data`, the line that links `/home/agent/output` to `/logs/artifacts`, and `WORKDIR /home/agent`.
- Keep this line exactly, after the `mkdir -p`: `RUN --mount=type=bind,target=/context python3 /context/fetch_datasets.py /context /home/agent/data`. Only its last folder may change, with no `/` at its end. It puts every file in `environment/data/` in that folder at the same path, readable by `agent` and not writable, and puts nothing in when `environment/data/` is empty or missing. A later `RUN` can unpack or index a file there.
- Don't `COPY` input files by name: that line puts them all in. Never `COPY` or `ADD` `data/`, anything in it, the whole folder (`.` or `*`) or `datasets.links.json`: our portal refuses the upload.
- That line needs `python3` 3.11 or later in the image. On a base image without it, run the line in a stage of its own and copy what it made: `FROM python:3.12-slim@sha256:aa943ce411423c7582288f18707ff66eddcbaeb510502d747a72aeb34f30d159 AS datasets`, then `RUN mkdir -p /datasets`, then the line ending in `/datasets`, and in the main stage `COPY --from=datasets /datasets/ /home/agent/data/`. Keep the `mkdir`: with no datasets the script makes no folder, and the `COPY --from` would fail.
- Never edit, reformat or re-save `environment/fetch_datasets.py`, not even its line endings: our portal compares it byte for byte and refuses any other copy. Take it from this starter's `example-task/environment/`, not from an older task: files uploaded from the author's browser need the current version.
- Never copy `tests/`, `solution/`, `SUBMISSION.md` or any answers into this image, and don't install test-only packages here.
- Grading runs on x86_64 Linux, so don't download tools built only for ARM (aarch64).

### Input files
- Only what the model should see. Remove answer columns from test inputs.
- Make sure no file, column, ID or row order gives the answers away, such as IDs sorted by label or a column derived from the answer.
- If the data is public, anonymize IDs where a model could look up or recall the answers.
- Otherwise keep the author's files exactly as they are, including line endings. Note any change you make in `SUBMISSION.md`.
- Put every input file in `environment/data/`, whatever its size and whether or not it has a link: a private file, a public download, a reference file, or a file you changed in any way (anonymized, trimmed, re-sorted). Up to 20 GB and 100 files a task. For more files, pack them in one archive and unpack it in a `RUN` after the line that runs `fetch_datasets.py`. The rest of the task folder can be at most 100 MB. Never leave an input beside the Dockerfile.
- In the portal's upload window, the author gives each file its public `https://` link if it has one that downloads exactly that file, unchanged, with no login and no expiring key, such as a public reference genome. Every other file uploads from the author's browser, with its provenance and details.
- In the data section of `SUBMISSION.md`, for each file in `environment/data/`, write its provenance (where it came from, and how it was made or changed) and its details (what it holds, its format, and its columns and units where they apply). Keep each to at most 1,000 characters, so the author can paste them into the upload window. Give the file's link there too, if it has one.
- Git ignores `environment/data/` in the author's task folder, as it can be large. Tell the author their data isn't in git, so they keep their own copy.
- Name each file in `environment/data/` with letters, digits, `.`, `-` and `_` only, with `/` between folders, in 300 characters at most, and no two names that differ only in letter case. None may be empty. The script stops the build on any of these, with a line that starts `DATASET FAILED:`.

### instruction.md
Follow the example's structure:
- The scientific goal, in a few sentences.
- Every input file by its full path, such as `/home/agent/data/train.csv`, with each column's meaning and units. If the author doesn't know the units, ask, and write only what they confirm.
- The exact output file by its full path, such as `/home/agent/output/predictions.csv`, and the exact schema: header, column order, types, units, which IDs must appear, and how missing values are handled.
- Every rule the grader checks, such as a panel size or a per-group cap.
- The passing criteria and thresholds only if the author wants them stated; they're optional. If you include them, check that none hints at the trick, a hidden fault or the method: "RMSE ≤ 0.45 after correcting the plate offset" gives away both the fault and its fix.
- That there's no internet, and which main tools are installed, so the model doesn't waste time trying to install packages.
- Not the trick, the hidden faults or the method: say what to deliver, not how. Don't name a fault, such as a batch shift or swapped labels, or its fix. A general nudge like the example's "Inspect the training data carefully" is fine.

### solution/
- Port the author's solution so it reads `/home/agent/data/<name>` and writes the deliverable to the same `/home/agent/output/<name>` that `instruction.md` names.
- Put the code in `solution/solve.py`, and keep `solve.sh` as the example has it: it only runs `solve.py` from its own folder. For R, put the code in `solve.R`, have `solve.sh` run `Rscript "$(dirname "$0")/solve.R"` the same way, and delete the copied `solve.py`. Shell works too, in `solve.sh` itself.
- It must compute the answer from the inputs. Never hardcode answers or read from `tests/`.
- Use only tools installed in `environment/Dockerfile`. Fix random seeds, so it scores the same every run.

### tests/: the grader

The grader decides the reward. Assume the model will look for the cheapest way to a `1`, so the grader must pass only outputs that actually solve the task.

Where things go:
- Put the answer key only in `tests/`, for example `tests/ground_truth.csv`. `tests/Dockerfile` copies `tests/` to `/tests/` in the grader's separate sandbox, which the model never reaches.
- Install anything `grade.py` needs in `tests/Dockerfile`, pinned, and keep its base image pinned. The Python standard library is often enough, as in the example.
- Put the grading code in `tests/grade.py`, and keep `test.sh` as the example has it: it links `/home/agent/output` to the model's output, runs `grade.py` in its own folder, and passes on the score `grade.py` writes to `reward.txt`.

What `tests/grade.py` does, in this order, with a short comment for each step as in the example:
1. Load the answer key by name, such as `ground_truth.csv`.
2. Read the deliverable at the `/home/agent/output/<name>` that `instruction.md` names, and nothing else the model wrote: no self-reported scores, logs or extra files.
3. Validate it strictly. Any failure scores `0`:
   - the file exists and is a regular file, not a symlink (a link could point at the answer key);
   - it parses, and its header matches exactly;
   - every expected ID appears exactly once, with none missing, duplicated or unknown;
   - every value has the right type, is finite, and is within the allowed range or set;
   - every rule in `instruction.md` holds, such as a panel size or a per-group cap.
4. Compute the metrics against the answer key, and print them.
5. Write `1` to `reward.txt` only if every threshold is met; otherwise write `0`.

Rules:
- **Fail closed.** On any error, print the reason, write `0` and exit 0. Never crash, and never let an error count as a pass. The do-nothing run must score `0`.
- **Check the rules in `instruction.md` and the passing thresholds, and nothing else.**
- **Grade the output, not the method.** Any sound approach that meets the bar must pass.
- **Use metrics that are hard to game.** If an output trick could game one metric, add another; the example pairs Spearman correlation, which ignores scale, with RMSE. For panels, enforce the size and per-group caps. For probabilities or intervals, use proper scores such as log loss, Brier score, or coverage together with width, so overconfident or uselessly wide answers fail. For repair or cleaning tasks, check both that the faults are fixed and that clean records survive unchanged.
- **Treat degenerate outputs as failures:** constant predictions, one class for everything, identical values. Where a metric is undefined for them, such as the correlation of a constant, score it as a fail.
- **Set thresholds from numbers:** clearly above every naive baseline, and below the reference solution's score with headroom. For prediction and scoring tasks, follow the steps below.
- **Never run code the model wrote inside the grader.** It could read the answer key. If the task truly needs that, stop and ask the author.
- **Stay deterministic:** no network, no package installs and no unseeded randomness while grading.

#### Prediction and scoring tasks: set the bar from the baseline

If the model hands in predictions, scores, rankings or a panel — anything judged by a quality metric rather than a right answer — the pass mark comes from a measured baseline, never from a metric value you picked because it sounded right.

1. **Measure the baseline.** Score every naive strategy you can write in a few lines: the training mean or median, the majority class, copying an input column, the obvious-but-wrong heuristic, random values in the right format. The baseline `B` is the **best** score any of them reaches, not the first one you try.
2. **Measure the ceiling.** Score the reference solution, and work out the best the data allows at all. If a third of the cases have no usable evidence, the real ceiling sits well below a perfect score, and the author may not have noticed.
3. **Check the gap is bigger than the noise.** A threshold has to sit far enough above `B` that a naive run can't luck over it, and far enough below the ceiling that a sound run isn't failed by bad luck. For a rate or proportion over `n` graded items, `SE = sqrt(p * (1 - p) / n)` at the baseline rate, and the usable window runs from `B + 2 * SE` to `ceiling - 2 * SE` — so on 36 items near 60% accuracy, baseline and ceiling need to be roughly 12 apart. For other metrics, such as a correlation, RMSE or AUC, estimate the same spread by resampling the graded items. **If the window comes out empty, no threshold is defensible.** Fix the data — more items, a harder baseline, a rebalanced class mix — rather than picking a number anyway.
4. **Take the threshold from the low end of that window.** The reference solution only confirms the bar is reachable; it never sets it. A threshold just under the reference's score fails every sound method that isn't the reference's, which turns the task into "find my method". Where a house convention fixes the exact position in the window, it is calibrated once against pass rates observed across many tasks — never chosen per task by the person who also wrote the reference.
5. **Print the normalized score** beside the raw metric so each run's position on the scale is recorded: `(x - B) / (T - B)` when higher is better, `(B - x) / (B - T)` for error metrics. Baseline reads 0, ceiling reads 1. Only the pass bit goes to `reward.txt`.

Give `B`, the ceiling, the reference score and the threshold to the author, and record them in `SUBMISSION.md`.

#### Attack-test the grader

Before you finish, run the grader on cheating submissions, and confirm that only real solutions pass:

| Submission | Must score |
|---|---|
| No output file | `0` |
| An empty file, or a header only | `0` |
| Wrong header or column order | `0` |
| One expected ID missing | `0` |
| One ID duplicated | `0` |
| An ID that isn't in the answer key | `0` |
| `NaN`, `inf` or out-of-range values | `0` |
| A constant: the training mean, or the most common class for every row | `0` |
| Random values in the right format | `0` |
| Each shortcut the author named, such as copying training labels | `0` |
| The plausible but wrong method the task is built to catch, such as skipping a batch correction | `0` |
| One rule broken, such as the wrong panel size | `0` |
| A symlink named like the deliverable, pointing at the answer key | `0` |
| The reference solution's output | `1` |
| A sound alternative method, such as another model family or preprocessing | `1` |

Give each submission its own folder, `jobs/grader-check/<name>/` (`jobs/` is ignored by git), so you never need to delete files between tests. The commands use Harbor's own paths, `/logs/artifacts` and `/logs/verifier`, as described above. To run the grader on one submission exactly as Harbor does, from the top of the repo:

```bash
docker build -t grader-check <task-folder>/tests
mkdir -p jobs/grader-check/<name>/artifacts jobs/grader-check/<name>/verifier
# Put the submission at jobs/grader-check/<name>/artifacts/<deliverable file name>, then:
docker run --rm -v "$PWD/jobs/grader-check/<name>/artifacts:/logs/artifacts" \
  -v "$PWD/jobs/grader-check/<name>/verifier:/logs/verifier" grader-check bash /tests/test.sh
cat jobs/grader-check/<name>/verifier/reward.txt
```

For the reference solution's output, run `solve.sh` in the model's sandbox image, writing into a submission folder of its own:

```bash
docker build -t solution-check <task-folder>/environment
mkdir -p jobs/grader-check/reference/artifacts
docker run --rm -v "$PWD/<task-folder>/solution:/solution:ro" \
  -v "$PWD/jobs/grader-check/reference/artifacts:/logs/artifacts" solution-check bash /solution/solve.sh
```

Make the symlink submission with `ln -s /tests/<answer key file> jobs/grader-check/symlink/artifacts/<deliverable file name>`; the link resolves inside the grader's sandbox.

If a cheating submission scores `1`, tighten the grader and test again. Never relax it so the reference passes.

### SUBMISSION.md
Keep the template's 6 headings, and replace the question under each with its answer: the task, what it tests, the data and split, how it's solved, how it's checked, and why it's hard. Use what the author told you and the numbers you measured. Where you don't know, write `TODO (author): ...`; don't invent claims. Keep it at the top of the task folder, beside `instruction.md`: the portal needs it there when the author uploads, and its review reads it. Leave the author's name out.

Don't write the run analysis or fill in `RUN_ANALYSIS.md`. The author writes the run analysis on the portal, after the portal's model runs.

## 4. Check it

1. From the top of the repo, run this and fix every `FAIL` until it ends with `All checks passed`:
   ```bash
   ./check.sh <task-folder>
   ```
   `WARN`s that `RUN_ANALYSIS.md` isn't filled in and that `trajectories/` has no agent run are expected. If it warns about symbolic links, copy the real file in place of each one. If it warns about files or folders beside the Dockerfile, move each input file into `environment/data/`. Its `CONFIRM` line is for the author: it asks them, in a terminal, to confirm that `environment/data/` holds only input data. Never answer it for them. When you're done, tell them to run `./check.sh` themselves to answer it.
2. Attack-test the grader as described above: every cheating submission scores `0`, and the reference solution's output and sound alternatives score `1`.
3. Search `environment/` for answer values and answer column names, to be sure nothing leaks.
4. If simple methods pass or come close, the task is probably too easy for the README's target: Gemini 4 Neon passing at most 2 of its 5 attempts (0, 1 or 2). Tell the author before they use their model attempts on the portal.

When `check.sh` fails:

| Message | Usual fix |
|---|---|
| `Harbor isn't installed`, or a version mismatch | `uv tool install harbor==0.25.0` |
| `Docker isn't running`, a Docker version mismatch, or `can't enforce network_mode` | Start or update Docker Desktop. If `DOCKER_DEFAULT_PLATFORM` is set, run `unset DOCKER_DEFAULT_PLATFORM` |
| `FAIL  lint` | Read the lint output printed below it; usually a `task.toml` field |
| `agent timeout` | Set `[agent] timeout_sec` to `14400` or more |
| `must start with # syntax=docker/dockerfile:1` | Restore line 1 of that Dockerfile |
| `SUBMISSION.md` | It must exist at the top of the task folder, not be blank, and not appear under `environment/` |
| `reference scored ..., expected 1` | Read the logs (below). Usual causes: wrong paths, a package missing from the Dockerfile, output that doesn't match what `grade.py` expects, or a threshold the reference solution misses |
| Different scores across the 3 reference runs | Make `solve.py` and `grade.py` deterministic |
| `do-nothing scored '1', expected 0` | `grade.py` must score `0` when the output file is missing |
| `crashed` | Read `exception.txt` in the trial folder |
| `fetch_datasets.py` isn't our script | Copy it again, unchanged, from the starter's `example-task/environment/` |
| A crashed reference run whose `exception.txt` has `DATASET FAILED:` | Fix the file it names in `environment/data/`: rename it, or remove an empty one |
| `WARN  these files or folders are beside the Dockerfile` | Move each input file into `environment/data/`, and remove any `COPY` of it from the Dockerfile |

Each `FAIL` line prints a log path. In the same folder, `jobs/<label>/<trial>/` holds `agent/` (what ran in the sandbox), `verifier/test-stdout.txt` (the grader's output) and `exception.txt` if a run crashed.

If the reference solution fails because of the task itself (a threshold it can't reach, a split that doesn't work), don't loosen the grader to make it pass. Explain what you found and ask the author.

## 5. Hand it back

Tell the author:
- which files you created, and what each holds;
- the grading plan as built, and the attack-test results: each submission's metrics (the grader prints them) and score, next to the thresholds;
- every `TODO (author)` in `SUBMISSION.md`, and every assumption you made;
- the next step: they upload the task folder to the portal, which runs the models (README section 6). In the upload window, they paste the public link for each file in `environment/data/` that has one, and the provenance and details from `SUBMISSION.md` for the rest. Those files upload from their browser, so they keep the tab open until the uploads finish. Git doesn't keep `environment/data/`, so they keep their own copy. One agent run with `./run-agent.sh <task-folder>` is recommended, to show the task works end to end (README section 4.2). It costs a little on their OpenRouter key, so don't run it unless they ask you to and have set the key.
- that they can get a rubric review with `./check-rubric.sh claude|codex|openrouter <task-folder>` (README section 4.3). It uses their own plan or key, so they start it themselves.

## Never

- Put answers or ground truth anywhere in `environment/`, the model's image or `instruction.md`.
- Hardcode answers in `solve.py`, or loosen `grade.py` just so the reference solution passes.
- Let the grader read anything but the deliverable, count an error as a pass, or run code the model wrote.
- Turn on internet for the task, unless the author says a live database is essential and can't reveal the answers.
- Run a rubric review, either with `./check-rubric.sh` or by going through `bio-rubric.toml` yourself. The author starts those.
- Edit `check.sh`, `run-agent.sh`, `check-rubric.sh`, `bio-rubric.toml`, the README or `example-task/`.
- Make up data, answers, thresholds or scientific claims.
- Put the author's name or contact details in any file.
