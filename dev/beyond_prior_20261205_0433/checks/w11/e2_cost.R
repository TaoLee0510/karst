# W1.1, for the ruling on E2 (coordinator, 2026-12-05): what a fit of the
# two-step domain costs when `max_states` is raised so that no major is lost.
#
#   Rscript checks/w11/e2_cost.R probe <dataset_id> <max_states>
#   Rscript checks/w11/e2_cost.R fit   <dataset_id> <max_states>
#
#   probe   the parts of one fit, timed one by one, with the memory of the
#           process after each: the domain, the problem (kernel, design,
#           priors), the TMB objective (the AD tapes), the first evaluation
#           of the marginal objective (an inner optimisation from the starting
#           values), its gradient, and a second evaluation at other scales (an
#           inner optimisation from the mode just found, as during the search)
#   fit     one fit, the benchmark's call with `domain = "two_step"` and the
#           raised `max_states`. nlminb's own trace is switched on
#           (`control$trace = 1`; it prints one line per iteration of the
#           scale search and changes nothing else), so that the log shows how
#           far the fit got: each candidate history starts a new sequence at
#           iteration 0.
#
# Run by checks/w11/e2_cost_run.sh, which watches the time and the memory of
# the process and stops it at its limits. Every line is flushed as it is
# written. Saves out/e2_cost/<mode>__<dataset_id>__<max_states>.rds when it ends.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
mode <- args[[1L]]; id <- args[[2L]]; max_states <- as.numeric(args[[3L]])
dir.create(file.path(bp_out, "e2_cost"), recursive = TRUE, showWarnings = FALSE)
writeLines(as.character(Sys.getpid()), file.path(bp_out, "e2_cost", paste0(mode, "__", id, "__", args[[3L]], ".pid")))
bp_setup("bp")

rss_mb <- function() as.numeric(system(paste("ps -o rss= -p", Sys.getpid()), intern = TRUE)) / 1024
t_start <- proc.time()[["elapsed"]]
say <- function(...) {
  cat(sprintf("[%7.1f s, %6.0f MB] ", proc.time()[["elapsed"]] - t_start, rss_mb()), sprintf(...), "\n", sep = "")
  flush(stdout())
}
dataset <- bp_dataset(id)
extra <- list(domain = "two_step", max_states = max_states)
say("%s of %s with lib_bp; max_states %s; R process %d", mode, id, format(max_states), Sys.getpid())

if (mode == "probe") {
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  data <- prepare_karst_data(counts, dt = dataset$interval, beta = dataset$beta)
  timed <- function(label, expr) {
    started <- proc.time()[["elapsed"]]
    value <- force(expr)
    seconds <- proc.time()[["elapsed"]] - started
    say("%-46s %8.1f s", label, seconds)
    list(value = value, seconds = seconds, rss_mb = rss_mb())
  }
  # The settings of a single fit, as fit_sparse_joint() stores them, at the
  # first candidate history (the interval).
  settings <- list(birth_rate = 1, birth_rate_log_sd = 0.05, major_frequency = 0.01, major_count = 3,
                   max_states = max_states, min_cn = 1L, max_cn = 8L, shell_power = 0.85, shell_sd = 0.5,
                   initial_frequency = c(mean = log(1e-5), sd = 3), initial_state = "balance",
                   history = dataset$interval, balance_sd = 1, calibration = karst:::sparse_joint_default_calibration,
                   inner_control = list(maxit = 200, tol = 1e-10), domain = "two_step")
  steps <- list()
  steps$domain <- timed("domain (two steps)", karst:::sparse_joint_domain(data$counts, 0.01, 3, max_states, 1L, 8L, steps = 2L))
  domain <- steps$domain$value
  say("states %d, majors %d, observed karyotypes left out %d", length(domain$labels), domain$n_major, length(domain$dropped))
  steps$problem <- timed("problem (domain again, kernel, design, priors)", karst:::sparse_joint_problem(data, settings))
  problem <- steps$problem$value
  say("edges %d; design %d x %d", length(problem$kernel$from), nrow(problem$design$design), ncol(problem$design$design))
  steps$objective <- timed("TMB objective (MakeADFun)",
                           TMB::MakeADFun(problem$tmb_data, problem$parameters, map = problem$map, random = problem$random,
                                          DLL = "karst", silent = TRUE, inner.control = settings$inner_control))
  objective <- steps$objective$value
  say("latent variables %d, free scales %d", length(objective$env$random), length(objective$par))
  steps$first <- timed("first evaluation (inner optimisation from the start)", objective$fn(objective$par))
  say("objective %.4f", as.numeric(steps$first$value))
  steps$gradient <- timed("gradient", objective$gr(objective$par))
  steps$second <- timed("second evaluation (scales moved by 0.1)", objective$fn(objective$par + 0.1))
  say("objective %.4f", as.numeric(steps$second$value))
  out <- list(mode = mode, dataset_id = id, max_states = max_states, states = length(domain$labels),
              majors = domain$n_major, edges = length(problem$kernel$from),
              seconds = vapply(steps, function(s) s$seconds, numeric(1)),
              rss_mb = vapply(steps, function(s) s$rss_mb, numeric(1)),
              total_seconds = proc.time()[["elapsed"]] - t_start, session = bp_session())
  saveRDS(out, file.path(bp_out, "e2_cost", paste0(mode, "__", id, "__", args[[3L]], ".rds")))
  say("probe done")
  quit(save = "no")
}

if (mode != "fit") stop("unknown mode ", mode)
extra$control <- list(eval.max = 200, iter.max = 100, trace = 1)
say("fit starts (nlminb trace below: iteration, objective, log scales; a new candidate history starts at iteration 0)")
warned <- character(0)
fit <- withCallingHandlers(bp_call(dataset, extra), warning = function(w) {
  warned <<- c(warned, conditionMessage(w))
  invokeRestart("muffleWarning")
})
fit_seconds <- proc.time()[["elapsed"]] - t_start
d <- fit$diagnostics
say("fit done: states %d, majors %d, convergence %d, history %s", d$n_states, d$n_major, d$convergence, format(d$history))
print(d$history_profile)
started <- proc.time()[["elapsed"]]
prediction <- stats::predict(fit, dataset$nodes$karyotype)
predict_seconds <- proc.time()[["elapsed"]] - started
say("predict() on %d scored karyotypes: %.1f s; %d not finite", nrow(prediction), predict_seconds,
    sum(!is.finite(prediction$relative_fitness)))
out <- list(mode = mode, dataset_id = id, max_states = max_states, states = d$n_states, majors = d$n_major,
            edges = d$n_edges, convergence = d$convergence, history = d$history, history_profile = d$history_profile,
            scales = fit$trend$scales, fit_seconds = fit_seconds, predict_seconds = predict_seconds, warnings = warned,
            rss_mb_end = rss_mb(), session = bp_session())
saveRDS(out, file.path(bp_out, "e2_cost", paste0(mode, "__", id, "__", args[[3L]], ".rds")))
say("saved")
