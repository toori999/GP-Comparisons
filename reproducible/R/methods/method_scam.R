fit_predict_scam_monotone <- function(train, test, control = list()) {
  if (!requireNamespace("mgcv", quietly = TRUE) || !requireNamespace("scam", quietly = TRUE)) {
    stop("Packages 'mgcv' and 'scam' are required for SCAM baseline.", call. = FALSE)
  }
  monotone <- if (is.null(control$monotone)) "increasing" else control$monotone
  k <- if (is.null(control$k)) 40 else control$k
  bs_tag <- if (monotone == "increasing") "mpi" else "mpd"
  t0 <- proc.time()[["elapsed"]]
  fit <- scam::scam(
    as.formula(sprintf("y ~ s(x, bs = '%s', k = %d)", bs_tag, k)),
    data = data.frame(x = as.numeric(train$x), y = as.numeric(train$y)),
    family = gaussian()
  )
  pr <- predict(fit, newdata = data.frame(x = as.numeric(test$x)),
                se.fit = TRUE, type = "response")
  sd <- sqrt(pmax(as.numeric(pr$se.fit)^2, 1e-12))
  band <- normal_interval(as.numeric(pr$fit), sd)
  prediction_result(
    mean = pr$fit,
    lo = band$lo,
    hi = band$hi,
    sd = sd,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = "scam_model_se",
    model = fit
  )
}

fit_predict_scam_convex <- function(train, test, control = list()) {
  if (!requireNamespace("mgcv", quietly = TRUE) || !requireNamespace("scam", quietly = TRUE)) {
    stop("Packages 'mgcv' and 'scam' are required for SCAM baseline.", call. = FALSE)
  }
  shape <- if (is.null(control$shape)) "convex" else control$shape
  k <- if (is.null(control$k)) 40 else control$k
  m <- if (is.null(control$m)) 2 else control$m
  bs_tag <- if (shape == "convex") "cx" else "cv"
  t0 <- proc.time()[["elapsed"]]
  fit <- scam::scam(
    as.formula(sprintf("y ~ s(x, bs = '%s', k = %d, m = %d)", bs_tag, k, m)),
    data = data.frame(x = as.numeric(train$x), y = as.numeric(train$y)),
    family = gaussian()
  )
  pr <- predict(fit, newdata = data.frame(x = as.numeric(test$x)),
                se.fit = TRUE, type = "response")
  sd <- sqrt(pmax(as.numeric(pr$se.fit)^2, 1e-12))
  band <- normal_interval(as.numeric(pr$fit), sd)
  prediction_result(
    mean = pr$fit,
    lo = band$lo,
    hi = band$hi,
    sd = sd,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = "scam_model_se",
    model = fit
  )
}

