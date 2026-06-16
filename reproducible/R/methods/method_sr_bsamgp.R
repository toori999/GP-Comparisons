fit_predict_sr <- function(train, test, shape = c("Increasing", "Ushape"), control = list()) {
  if (!requireNamespace("bsamGP", quietly = TRUE)) {
    stop("Package 'bsamGP' is required for SR/HST method.", call. = FALSE)
  }
  suppressPackageStartupMessages(library(bsamGP))
  shape <- match.arg(shape)
  nbasis <- if (is.null(control$nbasis)) 50 else control$nbasis
  alpha <- if (is.null(control$alpha)) 0.05 else control$alpha
  seed <- if (is.null(control$seed)) 2025 else control$seed
  observation_noise <- isTRUE(control$observation_noise)
  set.seed(seed)
  t0 <- proc.time()[["elapsed"]]
  x <- as.numeric(train$x)
  y <- as.numeric(train$y)
  xt <- as.numeric(test$x)
  fit <- bsar(y ~ fs(x), nbasis = nbasis, shape = shape, spm.adequacy = TRUE)
  pred <- predict(fit, newnp = data.frame(x = xt), alpha = alpha,
                  HPD = TRUE,
                  type = if (observation_noise) "response" else "mean")
  mean <- as.numeric(pred$yhat$mean)
  lo <- as.numeric(pred$yhat$lower)
  hi <- as.numeric(pred$yhat$upper)
  sd <- pmax((hi - lo) / (2 * qnorm(1 - alpha / 2)), 1e-12)
  prediction_result(
    mean = mean,
    lo = lo,
    hi = hi,
    sd = sd,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = if (observation_noise) "hpd_response_band" else "hpd_latent_band",
    model = fit
  )
}
