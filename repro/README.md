# Reproducibility Layer

This directory maps manuscript artifacts to local scripts and result files.

- `config/artifact_manifest.csv` records which script and output file support each table or figure.
- `config/manual_summary_overrides.csv` stores monotone baseline rows used to generate the manuscript tables when generated run CSVs are absent. The GP rows use a fixed-seed 10-start `DiceKriging` rerun to avoid single-start optimizer instability, and the MBART rows use the fixed-seed standardized `mBART::monbart` rerun.
- `config/manual_surface.csv` stores fallback 2D summary values. After rerunning `GP_real_2D.m`, `IP_real_2D.m`, `CGP_real_2D.m`, and `BF_monotone_2d.R`, these are superseded by `results_2d/*_surface_runs.csv`.
- `scripts/make_paper_artifacts.R` regenerates LaTeX table fragments in `outputs/tables/` and copies known figure files into `outputs/figures/`.
- BF/AGP results should be run with `lineqGPR` version 0.3.0. The pinned
  source archive is stored at
  `reproducible/third_party/lineqGPR_0.3.0.tar.gz`; the setup script installs
  it into the active R library.

Run from the repository root:

```powershell
Rscript repro/scripts/make_paper_artifacts.R
```

The manuscript tables prefer generated CSVs under
`reproducible/outputs/summaries/` when available; manual rows are fallback
values for methods that have not been regenerated in the current output layout.
