# Bio task assessment

Thanks for your interest in Eval Labs. Your assessment is to build **one original bioinformatics or computational biology task** that a frontier AI model fails most of the time (but not every time), and explain why it fails. We use tasks like this to evaluate and train AI agents on real biological research and data-analysis work.

> [!IMPORTANT]
> **Target: Gemini Neon passes 1 or 2 of 5 runs on your task.** If it passes none, the task is too hard. If it passes 3 or more, it's too easy. You measure this with `./run-neon.sh` in [section 3](#run-gemini-neon-on-your-task-required).

You'll package the task with [Harbor](https://github.com/harbor-framework/harbor). **You don't need Harbor or Docker experience:** this repo includes a working example task (`example-variant-triage`) and scripts that test and run everything for you.

**New to Harbor?** Watch [How Harbor runs your task](https://youtu.be/2IPaD4fz0go), a 2-minute video on the oracle run and the model run.

---

## Recommended development setup

This is optional, but it makes every step below easier. An AI coding agent in VS Code can explain any file, run the commands in this README and help you package your task (section 2).

1. Download and install [VS Code](https://code.visualstudio.com/download).
2. In VS Code, install one of these extensions, then sign in:
   - [Claude Code](https://marketplace.visualstudio.com/items?itemName=anthropic.claude-code) ([install video](https://youtu.be/pdRpuy8F7Kw))
   - [Codex](https://marketplace.visualstudio.com/items?itemName=openai.chatgpt) ([install video](https://www.youtube.com/watch?v=r_e91PRiFCg))
   - [Antigravity](https://marketplace.visualstudio.com/items?itemName=Google.google-antigravity) ([install video](https://www.youtube.com/watch?v=CXenBUUzURc))

After you clone your repo (section 1), open its folder in VS Code (**File → Open Folder**). Run this README's commands in VS Code's terminal (**Terminal → New Terminal**).

---

## What makes a good Bio task

Pick an area you know well, then check what existing benchmarks already test there, so you don't rebuild one of their tasks:

- **[FrontierBioML](https://www.frontierbioml.com/index.html#coverage):** 25 machine-learning tasks in antibodies, protein engineering, structural biology, designed binders and functional genomics.
- **[benchmarks.bio](https://benchmarks.bio/):** separate agent benchmarks for single-cell, spatial, epigenomics, variants, proteomics, microscopy, antibodies, oligonucleotides and more. Its [BioBenchHard](https://benchmarks.bio/biobenchhard) set has 80 hard tasks drawn from seven areas, including general bioinformatics, variant interpretation and metagenomics.

The table shows which of them cover each area. Click an area to jump to its [sample task ideas](#sample-task-ideas) at the bottom.

| Area | Existing benchmarks |
|---|---|
| [1. Antibodies](#1-antibodies) | [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) (7 tasks, such as [Nanobody binder triage](https://www.frontierbioml.com/tasks/t01.html#about-title)) · [TxBench-Antibody-Discovery](https://benchmarks.bio/txbench-ab#:~:text=Example%20Evaluations) · [TxBench-Antibody-Development](https://benchmarks.bio/txbench-abdev) |
| [2. Protein engineering](#2-protein-engineering) | [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) (5 tasks, such as [Partner-selective KRAS variants](https://www.frontierbioml.com/tasks/t22.html#about-title)) |
| [3. Structural biology](#3-structural-biology) | [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) (5 tasks, such as [Docking pose scoring for antibody complexes](https://www.frontierbioml.com/tasks/t09.html#about-title)) |
| [4. Designed binders](#4-designed-binders) | [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) (4 tasks, such as [Three-round binder screening campaign](https://www.frontierbioml.com/tasks/t25.html#about-title)) |
| [5. Functional genomics & CRISPR](#5-functional-genomics--crispr) | [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) (4 tasks) |
| [6. Small-molecule chemistry & ADMET](#6-small-molecule-chemistry--admet) | [TxBench-Preclinical-Pharmacology](https://benchmarks.bio/txbench#:~:text=Evaluation%20Examples) |
| [7. RNA & gene regulation](#7-rna--gene-regulation) | [TxBench-Oligo-Discovery](https://benchmarks.bio/txbench-oligo#:~:text=Example%20Evaluations) · [EpiBench](https://benchmarks.bio/epibench#:~:text=Evaluation%20Examples) |
| [8. Single-cell & spatial multi-omics](#8-single-cell--spatial-multi-omics) | [scBench](https://benchmarks.bio/scbench#:~:text=Evaluation%20Examples) · [scBench-Long](https://benchmarks.bio/scbench-long#:~:text=Evaluation%20Examples) · [SpatialBench](https://benchmarks.bio/spatial#:~:text=Evaluation%20Examples) · [SpatialBench-Long](https://benchmarks.bio/spatial-long#:~:text=Evaluation%20Examples) |
| [9. Clinical & human genetics](#9-clinical--human-genetics) | [VariantBench](https://benchmarks.bio/variant) · [RareDiseaseBench](https://benchmarks.bio/raredisease) · [OncologyBench](https://benchmarks.bio/oncology#:~:text=Example%20Evaluations) |
| [10. Bioimaging, proteomics & bio workflows](#10-bioimaging-proteomics--bio-workflows) | [CellMicroscopyBench](https://benchmarks.bio/cellmicroscopy) · [TissueMicroscopyBench](https://benchmarks.bio/tissuemicroscopy) · [ProteomicsBench](https://benchmarks.bio/proteomicsbench-bottom-up#:~:text=Example%20Evaluations) |
| [11. Classical bioinformatics & construct design](#11-classical-bioinformatics--construct-design) | [BioBenchHard](https://benchmarks.bio/biobenchhard) (general bioinformatics) · [MetagenomicsBench](https://benchmarks.bio/metagenomics) |
| [12. Biostatistics, experimental design & mechanistic modeling](#12-biostatistics-experimental-design--mechanistic-modeling) | No dedicated benchmark on either site |
| [13. Assay troubleshooting & research decisions](#13-assay-troubleshooting--research-decisions) | No dedicated benchmark on either site |

### Rules
- **Original work only.** Public datasets are fine (record the source and license in `SUBMISSION.md`), but don't copy an existing benchmark task, such as one from [FrontierBioML](https://www.frontierbioml.com/index.html#coverage), [benchmarks.bio](https://benchmarks.bio/) or Kaggle. Anonymize IDs if a model could otherwise recall answers from the published paper.
- **Self-contained and offline.** Tasks run without internet (`network_mode = "no-network"` in `task.toml`), so install every tool, model weight and reference file in `environment/Dockerfile`. Only turn internet on if a live database (such as PDB or UniProt) is truly part of the work and can't reveal the answers. `tests/test.sh` must be self-contained and give the same score every time.
- **Safe and anonymous.** Leave your name and contact details out of every file (`authors = []` in `task.toml`). No private patient data, and no pathogen design or enhancement.

---

## 1. Setup (5 minutes)

1. Install **Docker Desktop** (with Docker 29 and Docker Compose 5) and **[uv](https://docs.astral.sh/uv/getting-started/installation/)**.
2. Install **Harbor 0.25.0** (this exact version):
   ```bash
   uv tool install harbor==0.25.0
   ```
3. Get an **[OpenRouter](https://openrouter.ai) API key**. You'll need it to run Gemini Neon on your task, and those runs cost money on the key.
4. On GitHub, click **Use this template** to create your own **private** repo. Clone it, then test your setup on the example task:
   ```bash
   ./check.sh example-variant-triage
   ```
   The first run takes a few minutes while Docker builds. It should end with `All checks passed`. Two `WARN`s are expected for now: `RUN_ANALYSIS.md` isn't filled in, and `trajectories/` has no Gemini Neon runs.

---

## 2. Build your task

### Option 1: Have an AI agent package it (recommended)

Put your notes, data, scripts, held-out answers and solution in a `materials/` folder at the top of your repo. Git ignores it, so it's never submitted. Then open the repo in a coding agent, such as Claude Code, Codex, Antigravity or Cursor, and ask:
```text
Follow .claude/skills/package-harbor-task/SKILL.md to package my task. My materials are in materials/.
```
The agent builds the task folder described below and runs `./check.sh` until it passes. Review everything it writes: the science, the data and the answers are yours.

> [!WARNING]
> **Tell the agent how to grade the model's answer:** the file it hands in, the metric and the score that passes, what simple approaches score, the rules an answer must follow, and how someone could pass without doing the science. The agent writes the grader from what you say. If you leave this out, it has to guess, and a weak grader lets a model pass without solving your task.

### Option 2: Build it by hand

Copy the example to a new folder, then replace its files with your own. The commands below call the folder `my-task`.
```bash
cp -r example-variant-triage my-task
```
The example is deliberately easy and only shows the format. Your task can be any bio work a script can grade, such as a genomics pipeline (`VCF`/`BAM`/`BED`), statistical genetics, a simulation or an R/Bioconductor analysis.

### What goes in a task folder

The model works in a container built from `environment/` and follows `instruction.md`. It never sees `solution/` or `tests/`: when the model finishes, `tests/test.sh` grades its output in a separate container.

| File | What goes in it |
|---|---|
| `instruction.md` | The brief for the model: the goal, the input files, the exact output file and format, and what counts as a pass. Don't give away the trick. |
| `task.toml` | Settings: the task name, time limit, CPU, memory and GPU. The comments in the file explain them. |
| `environment/Dockerfile` | Installs the tools the model can use, at pinned versions, and copies in `environment/data/`. Keep its line that installs `ripgrep`, `curl`, `nodejs` and `npm`: opencode, the model's CLI, needs them, and without them each model run spends minutes downloading them. |
| `environment/data/` | The input files the model sees. **Never put held-out answers here.** |
| `solution/solve.sh` | Your reference solution. It must compute the answer, not hardcode it. |
| `tests/` | The grader. `test.sh` reads the model's output from `/logs/artifacts/`, compares it with the held-out answers stored beside it, and writes `1` or `0` to `/logs/verifier/reward.txt`. |
| `SUBMISSION.md` | Your write-up. Answer its 6 questions. |

**Apple Silicon Mac?** Grading runs on `x86_64` Linux, so your Dockerfile must not download tools built only for ARM (`aarch64`).

---

## 3. Test your task

Run these from the top of the repo. `check.sh` and `run-neon.sh` do the runs from the [Harbor video](https://youtu.be/2IPaD4fz0go) for you.

### Run the checks (required)

Run this whenever you change your task. It should end with `All checks passed`:
```bash
./check.sh my-task
```
It checks your files, then does the **oracle run** 3 times (each must score `1`) and the **do-nothing run** once (it must score `0`). Underneath, those are `harbor run -p my-task -a oracle -k 3` and `harbor run -p my-task -a nop`.

### Run Gemini Neon on your task (required)

`run-neon.sh` does the **model run**, with opencode as the agent and Gemini Neon as the model. Underneath, it's `harbor run -p my-task -a opencode -m openrouter/google/gemini-4-neon -k 5`, plus the opencode settings we test with and network settings that let Neon reach OpenRouter while your task stays offline. Use the script: the command alone lacks those settings.

1. Run this once. It runs Neon on your task 5 times, and saves each run in `trajectories/` at the top of your repo:
   ```bash
   export OPENROUTER_API_KEY=<your-openrouter-key>
   ./run-neon.sh my-task
   ```
   Aim for Neon to pass **1 or 2 of the 5 runs**: hard, but solvable. You submit `trajectories/` with your task, so we can see what the model did. If a run recorded your key, for example because the model listed its environment variables, the script replaces the key with asterisks.
2. See what the model did in each run:
   ```bash
   harbor view trajectories
   ```
3. Fill in `RUN_ANALYSIS.md` at the top of the repo: about a page on where each run went wrong and why.

### Check your task against our rubric (optional)

We review every submission against `bio-rubric.toml`, so you can skip this. To catch problems early, have Claude Code, Codex or Gemini review your task against it:
```bash
./check-rubric.sh claude my-task   # or codex, or gemini, in place of claude
```
- **Claude Code** runs on your Claude plan. First run `claude setup-token` in a terminal, then `export CLAUDE_CODE_OAUTH_TOKEN=<the token it prints>`. This needs the [Claude Code CLI](https://code.claude.com/docs/en/setup): the VS Code extension doesn't add the `claude` command.
- **Codex** runs on your ChatGPT plan. Sign in with ChatGPT in the Codex panel in VS Code. That's all it needs.
- **Gemini** runs Gemini 4 Hydrogen in opencode, on the OpenRouter key you use for the Neon runs.

To use an API key instead of a Claude or ChatGPT plan, export `ANTHROPIC_API_KEY` or `OPENAI_API_KEY`. API keys and OpenRouter are billed per use. Harbor spends about 6 minutes installing the agent before the review starts, longer on a slow connection. Underneath, this is `harbor check -r bio-rubric.toml` with `-a claude-code -m claude-sonnet-5-5`, `-a codex -m openai/gpt-6.2-sol` or `-a opencode -m openrouter/google/gemini-4-hydrogen`. It isn't a run of your task: the agent reads your task files and marks each criterion. In `jobs/<job>/check_report.json`, each one should be `pass` or `not_applicable`.

---

## 4. How we judge it

1. `./check.sh` passes on a fresh clone: your reference solution scores `1` in all 3 runs, and doing nothing scores `0`.
2. Every criterion in `bio-rubric.toml` is `pass` or `not_applicable`.
3. **Our screening model passes roughly 1–2 of 5 runs.** Refusals and crashes don't count as capability failures.
4. No shortcuts, data leaks or copied benchmarks, and a computational biology reviewer agrees the task is realistic.
5. `RUN_ANALYSIS.md` clearly identifies a real capability gap, backed by your Gemini Neon runs in `trajectories/`.

---

## 5. Submit

1. **Finish the write-ups:** `my-task/SUBMISSION.md` and the top-level `RUN_ANALYSIS.md`.
2. **Check and push.** Delete `example-variant-triage`, run `./check.sh my-task` one last time, then commit and push everything, including `trajectories/`, to your repo's default branch. We test a fresh clone, so we won't see anything you haven't pushed.
3. **Share your repo with `aaron-bench`.** Keep it **private**. On GitHub, open **Settings → Collaborators → Add people**, search for `aaron-bench` and send the invitation. If the repo belongs to an organization, give `aaron-bench` at least **Read** access.
4. **Follow any other steps in your invite.**

---

## Optional: task ideas and ways to make a task harder

Nothing in this part is required. Read it if you want help picking a task or making yours harder.

### Sample task ideas

Use these for inspiration, then make the task your own. The [areas table](#what-makes-a-good-bio-task) near the top shows which benchmarks already cover each area.

#### Capabilities you can test
1. **Messy-data & assay repair** — batch/plate shifts, swapped labels, duplicates, missingness traps, QC failures, cross-lab calibration.
2. **Hard OOD generalization** — withheld residues, unseen protein/enzyme families, unseen chemical scaffolds, new cancer types/donors/antigens, later evolution rounds.
3. **Constrained panel & experiment design** — picking *k* diverse candidates under per-group caps, multi-objective trade-offs, hard safety/activity floors, or abstention penalties.
4. **Uncertainty & calibration** — 90% prediction intervals, calibrated hit probabilities, zero-data target hit-rate forecasting.
5. **Unsupervised & causal structure** — clonal clustering, unlabeled cell representations, failed-experiment flagging, multi-step gene regulatory networks.
6. **Model, pipeline & tool-chain workflows** — auditing flawed inherited models, debugging broken NGS/bioinformatics pipelines, or chaining local bio tools (alignment, docking, scoring) under compute limits.
7. **Iterative / multi-round active learning** — spending a fixed reveal budget across rounds with planning, hypothesis updates, and backtracking.
8. **Candidate & construct design** — proposing or editing sequences, primers, guides, cloning assemblies, or molecules checked by an automated biophysical/constraint verifier.
9. **Experimental design, biostatistics & mechanistic modeling** — power/plate-layout design avoiding confounding, kinetic/dose-response/PK-PD curve fitting, ODE/FBA metabolic modeling, MD trajectory analysis.
10. **Assay troubleshooting & evidence reconciliation** — diagnosing root causes of failed runs/controls, reconciling conflicting orthogonal assays, and Go/No-Go or multi-assay resource allocation.

#### Ideas by area

Each idea is tagged with its main type of work, but **any area can be built with any approach** (tasks don't have to use ML):
- `BioML` — predictive modeling, representation learning, ranking, calibration, or ML-guided panel selection
- `Bioinformatics` — sequence/genomics pipelines, data/count/ID/coordinate repair, differential expression, phylogenetics, or construct design
- `BioComputation` — biostatistics, experimental/plate design, kinetic/dose-response/PK-PD fitting, physics/docking/MD, or mechanistic ODE/FBA modeling
- `BioResearch` — assay failure troubleshooting, multi-assay reconciliation, evidence synthesis, or Go/No-Go / assay budgeting

#### 1. Antibodies

All of these are already [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) tasks, so use them as examples, not as your task.

- `[BioML]` Predict nanobody binding to antigen variants and pick a family-diverse panel. [Task details](https://www.frontierbioml.com/tasks/t01.html#about-title)
- `[BioML]` Rank antibody variants from raw selection sequencing counts (no binding labels).
- `[BioML]` Rank antibodies by neutralization potency across unseen viral strains.
- `[BioML]` Audit and fix a flawed inherited antibody-affinity model.
- `[BioML]` Pick antibodies balancing tight binding and manufacturability (developability).
- `[Bioinformatics]` Repair leaked/duplicated counts and cluster clonal families adaptively.
- `[BioML]` Predict stickiness (polyreactivity) and stability in new antibody formats.

#### 2. Protein engineering

All of these are already [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) tasks, so use them as examples, not as your task.

- `[BioML]` Predict non-additive pairwise mutation interactions (contact epistasis).
- `[BioML]` Forecast later rounds of a directed-evolution experiment.
- `[BioML]` Choose enzyme designs (e.g. amylase) meeting both stability and activity floors.
- `[BioML]` Rank functional variants of unseen enzyme families (few-label transfer).
- `[BioML]` Predict folding and multi-partner binding at withheld residues, picking variants that keep one partner and drop another. [Task details](https://www.frontierbioml.com/tasks/t22.html#about-title)

#### 3. Structural biology

All of these are already [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) tasks, so use them as examples, not as your task.

- `[BioML]` Predict antibody epitopes on new antigens.
- `[BioComputation / BioML]` Score antibody–antigen docking poses so the top pick is near-native. [Task details](https://www.frontierbioml.com/tasks/t09.html#about-title)
- `[BioComputation / BioML]` Rank docked 3D poses of small molecules on a target protein.
- `[BioML]` Pick trustworthy poses from noisy co-folding ensembles (AlphaFold/Boltz/Chai).
- `[BioML]` Match T-cell receptors (TCRs) to unseen peptides.

#### 4. Designed binders

All of these are already [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) tasks, so use them as examples, not as your task.

- `[BioML]` Triage de novo CAR binders in a T-cell activation screen.
- `[BioML / BioResearch]` Allocate 100 lab test slots across unseen targets with calibrated hit-rate forecasts.
- `[BioComputation / BioML]` Predict a second lab's binding outcome directly from raw binding curves.
- `[BioML / BioResearch]` Run a 3-round budgeted screening campaign (e.g. 700 reveals), then select a final passing panel. [Task details](https://www.frontierbioml.com/tasks/t25.html#about-title)

#### 5. Functional genomics & CRISPR

All of these are already [FrontierBioML](https://www.frontierbioml.com/index.html#coverage) tasks, so use them as examples, not as your task.

- `[BioML]` Repair planted data faults and predict single + pairwise gene perturbation responses.
- `[BioML]` Freeze unlabeled cell encoders, fix swapped labels, flag failed guides, and pick follow-ups.
- `[BioComputation / BioML]` Infer multi-step gene regulatory networks from knock-down experiments.
- `[BioML]` Forecast cancer gene dependencies in unseen cancer types while avoiding sparsely measured genes.

#### 6. Small-molecule chemistry & ADMET

- `[BioML]` Predict potency + ADMET (solubility, permeability, hERG) across unseen chemical scaffolds and pick a diverse lead panel.
- `[BioComputation / BioML]` Detect assay-interference artifacts (PAINS/aggregation) and activity cliffs in noisy HTS data.
- `[BioComputation]` Calibrate IC50/Ki measurements across labs/assays.
- `[BioML / BioResearch]` Select a follow-up synthesis batch under toxicity and synthetic-accessibility floors.

#### 7. RNA & gene regulation

- `[BioML / Bioinformatics]` Rank CRISPR guide RNAs or siRNA/ASO candidates balancing on-target efficacy against off-target risk.
- `[BioML]` Predict promoter/enhancer activity or splicing shifts on held-out chromosomes or unseen cell types.
- `[BioML]` Optimize mRNA stability/expression from noisy reporter libraries.

#### 8. Single-cell & spatial multi-omics

- `[Bioinformatics / BioML]` Clean swapped donor IDs, doublets, and ambient RNA before predicting drug/perturbation response on unseen donors.
- `[BioML]` Align scRNA + ATAC or proteomics across held-out batches.
- `[Bioinformatics / BioML]` Select a compact spatial or disease-signature gene panel under a probe budget.

#### 9. Clinical & human genetics

Use de-identified or public data only.

- `[BioML]` Calibrate pathogenicity probabilities for variants of uncertain significance (VUS) on held-out genes.
- `[BioML]` Pick a compact biomarker panel predicting treatment response on a held-out cohort with missingness and batch shifts.
- `[BioComputation]` Fine-map causal variants from GWAS summary statistics and LD matrices.

#### 10. Bioimaging, proteomics & bio workflows

- `[BioML]` Triage microscopy / Cell Painting profiles across unseen plates to identify mechanism of action.
- `[Bioinformatics]` Repair sample swaps and normalization drift in mass-spec proteomics/metabolomics.
- `[Bioinformatics]` Debug a broken RNA-seq or variant-calling pipeline so ground-truth calls recover without breaking clean samples.
- `[Bioinformatics / BioComputation]` Chain local bio tools (homology search → structural scoring → ranking) within a compute budget.

#### 11. Classical bioinformatics & construct design

- `[Bioinformatics]` Run/debug RNA-seq differential expression and enrichment with batch confounding and FDR control.
- `[Bioinformatics]` Fix real-world bio bugs (0-based BED vs. 1-based VCF, `hg19`/`hg38` mismatches, PDB-vs-UniProt numbering offsets, Excel-mangled gene symbols).
- `[Bioinformatics]` Perform MSA/HMMER annotation or phylogenetic/recombination QC.
- `[Bioinformatics / BioComputation]` Design PCR primers, Gibson/Golden Gate assemblies, or codon-optimized constructs satisfying exact Tm/GC/hairpin/restriction-site rules.

#### 12. Biostatistics, experimental design & mechanistic modeling

- `[BioComputation]` Design statistically powered, batch-balanced plate layouts and controls under a budget.
- `[BioComputation]` Fit noisy dose-response (IC50/EC50), enzyme (Km/kcat), SPR/BLI binding kinetics, or PK/PD models with outliers and saturation.
- `[BioComputation]` Predict metabolic knockouts via Flux Balance Analysis (FBA) or parameterize pathway ODEs.
- `[BioComputation]` Analyze MD trajectories (RMSD/RMSF, conformational states, pocket stability) or resolve Simpson's paradox/confounders.

#### 13. Assay troubleshooting & research decisions

- `[BioResearch]` Diagnose why an experiment failed from raw instrument readouts, control wells, and logs (reagent swap, cross-contamination, hook effect, degraded sample) and flag salvageable samples.
- `[BioResearch]` Reconcile conflicting biochemical, cellular, and toxicity assays to separate real hits from artifacts.
- `[BioResearch]` Prioritize targets by synthesizing literature (PubMed/abstracts) and omics evidence.
- `[BioResearch]` Allocate budget across cheap vs. orthogonal assays (including knowing when to stop or pivot).

---

### Ideas to make a task harder

If a frontier model solves your first draft too easily, use these six levers to add realistic medium-to-long-horizon difficulty (applicable to any track—`BioML`, `Bioinformatics`, `BioComputation`, or `BioResearch`):

1. **Chain coupled stages** — don't hand the agent a pre-cleaned CSV; require raw QC/repair → modeling or analysis → constrained decision, so an upstream mistake silently poisons downstream results unless caught and fixed.
2. **Add plausible-but-wrong first hypotheses** — structure the data so the obvious naive approach runs cleanly and looks good on surface metrics (e.g. random CV or top-line averages), but fails when checked against controls, subgroups, or orthogonal assays—forcing falsification and backtracking.
3. **Add budgeted multi-round feedback** — instead of giving all labels upfront, provide a reveal tool backed by an isolated service or non-agent-readable store (never a plain file readable by `user = "agent"`) that reveals a limited budget of assay/lab results across 2–3 rounds (or multiple assays with different cost/noise trade-offs), requiring planning and pivoting when a hypothesis fails.
4. **Tighten coupled multi-objective constraints** — design trade-offs where no single greedy pass works (e.g. affinity vs. developability vs. diversity caps, or oligo budget vs. orthogonal overhangs vs. hairpin rules), forcing iterative refinement.
5. **Require multi-source or codebase synthesis** — spread clues across multiple assays, file formats (`FASTQ`/`VCF`/PDB/logs), or a multi-module analysis repo with conflicting IDs/units so systematic investigation is needed.
6. **Test multi-regime OOD robustness** — evaluate held-out performance across more than one shift at once (e.g. both withheld residues *and* unseen double mutations, or low- and high-mutation datasets), forcing the agent to stress-test and adapt its method.

*Avoid "fake" difficulty:* don't add repetitive busywork (repeating one trivial step on 50 identical files), slow CPU wait loops with few real decisions, or vague/undocumented output formats.

---

Questions? Reply to the message that brought you here.
