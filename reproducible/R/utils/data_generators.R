monotone_functions <- function() {
  list(
    sine = function(x) x + sin(x - 10),
    sigmoid = function(x) 4 / (1 + exp(-(x - 10) / 2 + 4)),
    stepwise_monotone = function(x) ifelse(x < 5, x, ifelse(x > 15, x - 10, 5))
  )
}

convex_functions <- function() {
  list(
    cosh = function(x) (1 / 1050) * cosh(x) - 0.55,
    parabola = function(x) 5 * (x / 25)^2 - 2,
    stepwise_convex = function(x) ifelse(x < -5, -x - 5, ifelse(x > 5, x - 5, 0))
  )
}

draw_monotone_dataset <- function(func_name, run, n = 50, n_test = 100, sigma = 0.5, seed = 2025) {
  f <- monotone_functions()[[func_name]]
  if (is.null(f)) stop("Unknown monotone function: ", func_name, call. = FALSE)
  set.seed(seed + run - 1L)
  x <- runif(n, 0, 20)
  y <- f(x) + rnorm(n, 0, sigma)
  xt <- seq(0, 20, length.out = n_test)
  list(train = data.frame(x = x, y = y),
       test = data.frame(x = xt, y_true = f(xt)),
       f_true = f)
}

draw_convex_x <- function(n, xr = c(-10, 10), edge_k = 4, stratified = TRUE,
                          frac_rep = 0.10, rep_times = 3) {
  k <- min(edge_k, floor(n / 5))
  n_core <- n - 2 * max(k, 0)
  x_edge_l <- if (k > 0) runif(k, xr[1], mean(xr)) else numeric(0)
  x_edge_r <- if (k > 0) runif(k, mean(xr), xr[2]) else numeric(0)
  if (!stratified || n_core <= 0) {
    x_core <- runif(max(n_core, 0), xr[1], xr[2])
  } else {
    breaks <- seq(xr[1], xr[2], length.out = n_core + 1)
    x_core <- vapply(seq_len(n_core), function(i) runif(1, breaks[i], breaks[i + 1]), numeric(1))
  }
  x <- sort(c(x_edge_l, x_core, x_edge_r))
  if (frac_rep > 0 && rep_times > 1) {
    n_rep <- max(0, floor(frac_rep * length(x)))
    if (n_rep > 0) x <- sort(c(x, rep(x[sample(seq_along(x), n_rep)], each = rep_times - 1)))
  }
  x
}

draw_convex_dataset <- function(func_name, run, n = NULL, n_test = 100, sigma = NULL, seed = 42) {
  f <- convex_functions()[[func_name]]
  if (is.null(f)) stop("Unknown convex function: ", func_name, call. = FALSE)
  n <- if (is.null(n)) if (func_name == "cosh") 60 else 50 else n
  sigma <- if (is.null(sigma)) if (func_name == "cosh") 0.2 else 0.3 else sigma
  set.seed(seed + run - 1L)
  x <- draw_convex_x(n)
  y <- f(x) + rnorm(length(x), 0, sigma)
  xt <- seq(-10, 10, length.out = n_test)
  list(train = data.frame(x = x, y = y),
       test = data.frame(x = xt, y_true = f(xt)),
       f_true = f)
}

crash_2d_function <- function() {
  function(y2, y3) {
    t <- (20 / 3) * y3 - 10
    2.5 + 0.1 * (y2 - 7.25) - 4 / (1 + exp(-(t + 4)))
  }
}

draw_crash_2d_dataset <- function(run, n_train = 30, n_test_per_edge = 4,
                                  sigma = 0, seed = 42) {
  set.seed(seed + run - 1L)
  f <- crash_2d_function()
  y2_min <- 6.0
  y2_max <- 8.5
  y3_min <- 0.0
  y3_max <- 3.0
  to_inputs <- function(y2, y3) {
    data.frame(
      x1 = (y2 - y2_min) / (y2_max - y2_min),
      x2 = 1 - (y3 - y3_min) / (y3_max - y3_min)
    )
  }

  y2_train <- y2_min + (y2_max - y2_min) * runif(n_train)
  y3_train <- 0.5 + (2.5 - 0.5) * runif(n_train)
  z_true_train <- f(y2_train, y3_train)
  z_train <- z_true_train + rnorm(n_train, 0, sigma)

  n_test <- 2 * n_test_per_edge
  y2_test <- y2_min + (y2_max - y2_min) * runif(n_test)
  y3_test <- c(
    y3_min + (0.5 - y3_min) * runif(n_test_per_edge),
    2.5 + (y3_max - 2.5) * runif(n_test_per_edge)
  )
  z_true_test <- f(y2_test, y3_test)

  train_x <- to_inputs(y2_train, y3_train)
  test_x <- to_inputs(y2_test, y3_test)
  list(
    train = data.frame(y2 = y2_train, y3 = y3_train, train_x, y = z_train,
                       z_true = z_true_train),
    test = data.frame(y2 = y2_test, y3 = y3_test, test_x,
                      y_true = z_true_test),
    f_true = f
  )
}
