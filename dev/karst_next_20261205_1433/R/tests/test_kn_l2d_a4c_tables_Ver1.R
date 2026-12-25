# test_kn_l2d_a4c_tables_Ver1.R -- the task tables of stage 2 of amendment 4 (line L2d) at their real size, on a made-up frame of the shape of stage C's (15 base seeds, 11 conditions, 9 designs,
# 1,980 data sets): every count, the 40 timing data sets against a second calculation (the system's shasum), a replaced base seed, the rows' roots and rates, the probe's 82 rows, and every check that
# must stop when it has nothing to compare. In this process; no file of the study's data is read.
#   Rscript --vanilla R/tests/test_kn_l2d_a4c_tables_Ver1.R
a_ <- commandArgs(FALSE); study <- normalizePath(file.path(dirname(sub("^--file=", "", a_[grep("^--file=", a_)])), "..", ".."))
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
stops <- function(code, pattern, msg) { e <- tryCatch({ force(code); NULL }, error = function(e) conditionMessage(e)); ok(!is.null(e) && grepl(pattern, e), paste(msg, if (is.null(e)) "(no error)" else if (!grepl(pattern, e)) paste("(", substr(e, 1L, 200L), ")") else "")) }
Sys.unsetenv(c("KN_L2D_TEST", "KN_L2D_TEST_SMALL", "KN_SUPERSEDE")); Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_run2_lib.R", "kn_l2d_a4c_fc_make_tasks.R")) sys.source(file.path(study, "R", f), envir = globalenv())
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)     # this process reads only its own made-up files

LEV <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
CONDS <- c(paste0("CPL-J3P4g-", LEV), paste0("CPL-J3P4g-", LEV, "-chr-x2"), "CPL-J3P4g-hng")
grp <- function(cid) ifelse(grepl("-chr-x2$", cid), "cpl-chr", ifelse(grepl("-hng$", cid), "cpl-hng", "cpl"))
make_frame <- function(bases = as.character(169001:169015), rate = "lit2") {
  pops <- do.call(rbind, lapply(seq_along(bases), function(i) do.call(rbind, lapply(c("abm_karst", if (i <= 5L) "abm_alfak"), function(g)
    data.frame(population_id = sprintf("%s__%s__S%s__%s", g, CONDS, bases[i], rate), generator = g, condition_id = CONDS, base_seed = bases[i], stage = if (i == 1L) "timing" else "main", stringsAsFactors = FALSE)))))
  pops$beta <- unname(KR2$beta_levels[rate]); pops$split <- "development"
  g <- expand.grid(depth = c(65, 220, 640), interval_days = c(11, 26, 70))
  ds <- do.call(rbind, lapply(seq_len(nrow(g)), function(j) data.frame(dataset_id = sprintf("%s__d%d_%d", pops$population_id, g$interval_days[j], g$depth[j]), population_id = pops$population_id, base_seed = pops$base_seed,
    condition_id = pops$condition_id, set = "main", rate_id = rate, generator = pops$generator, design_id = sprintf("d%d_%d", g$interval_days[j], g$depth[j]), split = "development", cutoff_day = 100, n_tp = 2L,
    stage = pops$stage, group = grp(pops$condition_id), cpl_level_id = sub("-chr-x2$", "", sub("^CPL-J3P4g-", "", pops$condition_id)), interval_days = g$interval_days[j], depth = g$depth[j], stringsAsFactors = FALSE)))
  list(ds = ds, pops = pops)
}
x <- make_frame(); fr <- kn_a4c_frame(x$ds, x$pops)
ok(nrow(fr) == 1980L && length(unique(fr$base_seed)) == 15L && nrow(x$pops) == 220L, "the made-up frame: 220 populations, 1,980 data sets, 15 base seeds")

# the 40 data sets, computed a second way: shasum of the texts, then a pattern on the data-set id
second <- function(fr) {
  slot1 <- unique(fr$base_seed[fr$stage == "timing"]); rest <- setdiff(unique(fr$base_seed), slot1)
  h <- vapply(rest, function(s) { f <- tempfile(); on.exit(unlink(f)); cat(paste0("L2A|timing|", s), file = f); sub(" .*$", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE)) }, "")
  b <- rest[order(h, method = "radix")][1:2]
  re <- sprintf("^abm_karst__CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)(-chr-x2)?__S(%s)__lit2__d(11|70)_220$", paste(b, collapse = "|"))
  list(bases = b, ids = sort(fr$dataset_id[grepl(re, fr$dataset_id)]))
}
tm <- kn_a4c_timing_sets(fr); s2 <- second(fr)
ok(length(tm$ids) == 40L && identical(sort(tm$ids), s2$ids) && identical(tm$bases, unname(s2$bases)), sprintf("the 40 timing data sets equal the second calculation (base seeds %s)", paste(tm$bases, collapse = ", ")))
ok(!("169001" %in% tm$bases), "slot 1's base seed is not in the timing batch")
for (gone in list(tm$bases[1L], "169009")) {
  nb <- as.character(169001:169015); nb[nb == gone] <- "169031"
  y <- make_frame(nb); fy <- kn_a4c_frame(y$ds, y$pops); ty <- kn_a4c_timing_sets(fy); sy <- second(fy)
  ok(length(ty$ids) == 40L && identical(sort(ty$ids), sy$ids) && !(gone %in% ty$bases), sprintf("with base seed %s replaced by 169031 the batch follows the bases of the table (%s)", gone, paste(ty$bases, collapse = ", ")))
}
y <- make_frame(c("100000", as.character(169002:169015))); fy <- kn_a4c_frame(y$ds, y$pops)
ok(identical(sort(kn_a4c_timing_sets(fy)$ids), second(fy)$ids), "a base seed 100000 read as text is hashed as 100000")

# ---- the check data sets and stage 3's check rows ------------------------------------------------------------------------------------------------
E <- data.frame(dataset_id = sprintf("e_ds%02d", 1:15), population_id = sprintf("e_pop%02d", 1:15), base_seed = as.character(1:15), condition_id = "N-syn", set = "main", rate_id = "lit1", generator = "abm_karst",
                design_id = "dz", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = 0.00011, group = "cpl", stringsAsFactors = FALSE)
two_arms <- function(d, kind, method, variant) do.call(rbind, lapply(c("default", "oracle"), function(a) kn_run2_rows(d, kind, "x", method, a, variant)))
cct <- rbind(two_arms(E[1:8, ], "forecast", "karst", "none"), two_arms(E[1:8, ], "forecast", "alfak-dev", "none"))
cs <- kn_a4c_check_sets(cct)
ok(nrow(cs) == 16L && length(unique(cs$dataset_id)) == 8L, "stage C's check table gives 8 data sets, 16 (data set, arm) rows")
s3 <- rbind(two_arms(E, "fit", "karst", "L2d-U1"), two_arms(E, "fit", "karst", "L2d-U2")); s3$task <- seq_len(nrow(s3))
stops(kn_a4c_check_sets(cct[cct$method != "karst", ]), "holds no karst row", "a check table without karst rows stops")
stops(kn_a4c_check_sets(cct[cct$dataset_id %in% E$dataset_id[1:3], ]), "expected 8", "three check data sets instead of 8 stop")

# ---- the fit tables ----------------------------------------------------------------------------------------------------------------------------------
ft <- kn_a4c_fit_tables(fr, tm$ids, cs, s3)
cnt <- unlist(lapply(ft, function(z) vapply(z, nrow, 0L)))
want <- unlist(KL2A4C$fit_counts); ok(identical(unname(cnt[names(want)]), unname(want)), paste("fit rows:", paste(names(cnt), cnt, collapse = ", ")))
ok(sum(nrow(ft$timing$u1), nrow(ft$main$u1)) == 3960L && sum(vapply(ft[c("timing", "main")], function(z) nrow(z$alfak_dev) + nrow(z$alfak_main), 0L)) == 7920L, "3,960 U1 fits and 7,920 alfak fits")
all_fit <- do.call(rbind, unlist(ft, recursive = FALSE))
ok(all(all_fit$beta_fit[all_fit$arm == "default"] == 5e-5) && all(all_fit$beta_fit[all_fit$arm == "oracle"] == all_fit$beta_own[all_fit$arm == "oracle"]), "the default arm fits with 5e-5, the oracle arm with the population's rate")
ok(setequal(ft$check$u1$row_id, s3$row_id[s3$variant == "L2d-U1"]), "the U1 check fits carry stage 3's ids")
stops(kn_a4c_fit_tables(fr, tm$ids, cs, s3[s3$variant != "L2d-U1", ]), "nothing \\(30 expected\\)", "stage 3's table without U1 rows stops")
stops(kn_a4c_fit_tables(fr, tm$ids, cs[0L, ], s3), "nothing|empty", "no check data set stops")
stops(kn_a4c_fit_tables(fr, tm$ids, cs, s3, variants = "L2d-U3"), "not fitted in this stage", "a form that is not fitted in this stage is refused")
stops(kn_a4c_frame(x$ds[x$ds$condition_id != "CPL-J3P4g-hng", ], x$pops), "expected 1980", "a condition missing from the table stops")
stops({ z <- x; z$ds$rate_id[1L] <- "lit1"; z$pops <- rbind(z$pops, transform(z$pops[1L, ], population_id = "other")); kn_a4c_frame(z$ds, z$pops) }, "beta that is not their level|another rate", "a data set of another rate stops")
stops(kn_a4c_timing_sets(fr[!(fr$dataset_id %in% tm$ids), ]), "nothing \\(40 expected\\)", "a frame without the timing data sets stops")

# ---- the forecast tables ------------------------------------------------------------------------------------------------------------------------------
tab <- kn_a4c_fc_tables(fr, tm$ids, cs)
cnt <- vapply(tab, nrow, 0L)
ok(identical(unname(cnt), c(16L, 16L, 16L, 80L, 80L, 80L, 80L, 13780L, 3880L, 3880L, 3880L)), paste("forecast rows:", paste(names(cnt), cnt, collapse = ", ")))
form <- rbind(tab$timing_u1, tab$main_forms); alf <- rbind(tab$timing_alfak_dev, tab$timing_alfak_main, tab$main_alfak_dev, tab$main_alfak_main); neu <- rbind(tab$timing_neutral, tab$main_neutral)
ok(nrow(form) == 13860L && nrow(alf) == 7920L && nrow(neu) == 3960L, "13,860 form, 7,920 alfak and 3,960 neutral forecasts")
ok(all(form$fit_from[form$variant == "F-L2d-U1"] == "label") && all(form$fit_from[form$variant != "F-L2d-U1"] == "stagec"), "a form forecast reads the new label for U1 and stage C for the stored forms")
ok(all(form$arm[form$variant != "F-L2d-U1"] == "default") && nrow(form[form$variant == "F-L2d-U1", ]) == 3960L, "stored forms: the default arm only (their oracle forecasts exist)")
ok(all(alf$fit_from == "label") && all(tab$check_alfak_dev$fit_from == "run2") && all(neu$fit_from == "none" & neu$fit_ids == ""), "alfak reads the new label, the check rows package E's run2, N no fit")
ok(all(form$beta_forecast[form$arm == "default"] == 5e-5) && all(neu$beta_forecast[neu$arm == "oracle"] == neu$beta_own[neu$arm == "oracle"]), "forecast rates follow the arm")
ok(identical(kn_a4c_fit_root("stagec", "L", "S", "R"), "S") && identical(kn_a4c_fit_root("label", "L", "S", "R"), "L") && identical(kn_a4c_fit_root("run2", "L", "S", "R"), "R"), "the three fit roots")
stops(kn_a4c_fit_root("elsewhere", "L", "S", "R"), "no fit root", "an unknown fit root stops")
bad <- tab$main_forms; bad$fit_ids[1L] <- sub("__L2d-[A-Za-z0-9]+$", "__default", bad$fit_ids[1L])
stops(kn_a4c_check_fc_table(bad, "main_forms"), "fit id is not the fit of its variant", "a row whose fit id ends otherwise is refused")
bad <- tab$main_forms; bad$fit_from[bad$variant == "F-L2d-U1"][1L] <- "stagec"
stops(kn_a4c_check_fc_table(bad, "main_forms"), "fit_from does not belong", "a row with another fit root is refused")
bad <- tab$main_neutral; i <- which(bad$arm == "default")[1L]; bad$beta_forecast[i] <- bad$beta_own[i]
stops(kn_a4c_check_fc_table(bad, "main_neutral"), "rate is not the arm", "a default-arm neutral row with the own rate is refused")
stops(kn_a4c_check_fc_table(tab$main_forms[0L, ], "main_forms"), "is empty", "an empty table is refused")
ids <- unlist(lapply(tab, function(t) t$row_id)); ok(!anyDuplicated(ids), "no forecast id is in two tables")

# ---- the probe ---------------------------------------------------------------------------------------------------------------------------------------
fit_ids <- unique(c(tab$main_forms$fit_ids, tab$timing_u1$fit_ids))
p <- kn_a4c_probe_table(tab, fr, tm$ids, fit_ids, fr$dataset_id)
ok(nrow(p) == 82L && length(unique(p$dataset_id)) == 12L, sprintf("the probe: 82 rows on 12 data sets (%d, %d)", nrow(p), length(unique(p$dataset_id))))
ps <- unique(fr$set_id[fr$dataset_id %in% p$dataset_id]); lv <- table(fr$set_id[match(unique(p$dataset_id), fr$dataset_id)])
ok(sum(lv[LEV]) == 10L && all(lv[LEV] == 2L) && lv[["hng"]] == 1L && sum(lv[grepl("_chr$", names(lv))]) == 1L, "two data sets per level, one with the event, one of the twin")
stops(kn_a4c_probe_table(tab, fr, tm$ids, character(0), fr$dataset_id), "no data set is eligible", "no fit ok: the probe stops")
stops(kn_a4c_probe_table(tab, fr, tm$ids, fit_ids, character(0)), "no data set is eligible", "no T record: the probe stops")
stops(kn_a4c_probe_table(tab, fr, tm$ids, fit_ids[!grepl("__L2d-U1$", fit_ids)], fr$dataset_id), "lacks data sets of", "no U1 fit: the probe stops")

# ---- the manifest comparison and the labels ----------------------------------------------------------------------------------------------------------
d <- tempfile(); dir.create(d); writeLines("a", file.path(d, "t.tsv"))
kn_run2_write_tsv(data.frame(table = "t.tsv", sha256 = kn_run2_sha256(file.path(d, "t.tsv"))), file.path(d, "m.tsv"))
ok(kn_a4c_against_manifest(file.path(d, "m.tsv"), file.path(d, "t.tsv"), "table") == 1L, "a table equal to the manifest's sha256 passes")
stops(kn_a4c_against_manifest(file.path(d, "m.tsv"), file.path(d, "u.tsv"), "table"), "does not name u.tsv exactly once", "a table the manifest does not name stops")
writeLines("b", file.path(d, "t.tsv")); stops(kn_a4c_against_manifest(file.path(d, "m.tsv"), file.path(d, "t.tsv"), "table"), "differs from the sha256", "a changed table stops")
unlink(d, recursive = TRUE)
ok(identical(kn_a4c_label_of_root("x/l2d_a4cpl_20261223/"), "l2d_a4cpl_20261223"), "the label of a root")
for (l in c("l2d_20261217b", "l2d_cpl_20261220", "l2d_s3_20261218", "l2d_a4own_20261223", "l2d_a4cpl_2026122", "l2d_a4cpl2_20261223")) stops(kn_a4c_label_of_root(file.path("x", l)), "not a label folder", paste("refused label", l))
for (r in c("x/l2d_cpl_20261220/l2d_a4cpl_20261223", "x/l2d_s3_20261218/l2d_a4cpl_20261223", "results/run2/l2d_a4cpl_20261223", "x/../l2d_a4cpl_20261223")) stops(kn_a4c_label_of_root(r), "refused: a write below", paste("refused root", r))
stops(kn_a4c_write_ok("results_hpc/l2d/l2d_cpl_20261220/tables"), "refused: a write below", "an output folder in stage C's folder is refused")
d <- tempfile(); dir.create(file.path(d, "l2d_cpl_20261220"), recursive = TRUE); stopifnot(file.symlink(file.path(d, "l2d_cpl_20261220"), file.path(d, "l2d_a4cpl_20261223")))
stops(kn_a4c_label_of_root(file.path(d, "l2d_a4cpl_20261223")), "refused: a write below", "a label folder that is a link into stage C's folder is refused"); unlink(d, recursive = TRUE)
stops(kn_a4c_refuse("--supersede"), "not accepted", "--supersede is refused")
Sys.setenv(KN_SUPERSEDE = "1"); stops(kn_a4c_refuse(character(0)), "not accepted", "KN_SUPERSEDE is refused"); Sys.unsetenv("KN_SUPERSEDE")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails > 0L) 1L else 0L)
