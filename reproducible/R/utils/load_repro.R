source(file.path("reproducible", "R", "utils", "paths.R"))
use_local_lib()

source(file.path(repro_root(), "R", "utils", "data_generators.R"))
source(file.path(repro_root(), "R", "utils", "original_datasets.R"))
source(file.path(repro_root(), "R", "utils", "metrics.R"))
source(file.path(repro_root(), "R", "utils", "summarize.R"))

source(file.path(repro_root(), "R", "methods", "method_gp.R"))
source(file.path(repro_root(), "R", "methods", "method_iso.R"))
source(file.path(repro_root(), "R", "methods", "method_scam.R"))
source(file.path(repro_root(), "R", "methods", "method_mbart.R"))
source(file.path(repro_root(), "R", "methods", "method_bf_lineqgpr.R"))
source(file.path(repro_root(), "R", "methods", "method_sr_bsamgp.R"))
