fit_predict_mbart <- function(train, test, control = list()) {
  if (!requireNamespace("mBART", quietly = TRUE)) {
    stop("Package 'mBART' is required for mBART baseline.", call. = FALSE)
  }
  ntree <- if (is.null(control$ntree)) 50 else control$ntree
  ndpost <- if (is.null(control$ndpost)) 200 else control$ndpost
  nskip <- if (is.null(control$nskip)) 100 else control$nskip
  mgsize <- if (is.null(control$mgsize)) 20 else control$mgsize
  probs <- if (is.null(control$probs)) c(0.025, 0.975) else control$probs
  printevery <- if (is.null(control$printevery)) 1000 else control$printevery
  seed <- control$seed
  if (!is.null(seed)) {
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
  }

  t0 <- proc.time()[["elapsed"]]
  fit <- mBART::monbart(
    x.train = matrix(as.numeric(train$x), ncol = 1),
    y.train = as.numeric(train$y),
    x.test = matrix(as.numeric(test$x), ncol = 1),
    ntree = ntree,
    ndpost = ndpost,
    nskip = nskip,
    mgsize = mgsize,
    probs = probs,
    printevery = printevery
  )
  draws <- fit$yhat.test
  sd <- sqrt(pmax(apply(draws, 2, var), 1e-12))
  prediction_result(
    mean = fit$yhat.test.mean,
    lo = fit$yhat.test.lower,
    hi = fit$yhat.test.upper,
    sd = sd,
    draws = draws,
    time = proc.time()[["elapsed"]] - t0,
    uq_type = "posterior_draws",
    model = fit
  )
}
