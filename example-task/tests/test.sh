#!/bin/bash
set -u

# Make /home/agent/output/ here too, linked to the model's output, so grade.py reads the same
# path as the instructions name.
mkdir -p /logs/verifier /home/agent || exit 1
rm -rf /home/agent/output && ln -s /logs/artifacts /home/agent/output || exit 1

# The grading is in grade.py, beside this file. It writes 1 or 0 to reward.txt there.
cd "$(dirname "$0")" || exit 1
rm -f reward.txt || exit 1
python3 grade.py
status=$?

# Harbor reads the score from /logs/verifier/reward.txt. With no score, it reports an error.
if [ "$status" = 0 ] && [ -f reward.txt ]; then
  cp reward.txt /logs/verifier/reward.txt
fi
exit "$status"
