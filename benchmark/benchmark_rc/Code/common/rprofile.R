# R profile of every benchmark_rc process (R_PROFILE_USER, set by
# Code/env/env.sh bench_rscript). Attaches the reproducibility helpers and
# seeds the random number generator from the task key before the script runs.
local({
  home <- Sys.getenv("BENCH_HOME")
  if (!nzchar(home)) stop("BENCH_HOME is not set", call. = FALSE)
  e <- new.env()
  sys.source(file.path(home, "Code", "common", "repro.R"), envir = e)
  attach(e, name = "rc_repro", warn.conflicts = FALSE)
  e$rc_task_init()
  # One line per process: which task, which seed (the job log keeps it).
  message(sprintf("benchmark_rc task seed %d | %s", e$rc_state$task_seed, e$rc_state$task_key))
})
