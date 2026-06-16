source(file.path("reproducible", "experiments", "01_section3_2_monotone_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "02_section3_3_convex_1d", "run_R_methods.R"))
source(file.path("reproducible", "experiments", "03_section3_4_2d_surface", "run_R_methods.R"))

run_section3_2_monotone_1d()
run_section3_3_convex_1d()
run_section3_4_2d_surface(dataset_source = "original")
