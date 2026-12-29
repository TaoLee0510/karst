# Ver2 of R/tests/test_ua_s0.R (sha256 1f3ac60d1621c83a7e1ba4b014a06ed41a6038440afd64f5139ce0250f5350a7): tests of what changed in version 2 (deciding and information rows of the counts,
# ua_inventory_bases.tsv, the Ver2 inventory end to end, the Ver2 wrapper). The split is on hold: its tests stay in version 1. Usage: Rscript R/tests/test_ua_s0_Ver2.R TMPDIR
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
R <- normalizePath(file.path(dirname(this), ".."))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R")) source(file.path(R, f))
source(file.path(R, "tests", "kn_ua_test_lib_Ver2.R"))
tmp <- commandArgs(trailingOnly = TRUE)[1L]
stopifnot(!is.na(tmp), dir.exists(tmp))
work <- file.path(normalizePath(tmp), "ua_test_v2"); if (dir.exists(work)) stop("the test folder exists already")
dir.create(work)
study <- ut_study(file.path(work, "study"), R)
ut_guard(study)

# ---- counts ----
d <- ut_frame(); d$class_true <- "iii"
t <- kua_counts_table(d)
ut("bg-G bases expected 11 and deciding", t$expected[t$item == "bases_bg_G"] == 11L && t$decides[t$item == "bases_bg_G"] == "yes" && t$found[t$item == "bases_bg_G"] == 9L && t$equal[t$item == "bases_bg_G"] == "no")
info <- t[t$decides == "no", ]
ut("five information rows; bg-G beside 9, the others without an expected value", nrow(info) == 5L && info$expected[info$item == "info_bases_bg_G_k0_day"] == 9L && info$found[info$item == "info_bases_bg_G_k0_day"] == 9L && sum(is.na(info$expected)) == 4L && all(info$equal[is.na(info$expected)] == "-"))
d1 <- d; d1$oracle_K0_unit_day[d1$ua_group == "bg-G" & d1$base_seed == "3001"] <- FALSE
ut("an information row counts only bases with a K0 forecast", { x <- kua_counts_table(d1); x$found[x$item == "info_bases_bg_G_k0_day"] == 8L && x$equal[x$item == "info_bases_bg_G_k0_day"] == "no" })
good <- t; good$equal[good$decides == "yes"] <- "yes"; good$equal[good$decides == "no"] <- "no"
ut("information rows that differ do not decide", kua_counts_ok(good))
ut("one unequal or missing deciding row does not pass", !kua_counts_ok(within(good, equal[1] <- "no")) && !kua_counts_ok(good[-1, ]) && !kua_counts_ok(good[, setdiff(names(good), "decides")]))

# ---- bases table ----
ut("background rule", identical(kua_background(c("MD-G0p8-iso-x2", "MD-J3P4g-chr-x1p3", "G-w0p8", "MG-J3-P4-g", "CPL-J3P4g-str")), c("G", "MG", "G", "MG", NA)))
d2 <- d
d2$condition_id <- ifelse(d2$ua_group == "bg-G", "G-w0p8", ifelse(d2$ua_group == "bg-MG", "MG-J3-P4-g", ifelse(d2$ua_group == "pool3", "MD-G0p8-iso-x2", "CPL-J3P4g-str")))
d2$base_seed[d2$ua_group == "bg-G" & d2$base_seed == "3001"] <- "1001"           # a base seed shared by bg-G and pool3
d2$oracle_K0_unit_day[d2$ua_group == "pool3" & d2$base_seed == "1002" & grepl("^T2-i1-", d2$design_id)] <- FALSE
bt <- kua_bases_table(d2)
ut("one row per base seed and data group", nrow(bt) == 23L + 15L + 10L + 9L + 12L && !anyDuplicated(bt[, c("base_seed", "ua_group")]))
x <- bt[bt$base_seed == "1001", ]
ut("a shared base seed has two rows, each saying two data groups", nrow(x) == 2L && all(x$n_data_groups_of_base_seed == 2L) && setequal(x$ua_group, c("pool3", "bg-G")) && all(bt$n_data_groups_of_base_seed[bt$base_seed == "1003"] == 1L))
x <- bt[bt$base_seed == "1002", ]
ut("planned, eligible and eligible per interval", x$planned_datasets == 27L && x$eligible_datasets == 18L && x$eligible_i1 == 0L && x$eligible_i2 == 9L && x$eligible_i3 == 9L)
ut("background, rate, simulators", x$background == "G" && x$rate == "lit1" && x$simulators == "abm_karst" && all(is.na(bt$background[bt$ua_group %in% c("stageC_old", "stageC_new")])) && any(bt$simulators == "abm_alfak;abm_karst") && all(bt$background[bt$ua_group == "bg-MG"] == "MG"))
set.seed(1)
ut("same bases table from shuffled input", identical(kua_bases_table(d2[sample(nrow(d2)), ]), bt))

# ---- the Ver2 inventory end to end ----
kn_split_guard_uninstall()
rs <- function(script, args) { o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = c("KN_EXTRA_ALLOWED=", "KN_SUPERSEDE=", "KN_OUT="))); list(out = o, st = if (is.null(attr(o, "status"))) 0L else attr(o, "status")) }
r <- rs("kn_ua_inventory_Ver2.R", c("--out", "results_hpc/ua/x/inventory"))
inv <- file.path(study, "results_hpc/ua/x/inventory")
if (r$st != 1L || !file.exists(file.path(inv, "ua_inventory_manifest.tsv"))) cat(tail(r$out, 30), sep = "\n")
ut("Ver2 inventory: a wrong deciding count gives exit 1; all files written", r$st == 1L && all(file.exists(file.path(inv, KUA$inventory_files))) && "ua_inventory_bases.tsv" %in% KUA$inventory_files)
rd <- function(f) utils::read.delim(file.path(inv, f), colClasses = "character", quote = "")
ct <- rd("ua_inventory_counts.tsv")
ut("written counts hold the decides column and the information rows", all(c("item", "expected", "found", "equal", "decides") %in% names(ct)) && sum(ct$decides == "no") == 5L)
bb <- rd("ua_inventory_bases.tsv")
ut("written bases table: made-up base seed in pool3, bg-G is r1 only (not a row)", setequal(bb$ua_group, c("pool3", "stageC_old")) && bb$background[bb$ua_group == "pool3"] == "G" && all(bb$n_data_groups_of_base_seed == "2") && bb$eligible_i1[bb$ua_group == "pool3"] == "1")
man <- rd("ua_inventory_manifest.tsv")
ut("the manifest lists the bases table with its sha256", identical(man$sha256[man$file == "ua_inventory_bases.tsv"], digest::digest(file = file.path(inv, "ua_inventory_bases.tsv"), algo = "sha256")))
ut("the O-L1d item stays not determined", grepl("not read", rd("ua_inventory_ol1d.tsv")$state))
ut("a second run refuses to overwrite", any(grepl("refused", rs("kn_ua_inventory_Ver2.R", c("--out", "results_hpc/ua/x/inventory"))$out)))

# ---- the Ver2 wrapper (nothing is submitted: the split is refused before any Slurm call) ----
top <- dirname(R)
job <- file.path(top, "hpc", "ua_s0_job_Ver2.sh")
sh <- function(cmd) suppressWarnings(system2("bash", c("-c", shQuote(cmd)), stdout = TRUE, stderr = TRUE))
st_of <- function(o) if (is.null(attr(o, "status"))) 0L else attr(o, "status")
eq <- function(tab) { f <- tempfile(tmpdir = work); ut_write(tab, f); st_of(sh(sprintf("eval \"$(sed -n '/^counts_equal() {/,/^}/p' %s)\"; counts_equal %s", shQuote(job), shQuote(f)))) }
ut("counts_equal reads the deciding rows only", eq(good) == 0L && eq(within(good, equal[1] <- "no")) != 0L && eq(good[good$decides == "no", ]) != 0L && eq(good[, setdiff(names(good), "decides")]) != 0L)
o <- sh(sprintf("KN_DIR=%s bash %s --submit split", shQuote(top), shQuote(job)))
ut("the split is refused: on hold", st_of(o) == 1L && any(grepl("on hold", o)))

unlink(work, recursive = TRUE)
cat(sprintf("test_ua_s0_Ver2: %d passed, %d failed\n", ut_n$pass, ut_n$fail))
quit(status = if (ut_n$fail) 1L else 0L)
