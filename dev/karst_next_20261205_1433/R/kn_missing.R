# Rows of a task table without a result, as a Slurm --array list, for a rerun (e.g. at the next memory tier).
#   Rscript R/kn_missing.R KIND TABLE STATE_FILE        STATE_FILE: output of hpc/missing_rows.sh (sacct -P -n: JobID|State)
#   Rscript R/kn_missing.R KIND TABLE --no-sacct        local dry runs only
#   add --rate lit4 (after the three arguments) to list only the rows of one rate: version 4.1 runs one array per rate (memory tier by rate), so a rerun at the next tier
#   is made per rate, with that rate's report (R/kn_resources.R --by-rate) and bash hpc/submit.sh ... --array <list> --mem <next tier>
# Rows whose latest Slurm state is RUNNING, PENDING, REQUEUED (any requeue state), NODE_FAIL, SUSPENDED, CONFIGURING or COMPLETING
# are left out and counted: Slurm requeues NODE_FAIL tasks itself, and a second writer on one file is never started.
# With STATE_FILE the rows wanted are those without a completed result (result file and completed run record).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
args <- commandArgs(TRUE)
rate <- NULL
if ("--rate" %in% args) { i <- match("--rate", args); if (i + 1L > length(args)) stop("--rate needs a rate id", call. = FALSE); rate <- args[i + 1L]; args <- args[-c(i, i + 1L)] }
if (length(args) != 3L) stop("usage: kn_missing.R KIND TABLE STATE_FILE|--no-sacct [--rate RATE_ID]", call. = FALSE)
kind <- args[[1L]]; table_file <- file.path(KN_STUDY, args[[2L]])
x <- utils::read.delim(table_file, stringsAsFactors = FALSE)
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))   # kt_dry_prefix
stem <- paste0(kt_dry_prefix(dirname(table_file)), sub("[.]tsv$", "", basename(table_file)))
id <- if (kind == "population") x$population_id else x$dataset_id; task <- if (kind == "population") x$task else x$dataset_task
have <- file.exists(file.path(KN_OUT, stem, x$generator, paste0(id, ".rds"))) & file.exists(file.path(KN_OUT, stem, x$generator, paste0(id, ".rds.run.tsv")))
m <- task[!have]
if (!is.null(rate)) { if (!("rate_id" %in% names(x)) || !(rate %in% x$rate_id)) stop("no rate ", rate, " in ", args[[2L]], call. = FALSE); m <- intersect(m, task[x$rate_id == rate]) }
# pilot_rate_lit.tsv: the 8 probe populations are rows of this table but their results live under the probe stem (pilot_rate_probe): never listed here
if (basename(table_file) == "pilot_rate_lit.tsv") {
  pr <- utils::read.delim(file.path(dirname(table_file), "pilot_rate_probe.tsv"), stringsAsFactors = FALSE)
  m <- setdiff(m, task[id %in% pr$population_id])
}
active <- integer(0)
if (args[[3L]] != "--no-sacct") {
  st <- utils::read.table(args[[3L]], sep = "|", header = FALSE, stringsAsFactors = FALSE, col.names = c("job", "state"), quote = "", comment.char = "")
  # one record per task, or sacct's range records of tasks that have not started: <job>_[a-b], <job>_[1,3-5], <job>_[1-100%20]
  expand <- function(job) {
    if (grepl("^[0-9]+_[0-9]+$", job)) return(list(job = sub("_.*", "", job), task = as.integer(sub("^[0-9]+_", "", job))))
    m <- regmatches(job, regexec("^([0-9]+)_\\[([0-9,%-]+)\\]$", job))[[1L]]
    if (length(m) != 3L) {
      # a range record that cannot be read (for example cut by sacct at 64 characters, ending in "...") is never skipped: its tasks would be listed as missing while pending (two writers on one file)
      if (grepl("^[0-9]+_\\[", job)) stop("cannot read the task range '", job, "' in the sacct state file: stop (hpc/missing_rows.sh sets SLURM_BITSTR_LEN=0 so that sacct prints the whole list)", call. = FALSE)
      return(NULL)
    }
    parts <- strsplit(sub("%.*", "", m[3L]), ",", fixed = TRUE)[[1L]]
    tk <- unlist(lapply(parts, function(p) if (grepl("-", p)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); seq(ab[1L], ab[2L]) } else as.integer(p)))
    if (anyNA(tk) || length(tk) == 0L) stop("cannot read the task range '", job, "' in the sacct state file: stop", call. = FALSE)
    list(job = m[2L], task = tk)
  }
  rows <- lapply(seq_len(nrow(st)), function(i) { e <- expand(st$job[i]); if (is.null(e)) NULL else data.frame(jobnum = as.numeric(e$job), task = e$task, state = st$state[i], stringsAsFactors = FALSE) })
  st <- do.call(rbind, rows)
  if (is.null(st)) st <- data.frame(jobnum = numeric(0), task = integer(0), state = character(0))
  st <- st[order(st$jobnum), ]; last <- st[!duplicated(st$task, fromLast = TRUE), ]
  busy <- grepl("^(RUNNING|PENDING|REQUEUE|RESIZING|SUSPENDED|CONFIGURING|COMPLETING|NODE_FAIL)", last$state)
  active <- intersect(m, last$task[busy])
}
m <- sort(setdiff(m, active))
if (length(active)) message(length(active), " task(s) are active or requeued (RUNNING, PENDING, REQUEUED, NODE_FAIL...) and are left out")
if (!length(m)) { cat("\n"); quit() }
r <- split(m, cumsum(c(1, diff(m) != 1)))
cat(paste(vapply(r, function(v) if (length(v) == 1) as.character(v) else paste0(v[1], "-", v[length(v)]), ""), collapse = ","), "\n", sep = "")
