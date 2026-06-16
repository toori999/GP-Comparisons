fit_predict_bf <- function(train, test, constraint = c("monotonicity", "convexity"), control = list()) {
  if (!requireNamespace("lineqGPR", quietly = TRUE)) {
    stop("Package 'lineqGPR' is required for BF/AGP method.", call. = FALSE)
  }
  if (length(constraint) == 1) {
    constraint <- match.arg(constraint, c("monotonicity", "convexity", "none"))
  } else {
    allowed_constraints <- c("none", "monotonicity", "convexity")
    if (any(!constraint %in% allowed_constraints)) {
      stop("Invalid BF/AGP constraint type.", call. = FALSE)
    }
  }
  feature_cols <- setdiff(intersect(names(train), names(test)), c("y", "y_true"))
  if (length(feature_cols) == 0) {
    stop("No shared feature columns found for BF/AGP method.", call. = FALSE)
  }
  d <- length(feature_cols)
  if (length(constraint) == 1) constraint <- rep(constraint, d)
  if (length(constraint) != d) {
    stop("BF/AGP constraint vector must match the number of input dimensions.",
         call. = FALSE)
  }
  m <- if (is.null(control$m)) 5 else control$m
  nsim <- if (is.null(control$nsim)) 1000 else control$nsim
  maxeval <- if (is.null(control$maxeval)) 200 else control$maxeval
  seed <- if (is.null(control$seed)) 7 else control$seed
  simulate_seed <- if (is.null(control$simulate_seed)) seed else control$simulate_seed
  scale_inputs <- if (is.null(control$scale_inputs)) TRUE else isTRUE(control$scale_inputs)
  nugget <- if (is.null(control$nugget)) 1e-3 else control$nugget
  x <- as.matrix(as.data.frame(lapply(train[feature_cols], as.numeric)))
  y <- as.numeric(train$y)
  xt <- as.matrix(as.data.frame(lapply(test[feature_cols], as.numeric)))
  initial_varnoise <- if (!is.null(control$initial_varnoise)) {
    control$initial_varnoise
  } else if (!is.null(control$varnoise)) {
    control$varnoise
  } else {
    max(var(y), 1e-6) * 0.1
  }
  ftol_abs <- if (is.null(control$ftol_abs)) 1e-3 else control$ftol_abs
  bounds_varnoise <- if (is.null(control$bounds_varnoise)) c(1e-6, Inf) else control$bounds_varnoise
  observation_noise <- isTRUE(control$observation_noise)
  old_seed <- if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
    get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  } else {
    NULL
  }
  on.exit({
    if (is.null(old_seed)) {
      if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
        rm(".Random.seed", envir = .GlobalEnv)
      }
    } else {
      assign(".Random.seed", old_seed, envir = .GlobalEnv)
    }
  }, add = TRUE)
  set.seed(seed)
  if (scale_inputs) {
    mins <- apply(rbind(x, xt), 2, min)
    maxs <- apply(rbind(x, xt), 2, max)
    span <- maxs - mins
    if (any(!is.finite(span)) || any(span <= 0)) {
      stop("Invalid input range for BF/AGP scaling.", call. = FALSE)
    }
    x_train <- sweep(sweep(x, 2, mins, "-"), 2, span, "/")
    x_test <- sweep(sweep(xt, 2, mins, "-"), 2, span, "/")
  } else {
    x_train <- x
    x_test <- xt
  }
  model <- lineqGPR::create(class = "lineqAGP", x = x_train, y = y,
                            constrType = constraint, m = m)
  for (j in seq_len(d)) model$kernParam[[j]]$par <- c(1, 2)
  model$nugget <- nugget
  model$varnoise <- initial_varnoise
  t0 <- proc.time()[["elapsed"]]
  model <- lineqGPR::lineqGPOptim(
    model,
    x0 = unlist(lapply(model$kernParam, `[[`, "par")),
    eval_f = "logLik",
    additive = TRUE,
    opts = list(algorithm = "NLOPT_LD_MMA",
                print_level = 0,
                ftol_abs = ftol_abs,
                maxeval = maxeval,
                check_derivatives = FALSE),
    lb = rep(1e-2, 2 * d),
    ub = rep(c(5, 3), d),
    estim.varnoise = TRUE,
    bounds.varnoise = bounds_varnoise
  )
  sim <- simulate(model, nsim = nsim, seed = simulate_seed, xtest = x_test)
  phi_test <- do.call(cbind, sim$Phi.test)
  draws <- phi_test %*% sim$xiAll.sim[seq_len(ncol(phi_test)), , drop = FALSE]
  mean <- rowMeans(draws)
  latent_var <- pmax(apply(draws, 1, var), 1e-12)
  if (observation_noise) {
    sd <- sqrt(pmax(latent_var + model$varnoise, 1e-12))
    band <- stats::qnorm(0.975) * sd
    lo <- mean - band
    hi <- mean + band
    uq_type <- "finite_basis_predictive_with_noise"
  } else {
    sd <- sqrt(latent_var)
    lo <- apply(draws, 1, stats::quantile, probs = 0.025)
    hi <- apply(draws, 1, stats::quantile, probs = 0.975)
    uq_type <- "finite_basis_posterior"
  }
  prediction_result(
    mean = mean,
    lo = lo,
    hi = hi,
    sd = sd,
    draws = draws,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = uq_type,
    model = model
  )
}
