# W1.1, supplementary to gate I1: with the option unset, the code paths that
# I1 does not reach (other initial states, more than two time points, the
# rate range, the alfak outputs) give the same results in lib_known as in
# lib_base. One small pilot data set (a control, 45 states).
#
#   Rscript checks/w11_other_paths.R lib_base
#   Rscript checks/w11_other_paths.R lib_known
#   Rscript checks/w11_other_paths.R compare      (loads no karst)
#
# The third time point of the multi-time-point fits is a copy of the second,
# at twice the interval: the data only have to be the same in both builds.
# No cohort fit is run.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "w11_common.R"))
options(warn = 1)
what <- commandArgs(TRUE)[[1L]]

if (what == "compare") {
  w11_setup(NULL)
  base <- w11_read("other_paths", "lib_base.rds")
  known <- w11_read("other_paths", "lib_known.rds")
  strip <- function(x) {  # drop run times, at any depth
    if (is.list(x) && !is.data.frame(x)) {
      x <- x[setdiff(names(x), "seconds")]
      x[] <- lapply(x, strip)
    }
    x
  }
  rows <- do.call(rbind, lapply(names(base$results), function(name) {
    b <- base$results[[name]]
    k <- known$results[[name]]
    data.frame(path = name, kind = if (is.character(b)) "error (same in both?)" else class(b)[[1L]],
               differences = nrow(rc_compare(b, k)), identical = identical(strip(unclass(b)), strip(unclass(k))),
               seconds_base = base$seconds[[name]], seconds_known = known$seconds[[name]], stringsAsFactors = FALSE)
  }))
  pass <- identical(names(base$results), names(known$results)) && all(rows$differences == 0L)
  lines <- c("W1.1, supplementary to I1: other code paths with the option unset, lib_known against lib_base",
             sprintf("Compared at %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), base$dataset_id), "",
             sprintf("%-34s %-28s %11s %9s %8s %8s", "path", "result", "differences", "identical", "s base", "s known"),
             sprintf("%-34s %-28s %11d %9s %8.1f %8.1f", rows$path, rows$kind, rows$differences, rows$identical,
                     rows$seconds_base, rows$seconds_known),
             "", sprintf("%s: %d of %d paths without a difference beyond abs 1e-10 or rel 1e-8 (rc_compare); identical() in %d",
                         if (pass) "PASS" else "FAIL", sum(rows$differences == 0L), nrow(rows), sum(rows$identical)))
  writeLines(lines, file.path(w11_out, "other_paths.txt"))
  cat(lines, sep = "\n")
  quit(save = "no")
}

w11_setup(what)
library(karst)
id <- "drv_L10_b_A0_d12_d23_main"
dataset <- w11_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
counts3 <- cbind(counts, counts[, 2L])
colnames(counts3) <- c("0", as.character(dataset$interval), as.character(2 * dataset$interval))
times3 <- c(0, dataset$interval, 2 * dataset$interval)
two <- function(...) c(list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
three <- function(...) c(list(counts3, times = times3, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
quiet <- function(expr) withCallingHandlers(expr, warning = function(w) invokeRestart("muffleWarning"))

paths <- list(
  two_balance = function() do.call(fit_sparse_joint, two(initial_state = "balance")),
  two_free = function() do.call(fit_sparse_joint, two(initial_state = "free")),
  two_auto = function() do.call(fit_sparse_joint, two(initial_state = "auto")),
  two_balance_level_free = function() do.call(fit_sparse_joint, two(initial_state = "balance", balance_level = "free")),
  two_series_template = function() {
    options(karst.sparse_joint_template = "series")
    on.exit(options(karst.sparse_joint_template = NULL))
    do.call(fit_sparse_joint, two(initial_state = "balance"))
  },
  three_anchored_majors = function() do.call(fit_sparse_joint, three(initial_state = "balance")),
  three_anchored_all = function() do.call(fit_sparse_joint, three(initial_state = "balance", intermediate = "all")),
  three_pairwise = function() do.call(fit_sparse_joint, three(initial_state = "balance", series = "pairwise")),
  three_state_space = function() do.call(fit_sparse_joint, three(initial_state = "balance", series = "state_space")),
  fit_karst = function() fit_karst(counts, dt = dataset$interval, beta = dataset$beta,
                                   sparse_joint_control = list(birth_rate = 1, min_cn = 1L, max_cn = 8L)),
  rates = function() {
    fit <- fit_sparse_joint_rates(counts, dt = dataset$interval, beta = dataset$beta, min_cn = 1L, max_cn = 8L,
                                  initial_state = "balance", birth_rate_range = c(0.5, 2))
    list(fit = fit, prediction = stats::predict(fit, dataset$nodes$karyotype[1:300]))
  },
  as_alfak_model = function() as_alfak(do.call(fit_sparse_joint, two(initial_state = "balance")), minobs = 2, seed = 1L),
  as_alfak_own = function() as_alfak(do.call(fit_sparse_joint, two(initial_state = "balance")), minobs = 2, seed = 1L,
                                     xval_target = "own"),
  predict_two_balance = function() stats::predict(do.call(fit_sparse_joint, two(initial_state = "balance")),
                                                  dataset$nodes$karyotype)
)
results <- list()
seconds <- numeric(0)
for (name in names(paths)) {
  rc_task_init(paste("w11_other_paths", id, name, sep = "|"))
  started <- proc.time()[["elapsed"]]
  results[[name]] <- tryCatch(quiet(paths[[name]]()), error = function(e) paste("error:", conditionMessage(e)))
  seconds[[name]] <- proc.time()[["elapsed"]] - started
  cat(sprintf("%-28s %6.1f s  %s\n", name, seconds[[name]],
              if (is.character(results[[name]])) results[[name]] else class(results[[name]])[[1L]]))
}
w11_save(list(lib = what, dataset_id = id, results = results, seconds = seconds, karst = find.package("karst")),
         "other_paths", paste0(what, ".rds"))
