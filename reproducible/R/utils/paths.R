find_up <- function(start, target) {
  here <- normalizePath(start, winslash = "/", mustWork = TRUE)
  repeat {
    candidate <- file.path(here, target)
    if (file.exists(candidate)) return(normalizePath(candidate, winslash = "/", mustWork = TRUE))
    parent <- dirname(here)
    if (identical(parent, here)) stop("Could not find ", target, " above ", start, call. = FALSE)
    here <- parent
  }
}

current_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- args[grepl("^--file=", args)]
  if (length(file_arg) > 0) {
    script_path <- normalizePath(sub("^--file=", "", file_arg[1]), winslash = "/", mustWork = TRUE)
    return(dirname(script_path))
  }
  normalizePath(getwd(), winslash = "/", mustWork = TRUE)
}

repro_root <- function() {
  start <- current_script_dir()
  if (basename(start) == "reproducible") return(start)
  find_up(start, "reproducible")
}

repo_root <- function() {
  dirname(repro_root())
}

local_lib <- function() {
  file.path(repro_root(), "Rlibs")
}

ensure_output_dirs <- function() {
  root <- repro_root()
  dirs <- file.path(root, "outputs", c("raw", "summaries", "predictions", "tables", "figures", "generated_data"))
  invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
  dirs
}

use_local_lib <- function() {
  lib <- local_lib()
  dir.create(lib, recursive = TRUE, showWarnings = FALSE)
  .libPaths(c(normalizePath(lib, winslash = "/", mustWork = FALSE), .libPaths()))
  invisible(lib)
}
