# test_kn_l1e_toy_supp.R -- tests of R/kn_l1e_toy_supp.R (design/D1e_FORM_supp.md section 4, items 1 to 6).
#   Rscript R/tests/test_kn_l1e_toy_supp.R [--study=DIR]
# Dry runs go to a temporary study folder only. Nothing under results_local/l1e_toy/ is touched (checked by sha256).
# Synthetic numbers only. Exit status 1 on any failure.
args <- commandArgs(TRUE)
a_study <- sub("^--study=", "", grep("^--study=", args, value = TRUE))
study <- if (length(a_study)) a_study else getwd()
t_start <- proc.time()[1]
n_pass <- 0L; n_fail <- 0L
check <- function(cond, msg) { ok <- isTRUE(cond); if (ok) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", msg, "\n") }; invisible(ok) }
sha <- function(p) digest::digest(file = p, algo = "sha256")
V1_SHA <- "1a361cb79d2e5b552639f6c8a01113aa82ae60389d8970cd96fcb90ad10c3c98"
v1path <- file.path(study, "R", "kn_l1e_toy.R")
run_outputs <- file.path(study, "log", "OL1e_20261217", "toy_run", "outputs.sha256")
listed <- read.table(run_outputs, stringsAsFactors = FALSE, col.names = c("sha", "path"))
sha_listed <- function() vapply(listed$path, function(p) { f <- file.path(study, p); if (file.exists(f)) sha(f) else "MISSING" }, "")
before_listed <- sha_listed()
before_v1 <- sha(v1path)
real_supp_dir_before <- if (dir.exists(file.path(study, "results_local", "l1e_toy_supp"))) list.files(file.path(study, "results_local", "l1e_toy_supp")) else NULL

## fresh v1 (no supplement), kept apart from the global environment
suppressPackageStartupMessages({ library(digest); library(statmod) })
fresh <- new.env(parent = globalenv()); sys.source(v1path, envir = fresh)
fresh_consts <- ls(fresh, pattern = "^L1E_")
## the supplement, sourced into the global environment (v1 is sourced there by it)
L1E_SUPP_R_DIR <- file.path(study, "R")
source(file.path(study, "R", "kn_l1e_toy_supp.R"))
tmp <- tempfile("l1e_supp_test_"); dir.create(tmp)

## ---- 1. v1 untouched; overrides only the named objects ------------------------------------------------------
check(identical(before_v1, V1_SHA) && identical(sha(v1path), V1_SHA), "R/kn_l1e_toy.R has sha256 1a361cb7... before and after sourcing the supplement")
fns <- ls(fresh, pattern = "^\\.?l1e_")
fns <- fns[vapply(fns, function(f) is.function(get(f, fresh)), TRUE)]
same_fn <- vapply(fns, function(f) identical(deparse(get(f, globalenv())), deparse(get(f, fresh))), TRUE)
check(all(same_fn[names(same_fn) != "l1e_design_list"]) && !same_fn[["l1e_design_list"]], sprintf("%d v1 functions identical by deparse in the supplement's environment; only l1e_design_list differs", length(fns)))
over <- c("L1E_ID", "L1E_NS", "L1E_CPU_STOP")
for (nm in setdiff(fresh_consts, over)) { g1 <- get(nm, globalenv()); g2 <- get(nm, fresh)
  check(if (is.function(g1)) identical(deparse(g1), deparse(g2)) else identical(g1, g2), sprintf("constant %s not overridden", nm)) }
check(identical(L1E_ID, "L1E_TOY_SUPP_v1") && identical(L1E_NS, c(10L, 20L)) && L1E_CPU_STOP == 840 && identical(fresh$L1E_ID, "L1E_TOY_v1") && fresh$L1E_CPU_STOP == 6600, "the three constants overridden, v1's values untouched in the fresh copy")
check(identical(l1e_design_list(), list(c(0.01, 10L), c(0.01, 20L))), "design list: sigma0 = 0.01 at n = 10 and 20")
check(all(c(L1E_STEP_A) == c(0.1231, 0.3579)) && identical(L1E_FORMS, fresh$L1E_FORMS) && L1E_REP_MAX(0.01, 10L) == 100L && L1E_MIN_REPS(10L) == 50L && L1E_MIN_REPS(20L) == 50L, "sizes, forms, 100 replicates and 50 required are v1's")
# same values from the same v1 functions with and without the supplement
set.seed(5); n <- 60; lam <- exp(runif(n, log(3), log(1e5))); x <- rnorm(n, 0, sqrt(0.01^2 + 1 / lam)); x[1:2] <- c(0.4, -0.2)
for (fm in c("G", "Hk2", "Ha10", "T6", "C1")) {
  a1 <- l1e_fit(l1e_spec(fm), x, lam); a2 <- fresh$l1e_fit(fresh$l1e_spec(fm), x, lam)
  check(identical(a1[c("eta", "code", "iter", "L", "e_hat")], a2[c("eta", "code", "iter", "L", "e_hat")]), sprintf("l1e_fit(%s) identical with and without the supplement", fm))
}
check(identical(l1e_modes(l1e_spec("T6"), x, lam, log(0.01), TRUE), fresh$l1e_modes(fresh$l1e_spec("T6"), x, lam, log(0.01), TRUE)), "l1e_modes identical")
check(identical(l1e_counts(c(0.3, 0.7), 10L), fresh$l1e_counts(c(0.3, 0.7), 10L)) && identical(l1e_cells(fresh$l1e_fallback_info()), fresh$l1e_cells(fresh$l1e_fallback_info())), "counts and cells identical")
info0 <- l1e_fallback_info()
dg <- l1e_make_dataset(info0, 0.01, 10L, 1L, "x2", "major", 1L)
fresh$L1E_ID <- "L1E_TOY_SUPP_v1"
df_ <- fresh$l1e_make_dataset(fresh$l1e_fallback_info(), 0.01, 10L, 1L, "x2", "major", 1L)
check(identical(dg$x, df_$x) && identical(dg$lam, df_$lam), "with the id set to the supplement's, the v1 generator gives the same data (only the key differs)")
fresh$L1E_ID <- "L1E_TOY_v1"
dv <- fresh$l1e_make_dataset(fresh$l1e_fallback_info(), 0.01, 10L, 1L, "x2", "major", 1L)
check(!identical(dg$x, dv$x) && !identical(dg$e, dv$e), "supplement data differ from v1 data for the same cell")

## ---- 2. seed keys ------------------------------------------------------------------------------------------------
cellsA <- l1e_cells(info0)
keys_s <- character(0); keys_v <- character(0)
for (n in c(10L, 20L)) for (r in 1:3) for (st in c("design", "core", "noise", "starts")) for (i in seq_len(nrow(cellsA))) {
  args_ <- list(st, 0.01, n, cellsA$k[i], cellsA$size[i], cellsA$cls[i], r)
  keys_s <- c(keys_s, do.call(l1e_key, args_)); keys_v <- c(keys_v, do.call(fresh$l1e_key, args_))
}
check(all(startsWith(keys_s, "L1E_TOY_SUPP_v1|")) && !any(startsWith(keys_s, "L1E_TOY_v1")) && length(intersect(keys_s, keys_v)) == 0L, "all supplement keys start with L1E_TOY_SUPP_v1 and none is a v1 key")
check(identical(l1e_key("design", 0.01, 10L, 1L, "x2", "major", 3L), "L1E_TOY_SUPP_v1|design|s0=0.01|n=10|k=1|size=x2|class=major|rep=3") &&
        startsWith(l1e_key("core", 0.01, 20L, 0L, "none", "none", 1L, TRUE), "L1E_TOY_SUPP_v1_pilot|core|"), "key format; pilot keys start with L1E_TOY_SUPP_v1_pilot")
check(!grepl("/", keys_s[1], fixed = TRUE) && l1e_seed_of(keys_s[1]) != l1e_seed_of(keys_v[1]), "no path in a key; seeds differ from v1's")

## ---- 3. class sizes and cells ----------------------------------------------------------------------------------------
real <- read.delim(file.path(study, "results_local", "l1e_toy", "input", "information_classes.tsv"), stringsAsFactors = FALSE)[, c("state_class", "info_class", "share")]
check(identical(l1e_counts(real$share, 10L), c(1L, 2L, 3L, 3L, 1L)) && identical(l1e_counts(real$share, 20L), c(2L, 4L, 7L, 6L, 1L)), "class sizes of the row-503 table: 1,2,3,3,1 at n = 10 and 2,4,7,6,1 at n = 20")
sh <- c(0.0884, 0.2016, 0.3218, 0.3217, 0.0665)
syn <- data.frame(state_class = real$state_class, info_class = real$info_class, share = sh, stringsAsFactors = FALSE)
qb <- c(60, 100, 500, 25, 60)
for (j in 1:5) syn[j, paste0("lambda_q", c("05", "25", "50", "75", "95"))] <- qb[j] * c(1, 2.5, 6, 20, 150)
tf <- file.path(tmp, "syn_table.tsv"); write.table(syn, tf, sep = "\t", quote = FALSE, row.names = FALSE)
infoS <- l1e_read_info(tf)
check(identical(infoS$label, c("major/2-4", "major/5-19", "20+", "non_major/2-4", "non_major/5-19")), "labels of the five classes")
kept <- function(n) { cl <- l1e_cells(infoS); cl[!mapply(function(k, c_) l1e_cell_skipped(infoS, n, k, c_), cl$k, cl$cls), ] }
k10 <- kept(10L); k20 <- kept(20L)
check(nrow(l1e_cells(infoS)) == 31L && nrow(k10) == 17L && nrow(k20) == 23L, "31 cells per n; 17 kept at n = 10 and 23 at n = 20 (14 and 8 skipped)")
sp <- function(k_, n) { z <- l1e_cells(infoS); z <- z[z$k == k_, ]; unique(z$cls[mapply(function(k, c_) l1e_cell_skipped(infoS, n, k, c_), z$k, z$cls)]) }
check(identical(sp(2L, 10L), c("major/2-4", "non_major/5-19")) && length(sp(1L, 10L)) == 0L && length(sp(5L, 10L)) == 5L, "n = 10: k = 2 skipped in major/2-4 and non_major/5-19; k = 5 in all five")
check(identical(sp(2L, 20L), "non_major/5-19") && identical(sp(5L, 20L), c("major/2-4", "major/5-19", "non_major/5-19")) && length(sp(1L, 20L)) == 0L, "n = 20: k = 2 skipped in non_major/5-19; k = 5 in major/2-4, major/5-19, non_major/5-19")
check(identical(sort(unique(k10$cls[k10$k == 2])), sort(c("major/5-19", "20+", "non_major/2-4"))) && identical(sort(unique(k20$cls[k20$k == 5])), sort(c("20+", "non_major/2-4"))), "kept classes at k = 2 (n = 10) and k = 5 (n = 20)")
lsz <- function(n) { z <- kept(n); z <- z[z$k > 0, ]; as.integer(tapply(z$k, factor(z$cls, infoS$label), sum) * 100) }
check(identical(lsz(10L), c(200L, 600L, 600L, 600L, 200L)) && identical(lsz(20L), c(600L, 600L, 1600L, 1600L, 200L)),
      "large states over 100 replicates per class: 200,600,600,600,200 (n = 10) and 600,600,1600,1600,200 (n = 20)")

## ---- 4. dry run in a temporary study folder ----------------------------------------------------------------------------
tst <- file.path(tmp, "study")
for (d in c("design", "R/tests", "results_local/l1e_toy/input", "log")) dir.create(file.path(tst, d), recursive = TRUE)
cp <- function(rel) invisible(file.copy(file.path(study, rel), file.path(tst, rel)))
for (rel in c("design/D1e_FORM_supp.md", "design/D1e_FORM.md", "design/D1e_FORM_r3.md", "R/kn_l1e_toy.R", "R/kn_l1e_toy_supp.R",
              "R/tests/test_kn_l1e_toy_supp.R", "R/tests/test_l1e_h_density.R", "results_local/l1e_toy/protocol_hash.txt")) cp(rel)
invisible(file.copy(tf, file.path(tst, "results_local", "l1e_toy", "input", "information_classes.tsv")))
sd_ <- file.path(tst, "results_local", "l1e_toy_supp")
fails <- function(...) inherits(try(capture.output(l1e_supp_main(c(...))), silent = TRUE), "try-error")
msg <- function(...) conditionMessage(attr(try(capture.output(l1e_supp_main(c(...))), silent = TRUE), "condition"))
st_arg <- paste0("--study=", tst)
# the information table must have the sha of row 503: the synthetic one does not
check(fails("--part", "1", st_arg) && grepl("information table sha256 differs", msg("--part", "1", st_arg)) && !dir.exists(sd_), "another information table: nothing runs")
L1E_SUPP_INFO_SHA_real <- L1E_SUPP_INFO_SHA
L1E_SUPP_INFO_SHA <- sha(file.path(tst, "results_local", "l1e_toy", "input", "information_classes.tsv"))   # test table stands in for row 503's
check(fails("--part", "1", st_arg) && grepl("protocol_hash.txt does not exist", msg("--part", "1", st_arg)) && !dir.exists(sd_), "--part refuses without the hash file and creates nothing")
check(fails("--pilot", st_arg) && grepl("protocol_hash.txt does not exist", msg("--pilot", st_arg)), "--pilot refuses before --hash")
outv1_before <- vapply(list.files(file.path(tst, "results_local", "l1e_toy"), recursive = TRUE, full.names = TRUE), sha, "")
invisible(capture.output(l1e_supp_main(c("--hash", st_arg))))
hv <- l1e_supp_read_hash(sd_)
check(identical(names(hv), c("protocol_id", names(L1E_SUPP_FILES), "info_table", "ledger_row")) && hv[["protocol_id"]] == "L1E_TOY_SUPP_v1" && hv[["ledger_row"]] == "516" &&
        hv[["code_toy_sha256"]] == V1_SHA && hv[["spec_sha256"]] == sha(file.path(study, "design", "D1e_FORM_supp.md")) && hv[["code_supp_sha256"]] == sha(file.path(study, "R", "kn_l1e_toy_supp.R")),
      "--hash writes the eleven fields of section 1 with the files' sha256")
check(fails("--part", "1", st_arg) && grepl("no pilot run", msg("--part", "1", st_arg)), "--part refuses without the pilot projection")
L1E_CPU_STOP <- 3
t_pilot <- system.time(invisible(capture.output(l1e_supp_main(c("--pilot", st_arg)))))[["user.self"]]
pl <- read.delim(file.path(sd_, "toy_cpu_pilot.tsv"), stringsAsFactors = FALSE)
check(all(pl$rep == 1L) && all(pl$sigma0 == 0.01) && setequal(unique(pl$n), c(10L, 20L)), "pilot: one replicate index, sigma0 = 0.01, n = 10 and 20")
tab <- table(pl$n, pl$status)
check(tab["10", "done"] == 17L && tab["10", "skipped"] == 14L && tab["20", "done"] == 23L && tab["20", "skipped"] == 8L, "pilot ledger: 17 done and 14 skipped at n = 10; 23 and 8 at n = 20")
pj <- read.delim(file.path(sd_, "toy_pilot_projection.tsv"))
check(nrow(pj) == 2L && all(pj$required == 50L) && !any(pj$ok), "projection with a 3 s stop is not ok (fewer than 50)")
check(fails("--part", "1", st_arg) && grepl("fewer complete replicate indices", msg("--part", "1", st_arg)), "--part refuses with a projection that is not ok")
check(!file.exists(file.path(sd_, "toy_datasets_part1.tsv")) && !file.exists(file.path(sd_, "toy_datasets_pilot.tsv")), "the pilot writes no data tables")
write.table(transform(pj, ok = TRUE), file.path(sd_, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
invisible(capture.output(l1e_supp_main(c("--part", "1", st_arg)))); invisible(capture.output(l1e_supp_main(c("--part", "2", st_arg))))
d1 <- read.delim(file.path(sd_, "toy_datasets_part1.tsv"), check.names = FALSE); d2 <- read.delim(file.path(sd_, "toy_datasets_part2.tsv"), check.names = FALSE)
check(all(d1$rep == 1L) && all(d2$rep == 2L) && all(d1$sigma0 == 0.01) && nrow(d1) == 10L * (17L + 23L), "part 1 and part 2 each ran one replicate index (stop at 3 s): 40 data sets x 10 forms")
check(identical(unname(sort(unique(d1$n))), c(10L, 20L)) && !any(d1$n %in% c(50L, 200L, 1000L)), "no v1 design point is run")
invisible(capture.output(l1e_supp_main(c("--summarise", st_arg))))
tabs <- c("toy_rule.tsv", "toy_rule_n10.tsv", "toy_rule_n20.tsv")
check(all(file.exists(file.path(sd_, c("toy_summary.tsv", tabs)))), "--summarise writes toy_summary.tsv and the three rule tables")
vl <- vapply(tabs, function(f) { z <- read.delim(file.path(sd_, f), stringsAsFactors = FALSE); tail(z$verdict, 1) }, "")
check(all(startsWith(vl, "SUPPLEMENTARY (L1E_TOY_SUPP_v1; the verdict of L1E_TOY_v1 is unchanged): ")) && all(grepl("supplement incomplete", vl)) && all(grepl("no supplementary outcome is stated", vl)),
      "every verdict line carries the prefix; two replicate indices < 50: incomplete in all three tables")
S <- read.delim(file.path(sd_, "toy_summary.tsv"), stringsAsFactors = FALSE)
check(setequal(unique(S$n), c(10L, 20L)) && all(S$sigma0 == 0.01) && all(S$R_star == 2L) && !any(S$complete), "summary: n = 10 and 20 only, sigma0 = 0.01, R* = 2, incomplete")
rl <- read.delim(file.path(sd_, "toy_rule_n10.tsv"), stringsAsFactors = FALSE)
check(all(is.na(rl$s05_qualifies[rl$form != "VERDICT"])), "the column for sigma0 = 0.05 is empty")
# a changed code file or table stops --part, nothing else written
cat("# x\n", file = file.path(tst, "R", "kn_l1e_toy_supp.R"), append = TRUE)
check(fails("--part", "1", st_arg) && grepl("code_supp_sha256", msg("--part", "1", st_arg)), "--part refuses when the supplement code differs from the recorded hash")
check(identical(outv1_before, vapply(list.files(file.path(tst, "results_local", "l1e_toy"), recursive = TRUE, full.names = TRUE), sha, "")), "the (temporary) results_local/l1e_toy folder is unchanged by hash, pilot, part and summarise")
outside <- setdiff(list.files(tst, recursive = TRUE), c(list.files(sd_, recursive = TRUE, full.names = FALSE) |> (\(z) file.path("results_local", "l1e_toy_supp", z))(),
                                                       "design/D1e_FORM_supp.md", "design/D1e_FORM.md", "design/D1e_FORM_r3.md", "R/kn_l1e_toy.R", "R/kn_l1e_toy_supp.R", "R/tests/test_kn_l1e_toy_supp.R",
                                                       "R/tests/test_l1e_h_density.R", "results_local/l1e_toy/protocol_hash.txt", "results_local/l1e_toy/input/information_classes.tsv"))
check(length(outside) == 0L, "nothing was written outside results_local/l1e_toy_supp/ in the temporary study")
L1E_CPU_STOP <- 840; L1E_SUPP_INFO_SHA <- L1E_SUPP_INFO_SHA_real

## ---- 5. the v1 run's files are untouched ------------------------------------------------------------------------------
check(identical(before_listed, sha_listed()) && !any(before_listed == "MISSING"), sprintf("the %d files of toy_run/outputs.sha256 have the same sha256 before and after", nrow(listed)))
check(identical(unname(before_listed[listed$path == "results_local/l1e_toy/protocol_hash.txt"]), "a800e2c0780319df2f4d6b3d1e068a6f59225bc615b3d3c737c85cb8d3ce13b8"), "v1 protocol hash a800e2c0... as recorded")
rsd <- file.path(study, "results_local", "l1e_toy_supp")
check(identical(real_supp_dir_before, if (dir.exists(rsd)) list.files(rsd) else NULL), "the real results_local/l1e_toy_supp/ folder is not touched by the tests")

## ---- 6. rule tables: prefix and per-n reading --------------------------------------------------------------------------
cls <- c("major/2-4", "major/5-19", "20+", "non_major/2-4", "non_major/5-19")
mkS <- function(form, d10 = 0, d20 = 0, rp = c(1, 1), r0 = c(1, 1), mc = 0.001, ns = c(10L, 20L), cl = "20+", complete = TRUE) {
  est <- if (form %in% L1E_NONLC) "best40" else "default"; out <- list()
  for (i in seq_along(ns)) {
    for (c_ in cls) { v <- if (c_ == cl) c(d10, d20)[i] else 0
      out[[length(out) + 1L]] <- data.frame(sigma0 = 0.01, n = ns[i], R_star = 100L, complete = complete, form = form, est = est, measure = "slope", group = c_, value = 0.5, contrast_type = "diff", contrast = v, mcse = mc) }
    out[[length(out) + 1L]] <- data.frame(sigma0 = 0.01, n = ns[i], R_star = 100L, complete = complete, form = form, est = est, measure = "rmse_pooled", group = "all", value = 1, contrast_type = "ratio", contrast = rp[i], mcse = mc)
    out[[length(out) + 1L]] <- data.frame(sigma0 = 0.01, n = ns[i], R_star = 100L, complete = complete, form = form, est = est, measure = "rmse_k0", group = "all", value = 1, contrast_type = "ratio", contrast = r0[i], mcse = mc)
  }
  do.call(rbind, out)
}
S2 <- rbind(mkS("Hk2", d10 = 0.2, d20 = 0.01), mkS("T6", d10 = 0.05, d20 = 0.3))
r10 <- l1e_rule(S2, ns = 10L); r20 <- l1e_rule(S2, ns = 20L); rb <- l1e_rule(S2)
rw <- function(r, f) r$table[r$table$form == f, ]
check(rw(r10, "Hk2")$qualifies && !rw(r20, "Hk2")$qualifies && !rw(rb, "Hk2")$qualifies && grepl("^form Hk2 goes on", r10$verdict), "ns = 10: Hk2 qualifies from the n = 10 rows alone; at n = 20 and over both n it does not")
check(!rw(r10, "T6")$qualifies && rw(r20, "T6")$qualifies && grepl("^no log-concave form qualifies and T or C1 does", r20$verdict), "ns = 20 uses the n = 20 rows only (T6 qualifies there)")
check(abs(rw(r10, "Hk2")$gain - 0.2) < 1e-12 && abs(rw(rb, "Hk2")$gain - 0.01) < 1e-12, "gain = smallest over the n used")
S3 <- rbind(mkS("Hk2", d10 = 0.2, d20 = 0.2), mkS("Hk1", d10 = 0, d20 = 0), mkS("Hk3", d10 = 0, d20 = 0))
for (nn in list(NULL, 10L, 20L)) {
  ru <- if (is.null(nn)) l1e_rule(S3) else l1e_rule(S3, ns = nn)
  tb <- l1e_supp_rule_table(ru, l1e_supp_verdict(ru, S3))
  check(startsWith(tail(tb$verdict, 1), L1E_SUPP_PREFIX) && tail(tb$form, 1) == "VERDICT" && grepl("goes on", tail(tb$verdict, 1)), sprintf("rule table (ns = %s): verdict line with the prefix", if (is.null(nn)) "both" else nn))
}
S4 <- rbind(mkS("Hk2", d10 = 0.2, d20 = 0.2), mkS("Hk1", complete = FALSE))
S4$complete[S4$n == 20L] <- FALSE
for (nn in list(NULL, 10L, 20L)) {
  ru <- if (is.null(nn)) l1e_rule(S4) else l1e_rule(S4, ns = nn)
  v <- l1e_supp_verdict(ru, S4)
  check(grepl("^supplement incomplete .*n = 20.*no supplementary outcome is stated$", v) && !grepl("goes on", v), sprintf("incomplete at n = 20 replaces the verdict of every table (ns = %s)", if (is.null(nn)) "both" else nn))
}
check(identical(l1e_incomplete_points(mkS("Hk2")[0, c("sigma0", "n", "R_star", "complete")]), c("sigma0 = 0.01, n = 10", "sigma0 = 0.01, n = 20")), "a design point without rows is incomplete")
check(identical(sha(v1path), V1_SHA), "R/kn_l1e_toy.R still has sha256 1a361cb7... at the end")

cat(sprintf("test_kn_l1e_toy_supp: %d passed, %d failed, CPU %.1f s\n", n_pass, n_fail, proc.time()[1] - t_start))
unlink(tmp, recursive = TRUE)
if (n_fail > 0L) quit(status = 1)
