# Reproducible Code for GP Shape-Constraint Comparison

This folder is a clean reproducibility layer. It separates model implementations
from experiment runners and avoids committing generated simulation data.

## Layout

- `R/methods/`: method wrappers. These functions do not read or write files.
- `R/utils/`: data generation, metrics, summarization, and path helpers.
- `matlab/methods/`: MATLAB IP/CGP method wrappers.
- `matlab/utils/`: MATLAB path, output, and data-generation helpers.
- `experiments/`: runners organized by manuscript section.
- `matlab/experiments/`: MATLAB runners organized by manuscript section.
- `data/real/`: real datasets used by Section 4.
- `outputs/`: generated results. This directory is ignored by git.
- `third_party/`: source archives needed for pinned non-CRAN dependencies.
- `docs/experiment_manifest.md`: manuscript section to script/output mapping.
- `docs/MATLAB_SETUP.md`: instructions for installing the required MATLAB toolboxes.
- `docs/DATA_SOURCES.md`: description of all datasets used.
- `config/experiment_manifest.csv`: machine-readable version of that mapping.

## Setup

From the repository root:

```sh
Rscript reproducible/setup/install_R_packages.R
Rscript reproducible/setup/check_environment.R
Rscript reproducible/scripts/check_reproducible_layout.R
```

The BF/AGP implementation is pinned to `lineqGPR 0.3.0` from
`third_party/lineqGPR_0.3.0.tar.gz`. The mBART implementation is pinned to
`remcc/mBART_shlib`, subdirectory `mBART`, commit
`3761a820e25f07debddfa460ffedc596eee4df82`.

For MATLAB methods, the scripts look for external toolboxes in this order:

1. `third_party/matlab/CGP` and `third_party/matlab/gpstuff`
2. folders under the optional `GP_COMPARISON_MATLAB_TOOLBOX_ROOT` environment
   variable

The toolbox folders are ignored by git. See `docs/MATLAB_SETUP.md` for download
links and placement instructions.

Check MATLAB paths with:

```sh
matlab -batch "run('reproducible/matlab/scripts/check_matlab_environment.m')"
```

## Run Simulations

Run the R-side simulation methods for Sections 3.2, 3.3, and the R-side
portion of Section 3.4:

```sh
Rscript reproducible/scripts/run_all_R_simulations.R
```

For a quick smoke test:

```sh
Rscript reproducible/scripts/run_smoke.R
```

Run the MATLAB-side simulations for IP/CGP, including the 2D Section 3.4
runner, with:

```sh
matlab -batch "run('reproducible/matlab/scripts/run_all_matlab_simulations.m')"
```

The full MATLAB CGP runs are much slower because the original CGP functions use
long Gibbs runs. For a quick MATLAB smoke test, including a deliberately short
2D CGP run:

```sh
matlab -batch "run('reproducible/matlab/scripts/run_matlab_smoke.m')"
```

The runners generate simulation data in memory, run the methods, and write:

- `outputs/raw/`: per-replication metrics.
- `outputs/summaries/`: mean and standard deviation summaries.
- `outputs/predictions/`: optional prediction curves.

ISO uses the same local residual band construction as the legacy isotonic
baseline, so MSE, NLPD, coverage, width, and time are all reported.

The standard GP baseline uses fixed seeds and 10 manual `DiceKriging` starts by
default. This avoids the unstable single-start likelihood optima observed in
the legacy scripts while keeping the model itself unchanged. For the 2D MATLAB
original-data comparison, the wrapper replays the original `rng(42)` data
generation in full precision instead of loading the CSV side products, because
the near-noiseless GP extrapolation is sensitive to CSV rounding.

The R-side 2D runner defaults to BF/AGP only. If the R `DiceKriging` GP is
explicitly requested, it is written as `GP_R_AUX`; the manuscript's 2D GP
baseline is the MATLAB/GPML implementation.

After changing method code, refresh the affected cached outputs with:

```sh
Rscript reproducible/scripts/refresh_targeted_outputs.R
```

Pairwise tests and coverage diagnostics can be generated directly from
`reproducible/outputs/raw/` with:

```sh
Rscript reproducible/scripts/make_inference_stats.R original-data
```

The mapping from manuscript section to runner and output prefix is summarized in
`docs/experiment_manifest.md`.

## Run Real Data

The used-car data are stored at `data/real/cars-mbart.csv`. Run the R-side
real-data analysis with:

```sh
Rscript reproducible/scripts/run_real_data_R.R
```

This writes the same raw, summary, prediction, and figure outputs under
`outputs/`. The default R real-data runner covers GP, SR/HST, and BF/AGP. The
MATLAB real-data runner covers IP and CGP in the same output format.

Run the MATLAB-side real-data analysis with:

```sh
matlab -batch "run('reproducible/matlab/scripts/run_real_data_matlab.m')"
```
