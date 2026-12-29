# test_l2d_gap.R -- tests of plan L2d-GAP that need no simulator: the member logic (with a stand-in engine), the refusals, the pilot draw and the scorer on made-up units. A new file.
#   Rscript R/tests/test_l2d_gap.R        (writes only below results_local/l2d_gap/test_tmp_<pid>)
# The tests with the real engine are R/tests/test_l2d_gap_hpc.R. Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
ka4u_code_files <- function(mode = "units") character(0)   # as R/kn_l2d_gap_score.R: the score lib renames this function of Amendment 4's units script
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_e2_forecast.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R",
            "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "kn_l2d_gap_score_lib.R")) source(file.path(KN_STUDY, "R", f))
kl2g_guard(KN_STUDY)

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
put_record <- function(root, method, row_id, rec, dataset_id = ds) {
  f <- kn_run2_out_file(file.path(tmp, root), list(kind = "forecast", method = method, rate_id = "lit1", row_id = row_id))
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

cat("## the scorer script on a made-up label\n")
cells <- file.path(KN_STUDY, KL2G$truth_cells)
if (file.exists(cells)) {
  lab_rel <- file.path(tmp_rel, "score", "l2d_gap_20261224"); lab <- file.path(KN_STUDY, lab_rel); tabs <- file.path(lab, "tables"); dir.create(tabs, recursive = TRUE, showWarnings = FALSE)
  tt <- do.call(rbind, lapply(seq_along(recs), function(i) data.frame(task = i, row_id = kl2g_units_row_id(recs[[i]]$dataset_id), dataset_id = recs[[i]]$dataset_id, rate_id = "lit1", split = "development", stringsAsFactors = FALSE)))
  kn_run2_write_tsv(tt, file.path(tabs, "tasks_l2d_gap_units.tsv"))
  kn_run2_write_tsv(data.frame(role = "output", file = "tasks_l2d_gap_units.tsv", sha256 = kn_run2_sha256(file.path(tabs, "tasks_l2d_gap_units.tsv"))), file.path(tabs, "l2d_gap_manifest.tsv"))
  put_unit <- function(i, rec) {
    f <- file.path(lab, "units_u1", "lit1", paste0(tt$row_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    saveRDS(rec, f); kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c("ok", kn_run2_sha256(f))), paste0(f, ".run.tsv"))
  }
  score <- function(extra = character(0)) {
    o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(KN_STUDY, "R", "kn_l2d_gap_score.R")), "--root", shQuote(lab_rel), "--tag", "u1", extra), stdout = TRUE, stderr = TRUE))
    list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
  }
  for (i in 1:5) put_unit(i, recs[[i]])
  x <- score(); check("the scorer refuses while a unit record is missing", x$status != 0L && grepl("unit record missing", x$text))
  r6 <- recs[[6]]; r6$state$completed[r6$state$member == "Tmap"] <- FALSE; r6$members$status[r6$members$member == "Tmap"] <- "missing"; r6$members$log_score[r6$members$member == "Tmap"] <- NA
  put_unit(6, r6)
  x <- score(); check("... and while a planned record is neither completed nor an outcome", x$status != 0L && grepl("neither completed nor recorded as an outcome: Tmap", x$text))
  of <- file.path(tmp_rel, "outcomes.tsv")
  kn_run2_write_tsv(data.frame(dataset_id = r6$dataset_id, member = "Tmap", class = KA4S$classes_final[1]), file.path(KN_STUDY, of))
  x <- score(c("--outcomes", shQuote(of)))
  if (x$status != 0L) cat(x$text, "\n")
  check("with the outcome recorded it runs", x$status == 0L && dir.exists(file.path(lab, "score_u1")))
  check("the score folder holds the tables and a manifest", all(file.exists(file.path(lab, "score_u1", c("gap_split.tsv", "gap_compare.tsv", "gap_losses.tsv", "gap_member_losses.tsv", "gap_units.tsv", "gap_sheet.txt", "gap_manifest.tsv")))))
  x <- score(c("--outcomes", shQuote(of))); check("it runs once", x$status != 0L && grepl("runs once", x$text))
} else cat("SKIP the scorer script: the cells file is not in this copy\n")

unlink(tmp, recursive = TRUE)
cat(sprintf("test_l2d_gap: %d passed, %d failed\n", N_PASS, N_FAIL))
quit(status = if (N_FAIL) 1L else 0L)
