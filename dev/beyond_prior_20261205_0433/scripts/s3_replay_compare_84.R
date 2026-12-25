# Compare the C1 2% replay with the C1 production fits (W3.6m, as W3.3d check 7 specifies). A copy in spirit of scripts/s3_replay_compare.R (post mode), which is not changed.
#   Rscript scripts/s3_replay_compare_84.R <replay folder> [reference root = results/step3/dev/hpc] [expected = results/step3/dev/replay_84/post_sample.tsv]
# <replay folder> and <reference root> hold fits/s3_C1/C1/<id>.rds (+ .prov.rds). Expected list: task_id, output (output relative to both roots).
# Every expected fit must be present on both sides, else FAIL and exit 1; a fit in the folder that is not expected is reported.
# Both records: `sidecar` removed, then every element named seconds, fit_seconds or seconds_k1d_failed_attempt removed at any depth (data-frame columns included);
# identical() on the whole rest, forms and build included. Output <replay folder>/compare_post_84.tsv, never overwritten. Gate PASS only if every expected fit is identical.
tnames <- c("seconds", "fit_seconds", "seconds_k1d_failed_attempt")
strip <- function(x) {
  if (is.data.frame(x)) return(x[, setdiff(names(x), tnames), drop = FALSE])
  if (is.list(x)) { keep <- if (is.null(names(x))) seq_along(x) else which(!names(x) %in% tnames)
    y <- lapply(x[keep], strip); if (!is.null(names(x))) names(y) <- names(x)[keep]; return(y) }
  x
}
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
a <- commandArgs(TRUE)
if (length(a) < 1L) stop("usage: s3_replay_compare_84.R <replay folder> [reference root] [expected]", call. = FALSE)
folder <- normalizePath(a[[1L]])
ref_root <- normalizePath(if (length(a) >= 2L) a[[2L]] else file.path(study, "results", "step3", "dev", "hpc"))
exp_file <- if (length(a) >= 3L) a[[3L]] else file.path(study, "results", "step3", "dev", "replay_84", "post_sample.tsv")
expected <- utils::read.delim(exp_file, stringsAsFactors = FALSE)[c("task_id", "output")]
f_out <- file.path(folder, "compare_post_84.tsv")
if (file.exists(f_out)) stop(f_out, " exists (never overwritten)", call. = FALSE)
have <- list.files(file.path(folder, "fits"), pattern = "\\.rds$", recursive = TRUE); have <- have[!grepl("\\.prov\\.rds$", have)]
extra <- setdiff(paste0("fits/", have), expected$output)
if (length(extra)) cat("not expected, in the folder:", paste(extra, collapse = ", "), "\n")
miss_new <- expected[!file.exists(file.path(folder, expected$output)), , drop = FALSE]
miss_ref <- expected[!file.exists(file.path(ref_root, expected$output)), , drop = FALSE]
cat("expected fits present: replay", nrow(expected) - nrow(miss_new), "of", nrow(expected), "; reference", nrow(expected) - nrow(miss_ref), "of", nrow(expected), "\n")
if (nrow(miss_new) || nrow(miss_ref)) {
  cat("FAIL: missing\n"); if (nrow(miss_new)) cat(paste0("  replay: ", miss_new$task_id, collapse = "\n"), "\n"); if (nrow(miss_ref)) cat(paste0("  reference: ", miss_ref$task_id, collapse = "\n"), "\n")
  quit(save = "no", status = 1)
}
prov <- function(f) { p <- sub("\\.rds$", ".prov.rds", f); if (file.exists(p)) readRDS(p) else list() }
chr <- function(x) if (is.null(x) || !length(x)) NA_character_ else as.character(x[[1L]])
rows <- lapply(seq_len(nrow(expected)), function(i) {
  fn <- file.path(folder, expected$output[i]); fr <- file.path(ref_root, expected$output[i])
  x <- readRDS(fn); y <- readRDS(fr); px <- prov(fn); py <- prov(fr)
  x$sidecar <- NULL; y$sidecar <- NULL
  sx <- strip(x); sy <- strip(y)
  nm <- union(names(sx), names(sy))
  top <- nm[!vapply(nm, function(n) identical(sx[[n]], sy[[n]]), NA)]
  nested <- character()
  if ("forms" %in% top) {
    fx <- sx$forms; fy <- sy$forms
    for (n in union(names(fx), names(fy))) {
      if (identical(fx[[n]], fy[[n]])) next
      if (n == "k0c_path" && length(fx[[n]]) == length(fy[[n]])) {
        for (s in seq_along(fx[[n]])) if (!identical(fx[[n]][[s]], fy[[n]][[s]])) nested <- c(nested, sprintf("forms$k0c_path[[%d]]", s))
      } else nested <- c(nested, paste0("forms$", n))
    }
  }
  if (!is.null(x$prediction) && !is.null(y$prediction) && identical(dim(x$prediction), dim(y$prediction)))
    mad <- tryCatch(max(abs(x$prediction$fitness - y$prediction$fitness), na.rm = TRUE), error = function(e) NA_real_) else mad <- NA_real_
  data.frame(task_id = expected$task_id[i], file = expected$output[i], status_replay = chr(x$status), status_ref = chr(y$status),
             code_replay = if (is.null(x$extract)) NA_integer_ else as.integer(x$extract$convergence), code_ref = if (is.null(y$extract)) NA_integer_ else as.integer(y$extract$convergence),
             cpu_replay = chr(px$cpu_model), cpu_ref = chr(py$cpu_model), same_cpu = identical(chr(px$cpu_model), chr(py$cpu_model)),
             so_hash_replay = chr(px$so_hash), so_hash_ref = chr(py$so_hash), same_so_hash = identical(chr(px$so_hash), chr(py$so_hash)),
             max_abs_diff_fitness = mad, verdict = if (identical(sx, sy)) "identical" else "DIFFERENT",
             differs_top = paste(top, collapse = "; "), differs_nested = paste(nested, collapse = "; "), stringsAsFactors = FALSE)
})
out <- do.call(rbind, rows)
utils::write.table(out, f_out, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat(nrow(out), "fits compared;", sum(out$verdict == "identical"), "identical;", sum(out$verdict == "DIFFERENT"), "different;", sum(out$code_ref %in% 1L, na.rm = TRUE), "with code 1 in the reference; same CPU:", sum(out$same_cpu), "; same so_hash:", sum(out$same_so_hash), "\n")
cat("POST (C1) gate:", if (all(out$verdict == "identical")) "PASS" else "FAIL (a fit differs: see differs_top, differs_nested; a CPU model or so_hash difference makes it uninformative)", "\n")
if (!all(out$verdict == "identical")) quit(save = "no", status = 1)
