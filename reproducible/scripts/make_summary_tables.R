source(file.path("reproducible", "R", "utils", "paths.R"))

ensure_output_dirs()
root <- repro_root()
summary_files <- list.files(file.path(root, "outputs", "summaries"),
                            pattern = "_summary[.]csv$", full.names = TRUE)
if (length(summary_files) == 0) {
  stop("No summary CSV files found. Run the experiment scripts first.", call. = FALSE)
}

fmt <- function(x) {
  if (is.na(x)) return("NA")
  sprintf("%.4f", as.numeric(x))
}

write_markdown_table <- function(summary_path) {
  dat <- read.csv(summary_path, check.names = FALSE)
  dat <- dat[order(dat$func, dat$method), ]
  lines <- c(
    "| function | method | UQ | MSE | NLPD | Coverage | Width | Time |",
    "|---|---|---|---:|---:|---:|---:|---:|"
  )
  for (i in seq_len(nrow(dat))) {
    r <- dat[i, ]
    lines <- c(lines, paste0(
      "| ", r$func,
      " | ", r$method,
      " | ", r$UQ,
      " | ", fmt(r$MSE_mean), " +/- ", fmt(r$MSE_sd),
      " | ", fmt(r$NLPD_mean), " +/- ", fmt(r$NLPD_sd),
      " | ", fmt(r$Coverage_mean), " +/- ", fmt(r$Coverage_sd),
      " | ", fmt(r$Width_mean), " +/- ", fmt(r$Width_sd),
      " | ", fmt(r$Time_mean), " +/- ", fmt(r$Time_sd),
      " |"
    ))
  }
  out <- file.path(root, "outputs", "tables",
                   paste0(sub("_summary[.]csv$", "", basename(summary_path)), ".md"))
  writeLines(lines, out)
  out
}

out <- vapply(summary_files, write_markdown_table, character(1))
cat("Wrote tables:\n", paste(out, collapse = "\n"), "\n", sep = "")

