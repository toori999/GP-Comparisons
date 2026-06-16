source(file.path("reproducible", "R", "utils", "load_repro.R"))

prediction_rows <- function(section, func, run, method, test, pred) {
  data.frame(
    section = section,
    func = func,
    run = run,
    method = method,
    x = test$x,
    y_true = test$y_true,
    mean = pred$mean,
    lo = if (is.null(pred$lo)) NA_real_ else pred$lo,
    hi = if (is.null(pred$hi)) NA_real_ else pred$hi,
    UQ = pred$uq_type,
    stringsAsFactors = FALSE
  )
}

run_section3_3_convex_1d <- function(
    n_runs = 25,
    functions = c("cosh", "parabola", "stepwise_convex"),
    methods = c("GP", "SCAM", "BF", "SR"),
    controls = list(),
    save_predictions = TRUE,
    dataset_source = c("generated", "original"),
    section_id = NULL) {
  dataset_source <- match.arg(dataset_source)
  section <- if (is.null(section_id)) "section3_3_convex_1d" else section_id
  ensure_output_dirs()
  runs <- list()
  preds <- list()
  k <- 1L
  p <- 1L

  for (func in functions) {
    for (run in seq_len(n_runs)) {
      dat <- if (dataset_source == "original") {
        read_original_1d_dataset(func, run)
      } else {
        draw_convex_dataset(func, run)
      }
      train <- dat$train
      test <- dat$test
      method_fits <- list()

      if ("GP" %in% methods) {
        gp_control <- controls$GP
        if (is.null(gp_control)) gp_control <- list()
        if (is.null(gp_control$seed)) {
          func_index <- match(func, c("cosh", "parabola", "stepwise_convex"))
          if (is.na(func_index)) func_index <- match(func, functions)
          if (is.na(func_index)) stop("No deterministic GP seed index for: ", func, call. = FALSE)
          gp_control$seed <- 212500L + func_index * 1000L + run * 100L
        }
        method_fits$GP <- fit_predict_gp(train, test, gp_control)
      }
      if ("SCAM" %in% methods) {
        method_fits$SCAM <- fit_predict_scam_convex(train, test, controls$SCAM)
      }
      if ("BF" %in% methods) {
        method_fits$BF <- fit_predict_bf(train, test, "convexity", controls$BF)
      }
      if ("SR" %in% methods) {
        method_fits$SR <- fit_predict_sr(train, test, "Ushape", controls$SR)
      }

      for (method in names(method_fits)) {
        runs[[k]] <- run_record(section, func, run, method, method_fits[[method]], test$y_true)
        k <- k + 1L
        if (save_predictions) {
          preds[[p]] <- prediction_rows(section, func, run, method, test, method_fits[[method]])
          p <- p + 1L
        }
      }
      message(sprintf("%s run %02d/%02d done", func, run, n_runs))
    }
  }

  runs <- do.call(rbind, runs)
  predictions <- if (length(preds) > 0) do.call(rbind, preds) else NULL
  write_outputs(section, runs, predictions)
  invisible(list(runs = runs, predictions = predictions))
}

if (sys.nframe() == 0) {
  run_section3_3_convex_1d()
}
