# kn_missing_bias.R -- the rows of the bias table without a result, as a Slurm --array list (BIAS_ARM.md 6.4; the bias arm's copy of R/kn_missing.R).
#   Rscript R/kn_missing_bias.R TABLE STATE_FILE          STATE_FILE: output of hpc/missing_rows_bias.sh (sacct -P -n: JobID|State)
#   Rscript R/kn_missing_bias.R TABLE --no-sacct          local dry runs only
#   add --rate lit4 (after the two arguments) to list only the rows of one rate: the bias arrays run per rate (memory tier by rate, R/kn_resources_bias.R), so a rerun is made per rate with that
#   rate's report: bash hpc/missing_rows_bias.sh lit4, then bash hpc/submit_bias.sh ... --report <the rate's report> --array <list> --mem <next tier>
# From file names, run records and the sacct states ONLY: no result file is opened (check X3; only file.exists is called). A row is done when its result file and its completed
# run record exist. Rows whose latest Slurm state is RUNNING, PENDING, REQUEUED (any requeue state), NODE_FAIL, SUSPENDED, CONFIGURING or COMPLETING are left out and counted:
# Slurm requeues NODE_FAIL tasks itself, and a second writer on one file is never started. The list is in task numbers (bias_task, 50001 to 78480), cut at run boundaries
# into pieces of at most 4,000 characters (Slurm refuses a longer --array string); one piece per line.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
args <- commandArgs(TRUE)
rate <- NULL
if ("--rate" %in% args) { i <- match("--rate", args); if (i + 1L > length(args)) stop("--rate needs a rate id", call. = FALSE); rate <- args[i + 1L]; args <- args[-c(i, i + 1L)] }
if (length(args) != 2L) stop("usage: kn_missing_bias.R TABLE STATE_FILE|--no-sacct [--rate RATE_ID]", call. = FALSE)
table_file <- file.path(KN_STUDY, args[[1L]])
x <- utils::read.delim(table_file, stringsAsFactors = FALSE)
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))   # kt_dry_prefix
stem <- paste0(kt_dry_prefix(dirname(table_file)), sub("[.]tsv$", "", basename(table_file)))
rds <- file.path(KN_OUT, stem, x$split, x$generator, paste0(x$bias_dataset_id, ".rds"))
have <- file.exists(rds) & file.exists(paste0(rds, ".run.tsv"))
m <- x$bias_task[!have]
if (!is.null(rate)) { if (!(rate %in% x$rate_id)) stop("no rate ", rate, " in ", args[[1L]], call. = FALSE); m <- intersect(m, x$bias_task[x$rate_id == rate]) }
active <- integer(0)
if (args[[2L]] != "--no-sacct") {
  st <- utils::read.table(args[[2L]], sep = "|", header = FALSE, stringsAsFactors = FALSE, col.names = c("job", "state"), quote = "", comment.char = "")
  # one record per task, or sacct's range records of tasks that have not started: <job>_[a-b], <job>_[1,3-5], <job>_[1-100%20]
  expand <- function(job) {
    if (grepl("^[0-9]+_[0-9]+$", job)) return(list(job = sub("_.*", "", job), task = as.integer(sub("^[0-9]+_", "", job))))
    mm <- regmatches(job, regexec("^([0-9]+)_\\[([0-9,%-]+)\\]$", job))[[1L]]
    if (length(mm) != 3L) {
      if (grepl("^[0-9]+_\\[", job)) stop("cannot read the task range '", job, "' in the sacct state file: stop (hpc/missing_rows_bias.sh sets SLURM_BITSTR_LEN=0 so that sacct prints the whole list)", call. = FALSE)
      return(NULL)
    }
    parts <- strsplit(sub("%.*", "", mm[3L]), ",", fixed = TRUE)[[1L]]
    tk <- unlist(lapply(parts, function(p) if (grepl("-", p)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); seq(ab[1L], ab[2L]) } else as.integer(p)))
    if (anyNA(tk) || length(tk) == 0L) stop("cannot read the task range '", job, "' in the sacct state file: stop", call. = FALSE)
    list(job = mm[2L], task = tk)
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
message(length(m), " task(s) without a result and not active")
if (!length(m)) { cat("\n"); quit() }
runs <- vapply(split(m, cumsum(c(1, diff(m) != 1))), function(v) if (length(v) == 1) as.character(v) else paste0(v[1], "-", v[length(v)]), "")
out <- character(0); cur <- character(0)
for (r in runs) { if (length(cur) && nchar(paste(c(cur, r), collapse = ",")) > 4000L) { out <- c(out, paste(cur, collapse = ",")); cur <- character(0) }; cur <- c(cur, r) }
out <- c(out, paste(cur, collapse = ","))
cat(out, sep = "\n")
