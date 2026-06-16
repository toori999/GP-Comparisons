fit_predict_iso <- function(train, test, control = list()) {
  increasing <- if (is.null(control$increasing)) TRUE else control$increasing
  bandwidth <- control$bandwidth
  min_neff <- if (is.null(control$min_neff)) 5 else control$min_neff
  t0 <- proc.time()[["elapsed"]]
  x <- as.numeric(train$x)
  y <- as.numeric(train$y)
  xt <- as.numeric(test$x)
  y_fit <- if (increasing) y else -y
  ord <- order(x)
  iso <- stats::isoreg(x[ord], y_fit[ord])
  f_step <- stats::approxfun(x[ord], iso$yf, method = "constant", f = 1, rule = 2)
  mean_train <- f_step(x)
  if (!increasing) mean_train <- -mean_train
  sigma_hat <- sqrt(max(mean((y - mean_train)^2), 1e-12))

  mean <- f_step(xt)
  if (!increasing) mean <- -mean
  if (is.null(bandwidth)) {
    rng <- diff(range(x))
    bw0 <- stats::bw.nrd0(x)
    bandwidth <- max(min(bw0, 0.25 * rng), 0.02 * rng)
  }
  se <- vapply(xt, function(x0) {
    w <- exp(-0.5 * ((x - x0) / bandwidth)^2)
    neff <- sum(w)
    if (!is.finite(neff) || neff < min_neff) neff <- min_neff
    sigma_hat / sqrt(neff)
  }, numeric(1))
  sd <- sqrt(pmax(se^2, 1e-12))
  band <- normal_interval(mean, sd)

  prediction_result(
    mean = mean,
    lo = band$lo,
    hi = band$hi,
    sd = sd,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = "local_residual_band",
    model = iso
  )
}
