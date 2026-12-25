# R/kn_l2d_a4n_t0_source.R -- L2D-A4n fix2: run by the tables job (hpc/l2d_a4n_job_Ver3.sh) before anything is written. Brief briefs/L2D_A4_3.1a_fix2.md.
#
#   Rscript R/kn_l2d_a4n_t0_source.R
#
# Prints the source of the candidates of t0 that the design reader of the tables script (kn_l2d_cpl_read_design, R/kn_l2d_a4n_tables.R, sourced and not changed) returns, and stops unless they are the
# built-in constants of R/kn_tables_lib.R. design/tables/t0_candidates.tsv is optional for the reader: were the file there, it would be read instead, and the first day would differ from stage C's rule.
# Reads design tables only, through the split guard (no table is printed); writes nothing.
kn_l2d_a4n_t0_source <- function(design_dir = kn_l2d_cpl_design_dir()) {
  tdir <- if (identical(design_dir, file.path(Sys.getenv("KN_STUDY"), "design", "tables"))) NULL else design_dir   # as kn_l2d_cpl_run
  kn_split_guard_start(tables_dir = tdir)                                   # rule 1: the guard before any read of a design table
  cand <- kn_l2d_cpl_read_design(design_dir)$cand
  cat(sprintf("t0 candidates of the design reader: %s; days %s; start days %s\n", cand$source, paste(cand$all, collapse = " "), paste(cand$start, collapse = " ")))
  if (!startsWith(cand$source, "built-in constants") || !identical(cand$all, KT$t0_all) || !identical(cand$start, KT$t0_start))
    stop("refused: the candidates of t0 are not the built-in constants (source: ", cand$source, "); stage C's first day used the built-in constants", call. = FALSE)
  invisible(cand)
}

if (sys.nframe() == 0L) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))         # (1) the path guard
  source(file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"))                   # (2) the design reader (sourced: its script part does not run)
  kn_l2d_a4n_t0_source()
}
