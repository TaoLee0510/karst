# test_l2d_gap_pick.R -- tests of the row selection of the L2d-GAP tests (no data, no engine). A new file.
#   Rscript R/tests/test_l2d_gap_pick.R      Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "tests/kn_l2d_gap_test_lib.R")) source(file.path(KN_STUDY, "R", f))
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())
N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
stops <- function(expr, pattern) { e <- tryCatch({ expr; NULL }, error = function(e) e); !is.null(e) && grepl(pattern, conditionMessage(e)) }

tab <- data.frame(dataset_id = c("gaptest_a", "gaptest_b", "gaptest_b"), k_root = "r", k_id = "k", stringsAsFactors = FALSE)
check("one row: a list of single values", identical(lengths(kl2g_one_row(tab, "gaptest_a")), c(dataset_id = 1L, k_root = 1L, k_id = 1L)))
check("an NA data set stops (the failure of job 25934085)", stops(kl2g_one_row(tab, NA_character_), "one data set id expected"))
check("indexing the table by NA gives every row, which is what that job did", nrow(tab[tab$dataset_id == NA_character_, ]) == 3L)
check("an unknown data set stops", stops(kl2g_one_row(tab, "gaptest_x"), "0 rows"))
check("a data set in two rows stops", stops(kl2g_one_row(tab, "gaptest_b"), "2 rows"))

ci <- data.frame(dataset_id = sprintf("gaptest_%02d", 1:8), main_set = c("own_pool3", "own_pool3", "cpl_str", "cpl_str", "cpl_m0p25", "cpl_m0p25", "cpl_p0p00", "own_pool3"),
                 problem = c(rep("", 7), "x"), n_t_map = c("900", "300", "500", "200", "800", "700", "100", "10"), n_parent = c("9", "9", "9", "9", "9", "9", "2", "9"),
                 n_parent_off_k = c("1", "2", "3", "1", "0", "0", "0", "1"), stringsAsFactors = FALSE)
p <- kl2g_pick_datasets(ci)
check("smallest T map per slot; a problem and a tiny parent are left out", identical(p, c(coupled_off_k = "gaptest_04", coupled_all_on_k = "gaptest_06", own_off_k = "gaptest_02")))
check("a tested data set is not picked again", identical(kl2g_pick_datasets(ci, done = "gaptest_04")[["coupled_off_k"]], "gaptest_03"))
p2 <- kl2g_pick_datasets(ci[!(ci$main_set != "own_pool3" & ci$n_parent_off_k == "0"), ])
check("a slot without a candidate is left out, never NA", identical(names(p2), c("coupled_off_k", "own_off_k")) && !anyNA(p2))
cat(sprintf("test_l2d_gap_pick: %d passed, %d failed\n", N_PASS, N_FAIL))
quit(status = if (N_FAIL) 1L else 0L)
