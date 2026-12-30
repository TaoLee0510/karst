# manifest.R -- hashes, tab-separated tables, atomic writes, receipts and the attempt ledger (W01). Base R only; nothing here reads a data set.
# Schema version of every record of this study: acc131. Prefix of the functions: ua_acc_.

UA_ACC_SCHEMA <- "acc131"
UA_ACC_EXIT <- c(done = 0L, defect = 1L, missing_input = 3L, resource = 4L, guard = 5L)

ua_acc_stop <- function(msg, exit = "defect", class = NULL)
  stop(structure(class = c(class, "ua_acc_error", "error", "condition"), list(message = msg, call = NULL, exit = unname(UA_ACC_EXIT[[exit]]))))

# SHA-256 of files. digest when it is there (the image), else the system tool; both give the same text.
ua_acc_sha256 <- function(files) {
  files <- as.character(files)
  if (any(miss <- !file.exists(files))) ua_acc_stop(paste("no such file:", files[miss][1L]), "missing_input")
  if (requireNamespace("digest", quietly = TRUE))
    return(vapply(files, function(f) digest::digest(file = f, algo = "sha256"), "", USE.NAMES = FALSE))
  tool <- if (nzchar(Sys.which("sha256sum"))) "sha256sum" else "shasum -a 256"
  vapply(files, function(f) sub("^\\\\?([0-9a-f]{64}).*", "\\1", system(paste(tool, shQuote(f)), intern = TRUE)[1L]), "", USE.NAMES = FALSE)
}
ua_acc_sha256_text <- function(x) {
  x <- paste(enc2utf8(as.character(x)), collapse = "\n")
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(x, algo = "sha256", serialize = FALSE))
  f <- tempfile(); on.exit(unlink(f)); con <- file(f, "wb"); writeBin(charToRaw(x), con); close(con); ua_acc_sha256(f)
}
# One digest for a set of files: the sorted lines "<sha256>  <relative path>". Order of the call does not matter.
ua_acc_tree_sha256 <- function(root, files) {
  files <- sort(unique(files), method = "radix")
  ua_acc_sha256_text(paste0(ua_acc_sha256(file.path(root, files)), "  ", files))
}

# ---- tables: UTF-8, tab, full precision, NA as "NA", no quoting -------------------------------------------
ua_acc_format <- function(x) {
  if (is.double(x)) { y <- formatC(x, digits = 17, format = "g", width = 1); y[is.na(x)] <- "NA"; return(y) }
  y <- as.character(x); y[is.na(y)] <- "NA"
  if (any(grepl("[\t\n\r]", y))) ua_acc_stop("a table value holds a tab or a line break")
  enc2utf8(y)
}
ua_acc_read_tsv <- function(file) {
  if (!file.exists(file)) ua_acc_stop(paste("no such table:", file), "missing_input")
  utils::read.delim(file, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", check.names = FALSE, encoding = "UTF-8")
}
# `write_path` is ua_acc_write_path() of guard.R: no writer takes a path that has not passed it.
ua_acc_write_tsv <- function(x, file, overwrite = FALSE) {
  file <- ua_acc_write_path(file)
  if (file.exists(file) && !overwrite) ua_acc_stop(paste("a table is never overwritten:", file))
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  body <- if (nrow(x)) do.call(paste, c(lapply(x, ua_acc_format), sep = "\t")) else character(0)
  con <- file(tmp, "wb"); writeLines(c(paste(names(x), collapse = "\t"), body), con, sep = "\n", useBytes = TRUE); close(con)
  if (!file.rename(tmp, file)) ua_acc_stop(paste("cannot move the finished table into place:", file))
  invisible(ua_acc_sha256(file))
}
ua_acc_write_rds <- function(x, file, overwrite = FALSE) {
  file <- ua_acc_write_path(file)
  if (file.exists(file) && !overwrite) ua_acc_stop(paste("a record is never overwritten:", file))
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  saveRDS(x, tmp, version = 3)
  if (!file.rename(tmp, file)) ua_acc_stop(paste("cannot move the finished record into place:", file))
  invisible(ua_acc_sha256(file))
}

# ---- receipts and the attempt ledger ----------------------------------------------------------------------
# One receipt per task and attempt: receipts/<stage>/<task digest>.a<attempt>.tsv (item, value). The task digest covers everything that decides the output:
# code, build, configuration, input hashes, seeds and engine; so an unchanged task is recognised and a changed one never reuses an old output.
ua_acc_task_digest <- function(fields) {
  stopifnot(is.list(fields) || is.character(fields), length(names(fields)) == length(fields), !anyDuplicated(names(fields)))
  k <- sort(names(fields), method = "radix")
  ua_acc_sha256_text(paste0(k, "=", vapply(k, function(n) paste(ua_acc_format(fields[[n]]), collapse = ","), "")))
}
ua_acc_receipt_file <- function(run, stage, digest, attempt) file.path(run, "attempts", stage, sprintf("%s.a%02d.tsv", digest, attempt))
ua_acc_receipts <- function(run, stage, digest) sort(Sys.glob(file.path(run, "attempts", stage, paste0(digest, ".a??.tsv"))), method = "radix")
ua_acc_read_receipt <- function(file) { x <- ua_acc_read_tsv(file); stats::setNames(as.character(x$value), x$item) }

# "done": a receipt with technical status completed whose output still has the recorded hash. "running": started (…aNN.start.tsv), no end; the scheduler decides
# what became of it, never this function. "failed": the last attempt ended technically. "none": never tried.
ua_acc_start_file <- function(run, stage, digest, attempt) sub("[.]tsv$", ".start.tsv", ua_acc_receipt_file(run, stage, digest, attempt))
ua_acc_task_state <- function(run, stage, digest) {
  f <- ua_acc_receipts(run, stage, digest)
  b <- sort(Sys.glob(file.path(run, "attempts", stage, paste0(digest, ".a??.start.tsv"))), method = "radix")
  if (length(b) > length(f)) return(list(state = "running", attempts = length(b), receipt = ua_acc_read_receipt(b[length(b)]), file = b[length(b)]))
  if (!length(f)) return(list(state = "none", attempts = 0L))
  r <- ua_acc_read_receipt(f[length(f)])
  state <- r[["technical_status"]]
  if (state == "completed") {
    out <- file.path(run, r[["output"]])
    if (!file.exists(out)) ua_acc_stop(paste("a completed task has no output:", r[["output"]]))
    if (!identical(ua_acc_sha256(out), unname(r[["output_sha256"]]))) ua_acc_stop(paste("the output of a completed task has another hash:", r[["output"]]))
    state <- "done"
  }
  list(state = state, attempts = length(f), receipt = r, file = f[length(f)])
}
ua_acc_write_receipt <- function(run, stage, digest, attempt, values) {
  need <- c("task", "technical_status", "scientific_status", "output", "output_sha256", "exit_code", "started_utc", "ended_utc")
  if (length(m <- setdiff(need, names(values)))) ua_acc_stop(paste("a receipt lacks:", paste(m, collapse = ", ")))
  v <- c(schema = UA_ACC_SCHEMA, stage = stage, task_digest = digest, attempt = attempt, values)
  ua_acc_write_tsv(data.frame(item = names(v), value = vapply(v, function(x) paste(ua_acc_format(x), collapse = ";"), ""), stringsAsFactors = FALSE),
                   ua_acc_receipt_file(run, stage, digest, attempt))
}
ua_acc_utc <- function() format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")

# Seeds: SHA-256 of "acc131|<key>", first 8 hex digits modulo 2^31 - 1 (the rule of KARST-next with this study's own prefix, so no stream is shared with it).
ua_acc_seed <- function(key) vapply(key, function(k) {
  h <- substr(ua_acc_sha256_text(paste0(UA_ACC_SCHEMA, "|", k)), 1L, 8L)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}, 1L, USE.NAMES = FALSE)

# planned = successes + scientific failures + technical failures + unexecuted, for one stage (section 13.4)
ua_acc_reconcile <- function(run, stage, digests) {
  st <- lapply(digests, function(d) ua_acc_task_state(run, stage, d))
  state <- vapply(st, `[[`, "", "state")
  sci <- vapply(st, function(s) if (s$state == "done") unname(s$receipt[["scientific_status"]]) else NA_character_, "")
  out <- c(planned = length(digests), successes = sum(state == "done" & sci == "ok"), scientific_failures = sum(state == "done" & sci != "ok"),
           technical_failures = sum(state == "failed"), unexecuted = sum(state %in% c("none", "running")), superseded = sum(pmax(vapply(st, `[[`, 1, "attempts") - 1L, 0)))
  if (out[["planned"]] != sum(out[2:5])) ua_acc_stop("the stage does not add up: a task has an unknown state")
  out
}

# What a task script ends with: the output of one task. status "ok" or a scientific reason (then value may be NULL); technical failures are errors, not results.
ua_acc_task_result <- function(value, status = "ok", reason = "") { f <- Sys.getenv("ACC_TASK_OUT"); if (!nzchar(f)) ua_acc_stop("ACC_TASK_OUT is not set: start the script through scripts/run.R task"); ua_acc_write_rds(list(schema = UA_ACC_SCHEMA, status = status, reason = reason, value = value), f) }
