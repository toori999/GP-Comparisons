normal_interval <- function(mean, sd, level = 0.95) {
  z <- qnorm(1 - (1 - level) / 2)
  list(lo = mean - z * sd, hi = mean + z * sd)
}

compute_metrics <- function(pred, y_true) {
  y_true <- as.numeric(y_true)
  mean <- as.numeric(pred$mean)
  mse <- mean((mean - y_true)^2)
  has_uq <- !is.null(pred$lo) && !is.null(pred$hi) &&
    all(is.finite(pred$lo)) && all(is.finite(pred$hi))
  if (!has_uq) {
    return(list(MSE = mse, NLPD = NA_real_, Coverage = NA_real_, Width = NA_real_))
  }
  lo <- as.numeric(pred$lo)
  hi <- as.numeric(pred$hi)
  sd <- pred$sd
  if (is.null(sd)) sd <- pmax((hi - lo) / (2 * qnorm(0.975)), 1e-12)
  sd <- pmax(as.numeric(sd), 1e-12)
  list(
    MSE = mse,
    NLPD = -mean(dnorm(y_true, mean = mean, sd = sd, log = TRUE)),
    Coverage = mean(y_true >= lo & y_true <= hi),
    Width = mean(hi - lo)
  )
}

prediction_result <- function(mean, lo = NULL, hi = NULL, sd = NULL, draws = NULL,
                              time = NA_real_, uq_type = "none", model = NULL) {
  list(mean = as.numeric(mean), lo = lo, hi = hi, sd = sd, draws = draws,
       time = as.numeric(time), uq_type = uq_type, model = model)
}

