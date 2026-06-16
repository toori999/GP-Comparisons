source(file.path("reproducible", "experiments", "01_section3_2_monotone_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "02_section3_3_convex_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "03_section3_4_2d_surface", "run_R_methods.R"))

replace_section_rows <- function(section_id, new_result, replace_methods) {
  root <- repro_root()
  raw_path <- file.path(root, "outputs", "raw", paste0(section_id, "_runs.csv"))
  pred_path <- file.path(root, "outputs", "predictions", paste0(section_id, "_predictions.csv"))

  old_runs <- if (file.exists(raw_path)) {
    read.csv(raw_path, check.names = FALSE)
  } else {
    NULL
  }
  new_runs <- new_result$runs
  new_runs$section <- section_id
  keep_old <- if (is.null(old_runs)) {
    old_runs
  } else {
    old_runs[!old_runs$method %in% replace_methods, , drop = FALSE]
  }
  runs <- if (is.null(keep_old)) new_runs else rbind(keep_old, new_runs)
  runs <- runs[order(runs$func, runs$run, runs$method), , drop = FALSE]

  old_preds <- if (file.exists(pred_path)) {
    read.csv(pred_path, check.names = FALSE)
  } else {
    NULL
  }
  new_preds <- new_result$predictions
  if (!is.null(new_preds)) new_preds$section <- section_id
  predictions <- NULL
  if (!is.null(old_preds) || !is.null(new_preds)) {
    keep_old_preds <- if (is.null(old_preds)) {
      old_preds
    } else {
      old_preds[!old_preds$method %in% replace_methods, , drop = FALSE]
    }
    predictions <- if (is.null(keep_old_preds)) new_preds else rbind(keep_old_preds, new_preds)
    predictions <- predictions[order(predictions$func, predictions$run, predictions$method), , drop = FALSE]
  }

  write_outputs(section_id, runs, predictions)
}

delete_temp_outputs <- function(section_id) {
  root <- repro_root()
  paths <- file.path(
    root,
    c("outputs/raw", "outputs/summaries", "outputs/predictions"),
    paste0(section_id, c("_runs.csv", "_summary.csv", "_predictions.csv"))
  )
  invisible(file.remove(paths[file.exists(paths)]))
}

refresh_monotone_iso <- function() {
  section <- "section3_2_monotone_1d_original_data"
  tmp <- paste0(section, "_tmp_iso_refresh")
  result <- run_section3_2_monotone_1d(
    methods = c("ISO"),
    dataset_source = "original",
    section_id = tmp
  )
  replace_section_rows(section, result, "ISO")
  delete_temp_outputs(tmp)
}

refresh_convex_bf <- function() {
  section <- "section3_3_convex_1d_original_data"
  tmp <- paste0(section, "_tmp_bf_refresh")
  result <- run_section3_3_convex_1d(
    methods = c("BF"),
    dataset_source = "original",
    section_id = tmp
  )
  replace_section_rows(section, result, "BF")
  delete_temp_outputs(tmp)
}

refresh_2d_r_bf <- function() {
  section <- "section3_4_2d_surface_original_data"
  tmp <- paste0(section, "_tmp_bf_refresh")
  result <- run_section3_4_2d_surface(
    methods = c("BF"),
    dataset_source = "original",
    section_id = tmp
  )
  replace_section_rows(section, result, c("BF", "GP", "GP_R_AUX"))
  delete_temp_outputs(tmp)
}

refresh_monotone_iso()
refresh_convex_bf()
refresh_2d_r_bf()

cat("Refreshed targeted reproducible outputs: ISO, BF, and R-side 2D BF.\n")
