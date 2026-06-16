source(file.path("reproducible", "R", "utils", "paths.R"))

use_local_lib()

install_if_missing <- function(pkgs) {
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0) {
    install.packages(missing, lib = local_lib(), repos = "https://cloud.r-project.org")
  }
  still_missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(still_missing) > 0) {
    stop("Failed to install required package(s): ",
         paste(still_missing, collapse = ", "), call. = FALSE)
  }
}

cran_packages <- c(
  "remotes",
  "Rcpp",
  "DiceKriging",
  "scam",
  "bsamGP",
  "ggplot2",
  "plot3D",
  "viridis",
  "nloptr",
  "broom",
  "purrr",
  "mvtnorm",
  "quadprog",
  "Matrix",
  "TruncatedNormal"
)

install_if_missing(cran_packages)

lineq_tarball <- file.path(repro_root(), "third_party", "lineqGPR_0.3.0.tar.gz")
if (!requireNamespace("lineqGPR", quietly = TRUE) ||
    as.character(utils::packageVersion("lineqGPR")) != "0.3.0") {
  install.packages(lineq_tarball, lib = local_lib(), repos = NULL, type = "source")
}
if (!requireNamespace("lineqGPR", quietly = TRUE) ||
    as.character(utils::packageVersion("lineqGPR")) != "0.3.0") {
  stop("Failed to install lineqGPR 0.3.0 from third_party.", call. = FALSE)
}

if (!requireNamespace("mBART", quietly = TRUE)) {
  remotes::install_github(
    "remcc/mBART_shlib/mBART",
    ref = "3761a820e25f07debddfa460ffedc596eee4df82",
    lib = local_lib(),
    upgrade = "never",
    dependencies = FALSE
  )
}
if (!requireNamespace("mBART", quietly = TRUE)) {
  stop("Failed to install mBART from remcc/mBART_shlib.", call. = FALSE)
}

cat("Installed/checked packages in: ", normalizePath(local_lib(), winslash = "/"), "\n", sep = "")
