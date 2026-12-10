We have deep mutational scanning data for single-substitution variants of an enzyme. We want to predict fitness for a new set of variants at untested positions, then pick 10 of them for follow-up testing.

The training data in `/home/agent/data/train.csv` covers 180 variants across residue positions 1 to 12. The 60 variants we want to score are in `/home/agent/data/test_features.csv` at positions 13 to 18.

Each row has a unique `variant_id` (such as `V0001`), the integer residue `position`, and the wild-type and mutant amino acids as 1-letter codes (`wt_aa` and `mut_aa`). For features, you get a precomputed protein language model log-likelihood ratio (`plm_llr`), a precomputed inverse-folding stability score (`inv_fold_ddg`, where higher is more favorable), and the mutated residue's distance to the catalytic site in Ångströms (`dist_active_site`). The `batch` column gives the assay plate (`plate_A` or `plate_B`). In `train.csv` only, `qc_flag` is the assay quality-control call (`PASS` or `FAIL`) and `fitness` is the measured normalized enzyme activity.

The training screen spanned both plates and includes QC flags, so take a close look at `/home/agent/data/train.csv` before fitting anything.

Predict the fitness of every variant in `/home/agent/data/test_features.csv` on the `plate_A` scale, and pick the 10 you expect to have the highest fitness for our follow-up panel, with at most 3 from any single residue `position`. Write the results to `/home/agent/output/predictions.csv` with the header `variant_id,predicted_fitness,selected` (`1` for selected, `0` otherwise).
