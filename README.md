# Computational Comparison of Shape-Constrained Gaussian Processes

This repository contains the anonymized reproducibility package for the TAS
submission. It includes the code, data, environment checks, and lightweight
table artifacts needed to reproduce the reported experiments. Manuscript source
files are intentionally not included in this anonymous code repository.

## Main Contents

- `reproducible/`: primary reproducibility layer for R and MATLAB experiments.
- `repro/`: lightweight artifact layer that regenerates manuscript table
  fragments from reproducible outputs.
- `LICENSE` and `.gitignore`: repository metadata and local-output exclusions.

## Quick Checks

From the repository root:

```sh
Rscript reproducible/setup/check_environment.R
Rscript reproducible/scripts/check_reproducible_layout.R
Rscript reproducible/scripts/run_smoke.R
```

The full simulations are more expensive. See `reproducible/README.md` for the
R and MATLAB commands used to regenerate the reported results.

## MATLAB Dependencies

The MATLAB IP and CGP experiments require external GPstuff and CGP toolboxes.
They are not redistributed here; setup instructions are in
`reproducible/docs/MATLAB_SETUP.md`.
