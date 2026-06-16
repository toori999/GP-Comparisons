source(file.path("reproducible", "R", "utils", "load_repro.R"))

with_seed <- function(control, seed) {
  control <- if (is.null(control)) list() else control
  if (is.null(control$seed)) control$seed <- seed
  control
}

prediction_rows_real <- function(section, fold, method, x_display, y_true, pred) {
  data.frame(
    section = section,
    func = "used_car",
    run = fold,
    method = method,
    x = x_display,
    y_true = y_true,
    mean = pred$mean,
    lo = if (is.null(pred$lo)) NA_real_ else pred$lo,
    hi = if (is.null(pred$hi)) NA_real_ else pred$hi,
    UQ = pred$uq_type,
    stringsAsFactors = FALSE
  )
}

plot_real_data_bands <- function(x_all, y_all, pred_df, path) {
  colors <- c(GP = "#1f77b4", SR = "#2ca02c", BF = "#9467bd")
  grDevices::jpeg(path, width = 1800, height = 1100, res = 180, quality = 95)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::plot(
    x_all, y_all,
    pch = 16, cex = 0.45, col = grDevices::adjustcolor("gray55", 0.35),
    xlab = "Normalized mileage",
    ylab = "log price"
  )
  for (method in unique(pred_df$method)) {
    z <- pred_df[pred_df$method == method, ]
    z <- z[order(z$x), ]
    col <- colors[[method]]
    if (!all(is.na(z$lo)) && !all(is.na(z$hi))) {
      graphics::polygon(
        c(z$x, rev(z$x)),
        c(z$lo, rev(z$hi)),
        col = grDevices::adjustcolor(col, 0.14),
        border = NA
      )
    }
    graphics::lines(z$x, z$mean, col = col, lwd = 2)
  }
  graphics::legend("bottomleft", legend = unique(pred_df$method),
                   col = colors[unique(pred_df$method)], lwd = 2, bty = "n")
  graphics::grid()
}

run_section4_real_data_R <- function(
    data_path = file.path(repro_root(), "data", "real", "cars-mbart.csv"),
    methods = c("GP", "SR", "BF"),
    n_folds = 5,
    controls = list(),
    save_predictions = TRUE) {
  section <- "section4_real_data"
  ensure_output_dirs()
  if (!file.exists(data_path)) {
    stop("Real-data CSV not found: ", data_path, call. = FALSE)
  }

  dat <- read.csv(data_path)
  x_miles <- -as.numeric(dat$mileage)
  y <- log(as.numeric(dat$price))
  x01 <- (x_miles - min(x_miles)) / (max(x_miles) - min(x_miles))
  u01 <- 1 - x01

  set.seed(2025)
  n <- length(y)
  perm <- sample.int(n)
  fold_id <- integer(n)
  fold_id[perm] <- rep(seq_len(n_folds), length.out = n)

  runs <- list()
  preds <- list()
  k <- 1L
  p <- 1L

  for (fold in seq_len(n_folds)) {
    is_test <- fold_id == fold
    train <- data.frame(x = u01[!is_test], y = y[!is_test])
    test <- data.frame(x = u01[is_test], y_true = y[is_test])
    x_display <- x01[is_test]
    method_fits <- list()

    if ("GP" %in% methods) {
      gp_control <- with_seed(controls$GP, 230000L + fold * 100L)
      method_fits$GP <- fit_predict_gp(train, test, gp_control)
    }
    if ("SR" %in% methods) {
      sr_control <- with_seed(controls$SR, 100 + fold)
      if (is.null(sr_control$observation_noise)) sr_control$observation_noise <- TRUE
      method_fits$SR <- fit_predict_sr(
        train, test, "Increasing", sr_control
      )
    }
    if ("BF" %in% methods) {
      bf_control <- with_seed(controls$BF, 700 + fold)
      if (is.null(bf_control$observation_noise)) bf_control$observation_noise <- TRUE
      method_fits$BF <- fit_predict_bf(
        train, test, "monotonicity", bf_control
      )
    }

    for (method in names(method_fits)) {
      runs[[k]] <- run_record(section, "used_car", fold, method,
                              method_fits[[method]], test$y_true)
      k <- k + 1L
      if (save_predictions) {
        preds[[p]] <- prediction_rows_real(section, fold, method, x_display,
                                           test$y_true, method_fits[[method]])
        p <- p + 1L
      }
    }
    message(sprintf("used_car fold %02d/%02d done", fold, n_folds))
  }

  runs <- do.call(rbind, runs)
  predictions <- if (length(preds) > 0) do.call(rbind, preds) else NULL
  write_outputs(section, runs, predictions)
  if (!is.null(predictions)) {
    plot_real_data_bands(
      x01,
      y,
      predictions,
      file.path(repro_root(), "outputs", "figures", "car_data_bands_R.jpg")
    )
  }
  invisible(list(runs = runs, predictions = predictions))
}

if (sys.nframe() == 0) {
  run_section4_real_data_R()
}
