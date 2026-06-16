source(file.path("reproducible", "R", "utils", "paths.R"))

root <- repro_root()
required_files <- c(
  "README.md",
  "config/experiment_manifest.csv",
  "docs/experiment_manifest.md",
  "third_party/lineqGPR_0.3.0.tar.gz",
  "data/real/cars-mbart.csv",
  "setup/install_R_packages.R",
  "setup/check_environment.R",
  "scripts/run_smoke.R",
  "scripts/run_all_R_simulations.R",
  "scripts/run_real_data_R.R",
  "scripts/make_summary_tables.R",
  "matlab/scripts/check_matlab_environment.m",
  "matlab/scripts/run_matlab_smoke.m",
  "matlab/scripts/run_all_matlab_simulations.m",
  "matlab/scripts/run_real_data_matlab.m",
  "R/methods/method_gp.R",
  "R/methods/method_iso.R",
  "R/methods/method_scam.R",
  "R/methods/method_mbart.R",
  "R/methods/method_bf_lineqgpr.R",
  "R/methods/method_sr_bsamgp.R",
  "matlab/methods/IP.m",
  "matlab/methods/IP_2D.m",
  "matlab/methods/GP_2D.m",
  "matlab/methods/CGP_monotone.m",
  "matlab/methods/CGP_convex.m",
  "matlab/methods/CGP_2D_monotone.m"
)

paths <- file.path(root, required_files)
missing <- required_files[!file.exists(paths)]
if (length(missing) > 0) {
  stop("Missing reproducible file(s):\n", paste("-", missing, collapse = "\n"),
       call. = FALSE)
}

manifest <- read.csv(file.path(root, "config", "experiment_manifest.csv"),
                     check.names = FALSE)
required_cols <- c("manuscript_section", "language", "runner", "default_methods",
                   "data_source", "output_prefix", "default_repetitions", "notes")
missing_cols <- setdiff(required_cols, names(manifest))
if (length(missing_cols) > 0) {
  stop("Manifest is missing column(s): ", paste(missing_cols, collapse = ", "),
       call. = FALSE)
}

cat("Reproducible layout check passed.\n")
cat("Root: ", root, "\n", sep = "")
cat("Manifest rows: ", nrow(manifest), "\n", sep = "")
