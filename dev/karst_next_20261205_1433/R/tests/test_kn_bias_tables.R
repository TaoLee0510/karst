# Checks T1 to T5 of BIAS_ARM.md section 11 on design/tables/datasets_bias.tsv (production) or design/tables/dry_v4/datasets_bias.tsv (dry run).
#   Rscript R/tests/test_kn_bias_tables.R [dry_v4] [SCRATCH_DIR]        (cwd: the study folder; SCRATCH_DIR for the rebuild of T5, default tempdir())
# T1 rows, task numbers, ids; T2 counts by half, level, design, generator and rate; T3 copied columns and 8 rows per population; T4 the formula; T5 rebuild gives the same bytes and manifest_bias verifies.
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); a <- commandArgs(TRUE); dry <- length(a) >= 1L && a[1L] == "dry_v4"
scratch <- if (length(a) >= 2L) a[2L] else tempfile("biastab"); dir.create(scratch, showWarnings = FALSE, recursive = TRUE); scratch <- normalizePath(scratch)
tabdir <- if (dry) file.path(study, "design", "tables", "dry_v4") else file.path(study, "design", "tables")
rd <- function(f, ...) utils::read.delim(file.path(tabdir, f), stringsAsFactors = FALSE, ...)
bt <- rd("datasets_bias.tsv", colClasses = c(train_days = "character", target_days = "character")); ds <- rd("datasets.tsv", colClasses = c(train_days = "character", target_days = "character")); pops <- rd("populations.tsv")
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
n <- if (dry) 16L else 28480L
chk(sprintf("T1 %d rows; bias_task is %d to %d without a gap; bias_dataset_id unique; none equals a dataset_id of datasets.tsv", n, 50001L, 50000L + n),
    nrow(bt) == n && identical(bt$bias_task, 50001L:(50000L + n)) && !anyDuplicated(bt$bias_dataset_id) && !any(bt$bias_dataset_id %in% ds$dataset_id), sprintf("%d rows", nrow(bt)))
chk("T1 every bias identifier ends in __bias-<level>; no fair identifier does", all(grepl("__bias-(s0p5|s1|s2|miss)$", bt$bias_dataset_id)) && !any(grepl("__bias-", ds$dataset_id)))
if (!dry) {
  t6 <- table(bt$split, bt$bias_level)
  chk("T2 rows by half and level equal section 6.5 (3,200 development and 3,920 sealed per level; 12,800 / 15,680 / 28,480)", all(t6["development", ] == 3200L) && all(t6["sealed", ] == 3920L) && sum(bt$split == "development") == 12800L && sum(bt$split == "sealed") == 15680L)
  chk("T2 by design 14,240 each; by generator 21,360 (abm_karst) and 7,120 (abm_alfak)", all(table(bt$design_id) == 14240L) && identical(as.integer(table(bt$generator)), c(7120L, 21360L)) && setequal(names(table(bt$generator)), c("abm_alfak", "abm_karst")))
  sec21 <- list(development = list(abm_karst = c(lit1 = 240, lit2 = 230, lit3 = 224, lit4 = 221, r1 = 285), abm_alfak = c(lit1 = 87, lit2 = 65, lit3 = 78, lit4 = 75, r1 = 95)),
                sealed = list(abm_karst = c(lit1 = 279, lit2 = 270, lit3 = 287, lit4 = 289, r1 = 345), abm_alfak = c(lit1 = 90, lit2 = 101, lit3 = 82, lit4 = 102, r1 = 115)))
  okc <- TRUE
  for (h in names(sec21)) for (g in names(sec21[[h]])) for (r in names(sec21[[h]][[g]])) okc <- okc && sum(bt$split == h & bt$generator == g & bt$rate_id == r) == 8L * sec21[[h]][[g]][[r]]
  chk("T2 by half, generator and rate: 8 x the table of section 2.1", okc)
}
m <- match(bt$fair_dataset_id, ds$dataset_id)
cols <- c("population_id", "population_task", "design_id", "generator", "condition_id", "set", "split", "base_seed", "rate_id", "t0", "n_tp", "interval_days", "depth", "depth_max", "cutoff_day", "train_days", "target_days")
x2 <- ds[m, cols]; rownames(x2) <- NULL
chk("T3 every row's copied columns equal the row of datasets.tsv named by fair_dataset_id; fair_dataset_task is its dataset_task", !anyNA(m) && identical(bt[, cols], x2) && all(bt$fair_dataset_task == ds$dataset_task[m]))
chk("T3 every population of populations.tsv has exactly 8 rows", setequal(bt$population_id, pops$population_id) && all(table(bt$population_id) == 8L))
a_ <- match(bt$design_id, c("T2-i1-d2", "T2-i2-d2")); l_ <- match(bt$bias_level, c("s0p5", "s1", "s2", "miss"))
chk("T4 bias_task = 50000 + 8 x (population_task - 1) + 4 x (a - 1) + l", all(bt$bias_task == 50000L + 8L * (bt$population_task - 1L) + 4L * (a_ - 1L) + l_))
chk("T4 sigma is 0.5, 1, 2 and NA at miss; biased_days is T0", identical(bt$sigma, c(0.5, 1, 2, NA)[l_]) && all(bt$biased_days == bt$t0) && all(bt$bias_kind == ifelse(l_ == 4L, "miss", "strength")))
# T5: rebuild from the script into a scratch folder; identical bytes; manifest_bias verifies (production only)
Sys.setenv(KN_EXTRA_ALLOWED = scratch)
rc <- system2("Rscript", c("design/tables/kn_make_bias_tables.R", if (dry) "dry_v4", "--out", shQuote(scratch)), stdout = FALSE, stderr = FALSE, env = paste0("KN_EXTRA_ALLOWED=", scratch))
sh <- function(f) digest::digest(file = f, algo = "sha256")
chk("T5 the table is rebuilt from its script and is identical (same bytes)", rc == 0L && file.exists(file.path(scratch, "datasets_bias.tsv")) && sh(file.path(scratch, "datasets_bias.tsv")) == sh(file.path(tabdir, "datasets_bias.tsv")))
if (!dry) {
  mf <- rd("manifest_bias.tsv")
  chk("T5 manifest_bias.tsv: every listed file has its listed sha256", all(file.exists(file.path(study, mf$file))) && all(vapply(seq_len(nrow(mf)), function(i) sh(file.path(study, mf$file[i])) == mf$sha256[i], TRUE)), sprintf("%d rows", nrow(mf)))
  chk("T5 the manifest is rebuilt and is identical", file.exists(file.path(scratch, "manifest_bias.tsv")) && sh(file.path(scratch, "manifest_bias.tsv")) == sh(file.path(tabdir, "manifest_bias.tsv")))
  mf0 <- utils::read.delim(file.path(study, "design", "tables", "manifest.tsv"), stringsAsFactors = FALSE)
  chk("U3 every row of design/tables/manifest.tsv still has its listed sha256", all(vapply(seq_len(nrow(mf0)), function(i) sh(file.path(study, mf0$file[i])) == mf0$sha256[i], TRUE)), sprintf("%d rows", nrow(mf0)))
  mp <- utils::read.delim(file.path(study, "design", "tables", "rate_pilot", "manifest.tsv"), stringsAsFactors = FALSE)
  chk("U3 every row of design/tables/rate_pilot/manifest.tsv still has its listed sha256", all(vapply(seq_len(nrow(mp)), function(i) sh(file.path(study, mp$file[i])) == mp$sha256[i], TRUE)), sprintf("%d rows", nrow(mp)))
}
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
