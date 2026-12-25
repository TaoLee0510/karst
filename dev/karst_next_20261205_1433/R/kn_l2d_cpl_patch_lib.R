# L2d, stage C, step C.3: the code copy and the patch of the landscape family C (family code 11).
#
# What this file does, and nothing else: copy the study's landscape code (landscape/code: sim/, env/,
# expansion/) into a NEW folder, apply R/kn_l2d_cpl_landscape.patch to the copy, and record the hashes.
# The study's own landscape code, simulators and libraries are never opened for writing: the copy is
# the only thing written. The image on the HPC has no `patch`; the applier below follows
# sim/sim_api.R::rv_apply_patch (every hunk must match its context and removed lines exactly, at the
# position the diff gives) and adds the file headers of a diff of several files.
#
#   source("R/kn_l2d_cpl_patch_lib.R")
#   kn_cpl_make_code("<new folder>")        # copy + patch + archive of the alfak source + SOURCES tables
#
# Design note: design/D2d_COUPLING_r2.md 15.1 (the patch), 11.0 (what the old-path gate compares).

KN_CPL_ALFAK_SHA256 <- "19c941f229f280944d45700360efd10cf061f619e674cae1d37d4a05f59e81cc"   # env/README.md: abm_core.cpp of alfakR 4ad82b0
KN_CPL_CODE_PARTS <- c("sim", "env", "expansion")                                              # the folders a build needs

kn_cpl_sha256_file <- function(path) {
  vapply(path, function(p) digest::digest(file = p, algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
}

kn_cpl_study <- function() {
  s <- Sys.getenv("KN_STUDY", "")
  if (!nzchar(s)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
  normalizePath(s, mustWork = TRUE)
}

# ---- the diff of several files ---------------------------------------------------------------------
# Returns a list of list(path, hunks = list(list(start, old, new))). A file header is a "--- path" line
# followed by "+++ path"; a leading "a/" or "b/" is dropped; a tab and what follows it are dropped.
kn_cpl_patch_parse <- function(patch_file) {
  d <- readLines(patch_file, warn = FALSE)
  files <- list()
  i <- 1L
  n <- length(d)
  clean <- function(s) sub("\t.*$", "", sub("^(a|b)/", "", s))
  while (i <= n) {
    if (startsWith(d[i], "--- ") && i < n && startsWith(d[i + 1L], "+++ ")) {
      a <- clean(substring(d[i], 5L)); b <- clean(substring(d[i + 1L], 5L))
      if (!identical(a, b)) stop("The patch changes a path (", a, " -> ", b, "); that is not supported.", call. = FALSE)
      files[[length(files) + 1L]] <- list(path = b, hunks = list())
      i <- i + 2L
    } else if (startsWith(d[i], "@@ ")) {
      if (!length(files)) stop("A hunk before any file header in ", patch_file, call. = FALSE)
      m <- regmatches(d[i], regexec("^@@ -([0-9]+)(?:,([0-9]+))? \\+([0-9]+)(?:,([0-9]+))? @@", d[i], perl = TRUE))[[1L]]
      if (length(m) < 5L) stop("Cannot read the hunk header: ", d[i], call. = FALSE)
      start <- as.integer(m[2L]); n_old <- if (nzchar(m[3L])) as.integer(m[3L]) else 1L
      n_new <- if (nzchar(m[5L])) as.integer(m[5L]) else 1L
      j <- i + 1L
      old <- character(0); new <- character(0)
      while (j <= n && !startsWith(d[j], "@@ ") && !(startsWith(d[j], "--- ") && j < n && startsWith(d[j + 1L], "+++ "))) {
        l <- d[j]
        if (startsWith(l, "\\")) { j <- j + 1L; next }                 # "\ No newline at end of file"
        tag <- if (nzchar(l)) substr(l, 1L, 1L) else " "               # an empty line is an empty context line
        body <- if (nzchar(l)) substring(l, 2L) else ""
        if (tag == " ") { old <- c(old, body); new <- c(new, body) }
        else if (tag == "-") old <- c(old, body)
        else if (tag == "+") new <- c(new, body)
        else stop("Unexpected line in a hunk: ", l, call. = FALSE)
        j <- j + 1L
      }
      if (length(old) != n_old || length(new) != n_new) stop("A hunk of ", files[[length(files)]]$path, " does not have the lines its header says.", call. = FALSE)
      k <- length(files)
      files[[k]]$hunks[[length(files[[k]]$hunks) + 1L]] <- list(start = start, old = old, new = new)
      i <- j
    } else i <- i + 1L
  }
  if (!length(files)) stop("No file in ", patch_file, call. = FALSE)
  files
}

# Applies the hunks of one file to a character vector; every hunk must match exactly where it says.
kn_cpl_patch_apply_lines <- function(src, hunks, label = "file") {
  out <- character(0)
  pos <- 1L
  for (h in seq_along(hunks)) {
    hk <- hunks[[h]]
    if (hk$start < pos) stop("Hunks of ", label, " overlap or are out of order.", call. = FALSE)
    if (hk$start > pos) out <- c(out, src[pos:(hk$start - 1L)])
    at <- hk$start + seq_along(hk$old) - 1L
    if (length(hk$old) && (max(at) > length(src) || !identical(src[at], hk$old)))
      stop("Patch hunk ", h, " does not match ", label, ".", call. = FALSE)
    out <- c(out, hk$new)
    pos <- hk$start + length(hk$old)
  }
  if (pos <= length(src)) out <- c(out, src[pos:length(src)])
  out
}

# Applies the whole patch to the files under `root`. Every file must exist; nothing outside `root` is
# touched. Returns a data frame: path, sha256_before, sha256_after.
kn_cpl_patch_apply <- function(root, patch_file) {
  files <- kn_cpl_patch_parse(patch_file)
  rows <- lapply(files, function(f) {
    if (grepl("(^|/)\\.\\.(/|$)", f$path) || startsWith(f$path, "/")) stop("The patch names a path outside the root: ", f$path, call. = FALSE)
    target <- file.path(root, f$path)
    if (!file.exists(target)) stop("The file to patch does not exist: ", f$path, call. = FALSE)
    before <- kn_cpl_sha256_file(target)
    src <- readLines(target, warn = FALSE)
    new <- kn_cpl_patch_apply_lines(src, f$hunks, f$path)
    writeLines(new, target)
    data.frame(path = f$path, sha256_before = before, sha256_after = kn_cpl_sha256_file(target), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# ---- the code copy ---------------------------------------------------------------------------------
# kn_cpl_make_code(dest): the patched copy of landscape/code. Refuses to overwrite: `dest` must not exist.
#   dest/sim, dest/env, dest/expansion   copies of the study's folders
#   dest/env/src/alfakR_4ad82b0.tar.gz   an archive of env/src_public/abm_core.cpp (sha256 checked) with the single
#                                         entry src/abm_core.cpp, which sim_api.R::rv_sim_sources() extracts
#   dest/SOURCES_ORIGINAL.tsv            sha256 of every copied file before the patch
#   dest/SOURCES_PATCHED.tsv             sha256 of the four patched files before and after, and the patch's own (not with patch_file = NULL)
# Returns the list of both tables invisibly.
kn_cpl_make_code <- function(dest, study = kn_cpl_study(), patch_file = file.path(study, "R", "kn_l2d_cpl_landscape.patch")) {
  if (file.exists(dest)) stop("Refusing to overwrite: ", dest, " exists.", call. = FALSE)
  src_code <- file.path(study, "landscape", "code")
  if (!dir.exists(src_code)) stop("No landscape code at ", src_code, call. = FALSE)
  dir.create(dest, recursive = TRUE)
  for (p in KN_CPL_CODE_PARTS) {
    if (!dir.exists(file.path(src_code, p))) stop("The study's landscape code has no folder ", p, call. = FALSE)
    if (!all(file.copy(file.path(src_code, p), dest, recursive = TRUE))) stop("Copy of ", p, " failed.", call. = FALSE)
  }
  junk <- list.files(dest, pattern = "^\\.DS_Store$", recursive = TRUE, all.files = TRUE, full.names = TRUE)
  if (length(junk)) unlink(junk)
  ofiles <- sort(list.files(dest, recursive = TRUE, all.files = FALSE))
  orig <- data.frame(path = ofiles, sha256 = kn_cpl_sha256_file(file.path(dest, ofiles)), stringsAsFactors = FALSE)
  utils::write.table(orig, file.path(dest, "SOURCES_ORIGINAL.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  patched <- NULL
  if (!is.null(patch_file)) {          # patch_file = NULL: an unpatched copy (the reference side of the old-path gate)
    patched <- kn_cpl_patch_apply(dest, patch_file)
    patched <- rbind(patched, data.frame(path = "kn_l2d_cpl_landscape.patch", sha256_before = NA_character_,
                                         sha256_after = kn_cpl_sha256_file(patch_file), stringsAsFactors = FALSE))
    utils::write.table(patched, file.path(dest, "SOURCES_PATCHED.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  }
  # the alfak source: the study's code folder holds the public file; sim_api.R wants the archive
  alfak <- file.path(dest, "env", "src_public", "abm_core.cpp")
  if (!file.exists(alfak)) stop("env/src_public/abm_core.cpp is missing.", call. = FALSE)
  if (!identical(kn_cpl_sha256_file(alfak), KN_CPL_ALFAK_SHA256)) stop("abm_core.cpp is not the file of alfakR 4ad82b0 (sha256 differs).", call. = FALSE)
  stage <- file.path(tempdir(), paste0("cpl_alfak_", Sys.getpid()))
  dir.create(file.path(stage, "src"), recursive = TRUE)
  file.copy(alfak, file.path(stage, "src", "abm_core.cpp"))
  dir.create(file.path(dest, "env", "src"), showWarnings = FALSE)
  old_wd <- setwd(stage); on.exit({ setwd(old_wd); unlink(stage, recursive = TRUE) }, add = TRUE)
  utils::tar(file.path(dest, "env", "src", "alfakR_4ad82b0.tar.gz"), files = "src/abm_core.cpp", compression = "gzip", tar = "internal")
  invisible(list(original = orig, patched = patched))
}
