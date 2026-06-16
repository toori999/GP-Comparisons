source(file.path("reproducible", "R", "utils", "load_repro.R"))

prediction_rows_2d <- function(section, func, run, method, test, pred) {
  data.frame(
    section = section,
    func = func,
    run = run,
    method = method,
    y2 = test$y2,
    y3 = test$y3,
    x1 = test$x1,
    x2 = test$x2,
    y_true = test$y_true,
    mean = pred$mean,
    lo = if (is.null(pred$lo)) NA_real_ else pred$lo,
    hi = if (is.null(pred$hi)) NA_real_ else pred$hi,
    UQ = pred$uq_type,
    stringsAsFactors = FALSE
  )
}

bf_2d_control <- function(control = list()) {
  if (is.null(control)) control <- list()
  defaults <- list(
    m = 50,
    nsim = 1000,
    maxeval = 200,
    seed = 7,
    scale_inputs = FALSE,
    nugget = 1e-6,
    initial_varnoise = 1e-6,
    ftol_abs = 1e-4,
    bounds_varnoise = c(1e-8, 1e-4)
  )
  utils::modifyList(defaults, control)
}

run_section3_4_2d_surface <- function(
    n_runs = 1,
    methods = c("BF"),
    controls = list(),
    save_predictions = TRUE,
    dataset_source = c("generated", "original"),
    section_id = NULL) {
  dataset_source <- match.arg(dataset_source)
  section <- if (is.null(section_id)) "section3_4_2d_surface" else section_id
  func <- "crash_mixing"
  ensure_output_dirs()
  runs <- list()
  preds <- list()
  k <- 1L
  p <- 1L

  for (run in seq_len(n_runs)) {
    dat <- if (dataset_source == "original") {
      read_original_crash_2d_dataset()
    } else {
      draw_crash_2d_dataset(run)
    }
    train <- dat$train
    test <- dat$test
    model_train <- train[, c("x1", "x2", "y")]
    model_test <- test[, c("x1", "x2", "y_true")]
    method_fits <- list()

    if ("GP" %in% methods) {
      gp_control <- controls$GP
      if (is.null(gp_control)) gp_control <- list()
      if (is.null(gp_control$seed)) gp_control$seed <- 222500L + run * 100L
      method_fits$GP_R_AUX <- fit_predict_gp(model_train, model_test, gp_control)
      method_fits$GP_R_AUX$uq_type <- "gp_predictive_auxiliary_R"
    }
    if ("BF" %in% methods) {
      method_fits$BF <- fit_predict_bf(
        model_train,
        model_test,
        constraint = c("none", "monotonicity"),
        control = bf_2d_control(controls$BF)
      )
    }

    for (method in names(method_fits)) {
      runs[[k]] <- run_record(section, func, run, method, method_fits[[method]],
                              test$y_true)
      k <- k + 1L
      if (save_predictions) {
        preds[[p]] <- prediction_rows_2d(section, func, run, method, test,
                                         method_fits[[method]])
        p <- p + 1L
      }
    }
    message(sprintf("%s run %02d/%02d done", func, run, n_runs))
  }

  runs <- do.call(rbind, runs)
  predictions <- if (length(preds) > 0) do.call(rbind, preds) else NULL
  write_outputs(section, runs, predictions)
  invisible(list(runs = runs, predictions = predictions))
}

if (sys.nframe() == 0) {
  run_section3_4_2d_surface()
}
