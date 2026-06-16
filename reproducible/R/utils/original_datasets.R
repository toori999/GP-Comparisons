original_dataset_root <- function() {
  root <- Sys.getenv("GP_COMPARISON_ORIGINAL_DATA_ROOT", unset = "")
  if (nzchar(root)) return(normalizePath(root, winslash = "/", mustWork = FALSE))
  file.path(repo_root(), "external", "original-data")
}

original_1d_dataset_dir <- function(func_name) {
  dirs <- c(
    sine = "datasets_sine",
    sigmoid = "datasets_sigmoid",
    stepwise_monotone = "datasets_stepwise_monotone",
    cosh = "datasets_cosh",
    parabola = "datasets_parabola",
    stepwise_convex = "datasets_stepwise_convex"
  )
  out <- dirs[[func_name]]
  if (is.null(out)) stop("No original 1D dataset is mapped for: ", func_name, call. = FALSE)
  out
}

read_original_1d_dataset <- function(func_name, run) {
  data_dir <- file.path(original_dataset_root(), original_1d_dataset_dir(func_name))
  train_path <- file.path(data_dir, sprintf("train_run%02d.csv", run))
  test_path <- file.path(data_dir, "test_grid.csv")
  if (!file.exists(train_path)) stop("Missing original training file: ", train_path, call. = FALSE)
  if (!file.exists(test_path)) stop("Missing original test file: ", test_path, call. = FALSE)

  train <- read.csv(train_path, check.names = FALSE)
  test <- read.csv(test_path, check.names = FALSE)
  list(
    train = data.frame(x = as.numeric(train$x), y = as.numeric(train$y)),
    test = data.frame(x = as.numeric(test$xt), y_true = as.numeric(test$y_true))
  )
}

read_original_crash_2d_dataset <- function() {
  bundled_dir <- file.path(repro_root(), "data", "2d")
  fallback_dir <- original_dataset_root()
  resolve_path <- function(filename) {
    p <- file.path(bundled_dir, filename)
    if (file.exists(p)) return(p)
    file.path(fallback_dir, filename)
  }
  train_path <- resolve_path("gp_crash_train.csv")
  test_path  <- resolve_path("gp_crash_test.csv")
  if (!file.exists(train_path)) stop("Missing original 2D training file: ", train_path, call. = FALSE)
  if (!file.exists(test_path)) stop("Missing original 2D test file: ", test_path, call. = FALSE)

  read_crash_csv <- function(path, expected_names) {
    first <- readLines(path, n = 1, warn = FALSE)
    has_header <- grepl("[A-Za-z]", first)
    dat <- read.csv(path, header = has_header, check.names = FALSE)
    if (!has_header) names(dat) <- expected_names
    if (ncol(dat) != length(expected_names)) {
      stop("Expected ", length(expected_names), " columns in ", path, call. = FALSE)
    }
    names(dat) <- expected_names
    as.data.frame(lapply(dat, as.numeric), check.names = FALSE)
  }

  train <- read_crash_csv(train_path, c("y2", "y3", "x1_unit", "x2_unit", "z_true", "z_obs"))
  test <- read_crash_csv(test_path, c("y2", "y3", "x1_unit", "x2_unit", "z_true", "z_pred_gp"))

  list(
    train = data.frame(
      y2 = train$y2,
      y3 = train$y3,
      x1 = train$x1_unit,
      x2 = 1 - train$x2_unit,
      y = train$z_obs,
      z_true = train$z_true
    ),
    test = data.frame(
      y2 = test$y2,
      y3 = test$y3,
      x1 = test$x1_unit,
      x2 = 1 - test$x2_unit,
      y_true = test$z_true
    )
  )
}
