# run.R --run DIR COMMAND [options] -- the one entry point (plan 13.2). Environment of scripts/acc_env.sh. Exit: 0 done, 1 defect, 3 missing input, 4 resource, 5 guard refusal.
#   census --include historical,ua,coupling,trj --check-anti-joins   the landscape register (Mac only: it reads files of the repository)
#   lineage                        links between data sets of common origin, and the families
#   freeze --panels E,D,X --include-failures   fix the sample lists; a second run only checks that the same lists come out
#   preflight --tests T01,T02      run tests, each in its own process          plan --stage S --dry-run    write or confirm the task list; never submits
#   validate --stage S             contents still match the digests            pending --stage S [--timing-only]   "<GB> <array numbers>" for hpc/submit.sh
#   task --stage S --index N       run one task and write its receipt          reconcile --stage S [--sacct FILE]  close dead attempts, count
#   cost --stage S [--sacct FILE]  cost per class and for the stage            verify --stage S            outputs still have their recorded hashes
#   gate --stage S [--require G0]  record that a stage is complete             status                      all stages
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({
  a <- commandArgs(TRUE); o <- list(); cmd <- NULL; i <- 1L; known <- c("run", "tests", "stage", "index", "sacct", "require", "version", "include", "panels"); flags <- c("dry-run", "timing-only", "pending-only", "require-input-hashes", "use-timing", "no-refit", "write-receipt", "check-anti-joins", "include-failures")
  while (i <= length(a)) { k <- sub("^--", "", a[i]); if (!startsWith(a[i], "--")) { if (!is.null(cmd)) ua_acc_stop(paste("two commands:", a[i])); cmd <- a[i] } else if (k %in% flags) o[[k]] <- TRUE else if (k %in% known) { i <- i + 1L; if (i > length(a)) ua_acc_stop(paste("no value for", a[i - 1L])); o[[k]] <- a[i] } else ua_acc_stop(paste("unknown option:", a[i])); i <- i + 1L }
  later <- c("lock", "coverage", "seal", "audit", "report")
  if (is.null(cmd)) ua_acc_stop("no command; see the first lines of scripts/run.R")
  if (cmd %in% later) ua_acc_stop(paste("this command is not built yet:", cmd), "missing_input")
  run <- Sys.getenv("RUN"); if (!is.null(o$run) && !identical(normalizePath(o$run), normalizePath(run))) ua_acc_stop("--run and RUN name different runs", "guard")
  if (cmd == "freeze") ua_acc_boot(own = c("tasks.R", "designs.R", "freeze.R")) else if (cmd == "lineage") ua_acc_boot(packages = "digest", old = c("R/kn_tables_lib.R", "R/kn_run2_lib.R", "R/kn_l2d_cpl_landscape.R", "R/kn_l2d_cpl_tables_Ver2.R"), own = c("tasks.R", "census.R", "designs.R", "lineage.R")) else if (cmd == "census") ua_acc_boot(old = c("R/kn_tables_lib.R", "R/kn_tables_v4.R", "R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_landscape.R"), own = c("tasks.R", "census.R"), census = TRUE) else ua_acc_boot(own = "tasks.R")
  stage <- if (is.null(o$stage)) NULL else ua_acc_stage_ok(o$stage); rows <- function() ua_acc_stage_read(run, if (is.null(stage)) ua_acc_stop("--stage is missing") else stage, o$version)
  sacct <- function() { if (is.null(o$sacct)) return(NULL); x <- utils::read.delim(o$sacct, sep = "|", stringsAsFactors = FALSE, colClasses = "character"); u <- c(K = 2^20, M = 2^10, G = 1, T = 2^-10); m <- x$MaxRSS; g <- suppressWarnings(as.numeric(sub("[KMGT]$", "", m)) / u[sub(".*([KMGT])$", "\\1", m)]); b <- sub("[.].*", "", x$JobIDRaw)
    r <- tapply(g, b, function(v) if (all(is.na(v))) NA_real_ else max(v, na.rm = TRUE)); x <- x[!grepl(".", x$JobIDRaw, fixed = TRUE), ]; x$rss_gb <- as.numeric(r[x$JobIDRaw]); x }
  gate_file <- function(g) file.path(run, "manifest", "gates", paste0(ua_acc_stage_ok(g), ".tsv")); show <- function(x) cat(paste0(names(x), "=", x, collapse = " "), "\n")
  switch(cmd,
    preflight = { t <- ua_acc_split(if (is.null(o$tests)) ua_acc_stop("--tests is missing") else o$tests); s <- lapply(t, function(n) { s <- file.path(Sys.getenv("CODE"), "tests", paste0(n, c(".sh", ".R"))); s <- s[file.exists(s)]; if (length(s)) s else NA_character_ }); t <- rep(t, lengths(s)); f <- unlist(s); part <- ifelse(is.na(f), t, basename(f))   # a test may have a shell and an R part: both run
      dir.create(file.path(run, "logs", "tests"), recursive = TRUE, showWarnings = FALSE); lib <- file.path(run, "build", "baseline", "lib")
      code <- unlist(parallel::mclapply(seq_along(t), function(j) if (is.na(f[j])) NA_integer_ else system2(if (grepl("[.]sh$", f[j])) "bash" else file.path(R.home("bin"), "Rscript"), c(if (!grepl("[.]sh$", f[j])) "--vanilla", shQuote(f[j]), if (grepl("[.]sh$", f[j])) c("--run", shQuote(run))),
        stdout = file.path(run, "logs", "tests", paste0(part[j], ".log")), stderr = file.path(run, "logs", "tests", paste0(part[j], ".log")), env = paste0("R_LIBS=", shQuote(paste(c(lib, Sys.getenv("ACC_R_LIBS_BASE")), collapse = ":")))), mc.cores = if (nzchar(Sys.getenv("SLURM_JOB_ID"))) 1L else 3L))
      r <- data.frame(test = t, part = part, exit = code, result = ifelse(is.na(code), "not built", ifelse(code == 0L, "pass", "fail")), at_utc = ua_acc_utc(), stringsAsFactors = FALSE); print(r, row.names = FALSE)
      # one file per test part, so that several jobs may each run some of the tests; preflight.tsv is the last result of every part
      d <- file.path(run, "checks", "preflight"); for (j in seq_len(nrow(r))) ua_acc_write_tsv(r[j, ], file.path(d, paste0(r$part[j], ".tsv")), overwrite = TRUE); f <- sort(Sys.glob(file.path(d, "*.tsv"))); ua_acc_write_tsv(do.call(rbind, lapply(f, ua_acc_read_tsv)), file.path(run, "checks", "preflight.tsv"), overwrite = TRUE)
      if (any(r$result != "pass")) ua_acc_stop("preflight does not pass") },
    census = { if (!setequal(ua_acc_split(if (is.null(o$include)) "" else o$include), c("historical", "ua", "coupling", "trj"))) ua_acc_stop("census needs --include historical,ua,coupling,trj: a part alone is not a register")
      x <- ua_acc_census(); k <- ua_acc_census_check(x); d <- file.path(run, "manifest", "census"); frozen <- dir.exists(file.path(run, "manifest", "freeze"))
      for (n in c("conditions", "aliases", "views", "scenarios", "rates", "sources")) { f <- file.path(d, paste0(n, ".tsv")); old <- if (file.exists(f)) ua_acc_sha256(f) else NA; new <- ua_acc_write_tsv(x[[n]], if (frozen) paste0(f, ".check") else f, overwrite = TRUE); if (frozen && !identical(old, new)) ua_acc_stop(paste("the register changed after the freeze:", n)) }
      ua_acc_write_tsv(k, file.path(d, "checks.tsv"), overwrite = TRUE); print(k, row.names = FALSE, right = FALSE); cat(nrow(x$conditions), "laws,", nrow(x$aliases), "names,", nrow(x$scenarios), "scenarios\n"); if (!all(k$pass)) ua_acc_stop("the register does not pass its checks") },
    freeze = { if (!setequal(ua_acc_split(if (is.null(o$panels)) "" else o$panels), c("E", "D", "X")) || !isTRUE(o[["include-failures"]])) ua_acc_stop("freeze needs --panels E,D,X --include-failures")
      x <- ua_acc_freeze(run); d <- file.path(run, "manifest", "freeze"); if (dir.exists(d)) { for (n in names(x)) { f <- file.path(run, "tmp", paste0("freeze_check_", n, ".tsv")); if (!identical(ua_acc_write_tsv(x[[n]], f, overwrite = TRUE), ua_acc_sha256(file.path(d, paste0(n, ".tsv"))))) ua_acc_stop(paste("the frozen list would differ now:", n)) }; cat("frozen before; made again with the same content\n")
      } else { sha <- vapply(names(x), function(n) ua_acc_write_tsv(x[[n]], file.path(d, paste0(n, ".tsv"))), ""); up <- Sys.glob(file.path(run, "manifest", c("census", "lineage"), "*.tsv")); ua_acc_write_tsv(data.frame(file = c(paste0("freeze/", names(x), ".tsv"), sub(".*/manifest/", "", up)), sha256 = c(unname(sha), ua_acc_sha256(up))), file.path(d, "FROZEN.tsv")) }
      cat(paste(names(x), vapply(x, nrow, 1L), collapse = ", "), "rows\n") },
    lineage = { x <- ua_acc_lineage(); d <- file.path(run, "manifest", "lineage"); if (dir.exists(file.path(run, "manifest", "freeze"))) ua_acc_stop("the lists are frozen: the families do not change any more"); for (n in names(x)) ua_acc_write_tsv(x[[n]], file.path(d, paste0(n, ".tsv")), overwrite = TRUE); print(x$checks, row.names = FALSE, right = FALSE) },
    plan = { if (!isTRUE(o[["dry-run"]])) ua_acc_stop("plan needs --dry-run: it writes the task list and submits nothing"); x <- ua_acc_stage_plan(run, stage); cat(sprintf("%s: version %d, %d tasks\n", stage, attr(x, "version"), nrow(x))); print(as.data.frame(table(class = x$class, timing = x$timing, mem_gb = x$mem), responseName = "tasks") |> subset(tasks > 0), row.names = FALSE) },
    validate = { x <- rows(); ua_acc_stage_validate(x); cat(nrow(x), "tasks match their digests\n") },
    pending = { p <- ua_acc_pending(run, stage, rows(), isTRUE(o[["timing-only"]])); for (m in sort(unique(p$tier))) cat(m, ua_acc_array_spec(p$index[p$tier == m]), "\n") },
    task = ua_acc_run_task(run, stage, rows(), as.integer(o$index)),
    reconcile = show(ua_acc_stage_reconcile(run, stage, rows(), sacct())),
    cost = { x <- rows(); r <- ua_acc_stage_cost(run, stage, x, sacct()); ua_acc_write_tsv(r, file.path(run, "tables", sprintf("cost_%s.v%02d.tsv", stage, attr(x, "version"))), overwrite = TRUE); print(r, row.names = FALSE, digits = 3) },
    verify = { x <- ua_acc_states(run, stage, rows()); cat(sum(x$state == "done"), "of", nrow(x), "outputs present with their recorded hash\n"); if (any(x$state != "done")) ua_acc_stop("not every task is done") },
    gate = { for (g in ua_acc_split(if (is.null(o$require)) "" else o$require)) if (!file.exists(gate_file(g))) ua_acc_stop(paste("an earlier gate has no record:", g), "missing_input")
      if (file.exists(file.path(Sys.getenv("CODE"), "config", "stages", paste0(stage, ".R")))) { x <- rows(); ua_acc_stage_validate(x); n <- ua_acc_stage_reconcile(run, stage, x); show(n); if (n[["technical_failures"]] + n[["unexecuted"]] > 0) ua_acc_stop("the stage is not complete")
        ua_acc_write_tsv(data.frame(item = c("stage", "tasks_sha256", names(n), "written_utc"), value = c(stage, ua_acc_sha256(attr(x, "file")), n, ua_acc_utc())), gate_file(stage)); cat("gate recorded:", stage, "\n") } else ua_acc_stop(paste("this stage is not built yet:", stage), "missing_input") },
    status = for (s in list.files(file.path(run, "manifest", "stages"))) { cat(s, ""); show(ua_acc_reconcile(run, s, ua_acc_stage_read(run, s)$digest)) },
    ua_acc_stop(paste("unknown command:", cmd)))
})
