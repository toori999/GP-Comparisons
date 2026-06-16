# Experiment Manifest

This file maps the manuscript experiments to the reproducible code. Generated
simulation data are not committed; runners create them in memory and write only
results under `outputs/`.

| Manuscript section | Language | Runner | Methods | Data source | Output prefix |
|---|---|---|---|---|---|
| Section 3.2 | R | `scripts/run_all_R_simulations.R` | GP, ISO, SCAM, MBART, BF, SR | `R/utils/data_generators.R` | `section3_2_monotone_1d` |
| Section 3.2 | MATLAB | `matlab/scripts/run_all_matlab_simulations.m` | IP, CGP | `matlab/utils/draw_monotone_dataset.m` | `section3_2_monotone_1d_matlab` |
| Section 3.3 | R | `scripts/run_all_R_simulations.R` | GP, SCAM, BF, SR | `R/utils/data_generators.R` | `section3_3_convex_1d` |
| Section 3.3 | MATLAB | `matlab/scripts/run_all_matlab_simulations.m` | CGP | `matlab/utils/draw_convex_dataset.m` | `section3_3_convex_1d_matlab` |
| Section 3.4 | R | `scripts/run_all_R_simulations.R` | GP, BF | `R/utils/data_generators.R` | `section3_4_2d_surface` |
| Section 3.4 | MATLAB | `matlab/scripts/run_all_matlab_simulations.m` | GP, IP, CGP | `matlab/utils/draw_crash_2d_dataset.m` | `section3_4_2d_surface_matlab` |
| Section 4 | R | `scripts/run_real_data_R.R` | GP, SR, BF | `data/real/cars-mbart.csv` | `section4_real_data` |
| Section 4 | MATLAB | `matlab/scripts/run_real_data_matlab.m` | IP, CGP | `data/real/cars-mbart.csv` | `section4_real_data_matlab` |

The same information is also available in
`config/experiment_manifest.csv` for machine-readable checks.

## Output Files

Each output prefix produces up to three CSV files:

- `outputs/raw/<prefix>_runs.csv`: per-replication or per-fold metrics.
- `outputs/summaries/<prefix>_summary.csv`: mean and standard deviation by
  function, method, and uncertainty type.
- `outputs/predictions/<prefix>_predictions.csv`: prediction curves or held-out
  predictions when enabled.

After running experiments, use:

```powershell
Rscript reproducible/scripts/make_summary_tables.R
```

This writes markdown summaries to `outputs/tables/`.

## Smoke Versus Manuscript Runs

Smoke scripts are interface checks, not manuscript results.

- `scripts/run_smoke.R` uses one replication and small BF, mBART, SR, and SCAM
  settings.
- `matlab/scripts/run_matlab_smoke.m` uses IP plus a deliberately short 2D CGP
  configuration.

Manuscript runs use the section runners and their defaults. MATLAB CGP is the
slowest part because the original 1D CGP code uses long Gibbs chains.
