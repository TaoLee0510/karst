# tasks.R -- stage manifests, task digests, attempts, reconciliation and cost (W08; plan 13). Used by scripts/run.R only.
# A stage is planned by config/stages/<stage>.R, which defines plan_stage(run) and returns one row per task:
#   task (unique name), class (cost class), script (below CODE), args (space separated), libs, inputs, sources (comma separated, with the prefix RUN/, OLD/ or CODE/), output (.rds below the run), mem (GB), timing (TRUE: in the timing subset)
# The digest covers all of it plus the content of script, sources, inputs and the shared objects of the libraries, so changed content is a new task.

UA_ACC_TIERS <- c(4, 8, 16, 32, 64, 128, 256, 512, 1000)
ua_acc_need <- c("task", "class", "script", "args", "libs", "inputs", "sources", "output", "mem", "timing")
ua_acc_split <- function(x) { x <- strsplit(ifelse(is.na(x), "", x), ",", fixed = TRUE)[[1L]]; x[nzchar(x)] }
ua_acc_path <- function(token) {                                      # RUN/x, OLD/x, CODE/x -> absolute; anything else is refused
  root <- sub("/.*", "", token); if (!all(root %in% c("RUN", "OLD", "CODE")) || any(grepl("(^|/)[.][.](/|$)", token))) ua_acc_stop(paste("a path must start with RUN/, OLD/ or CODE/:", token[1L]), "guard")
  file.path(unname(Sys.getenv(c("RUN", "OLD", "CODE")))[match(root, c("RUN", "OLD", "CODE"))], sub("^[^/]*/", "", token))
}
ua_acc_stage_ok <- function(stage) if (length(stage) != 1L || !grepl("^[A-Za-z0-9][A-Za-z0-9-]*$", stage)) ua_acc_stop("a stage needs a name of letters, digits and -") else stage

ua_acc_digests <- function(tasks) {
  memo <- new.env(); h <- function(f) { if (is.null(memo[[f]])) memo[[f]] <- ua_acc_sha256(f); memo[[f]] }
  of <- function(tokens) vapply(tokens, function(t) h(ua_acc_path(t)), "", USE.NAMES = FALSE)
  so <- function(l) { f <- sort(Sys.glob(file.path(ua_acc_path(l), "*", "libs", "*.so")), method = "radix"); if (!length(f)) ua_acc_stop(paste("no built package in the library:", l), "missing_input"); vapply(f, h, "", USE.NAMES = FALSE) }
  vapply(seq_len(nrow(tasks)), function(i) { t <- tasks[i, ]; s <- ua_acc_split(t$sources); n <- ua_acc_split(t$inputs); l <- ua_acc_split(t$libs)
    ua_acc_task_digest(list(task = t$task, script = t$script, args = t$args, output = t$output, script_sha = h(file.path(Sys.getenv("CODE"), t$script)), sources = s, sources_sha = of(s), inputs = n, inputs_sha = of(n), libs = l, libs_sha = unlist(lapply(l, so)))) }, "")
}
ua_acc_stage_files <- function(run, stage) sort(Sys.glob(file.path(run, "manifest", "stages", stage, "tasks.v??.tsv")), method = "radix")
ua_acc_stage_read <- function(run, stage, version = NULL) {
  f <- if (is.null(version)) utils::tail(ua_acc_stage_files(run, stage), 1L) else file.path(run, "manifest", "stages", stage, sprintf("tasks.v%02d.tsv", as.integer(version)))
  if (!length(f) || !file.exists(f)) ua_acc_stop(paste("the stage has no task list:", stage), "missing_input")
  x <- ua_acc_read_tsv(f); attr(x, "file") <- f; attr(x, "version") <- as.integer(sub(".*v([0-9]{2})[.]tsv$", "\\1", f)); x
}
# Writes the task list as a new version, only when its content changed; earlier versions stay. The stage record points to its parent and to the run's marker.
ua_acc_stage_plan <- function(run, stage) {
  f <- file.path(Sys.getenv("CODE"), "config", "stages", paste0(ua_acc_stage_ok(stage), ".R")); if (!file.exists(f)) ua_acc_stop(paste("this stage is not built yet:", stage), "missing_input")
  e <- new.env(parent = globalenv()); sys.source(f, envir = e); x <- e$plan_stage(run)
  if (length(m <- setdiff(ua_acc_need, names(x)))) ua_acc_stop(paste("the task list lacks:", paste(m, collapse = ", "))); x <- x[ua_acc_need]
  if (!nrow(x) || anyDuplicated(x$task) || anyDuplicated(x$output)) ua_acc_stop("the task list is empty, or a task or an output appears twice")
  if (any(!grepl("[.]rds$", x$output) | grepl("^/|[.][.]", x$output))) ua_acc_stop("an output must be an .rds file below the run")
  if (any(!x$mem %in% UA_ACC_TIERS)) ua_acc_stop("mem must be one of the memory tiers")
  x$digest <- ua_acc_digests(x); old <- ua_acc_stage_files(run, stage); v <- length(old)
  if (v && identical(ua_acc_read_tsv(old[v])$digest, x$digest)) return(ua_acc_stage_read(run, stage))
  g <- file.path(run, "manifest", "stages", stage, sprintf("tasks.v%02d.tsv", v + 1L)); sha <- ua_acc_write_tsv(x, g)
  ua_acc_write_tsv(data.frame(item = c("schema", "stage", "version", "tasks", "tasks_sha256", "parent", "parent_sha256", "marker_sha256", "planner_sha256", "written_utc"),
    value = c(UA_ACC_SCHEMA, stage, v + 1L, nrow(x), sha, if (v) basename(old[v]) else "RUN_MARKER.tsv", ua_acc_sha256(if (v) old[v] else file.path(run, "manifest", "RUN_MARKER.tsv")), ua_acc_sha256(file.path(run, "manifest", "RUN_MARKER.tsv")), ua_acc_sha256(f), ua_acc_utc())),
    sub("tasks", "stage", g, fixed = TRUE))
  ua_acc_stage_read(run, stage)
}
# Content now against the digests of the list: a change is a defect of the plan (make a new version), a missing file is a missing input.
ua_acc_stage_validate <- function(tasks) { d <- ua_acc_digests(tasks); if (any(b <- d != tasks$digest)) ua_acc_stop(sprintf("%d of %d tasks no longer match their digest (first: %s); plan the stage again", sum(b), nrow(tasks), tasks$task[b][1L])); invisible(TRUE) }
ua_acc_states <- function(run, stage, tasks) { s <- lapply(tasks$digest, function(d) ua_acc_task_state(run, stage, d)); tasks$state <- vapply(s, `[[`, "", "state"); tasks$attempts <- as.integer(vapply(s, `[[`, 1, "attempts")); tasks$record <- lapply(s, `[[`, "receipt"); tasks }

# Rows to submit. Never tried: yes. Failed: only for a memory failure (next tier). Done: no. Running: no (the monitor closes it from the scheduler's record first).
ua_acc_pending <- function(run, stage, tasks, timing_only = FALSE) {
  x <- ua_acc_states(run, stage, tasks); oom <- vapply(seq_len(nrow(x)), function(i) x$state[i] == "failed" && identical(unname(x$record[[i]]["reason"]), "OUT_OF_MEMORY"), NA)
  used <- vapply(seq_len(nrow(x)), function(i) if (oom[i]) suppressWarnings(as.numeric(x$record[[i]]["mem_gb"])) else NA_real_, 1)
  x$tier <- ifelse(oom, UA_ACC_TIERS[pmin(match(used, UA_ACC_TIERS) + 1L, length(UA_ACC_TIERS))], x$mem); top <- oom & used %in% max(UA_ACC_TIERS)
  x$index <- seq_len(nrow(x)); x[(x$state == "none" | oom & !top) & (!timing_only | x$timing), c("index", "task", "tier")]
}
ua_acc_array_spec <- function(i) { i <- sort(unique(as.integer(i))); g <- cumsum(c(TRUE, diff(i) != 1L)); paste(vapply(split(i, g), function(r) if (length(r) == 1L) as.character(r) else paste0(r[1L], "-", r[length(r)]), ""), collapse = ",") }

# One task: start record, child process in its own R with the libraries of the task, receipt. The child writes list(status, reason, value) with ua_acc_task_result().
ua_acc_run_task <- function(run, stage, tasks, i) {
  if (is.na(i) || i < 1L || i > nrow(tasks)) ua_acc_stop("no such task number"); t <- tasks[i, ]; job <- Sys.getenv(c("SLURM_JOB_ID", "SLURM_ARRAY_JOB_ID", "SLURM_ARRAY_TASK_ID", "SLURM_RESTART_COUNT")); mem <- Sys.getenv("ACC_MEM_GB", "NA")
  ua_acc_stage_validate(t); st <- ua_acc_task_state(run, stage, t$digest)
  if (st$state == "done") { cat("already done:", t$task, "\n"); return(invisible(0L)) }
  if (st$state == "running") {                                        # Slurm requeues a job after a node failure under the same id: then the attempt that died is closed here; anything else is ambiguous
    if (!(nzchar(job[4L]) && job[4L] != "0" && identical(unname(st$receipt[["job"]]), unname(job[1L])))) ua_acc_stop(paste("an attempt of this task has no end; run hpc/monitor.sh --reconcile first:", t$task))
    ua_acc_close(run, stage, t, st, "REQUEUED") }
  a <- st$attempts + 1L; t0 <- ua_acc_utc(); e0 <- proc.time()[["elapsed"]]; out <- file.path(run, t$output); id <- substr(t$digest, 1L, 16L); tmp <- file.path(run, "tmp", "tasks", paste0(id, sprintf(".a%02d", a))); dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  if (file.exists(out)) ua_acc_stop(paste("the output exists but no attempt completed it:", t$output))
  ua_acc_write_tsv(data.frame(item = c("task", "job", "array_job", "array_task", "mem_gb", "host", "started_utc"), value = c(t$task, job[1:3], mem, Sys.info()[["nodename"]], t0)), ua_acc_start_file(run, stage, t$digest, a))
  log <- file.path(run, "logs", stage, paste0(id, sprintf(".a%02d.log", a))); dir.create(dirname(log), recursive = TRUE, showWarnings = FALSE); part <- file.path(tmp, "out.rds")
  libs <- paste(c(vapply(ua_acc_split(t$libs), ua_acc_path, ""), Sys.getenv("ACC_R_LIBS_BASE")), collapse = ":")
  cpu0 <- sum(proc.time()[4:5]); code <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(Sys.getenv("CODE"), t$script)), strsplit(t$args, " ", fixed = TRUE)[[1L]]), stdout = log, stderr = log,
    env = c(paste0("R_LIBS=", shQuote(libs)), paste0("ACC_TASK_OUT=", shQuote(part)), paste0("TMPDIR=", shQuote(tmp)))); cpu <- sum(proc.time()[4:5]) - cpu0
  r <- if (code == 0L && file.exists(part)) readRDS(part) else NULL; good <- is.list(r) && is.character(r$status) && length(r$status) == 1L
  if (code == 0L && !good) code <- 1L
  if (code == 0L) { dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE); if (!file.rename(part, ua_acc_write_path(out))) ua_acc_stop("cannot move the output into place") }
  sha <- if (code == 0L) ua_acc_sha256(out) else NA
  reason <- if (code == 0L) r$reason else switch(as.character(code), "3" = "missing input", "4" = "OUT_OF_MEMORY", "5" = "forbidden read", "137" = if (nzchar(job[1L])) "OUT_OF_MEMORY" else "killed by signal 9", if (code > 128L) paste("killed by signal", code - 128L) else "software error")
  ua_acc_write_receipt(run, stage, t$digest, a, list(task = t$task, technical_status = if (code == 0L) "completed" else "failed", scientific_status = if (code == 0L) r$status else NA, reason = if (is.null(reason)) "" else reason, output = t$output, output_sha256 = sha, exit_code = code,
    started_utc = t0, ended_utc = ua_acc_utc(), elapsed_s = proc.time()[["elapsed"]] - e0, cpu_s = cpu, class = t$class, job = job[1L], array_job = job[2L], array_task = job[3L], mem_gb = mem, host = Sys.info()[["nodename"]], R = R.version.string))
  cat(sprintf("%s: exit %d, %s, %.0f s\n", t$task, code, if (code == 0L) r$status else reason, proc.time()[["elapsed"]] - e0)); if (code != 0L) quit(status = code); invisible(0L)
}
# Ends an attempt that the scheduler ended (memory, time, cancelled, requeued). Only called with the scheduler's word.
ua_acc_close <- function(run, stage, t, st, reason) {
  r <- st$receipt; ua_acc_write_receipt(run, stage, t$digest, st$attempts, list(task = t$task, technical_status = "failed", scientific_status = NA, reason = reason, output = t$output, output_sha256 = NA, exit_code = NA, started_utc = r[["started_utc"]], ended_utc = ua_acc_utc(), job = r[["job"]], array_job = r[["array_job"]], array_task = r[["array_task"]], mem_gb = r[["mem_gb"]], class = t$class, host = r[["host"]]))
}
# sacct: table with JobIDRaw and State. An open attempt whose job is over is closed with the scheduler's state; one that still runs, or is unknown, is left and counted.
ua_acc_stage_reconcile <- function(run, stage, tasks, sacct = NULL) {
  x <- ua_acc_states(run, stage, tasks); open <- which(x$state == "running"); left <- 0L
  over <- c(OUT_OF_MEMORY = "OUT_OF_MEMORY", TIMEOUT = "TIMEOUT", CANCELLED = "CANCELLED", FAILED = "FAILED", COMPLETED = "ended without a receipt", BOOT_FAIL = "BOOT_FAIL", DEADLINE = "DEADLINE")
  for (i in open) { j <- x$record[[i]][["job"]]; s <- if (is.null(sacct) || is.na(j) || !nzchar(j)) NA else sub(" .*", "", sacct$State[match(j, sacct$JobIDRaw)])
    if (!is.na(s) && s %in% names(over)) ua_acc_close(run, stage, tasks[i, ], ua_acc_task_state(run, stage, tasks$digest[i]), over[[s]]) else left <- left + 1L }
  out <- ua_acc_reconcile(run, stage, tasks$digest); c(out, open_attempts = left)
}
# Cost per class from finished tasks (sacct's MaxRSS when given), and the total for the whole stage.
ua_acc_stage_cost <- function(run, stage, tasks, sacct = NULL) {
  x <- ua_acc_states(run, stage, tasks); d <- x[x$state == "done", ]; if (!nrow(d)) ua_acc_stop("no finished task to take the cost from", "missing_input"); num <- function(n) vapply(d$record, function(r) suppressWarnings(as.numeric(r[n])), 1); d$s <- num("elapsed_s"); d$cpu <- num("cpu_s"); j <- vapply(d$record, function(r) unname(r["job"]), "")
  d$rss <- if (is.null(sacct)) NA_real_ else sacct$rss_gb[match(j, sacct$JobIDRaw)]
  do.call(rbind, lapply(split(d, d$class), function(k) { n <- sum(tasks$class == k$class[1L]); q <- function(v, p) if (all(is.na(v))) NA_real_ else unname(stats::quantile(v, p, na.rm = TRUE, type = 7))
    data.frame(class = k$class[1L], measured = nrow(k), planned = n, median_s = stats::median(k$s), p90_s = q(k$s, .9), median_cpu_s = stats::median(k$cpu), max_rss_gb = q(k$rss, 1), total_cpu_h = n * mean(k$s) / 3600, total_cpu_h_p90 = n * q(k$s, .9) / 3600, stringsAsFactors = FALSE) }))
}
