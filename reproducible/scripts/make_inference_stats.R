source(file.path("reproducible", "R", "utils", "paths.R"))

args <- commandArgs(trailingOnly = TRUE)
mode <- if (length(args) > 0) args[1] else "original-data"
if (!mode %in% c("original-data", "full")) {
  stop("Mode must be 'original-data' or 'full'.", call. = FALSE)
}

root <- repro_root()
out_dir <- file.path(root, "outputs", "inference_stats", mode)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

metrics <- c("MSE", "NLPD", "Coverage", "Width", "Time")

read_raw <- function(section) {
  path <- file.path(root, "outputs", "raw", paste0(section, "_runs.csv"))
  if (!file.exists(path)) stop("Missing raw output: ", path, call. = FALSE)
  read.csv(path, check.names = FALSE)
}

section_name <- function(base, matlab = FALSE) {
  suffix <- if (mode == "original-data") "_original_data" else ""
  paste0(base, if (matlab) "_matlab" else "", suffix)
}

bind_sections <- function(...) {
  rows <- lapply(list(...), read_raw)
  do.call(rbind, rows)
}

signed_rank_biserial <- function(diff) {
  diff <- diff[is.finite(diff) & diff != 0]
  if (length(diff) == 0) return(NA_real_)
  r <- rank(abs(diff))
  abs(sum(r[diff > 0]) - sum(r[diff < 0])) / sum(r)
}

wide_metric <- function(df, methods, metric) {
  sub <- df[df$method %in% methods, c("run", "method", metric), drop = FALSE]
  names(sub)[3] <- "value"
  wide <- stats::reshape(sub, idvar = "run", timevar = "method", direction = "wide")
  names(wide) <- sub("^value[.]", "", names(wide))
  needed <- c("run", methods)
  missing <- setdiff(needed, names(wide))
  if (length(missing) > 0) return(NULL)
  wide <- wide[needed]
  wide[stats::complete.cases(wide), , drop = FALSE]
}

paired_pairwise <- function(df, methods, metric) {
  wide <- wide_metric(df, methods, metric)
  if (is.null(wide) || nrow(wide) < 2) return(data.frame())
  pairs <- utils::combn(methods, 2, simplify = FALSE)
  rows <- lapply(pairs, function(pair) {
    a <- wide[[pair[1]]]
    b <- wide[[pair[2]]]
    diff <- a - b
    p_shap <- tryCatch(stats::shapiro.test(diff)$p.value, error = function(e) NA_real_)
    if (!is.na(p_shap) && p_shap > 0.05) {
      tt <- stats::t.test(a, b, paired = TRUE)
      effect <- mean(diff) / stats::sd(diff)
      data.frame(
        metric = metric,
        pair = paste(pair, collapse = " vs "),
        test = "paired t",
        p = tt$p.value,
        effect = effect,
        effect_name = "Cohen_dz",
        stringsAsFactors = FALSE
      )
    } else {
      wt <- stats::wilcox.test(a, b, paired = TRUE, exact = FALSE)
      data.frame(
        metric = metric,
        pair = paste(pair, collapse = " vs "),
        test = "Wilcoxon signed-rank",
        p = wt$p.value,
        effect = signed_rank_biserial(diff),
        effect_name = "rank_biserial_r",
        stringsAsFactors = FALSE
      )
    }
  })
  out <- do.call(rbind, rows)
  out$p_holm <- stats::p.adjust(out$p, method = "holm")
  out[order(out$p_holm), , drop = FALSE]
}

coverage_stats <- function(df, methods) {
  rows <- lapply(methods, function(method) {
    cov <- df$Coverage[df$method == method]
    cov <- cov[is.finite(cov)]
    if (length(cov) == 0) {
      return(data.frame(
        method = method, n = 0L, mean_cov = NA_real_, sd_cov = NA_real_,
        ci_lo = NA_real_, ci_hi = NA_real_, t_stat = NA_real_,
        p_t_gt = NA_real_, p_w_gt = NA_real_, stringsAsFactors = FALSE
      ))
    }
    tt <- tryCatch(stats::t.test(cov, mu = 0.95, alternative = "greater"),
                   error = function(e) NULL)
    wt <- tryCatch(stats::wilcox.test(cov, mu = 0.95, alternative = "greater", exact = FALSE),
                   error = function(e) NULL)
    data.frame(
      method = method,
      n = length(cov),
      mean_cov = mean(cov),
      sd_cov = stats::sd(cov),
      ci_lo = if (is.null(tt)) NA_real_ else tt$conf.int[1],
      ci_hi = if (is.null(tt)) NA_real_ else tt$conf.int[2],
      t_stat = if (is.null(tt)) NA_real_ else unname(tt$statistic),
      p_t_gt = if (is.null(tt)) NA_real_ else tt$p.value,
      p_w_gt = if (is.null(wt)) NA_real_ else wt$p.value,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  out$p_t_gt_holm <- stats::p.adjust(out$p_t_gt, method = "holm")
  out$p_w_gt_holm <- stats::p.adjust(out$p_w_gt, method = "holm")
  out[, c("method", "n", "mean_cov", "sd_cov", "ci_lo", "ci_hi",
          "t_stat", "p_t_gt", "p_t_gt_holm", "p_w_gt", "p_w_gt_holm")]
}

write_function_stats <- function(df, func, methods, pairwise_name, coverage_name) {
  dff <- df[df$func == func & df$method %in% methods, , drop = FALSE]
  pairwise <- do.call(rbind, lapply(metrics, function(metric) {
    paired_pairwise(dff, methods, metric)
  }))
  utils::write.csv(pairwise, file.path(out_dir, pairwise_name), row.names = FALSE)
  utils::write.csv(coverage_stats(dff, methods), file.path(out_dir, coverage_name), row.names = FALSE)
}

monotone <- bind_sections(
  section_name("section3_2_monotone_1d"),
  section_name("section3_2_monotone_1d", matlab = TRUE)
)
for (func in c("sine", "sigmoid", "stepwise_monotone")) {
  write_function_stats(
    monotone,
    func,
    c("IP", "CGP", "SR", "BF"),
    paste0("pairwise_", if (func == "sine") "sine" else func, ".csv"),
    paste0("cov_overall_ge95_", func, ".csv")
  )
}

convex <- bind_sections(
  section_name("section3_3_convex_1d"),
  section_name("section3_3_convex_1d", matlab = TRUE)
)
for (func in c("cosh", "parabola", "stepwise_convex")) {
  write_function_stats(
    convex,
    func,
    c("CGP", "SR", "BF"),
    paste0("pairwise_", func, ".csv"),
    paste0("cov_overall_ge95_", func, ".csv")
  )
}

cat("Wrote reproducible inference statistics to ", out_dir, "\n", sep = "")
