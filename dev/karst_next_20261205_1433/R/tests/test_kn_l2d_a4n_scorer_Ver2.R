# test_kn_l2d_a4n_scorer_Ver2.R -- (L2D-A4n fix1: Ver2 of test_kn_l2d_a4n_scorer.R, the chain world with data sets without cells) part b of step 3.1 (line L2d, Amendment 4): the UNCHANGED Ver3 scorer reads the unit records that this step's unit script wrote on the made-up chain, beside made-up units of
# stage 1 and of stage 2. The made-up stage 1 and stage 2 worlds are those of stage 2's own test (R/tests/test_kn_l2d_a4c_units_Ver2.R, sections 2 and 3, run unchanged from a copy of its text in the
# scratch folder); this file appends one section to that copy. Needs: the sections world, tables, fc and units of R/tests/test_kn_l2d_a4n_chain_Ver2.R have run.
#   Rscript --vanilla R/tests/test_kn_l2d_a4n_scorer_Ver2.R     (scratch: KN_A4N_TEST_SCRATCH, default results_local/l2d_a4n_fix_dev)
args_ <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_A4N_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4n_fix_dev"))   # L2D-A4n fix1
chain <- file.path(scratch, "chain", "results_hpc", "l2d", "l2d_a4new_20990101")
stopifnot(dir.exists(file.path(chain, "a4_units_u1")))
x <- readLines(file.path(here, "test_kn_l2d_a4c_units_Ver2.R"))
k <- grep("^here <- dirname", x); stopifnot(length(k) == 1L); x[k] <- sprintf("here <- %s", deparse(here))
k <- grep('^cat\\(sprintf\\("\\\\n%d passed, %d failed', x); stopifnot(length(k) == 1L, grepl("^quit\\(", x[k + 1L]))
mine <- c(
  'cat("== A4n: the unchanged scorer on the units of this step, beside stage 1 and stage 2 ==\\n")',
  sprintf("A4N <- %s", deparse(chain)),
  'L4 <- "l2d_a4new_20990101"; lab <- l2d_of(MS, L4); dir.create(lab, recursive = TRUE, showWarnings = FALSE)',
  'stopifnot(all(file.copy(file.path(A4N, c("tables", "a4_units_u1")), lab, recursive = TRUE)))',
  'recs <- lapply(list.files(file.path(lab, "a4_units_u1", "lit2"), pattern = "[.]rds$", full.names = TRUE), readRDS)',
  'HN <- unique(vapply(recs, function(z) z$code_hash, "")); ok(length(recs) == 8L && length(HN) == 1L, "eight unit records of this step, one code hash")',
  # the plan of the made-up frame: the 15 old bases of every level, and at str and m0p50 the two bases of this step on top
  'wtab(data.frame(landscape_set = "cpl", level = LV_ALL[1:5], planned_bases = ifelse(LV_ALL[1:5] %in% c("str", "m0p50"), "17", "15"), reason = "made-up: two new bases at str and m0p50"), file.path(MS, "inputs", "ruling_a4n.tsv"))',
  'mine_units <- c("--units", sprintf("results_hpc/l2d/%s,u1,results_hpc/l2d/%s/tables/tasks_l2d_a4n_units.tsv", L4, L4))',
  'r <- score(MS, SOUT(NEW_LABEL, "s9"), c(own_units, units_arg(NEW_LABEL), mine_units), c(MORE, "--units-code-hash", HN, "--plan-ruling", "inputs/ruling_a4n.tsv", "--truth-cells", "inputs/cells.tsv", "--n-boot2", "1000"), c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1"))',
  'ok(r$status == 0L, "the unchanged Ver3 scorer with stage 1, stage 2 and the units of this step: exit 0"); if (r$status) cat(r$out, "\\n")',
  'ck <- if (file.exists(file.path(MS, SOUT(NEW_LABEL, "s9"), "checks.txt"))) readLines(file.path(MS, SOUT(NEW_LABEL, "s9"), "checks.txt")) else ""',
  'for (g in grep("seeds|item S|not final|code hash", ck, value = TRUE)) cat("  checks.txt:", g, "\\n")',
  'ok(any(grepl("new seeds 8", ck, fixed = TRUE)), "the scorer counts the eight data sets of the new seeds")',
  'ok(any(grepl("item S \\\\(stored scores again\\\\): PASS", ck)), "item S passes (nothing is asked of the new seeds)")',
  'ut <- if (file.exists(file.path(MS, SOUT(NEW_LABEL, "s9"), "a4_unit_table.tsv.gz"))) utils::read.delim(gzfile(file.path(MS, SOUT(NEW_LABEL, "s9"), "a4_unit_table.tsv.gz"))) else NULL',
  'ids <- vapply(recs, function(z) z$dataset_id, "")',
  'ok(!is.null(ut) && all(ids %in% ut$dataset_id) && !any(ut$pending[ut$dataset_id %in% ids]), "every data set of this step is in the unit table of the scorer, none pending")',
  'if (!is.null(ut)) print(table(member = ut$member[ut$dataset_id %in% ids], arm = ut$arm[ut$dataset_id %in% ids]))',
  # L2D-A4n fix1 (begin): the data sets without cells are in the scorer's unit table, counted there and not pending
  'dead <- utils::read.delim(file.path(lab, "tables", "l2d_a4n_unusable.tsv"), stringsAsFactors = FALSE)$dataset_id',
  'u <- if (is.null(ut)) NULL else ut[ut$dataset_id %in% dead, , drop = FALSE]; live <- if (is.null(ut)) NULL else ut[ut$dataset_id %in% setdiff(ids, dead), , drop = FALSE]',
  'cat(sprintf("data sets without cells in the chain world: %d; unit rows of theirs: %d; of the others: %d; columns: %s\\n", length(dead), NROW(u), NROW(live), paste(names(ut), collapse = ", ")))',
  'ok(length(dead) > 0L && all(dead %in% ut$dataset_id) && NROW(u) / length(dead) == NROW(live) / (8L - length(dead)) && !any(u$pending), "the data sets without cells are in the unit table with as many rows as the others, none pending")',
  'if (NROW(u)) print(utils::head(u[, intersect(c("dataset_id", "member", "arm", "valid", "cause", "pending", "reason", "status"), names(u))], 6L), row.names = FALSE)',
  'for (g in grep("unusable|no cells|without|no_cells|cannot_carry|invalid|not valid", ck, value = TRUE)) cat("  checks.txt:", g, "\\n")'
  # L2D-A4n fix1 (end)
)
x <- append(x, mine, after = k - 1L)
d <- file.path(scratch, "scorer"); unlink(d, recursive = TRUE); dir.create(d, recursive = TRUE)
f <- file.path(d, "driver.R"); writeLines(x, f)
st <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(f)), env = c("KN_L2D_A4C_SECTIONS=2,3", paste0("KN_L2D_A4C_SCRATCH=", file.path(d, "test"))))
quit(status = st)
