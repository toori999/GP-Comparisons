fit_predict_gp <- function(train, test, control = list()) {
  if (!requireNamespace("DiceKriging", quietly = TRUE)) {
    stop("Package 'DiceKriging' is required for GP baseline.", call. = FALSE)
  }
  feature_cols <- setdiff(intersect(names(train), names(test)), c("y", "y_true"))
  if (length(feature_cols) == 0) {
    stop("No shared feature columns found for GP baseline.", call. = FALSE)
  }
  train_x <- as.data.frame(lapply(train[feature_cols], as.numeric))
  test_x <- as.data.frame(lapply(test[feature_cols], as.numeric))
  names(train_x) <- feature_cols
  names(test_x) <- feature_cols
  nugget_estim <- if (is.null(control$nugget_estim)) TRUE else control$nugget_estim
  var_floor <- if (is.null(control$var_floor)) 1e-6 else control$var_floor
  n_starts <- if (is.null(control$n_starts)) 10L else as.integer(control$n_starts)
  n_starts <- max(1L, n_starts)
  seed <- if (is.null(control$seed)) 2025L else as.integer(control$seed)

  old_seed <- if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
    get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  } else {
    NULL
  }
  on.exit({
    if (is.null(old_seed)) {
      if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
        rm(".Random.seed", envir = .GlobalEnv)
      }
    } else {
      assign(".Random.seed", old_seed, envir = .GlobalEnv)
    }
  }, add = TRUE)

  t0 <- proc.time()[["elapsed"]]
  fit_one <- function(start_seed) {
    set.seed(start_seed)
    DiceKriging::km(
      formula = ~1,
      design = train_x,
      response = as.numeric(train$y),
      covtype = "gauss",
      control = list(trace = FALSE),
      nugget.estim = nugget_estim
    )
  }
  fits <- vector("list", n_starts)
  log_liks <- rep(-Inf, n_starts)
  for (i in seq_len(n_starts)) {
    fits[[i]] <- tryCatch(fit_one(seed + i - 1L), error = function(e) NULL)
    if (!is.null(fits[[i]])) {
      log_liks[[i]] <- tryCatch(as.numeric(logLik(fits[[i]])), error = function(e) -Inf)
    }
  }
  best <- which.max(log_liks)
  fit <- fits[[best]]
  if (is.null(fit)) stop("All GP baseline optimization starts failed.", call. = FALSE)

  pr <- DiceKriging::predict.km(
    fit,
    newdata = test_x,
    type = "UK",
    se.compute = TRUE,
    checkNames = FALSE
  )
  sd <- sqrt(pmax(as.numeric(pr$sd)^2, var_floor))
  band <- normal_interval(as.numeric(pr$mean), sd)
  prediction_result(
    mean = pr$mean,
    lo = band$lo,
    hi = band$hi,
    sd = sd,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = "gp_predictive",
    model = fit
  )
}
