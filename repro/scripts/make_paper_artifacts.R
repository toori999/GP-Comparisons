args <- commandArgs(trailingOnly = FALSE)
file_arg <- args[grepl("^--file=", args)]
if (length(file_arg) > 0) {
  script_path <- normalizePath(sub("^--file=", "", file_arg[1]), winslash = "/", mustWork = TRUE)
  repo_root <- normalizePath(file.path(dirname(script_path), "..", ".."), winslash = "/", mustWork = TRUE)
} else {
  repo_root <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
}

summary_dir <- file.path(repo_root, "reproducible", "outputs", "summaries")
stats_dir <- file.path(repo_root, "reproducible", "outputs", "inference_stats", "original-data")
table_dir <- file.path(repo_root, "repro", "outputs", "tables")
figure_dir <- file.path(repo_root, "repro", "outputs", "figures")
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

read_csv <- function(path) {
  read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
}

read_summary <- function(name) {
  read_csv(file.path(summary_dir, name))
}

fmt_num <- function(x, digits = 4) {
  if (length(x) == 0 || is.na(x)) return("")
  sprintf(paste0("%.", digits, "f"), as.numeric(x))
}

fmt_pm <- function(mean, sd, digits = 4) {
  if (length(sd) == 0 || is.na(sd)) return(fmt_num(mean, digits))
  paste0(fmt_num(mean, digits), " $\\pm$ ", fmt_num(sd, digits))
}

fmt_p <- function(x) {
  if (length(x) == 0 || is.na(x)) return("")
  x <- as.numeric(x)
  if (abs(x) < 1e-4) "$<0.0001$" else fmt_num(x, 4)
}

escape_latex <- function(x) {
  x <- as.character(x)
  x <- gsub("_", "\\\\_", x, fixed = TRUE)
  x <- gsub("%", "\\\\%", x, fixed = TRUE)
  x
}

write_tex <- function(path, lines) {
  writeLines(lines, path, useBytes = TRUE)
}

table_wrap <- function(tabular_spec, header, body, caption, label) {
  c(
    "\\begin{table}[ht]",
    "\\centering",
    "\\footnotesize",
    "\\setlength{\\tabcolsep}{3pt}%",
    "\\renewcommand{\\arraystretch}{1.05}%",
    "\\begin{adjustbox}{width=\\textwidth}",
    paste0("\\begin{tabular}{", tabular_spec, "}"),
    "\\toprule",
    header,
    "\\midrule",
    body,
    "\\bottomrule",
    "\\end{tabular}",
    "\\end{adjustbox}",
    paste0("\\caption{", caption, "}"),
    paste0("\\label{", label, "}"),
    "\\end{table}"
  )
}

require_rows <- function(dat, func, methods) {
  rows <- lapply(methods, function(method) {
    row <- dat[dat$func == func & dat$method == method, , drop = FALSE]
    if (nrow(row) != 1) {
      stop("Expected one row for ", func, " / ", method, ", found ", nrow(row), call. = FALSE)
    }
    row
  })
  do.call(rbind, rows)
}

write_summary_table <- function(dat, func, methods, id, label, caption, digits = 4) {
  rows <- require_rows(dat, func, methods)
  body <- vapply(seq_len(nrow(rows)), function(i) {
    r <- rows[i, ]
    paste0(
      r$method, " & ",
      fmt_pm(r$MSE_mean, r$MSE_sd, digits), " & ",
      fmt_pm(r$NLPD_mean, r$NLPD_sd, digits), " & ",
      fmt_pm(r$Coverage_mean, r$Coverage_sd, digits), " & ",
      fmt_pm(r$Width_mean, r$Width_sd, digits), " & ",
      fmt_pm(r$Time_mean, r$Time_sd, digits), " \\\\"
    )
  }, character(1))
  lines <- table_wrap(
    "@{}lccccc@{}",
    "Method & MSE & NLPD & Coverage & Width & Time (s) \\\\",
    body,
    caption,
    label
  )
  write_tex(file.path(table_dir, paste0(id, ".tex")), lines)
}

monotone <- rbind(
  read_summary("section3_2_monotone_1d_matlab_original_data_summary.csv"),
  read_summary("section3_2_monotone_1d_original_data_summary.csv")
)
convex <- rbind(
  read_summary("section3_3_convex_1d_matlab_original_data_summary.csv"),
  read_summary("section3_3_convex_1d_original_data_summary.csv")
)
surface <- rbind(
  read_summary("section3_4_2d_surface_matlab_original_data_summary.csv"),
  read_summary("section3_4_2d_surface_original_data_summary.csv")
)
car <- rbind(
  read_summary("section4_real_data_matlab_summary.csv"),
  read_summary("section4_real_data_summary.csv")
)

monotone_methods <- c("IP", "CGP", "SR", "BF", "GP", "ISO", "SCAM", "MBART")
write_summary_table(monotone, "sine", monotone_methods, "tab_sine", "tab:sine",
                    "Comparison of sine function.")
write_summary_table(monotone, "sigmoid", monotone_methods, "tab_sigmoid", "tab:sigmoid",
                    "Comparison of scaled logistic sigmoid function.")
write_summary_table(monotone, "stepwise_monotone", monotone_methods, "tab_stepwise", "tab:stepwise",
                    "Comparison of monotone stepwise function.")

convex_methods <- c("CGP", "BF", "SR", "GP", "SCAM")
write_summary_table(convex, "cosh", convex_methods, "tab_cosh", "tab:cosh",
                    "Comparison of cosh function.")
write_summary_table(convex, "parabola", convex_methods, "tab_parabola", "tab:parabola",
                    "Comparison of parabola function.")
write_summary_table(convex, "stepwise_convex", convex_methods, "tab_stepwise_convex", "tab:stepwise_convex",
                    "Comparison of convex stepwise function.")

write_pairwise_table <- function(id, label, filename, caption) {
  dat <- read_csv(file.path(stats_dir, filename))
  body <- vapply(seq_len(nrow(dat)), function(i) {
    r <- dat[i, ]
    paste0(
      escape_latex(r$metric), " & ",
      escape_latex(r$pair), " & ",
      escape_latex(r$test), " & ",
      fmt_p(r$p), " & ",
      fmt_num(r$effect, 4), " & ",
      fmt_p(r$p_holm), " \\\\"
    )
  }, character(1))
  lines <- table_wrap(
    "@{}lllrrr@{}",
    "metric & pair & test & p & effect & p\\_holm \\\\",
    body,
    caption,
    label
  )
  write_tex(file.path(table_dir, paste0(id, ".tex")), lines)
}

pairwise_specs <- list(
  list(id = "tab_pairwise_sin", label = "tab:pairwise-sin", file = "pairwise_sine.csv",
       caption = "Pairwise tests for sine function."),
  list(id = "tab_pairwise_sigmoid", label = "tab:pairwise-sigmoid", file = "pairwise_sigmoid.csv",
       caption = "Pairwise tests for scaled logistic sigmoid function."),
  list(id = "tab_pairwise_stepwise", label = "tab:pairwise-stepwise", file = "pairwise_stepwise_monotone.csv",
       caption = "Pairwise tests for monotone stepwise function."),
  list(id = "tab_pairwise_cosh", label = "tab:pairwise-cosh", file = "pairwise_cosh.csv",
       caption = "Pairwise tests for cosh function."),
  list(id = "tab_pairwise_parabola", label = "tab:pairwise-parabola", file = "pairwise_parabola.csv",
       caption = "Pairwise tests for parabola function."),
  list(id = "tab_pairwise_convex_stepwise", label = "tab:pairwise-convex_stepwise",
       file = "pairwise_stepwise_convex.csv",
       caption = "Pairwise tests for convex stepwise function.")
)

invisible(lapply(pairwise_specs, function(spec) {
  write_pairwise_table(spec$id, spec$label, spec$file, spec$caption)
}))

write_coverage_table <- function(id, label, filename, caption) {
  dat <- read_csv(file.path(stats_dir, filename))
  body <- vapply(seq_len(nrow(dat)), function(i) {
    r <- dat[i, ]
    paste0(
      escape_latex(r$method), " & ",
      fmt_pm(r$mean_cov, r$sd_cov, 4), " & ",
      fmt_p(r$p_t_gt), " & ",
      fmt_p(r$p_t_gt_holm), " & ",
      fmt_p(r$p_w_gt), " & ",
      fmt_p(r$p_w_gt_holm), " \\\\"
    )
  }, character(1))
  lines <- table_wrap(
    "@{}lccccc@{}",
    "Method & mean\\_cov $\\pm$ sd\\_cov & p\\_t\\_gt & p\\_t\\_gt\\_holm & p\\_w\\_gt & p\\_w\\_gt\\_holm \\\\",
    body,
    caption,
    label
  )
  write_tex(file.path(table_dir, paste0(id, ".tex")), lines)
}

coverage_specs <- list(
  list(id = "tab_cov_overall_sine_stats", label = "tab:cov-overall-sine-stats",
       file = "cov_overall_ge95_sine.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for sine function."),
  list(id = "tab_cov_overall_sigmoid_stats", label = "tab:cov-overall-sigmoid-stats",
       file = "cov_overall_ge95_sigmoid.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for sigmoid function."),
  list(id = "tab_cov_overall_stepwise_stats", label = "tab:cov-overall-stepwise-stats",
       file = "cov_overall_ge95_stepwise_monotone.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for stepwise function."),
  list(id = "tab_cov_overall_cosh_stats", label = "tab:cov-overall-cosh-stats",
       file = "cov_overall_ge95_cosh.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for cosh function."),
  list(id = "tab_cov_overall_parabola_stats", label = "tab:cov-overall-parabola-stats",
       file = "cov_overall_ge95_parabola.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for parabola function."),
  list(id = "tab_cov_overall_convex_stepwise_stats", label = "tab:cov-overall-convex_stepwise-stats",
       file = "cov_overall_ge95_stepwise_convex.csv",
       caption = "Coverage results ($\\geq 95\\%$) and statistical verification for convex stepwise function.")
)

invisible(lapply(coverage_specs, function(spec) {
  write_coverage_table(spec$id, spec$label, spec$file, spec$caption)
}))

write_surface_table <- function() {
  methods <- c("GP", "IP", "CGP", "BF")
  rows <- require_rows(surface, "crash_mixing", methods)
  value <- function(metric) {
    vals <- setNames(rows[[paste0(metric, "_mean")]], rows$method)
    paste0(
      metric, " & ",
      paste(vapply(methods, function(method) fmt_num(vals[[method]], 4), character(1)), collapse = " & "),
      " \\\\"
    )
  }
  body <- c(
    value("MSE"),
    value("NLPD"),
    value("Coverage"),
    value("Width"),
    paste0(
      "Time (s) & ",
      paste(vapply(methods, function(method) {
        vals <- setNames(rows$Time_mean, rows$method)
        fmt_num(vals[[method]], 4)
      }, character(1)), collapse = " & "),
      " \\\\"
    )
  )
  lines <- table_wrap(
    "@{}lcccc@{}",
    "Metric & GP & IP & CGP & BF \\\\",
    body,
    "Comparison for the 2D surface.",
    "tab:surface"
  )
  write_tex(file.path(table_dir, "tab_surface.tex"), lines)
}

write_surface_table()

write_summary_table(car, "used_car", c("IP", "CGP", "SR", "BF"), "tab_car", "tab:car",
                    "Used-car data comparison under 5-fold cross-validation. Entries are mean $\\pm$ standard deviation over folds; coverage and width refer to nominal 95\\% intervals on held-out log-price.",
                    digits = 4)

copy_figures <- function() {
  figure_names <- c(
    "IP_sine.jpg", "CGP_sine.jpg", "SR_sine.jpg", "BF_sine.jpg",
    "IP_sigmoid.jpg", "CGP_sigmoid.jpg", "SR_sigmoid.jpg", "BF_sigmoid.jpg",
    "IP_stepwise.jpg", "CGP_stepwise.jpg", "SR_stepwise.jpg", "BF_stepwise.jpg",
    "CGP_cosh.jpg", "SR_cosh.jpg", "BF_cosh.jpg",
    "CGP_parabola.jpg", "SR_parabola.jpg", "BF_parabola.jpg",
    "CGP_stepwise_convex.jpg", "SR_stepwise_convex.jpg", "BF_stepwise_convex.jpg",
    "GP_2D.jpg", "IP_2D.jpg", "CGP_2D.jpg", "BF_2D.jpg",
    "car_data_bands_all.jpg"
  )
  source_dirs <- c(
    file.path(repo_root, "plots"),
    file.path(repo_root, "reproducible", "outputs", "figures")
  )
  for (name in figure_names) {
    for (source_dir in source_dirs) {
      source <- file.path(source_dir, name)
      if (file.exists(source)) {
        file.copy(source, file.path(figure_dir, name), overwrite = TRUE)
        break
      }
    }
  }
}

copy_figures()

message("Generated paper artifacts from reproducible/outputs in ", file.path(repo_root, "repro", "outputs"))
