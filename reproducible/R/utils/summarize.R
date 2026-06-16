run_record <- function(section, func, run, method, pred, y_true) {
  metrics <- compute_metrics(pred, y_true)
  data.frame(
    section = section,
    func = func,
    run = run,
    method = method,
    MSE = metrics$MSE,
    NLPD = metrics$NLPD,
    Coverage = metrics$Coverage,
    Width = metrics$Width,
    Time = pred$time,
    UQ = pred$uq_type,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

summarize_runs <- function(runs) {
  metrics <- c("MSE", "NLPD", "Coverage", "Width", "Time")
  mean_or_na <- function(v) {
    if (all(is.na(v))) return(NA_real_)
    mean(v, na.rm = TRUE)
  }
  sd_or_na <- function(v) {
    if (all(is.na(v))) return(NA_real_)
    stats::sd(v, na.rm = TRUE)
  }
  agg <- aggregate(runs[metrics], runs[c("section", "func", "method", "UQ")],
                   function(v) c(mean = mean_or_na(v), sd = sd_or_na(v)))
  out <- do.call(data.frame, agg)
  names(out) <- c("section", "func", "method", "UQ",
                  "MSE_mean", "MSE_sd", "NLPD_mean", "NLPD_sd",
                  "Coverage_mean", "Coverage_sd", "Width_mean", "Width_sd",
                  "Time_mean", "Time_sd")
  out
}

write_outputs <- function(section_id, runs, predictions = NULL) {
  ensure_output_dirs()
  root <- repro_root()
  write.csv(runs, file.path(root, "outputs", "raw", paste0(section_id, "_runs.csv")), row.names = FALSE)
  write.csv(summarize_runs(runs), file.path(root, "outputs", "summaries", paste0(section_id, "_summary.csv")), row.names = FALSE)
  if (!is.null(predictions)) {
    write.csv(predictions, file.path(root, "outputs", "predictions", paste0(section_id, "_predictions.csv")), row.names = FALSE)
  }
  invisible(TRUE)
}
