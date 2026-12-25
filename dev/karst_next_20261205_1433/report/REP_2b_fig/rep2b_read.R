# REP-2b reader: every table read goes through the split guard (COMMON 2026-12-12 00:44).
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(STUDY, "R", "kn_split_guard.R"))
invisible(kn_split_guard_start(tables_dir = file.path(STUDY, "design", "tables")))
rd <- function(p) {
  t <- utils::read.delim(p, stringsAsFactors = FALSE, quote = "", comment.char = "", check.names = FALSE)
  if ("split" %in% names(t)) { cat("[split column in", basename(p), "-> kn_dev_rows]\n"); t <- kn_dev_rows(t) }
  t
}
G <- file.path(STUDY, "results_hpc/d4b_tables/gb1")
S2 <- file.path(STUDY, "results_hpc/d4_tables/main_1")
