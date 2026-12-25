# The optimizer's local callback bindings are wrapped for this fit only.
# State snapshots copy values and never call fn, gr, spHess, report or Newton.
tr_copy <- function(x) unserialize(serialize(x, NULL, version = 2))
tr_hex <- function(x, path) {
  stopifnot(!file.exists(path))
  dput(x, file = path, control = c("keepNA", "keepInteger", "showAttributes", "hexNumeric"))
}
tr_raw <- function(x, path) {
  stopifnot(!file.exists(path))
  saveRDS(x, path, version = 2)
}
tr_state <- function(e) {
  stopifnot(identical(e$random.start, expression(last.par.best[random])))
  tr_copy(list(last = e$last.par, best = e$last.par.best, ok = e$last.par.ok,
               last1 = e$last.par1, last2 = e$last.par2, value_best = e$value.best,
               input = e$last.par.best[e$random]))
}
tr_wrap <- function(fn, kind, record, tape) {
  force(fn); force(kind); force(record); force(tape)
  function(x, ...) {
    idx <- length(record$calls) + 1L
    item <- list(index = idx, kind = kind, z = tr_copy(x), before = tr_state(tape))
    warns <- character()
    err <- NULL
    ans <- NULL
    on.exit({
      item$after <- tr_state(tape)
      item$result <- tr_copy(ans)
      item$error <- err
      item$warnings <- warns
      record$calls[[idx]] <- item
    })
    ans <- withCallingHandlers(fn(x, ...),
      warning = function(w) warns <<- c(warns, conditionMessage(w)),
      error = function(e) err <<- conditionMessage(e))
    ans
  }
}
tr_enter <- function(frame) {
  f <- frame$objective
  g <- frame$gradient
  e <- environment(f)
  stopifnot(identical(e, environment(g)), is.function(e$spHess), !is.null(e$random))
  frames <- sys.frames()
  parents <- Filter(function(p) exists("settings", p, inherits = FALSE) &&
                       exists("objective", p, inherits = FALSE) &&
                       is.list(p$objective) && identical(p$objective$env, e), frames)
  stopifnot(length(parents) == 1L)
  rec <- new.env(parent = emptyenv())
  rec$history <- parents[[1]]$settings$history
  rec$start <- tr_copy(frame$start)
  rec$lower <- tr_copy(frame$lower)
  rec$upper <- tr_copy(frame$upper)
  rec$scale <- tr_copy(frame$scale)
  rec$control <- tr_copy(frame$control)
  rec$random <- tr_copy(e$random)
  rec$tape_par <- tr_copy(e$par)
  rec$start_expression <- tr_copy(e$random.start)
  rec$calls <- list()
  tr_book$records[[length(tr_book$records) + 1L]] <- rec
  frame$objective <- tr_wrap(f, "fn", rec, e)
  frame$gradient <- tr_wrap(g, "gr", rec, e)
  frame$.tr_rec <- rec
}
tr_leave <- function(frame, result) {
  frame$.tr_rec$optimum <- tr_copy(result)
  invisible(NULL)
}
tr_capture_fit <- function(n, seed, observe) {
  if (observe) {
    stopifnot(!inherits(stats::nlminb, "functionWithTrace"))
    tr_book$records <- list()
    suppressMessages(trace("nlminb", where = asNamespace("stats"),
      tracer = quote(.GlobalEnv$tr_enter(environment())),
      exit = quote(.GlobalEnv$tr_leave(environment(), returnValue())), print = FALSE))
    on.exit(suppressMessages(untrace("nlminb", where = asNamespace("stats"))))
  }
  set.seed(seed)
  warnings <- list()
  f <- withCallingHandlers(do.call(karst::fit_sparse_joint,
      c(list(Y, dt = 11, beta = beta), arguments(TRUE, "C2", "singleton", n))),
    warning = function(w) {
      warnings[[length(warnings) + 1L]] <<- list(message = conditionMessage(w), class = class(w))
      invokeRestart("muffleWarning")
    })
  list(fit = numeric_fit(f), warnings = warnings, rng = .Random.seed)
}
tr_same_num <- function(x,y) identical(as.numeric(x), as.numeric(y), num.eq = FALSE)
tr_finite_result <- function(result) length(result) > 0L && all(is.finite(result))
# Registered D1d section 2 discrepancy, relative to the supplied reference.
tr_delta <- function(observed, reference) {
  if (length(observed) != length(reference) || !tr_finite_result(observed) ||
      !tr_finite_result(reference)) return(Inf)
  max(abs(observed - reference) / pmax(1, abs(reference)))
}
tr_branch <- function(a, ri, z, pts) {
  valid <- tr_finite_result(a$result)
  distances <- setNames(rep(NA_real_,length(pts)),names(pts))
  shift <- minimum <- NA_real_
  nearest <- NA_character_
  near_scales <- matches <- best_updated <- NA
  if (valid) {
    u <- a$after$ok[ri]
    stopifnot(length(u)==length(ri),all(is.finite(u)))
    distances <- vapply(pts,function(pt)max(abs(pt$u-u)),0.)
    shift <- max(abs(u-a$before$input))
    nearest <- names(which.min(distances))
    minimum <- min(distances)
    matches <- minimum < 1e-3
    near_scales <- max(abs(a$z-z)) < 1e-7
    best_updated <- !tr_same_num(a$after$best,a$before$best)
  }
  data.frame(call=a$index,kind=a$kind,finite=valid,distance_from_warm_start=shift,
    best_updated=best_updated,near_selected_scales=near_scales,nearest=nearest,
    nearest_distance=minimum,within_registered_mode_distance=matches,
    t(as.matrix(setNames(distances,paste0("distance_",names(distances))))),check.names=FALSE)
}
