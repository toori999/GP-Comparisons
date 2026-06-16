source(file.path("reproducible", "experiments", "01_section3_2_monotone_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "02_section3_3_convex_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "03_section3_4_2d_surface", "run_R_methods.R"))

fast_controls <- list(
  BF = list(nsim = 20, maxeval = 5, m = 5, seed = 7),
  MBART = list(ntree = 5, ndpost = 10, nskip = 5, mgsize = 10, printevery = 1000),
  SR = list(nbasis = 10, seed = 2025),
  SCAM = list(k = 10),
  GP = list()
)

run_section3_2_monotone_1d(
  n_runs = 1,
  functions = c("sine"),
  methods = c("GP", "ISO", "SCAM", "MBART", "BF", "SR"),
  controls = fast_controls,
  save_predictions = FALSE
)

run_section3_3_convex_1d(
  n_runs = 1,
  functions = c("parabola"),
  methods = c("GP", "SCAM", "BF", "SR"),
  controls = fast_controls,
  save_predictions = FALSE
)

run_section3_4_2d_surface(
  n_runs = 1,
  methods = c("GP", "BF"),
  controls = fast_controls,
  save_predictions = FALSE
)
