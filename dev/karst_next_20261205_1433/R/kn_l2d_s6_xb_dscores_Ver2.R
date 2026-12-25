# kn_l2d_s6_xb_dscores_Ver2.R -- the launcher of package D's scores of the `-xb` records (stage 6 of line L2d, the fix round of step 6.4 after audit 6.5, finding M2; design/D2d_U3U4_r2.md (sha256 # L2D-S6 fix2
# 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.3, last row: "package D's scores at distance 2 from the -xb prediction beside those of the fit"). A NEW file (it is no copy).
#
#   Rscript R/kn_l2d_s6_xb_dscores_Ver2.R units   --s1-dir DIR --run2-root DIR --l2d-root DIR --s3-dir DIR --s4-root DIR --part K --of N [--hng-list FILE] [--out DIR] # L2D-S6 fix2
#   Rscript R/kn_l2d_s6_xb_dscores_Ver2.R collect --l2d-root DIR --of N [--out DIR] # L2D-S6 fix2
# It sources code A's scorer R/kn_l2d_s6_score_Ver2.R UNCHANGED, as a library, and then, in its own session only:
#   1. sets KSC$variant_of of the three new forms to the `-xb` variants (L2d-U3-xb, L2d-U4a-xb, L2d-U4b-xb: the records the export task wrote, under the stage-6 label folder), and adds the purpose
#      L2d-s6-xb to KSC$stage6_purposes; U0 (the stored default fit) and U2 (stage 4's record, read only) stay as they are;
#   2. runs code A's own `units` mode (kn_l2d_score_main) with --out <l2d-root>/xb_dscores, a folder of its own: the checks of the scorer (domain, seed, structure, build, beta_given against the stored record) run on
#      the export records as they do on the fits, and package D's measures (km_fit_measures on the record's prediction at the nodes) are the same code;
#   3. `collect` joins the parts into <out>/l2d_s6_dscores.tsv.gz and <out>/l2d_s6_fits.tsv (the two tables R/kn_l2d_s6_fc_score_Ver2.R --dscores-xb reads from --xb-dir), after asserting that every row of a
#      new form carries an `-xb` variant (the switch of step 1 took effect) and that no part is missing; the purpose of the new forms' rows is written as L2d-s6-xb.
# The fit run's tables are code A's own (<l2d-root>/tables). Nothing is written outside <l2d-root>/xb_dscores; stage-6 fits and tables are never touched. --supersede, --force and KN_SUPERSEDE are refused (a
# label is never overwritten, and neither is this folder's parts), and so is every test switch. It reads the protocol hash file <l2d-root>/protocol_xb_sha256.txt and stops unless it lists this file with
# today's sha256 (the third protocol hash file of 15.3).
# Setup order of rule 1 (PLAN_Ver5 section 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Sourcing this file runs nothing.

KXD <- list(
  version = "L2d stage-6 xb dscores launcher Ver1 (design/D2d_U3U4_r2.md 083f41fe, 15.3)",
  variants = c(U3 = "L2d-U3-xb", U4a = "L2d-U4a-xb", U4b = "L2d-U4b-xb"), forms = c("U3", "U4a", "U4b"),
  purpose = "L2d-s6-xb", out_name = "xb_dscores", label_re = "^l2d_s6_[A-Za-z0-9_.-]+$", self = "R/kn_l2d_s6_xb_dscores_Ver2.R" # L2D-S6 fix2
)

# The switch (step 1). Works on the scorer's own list KSC, in the global environment.
kn_l2xd_prepare <- function() {
  if (!exists("KSC", envir = globalenv(), inherits = FALSE) || !is.function(get0("kn_l2d_score_main", envir = globalenv()))) stop("the scorer R/kn_l2d_s6_score_Ver2.R is not sourced", call. = FALSE)
  ksc <- get("KSC", envir = globalenv())
  if (!all(names(KXD$variants) %in% names(ksc$variant_of))) stop("KSC$variant_of has no entry for a new form", call. = FALSE)
  ksc$variant_of[names(KXD$variants)] <- unname(KXD$variants)
  ksc$stage6_purposes <- unique(c(ksc$stage6_purposes, KXD$purpose))
  assign("KSC", ksc, envir = globalenv())
  invisible(ksc$variant_of)
}
kn_l2xd_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), out = opt("--out"), of = suppressWarnings(as.integer(opt("--of", NA))), supersede = any(a %in% c("--supersede", "--force")))
}
# L2D-S6 fix2 (begin): the physical path of a folder that need not exist yet: duplicate and trailing slashes removed, the longest existing parent resolved (symlinks, /var -> /private/var), the rest appended.
kn_l2xd_phys <- function(p) {
  p <- sub("(?<=.)/+$", "", gsub("/{2,}", "/", p), perl = TRUE); rest <- character(0)
  while (!file.exists(p) && dirname(p) != p) { rest <- c(basename(p), rest); p <- dirname(p) }
  base <- normalizePath(p, mustWork = FALSE)
  if (length(rest)) paste(c(sub("/+$", "", base), rest), collapse = "/") else base
}
# L2D-S6 fix2 (end)
# Without --out, or with it equal to <l2d-root>/xb_dscores (compared as physical paths), the folder is <l2d-root>/xb_dscores; any other value is refused.
kn_l2xd_out <- function(l2d, out) {
  want <- file.path(sub("/+$", "", l2d), KXD$out_name)
  if (is.null(out)) return(want)
  if (!identical(kn_l2xd_phys(out), kn_l2xd_phys(want))) stop(sprintf("refused: --out must be %s (a folder of its own beside the fits' tables)", want), call. = FALSE) # L2D-S6 fix2
  want
}
# The third protocol hash file (15.3): it must list this launcher with today's sha256.
kn_l2xd_protocol_check <- function(l2d, study = Sys.getenv("KN_STUDY")) {
  pf <- file.path(l2d, "protocol_xb_sha256.txt")
  if (!file.exists(pf)) stop(sprintf("stop S-6d: the protocol hash file %s does not exist (15.3)", pf), call. = FALSE)
  ln <- readLines(pf, warn = FALSE); m <- regmatches(ln, regexec("^([0-9a-f]{64})  +(\\S+)$", ln)); m <- m[lengths(m) == 3L]
  listed <- stats::setNames(vapply(m, `[`, "", 2L), vapply(m, `[`, "", 3L))
  if (!(KXD$self %in% names(listed))) stop(sprintf("stop S-6d: %s is not listed in protocol_xb_sha256.txt", KXD$self), call. = FALSE)
  if (!identical(unname(listed[[KXD$self]]), digest::digest(file = file.path(study, KXD$self), algo = "sha256"))) stop(sprintf("stop S-6d: a hash that differs from protocol_xb_sha256.txt: %s", KXD$self), call. = FALSE)
  invisible(TRUE)
}
# collect: the parts of the xb run into the two tables the comparison reads.
kn_l2xd_collect <- function(out, of) {
  parts <- file.path(out, "parts")
  miss <- kn_l2d_parts_missing(parts, of)
  if (length(miss)) stop(sprintf("stop: %d part file(s) of the xb run are missing (%s)", length(miss), paste(utils::head(miss, 4L), collapse = ", ")), call. = FALSE)
  rd_all <- function(pat) { fs <- sort(list.files(parts, pattern = pat, full.names = TRUE)); l <- Filter(function(z) nrow(z) > 0L, lapply(fs, kn_l2d_sc_read)); if (length(l)) do.call(rbind, l) else NULL }
  fits <- rd_all("^fits_"); dsc <- rd_all("^dscores_")
  if (is.null(fits) || is.null(dsc)) stop("stop: the xb run's parts hold no fits table or no dscores table", call. = FALSE)
  nf <- fits$form_key %in% KXD$forms
  if (!any(nf) || !all(grepl("-xb$", fits$variant[nf])) || !all(fits$variant[nf] == KXD$variants[match(fits$form_key[nf], names(KXD$variants))])) stop("stop S-6d: a row of a new form in the xb run is not the record of its -xb variant (the switch did not take effect)", call. = FALSE)
  fits$purpose[nf] <- KXD$purpose; fits$table[nf] <- "xb"
  if (!all(KXD$forms %in% dsc$form)) stop("stop: the xb run's dscores table lacks a new form", call. = FALSE)
  l2d_write_tsv(fits, file.path(out, "l2d_s6_fits.tsv")); l2d_write_tsv(dsc, file.path(out, "l2d_s6_dscores.tsv.gz"))
  cat(sprintf("xb dscores collected: %d fit row(s) (%d of the new forms), %d dscores row(s), written to %s\n", nrow(fits), sum(nf), nrow(dsc), out))
  invisible(0L)
}
kn_l2xd_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force")) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-6 label is never overwritten", call. = FALSE)
  if (nzchar(Sys.getenv("KN_L2D_TEST", "")) || nzchar(Sys.getenv("KN_L2D_TEST_GATE", ""))) stop("refused: a test switch is set", call. = FALSE)
  A <- kn_l2xd_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("units", "collect"))) stop("usage: kn_l2d_s6_xb_dscores_Ver2.R units|collect ...", call. = FALSE) # L2D-S6 fix2
  if (is.null(A$l2d) || !grepl(KXD$label_re, basename(sub("/+$", "", A$l2d)))) stop("refused: --l2d-root must be a stage-6 label folder (l2d_s6_<date>)", call. = FALSE)
  out <- kn_l2xd_out(A$l2d, A$out)
  kn_run2_assert_guard()
  kn_l2xd_protocol_check(A$l2d)
  if (A$mode == "collect") {
    if (is.na(A$of)) stop("collect needs --of N", call. = FALSE)
    return(kn_l2xd_collect(out, A$of))
  }
  rest <- argv[-1L]; i <- match("--out", rest); if (!is.na(i)) rest <- rest[-c(i, i + 1L)]
  kn_l2xd_prepare()
  kn_l2d_score_main(c("units", rest, "--out", out))
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_xb_dscores_Ver2.R")) { # L2D-S6 fix2
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_s6_score_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    r <- tryCatch(kn_l2xd_main(commandArgs(trailingOnly = TRUE)), error = function(e) e)
    if (inherits(r, "error")) { message("kn_l2d_s6_xb_dscores_Ver2: ", conditionMessage(r)); quit(status = 1L) } # L2D-S6 fix2
    quit(status = as.integer(r))
  }
})
