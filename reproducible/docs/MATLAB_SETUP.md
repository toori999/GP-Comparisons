# MATLAB Toolbox Setup

The MATLAB-side simulations (IP and CGP methods) require two external toolboxes
that are not redistributed here. Place them under
`reproducible/third_party/matlab/` or provide them through the optional
environment variable described below.

## Required Toolboxes

### CGP (Constrained Gaussian Process)

The CGP MATLAB implementation is from the paper:

> López-Lopera, A.F., Bachoc, F., Durrande, N., Rullière, D., Rohmer, J. and
> Idier, J. (2019). Finite-dimensional Gaussian approximation with linear
> inequality constraints. *SIAM/ASA Journal on Uncertainty Quantification*.

Place the toolbox folder at:

```
reproducible/third_party/matlab/CGP/
```

The folder should contain `Gibbs_MultivariateGP_CGP.m` and supporting files.

### GPstuff

GPstuff is used as the GP library underpinning IP. Download from:

> https://github.com/gpstuff-dev/gpstuff

or from the project page at Aalto University. The version used in this paper is
GPstuff 4.7. Place it at:

```
reproducible/third_party/matlab/gpstuff/
```

Run `matlab_install.m` inside the gpstuff folder once after placing it.

## Optional External Toolbox Root

If `third_party/matlab/CGP` or `third_party/matlab/gpstuff` do not exist, set
`GP_COMPARISON_MATLAB_TOOLBOX_ROOT` to a directory containing the toolbox
folders:

```
GP_COMPARISON_MATLAB_TOOLBOX_ROOT/
  CGP/
  gpstuff/
```

The setup script (`matlab/utils/setup_repro_paths.m`) checks this external root
after checking `reproducible/third_party/matlab/`.

## Verifying the Setup

From the repository root:

```sh
matlab -batch "run('reproducible/matlab/scripts/check_matlab_environment.m')"
```

This prints the resolved paths for each toolbox and confirms that the key
MATLAB functions (`IP`, `CGP_monotone`, `CGP_convex`) are on the path.
