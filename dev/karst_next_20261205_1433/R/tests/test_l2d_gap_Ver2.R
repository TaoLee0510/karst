# test_l2d_gap_Ver2.R -- Ver2 of R/tests/test_l2d_gap.R (which stays). Differs: it tests the Ver2 files and R/kn_l2d_gap_check_lib.R; it holds the independent computation of the audit (own arithmetic),
# a K map in another row order than T's, readings that must filter, the sign of each comparison, own-landscape truth validity through the cells file, planted wrong records (M1), the borders of the
# 5% rule (S1), the code-list and plan hashes (S5), the queue check of the submit wrapper with stand-in Slurm commands (S4), the pilot check's absent rows (R4) and the script-level runs of the unit
# step, the state and pilot check and the scorer. The script-level runs use a small copy of the study made under the test folder, with its own code list.
#   Rscript R/tests/test_l2d_gap_Ver2.R      (writes only below results_local/l2d_gap/test_tmp_<pid>)
# Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
ka4u_code_files <- function(mode = "units") character(0)   # as R/kn_l2d_gap_score_Ver2.R: the score lib renames this function of Amendment 4's units script
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_e2_forecast.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R",
            "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "kn_l2d_gap_check_lib.R", "kn_l2d_gap_score_lib_Ver2.R")) source(file.path(KN_STUDY, "R", f))
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())                  # the split guard again, by name (idempotent): the last setup step

tmp_rel <- file.path("results_local", "l2d_gap", paste0("test_tmp_", Sys.getpid()))
tmp <- file.path(KN_STUDY, tmp_rel)
dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
stops <- function(expr, pattern) { e <- tryCatch({ expr; NULL }, error = function(e) e); !is.null(e) && grepl(pattern, conditionMessage(e)) }

hz <- as.character(KR2$horizons)
# the stand-in engine: the same outcomes as kn_e2_engine for an empty map or start, a fixed function of map and start otherwise
stub <- function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  h <- as.character(horizons)
  out <- function(x0, ss, engine, reps, q, st) list(map = map, x0 = x0, start_share = ss, engine = engine, replicates = reps, q = q, status = stats::setNames(st, h), extra = extra)
  if (is.null(map) || !nrow(map)) return(out(NULL, NA_real_, NULL, NULL, NULL, rep("map empty or not finite", length(h))))
  x0 <- kn_e2_on(parent, as.character(map$k)); ss <- sum(x0) / sum(parent)
  if (sum(x0) <= 0) return(out(NULL, ss, NULL, NULL, NULL, rep("no start cell on the map", length(h))))
  x0 <- x0 / sum(x0)
  q <- stats::setNames(lapply(horizons, function(d) { v <- stats::setNames(x0 * exp(d * map$mean / 100), map$k); v / sum(v) }), h)
  out(x0, ss, list(name = "stand-in", beta = beta, seeds = seeds, keys = seed_keys), list(q), q, rep("ok", length(h)))
}

ds <- "gaptest_ds1"
keys <- kn_run2_fc_seed_keys(ds); seeds <- kn_run2_seed(keys)
beta <- 5e-5
parent <- c(a = 10, b = 30, d = 60)
mapf <- function(k, mean) data.frame(k = k, mean = mean, stringsAsFactors = FALSE)
rec_of <- function(map, p = parent) {
  r <- stub(map, p, beta, KR2$horizons, seeds, keys)
  c(r, list(beta_fit = 1e-5, beta_forecast = beta, fit_ids = "fit", seeds = seeds, dataset_id = ds))
}
K <- rec_of(mapf(c("a", "b", "c"), c(0.1, 0.2, 0.3)))
T <- rec_of(mapf(c("a", "b", "d", "e"), c(0.4, 0.1, 0.5, 0.2)))
N <- rec_of(mapf(c("a", "b", "d", "e"), rep(0.25, 4)))
run <- function(member, p = parent, k = K, t = T, n = N, own = beta, engine = stub) {
  if (member == "Kfill") kl2g_run_member(member, p, k, beta_own = own, horizons = KR2$horizons, seeds = seeds, seed_keys = keys, engine = engine, label = ds) else
    kl2g_run_member(member, p, k, t, n, own, KR2$horizons, seeds, keys, engine = engine, label = ds)
}

cat("## members\n")
r <- lapply(stats::setNames(KL2G$members, KL2G$members), run)
check("Tstart: T's map whole", identical(r$Tstart$map, T$map))
check("Tmap, Nmap: rows of T's and N's map on K's map, order kept", identical(r$Tmap$map$k, c("a", "b")) && identical(r$Tmap$map$mean, c(0.4, 0.1)) && identical(r$Nmap$map$mean, c(0.25, 0.25)))
check("Tstart start = parent on K's map", identical(unname(r$Tstart$x0), c(0.25, 0.75, 0, 0)))
check("start_share of the restricted members is the share of the whole parent", all(vapply(r[c("Tstart", "Tmap", "Nmap")], function(z) isTRUE(all.equal(z$start_share, 0.4)), TRUE)))
check("Kfill map: K's map whole, then the parent's off karyotypes", identical(r$Kfill$map$k, c("a", "b", "c", "d")) && identical(r$Kfill$map$mean[1:3], K$map$mean))
check("Kfill fill value weighted by cells", isTRUE(all.equal(r$Kfill$map$mean[4], (10 * 0.1 + 30 * 0.2) / 40)) && isTRUE(all.equal(r$Kfill$extra$fill, 0.175)))
check("Kfill start = whole parent", isTRUE(all.equal(unname(r$Kfill$x0), c(0.1, 0.3, 0, 0.6))) && identical(r$Kfill$start_share, 1))
check("diagnostics: K karyotypes off T, parent off K", identical(r$Tstart$extra$n_k_not_in_t, 1L) && identical(r$Tstart$extra$n_parent_off_k, 1L) && isTRUE(all.equal(r$Tstart$extra$share_parent_off_k, 0.6)))
check("Kfill does not know T (n_k_not_in_t NA)", is.na(r$Kfill$extra$n_k_not_in_t))

cat("## a K map in another row order than T's\n")
Krev <- rec_of(mapf(c("e", "d", "b", "a"), c(0.1, 0.2, 0.3, 0.4)))
rr <- lapply(stats::setNames(c("Tmap", "Nmap"), c("Tmap", "Nmap")), function(m) run(m, k = Krev))
check("Tmap keeps T's row order, not K's", identical(rr$Tmap$map$k, T$map$k) && identical(rr$Tmap$map$mean, T$map$mean))
check("Nmap keeps N's row order, not K's", identical(rr$Nmap$map$k, N$map$k) && identical(rr$Nmap$map$mean, N$map$mean))
check("restrict keeps the order of the map that is restricted", identical(kl2g_restrict(mapf(c("c", "a", "b"), 1:3), c("b", "c"))$k, c("c", "b")))

cat("## test 1 (small): a K map that holds everything\n")
Kall <- rec_of(T$map)
same <- function(x, y) identical(x$map, y$map) && identical(x$x0, y$x0) && identical(x$replicates, y$replicates) && identical(x$q, y$q) && identical(x$status, y$status)
check("Tstart = T", same(run("Tstart", k = Kall), T))
check("Tmap = T", same(run("Tmap", k = Kall), T))
check("Nmap = N", same(run("Nmap", k = Kall), N))
check("Kfill = K when every parent karyotype is on K's map", same(run("Kfill", k = Kall), Kall))

cat("## test 2: borders\n")
outcome <- function(x, text) identical(names(x$status), hz) && all(grepl(text, x$status, fixed = TRUE))
K1 <- rec_of(mapf("a", 0.1))
r1 <- lapply(stats::setNames(KL2G$members, KL2G$members), function(m) run(m, k = K1))
check("K map with one parent karyotype: all members run", all(vapply(r1, function(z) all(z$status == "ok"), TRUE)) && nrow(r1$Tmap$map) == 1L && identical(r1$Kfill$map$k, c("a", "b", "d")))
check("K map with one parent karyotype: fill = its value", identical(r1$Kfill$map$mean, rep(0.1, 3)))
Kp <- rec_of(mapf(c("a", "b", "d"), c(0.1, 0.2, 0.3)))
check("a map without a neighbour (parent only) runs, Kfill = K", same(run("Kfill", k = Kp), Kp))
Keq <- rec_of(mapf(c("a", "b", "c"), c(0.2, 0.2, 0.2)))
x <- run("Kfill", k = Keq)
check("equal K values (ties): the fill equals them", identical(x$map$mean, rep(0.2, 4)))
tie <- run("Kfill", p = c(z = 5, a = 5, y = 5, b = 5))
check("off karyotypes in radix order", identical(tie$map$k, c("a", "b", "c", "y", "z")))
K0 <- rec_of(mapf(c("x1", "x2"), c(0.1, 0.2)))
check("no parent cell on K's map: Kfill recorded", outcome(run("Kfill", k = K0), "no start cell on K's map (no fill value)"))
check("no parent cell on K's map: Tstart, Tmap, Nmap recorded", all(vapply(c("Tstart", "Tmap", "Nmap"), function(m) { z <- run(m, k = K0); identical(names(z$status), hz) && all(z$status != "ok") && is.null(z$q) }, TRUE)))
Knm <- K; Knm["map"] <- list(NULL); Knm$status <- stats::setNames(rep("fit failed", 3), hz)
check("K without a map: every member recorded", all(vapply(KL2G$members, function(m) outcome(run(m, k = Knm), "K record has no map: fit failed"), TRUE)))
Tnm <- T; Tnm["map"] <- list(NULL); Tnm$status <- stats::setNames(rep("none", 3), hz)
check("T without a map: Tstart, Tmap recorded; Nmap runs", outcome(run("Tstart", t = Tnm), "T record has no map") && outcome(run("Tmap", t = Tnm), "T record has no map") && all(run("Nmap", t = Tnm)$status == "ok"))
boom <- function(...) stop("engine broke")
check("an engine error is a recorded outcome", outcome(run("Tmap", engine = boom), "engine error caught and recorded: engine broke"))
check("an empty parent is a recorded outcome", outcome(run("Kfill", p = NULL), "data set unusable"))
empty <- function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
  x0 <- kn_e2_on(parent, map$k); x0 <- x0 / sum(x0)
  list(map = map, x0 = x0, start_share = 1, engine = list(), replicates = list(), q = NULL, status = stats::setNames(sprintf("no positive population at %s (every replicate extinct)", horizons), horizons), extra = extra)
}
check("an empty result keeps its statuses", outcome(run("Kfill", engine = empty), "every replicate extinct"))

cat("## test 3: refusals\n")
check("Kfill refuses a T record", stops(kl2g_run_member("Kfill", parent, K, T = T, beta_own = beta, horizons = KR2$horizons, seeds = seeds, seed_keys = keys, engine = stub), "Kfill reads K's record and the counts only"))
check("Kfill touches a planted truth trap and fails", stops(kl2g_run_member("Kfill", parent, K, T = stop("TRAP: truth touched"), beta_own = beta, horizons = KR2$horizons, seeds = seeds, seed_keys = keys, engine = stub), "TRAP"))
check("a wrong rate is refused", stops(run("Kfill", own = 1e-4), "not the own rate") && stops(run("Tstart", own = 1e-4), "not the own rate"))
Tb <- T; Tb$beta_forecast <- beta * (1 + 1e-10); Tc <- T; Tc$beta_forecast <- beta * (1 + 1e-14)
Nb <- N; Nb$beta_forecast <- beta * (1 + 1e-15)
check("T beta: 1e-10 refused, 1e-14 accepted", stops(run("Tstart", t = Tb), "T beta_forecast") && all(run("Tstart", t = Tc)$status == "ok"))
check("N beta must be identical to K's", !identical(Nb$beta_forecast, beta) && stops(run("Nmap", n = Nb), "N beta_forecast"))
Ts <- T; Ts$start_share <- 0.99
check("T start_share not 1 is refused", stops(run("Tstart", t = Ts), "T start_share"))
Ks <- K; Ks$seeds <- seeds + 1
check("other seeds are refused", stops(run("Kfill", k = Ks), "seeds are not the data set's"))
Kx <- K; Kx$x0 <- stats::setNames(c(0.5, 0.5, 0), c("a", "b", "c"))
check("a start other than K's x0 is refused", stops(run("Tstart", k = Kx), "start differs"))

# stored records: made-up files in the form of the run protocol
put_record <- function(root, method, row_id, rec, dataset_id = ds, study = KN_STUDY, rel = tmp_rel) {
  f <- kn_run2_out_file(file.path(study, rel, root), list(kind = "forecast", method = method, rate_id = "lit1", row_id = row_id))
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  rec$dataset_id <- dataset_id
  saveRDS(rec, f)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "cmp:input_sha256:dataset"), value = c("ok", kn_run2_sha256(f), "node1", "dsha")), paste0(f, ".run.tsv"))
  f
}
fk <- put_record("src", "karst", "k1", K); ft <- put_record("src", "ref_true_landscape", "t1", T)
src_rel <- file.path(tmp_rel, "src")
get_rec <- function(method, row_id, sha = NA_character_, d = ds) kl2g_read_record(src_rel, KN_STUDY, method, "lit1", row_id, d, sha)
check("a stored record is read with its sha256", identical(get_rec("karst", "k1")$sha, kn_run2_sha256(fk)) && identical(get_rec("karst", "k1")$node, "node1"))
check("another sha256 than the stored units read is refused", stops(get_rec("karst", "k1", sha = strrep("0", 64)), "stored unit record read"))
check("a record of another data set is refused", stops(get_rec("karst", "k1", d = "gaptest_other"), "another data set"))
b <- readBin(ft, "raw", file.size(ft)); i <- length(b) %/% 2L; b[i] <- as.raw(bitwXor(as.integer(b[i]), 1L)); writeBin(b, ft)
check("a T record with a changed byte is refused", stops(get_rec("ref_true_landscape", "t1"), "differs from the sha256 of its run file"))
row <- list(k_root = src_rel, k_id = "k1", k_sha = kn_run2_sha256(fk), t_root = file.path(tmp_rel, "trap"), t_id = "t1", t_sha = "x", n_root = file.path(tmp_rel, "trap"), n_id = "n1", n_sha = "y", rate_id = "lit1", dataset_id = ds)
check("Kfill's sources open K alone (T and N planted as missing)", identical(names(kl2g_read_sources(row, "K", KN_STUDY)), "K"))
check("the same row fails for a member that reads T", stops(kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY), "missing"))
st <- kl2g_sources_table(row, kl2g_read_sources(row, "K", KN_STUDY))
check("sources table: T and N not opened", identical(st$opened, c(TRUE, FALSE, FALSE)) && identical(st$sha256[2:3], c("x", "y")))

out <- file.path(tmp, "rerun", "r.rds"); dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
info <- function(h) data.frame(item = c("cmp:code_hash", "cmp:seed"), value = c(h, "1"), stringsAsFactors = FALSE)
check("a first run begins", identical(kn_run2_begin(out, info("h1")), "run"))
saveRDS(1, out); kn_run2_complete(out, kn_run2_info(status = "ok", result_sha256 = kn_run2_sha256(out)))
check("a rerun of the same row does not run again", identical(kn_run2_begin(out, info("h1")), "exists"))
check("a rerun with another code stops", stops(kn_run2_begin(out, info("h2")), "."))

cat("## the pilot draw\n")
x <- data.frame(dataset_id = sprintf("gaptest_%s_%02d", rep(KL2G$sets, each = 30), 1:30), main_set = rep(KL2G$sets, each = 30), stringsAsFactors = FALSE)
p <- kl2g_pilot(x[sample(nrow(x)), ])
check("80 data sets: 14, 14, 13, 13, 13, 13", nrow(p) == 80L && identical(as.integer(table(factor(p$main_set, KL2G$sets))), c(14L, 14L, 13L, 13L, 13L, 13L)))
check("4 remake data sets per set", identical(as.integer(table(factor(p$main_set[p$remake], KL2G$sets))), rep(4L, 6)))
h <- vapply(x$dataset_id[x$main_set == "cpl_str"], function(d) digest::digest(paste0("L2G|pilot|", d), algo = "sha256", serialize = FALSE), "")
check("hash order of SHA-256 of L2G|pilot|<id>", identical(p$dataset_id[p$main_set == "cpl_str"], names(sort(h, method = "radix"))[1:14]))

cat("## test 4: the scorer on made-up units\n")
# one unit record: LS per forecast at day 11; days 26 and 70 have no valid truth
unit <- function(i, base, a, b, c, K0 = -3, kfill = K0 + 0.05, nk = K0 - 0.1, nn = K0 - 0.2, set = "own_pool3") {
  ls <- c(K = K0, Tmap = K0 + c, Tstart = K0 + c + b, T = K0 + c + b + a, Kfill = kfill, Nmap = nk, N = nn)
  m <- do.call(rbind, lapply(names(ls), function(f) data.frame(member = f, horizon = c(11, 26, 70), log_score = ls[[f]], status = "ok", scored = TRUE, stringsAsFactors = FALSE)))
  list(format = KL2G$format_units, dataset_id = sprintf("gaptest_u%02d", i), rate_id = "lit1", main_set = set, group = "iso", level = NA_character_, event = "yes", seeds = "old", generator = "abm_karst",
       base_seed = base, condition_id = "c", design_id = "d", members = m, truth_valid = c("11" = TRUE, "26" = FALSE, "70" = FALSE),
       state = data.frame(member = c("K", "T", "N", KL2G$members), completed = TRUE, run_status = "ok", message = "", stringsAsFactors = FALSE))
}
a <- (1:6) / 10
recs <- lapply(1:6, function(i) unit(i, i, a[i], 0.1, 0.2))
W <- kl2g_wide(recs)
s <- kl2g_score(W)
m <- s$split[s$split$set == "own_pool3" & s$split$reading == "main", ]
check("units counted: one per base", m$n_units == 6L && m$n_bases == 6L)
check("by hand: means of a, b, c and the gap", isTRUE(all.equal(c(m$mean_a, m$mean_b, m$mean_c, m$mean_gap), c(0.35, 0.1, 0.2, 0.65))))
check("by hand: shares", isTRUE(all.equal(c(m$share_a, m$share_b, m$share_c, m$share_ab), c(0.35, 0.1, 0.2, 0.45) / 0.65)))
check("the shares add to 1", abs(m$share_a + m$share_b + m$share_c - 1) < 1e-9)
check("by hand: medians", isTRUE(all.equal(c(m$median_a, m$median_gap), c(0.35, 0.65))))
idx <- fm_boot_indices(as.character(1:6), "L2G|boot|own_pool3|main", 10000L)$idx
mg <- rowMeans(matrix((a + 0.3)[idx], nrow = 10000L)); mab <- rowMeans(matrix((a + 0.1)[idx], nrow = 10000L))
q <- function(v) stats::quantile(v, c(0.025, 0.975), names = FALSE)
check("resample layout = fm_boot_indices: gap interval", isTRUE(all.equal(c(m$gap_lo, m$gap_hi), q(mg))))
check("resample layout = fm_boot_indices: share interval, same resamples", isTRUE(all.equal(c(m$share_ab_lo, m$share_ab_hi), q(mab / mg))))
word <- function(lo, hi) if (lo > 0.5) "mainly reach" else if (hi < 0.5) "mainly values" else "both, not separated"
check("the word follows the share interval", identical(m$word, word(m$share_ab_lo, m$share_ab_hi)))
check("words at the exact borders", identical(kl2g_split_word(6, 0.1, 0.5 + 1e-12, 0.9), "mainly reach") && identical(kl2g_split_word(6, 0.1, 0.5, 0.9), "both, not separated") &&
        identical(kl2g_split_word(6, 0.1, 0.1, 0.5 - 1e-12), "mainly values") && identical(kl2g_split_word(6, 0.1, 0.1, 0.5), "both, not separated") &&
        identical(kl2g_split_word(6, 0, 0.6, 0.7), "no gap to divide") && identical(kl2g_split_word(5, 0.1, 0.6, 0.7), "not read"))
five <- kl2g_score(kl2g_wide(recs[1:5]))
check("fewer than 6 bases: not read", all(five$split$word == "not read") && all(is.na(five$split$gap_lo)))
check("readings of own: day, rate, group, simulator", setequal(s$split$reading, c("main", "day11", "day26", "day70", "lit1", "lit2", "lit3", "iso", "chr", "ctx", "sim_abm_karst", "sim_abm_alfak")))
check("readings of coupled: day, event, seeds, simulator", setequal(kl2g_readings("cpl_str")$reading, c("main", "day11", "day26", "day70", "event_free", "event_with", "old15", "new10", "sim_abm_karst", "sim_abm_alfak")))
rm1 <- recs; k <- rm1[[3]]$members$member == "Nmap" & rm1[[3]]$members$horizon == 11
rm1[[3]]$members$status[k] <- "no start cell on the map"; rm1[[3]]$members$log_score[k] <- NA
s1 <- kl2g_score(kl2g_wide(rm1))
cm <- s1$compare[s1$compare$reading == "main", ]
check("a unit with one missing member leaves every comparison", nrow(cm) == 5L && all(cm$n_units == 5L) && s1$split$n_units[s1$split$reading == "main"] == 5L && !("gaptest_u03" %in% s1$units$dataset_id))
check("losses are tabled by cause and by member", any(s1$losses$cause == "lacking: Nmap" & s1$losses$n_units == 1L) && any(s1$member_losses$forecast == "Nmap" & s1$member_losses$n_units == 1L))
check("K-Nmap is `fail` when more than 5% lack Nmap", identical(cm$word[cm$comparison == "K-Nmap"], "fail"))
check("Kfill-N has a place word; N-Nmap, Tmap-Nmap none", cm$word[cm$comparison == "Kfill-N"] %in% c("above", "below", "not shown to differ", "not read") && all(cm$word[cm$comparison %in% c("N-Nmap", "Tmap-Nmap")] == ""))
bad <- W[1, , drop = FALSE]; bad$LS_T <- NA
check("a unit without T is not counted", !kl2g_counted(bad))

cat("## R1: resamples left out of the share intervals\n")
col_r1 <- "n_resamples_left_out"
check("the split table has the column, last", identical(names(s$split)[ncol(s$split)], col_r1))
check("no resample left out when every base has a positive gap", identical(m[[col_r1]], 0L))
check("not read: NA", all(is.na(five$split[[col_r1]])))
weak <- lapply(1:8, function(i) unit(i, i, c(.3, -.2, .9, -.4, .5, -.1, .4, .2)[i], 0, 0))
sw <- kl2g_score(kl2g_wide(weak))
mw <- sw$split[sw$split$reading == "main", ]
wa <- c(.3, -.2, .9, -.4, .5, -.1, .4, .2)
iw <- fm_boot_indices(as.character(1:8), "L2G|boot|own_pool3|main", 10000L)$idx
gw <- rowMeans(matrix(wa[iw], nrow = 10000L))
if (isTRUE(mw$gap_lo > 0)) check("left out = resamples with a mean gap at or below 0", identical(mw[[col_r1]], sum(gw <= 0))) else
  check("no share interval: left out NA (gap interval not above 0)", is.na(mw[[col_r1]]) && sum(gw <= 0) > 0 && identical(mw$word, "no gap to divide"))
# (values with no resample mean of exactly zero, where rounding of the log scores could differ from this sum)
w2 <- c(.9013, -.1027, .9071, .2017, .5033, .1009, .4001, -.0507)
weak2 <- lapply(1:8, function(i) unit(i, i, w2[i], 0, 0))
mw2 <- kl2g_score(kl2g_wide(weak2))$split[1L, ]
g2 <- rowMeans(matrix(w2[iw], nrow = 10000L))
cat(sprintf("made-up weak gap: gap interval from %.3f, %d of 10000 resamples left out\n", mw2$gap_lo, mw2[[col_r1]]))
check("with a share interval: left out equals the count of non-positive resample gaps (and some are left out)", isTRUE(mw2$gap_lo > 0) && sum(g2 <= 0) > 0 && identical(mw2[[col_r1]], sum(g2 <= 0)))

cat("## test 5: Kfill - K against ka4s_stat on the same data\n")
kf <- c(0.01, 0.07, -0.02, 0.09, 0.03, 0.05, 0.11, -0.04)
recs8 <- unlist(lapply(1:8, function(i) list(unit(2 * i - 1, i, i / 20, 0.1, 0.2, kfill = -3 + kf[i]), unit(2 * i, i, i / 10, 0.05, 0.1, kfill = -3 + kf[i] + 0.02))), recursive = FALSE)
s8 <- kl2g_score(kl2g_wide(recs8))
got <- s8$compare[s8$compare$reading == "main" & s8$compare$comparison == "Kfill-K", ]
ss <- unlist(lapply(1:8, function(i) c(kf[i], kf[i] + 0.02)))
gg <- unlist(lapply(1:8, function(i) c(i / 20 + 0.3, i / 10 + 0.15)))
ref <- ka4s_stat(rep(1:8, each = 2), ss, gg, "L2G|boot|own_pool3|main", 10000L, 0.95)
check("D, interval and gamma equal ka4s_stat", isTRUE(all.equal(c(got$D, got$lo, got$hi, got$gamma, got$gamma_lo, got$gamma_hi), c(ref$D, ref$lo, ref$hi, ref$gamma, ref$g_lo, ref$g_hi), tolerance = 1e-12)))
check("the word equals ka4s_word_c", identical(got$word, ka4s_word_c(ref$n_base, ref$D, ref$lo, ref$hi, ref$gamma, ref$g_lo, FALSE, 0)$word))

cat("## per-base means, point shares from means, and the interval of each part (skewed made-up bases)\n")
# 7 bases with three units each; per base the units are skewed, so the mean and the median of a base and of the bases differ
av <- list(c(0, 0, 3), c(1, 1, 1.5), c(0.2, 0.3, 0.4), c(2, 2.1, 6), c(0.1, 0.1, 0.2), c(0.5, 0.6, 0.7), c(4, 4, 4))
bv <- list(c(.1, .1, .1), c(0, 0, .9), c(.3, .2, .1), c(.1, .2, .6), c(.05, .05, .05), c(1, 0, 0), c(.2, .3, .4))
cv <- list(c(.5, .5, .5), c(.2, .2, 2), c(.1, .1, .1), c(.4, .5, .6), c(0, 1, 2), c(.3, .3, .3), c(.1, .1, 3))
sk <- unlist(lapply(1:7, function(i) lapply(1:3, function(j) unit(100 + 3 * i + j, i, av[[i]][j], bv[[i]][j], cv[[i]][j]))), recursive = FALSE)
msk <- kl2g_score(kl2g_wide(sk))$split[1L, ]
pbm <- function(v) vapply(v, mean, 0)
A <- pbm(av); B <- pbm(bv); C <- pbm(cv); G <- A + B + C
check("per base the mean of its units, per set the mean over bases", isTRUE(all.equal(c(msk$mean_a, msk$mean_b, msk$mean_c, msk$mean_gap), c(mean(A), mean(B), mean(C), mean(G)), tolerance = 1e-12)))
check("point shares from the means, not from medians", isTRUE(all.equal(c(msk$share_a, msk$share_b, msk$share_c), c(mean(A), mean(B), mean(C)) / mean(G), tolerance = 1e-12)) && abs(stats::median(A) / stats::median(G) - mean(A) / mean(G)) > 0.01)
check("medians are over the per-base means", isTRUE(all.equal(c(msk$median_a, msk$median_b, msk$median_c, msk$median_gap), c(stats::median(A), stats::median(B), stats::median(C), stats::median(G)), tolerance = 1e-12)))
is7 <- fm_boot_indices(as.character(1:7), "L2G|boot|own_pool3|main", 10000L)$idx
mm <- function(v) rowMeans(matrix(v[is7], nrow = 10000L))
med <- function(v) apply(matrix(v[is7], nrow = 10000L), 1L, stats::median)
gb <- mm(G)
check("the interval of each share is that part's (a, b, c apart)", isTRUE(all.equal(c(msk$share_a_lo, msk$share_a_hi, msk$share_b_lo, msk$share_b_hi, msk$share_c_lo, msk$share_c_hi),
      c(q((mm(A) / gb)[gb > 0]), q((mm(B) / gb)[gb > 0]), q((mm(C) / gb)[gb > 0])), tolerance = 1e-12)) && !isTRUE(all.equal(q(mm(A) / gb), q(mm(C) / gb))))
check("the interval of each median is that part's", isTRUE(all.equal(c(msk$median_a_lo, msk$median_a_hi, msk$median_b_lo, msk$median_b_hi, msk$median_c_lo, msk$median_c_hi, msk$median_gap_lo, msk$median_gap_hi),
      c(q(med(A)), q(med(B)), q(med(C)), q(med(G))), tolerance = 1e-12)) && !isTRUE(all.equal(q(med(B)), q(med(C)))))

cat("## readings filter their units\n")
rd <- lapply(1:24, function(i) {
  u <- unit(200 + i, (i - 1) %% 8 + 1, 0.3 + i / 100, 0.1, 0.2)
  u$rate_id <- c("lit1", "lit2", "lit3")[(i %% 3) + 1]; u$group <- c("iso", "chr", "ctx", "iso")[(i %% 4) + 1]; u$generator <- if (i %% 5 == 0) "abm_alfak" else "abm_karst"
  u$truth_valid <- c("11" = TRUE, "26" = i <= 10, "70" = i <= 4); u
})
sr <- kl2g_score(kl2g_wide(rd))$split
nu <- function(rn) sr$n_units[sr$reading == rn]
tv <- 24L + 10L + 4L
check("main counts all units; days count their own", nu("main") == tv && nu("day11") == 24L && nu("day26") == 10L && nu("day70") == 4L)
rid <- vapply(rd, function(u) u$rate_id, ""); grp <- vapply(rd, function(u) u$group, ""); gen <- vapply(rd, function(u) u$generator, "")
nv <- vapply(seq_along(rd), function(i) sum(rd[[i]]$truth_valid), 0L)
check("rate readings hold their rate only", all(vapply(c("lit1", "lit2", "lit3"), function(z) nu(z) == sum(nv[rid == z]), TRUE)) && nu("lit1") < tv)
check("group readings hold their group only", all(vapply(c("iso", "chr", "ctx"), function(z) nu(z) == sum(nv[grp == z]), TRUE)) && nu("chr") < tv)
check("simulator readings hold their simulator only", nu("sim_abm_karst") == sum(nv[gen == "abm_karst"]) && nu("sim_abm_alfak") == sum(nv[gen == "abm_alfak"]) && nu("sim_abm_alfak") < tv)
cp <- lapply(1:16, function(i) { u <- unit(300 + i, (i - 1) %% 8 + 1, 0.3, 0.1, 0.2, set = "cpl_str"); u$event <- if (i <= 6) "no" else "yes"; u$seeds <- if (i <= 12) "old" else "new"; u })
sc <- kl2g_score(kl2g_wide(cp))$split
check("coupled readings: event and base seeds filter", sc$n_units[sc$reading == "event_free"] == 6L && sc$n_units[sc$reading == "event_with"] == 10L && sc$n_units[sc$reading == "old15"] == 12L && sc$n_units[sc$reading == "new10"] == 4L)

cat("## the sign of each comparison (first minus second)\n")
sg <- lapply(1:7, function(i) unit(400 + i, i, a = 0.9, b = 0.3, c = 0.2, K0 = -3, kfill = -2.5, nk = -3.7, nn = -3.4))
cs <- kl2g_score(kl2g_wide(sg))$compare; cs <- cs[cs$reading == "main", ]
dv <- function(n) cs$D[cs$comparison == n]
ex <- c(`Kfill-K` = -2.5 - -3, `K-Nmap` = -3 - -3.7, `Kfill-N` = -2.5 - -3.4, `N-Nmap` = -3.4 - -3.7, `Tmap-Nmap` = -2.8 - -3.7)
check("five comparisons, each first minus second", setequal(cs$comparison, names(ex)) && all(vapply(names(ex), function(n) isTRUE(all.equal(dv(n), ex[[n]])), TRUE)))
check("the words follow the signs", cs$word[cs$comparison == "K-Nmap"] == "better" && cs$word[cs$comparison == "Kfill-N"] == "above" && cs$word[cs$comparison == "Kfill-K"] == "better")

cat("## own-landscape truth validity through the cells file\n")
cells <- kl2g_read_plain(file.path(KN_STUDY, KL2G$truth_cells))
cc <- cells[cells$measure == "forecast_h1" & cells$rate_set == "main", ]
bad3 <- cells[cells$measure == "forecast_h3" & cells$rate_set == "main" & cells$label == "truth-invalid at this design", ]
kk <- paste(cc$condition_id, cc$design_id, cc$generator); kbad <- paste(bad3$condition_id, bad3$design_id, bad3$generator)
ok_i <- which(!(kk %in% kbad) & cc$label != "truth-invalid at this design")[1L]; bad_i <- which(kk %in% kbad)[1L]
own_unit <- function(i, j, scored = TRUE) { u <- unit(i, i, 0.3, 0.1, 0.2); u$truth_valid <- NULL; u$condition_id <- cc$condition_id[j]; u$design_id <- cc$design_id[j]; u$generator <- cc$generator[j]; u$members$scored <- scored; u }
wc <- kl2g_wide(list(own_unit(501, ok_i), own_unit(502, bad_i), own_unit(503, ok_i, FALSE)), cells)
tv3 <- function(d) wc$truth_valid[wc$dataset_id == d]
check("a valid cell: all three days valid", all(tv3("gaptest_u501")))
check("a truth-invalid cell is not valid (day 70)", !tv3("gaptest_u502")[3L])
check("an unscored unit is not valid", !any(tv3("gaptest_u503")))
check("own records without truth validity need the cells file", stops(kl2g_wide(list(own_unit(501, ok_i))), "cells file"))

cat("## the independent computation of the audit (its own arithmetic; only the seed function is shared)\n")
set.seed(4711)
M <- c("K", "T", "N", "Tstart", "Tmap", "Nmap", "Kfill"); H <- c(11, 26, 70)
k_ok <- paste(cc$condition_id, cc$design_id, cc$generator)
pick <- c(which(!(k_ok %in% kbad))[1:4], which(k_ok %in% kbad)[1:4])
n_id <- 0L
mk <- function(set, base, share_reach) {
  n_id <<- n_id + 1L
  own <- set == "own_pool3"; p <- cc[pick[sample(8, 1)], ]
  ls <- sapply(M, function(m) rep(0, 3))
  for (hh in 1:3) {
    gap <- rnorm(1, 1.2, 0.4) + base / 20; a <- gap * share_reach + rnorm(1, 0, 0.1); b <- 0.1 * gap + rnorm(1, 0, 0.05)
    K <- -4 + rnorm(1)
    ls[hh, ] <- c(K, K + gap, K + 0.6 * gap + rnorm(1, 0, 0.3), K + gap - a, K + gap - a - b, K - 0.1 + rnorm(1, 0, 0.2), K + 0.25 * gap + rnorm(1, 0, 0.1))
  }
  m <- do.call(rbind, lapply(seq_along(M), function(j) data.frame(member = M[j], horizon = H, log_score = ls[, j], status = "ok", scored = TRUE)))
  if (runif(1) < 0.1) { i <- sample(nrow(m), 1); m$status[i] <- "engine error caught and recorded: x"; m$log_score[i] <- NA }
  if (runif(1) < 0.05) { i <- sample(nrow(m), 1); m$log_score[i] <- -Inf }
  m <- m[sample(nrow(m)), ]
  list(format = "x", dataset_id = sprintf("made_%03d", n_id), rate_id = sample(c("lit1", "lit2", "lit3"), 1), main_set = set, group = sample(c("iso", "chr", "ctx"), 1), level = if (own) NA_character_ else sub("cpl_", "", set),
       event = if (own) "yes" else sample(c("no", "yes"), 1), seeds = if (!own && base > 6) "new" else "old", generator = if (own) p$generator else sample(c("abm_karst", "abm_alfak"), 1), base_seed = 100L + base,
       condition_id = if (own) p$condition_id else "c", design_id = if (own) p$design_id else "d", members = m,
       truth_valid = if (own) NULL else setNames(runif(3) > 0.1, H))
}
irecs <- c(unlist(lapply(1:9, function(b) lapply(seq_len(3 + b), function(i) mk("own_pool3", b, 0.7))), FALSE),
           unlist(lapply(1:12, function(b) lapply(seq_len(2 + b %% 4), function(i) mk("cpl_str", b, 0.35))), FALSE), unlist(lapply(1:5, function(b) lapply(1:2, function(i) mk("cpl_p0p25", b, 0.3))), FALSE))
is_ <- kl2g_score(kl2g_wide(irecs, cells))
long <- do.call(rbind, lapply(irecs, function(r) do.call(rbind, lapply(H, function(h) {
  g <- function(m) { x <- r$members[r$members$member == m & r$members$horizon == h, ]; if (x$status == "ok" && is.finite(x$log_score)) x$log_score else NA }
  v <- sapply(M, g)
  tv <- if (!is.null(r$truth_valid)) r$truth_valid[[as.character(h)]] else {
    z <- cells[cells$condition_id == r$condition_id & cells$design_id == r$design_id & cells$generator == r$generator & cells$rate_set == "main" & cells$measure == c(`11` = "forecast_h1", `26` = "forecast_h2", `70` = "forecast_h3")[[as.character(h)]], ]
    stopifnot(nrow(z) == 1L); z$label != "truth-invalid at this design" }
  cbind(data.frame(set = r$main_set, id = r$dataset_id, base = as.character(r$base_seed), day = h, rate_id = r$rate_id, group = r$group, event = r$event, seeds = r$seeds, generator = r$generator, tv = tv), t(v))
}))))
U <- long[long$tv & stats::complete.cases(long[, M]), ]
check("independent: counted units agree", nrow(U) == nrow(is_$units) && sum(is_$losses$n_units) == nrow(long))
draw <- function(ids, key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(km_seed(key)); matrix(sample.int(length(ids), length(ids) * 10000L, replace = TRUE), nrow = 10000L)
}
filt <- list(main = quote(TRUE), day11 = quote(day == 11), day26 = quote(day == 26), day70 = quote(day == 70), lit1 = quote(rate_id == "lit1"), lit2 = quote(rate_id == "lit2"), lit3 = quote(rate_id == "lit3"),
             iso = quote(group == "iso"), chr = quote(group == "chr"), ctx = quote(group == "ctx"), event_free = quote(event == "no"), event_with = quote(event == "yes"), old15 = quote(seeds == "old"),
             new10 = quote(seeds == "new"), sim_abm_karst = quote(generator == "abm_karst"), sim_abm_alfak = quote(generator == "abm_alfak"))
uq <- function(v) unname(stats::quantile(v, c(.025, .975)))
worst <- 0; wbad <- 0L; nb <- 0L; nr <- 0L
cmpv <- function(a, b, what) { a <- as.numeric(a); b <- as.numeric(b); if (!identical(is.na(a), is.na(b))) { nb <<- nb + 1L; cat("NA differs:", what, "\n") } else if (any(!is.na(a))) worst <<- max(worst, abs(a - b), na.rm = TRUE) }
for (i in seq_len(nrow(is_$split))) {
  r <- is_$split[i, ]; f <- filt[[r$reading]]
  x <- U[U$set == r$set, ]; x <- x[rep_len(eval(f, x), nrow(x)), ]
  all_ <- long[long$set == r$set, ]; all_ <- all_[rep_len(eval(f, all_), nrow(all_)), ]
  ids <- sort(unique(x$base), method = "radix"); n <- length(ids)
  pb <- function(v) vapply(ids, function(b) sum(v[x$base == b]) / sum(x$base == b), 0)
  A <- pb(x$T - x$Tstart); B <- pb(x$Tstart - x$Tmap); C <- pb(x$Tmap - x$K); G <- pb(x$T - x$K)
  nr <- nr + 1L
  if (r$n_bases != n || r$n_units != nrow(x)) { nb <- nb + 1L; cat("counts differ", r$set, r$reading, "\n") }
  if (!n) next
  cmpv(r[c("mean_a", "mean_b", "mean_c", "mean_gap", "share_a", "share_b", "share_c", "share_ab", "median_a", "median_gap")],
       c(mean(A), mean(B), mean(C), mean(G), mean(A) / mean(G), mean(B) / mean(G), mean(C) / mean(G), (mean(A) + mean(B)) / mean(G), stats::median(A), stats::median(G)), paste(r$set, r$reading))
  w <- "not read"
  if (n >= 6) {
    I <- draw(ids, paste0("L2G|boot|", r$set, "|", r$reading))
    me <- function(v) apply(I, 1, function(k) mean(v[k])); g <- me(G); ab <- me(A + B)
    if (uq(g)[1] > 0) { ci <- uq(ab[g > 0] / g[g > 0]); w <- if (ci[1] > .5) "mainly reach" else if (ci[2] < .5) "mainly values" else "both, not separated"
      cmpv(r[c("share_ab_lo", "share_ab_hi", "gap_lo", "gap_hi")], c(ci, uq(g)), "interval")
      cmpv(r[c("share_a_lo", "share_a_hi", "share_b_lo", "share_b_hi", "share_c_lo", "share_c_hi")], c(uq(me(A)[g > 0] / g[g > 0]), uq(me(B)[g > 0] / g[g > 0]), uq(me(C)[g > 0] / g[g > 0])), "part intervals")
      md <- function(v) uq(apply(I, 1, function(k) stats::median(v[k]))); cmpv(r[c("median_a_lo", "median_a_hi", "median_b_lo", "median_b_hi", "median_c_lo", "median_c_hi", "median_gap_lo", "median_gap_hi")], c(md(A), md(B), md(C), md(G)), "median intervals")
    } else w <- "no gap to divide" }
  if (w != r$word) { wbad <- wbad + 1L; cat("word differs", r$set, r$reading, w, "|", r$word, "\n") }
  pairs <- list(`Kfill-K` = c("Kfill", "K"), `K-Nmap` = c("K", "Nmap"), `Kfill-N` = c("Kfill", "N"), `N-Nmap` = c("N", "Nmap"), `Tmap-Nmap` = c("Tmap", "Nmap"))
  for (p in names(pairs)) {
    z <- is_$compare[is_$compare$set == r$set & is_$compare$reading == r$reading & is_$compare$comparison == p, ]
    D <- pb(x[[pairs[[p]][1]]] - x[[pairs[[p]][2]]]); d <- stats::median(D); gam <- stats::median(G)
    cmpv(z[c("D", "gamma")], c(d, gam), paste(p, "D"))
    if (n >= 6) { I <- draw(ids, paste0("L2G|boot|", r$set, "|", r$reading)); dl <- uq(apply(I, 1, function(k) stats::median(D[k]))); gl <- uq(apply(I, 1, function(k) stats::median(G[k]))) } else dl <- gl <- c(NA, NA)
    cmpv(z[c("lo", "hi", "gamma_lo", "gamma_hi")], c(dl, gl), paste(p, "interval"))
    w <- if (p %in% c("N-Nmap", "Tmap-Nmap")) "" else if (p == "Kfill-N") { if (n < 6) "not read" else if (dl[1] > 0) "above" else if (dl[2] < 0) "below" else "not shown to differ" } else {
      e <- all_[all_$tv & !is.na(all_$K), ]; lost <- mean(is.na(e[[if (p == "Kfill-K") "Kfill" else "Nmap"]])); mg_ <- 0.1 * gam
      if (lost > 0.05) "fail" else if (n < 6) "not read" else if (gl[1] > 0 && d > mg_ && dl[1] > 0) "better" else if (gl[1] > 0 && d < -mg_ && dl[2] < 0) "worse" else if (gl[1] > 0 && dl[1] >= -mg_ && dl[2] <= mg_) "no difference" else
        if (dl[1] > 0) "ahead" else if (dl[2] < 0) "behind" else "not decided" }
    if (w != z$word) { wbad <- wbad + 1L; cat("word differs", r$set, r$reading, p, w, "|", z$word, "\n") }
  }
}
cat(sprintf("independent: %d readings compared; largest absolute difference %.3g; words that differ %d; other differences %d\n", nr, worst, wbad, nb))
check("independent: every number agrees (1e-12)", nr > 20L && worst <= 1e-12 && nb == 0L)
check("independent: every word agrees", wbad == 0L)

cat("## the first score lib and Ver2 on the audit's made-up units: every column that both have is identical\n")
old <- new.env(parent = globalenv())
sys.source(file.path(KN_STUDY, "R", "kn_l2d_gap_score_lib.R"), envir = old, keep.source = FALSE)
os_ <- old$kl2g_score(old$kl2g_wide(irecs, cells))
same_cols <- function(x, y) { cn <- intersect(names(x), names(y)); nrow(x) == nrow(y) && identical(setdiff(names(x), names(y)), character(0)) && identical(x[cn], y[cn]) }
for (n in names(os_)) check(sprintf("score lib, table %s: identical in every column of the first", n), same_cols(os_[[n]], is_[[n]]))
check("the only new column is n_resamples_left_out", identical(setdiff(names(is_$split), names(os_$split)), "n_resamples_left_out") && all(vapply(setdiff(names(os_), "split"), function(n) identical(names(os_[[n]]), names(is_[[n]])), TRUE)))

cat("## M1: planted wrong new records (the check function)\n")
fc_hash <- kl2gc_fc_hash(KN_STUDY)
mseeds <- as.integer(seeds %% 2147483646L + 1L)
kbuild <- "buildA"
row1 <- list(dataset_id = ds, rate_id = "lit1", beta_own = beta, k_sha = "sk", t_sha = "st", n_sha = "sn")
new_rec <- function(member = "Tstart", d = ds, seeds_d = seeds, sources = c("sk", "st", "sn")) {
  list(format = KL2G$format_fc, dataset_id = d, rate_id = "lit1", member = member, arm = "oracle", variant = kl2g_variant(member), beta_forecast = beta,
       sources = data.frame(role = c("K", "T", "N"), row_id = "r", sha256 = sources, opened = TRUE), code_hash = fc_hash,
       engine = list(settings = KE2$abm, replicates = 5L, abm_seeds = as.integer(seeds_d %% 2147483646L + 1L), test_override = FALSE, beta = beta, build = list(build_id = kbuild)),
       replicates = list(1), q = list(1), x0 = c(a = 1), status = stats::setNames(rep("ok", 3), hz), run_status = "ok", message = "", extra = list(n_parent_off_k = 1L), seconds = 1, node = "n1", start_share = 1)
}
pr <- function(rec, row = row1, member = "Tstart") kl2gc_new_problems(rec, row, member, kbuild, fc_hash)
planted <- function(edit) { r <- new_rec(); r <- edit(r); r }
one <- function(name, edit, field) check(paste("planted", name, "->", field), field %in% pr(planted(edit)))
check("a right record passes", identical(pr(new_rec()), character(0)))
check("kl2gc_verify_new passes a right record", isTRUE(kl2gc_verify_new(new_rec(), row1, "Tstart", kbuild, fc_hash, "x")))
one("test_override TRUE", function(r) { r$engine$test_override <- TRUE; r }, "engine$test_override")
one("test_override absent", function(r) { r$engine$test_override <- NULL; r }, "engine$test_override")
one("another code hash", function(r) { r$code_hash <- strrep("0", 64); r }, "code_hash")
one("one other seed", function(r) { r$engine$abm_seeds[3L] <- r$engine$abm_seeds[3L] + 1L; r }, "engine$abm_seeds")
one("another build", function(r) { r$engine$build$build_id <- "buildB"; r }, "engine$build$build_id")
one("another rate", function(r) { r$beta_forecast <- 2 * beta; r }, "beta_forecast (rate)")
one("another engine setting (population)", function(r) { r$engine$settings$abm_pop_size <- 2000; r }, "engine$settings")
one("4 replicates", function(r) { r$engine$replicates <- 4L; r }, "engine$replicates")
one("another data set", function(r) { r$dataset_id <- "gaptest_other"; r }, "dataset_id")
one("another member", function(r) { r$member <- "Tmap"; r }, "member")
one("another format", function(r) { r$format <- "x"; r }, "format")
one("another rate id", function(r) { r$rate_id <- "lit2"; r }, "rate_id")
one("another arm", function(r) { r$arm <- "default"; r }, "arm")
one("another variant", function(r) { r$variant <- "none"; r }, "variant")
one("another stored source", function(r) { r$sources$sha256[2L] <- "zz"; r }, "sources")
check("a different row is seen (other K sha in the table)", "sources" %in% pr(new_rec(), row = modifyList(row1, list(k_sha = "zz"))))
check("verify names the field in the defect", stops(kl2gc_verify_new(planted(function(r) { r$code_hash <- "x"; r }), row1, "Tstart", kbuild, fc_hash, "lbl"), "lbl.*code_hash"))
outc <- planted(function(r) { r$engine <- NULL; r$q <- NULL; r$replicates <- NULL; r$x0 <- NULL; r$status <- stats::setNames(rep("no start cell on K's map (no fill value)", 3), hz); r$run_status <- "error"; r })
check("a recorded outcome without an engine is exempt from the engine checks", identical(pr(outc), character(0)))
check("... but not from the code hash", "code_hash" %in% pr(modifyList(outc, list(code_hash = "x"))))
check("... nor from data set and sources", all(c("dataset_id", "sources") %in% pr(modifyList(outc, list(dataset_id = "z")), row = modifyList(row1, list(t_sha = "zz")))))
check("an engine-less record with status ok is refused", any(grepl("^engine", pr(planted(function(r) { r$engine <- NULL; r })))))
check("an engine-less record with run_status partial is refused", any(grepl("^engine \\(absent, but run_status", pr(modifyList(outc, list(run_status = "partial"))))))
ext <- planted(function(r) { r$status <- stats::setNames(rep("no positive population at 11 (every replicate extinct)", 3), hz); r$run_status <- "error"; r$q <- NULL; r$engine$test_override <- TRUE; r })
check("an extinct record ran the engine: full checks", "engine$test_override" %in% pr(ext))
# the real engine-free record that the task script builds for a recorded outcome passes
rn <- run("Kfill", k = K0)
rrow <- list(dataset_id = ds, population_id = "p", base_seed = "1", condition_id = "c", set = "s", rate_id = "lit1", generator = "g", design_id = "d", split = "development", cutoff_day = 1, main_set = "own_pool3", arm = "oracle")
rec_o <- c(kl2g_fc_record(rrow, "Kfill", rn, c(K0, list(beta_fit = 1e-5, beta_forecast = beta, fit_ids = "f")), seeds, keys, data.frame(role = c("K", "T", "N"), sha256 = c("sk", "st", "sn"), stringsAsFactors = FALSE)), list(code_hash = fc_hash))
check("the record the task builds for a recorded outcome passes", identical(pr(rec_o, member = "Kfill"), character(0)) && identical(rec_o$run_status, "error"))

cat("## M1: planted unit records, as the scorer reads them\n")
urow <- list(unit_sha = "su", k_sha = "sk", t_sha = "st", n_sha = "sn")
urec <- function() list(code_hash = "h1", inputs = c(stored_units = "su", target = "tg", K = "sk", T = "st", N = "sn", Tstart = "a"))
check("a right unit record passes", identical(kl2gc_unit_problems(urec(), urow, "h1"), character(0)))
check("a unit record of another code version is refused", identical(kl2gc_unit_problems(urec(), urow, "h2"), "code_hash"))
for (n in c("stored_units", "K", "T", "N")) { u <- urec(); u$inputs[[n]] <- "zz"; check(paste("a unit record with another", n, "source is refused"), identical(kl2gc_unit_problems(u, urow, "h1"), paste0("inputs$", n))) }
u <- urec(); u$inputs <- u$inputs[c("stored_units", "K")]
check("a unit record without a source is refused", all(c("inputs$T", "inputs$N") %in% kl2gc_unit_problems(u, urow, "h1")))

cat("## S1: the borders of the 5% rule\n")
fx <- function(n, k, m = "Tstart", set = "own_pool3") data.frame(member = m, main_set = set, failed = seq_len(n) <= k, stringsAsFactors = FALSE)
ov <- function(t) t$above_5pct[t$set == "all"]
check("3308 planned: 165 failures pass, 166 refuse", ov(kl2gc_failures(fx(3308, 165))) == "no" && ov(kl2gc_failures(fx(3308, 166))) == "yes")
check("exactly 5% passes (1 of 20, 100 of 2000)", ov(kl2gc_failures(fx(20, 1))) == "no" && ov(kl2gc_failures(fx(2000, 100))) == "no" && ov(kl2gc_failures(fx(2000, 101))) == "yes")
check("1 of 19 is above 5%", ov(kl2gc_failures(fx(19, 1))) == "yes")
two <- rbind(fx(10, 1, set = "cpl_str"), fx(190, 0))
t2 <- kl2gc_failures(two)
check("a set above 5% is marked while the whole is not", t2$above_5pct[t2$set == "cpl_str"] == "yes" && t2$above_5pct[t2$set == "all"] == "no" && t2$above_5pct[t2$set == "own_pool3"] == "no")
check("one row per member and set, shares right", identical(t2$set, c("all", "own_pool3", "cpl_str")) && identical(t2$n_planned, c(200L, 190L, 10L)) && identical(t2$n_failed, c(1L, 0L, 1L)) && isTRUE(all.equal(t2$share, c(1 / 200, 0, 0.1))))

# ---------------------------------------------------------------------------------------------------------------------------------
cat("## the small copy of the study for the script-level runs\n")
mini_rel <- file.path(tmp_rel, "mini"); mini <- file.path(KN_STUDY, mini_rel)
copy_in <- function(rel) { to <- file.path(mini, rel); dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(file.path(KN_STUDY, rel), to, overwrite = TRUE)) }
for (rel in c(file.path("R", list.files(file.path(KN_STUDY, "R"), pattern = "\\.R$")), file.path("isolation", "SEALED.tsv"), file.path("design", "tables", c("populations.tsv", "datasets.tsv", "datasets_bias.tsv", "landscapes.tsv")),
              KL2G$truth_cells, "PLAN_L2d_GAP.md", file.path("hpc", c("env.sh", "study_path.sh", "l2d_gap_settings_Ver2.sh", "l2d_gap_submit_Ver2.sh", "l2d_gap_array_task_Ver2.sh", "l2d_gap_job_Ver2.sh")))) copy_in(rel)
list_of_mini <- c(file.path("R", list.files(file.path(mini, "R"), pattern = "^kn_(l2d_gap|boot|guard|split|run2|e2|measures|forecast|e4|l1e|l2d_a4)")), file.path("hpc", list.files(file.path(mini, "hpc"))))
write_list <- function() {
  lf <- file.path(mini, KL2GC$list_file); dir.create(dirname(lf), recursive = TRUE, showWarnings = FALSE)
  writeLines(sprintf("%s  %s", vapply(file.path(mini, list_of_mini), function(f) digest::digest(file = f, algo = "sha256"), ""), list_of_mini), lf)
  writeLines(sprintf("%s  %s", digest::digest(file = lf, algo = "sha256"), KL2GC$list_file), file.path(mini, KL2GC$list_sha_file))
}
write_list()
check("the list of the small copy verifies", identical(kl2gc_list_sha(mini), digest::digest(file = file.path(mini, KL2GC$list_file), algo = "sha256")))
check("the fc code hash of the copy is that of the study", identical(kl2gc_fc_hash(mini), fc_hash))
for (v in c("KN_STUDY", "KN_OUT", "RVSIM_LIB")) Sys.unsetenv(v)
runR <- function(script, args, env = character(0)) {
  o <- suppressWarnings(system2("env", c(env, shQuote(file.path(R.home("bin"), "Rscript")), "--vanilla", shQuote(file.path(mini, "R", script)), shQuote(args)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
}
runR_ok <- function(x) { if (x$status != 0L) cat(x$text, "\n"); x$status == 0L }

cat("## S5: the code list and the plan are pinned\n")
lf <- file.path(mini, KL2GC$list_file); sf <- file.path(mini, KL2GC$list_sha_file)
keep <- readLines(lf); writeLines(c(keep, keep[1L]), lf)
check("a changed list is refused", stops(kl2gc_list_sha(mini), "differs from the sha256"))
writeLines(keep, lf)
keep_sf <- readLines(sf); invisible(file.remove(sf))
check("a missing .sha256 is refused", stops(kl2gc_list_sha(mini), "missing"))
writeLines("abc  x", sf)
check("a .sha256 of another form is refused", stops(kl2gc_list_sha(mini), "form"))
writeLines(keep_sf, sf)
check("the plan of the code verifies", isTRUE(kl2gc_check_plan(mini)))
plan_file <- file.path(mini, "PLAN_L2d_GAP.md"); plan_keep <- readLines(plan_file); writeLines(c(plan_keep, "x"), plan_file)
check("another plan is refused", stops(kl2gc_check_plan(mini), "differs from KL2G"))
x <- runR("kn_l2d_gap_tables_Ver2.R", c("make", "--out", file.path(tmp_rel, "made_tables")))
check("make refuses under another plan, before it reads a table", x$status != 0L && grepl("differs from KL2G\\$plan_sha256", x$text))
writeLines(plan_keep, plan_file)
x <- runR("kn_l2d_gap_tables_Ver2.R", c("make", "--out", file.path(tmp_rel, "made_tables")))
check("make with the right plan passes that check (it then misses the stored tables)", x$status != 0L && grepl("plan sha256", x$text) && !grepl("differs from KL2G", x$text))

cat("## S4 and S5: the wrappers with stand-in Slurm commands\n")
wd <- file.path(mini, "wrap_bin"); dir.create(wd)
shim <- function(name, lines) { f <- file.path(wd, name); writeLines(c("#!/bin/bash", lines), f); Sys.chmod(f, "0755") }
shim("squeue", c('echo "$@" >> "${SHIM_LOG}"', 'cat "${SHIM_QUEUE}" 2>/dev/null', 'exit "${SHIM_RC:-0}"'))
shim("scontrol", 'echo "MaxArraySize = 100001"')
shim("sinfo", 'echo location=local')
shim("sbatch", 'echo SBATCH-WAS-CALLED >&2; exit 1')
dir.create(file.path(mini, "lib_alfak_dev_f93b2d2", "alfakR"), recursive = TRUE)
tdir <- file.path(mini, "results_hpc", "l2d", "l2d_gap_20261224", "tables"); dir.create(tdir, recursive = TRUE)
writeLines("made-up", file.path(tdir, "tasks_l2d_gap_fc_Tstart.tsv")); invisible(file.copy(file.path(tdir, "tasks_l2d_gap_fc_Tstart.tsv"), file.path(tdir, "tasks_l2d_gap_units.tsv")))
sh <- function(f) digest::digest(file = f, algo = "sha256")
kn_run2_write_tsv(data.frame(role = c("output", "rows", "output", "rows"), file = rep(c("tasks_l2d_gap_fc_Tstart.tsv", "tasks_l2d_gap_units.tsv"), each = 2),
                             sha256 = c(sh(file.path(tdir, "tasks_l2d_gap_fc_Tstart.tsv")), "3", sh(file.path(tdir, "tasks_l2d_gap_units.tsv")), "3")), file.path(tdir, "l2d_gap_manifest.tsv"))
qf <- file.path(wd, "queue"); lg <- file.path(wd, "log")
submit <- function(args, queue = character(0), rc = 0) {
  writeLines(queue, qf); if (!length(queue)) invisible(file.remove(qf)); unlink(lg)
  o <- suppressWarnings(system2("env", c(paste0("PATH=", wd, ":/usr/bin:/bin:/usr/sbin:/sbin"), paste0("KN_DIR=", shQuote(mini)), paste0("SHIM_QUEUE=", shQuote(qf)), paste0("SHIM_LOG=", shQuote(lg)), paste0("SHIM_RC=", rc),
                                         "bash", shQuote(file.path(mini, "hpc", "l2d_gap_submit_Ver2.sh")), shQuote(args)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"), calls = if (file.exists(lg)) length(readLines(lg)) else 0L)
}
fc_args <- c("fc", "tasks_l2d_gap_fc_Tstart.tsv", "--mem", "8G", "--estimate", "x", "--dry-run")
u_args <- c("units", "--tag", "u1", "--mem", "8G", "--estimate", "x", "--dry-run")
x <- submit(fc_args)
if (x$status != 0L) cat(x$text, "\n")
check("fc with an empty queue: allowed, one squeue call", x$status == 0L && grepl("dry run", x$text) && x$calls == 1L)
check("the wrapper prints the code list's sha256", grepl(sh(lf), x$text))
x <- submit(fc_args, "123456 PENDING")
check("fc with a job of the same name (waiting) is refused", x$status != 0L && grepl("is in the queue", x$text) && !grepl("dry run", x$text))
x <- submit(fc_args, "123456_7 COMPLETING")
check("... in any state", x$status != 0L && grepl("is in the queue", x$text))
x <- submit(fc_args, rc = 1)
check("a failing squeue refuses", x$status != 0L && grepl("squeue failed", x$text))
x <- submit(u_args, "99 RUNNING"); y <- submit(u_args)
check("units: the same rule", x$status != 0L && grepl("is in the queue", x$text) && y$status == 0L)
x <- submit(c("job", "test", "--mem", "8G", "--estimate", "x", "--dry-run"))
check("mode test is gone from the wrapper (R5)", x$status != 0L && grepl("unknown mode test", x$text))
x <- submit(c("job", "state", "--mem", "8G", "--estimate", "x", "--dry-run"), "1 PENDING")
check("a single job does not ask the queue", x$status == 0L && x$calls == 0L)
writeLines(c(keep, keep[1L]), lf); x <- submit(fc_args)
check("the wrapper refuses a changed list", x$status != 0L && grepl("code differs", x$text))
writeLines(keep, lf)
writeLines(sprintf("%s  %s", strrep("0", 64), KL2GC$list_file), sf); x <- submit(fc_args)
check("the wrapper refuses a list that differs from its .sha256", x$status != 0L && grepl("code differs", x$text))
writeLines(keep_sf, sf); invisible(file.remove(sf)); x <- submit(fc_args)
check("the wrapper refuses a missing .sha256", x$status != 0L)
writeLines(keep_sf, sf)
job_txt <- readLines(file.path(mini, "hpc", "l2d_gap_job_Ver2.sh"))
check("the job wrapper has no mode test", !any(grepl("^\\s*test\\)", job_txt)) && !any(grepl("test_l2d_gap", job_txt)))

cat("## R6: the code list of the tables step holds what it sources\n")
tsrc <- readLines(file.path(mini, "R", "kn_l2d_gap_tables_Ver2.R"))
sourced <- regmatches(tsrc, gregexpr("\"kn_[a-z0-9_A-Za-z]*\\.R\"", tsrc))
sourced <- paste0("R/", gsub("\"", "", unlist(sourced)))
check("R/kn_e2_lib.R is in it", "R/kn_e2_lib.R" %in% kl2gc_code_files("tables"))
check("every file a Ver2 script sources is in its step's list", all(sourced %in% c(kl2gc_code_files("tables"), "R/kn_boot_guard.R")))
for (md in c("units", "score")) {
  src_ <- readLines(file.path(mini, "R", sprintf("kn_l2d_gap_%s_Ver2.R", if (md == "units") "units" else "score")))
  s_ <- paste0("R/", gsub("\"", "", unlist(regmatches(src_, gregexpr("\"kn_[a-z0-9_A-Za-z]*\\.R\"", src_)))))
  check(sprintf("every file the %s script sources is in its list", md), length(s_) > 5L && all(s_ %in% c(kl2gc_code_files(md), "R/kn_boot_guard.R")))
  check(sprintf("every file of the %s list exists", md), all(file.exists(file.path(mini, kl2gc_code_files(md)))))
}

cat("## the unit step on made-up records (script level), with planted wrong new records\n")
uds <- "gaptest_units1"; ukeys <- kn_run2_fc_seed_keys(uds); useeds <- kn_run2_seed(ukeys)
m_rel <- file.path(tmp_rel, "e2e")                                  # relative to the small copy
m_dir <- file.path(mini, m_rel)
put <- function(root_rel, method, row_id, rec, dataset_id = uds, run_extra = TRUE) {
  f <- kn_run2_out_file(file.path(mini, root_rel), list(kind = "forecast", method = method, rate_id = "lit1", row_id = row_id))
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  rec$dataset_id <- dataset_id; saveRDS(rec, f)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "cmp:input_sha256:dataset"), value = c(if (is.null(rec$run_status)) "ok" else rec$run_status, sh(f), "node1", "dsha")), paste0(f, ".run.tsv"))
  f
}
stored <- function(beta_, extra = list()) c(list(map = mapf("a", 1), x0 = c(a = 1), start_share = 1, engine = list(build = list(build_id = kbuild), test_override = FALSE), q = list(), status = stats::setNames(rep("ok", 3), hz),
                                              run_status = "ok", message = "", seeds = useeds, beta_forecast = beta_), extra)
fk <- put(m_rel, "karst", "k1", stored(beta)); ft <- put(m_rel, "ref_true_landscape", "t1", stored(beta)); fn <- put(m_rel, "ref_neutral", "n1", stored(beta))
ref_id <- kn_run2_fc_id(uds, "ref_true_landscape", "both", "none")
rf <- kn_run2_out_file(m_dir, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit1", row_id = ref_id))
dir.create(dirname(rf), recursive = TRUE, showWarnings = FALSE); saveRDS(1, rf)
kn_run2_write_tsv(data.frame(item = c("status", "message"), value = c("error", "made up: no reference")), paste0(rf, ".run.tsv"))
# stored unit record: K0, T, N measured the same way (no target record: blank rows)
tg_msg <- "no target record: made up: no reference"
blank <- ka4u_units_blank(NA, tg_msg)
stm <- do.call(rbind, lapply(c("K0", "T", "N"), function(n) { b <- blank; b$member <- n; b }))
uf_dir <- file.path(m_dir, "a4_units_u1", "lit1"); dir.create(uf_dir, recursive = TRUE, showWarnings = FALSE)
uf <- file.path(uf_dir, "unit_row1.rds"); saveRDS(list(records = list(list(arm = "oracle", members = stm))), uf)
urow1 <- data.frame(task = 1L, row_id = kl2g_units_row_id(uds), kind = "units", purpose = KL2G$purpose_units, dataset_id = uds, rate_id = "lit1", main_set = "own_pool3", group = "iso", level = NA, event = "yes",
                    seeds = "old", generator = "abm_karst", base_seed = "1", condition_id = "c", design_id = "d", split = "development", beta_own = beta, k_root = m_rel, k_id = "k1", k_sha = sh(fk),
                    t_root = m_rel, t_id = "t1", t_sha = sh(ft), n_root = m_rel, n_id = "n1", n_sha = sh(fn), data_root = m_rel, target_root = m_rel, unit_root = m_rel, unit_row_id = "unit_row1", unit_sha = sh(uf), stringsAsFactors = FALSE)
utab <- file.path(mini, m_rel, "tasks_units.tsv"); kn_run2_write_tsv(urow1, utab)
root_rel2 <- "results_hpc/l2d/l2d_gap_20261225"; root2 <- file.path(mini, root_rel2)
urow_l <- as.list(urow1)
good_new <- function(member) {
  z <- new_rec(member, uds, useeds, c(urow1$k_sha, urow1$t_sha, urow1$n_sha))
  z$code_hash <- fc_hash; z
}
fc_of <- function(member) kn_run2_out_file(root2, list(kind = "forecast", method = member, rate_id = "lit1", row_id = kl2g_row_id(uds, member)))
put_new <- function(member, rec) {
  f <- fc_of(member); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(rec, f)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c(rec$run_status, sh(f))), paste0(f, ".run.tsv"))
}
units_run <- function() runR("kn_l2d_gap_units_Ver2.R", c(file.path(m_rel, "tasks_units.tsv"), "1"), env = c(paste0("KN_L2D_GAP_OUT=", shQuote(root2)), "KN_L2D_GAP_TAG=u1"))
unit_out <- file.path(root2, "units_u1", "lit1", paste0(urow1$row_id, ".rds"))
planted_units <- list(`test_override TRUE` = list(function(r) { r$engine$test_override <- TRUE; r }, "engine\\$test_override"),
                      `another code hash` = list(function(r) { r$code_hash <- strrep("0", 64); r }, "code_hash"),
                      `one other seed` = list(function(r) { r$engine$abm_seeds[1L] <- r$engine$abm_seeds[1L] + 1L; r }, "engine\\$abm_seeds"),
                      `another build` = list(function(r) { r$engine$build$build_id <- "buildB"; r }, "engine\\$build\\$build_id"),
                      `another rate` = list(function(r) { r$beta_forecast <- 3 * beta; r }, "beta_forecast"),
                      `another source sha` = list(function(r) { r$sources$sha256[1L] <- "zz"; r }, "sources"),
                      `recorded outcome with another code hash` = list(function(r) { r$engine <- NULL; r$q <- NULL; r$replicates <- NULL; r$status[] <- "x"; r$run_status <- "error"; r$code_hash <- "x"; r }, "code_hash"))
for (n in names(planted_units)) {
  unlink(file.path(root2, "forecasts"), recursive = TRUE); unlink(file.path(root2, "units_u1"), recursive = TRUE)
  for (mb in KL2G$members) put_new(mb, good_new(mb))
  put_new("Nmap", planted_units[[n]][[1L]](good_new("Nmap")))
  x <- units_run()
  check(sprintf("units script refuses a new record with %s", n), x$status != 0L && grepl(planted_units[[n]][[2L]], x$text) && grepl("new forecast record", x$text) && !file.exists(unit_out))
}
unlink(file.path(root2, "forecasts"), recursive = TRUE); unlink(file.path(root2, "units_u1"), recursive = TRUE)
for (mb in c("Tstart", "Tmap", "Nmap")) put_new(mb, good_new(mb))
oc <- good_new("Kfill"); oc$engine <- NULL; oc$q <- NULL; oc$replicates <- NULL; oc$x0 <- NULL; oc$status <- stats::setNames(rep("no start cell on K's map (no fill value)", 3), hz); oc$run_status <- "error"
put_new("Kfill", oc)
x <- units_run()
check("units script runs on right records and a recorded outcome", runR_ok(x) && file.exists(unit_out))
if (file.exists(unit_out)) {
  u <- readRDS(unit_out)
  check("its code hash is that of the Ver2 unit code", identical(u$code_hash, kl2gc_hash_files(mini, kl2gc_code_files("units"))))
  check("the Ver2 unit record passes the scorer's check", identical(kl2gc_unit_problems(u, urow_l, kl2gc_hash_files(mini, kl2gc_code_files("units"))), character(0)))
  check("four new members completed, one as an outcome", identical(u$state$run_status[match(KL2G$members, u$state$member)], c("ok", "ok", "ok", "error")))
}
unlink(file.path(root2, "forecasts", "Kfill"), recursive = TRUE); unlink(file.path(root2, "units_u1"), recursive = TRUE)
x <- units_run()
check("a member without a record is completed FALSE", runR_ok(x) && { u <- readRDS(unit_out); !u$state$completed[u$state$member == "Kfill"] && sum(u$state$completed) == 6L })

cat("## state and the pilot check (script level): failures, verification, absent rows\n")
n_ds <- 20L; pd <- sprintf("gaptest_p%02d", seq_len(n_ds))
prow <- function(member) data.frame(task = seq_len(n_ds), row_id = kl2g_row_id(pd, member), kind = "forecast", purpose = KL2G$purpose_fc, member = member, arm = "oracle", dataset_id = pd, rate_id = "lit1",
                                    main_set = rep(c("own_pool3", "cpl_str"), each = 10), split = "development", beta_own = beta, k_root = m_rel, k_id = "k1", k_sha = sh(fk), t_sha = sh(ft), n_sha = sh(fn), stringsAsFactors = FALSE)
pt_rel <- file.path(m_rel, "ptables"); pt <- file.path(mini, pt_rel); dir.create(pt, recursive = TRUE)
kk <- readRDS(fk)
put_stored_for <- function(d) { z <- kk; z$dataset_id <- d; z }
# one stored K record per planned data set
ks <- vapply(pd, function(d) { f <- put(m_rel, "karst", paste0("k_", d), put_stored_for(d), dataset_id = d); sh(f) }, "")
tabs_all <- c(KL2G$members, names(KL2G$remake))
for (mb in tabs_all) { z <- prow(mb); z$k_id <- paste0("k_", pd); z$k_sha <- unname(ks); kn_run2_write_tsv(z, file.path(pt, sprintf("tasks_l2d_gap_fc_%s.tsv", mb))) }
pil <- data.frame(dataset_id = pd[1:3], main_set = "own_pool3", hash = "h", remake = "yes", split = "development", stringsAsFactors = FALSE)
kn_run2_write_tsv(pil, file.path(pt, "l2d_gap_pilot.tsv"))
write_man <- function() { fl <- c(sprintf("tasks_l2d_gap_fc_%s.tsv", tabs_all), "l2d_gap_pilot.tsv"); kn_run2_write_tsv(data.frame(role = "output", file = fl, sha256 = vapply(file.path(pt, fl), sh, "")), file.path(pt, "l2d_gap_manifest.tsv")) }
write_man()
proot_rel <- "results_hpc/l2d/l2d_gap_20261226"; proot <- file.path(mini, proot_rel)
pfc <- function(member, d) kn_run2_out_file(proot, list(kind = "forecast", method = member, rate_id = "lit1", row_id = kl2g_row_id(d, member)))
pput <- function(member, d, rec, status = rec$run_status) { f <- pfc(member, d); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(rec, f); kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c(status, sh(f))), paste0(f, ".run.tsv")) }
pgood <- function(member, d) {
  i <- match(d, pd); z <- new_rec(member, d, kn_run2_seed(kn_run2_fc_seed_keys(d)), c(unname(ks[i]), sh(ft), sh(fn))); z
}
# Tstart: all 20 done (one of them an error): 1 of 20 = 5%. Tmap: 2 of 20 = 10%. Nmap: 1 missing + 1 error. Kfill: all done, one partial (not a failure).
for (d in pd) pput("Tstart", d, pgood("Tstart", d), if (d == pd[1]) "error" else "ok")
for (d in pd) pput("Tmap", d, pgood("Tmap", d), if (d %in% pd[11:12]) "error" else "ok")
for (d in pd[-1]) pput("Nmap", d, pgood("Nmap", d), "ok")
for (d in pd) pput("Kfill", d, pgood("Kfill", d), if (d == pd[2]) "partial" else "ok")
x <- runR("kn_l2d_gap_tables_Ver2.R", c("state", "--tables", pt_rel, "--root", proot_rel))
check("state runs", runR_ok(x))
check("state: 1 of 20 failed (exactly 5%) is not marked", grepl("Tstart all: 1 of 20 failed \\(5\\.000%\\)\n", paste0(x$text, "\n")))
check("state: 2 of 20 is marked ABOVE 5%", grepl("Tmap all: 2 of 20 failed \\(10\\.000%\\)  ABOVE 5%", x$text) && grepl("Tmap cpl_str: 2 of 10 failed", x$text) && grepl("Tmap own_pool3: 0 of 10 failed", x$text))
check("state: a missing record counts, partial does not", grepl("Nmap all: 1 of 20 failed", x$text) && grepl("Kfill all: 0 of 20 failed", x$text))
check("state: the rerun list says that its rows may still run", grepl("may still run", x$text))
ff <- list.files(file.path(proot, "state"), pattern = "^failed_", full.names = TRUE)
check("state writes the failed shares", length(ff) == 1L && nrow(kl2g_read_plain(ff)) >= 8L)
pc <- function(out) runR("kn_l2d_gap_tables_Ver2.R", c("pilot-check", "--tables", pt_rel, "--root", proot_rel, "--out", file.path(m_rel, out)))
unlink(pfc("Tmap", pd[2])); unlink(paste0(pfc("Tmap", pd[2]), ".run.tsv"))
x <- pc("pc1.tsv")
check("pilot check runs on right records", runR_ok(x))
check("pilot check: absent records are counted as absent (R4)", grepl("\\(absent\\)", x$text) && grepl("rows: 21; completed 10; absent 11; other 0", x$text))
p1 <- kl2g_read_table(file.path(mini, m_rel, "pc1.tsv"))
check("pilot check output: absent rows carry their state", sum(p1$state == "absent") == 11L)
bad_rec <- pgood("Kfill", pd[3]); bad_rec$engine$test_override <- TRUE; pput("Kfill", pd[3], bad_rec, "ok")
x <- pc("pc2.tsv")
check("pilot check refuses a record with test_override TRUE and writes nothing", x$status != 0L && grepl("engine\\$test_override", x$text) && !file.exists(file.path(mini, m_rel, "pc2.tsv")))
pput("Kfill", pd[3], pgood("Kfill", pd[3]), "ok")
bad_rec <- pgood("Kre", pd[1]); bad_rec$code_hash <- "x"; bad_rec$extra$remake <- list(a = TRUE); pput("Kre", pd[1], bad_rec, "ok")
x <- pc("pc3.tsv")
check("pilot check verifies the remake rows the same way", x$status != 0L && grepl("code_hash", x$text) && grepl("Kre", x$text))
unlink(pfc("Kre", pd[1])); unlink(paste0(pfc("Kre", pd[1]), ".run.tsv"))
bad_rec <- pgood("Tre", pd[1]); bad_rec$engine$build$build_id <- "other"; pput("Tre", pd[1], bad_rec, "ok")
x <- pc("pc4.tsv")
check("pilot check: the build of a remake row is checked against K's", x$status != 0L && grepl("build_id", x$text))

cat("## the scorer script (script level): refusals, the 5% rule, the sheet\n")
uhash <- kl2gc_hash_files(mini, kl2gc_code_files("units"))
srecs <- lapply(1:20, function(i) { u <- unit(600 + i, (i - 1) %% 8 + 1, i / 40, 0.1, 0.2); u$main_set <- if (i <= 10) "own_pool3" else "cpl_str"; u })
make_label <- function(name, recs, code = uhash, sources_ok = TRUE) {
  rel <- file.path(m_rel, "score", name, "l2d_gap_20261224"); lab <- file.path(mini, rel); tabs <- file.path(lab, "tables"); dir.create(tabs, recursive = TRUE, showWarnings = FALSE)
  tt <- do.call(rbind, lapply(seq_along(recs), function(i) data.frame(task = i, row_id = kl2g_units_row_id(recs[[i]]$dataset_id), dataset_id = recs[[i]]$dataset_id, rate_id = "lit1", split = "development",
                                                                     unit_sha = "su", k_sha = "sk", t_sha = "st", n_sha = "sn", stringsAsFactors = FALSE)))
  kn_run2_write_tsv(tt, file.path(tabs, "tasks_l2d_gap_units.tsv"))
  kn_run2_write_tsv(data.frame(role = "output", file = "tasks_l2d_gap_units.tsv", sha256 = sh(file.path(tabs, "tasks_l2d_gap_units.tsv"))), file.path(tabs, "l2d_gap_manifest.tsv"))
  for (i in seq_along(recs)) {
    rec <- recs[[i]]; rec$code_hash <- code; rec$inputs <- c(stored_units = "su", target = "tg", K = "sk", T = if (sources_ok || i > 1L) "st" else "zz", N = "sn")
    f <- file.path(lab, "units_u1", "lit1", paste0(tt$row_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    saveRDS(rec, f); kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c("ok", sh(f))), paste0(f, ".run.tsv"))
  }
  list(rel = rel, lab = lab, tt = tt)
}
score <- function(L, extra = character(0)) runR("kn_l2d_gap_score_Ver2.R", c("--root", L$rel, "--tag", "u1", extra))
failing <- function(recs, idx, member = "Tmap", how = "error") {
  for (i in idx) { r <- recs[[i]]; j <- r$state$member == member; r$state$run_status[j] <- how; r$members$status[r$members$member == member] <- "engine error caught and recorded: x"; r$members$log_score[r$members$member == member] <- NA; recs[[i]] <- r }
  recs
}
sheet <- function(L) paste(readLines(file.path(L$lab, "score_u1", "gap_sheet.txt")), collapse = "\n")
L <- make_label("old_code", srecs, code = "old-unit-code")
x <- score(L)
check("the scorer refuses unit records of another code version", x$status != 0L && grepl("another code version", x$text) && !dir.exists(file.path(L$lab, "score_u1")))
L <- make_label("other_src", srecs, sources_ok = FALSE)
x <- score(L)
check("the scorer refuses a unit record from other stored records", x$status != 0L && grepl("inputs\\$T", x$text) && !dir.exists(file.path(L$lab, "score_u1")))
L <- make_label("exact5", failing(srecs, 1L))
x <- score(L)
check("1 of 20 failed (exactly 5%): the scorer runs", runR_ok(x) && dir.exists(file.path(L$lab, "score_u1")))
if (dir.exists(file.path(L$lab, "score_u1"))) {
  s_ <- sheet(L)
  check("the sheet names the plan, list, unit code and task table hashes", grepl(KL2G$plan_sha256, s_) && grepl(sh(lf), s_) && grepl(uhash, s_) && grepl(sh(file.path(L$lab, "tables", "tasks_l2d_gap_units.tsv")), s_))
  check("the score folder has the failures table and a manifest of all", all(file.exists(file.path(L$lab, "score_u1", c("gap_split.tsv", "gap_compare.tsv", "gap_failures.tsv", "gap_manifest.tsv")))))
  fl <- kl2g_read_plain(file.path(L$lab, "score_u1", "gap_failures.tsv"))
  check("the failures table: Tmap 1 of 20, not above; own_pool3 1 of 10 above and marked", fl$above_5pct[fl$member == "Tmap" & fl$set == "all"] == "no" && fl$above_5pct[fl$member == "Tmap" & fl$set == "own_pool3"] == "yes" && grepl("own_pool3: 1 of 10 failed.*ABOVE 5%", x$text))
  spl <- readLines(file.path(L$lab, "score_u1", "gap_split.tsv"), n = 1L)
  check("the split table of the script has the left-out column", grepl("\tn_resamples_left_out$", spl))
  check("the scorer runs once", { y <- score(L); y$status != 0L && grepl("runs once", y$text) })
  Lo <- make_label("first_version", failing(srecs, 1L))
  y <- runR("kn_l2d_gap_score.R", c("--root", Lo$rel, "--tag", "u1"))
  tsv <- c("gap_split.tsv", "gap_compare.tsv", "gap_losses.tsv", "gap_member_losses.tsv", "gap_units.tsv")
  rdt <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character", na.strings = character(0))
  check("the first scorer script and Ver2 write the same numbers on the same made-up label", runR_ok(y) && all(vapply(tsv, function(n) {
    a <- rdt(file.path(Lo$lab, "score_u1", n)); b <- rdt(file.path(L$lab, "score_u1", n)); all(names(a) %in% names(b)) && identical(a, b[names(a)]) }, TRUE)))
}
L <- make_label("above5", failing(srecs, c(1L, 12L)))
x <- score(L)
check("2 of 20 failed (10%): refused without a decision", x$status != 0L && grepl("more than 5% failures.*Tmap", x$text) && !dir.exists(file.path(L$lab, "score_u1")) && !length(list.files(L$lab, pattern = "^score_")))
writeLines("made-up decision", file.path(mini, m_rel, "decision.txt"))
x <- score(L, c("--tao-decision", file.path(m_rel, "decision.txt")))
check("with --tao-decision it runs and the sheet names the file's sha256", runR_ok(x) && grepl(sh(file.path(mini, m_rel, "decision.txt")), sheet(L)) && grepl("above 5%: yes", sheet(L)))
L <- make_label("nofile", failing(srecs, c(1L, 12L)))
x <- score(L, c("--tao-decision", file.path(m_rel, "no_such_file.txt")))
check("a missing decision file is refused", x$status != 0L && grepl("decision file", x$text))
# a member not completed at all counts as failed, and needs the outcomes table as well
r6 <- failing(srecs, 1L)
for (i in 2:3) { r <- r6[[i]]; r$state$completed[r$state$member == "Nmap"] <- FALSE; r$state$run_status[r$state$member == "Nmap"] <- NA; r$members$status[r$members$member == "Nmap"] <- "missing"; r$members$log_score[r$members$member == "Nmap"] <- NA; r6[[i]] <- r }
L <- make_label("outcomes", r6)
x <- score(L)
check("... a planned record neither completed nor an outcome still refuses", x$status != 0L && grepl("neither completed nor recorded as an outcome: Nmap", x$text))
kn_run2_write_tsv(data.frame(dataset_id = c(r6[[2]]$dataset_id, r6[[3]]$dataset_id), member = "Nmap", class = KA4S$classes_final[1]), file.path(mini, m_rel, "outcomes.tsv"))
x <- score(L, c("--outcomes", file.path(m_rel, "outcomes.tsv")))
check("... and with the outcome recorded, 2 of 20 without a record refuse on the 5% rule", x$status != 0L && grepl("more than 5% failures.*Nmap", x$text))
writeLines(c(keep, keep[1L]), lf)
L <- make_label("bad_list", srecs); x <- score(L)
check("the scorer refuses a changed code list", x$status != 0L && grepl("differs from the sha256", x$text))
writeLines(keep, lf)

unlink(tmp, recursive = TRUE)
cat(sprintf("test_l2d_gap_Ver2: %d passed, %d failed\n", N_PASS, N_FAIL))
quit(status = if (N_FAIL) 1L else 0L)
