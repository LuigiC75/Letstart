# Run analysis

This file is a template. You write your run analysis on the portal, in the **Run analysis** box at the end of your task's **Agent runs** tab, after its model runs (README section 5). Fill this in, then paste it into the box or load it with **Load from .md**. This file isn't uploaded: keep it at the top of your repo, outside your task folder.

Keep it to about a page, grounded in the portal's run logs (**Download logs** in each model's box). Quote short commands, metrics, or outputs that support each point.

**GPT-6 Astra B, attempts passed:** of 5

**Gemini 4 Neon, attempts passed:** of 5

## Where the models fail

Add one row per failed attempt.

| Model | Attempt | How far it got | Where it went wrong | Key metric / output |
|---|---|---|---|---|
| | | | | |

## Why they fail

What actually caused each failure? Look past "RMSE was too high" to the root cause: missed data corruption or batch shift, random instead of group-aware validation, wrong biological/modeling assumption, poor calibration or panel trade-off, or stopping early.

Do the failures share one cause or several? Do the two models fail the same way?

## The capability gap

In 1 or 2 sentences, what specific scientific or modeling capability are the models missing? What would an experienced computational biologist have done at that step?

Does this match what you predicted under "Why it's hard" in `SUBMISSION.md`?

## Attempts that passed

If any attempt passed, what did it do differently from the ones that failed? Did that model solve it legitimately or find a shortcut?

## Non-capability failures

Did any attempt fail due to a biosafety refusal, timeout, OOM/crash, or ambiguous instruction? Fix any task issue that caused it, upload the fix, run the models again, and note what you changed.
