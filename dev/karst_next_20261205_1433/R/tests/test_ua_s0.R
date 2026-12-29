# test_ua_s0.R -- tests of line UA steps 0.2 and 0.3 on made-up tables and a made-up study folder. Usage: Rscript R/tests/test_ua_s0.R TMPDIR
# TMPDIR: an empty folder for the made-up study folder (removed at the end). Exit 0 all pass, 1 otherwise.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
R <- normalizePath(file.path(dirname(this), ".."))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib.R")) source(file.path(R, f))
source(file.path(R, "tests", "kn_ua_test_lib.R"))
tmp <- commandArgs(trailingOnly = TRUE)[1L]
stopifnot(!is.na(tmp), dir.exists(tmp))
work <- file.path(normalizePath(tmp), "ua_test"); if (dir.exists(work)) stop("the test folder exists already")
dir.create(work)

# the split guard on made-up design tables (the pure functions call kn_dev_rows)
study <- ut_study(file.path(work, "study"), R)
ut_guard(study)

d <- ut_frame()
b <- kua_split_bases(d)
n <- table(factor(b$group, c("pool3", "stageC_old", "bg-G", "bg-MG", "stageC_new")), factor(b$ua_half, c("pilot", "heldout", "reserved_stack")))
ut("strata counts: pilot 8, 6, 6, 6; held out 15, 9, 3, 6; stageC_new reserved", identical(as.vector(n[, "pilot"]), c(8L, 6L, 6L, 6L, 0L)) && identical(as.vector(n[, "heldout"]), c(15L, 9L, 3L, 6L, 0L)) && n["stageC_new", "reserved_stack"] == 10L)
st <- table(b$stratum[b$group == "pool3" & b$ua_half == "pilot"])
ut("pool3 strata 3, 2, 3; stageC_old with alfak 2", identical(as.vector(st[c("lit1", "lit2", "lit3")]), c(3L, 2L, 3L)) && sum(b$group == "stageC_old" & b$stratum == "alfak" & b$ua_half == "pilot") == 2L)
p <- kua_pilot(d, b)
ut("slots 120, 180, 30, 30", identical(as.vector(table(p$ua_group)[c("pool3", "stageC_old", "bg-G", "bg-MG")]), c(120L, 180L, 30L, 30L)) && nrow(p) == 360L)
ut("full frame: every slot filled, no fallback, no data set twice", !anyNA(p$dataset_id) && all(p$fallback == "none") && !anyDuplicated(p$dataset_id))
tb <- table(p$base_seed[p$ua_group == "pool3"], p$lgroup[p$ua_group == "pool3"])
ut("pool3: 5 per group, 5 per interval in every base", all(tb == 5L) && all(table(p$base_seed[p$ua_group == "pool3"], p$wanted_interval[p$ua_group == "pool3"]) == 5L))
ut("pool3: depth not confounded with group", length(unique(paste(p$wanted_lgroup, p$wanted_depth)[p$ua_group == "pool3"])) == 9L)
s <- p[p$ua_group == "stageC_old", ]
alf <- b$base_seed[b$group == "stageC_old" & b$ua_half == "pilot" & b$stratum == "alfak"]
ut("stageC_old: level x event x interval once per base; alfak bases 15 per simulator", all(table(s$base_seed, paste(s$level, s$event, s$wanted_interval)) == 1L) && all(table(s$base_seed[s$base_seed %in% alf], s$generator[s$base_seed %in% alf]) == 15L))
ut("bg: every interval in every base", all(table(p$base_seed[p$ua_group == "bg-G"], p$wanted_interval[p$ua_group == "bg-G"]) >= 1L))
ut("pilot rows: split = development, ua_half = pilot", all(p$split == "development") && all(p$ua_half == "pilot"))
cp <- kua_cross(d, b, "pilot", p); ch <- kua_cross(d, b, "heldout")
ut("cross tables: no miss on the full frame", !any(cp$miss == "yes") && !any(ch$miss == "yes"))
d2 <- d[!(d$ua_group == "stageC_old" & d$generator == "abm_alfak" & d$base_seed %in% b$base_seed[b$ua_half == "heldout"]), ]
ut("cross tables: a margin empty in a half is reported", any(kua_cross(d2, b, "heldout")$miss == "yes"))

set.seed(1); sh <- d[sample(nrow(d)), ]
ut("same tables from shuffled input", identical(kua_split_bases(sh), b) && identical(kua_pilot(sh, kua_split_bases(sh)), p))

# a depth fallback and an empty slot
g <- "bg-G"; base <- b$base_seed[b$group == g & b$ua_half == "pilot"][1L]
slot1 <- p[p$ua_group == g & p$base_seed == base, ][1L, ]
d3 <- d[!(d$ua_group == g & d$base_seed == base & d$design_id == sprintf("T2-i%d-d%d", slot1$wanted_interval, slot1$wanted_depth)), ]
q <- kua_pilot(d3, kua_split_bases(d3)); q1 <- q[q$ua_group == g & q$base_seed == base, ][1L, ]
ut("a depth fallback takes the next depth in rotation", q1$fallback == "depth+1" && q1$design_id == sprintf("T2-i%d-d%d", slot1$wanted_interval, slot1$wanted_depth %% 3L + 1L))
d4 <- d[!(d$ua_group == g & d$base_seed == base & grepl("^T2-i1-", d$design_id)), ]
q <- kua_pilot(d4, kua_split_bases(d4))
ut("an empty slot is recorded and the slot count stays 360", nrow(q) == 360L && any(q$fallback == "empty" & is.na(q$dataset_id)))
d5 <- d; d5$oracle_K0_unit_day[d5$ua_group == "pool3" & d5$group == "iso"] <- FALSE
q <- kua_pilot(d5, b)
ut("a data set without a K0 forecast is not drawn; pool3 falls back to the next group", !any(q$dataset_id %in% d5$dataset_id[!d5$oracle_K0_unit_day]) && any(grepl("group\\+", q$fallback)))

x <- d; x$split[3] <- "sealed"
ut("a sealed row is refused", ut_refused(kua_split_bases(x), "sealed"))
x <- d; x$dataset_id[1] <- "dsS"
ut("a development row that names a sealed id is refused", ut_refused(kua_pilot(x, b), "sealed id"))
x <- d; x$twin[which(x$ua_group == "stageC_old")[1]] <- "yes"
ut("a twin row is refused", ut_refused(kua_split_bases(x), "twin"))
x <- rbind(d, d[1, ])
ut("a data set twice is refused", ut_refused(kua_split_bases(x), "twice"))
ut("a stratum with a wrong number of bases is a defect", ut_refused(kua_split_bases(d[!(d$ua_group == "bg-G" & d$base_seed == base), ]), "holds"))

exp0 <- KUA_EXPECTED
good <- data.frame(item = names(exp0), expected = exp0, found = exp0, equal = "yes", stringsAsFactors = FALSE)
ut("counts: all equal passes, one unequal or one missing does not", kua_counts_ok(good) && !kua_counts_ok(within(good, equal[3] <- "no")) && !kua_counts_ok(good[-1, ]))
ut("level ratio: cell-weighted mean on the map over f0", isTRUE(all.equal(kua_level_ratio(data.frame(k = c("k1", "k2"), mean = c(0.2, 0.4)), c(k1 = 3, k2 = 1, k9 = 5), 0.25), 0.25 / 0.25)) && is.na(kua_level_ratio(data.frame(k = "k1", mean = 1), c(k1 = 1), "no start cell")))

# ---- end to end: inventory on the made-up study, then split on a written inventory ----
kn_split_guard_uninstall()
rs <- function(script, args) { o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = c("KN_EXTRA_ALLOWED=", "KN_SUPERSEDE=", "KN_OUT="))); list(out = o, st = if (is.null(attr(o, "status"))) 0L else attr(o, "status")) }
r <- rs("kn_ua_inventory.R", c("--out", "results_hpc/ua/x/inventory"))
inv <- file.path(study, "results_hpc/ua/x/inventory")
if (r$st != 1L || !file.exists(file.path(inv, "ua_inventory_manifest.tsv"))) cat(tail(r$out, 30), sep = "\n")
ut("a wrong count gives exit 1 and the tables are written", r$st == 1L && all(file.exists(file.path(inv, KUA$inventory_files))))
rd <- function(f) utils::read.delim(file.path(inv, f), colClasses = "character", quote = "")
ct <- rd("ua_inventory_counts.tsv"); got <- stats::setNames(as.integer(ct$found), ct$item)
ut("inventory counts on the made-up study (sealed row dropped)", got[["own_all"]] == 2L && got[["pool3"]] == 1L && got[["own_r1"]] == 1L && got[["stageC_old"]] == 1L && got[["main_sets"]] == 2L && got[["k0_forecast_any_day"]] == 2L && got[["series_datasets"]] == 0L)
ms <- kn_split_guard_start(file.path(inv, "ua_missing_rows.tsv"), tables_dir = file.path(study, "design", "tables"))
ut("the one missing record is listed, and no other", nrow(ms) == 1L && ms$dataset_id == "dsA" && ms$member == "N" && ms$arm == "default" && ms$reason == "no file")
ds <- kn_dev_rows(rd("ua_inventory_datasets.tsv"))
a <- ds[ds$dataset_id == "dsA", ]
ut("per data set: done, five runs, start share, class, truth, level ratio", a$oracle_K0_done == "TRUE" && a$oracle_K0_runs == "5" && a$default_N_done == "FALSE" && a$oracle_K0_start_share == "0.5" && a$class_true == "iii" && a$has_truth == "TRUE" && a$has_nodes == "TRUE" && isTRUE(all.equal(as.numeric(a$level_ratio), (6 * 0.2 + 4 * 0.4) / 10 / 0.25)))
ut("an r1 arm `both` fills both arm columns", ds$oracle_T_done[ds$dataset_id == "dsB"] == "TRUE" && ds$default_T_done[ds$dataset_id == "dsB"] == "TRUE")
fo <- rd("ua_fit_objects.tsv")
ut("fit objects: default fits opened with state$fit; the one U1 fit found and opened", sum(as.integer(fo$opened_with_state_fit[fo$form %in% c("default", "U0")])) == 5L && sum(as.integer(fo$records_found[fo$form == "U1"])) == 1L && sum(as.integer(fo$opened_with_state_fit[fo$form == "U1"])) == 1L)
ut("no score column anywhere in the inventory output", !any(vapply(KUA$inventory_files, function(f) any(grepl("secret_score", readLines(file.path(inv, f)))), NA)))
r2 <- rs("kn_ua_inventory.R", c("--out", "results_hpc/ua/x/inventory"))
ut("a second inventory run refuses to overwrite", r2$st == 1L && any(grepl("refused", r2$out)))

mk_inv <- function(dir, counts, data) {
  dir.create(dir, recursive = TRUE); ut_write(counts, file.path(dir, "ua_inventory_counts.tsv")); ut_write(data, file.path(dir, "ua_inventory_datasets.tsv"))
  ff <- c("ua_inventory_counts.tsv", "ua_inventory_datasets.tsv")
  ut_write(data.frame(role = "output", file = ff, sha256 = vapply(file.path(dir, ff), function(f) digest::digest(file = f, algo = "sha256"), "")), file.path(dir, "ua_inventory_manifest.tsv"))
}
kn_split_guard_uninstall()
mk_inv(file.path(study, "inv_good"), good, d); mk_inv(file.path(study, "inv_bad"), within(good, equal[1] <- "no"), d)
r <- rs("kn_ua_split.R", c("--inventory", "inv_bad", "--out", "split_bad"))
ut("the split refuses when a count is not equal", r$st == 1L && any(grepl("not all equal", r$out)) && !dir.exists(file.path(study, "split_bad")))
r <- rs("kn_ua_split.R", c("--inventory", "inv_good", "--out", "split1"))
if (r$st != 0L) cat(tail(r$out, 30), sep = "\n")
ut("split script end to end: exit 0, all files", r$st == 0L && all(file.exists(file.path(study, "split1", KUA$split_files))))
kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))
pp <- kn_split_guard_start(file.path(study, "split1", "ua_pilot_360.tsv"), tables_dir = file.path(study, "design", "tables"))
ut("the written pilot table equals the one drawn in memory", nrow(pp) == 360L && identical(pp$dataset_id, p$dataset_id))
kn_split_guard_uninstall()
r <- rs("kn_ua_split.R", c("--inventory", "inv_good", "--out", "split1"))
ut("a second split run refuses to overwrite", r$st == 1L && any(grepl("refused", r$out)))

unlink(work, recursive = TRUE)
cat(sprintf("test_ua_s0: %d passed, %d failed\n", ut_n$pass, ut_n$fail))
quit(status = if (ut_n$fail) 1L else 0L)
