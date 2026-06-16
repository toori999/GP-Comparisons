source(file.path("reproducible", "R", "utils", "paths.R"))

use_local_lib()

required <- c("DiceKriging", "scam", "mgcv", "bsamGP", "lineqGPR", "mBART")
status <- lapply(required, function(pkg) {
  available <- requireNamespace(pkg, quietly = TRUE)
  data.frame(
    package = pkg,
    available = available,
    version = if (available) as.character(utils::packageVersion(pkg)) else NA_character_,
    path = if (available) find.package(pkg) else NA_character_,
    stringsAsFactors = FALSE
  )
})

status <- do.call(rbind, status)
print(status, row.names = FALSE)

cat("\nToolchain:\n")
cat("R: ", R.version.string, "\n", sep = "")
cat("make: ", Sys.which("make"), "\n", sep = "")
cat("gcc: ", Sys.which("gcc"), "\n", sep = "")
cat("g++: ", Sys.which("g++"), "\n", sep = "")

if (!all(status$available)) {
  stop("Some required packages are missing. Run reproducible/setup/install_R_packages.R.", call. = FALSE)
}
if (status$version[status$package == "lineqGPR"] != "0.3.0") {
  stop("lineqGPR must be version 0.3.0.", call. = FALSE)
}

cat("\nEnvironment check passed.\n")

