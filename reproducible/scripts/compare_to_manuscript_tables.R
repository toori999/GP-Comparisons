source(file.path("reproducible", "R", "utils", "paths.R"))

root <- repro_root()
repo <- repo_root()
checks_dir <- file.path(root, "outputs", "checks")
dir.create(checks_dir, recursive = TRUE, showWarnings = FALSE)
args <- commandArgs(trailingOnly = TRUE)
comparison_mode <- if (length(args) > 0) args[1] else "full"

metrics <- c("MSE", "NLPD", "Coverage", "Width", "Time")

parse_metric_cell <- function(x) {
  nums <- regmatches(x, gregexpr("-?[0-9]+(?:[.][0-9]+)?", x, perl = TRUE))[[1]]
  if (length(nums) == 0) return(c(mean = NA_real_, sd = NA_real_))
  c(mean = as.numeric(nums[1]), sd = if (length(nums) >= 2) as.numeric(nums[2]) else NA_real_)
}

parse_standard_table <- function(path, func) {
  lines <- readLines(path, warn = FALSE)
  lines <- lines[grepl(" & ", lines, fixed = TRUE) & grepl("\\\\", lines, fixed = TRUE)]
  lines <- lines[!grepl("^Method\\s*&", lines)]
  out <- list()
  k <- 1L
  for (line in lines) {
    line <- sub("\\\\\\\\.*$", "", trimws(line))
    cells <- trimws(strsplit(line, "&", fixed = TRUE)[[1]])
    if (length(cells) != 6) next
    method <- cells[1]
    vals <- lapply(cells[2:6], parse_metric_cell)
    for (i in seq_along(metrics)) {
      out[[k]] <- data.frame(
        func = func,
        method = method,
        metric = metrics[i],
        manuscript_mean = vals[[i]][["mean"]],
        manuscript_sd = vals[[i]][["sd"]],
        manuscript_note = "",
        stringsAsFactors = FALSE
      )
      k <- k + 1L
    }
  }
  do.call(rbind, out)
}

parse_surface_table <- function(path) {
  lines <- readLines(path, warn = FALSE)
  header_line <- lines[grepl("^(Method|Metric)\\s*&", lines)]
  if (length(header_line) != 1) stop("Could not parse surface table header", call. = FALSE)
  methods <- trimws(strsplit(sub("\\\\\\\\.*$", "", header_line), "&", fixed = TRUE)[[1]][-1])
  metric_lines <- lines[grepl("^(MSE|NLPD|Coverage|Width|Time)", lines)]
  out <- list()
  k <- 1L
  for (line in metric_lines) {
    cells <- trimws(strsplit(sub("\\\\\\\\.*$", "", line), "&", fixed = TRUE)[[1]])
    metric <- sub("\\s*\\(s\\)$", "", cells[1])
    if (length(cells) - 1L != length(methods)) next
    for (i in seq_along(methods)) {
      cell <- cells[i + 1L]
      val <- if (grepl("<", cell, fixed = TRUE)) NA_real_ else parse_metric_cell(cell)[["mean"]]
      out[[k]] <- data.frame(
        func = "crash_mixing",
        method = methods[i],
        metric = metric,
        manuscript_mean = val,
        manuscript_sd = NA_real_,
        manuscript_note = if (grepl("<", cell, fixed = TRUE)) cell else "",
        stringsAsFactors = FALSE
      )
      k <- k + 1L
    }
  }
  do.call(rbind, out)
}

manuscript <- rbind(
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_sine.tex"), "sine"),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_sigmoid.tex"), "sigmoid"),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_stepwise.tex"), "stepwise_monotone"),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_cosh.tex"), "cosh"),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_parabola.tex"), "parabola"),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_stepwise_convex.tex"), "stepwise_convex"),
  parse_surface_table(file.path(repo, "repro", "outputs", "tables", "tab_surface.tex")),
  parse_standard_table(file.path(repo, "repro", "outputs", "tables", "tab_car.tex"), "used_car")
)
if (!"manuscript_note" %in% names(manuscript)) manuscript$manuscript_note <- ""
manuscript$manuscript_note[is.na(manuscript$manuscript_note)] <- ""

read_summary <- function(name) {
  read.csv(file.path(root, "outputs", "summaries", name), check.names = FALSE)
}

if (comparison_mode == "original-data") {
  summary_files <- c(
    "section3_2_monotone_1d_original_data_summary.csv",
    "section3_2_monotone_1d_matlab_original_data_summary.csv",
    "section3_3_convex_1d_original_data_summary.csv",
    "section3_3_convex_1d_matlab_original_data_summary.csv",
    "section3_4_2d_surface_original_data_summary.csv",
    "section3_4_2d_surface_matlab_original_data_summary.csv",
    "section4_real_data_summary.csv",
    "section4_real_data_matlab_summary.csv"
  )
} else if (comparison_mode == "full") {
  summary_files <- c(
    "section3_2_monotone_1d_summary.csv",
    "section3_2_monotone_1d_matlab_summary.csv",
    "section3_3_convex_1d_summary.csv",
    "section3_3_convex_1d_matlab_summary.csv",
    "section3_4_2d_surface_summary.csv",
    "section3_4_2d_surface_matlab_summary.csv",
    "section4_real_data_summary.csv",
    "section4_real_data_matlab_summary.csv"
  )
} else {
  stop("Unknown comparison mode: ", comparison_mode, call. = FALSE)
}
summaries <- do.call(rbind, lapply(summary_files, read_summary))

keep_for_manuscript <- (
  (summaries$func %in% c("sine", "sigmoid", "stepwise_monotone") &
     ((summaries$method %in% c("IP", "CGP") & grepl("matlab", summaries$section)) |
        (!summaries$method %in% c("IP", "CGP") & !grepl("matlab", summaries$section)))) |
    (summaries$func %in% c("cosh", "parabola", "stepwise_convex") &
       ((summaries$method == "CGP" & grepl("matlab", summaries$section)) |
          (summaries$method != "CGP" & !grepl("matlab", summaries$section)))) |
    (summaries$func == "crash_mixing" &
       ((summaries$method %in% c("GP", "IP", "CGP") & grepl("matlab", summaries$section)) |
          (summaries$method == "BF" & !grepl("matlab", summaries$section)))) |
    (summaries$func == "used_car" &
       ((summaries$method %in% c("IP", "CGP") & grepl("matlab", summaries$section)) |
          (summaries$method %in% c("SR", "BF") & !grepl("matlab", summaries$section))))
)
summaries <- summaries[keep_for_manuscript, ]

new_long <- list()
k <- 1L
for (i in seq_len(nrow(summaries))) {
  for (metric in metrics) {
    mean_col <- paste0(metric, "_mean")
    sd_col <- paste0(metric, "_sd")
    if (!mean_col %in% names(summaries)) next
    new_long[[k]] <- data.frame(
      func = summaries$func[i],
      method = summaries$method[i],
      metric = metric,
      rerun_mean = summaries[[mean_col]][i],
      rerun_sd = if (sd_col %in% names(summaries)) summaries[[sd_col]][i] else NA_real_,
      rerun_section = summaries$section[i],
      stringsAsFactors = FALSE
    )
    k <- k + 1L
  }
}
new_long <- do.call(rbind, new_long)

cmp <- merge(manuscript, new_long, by = c("func", "method", "metric"), all = TRUE)
cmp$diff_mean <- cmp$rerun_mean - cmp$manuscript_mean
cmp$abs_diff_mean <- abs(cmp$diff_mean)
cmp$matches_4dp <- round(cmp$rerun_mean, 4) == round(cmp$manuscript_mean, 4)
cmp$matches_4dp[is.na(cmp$matches_4dp)] <- FALSE
cmp <- cmp[order(cmp$func, cmp$method, cmp$metric), ]

out_name <- if (comparison_mode == "original-data") {
  "manuscript_vs_original_data_rerun.csv"
} else {
  "manuscript_vs_full_rerun.csv"
}
out_csv <- file.path(checks_dir, out_name)
write.csv(cmp, out_csv, row.names = FALSE)

covered <- cmp[!is.na(cmp$manuscript_mean) & !is.na(cmp$rerun_mean), ]
cat("Wrote ", out_csv, "\n", sep = "")
cat("Comparable metric cells: ", nrow(covered), "\n", sep = "")
cat("Exact to 4 decimals: ", sum(covered$matches_4dp), "\n", sep = "")
cat("Different to 4 decimals: ", sum(!covered$matches_4dp), "\n", sep = "")

top <- covered[order(-covered$abs_diff_mean), ]
top <- head(top[, c("func", "method", "metric", "manuscript_mean", "rerun_mean", "diff_mean")], 30)
print(top, row.names = FALSE)
