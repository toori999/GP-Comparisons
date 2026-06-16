source(file.path("reproducible", "R", "utils", "paths.R"))

root <- repro_root()
manifest_path <- file.path(root, "config", "experiment_manifest.csv")
manifest <- read.csv(manifest_path, check.names = FALSE, stringsAsFactors = FALSE)

is_manuscript_row <- !manifest$manuscript_section %in% "Smoke"
manifest <- manifest[is_manuscript_row, ]

required <- do.call(rbind, lapply(seq_len(nrow(manifest)), function(i) {
  prefix <- manifest$output_prefix[i]
  data.frame(
    manuscript_section = manifest$manuscript_section[i],
    language = manifest$language[i],
    output_prefix = prefix,
    raw = file.exists(file.path(root, "outputs", "raw", paste0(prefix, "_runs.csv"))),
    summary = file.exists(file.path(root, "outputs", "summaries", paste0(prefix, "_summary.csv"))),
    table = file.exists(file.path(root, "outputs", "tables", paste0(prefix, ".md"))),
    stringsAsFactors = FALSE
  )
}))

print(required, row.names = FALSE)

missing <- required[!(required$raw & required$summary & required$table), ]
if (nrow(missing) > 0) {
  stop("Some manuscript experiment outputs are missing. See rows above.",
       call. = FALSE)
}

cat("Experiment output structure check passed.\n")
