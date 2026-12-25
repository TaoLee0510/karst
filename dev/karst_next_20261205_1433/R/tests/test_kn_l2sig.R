# Tests of L2-SIG (brief briefs/L2_SIG.md): R/kn_l2sig_lib.R and R/kn_l2sig.R.
#   Rscript R/tests/test_kn_l2sig.R        (from anywhere; about a minute; one R child process at a time)
# Every record here is CONSTRUCTED: truth objects (22 chromosomes, one driver chromosome), L2-S and L2-T fit records in the
# formats of design/RECORD_SPEC.md 14, their run records, and two task tables with a `split` column, all written under a
# temporary folder (KN_OUT). Ids are made up ("l2sigtest-..."). No population, data set, fit or record of the study is read.
# The child process is the runner itself (it installs both guards).
# Section 1: the pure functions; section 2: the pooled test on constructed statistics (a planted strong driver gives power
# near 1 at n = 1; a null-only set gives the target rate); section 3: the runner end to end on constructed records.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "l2sig_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))                   # kn_guard first
suppressPackageStartupMessages(library(digest))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_l2sig_lib.R"))
kn_split_guard_start()                                             # last setup step
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", na.strings = "NA")
sha <- function(f) digest::digest(file = f, algo = "sha256")
NC <- 22L

# constructed records ------------------------------------------------------------------------------------------------------
s_record <- function(vals, ds = "l2sigtest-x", variant = "L2-S-cal", status = "ok", stop_reason = "the statistic is not above the threshold", T = 3) {
  o <- order(-vals, seq_along(vals)); top <- o[1:3]
  st <- data.frame(stage = 1L, S_before = "", chromosome = top[1L], R = vals[top[1L]], R1 = vals[top[1L]], chromosome1 = top[1L],
                   R2 = vals[top[2L]], chromosome2 = top[2L], R3 = vals[top[3L]], chromosome3 = top[3L], history = NA_real_, status = "ok",
                   message = NA_character_, convergence = 0L, min_eigen = 0.1, kappa1 = 0.9, kappa2 = 0.8, dof = 2L, T = T, eligible = TRUE,
                   moved = FALSE, refit_status = NA_character_, refit_message = NA_character_, seconds = 1, V_F = 0, V_G = 0, constant = 4.712798,
                   G_k0c = 0, stringsAsFactors = FALSE)
  list(dataset_id = ds, variant = variant, status = status, message = "",
       extra = list(l2 = list(form = "S", tau = Inf, max = 1L, moved = integer(0), n_moved = 0L, given = integer(0), chromosomes = integer(0),
                              T1 = T, dof1 = 2L, stop = stop_reason, constant = 4.712798, stages = st, scales = c(dosage = 0.01, curvature = 0.01))))
}
s_record_zero <- function(ds = "l2sigtest-x", variant = "L2-S-cal") {
  r <- s_record(rep(1, NC), ds, variant)
  r$extra$l2$stages <- r$extra$l2$stages[0L, , drop = FALSE]; r$extra$l2$stop <- KL2$stop_zero; r$extra$l2$T1 <- 0
  r
}
t_record <- function(vals, ds = "l2sigtest-x", variant = "L2-T-nu7", status = "ok") {
  r <- sqrt(vals)
  list(dataset_id = ds, variant = variant, status = status, message = "",
       extra = list(l2 = list(form = "T", nu = 7, table = data.frame(chromosome = seq_len(NC), pair = TRUE, r = r, weight = 9 / (7 + r^2)),
                              r_max = max(r), released = which(r > 5), n_released = sum(r > 5), scales = c(dosage = 0.01, curvature = 0.01))))
}
make_truth <- function(row, driver) {                     # 22 chromosomes: the modal karyotype (2 copies) and its 44 one-step neighbours
  K <- rbind(rep(2L, NC), do.call(rbind, lapply(seq_len(NC), function(c) { a <- rep(2L, NC); b <- a; a[c] <- 3L; b[c] <- 1L; rbind(a, b) })))
  n <- nrow(K); obs <- c(TRUE, rep(c(TRUE, FALSE), NC))
  rate <- 0.1 + ifelse(K[, driver] >= 3L, 0.05, 0)
  nodes <- data.frame(karyotype = apply(K, 1L, paste, collapse = "."), distance = ifelse(obs, 0L, 1L), count_t0 = ifelse(obs, 5, 0),
                      count_t1 = ifelse(obs, 5, 0), in_benchmark = TRUE, partner = FALSE, fitness = rate + 0.5, rate = rate,
                      multiplier = ifelse(K[, driver] >= 3L, 2, 1), dominant = NA_integer_, stringsAsFactors = FALSE)
  list(dataset_id = row$dataset_id, population_id = row$population_id, base_id = row$base_seed, base_seed = row$base_seed,
       condition_id = row$condition_id, set = "main", rate_level = row$rate_id, rate_id = row$rate_id, generator = row$generator,
       design_id = row$design_id, split = "development", beta_own = KR2$beta_levels[[row$rate_id]], group = km_group_of(row$condition_id),
       truth_valid = TRUE, truth_valid_scope = "test", scored_fit = TRUE, first_invalid_day = NA, component_class = NULL, patches_crossed = NA,
       last_training_day = 10, nodes = nodes, shell_sizes = NULL, n_partners = 0L, node_seed_key = paste0("nodes|", row$dataset_id))
}

# ---- 1. pure functions ----------------------------------------------------------------------------------------------------
cat("== 1. pure functions\n")
ok(identical(kl2_effect(c("MD-G0p8-chr-x2", "MD-J3P4g-chr-x1p3", "MD-G0p8-ctx-x2", "G-w0p2")), c("x2", "x1.3", NA, NA)) &&
     identical(kl2_background(c("MD-G0p8-chr-x2", "MD-J3P4g-chr-x1p3", "N-flat")), c("G0p8", "J3P4g", NA)), "effect and background from the condition id")
v <- c(1, 9, 3, 30, rep(0.5, NC - 4L))
f <- kl2_s_fields(s_record(v))
ok(f$usable && f$R1 == 30 && f$chromosome1 == 4L && f$R2 == 9 && f$chromosome2 == 2L && f$R3 == 3 && f$chromosome3 == 3L && f$candidate == 4L &&
     f$T1 == 3 && isTRUE(f$eligible1), "S fields: R1-R3, their chromosomes, the candidate and T1 of stage 1")
ok(identical(kl2_s_driver_rank(f, 2L), 2L) && is.na(kl2_s_driver_rank(f, 7L)), "driver rank 2 when among R1-R3; NA (censored) otherwise")
fz <- kl2_s_fields(s_record_zero())
ok(fz$usable && fz$all_zero && fz$R1 == 0 && fz$R3 == 0 && is.na(kl2_s_driver_rank(fz, 1L)), "a screen stopped with no R_j above 0: usable, every value 0")
r_nocov <- s_record_zero(); r_nocov$extra$l2$stop <- "the current fit has no finite covariance"
ok(!kl2_s_fields(r_nocov)$usable && grepl("no stage 1", kl2_s_fields(r_nocov)$reason), "no finite covariance: not usable")
ok(!kl2_s_fields(s_record(v, status = "error"))$usable && !kl2_s_fields(t_record(v))$usable && !kl2_s_fields(list(status = "ok"))$usable,
   "an error record, an L2-T record and a record without extra$l2 are not usable as S")
bad <- s_record(v); bad$extra$l2$stages$R2 <- 50
ok(!kl2_s_fields(bad)$usable && grepl("inconsistent", kl2_s_fields(bad)$reason), "R1-R3 out of order: not usable")
tf <- kl2_t_fields(t_record(v))
ok(tf$usable && isTRUE(all.equal(tf$r2, v)) && tf$nu == 7, "T fields: r^2 of every chromosome")
tb <- t_record(v); tb$extra$l2$table <- tb$extra$l2$table[-5L, ]
ok(!kl2_t_fields(tb)$usable && !kl2_t_fields(s_record(v))$usable, "T fields: a table without every chromosome, or an S record, is not usable")
trow <- list(dataset_id = "l2sigtest-a__T2-i11", population_id = "l2sigtest-a", base_seed = 1L, condition_id = "MD-G0p8-chr-x2", rate_id = "lit1",
             generator = "abm_karst", design_id = "T2-i11")
ok(identical(kl2_truth_drivers(list(truth = make_truth(trow, 7L))), 7L) && is.null(kl2_truth_drivers(list(truth = NULL))),
   "true driver chromosome from the truth object (km_edge_truth events)")
M <- kl2_s_matrix(data.frame(R1 = c(5, 0), chromosome1 = c(3L, NA), R2 = c(4, 0), chromosome2 = c(1L, NA), R3 = c(2, 0), chromosome3 = c(9L, NA), all_zero = c(FALSE, TRUE)))
ok(M$K[1, 3] == 5 && M$K[1, 9] == 2 && is.na(M$K[1, 2]) && all(M$K[2, ] == 0) && identical(M$b, c(2, 0)), "S matrix: known values, NA where censored, bound R3")
set.seed(1); Vi <- kl2_fill(M$K, M$b, rep(1L, 2000L), "imp")
ok(all(Vi[, 2] >= 0 & Vi[, 2] <= 2) && all(Vi[, 3] == 5), "imp: censored values in [0, R3], known values kept")
set.seed(2); big <- kl2_fill(matrix(NA_real_, 20000, 1), rep(1e6, 20000), seq_len(20000), "imp")
ok(abs(mean(big) - 2) < 0.1, sprintf("imp with a far bound is chi-square(2): mean %.3f (2)", mean(big)))
Vc <- kl2_fill(M$K, M$b, 1L, "cons", driver = c(2L, 2L)); Vo <- kl2_fill(M$K, M$b, 1L, "opt", driver = c(2L, 2L))
ok(Vc[1, 2] == 0 && Vc[1, 5] == 2 && Vo[1, 2] == 2 && Vo[1, 5] == 0, "cons: censored driver 0, others at R3; opt: the reverse")
set.seed(3); idx <- kl2_draw(rep(letters[1:10], each = 3), 500L, 10L)
ok(all(apply(idx, 1L, function(r) length(unique(rep(letters[1:10], each = 3)[r])) == 10L)), "draw: an n-set with n <= bases takes each base once")
set.seed(4); idx2 <- kl2_draw(rep(letters[1:4], each = 2), 200L, 8L)
ok(all(apply(idx2, 1L, function(r) max(table(rep(letters[1:4], each = 2)[r])) <= 2L)), "draw: n > bases reuses each base at most ceiling(n / bases) times")
Vt <- kl2_fill(M$K, M$b, 1:2, "top3", driver = c(2L, 2L))
ok(Vt[1, 3] == 5 && Vt[1, 9] == 2 && Vt[1, 2] == 0 && sum(Vt[1, ]) == 11 && all(Vt[2, ] == 0), "top3: known values kept, every censored value 0 (driver included)")
set.seed(5); bse <- rep(letters[1:4], each = 3); i8 <- kl2_draw(bse, 300L, 8L); i12 <- kl2_draw(bse, 300L, 12L)
ok(all(apply(i8, 1L, function(r) !anyDuplicated(r))) && all(apply(i12, 1L, function(r) !anyDuplicated(r) && all(table(bse[r]) == 3L))),
   "draw (F2): a reused base never repeats a data set while it has an unused one (n = 8 and 12 from 4 bases of 3 rows)")
i16 <- kl2_draw(bse, 300L, 16L)
ok(all(apply(i16, 1L, function(r) all(table(r) <= 2L) && length(unique(r)) == 12L)), "draw: past every row of a base, rows repeat only in the next cycle")
fa <- kl2_fold_a(rep(sprintf("s%02d", 1:9), each = 2), "k")
ok(length(unique(rep(sprintf("s%02d", 1:9), each = 2)[fa])) == 5L && identical(fa, kl2_fold_a(rep(sprintf("s%02d", 1:9), each = 2), "k")) &&
     !identical(fa, kl2_fold_a(rep(sprintf("s%02d", 1:9), each = 2), "other")), "folds: split by base, ceiling(bases / 2) in fold A, seeded by the key")
ok(identical(kl2_smallest_n(data.frame(n = c(1, 2, 5, 8), power = c(0.1, 0.3, 0.6, 0.9)), n_max = 5), c(5, NA)), "smallest n inside n_max only")
ok(kl2_threshold(1:100, 0.02) == 98 && abs(kl2_chisq_threshold(1) - stats::qchisq(0.98^(1 / 22), 2)) < 1e-12, "threshold: (a+1)-th largest; chi-square Sidak beside")
ok(identical(kl2_seed("a", "b"), kn_run2_seed("L2SIG|a|b")) && kl2_seed("a") != kl2_seed("b"), "seeds from SHA-256 of identity keys")
ok(identical(kl2_smallest_n(data.frame(n = c(1, 2, 5), power = c(0.1, 0.6, 0.9))), c(2, 5)) &&
     all(is.na(kl2_smallest_n(data.frame(n = c(1, 2), power = c(0.1, 0.2))))), "smallest n reaching 50% and 80%; NA when not reached")

# ---- 2. the pooled test on constructed statistics -------------------------------------------------------------------------
cat("== 2. pooled test (constructed statistics)\n")
set.seed(11)
nb <- 60L
nul_K <- matrix(stats::rchisq(nb * 2L * NC, 2), nb * 2L, NC)                       # null: every chromosome chi-square(2)
nul <- list(M = list(K = nul_K, b = rep(0, nrow(nul_K))), base = rep(sprintf("b%02d", seq_len(nb)), each = 2L))
nt <- kl2_null_cell(nul, "test|null", "exact", n_grid = c(1L, 3L, 8L), B_null = 4000L)
se <- sqrt(0.02 * 0.98 / 4000)
ok(all(abs(nt$false_rate_mc_same_pool - 0.02) < 4 * se + 0.01), sprintf("null-only: the false-detection rate of an independent resample of the pool is the target (%s)",
                                                                  paste(sprintf("%.4f", nt$false_rate_mc_same_pool), collapse = ", ")))
ok(all(nt$heldout_rate_ab <= 0.1 & nt$heldout_rate_ba <= 0.1) && all(abs((nt$heldout_rate_ab + nt$heldout_rate_ba) / 2 - 0.0275) < 0.0225) &&
     all(nt$fold_bases_a == 30L & nt$fold_bases_b == 30L) && all(nt$threshold_label == "0.02"),
   sprintf("null-only, held-out false rate (2 folds by base, 30 + 30 bases; honest, so above the in-pool rate) between 0.005 and 0.05 (%s); 60 bases: label 0.02",
           paste(sprintf("%.4f", (nt$heldout_rate_ab + nt$heldout_rate_ba) / 2), collapse = ", ")))
small <- list(M = .kl2_rows(nul$M, 1:40), base = nul$base[1:40])
ok(all(kl2_null_cell(small, "test|small", "exact", n_grid = 1L, B_null = 500L)$threshold_label == KL2$nominal_text), "a null cell of 20 bases is labelled nominal 0.02")
ok(all(abs(nt$null_rate_chisq - 0.02) < 0.015), sprintf("null-only, exact chi-square(2) data: the chi-square threshold gives about the target (%s)",
                                                       paste(sprintf("%.4f", nt$null_rate_chisq), collapse = ", ")))
drv <- sample.int(NC, nb * 2L, TRUE)
# a null-only "driver" set: the named chromosome has no signal -> it is the largest and above the threshold at most at the target rate
pn <- kl2_power_cell(list(M = nul$M, base = nul$base, driver = drv), nt, "test|chr|null", "exact", B_chr = 2000L)
ok(all(pn$power <= 0.02 + 0.01), sprintf("null-only driver set: power at most the target (%s)", paste(sprintf("%.4f", pn$power), collapse = ", ")))
strong <- nul_K; strong[cbind(seq_len(nrow(strong)), drv)] <- stats::rchisq(nrow(strong), 2, ncp = 120)
ps <- kl2_power_cell(list(M = list(K = strong, b = rep(0, nrow(strong))), base = nul$base, driver = drv), nt, "test|chr|strong", "exact", B_chr = 2000L)
ok(ps$power[ps$n == 1L] > 0.95 && identical(kl2_smallest_n(ps), c(1, 1)), sprintf("planted strong driver: power %.3f at n = 1", ps$power[ps$n == 1L]))
weak <- nul_K; weak[cbind(seq_len(nrow(weak)), drv)] <- stats::rchisq(nrow(weak), 2, ncp = 3)
pw <- kl2_power_cell(list(M = list(K = weak, b = rep(0, nrow(weak))), base = nul$base, driver = drv), nt, "test|chr|weak", "exact", B_chr = 2000L)
ok(pw$power[1] < 0.2 && pw$power[3] > pw$power[1] + 0.2, sprintf("weak driver: power rises with n (%s)", paste(sprintf("%.3f", pw$power), collapse = ", ")))
# driver columns differ between samples: the pooled set aligns them (a driver on a random chromosome per sample still pools)
ok(pw$driver_pooled_median[3] > 3 * pw$driver_pooled_median[1], "pooled driver value grows with n although the driver chromosome differs between samples")
# censored forms of the same weak data: cons <= opt at every n
top3 <- function(K) { o <- t(apply(K, 1L, function(x) order(-x)[1:3])); data.frame(R1 = K[cbind(seq_len(nrow(K)), o[, 1])], chromosome1 = o[, 1],
  R2 = K[cbind(seq_len(nrow(K)), o[, 2])], chromosome2 = o[, 2], R3 = K[cbind(seq_len(nrow(K)), o[, 3])], chromosome3 = o[, 3], all_zero = FALSE) }
Mn <- kl2_s_matrix(top3(nul_K)); Mw <- kl2_s_matrix(top3(weak))
pv <- lapply(c("cons", "imp", "opt"), function(ver) {
  ntv <- kl2_null_cell(list(M = Mn, base = nul$base), "test|null|S", ver, n_grid = c(1L, 3L, 8L), B_null = 2000L)
  kl2_power_cell(list(M = Mw, base = nul$base, driver = drv), ntv, "test|chr|S", ver, B_chr = 1000L)$power
})
ok(all(pv[[1]] <= pv[[3]] + 1e-12), sprintf("censored forms: power cons <= opt at every n (cons %s; imp %s; opt %s)",
                                            paste(sprintf("%.3f", pv[[1]]), collapse = ","), paste(sprintf("%.3f", pv[[2]]), collapse = ","), paste(sprintf("%.3f", pv[[3]]), collapse = ",")))
pv4 <- lapply(c("cons", "top3", "opt"), function(ver) {
  ntv <- kl2_null_cell(list(M = Mn, base = nul$base), "test|null|S", ver, n_grid = c(1L, 3L, 8L), B_null = 2000L)
  list(nt = ntv, pw = kl2_power_cell(list(M = Mw, base = nul$base, driver = drv), ntv, "test|chr|S", ver, B_chr = 1000L))
})
ok(all(pv4[[1]]$pw$power <= pv4[[2]]$pw$power + 1e-12 & pv4[[2]]$pw$power <= pv4[[3]]$pw$power + 1e-12) && identical(pv4[[2]]$nt$threshold, pv4[[3]]$nt$threshold),
   sprintf("same draws: power cons <= top3 <= opt at every n (top3 %s); top3 null threshold = opt null threshold",
           paste(sprintf("%.3f", pv4[[2]]$pw$power), collapse = ",")))
sub5 <- which(nul$base %in% sprintf("b%02d", 1:5))
p5 <- kl2_power_cell(list(M = .kl2_rows(Mw, sub5), base = nul$base[sub5], driver = drv[sub5]), pv4[[2]]$nt, "test|chr|S5", "top3", B_chr = 500L)
ok(all(p5$n_independent == 5L) && identical(p5$independent, p5$n <= 5) && identical(p5$independent_chr, p5$n <= 5),
   "independent range: n <= min(chr bases 5, null bases 60)")
lo <- kl2_loo(list(M = .kl2_rows(Mw, sub5), base = nul$base[sub5], driver = drv[sub5]), pv4[[2]]$nt, "test|chr|S5", "top3", B_chr = 300L)
ok(nrow(lo$n_level) == 2L && all(lo$power$loo_bases[lo$power$n <= 4] == 5L) && all(is.na(lo$power$loo_min[lo$power$n > 4])) &&
     all(lo$power$loo_min <= lo$power$loo_max, na.rm = TRUE), "leave-one-base-out: 5 ranges inside n <= 4, none beyond")
Ms <- kl2_s_matrix(top3(strong))
ntc <- kl2_null_cell(list(M = Mn, base = nul$base), "test|null|S", "cons", n_grid = 1L, B_null = 2000L)
ok(kl2_power_cell(list(M = Ms, base = nul$base, driver = drv), ntc, "test|chr|S", "cons", B_chr = 1000L)$power > 0.95,
   "planted strong driver, censored S statistic, conservative form: power near 1 at n = 1")
r1 <- kl2_null_cell(nul, "test|null", "exact", n_grid = 3L, B_null = 500L); r2 <- kl2_null_cell(nul, "test|null", "exact", n_grid = 3L, B_null = 500L)
ok(identical(r1, r2), "the same identity keys give the same numbers")
# repeated samples of one system
set.seed(12)
lands <- rep(sprintf("L%02d", 1:40), each = 3); eff <- stats::rnorm(40, 0, 2)[as.integer(factor(lands))]
xr <- data.frame(value = eff + stats::rnorm(120), cell = "c", group = "g", base = lands, landscape = lands, dataset = sprintf("d%03d", 1:120))
cr <- kl2_repeat_cor(xr)
ok(cr$cor_same_landscape > 0.6 && abs(cr$cor_different_base) < 0.15 && cr$n_eff_m10 < 3, sprintf("repeat correlation: same landscape %.2f, different base %.2f, n_eff(10) %.2f",
                                                                                                cr$cor_same_landscape, cr$cor_different_base, cr$n_eff_m10))
xr2 <- rbind(xr, transform(xr, cell = "c"))                                       # every data set twice (two arms): no self pairs
ok(kl2_repeat_cor(xr2)$pairs_same_landscape == 40L * (choose(6, 2) - 3L), "a data set is never paired with itself (40 x (15 - 3) pairs)")
set.seed(13)
x0 <- data.frame(value = stats::rnorm(120), cell = "c", group = "g1", base = lands, landscape = lands, dataset = sprintf("d%03d", 1:120))
x2a <- rbind(x0, transform(x0, group = "g2", cell = "c2"))                         # each data set in two arms, no landscape effect
ok(abs(kl2_repeat_cor(x2a)$icc_landscape) < 0.15 && kl2_repeat_cor(x2a)$n_landscapes == 80L,
   sprintf("ICC within groups (F5): one data set in two arms does not make a landscape effect (ICC %.3f)", kl2_repeat_cor(x2a)$icc_landscape))

# ---- 3. the runner on constructed records ----------------------------------------------------------------------------------
cat("== 3. runner end to end (constructed records)\n")
run2 <- file.path(tmp_out, "run2"); tdir <- file.path(tmp_out, "tables"); dir.create(tdir, recursive = TRUE)
write_rec <- function(obj, file, status = "ok") {
  kn_run2_atomic_rds(obj, file)
  kn_run2_write_tsv(kn_run2_info(row_id = basename(file), status = status, result_sha256 = sha(file)), paste0(file, ".run.tsv"))
}
bases <- 1:16; ivs <- c(i11 = 11, i70 = 70)
mk <- function(cond) do.call(rbind, lapply(bases, function(b) do.call(rbind, lapply(names(ivs), function(z) {
  pid <- sprintf("l2sigtest-%s-S%d-lit1", gsub("[^A-Za-z0-9]", "", cond), b)
  data.frame(dataset_id = paste0(pid, "__T2-", z), population_id = pid, base_seed = 100L + b, condition_id = cond, set = "main", rate_id = "lit1",
             generator = "abm_karst", design_id = paste0("T2-", z), split = "development", cutoff_day = 10, n_tp = 2L, interval_days = ivs[[z]],
             depth = 200, group = km_group_of(cond), stringsAsFactors = FALSE)
}))))
dsn <- rbind(mk("G-w0p2"), mk("N-flat")); dsc <- rbind(mk("MD-G0p8-chr-x2"), mk("MD-J3P4g-chr-x1p3"))
rows <- function(d, purpose, arm, variant) {
  data.frame(task = NA_integer_, row_id = kn_run2_fit_id_for(d$dataset_id, "karst", arm, variant, d$rate_id), kind = "fit", purpose = purpose,
             d[, c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day")],
             n_tp = 2L, method = "karst", arm = arm, variant = variant, interval_days = d$interval_days, depth = d$depth, group = d$group, stringsAsFactors = FALSE)
}
arms <- c("default", "oracle")
cal <- do.call(rbind, c(lapply(arms, function(a) rows(dsn, "CAL-S", a, "L2-S-cal")), lapply(arms, function(a) rows(dsn, "CAL-T", a, "L2-T-nu7"))))
d8 <- do.call(rbind, c(lapply(arms, function(a) rows(dsn, "D8-null", a, "L2-S")), lapply(arms, function(a) rows(dsc, "D8-gain", a, "L2-S")),
                       lapply(arms, function(a) rows(dsc, "D8-gain", a, "L2-T-nu7"))))
cal$task <- seq_len(nrow(cal)); d8$task <- seq_len(nrow(d8))
# one sealed-looking row would be refused by the guard; here a row of split "confirmation" with a made-up id must simply be left out
extra <- cal[1L, ]; extra$split <- "confirmation"; extra$row_id <- "l2sigtest-hidden__fit__karst__default__L2-S-cal"; extra$dataset_id <- "l2sigtest-hidden"
cal_t <- rbind(cal, extra)
cal_file <- file.path(tdir, "tasks_l2sig_cal.tsv"); d8_file <- file.path(tdir, "tasks_l2sig_d8.tsv")
kn_run2_write_tsv(cal_t, cal_file); kn_run2_write_tsv(d8, d8_file)
set.seed(21)
drivers <- stats::setNames(sample.int(NC, length(bases), TRUE), as.character(100L + bases))     # one driver chromosome per base landscape
null_vals <- function() stats::rchisq(NC, 2)
chr_vals <- function(d, x2) { v <- stats::rchisq(NC, 2); v[d] <- stats::rchisq(1, 2, ncp = if (x2) 150 else 0.5); v }
rowfile <- function(r) kn_run2_out_file(run2, r)
skip_missing <- c(3L, 130L)                                                        # rows left without a record (counted as missing)
cal_vals <- list()                                                                 # CAL-S values per (data set, arm): D8-null repeats them
for (i in seq_len(nrow(cal))) {
  r <- cal[i, ]; if (i %in% skip_missing) next
  v <- null_vals(); if (r$variant == "L2-S-cal") cal_vals[[paste(r$dataset_id, r$arm)]] <- if (i == 7L) "zero" else v
  rec <- if (r$variant == "L2-S-cal") { if (i == 7L) s_record_zero(r$dataset_id, r$variant) else s_record(v, r$dataset_id, r$variant) } else t_record(v, r$dataset_id, r$variant)
  if (i == 9L) rec$status <- "error"
  write_rec(rec, rowfile(r), status = rec$status)
}
for (i in seq_len(nrow(d8))) {
  r <- d8[i, ]
  if (r$purpose == "D8-null") { cv <- cal_vals[[paste(r$dataset_id, r$arm)]]
    rec <- if (identical(cv, "zero")) s_record_zero(r$dataset_id, r$variant) else s_record(if (is.null(cv)) null_vals() else cv, r$dataset_id, r$variant) } else {
    d <- drivers[[as.character(r$base_seed)]]; vals <- chr_vals(d, grepl("x2$", r$condition_id))
    rec <- if (r$variant == "L2-S") s_record(vals, r$dataset_id, r$variant) else t_record(vals, r$dataset_id, r$variant)
  }
  write_rec(rec, rowfile(r), status = rec$status)
}
for (i in seq_len(nrow(dsc))) {
  r <- dsc[i, ]; tr <- make_truth(r, drivers[[as.character(r$base_seed)]])
  write_rec(list(dataset_id = r$dataset_id, row_id = paste0(r$dataset_id, "__truth"), status = "ok", message = "", truth = tr),
            kn_run2_out_file(run2, list(kind = "truth", method = "truth", rate_id = r$rate_id, row_id = paste0(r$dataset_id, "__truth"))))
}
child <- function(a) {
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_l2sig.R"), a), stdout = TRUE, stderr = TRUE,
                                env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out))))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
r <- child(c("--label", "l2sig_v1", "--cal", cal_file, "--d8", d8_file, "--b-null", "1000", "--b-chr", "400"))
if (r$status != 0L) cat(paste0("   | ", utils::tail(r$out, 15)), sep = "\n")
ok(r$status == 0L, "the runner ends with exit 0 on constructed records")
od <- file.path(run2, "l2sig", "l2sig_v1")
outs <- c("rows_S.tsv", "rows_T.tsv", "null_thresholds.tsv", "null_rate_by_rate.tsv", "power.tsv", "smallest_n.tsv", "signal.tsv", "correlation.tsv", "checks.txt", "inputs.tsv")
ok(all(file.exists(file.path(od, outs))), "every output file is written")
if (all(file.exists(file.path(od, outs)))) {
  S <- rd(file.path(od, "rows_S.tsv")); P <- rd(file.path(od, "power.tsv")); SN <- rd(file.path(od, "smallest_n.tsv")); chk <- readLines(file.path(od, "checks.txt"))
  cat(paste0("   | ", chk), sep = "\n")
  ok(!any(grepl("hidden", S$dataset_id)) && nrow(S) == sum(cal$variant == "L2-S-cal") + sum(d8$variant == "L2-S" & d8$purpose == "D8-gain"),
     "rows_S: the development rows only (the confirmation row is left out), CAL-S null + D8-gain chr")
  ok(any(grepl("CAL-S null.*planned +128 .*missing +1", chk)) && any(grepl("CAL-T null.*missing +1", chk)), "checks: rows planned, read and missing")
  ok(any(grepl("every R_j 0.*null 1", chk)) && sum(S$reason == "record status is not ok") == 1L, "checks: the all-zero row is usable, the error row is not")
  chrS <- S[S$role == "chr" & S$use, ]
  ok(all(chrS$driver == drivers[as.character(chrS$base_seed)]), "rows_S: the true driver from the truth object")
  x2 <- chrS[chrS$effect == "x2", ]
  ok(mean(x2$driver_rank %in% 1L) > 0.95, sprintf("rows_S: the planted x2 driver ranks first in %.0f%% of rows", 100 * mean(x2$driver_rank %in% 1L)))
  p1 <- P[P$main & P$effect == "x2" & P$n == 1L, ]; pT <- P[P$stat == "T" & P$null_scope == "C1" & P$interval != "all" & P$effect == "x2" & P$n == 1L, ]
  ok(nrow(p1) == 4L && all(p1$stat == "S" & p1$version == "top3" & p1$null_scope == "C1") && all(p1$power > 0.9) && nrow(pT) == 4L && all(pT$power > 0.9),
     sprintf("power: main rows = S / top3 / C1 (2 arms x 2 intervals); the planted x2 driver gives power near 1 at n = 1 (S min %.3f, T min %.3f)", min(p1$power), min(pT$power)))
  ok(all(SN$n_50[SN$main & SN$effect == "x2"] == 1) && all(c("n_50", "n_80", "n_independent", "n_50_extrapolation", "n_80_extrapolation", "n_50_loo_min",
                                                             "n_80_loo_max", "power_at_n_independent", "main") %in% names(SN)), "smallest n: 1 for the planted driver; the F2 columns")
  ok(all(SN$n_independent[SN$main] == 16L) && all(SN$null_bases_shared_with_chr[SN$main] == 16L) && all(!is.na(P$power_loo_min[P$main & P$n <= 15])) &&
       all(is.na(P$power_loo_min[!P$main])), "independent range 16 (16 chr and 16 null bases, keyed by base seed); leave-one-base-out on the main rows only")
  nt <- rd(file.path(od, "null_thresholds.tsv"))
  ok(all(nt$threshold_label == KL2$nominal_text) && all(c("heldout_rate_ab", "heldout_rate_ba", "null_bases", "false_rate_mc_same_pool") %in% names(nt)) &&
       all(nt$null_bases[nt$null_scope == "C1"] == 16L) && all(is.na(nt$heldout_rate_ab[nt$n > 8])) && all(!is.na(nt$heldout_rate_ab[nt$n <= 8])),
     "null cells: 16 distinct bases (two conditions share base seeds), labelled nominal; held-out rates inside n <= 8 (folds of 8 bases) only")
  ok("split" %in% names(S) && all(S$split == "development") && any(grepl("stage-1 reproducibility: .* -> reproducible", chk)) && all(P$stage1_reproducible) &&
       any(grepl("carries that label", chk)) && any(grepl("NOT the fixed defaults", chk)), "checks: split column (F8); stage 1 reproducible; label and fixed-B statements (F6)")
  summ <- c("null_thresholds.tsv", "power.tsv", "smallest_n.tsv", "signal.tsv", "correlation.tsv")
  idcols <- unlist(lapply(summ, function(f) grep("^(chromosome[0-9]*|driver|candidate|moved|released|r2_c[0-9]+)$", names(rd(file.path(od, f))), value = TRUE)))
  ok(!length(idcols) && !any(grepl("chromosome1|chromosome2|chromosome3", chk)), "summaries carry no chromosome identity")
  cor <- rd(file.path(od, "correlation.tsv"))
  ok(nrow(cor) > 0L && all(c("cor_same_landscape", "cor_different_base", "n_eff_m10") %in% names(cor)), "correlation table written")
}
for (i in which(d8$purpose == "D8-null")[1:5]) { rr <- d8[i, ]; write_rec(s_record(null_vals(), rr$dataset_id, rr$variant), rowfile(rr)) }   # up to 5 of 126 differ
r4 <- child(c("--label", "t3", "--cal", cal_file, "--d8", d8_file, "--b-null", "300", "--b-chr", "200"))
if (r4$status == 0L) { chk4 <- readLines(file.path(run2, "l2sig", "t3", "checks.txt")); P4 <- rd(file.path(run2, "l2sig", "t3", "power.tsv")) }
ok(r4$status == 0L && any(grepl("stage 1 not reproducible", chk4)) && all(!P4$stage1_reproducible) && any(grepl("this run is beside", chk4)),
   "up to 5 of 126 stage-1 rows differ: 'stage 1 not reproducible', every summary row flagged; another label is beside")
r2 <- child(c("--label", "l2sig_v1", "--cal", cal_file, "--d8", d8_file))
ok(r2$status != 0L && any(grepl("never overwritten", r2$out)), "a second run with the same label is refused")
r3 <- child(c("--label", "bad/label", "--cal", cal_file, "--d8", d8_file))
ok(r3$status != 0L, "a label with a path character is refused")
w <- suppressWarnings(system2("bash", c(file.path(study, "hpc", "l2sig_job_submit.sh"), "--dry-run", "--", "--label", "x", "--cal", "t/tasks_d5_cal.tsv",
                                        "--d8", "t/tasks_d5_d8.tsv", "--b-null", "100"), stdout = TRUE, stderr = TRUE))
ok(!is.null(attr(w, "status")) && any(grepl("refused: --b-null", w)), "the wrapper refuses --b-null (F6; refused before env.sh, nothing else runs)")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
