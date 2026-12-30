# guard.R -- the write guard, the protected digests and the self-test of the read guards (W01; plan 1.1, 1.3, 1.4).
# Reads are guarded by the KARST-next code itself (kn_boot_guard.R strict, then kn_split_guard.R last); boot.R puts them in place.

ua_acc_env <- new.env(parent = emptyenv())

# A path with links and ".." resolved; for a file that does not exist yet, its nearest existing parent is resolved.
ua_acc_real <- function(p) {
  p <- path.expand(as.character(p))
  if (!grepl("^/", p)) p <- file.path(getwd(), p)
  tail <- character(0)
  while (!file.exists(p) && p != dirname(p)) { tail <- c(basename(p), tail); p <- dirname(p) }
  if (any(tail %in% c("..", "."))) ua_acc_stop("a path with .. below a folder that does not exist", "guard", "ua_acc_write_refused")
  r <- normalizePath(p, winslash = "/", mustWork = TRUE)
  if (length(tail)) paste(c(sub("/$", "", r), tail), collapse = "/") else r
}
ua_acc_inside <- function(p, root) p == root || startsWith(p, paste0(root, "/"))

# Fixes the roots of one run. `run` must lie directly below `results`, with the marker written by bootstrap.sh; no source root may hold it or lie in it.
ua_acc_set_run <- function(run, results, code, old, base, sources = character(0)) {
  run <- ua_acc_real(run); results <- ua_acc_real(results); code <- ua_acc_real(code); old <- ua_acc_real(old)
  if (!identical(dirname(run), results)) ua_acc_stop(paste("the run folder does not lie directly below the results folder:", run), "guard", "ua_acc_write_refused")
  if (!grepl("^acc131_[a-z0-9]+$", basename(run))) ua_acc_stop(paste("not a run id of this study:", basename(run)), "guard", "ua_acc_write_refused")
  for (s in c(code, old, sources)) { s <- ua_acc_real(s)
    if (ua_acc_inside(run, s) || ua_acc_inside(s, run)) ua_acc_stop(paste("the run folder and a source folder overlap:", s), "guard", "ua_acc_write_refused") }
  marker <- file.path(run, "manifest", "RUN_MARKER.tsv")
  if (!file.exists(marker)) ua_acc_stop(paste("the run has no marker; start it with scripts/bootstrap.sh --new:", run), "missing_input")
  m <- utils::read.delim(marker, stringsAsFactors = FALSE, quote = "")
  m <- stats::setNames(as.character(m$value), m$item)
  if (!identical(m[["run_id"]], basename(run)) || !identical(m[["base"]], base)) ua_acc_stop("the run's marker names another run or another baseline", "guard", "ua_acc_write_refused")
  ua_acc_env$run <- run; ua_acc_env$code <- code; ua_acc_env$old <- old; ua_acc_env$results <- results; ua_acc_env$base <- base
  ua_acc_env$write_roots <- run
  invisible(run)
}
# A worker may write only below its own part of the run.
ua_acc_narrow_writes <- function(sub) {
  roots <- vapply(sub, function(s) ua_acc_real(file.path(ua_acc_env$run, s)), "", USE.NAMES = FALSE)
  if (!all(vapply(roots, ua_acc_inside, NA, root = ua_acc_env$run))) ua_acc_stop("a write root outside the run", "guard", "ua_acc_write_refused")
  ua_acc_env$write_roots <- roots
  invisible(roots)
}
# Every writer of this study passes its path through here. Links and .. are resolved first; refused outside the write roots.
ua_acc_write_path <- function(file) {
  if (is.null(ua_acc_env$run)) ua_acc_stop("no run is set: nothing may be written", "guard", "ua_acc_write_refused")
  stopifnot(is.character(file), length(file) == 1L, nzchar(file))
  p <- ua_acc_real(file)
  tmp <- ua_acc_real(tempdir())
  if (!any(vapply(c(ua_acc_env$write_roots, tmp), function(r) ua_acc_inside(p, r), NA)))
    ua_acc_stop(paste("refused: a write outside the run's folders:", p), "guard", "ua_acc_write_refused")
  p
}

# ---- protected files: the package sources of the checkout and the old study's code -------------------------
# Digests are taken at bootstrap and compared at every gate. Old results are not hashed whole; each record read is checked by its own hash.
ua_acc_protected_list <- function(root, old) {
  pkg <- if (!is.na(root) && file.exists(file.path(root, "DESCRIPTION")))
    file.path(root, c("DESCRIPTION", "NAMESPACE", file.path("R", list.files(file.path(root, "R"), "[.]R$")), file.path("src", list.files(file.path(root, "src"), "[.](cpp|h|c)$")),
                      file.path("man", list.files(file.path(root, "man"), "[.]Rd$")), file.path("tests/testthat", list.files(file.path(root, "tests", "testthat"), "[.]R$")))) else character(0)
  study <- c(list.files(file.path(old, "R"), "[.](R|py|patch)$", full.names = TRUE), list.files(file.path(old, "src"), "[.](cpp|h)$", full.names = TRUE),
             list.files(file.path(old, "landscape", "code", "sim"), "[.](R|cpp|h)$", recursive = TRUE, full.names = TRUE))
  sort(unique(c(pkg, study)), method = "radix")
}
ua_acc_protected_digests <- function(root, old) {
  f <- ua_acc_protected_list(root, old)
  data.frame(path = f, sha256 = ua_acc_sha256(f), stringsAsFactors = FALSE)
}
# Files that changed or vanished since the reference table are a defect; new files of another line in the old folder are allowed and listed.
ua_acc_protected_compare <- function(ref, now) {
  i <- match(ref$path, now$path)
  list(changed = ref$path[!is.na(i) & ref$sha256 != now$sha256[i]], vanished = ref$path[is.na(i)], added = setdiff(now$path, ref$path))
}

# ---- self-test of the read guards (T02, five refusals) ------------------------------------------------------
# No sealed file is opened: the paths carry a sealed id but do not exist, or the table is made here.
ua_acc_guard_selftest <- function() {
  cls <- function(expr) { r <- tryCatch({ force(expr); "passed" }, error = function(e) paste(class(e), collapse = "/"), warning = function(w) "warning"); r }
  id <- .ksg_lookup()$sealed_ids[1L]; dev <- .ksg_lookup()$dev_ids[1L]
  td <- ua_acc_real(tempdir())
  link <- file.path(td, "acc_link"); on.exit(unlink(link), add = TRUE)
  target <- file.path(td, paste0(id, "_probe")); dir.create(target, showWarnings = FALSE); on.exit(unlink(target, recursive = TRUE), add = TRUE)
  system2("ln", c("-s", shQuote(target), shQuote(link)))      # file.symlink() is guarded itself; the link points at an empty probe folder made here
  good <- data.frame(dataset_id = dev, split = "development", stringsAsFactors = FALSE)
  res <- c(direct_read = cls(readRDS(file.path(td, paste0(id, ".rds")))),
           row_not_development = if (nrow(kn_dev_rows(data.frame(dataset_id = c(dev, id), split = c("development", "sealed"), stringsAsFactors = FALSE))) == 1L) "kn_dev_rows/dropped" else "passed",
           mixed_split = cls(kn_dev_rows(data.frame(dataset_id = c(dev, id), split = "development", stringsAsFactors = FALSE))),
           link_to_sealed = cls(ua_acc_assert_read(file.path(link, "a.txt"))),
           unregistered_root = cls(readLines("/etc/hosts", n = 1L)))
  ok <- c(grepl("kn_sealed_split_read", res[[1L]]), res[[2L]] == "kn_dev_rows/dropped", res[[3L]] != "passed", grepl("kn_sealed_split_read", res[[4L]]), grepl("kn_outside_allowed_read", res[[5L]]))
  data.frame(test = names(res), answer = unname(res), pass = ok, stringsAsFactors = FALSE)
}
# The split guard looks at the name given; a link can hide the name. This study resolves the path first and asks the guard about both.
ua_acc_assert_read <- function(file) {
  kn_assert_dev_path(file); kn_assert_dev_path(vapply(file, ua_acc_real, "", USE.NAMES = FALSE)); invisible(file)
}
