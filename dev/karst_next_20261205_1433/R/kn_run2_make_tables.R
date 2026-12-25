# kn_run2_make_tables.R -- the task tables of stage 2 from the frozen design tables (step RUN-2; PLAN_Ver5 11.3, 12).
#
#   Rscript R/kn_run2_make_tables.R [--out DIR] [--check-only]
#
# Reads design/tables/datasets.tsv through kn_split_guard_start() (development rows only, rule 3) and
# design/tables/populations.tsv through kn_dev_rows() (for the generating rate). Writes, in DIR (default <KN_OUT>/run2/tables):
#   tasks_run2_truth.tsv            one truth object per two-time-point data set (14,400)
#   tasks_run2_fit_baseline.tsv     E2 baseline fits, both arms (52,800 default + 40,260 oracle)
#   tasks_run2_fit_d4.tsv           D4 oracle fits in the oracle arm (D1 4.2 applicability: O-L1 and O-L1+B7b not on N-flat)
#   tasks_run2_forecast_baseline.tsv  E2 baseline forecasts and references (141,680)
#   run2_tables_counts.tsv          counts by kind, purpose, method, arm, variant, rate
#   run2_tables_check.tsv           every count of PLAN_Ver5 12 against the tables (PASS / FAIL)
#   run2_tables_manifest.tsv        sha256 of the inputs, the code and the outputs
# Every table carries the `split` column (all "development"). Exit 1 when a count of PLAN 12 is not reproduced.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard
suppressPackageStartupMessages(library(digest))                                    # (2)
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))                                  # km_group_of (D1 4)
a <- commandArgs(trailingOnly = TRUE)
out_dir <- if ("--out" %in% a) a[match("--out", a) + 1L] else file.path(KN_OUT, "run2", "tables")
check_only <- "--check-only" %in% a
tdir <- file.path(KN_STUDY, "design", "tables")
ds <- kn_split_guard_start(file.path(tdir, "datasets.tsv")); kn_run2_assert_guard()                         # (3) kn_split_guard_start(): last setup step
kn_run2_assert_guard()
pops <- kn_dev_rows(utils::read.delim(file.path(tdir, "populations.tsv"), stringsAsFactors = FALSE))
ds <- kn_run2_join_rates(ds, pops)

tabs <- list(
  tasks_run2_truth = kn_run2_table_truth(ds),
  tasks_run2_fit_baseline = kn_run2_table_fit_baseline(ds),
  tasks_run2_fit_d4 = kn_run2_table_fit_d4(ds, km_group_of, d1_applicability = TRUE),
  tasks_run2_forecast_baseline = kn_run2_table_forecast_baseline(ds)
)
d4_at_most <- kn_run2_table_fit_d4(ds, km_group_of, d1_applicability = FALSE)
att <- kn_run2_attribution_upper(ds)

n <- function(x, cond) sum(cond)
fb <- tabs$tasks_run2_fit_baseline; d4 <- tabs$tasks_run2_fit_d4; fc <- tabs$tasks_run2_forecast_baseline; tr <- tabs$tasks_run2_truth
main <- ds$rate_id %in% KR2$main_levels; two <- ds$n_tp == 2L
d4m <- d4_at_most$rate_id != "r1"
chk <- data.frame(item = c(
  "development data sets", "main", "r1", "lit1", "lit2", "lit3", "lit4",
  "two time points", "two time points, main", "two time points, lit1-3", "two time points, lit4", "two time points, r1",
  "truth objects",
  "baseline fits, default arm (default + both)", "baseline fits, oracle arm", "baseline fits, all",
  "D4 oracle fits, at most (no applicability)", "D4 at most, main lit1-3", "D4 at most, r1",
  "D4 chr data sets, main lit1-3", "D4 chr data sets, r1",
  "forecast runs, default arm (default + both)", "forecast runs, oracle arm", "forecast runs, all",
  "attribution fits, at most", "attribution fits reused from D4", "attribution fits new", "attribution forecasts, at most"),
  plan = c(17600, 13420, 4180, 3597, 3245, 3322, 3256, 14400, 10980, 8316, 2664, 3420, 14400,
           52800, 40260, 93060, 107064, 75924, 31140, 540, 180, 88000, 53680, 141680, 14344, 3420, 10924, 92048),
  table = c(nrow(ds), sum(main), sum(ds$rate_id == "r1"), sum(ds$rate_id == "lit1"), sum(ds$rate_id == "lit2"), sum(ds$rate_id == "lit3"), sum(ds$rate_id == "lit4"),
            sum(two), sum(two & main), sum(two & ds$rate_id %in% c("lit1", "lit2", "lit3")), sum(two & ds$rate_id == "lit4"), sum(two & ds$rate_id == "r1"),
            nrow(tr),
            sum(fb$arm %in% c("default", "both")), sum(fb$arm == "oracle"), nrow(fb),
            nrow(d4_at_most), sum(d4m), sum(!d4m),
            sum(two & ds$rate_id %in% c("lit1", "lit2", "lit3") & km_group_of(ds$condition_id) %in% "chr"), sum(two & ds$rate_id == "r1" & km_group_of(ds$condition_id) %in% "chr"),
            sum(fc$arm %in% c("default", "both")), sum(fc$arm == "oracle"), nrow(fc),
            att[["fits"]], att[["fits_reused_from_d4"]], att[["fits_new"]], att[["forecasts"]]), stringsAsFactors = FALSE)
chk$status <- ifelse(chk$plan == chk$table, "PASS", "FAIL")
nflat <- d4_at_most[!(d4_at_most$row_id %in% d4$row_id), ]
extra <- data.frame(item = c("D4 table as run (D1 applicability)", "  left out: O-L1 and O-L1+B7b on N-flat (main lit1-3)", "  left out on N-flat (r1)"),
                    plan = NA, table = c(nrow(d4), sum(nflat$rate_id != "r1"), sum(nflat$rate_id == "r1")), status = "info", stringsAsFactors = FALSE)
chk <- rbind(chk, extra)
print(chk, row.names = FALSE)
counts <- do.call(rbind, lapply(names(tabs), function(t) cbind(table = t, kn_run2_counts(tabs[[t]]))))
if (!check_only) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  for (t in names(tabs)) kn_run2_write_tsv(tabs[[t]], file.path(out_dir, paste0(t, ".tsv")))
  kn_run2_write_tsv(counts, file.path(out_dir, "run2_tables_counts.tsv"))
  kn_run2_write_tsv(chk, file.path(out_dir, "run2_tables_check.tsv"))
  ins <- c(file.path(tdir, c("datasets.tsv", "populations.tsv")), file.path(KN_STUDY, "R", c("kn_run2_make_tables.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
  outs <- file.path(out_dir, c(paste0(names(tabs), ".tsv"), "run2_tables_counts.tsv", "run2_tables_check.tsv"))
  mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))),
                   file = sub(paste0("^", KN_STUDY, "/"), "", c(ins, outs)),
                   sha256 = vapply(c(ins, outs), kn_run2_sha256, ""), stringsAsFactors = FALSE)
  kn_run2_write_tsv(mf, file.path(out_dir, "run2_tables_manifest.tsv"))
  print(mf, row.names = FALSE)
}
if (any(chk$status == "FAIL")) { cat("FAIL: a count of PLAN_Ver5 12 is not reproduced\n"); quit(status = 1L) }
cat("all counts of PLAN_Ver5 12 reproduced\n")
