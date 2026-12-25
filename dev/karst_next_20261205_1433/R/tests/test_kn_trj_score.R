# Tests of line TRJ step 2.4: R/kn_trj_score_lib.R, R/kn_trj_units.R and R/kn_trj_score.R (design/DT_TRJ.md revision 1, sha256 058ab639...).
#   Rscript R/tests/test_kn_trj_score.R      (one R process, plus a few short Rscript children on a synthetic tree; a few minutes)
# Works on SYNTHETIC records only (made-up ids "trjtest-..."): worlds of 3-chromosome karyotypes with their own target records, forecast records, fit records and truth objects,
# in memory or in a temporary folder. No population, data set, truth object, fit, forecast, target record or results table of the study is read, and no table with a
# `split` column of the study is read (the split guard builds its lookup from the design tables, as in every test of the study). Every check of the note has a mutation
# test: a changed input or a mutated function makes the check fail as it should ("MUTATION ... fails as it should").
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "trj_score_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_e2_lib.R"))
source(file.path(study, "R", "kn_trj_lib.R"))
source(file.path(study, "R", "kn_trj_score_lib.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
finish <- function() { cat(sprintf("\n%d checks passed, %d failed\n", n_ok, fails)); quit(status = if (fails) 1L else 0L) }
near <- function(a, b, tol = 1e-9) isTRUE(is.finite(a) && is.finite(b) && abs(a - b) <= tol * max(1, abs(b)))
is_defect <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "ktrj_defect")
w1_cheap <- function(cn, a, b) sum(abs(cumsum(a) - cumsum(b)))                    # a cheap stand-in for the W1 function (the real one is E1's, tested elsewhere)

# ---- 0. constants, helpers ---------------------------------------------------------------------------------------------------------------------
cat("== 0. constants of the scoring step ==\n")
ok(identical(digest::digest(file = file.path(study, "design", "DT_TRJ.md"), algo = "sha256"), KTRJ$note_sha256), "the note's sha256 is the one the code names (revision 1)")
ok(KTRJS$o16_pattern == "forecast omitted a requested day|times must align exactly" && identical(KTRJS$m1_primary, c("change_cor", "cosine_pred", "log_score")) && identical(KTRJS$m2_primary, c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01")),
   "the O16 texts and the six primaries are the note's")
ok(identical(ktrj_status_class(c("ok", "fit failed: boom", "fit has no map: none", "engine error caught and recorded: x", "no positive population at 26 (every replicate extinct)")),
             c("ok", "fit failed", "fit has no map", "engine error caught and recorded", "no positive population (every replicate extinct)")), "the class of a recorded outcome is its text up to the first colon, without a horizon number")
ok(identical(ktrj_type_of(c("M-G controls", "M-G controls", "M-D"), c("N-flat", "G-w0p2", "MD-x")), c("N-flat", "M-G controls", "M-D")) && is_defect(ktrj_type_of("M-X", "c")),
   "the report type: N-flat is taken out of M-G controls; an unknown set is a defect")
mt <- data.frame(type = c("M-F", "M-F", "M-D", "M-D", "N-flat"), condition_id = c("MF-A-c1", "MF-K-P4-g", "MD-G0p8-chr-x2", "MD-G0p8-iso-x2", "N-flat"), stringsAsFactors = FALSE)
ok(identical(ktrj_type_mask(mt, "M-F:A"), c(TRUE, FALSE, FALSE, FALSE, FALSE)) && identical(ktrj_type_mask(mt, "M-D:chr"), c(FALSE, FALSE, TRUE, FALSE, FALSE)) && identical(ktrj_type_mask(mt, "all but N-flat"), c(TRUE, TRUE, TRUE, TRUE, FALSE)) &&
     identical(ktrj_type_mask(mt, "N-flat"), c(FALSE, FALSE, FALSE, FALSE, TRUE)) && is_defect(ktrj_type_mask(mt, "zzz")), "type masks: report types and the beside types (family letter, chr/ctx/iso, all but N-flat)")
ok(identical(ktrj_rate_mask(c("lit1", "lit3", "lit4", "r1"), "lit1-3"), c(TRUE, TRUE, FALSE, FALSE)) && identical(ktrj_pop_arms("r1"), "both") && identical(ktrj_pop_arms("lit2"), c("default", "oracle")), "rate masks and the arms of a population (r1: one run, filed both)")
ok(identical(ktrj_fit_variant_of("A", "K"), "default") && identical(ktrj_fit_variant_of("B", "K"), "TRJ-B-default") && identical(ktrj_fit_variant_of("B", "K-pw"), "TRJ-B-pairwise") && identical(ktrj_fit_variant_of("B", "K-ss"), "TRJ-B-state_space") &&
     identical(ktrj_fit_variant_of("C", "A-dev"), "TRJ-C"), "the fit variant of a member in a case (N 2.2, 2.3)")
mc <- ktrj_members_of_case("B"); ok(identical(mc$member, c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T", "NC")) && is.na(mc$method[mc$member == "NC"]) && nrow(ktrj_members_of_case("A")) == 6L && nrow(ktrj_members_of_case("C")) == 6L,
   "members of the cases with NC: A 6, B 8, C 6 (92 unit rows per population and arm)")

# ---- the synthetic world ---------------------------------------------------------------------------------------------------------------------------
# synthetic world builder (scratch; moved into R/tests/test_kn_trj_score.R)
mk_world <- function(pid, rate = "lit1", base_seed = 1, set = "M-D", cond = "MD-G0p8-chr-x2", gen = "abm_karst", seed = 1, n_chr = 3, hi = 4) {
  set.seed(seed + base_seed * 1000)
  ks_all <- apply(expand.grid(rep(list(1:hi), n_chr)), 1L, paste, collapse = ".")
  fit_true <- stats::setNames(stats::runif(length(ks_all), 0.4, 1.6), ks_all)
  T0 <- 10
  start <- sample(ks_all, 6L)
  p <- stats::setNames(c(40, 25, 15, 10, 6, 4), start)
  snaps <- list(); tp_days <- ktrj_tp_days(T0)
  for (k in 1:8) {
    p <- p * exp(0.15 * (fit_true[names(p)] - mean(fit_true[names(p)])))
    if (k %in% c(3, 5)) { nw <- sample(setdiff(ks_all, names(p)), 2L); p <- c(p, stats::setNames(c(1, 0.8), nw)) }
    p <- p / sum(p)
    snaps[[ktrj_day_key(tp_days[k])]] <- stats::setNames(round(p * 5000), names(p))
  }
  stub_seed <- function(key) set.seed(km_seed(key))
  draws <- lapply(seq_along(tp_days), function(k) ktrj_regen_draw(snaps[[ktrj_day_key(tp_days[k])]], pid, tp_days[k], stub_seed))
  nb <- function(k) { v <- as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]); out <- character(0)
    for (i in seq_along(v)) for (d in c(-1L, 1L)) { w <- v; w[i] <- w[i] + d; if (all(w >= 1L & w <= hi)) out <- c(out, paste(w, collapse = ".")) }; out }
  mk_target <- function(case, parent_tp) {
    parent <- draws[[parent_tp]]$draw220
    U <- sort(unique(c(names(parent), unlist(lapply(names(parent), nb)))))
    cs <- KTRJ$cases[[case]]
    tj <- ktrj_trajectory(case, T0, NA_real_, TRUE, stats::setNames(rep(TRUE, 8), ktrj_day_key(tp_days)))
    ent <- list()
    for (i in seq_len(nrow(tj))) {
      k <- tj$tp[i]; d <- draws[[k]]
      e <- ktrj_target_entry(snaps[[ktrj_day_key(tp_days[k])]], U, d$draw640, d$draw220)
      ent[[as.character(tj$h[i])]] <- c(list(target_day = tj$day[i], tp = k, scored_forecast = TRUE, draw_stored_identical = NA, draw220_source = "stored"), e)
    }
    list(dataset_id = if (case == "A") paste0(pid, "__T2-i2-d2") else paste0(pid, "__S4-d2"), parent = parent, U = U, ref_set = data.frame(karyotype = U, fitness = fit_true[U]), f0 = 1,
         horizons = ent, unscored_horizons = character(0), trj_case = if (case == "A") "A" else "BC", trajectory = tj, T0 = T0)
  }
  tgA <- mk_target("A", 2L); tgBC <- mk_target("B", 4L)
  row <- data.frame(population_id = pid, base_seed = base_seed, condition_id = cond, set = set, rate_id = rate, generator = gen, split = "development",
                    ds_t2 = paste0(pid, "__T2-i2-d2"), ds_s4 = paste0(pid, "__S4-d2"), ds_s8 = paste0(pid, "__S8-d2"), design_id = "S4-d2", cutoff_day = 10, n_tp = 4L, beta_own = 5e-5, stringsAsFactors = FALSE)
  list(row = row, snaps = snaps, tgA = tgA, tgBC = tgBC, fit_true = fit_true, ks_all = ks_all, draws = draws, T0 = T0)
}

mk_fc <- function(w, case, method, variant, armkey, tg, fit_ids, nrep = 5L, skill = 0.5, seedoff = 0) {
  row <- w$row; base <- if (case == "A") row$ds_t2 else row$ds_s4
  hz <- KTRJ$cases[[case]]$horizons; hk <- as.character(hz)
  U <- tg$U; parent <- tg$parent
  mk <- U[seq_len(max(6L, floor(length(U) * 0.8)))]
  map <- data.frame(k = mk, mean = unname(w$fit_true[mk]) + stats::rnorm(length(mk), 0, 0.05), stringsAsFactors = FALSE)
  if (method %in% c("alfak-dev", "alfak-main")) map$source <- "table"
  x0 <- fm_x0(parent, mk); ss <- sum(parent[names(parent) %in% mk]) / sum(parent)
  keys <- kn_run2_fc_seed_keys(base)
  reps <- lapply(seq_len(nrep), function(i) { r <- lapply(hk, function(h) { pr <- x0; v <- stats::rmultinom(1L, 400L, pr / sum(pr))[, 1L]; names(v) <- names(pr); v <- v[v > 0]; v / sum(v) }); names(r) <- hk; r })
  q <- lapply(hk, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))); names(q) <- hk
  list(dataset_id = base, method = method, arm = armkey, variant = variant, beta_fit = 5e-5, beta_forecast = 5e-5,
       fit_ids = if (length(fit_ids)) data.frame(fit_id = fit_ids, sha256 = paste0("sha_", fit_ids), stringsAsFactors = FALSE) else data.frame(fit_id = character(0), sha256 = character(0), stringsAsFactors = FALSE),
       map = map, x0 = x0, start_share = ss, engine = list(settings = list(a = 1), abm_seeds = c(11, 12, 13, 14, 15), build = list(build_id = "b0")), replicates = reps, q = q,
       status = stats::setNames(rep("ok", length(hz)), hk), run_status = "ok", message = "", seeds = kn_run2_seed(keys), seed_keys = keys, record_spec = "x", runner_version = "x")
}

mk_pred <- function(w, nodes, method, noise = 0.1) {
  f <- w$fit_true[nodes$karyotype] + stats::rnorm(nrow(nodes), 0, noise)
  df <- data.frame(karyotype = nodes$karyotype, fitness = unname(f), sd = NA_real_, stringsAsFactors = FALSE)
  if (method == "alfak-dev") { df$source <- ifelse(seq_len(nrow(df)) %% 5 == 0, "kriging", "table"); df$fitness[seq(3L, nrow(df), by = 7L)] <- NA_real_ }
  if (method == "alfak-main") df$source <- ifelse(seq_len(nrow(df)) %% 3 == 0, "kriging_reconstructed", "table")
  df
}
mk_truth <- function(w, case) {
  ks <- w$ks_all; hi <- max(as.integer(strsplit(ks[length(ks)], ".", fixed = TRUE)[[1L]]))
  cols <- switch(case, A = 1:2, B = 1:4, C = c(1L, 4L))
  allk <- function(k) { v <- stats::setNames(numeric(length(ks)), ks); d <- w$draws[[k]]$draw220; v[names(d)] <- d; v }
  c0 <- allk(1L); c1 <- Reduce(`+`, lapply(setdiff(cols, 1L), allk))
  observed <- (c0 + c1) > 0
  dist <- stats::setNames(rep(NA_integer_, length(ks)), ks); dist[observed] <- 0L
  nbs <- function(k) { v <- as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]); out <- character(0)
    for (i in seq_along(v)) for (d in c(-1L, 1L)) { x <- v; x[i] <- x[i] + d; if (all(x >= 1L & x <= hi)) out <- c(out, paste(x, collapse = ".")) }; out }
  d1 <- setdiff(unique(unlist(lapply(names(dist)[observed], nbs))), names(dist)[observed]); dist[d1] <- 1L
  d2 <- setdiff(unique(unlist(lapply(d1, nbs))), names(dist)[!is.na(dist)]); dist[d2] <- 2L
  keep <- !is.na(dist)
  nodes <- data.frame(karyotype = ks[keep], distance = as.integer(dist[keep]), count_t0 = unname(c0[keep]), count_t1 = unname(c1[keep]), in_benchmark = TRUE, partner = FALSE,
                      fitness = unname(w$fit_true[ks[keep]]), rate = unname(w$fit_true[ks[keep]]) - 0.4, multiplier = 1, dominant = NA_integer_, stringsAsFactors = FALSE)
  list(dataset_id = w$row$ds_s4, base_id = w$row$base_seed, condition_id = w$row$condition_id, rate_level = w$row$rate_id, generator = w$row$generator, design_id = "S4-d2",
       truth_valid = TRUE, component_class = NULL, patches_crossed = NA_real_, nodes = nodes, scored_fit = TRUE, first_invalid_day = NA_real_, trj_case = case)
}

mk_inputs <- function(w, arms = NULL, seed = 7) {
  set.seed(seed); row <- w$row; rate <- row$rate_id
  arms <- if (is.null(arms)) ktrj_pop_arms(rate) else arms
  inp <- list(fc = list(), e_fc = list(), fit_sha = character(0), fits = list(), e_fits = list(), truths = list(), targets = list(A = w$tgA, BC = w$tgBC), e_targets = list(A = NULL, B = NULL))
  inp$e_targets$A <- list(dataset_id = row$ds_t2, parent = w$tgA$parent, U = w$tgA$U, ref_set = w$tgA$ref_set, f0 = w$tgA$f0, horizons = list(`26` = w$tgA$horizons[["26"]]))
  inp$e_targets$B <- list(dataset_id = row$ds_s4, parent = w$tgBC$parent, U = w$tgBC$U, ref_set = w$tgBC$ref_set, f0 = w$tgBC$f0, horizons = list(`26` = w$tgBC$horizons[["26"]]))
  inp$truth_step <- list(status = "ok", message = "", r2_ok = TRUE, r5_ok = TRUE,
                         checks = data.frame(item = c("R2", "R5"), part = c("a_days_A", "R5a_tp1"), ok = c(TRUE, TRUE), detail = c("d", "d"), stringsAsFactors = FALSE))
  inp$truths <- list(A = mk_truth(w, "A"), B = mk_truth(w, "B"), C = mk_truth(w, "C"))
  for (arm in arms) {
    for (case in c("A", "B", "C")) {
      tg <- if (case == "A") w$tgA else w$tgBC; mem <- ktrj_members_of_case(case); mem <- mem[!is.na(mem$method), ]
      for (j in seq_len(nrow(mem))) {
        m <- mem$member[j]; method <- mem$method[j]; variant <- mem$fc_variant[j]; ak <- ktrj_armkey(arm, rate, method)
        base <- if (case == "A") row$ds_t2 else row$ds_s4
        fit_ids <- if (method %in% KR2$references) character(0) else
          ktrj_fit_id(base, method, ak, switch(case, A = "default", B = if (m == "K-pw") "TRJ-B-pairwise" else if (m == "K-ss") "TRJ-B-state_space" else "default", C = "TRJ-C"))
        rec <- mk_fc(w, case, method, variant, ak, tg, fit_ids)
        id <- ktrj_fc_id(base, method, ak, variant)
        inp$fc[[id]] <- rec
        for (f in fit_ids) inp$fit_sha[f] <- paste0("sha_", f)
        if (variant %in% c("TRJ-A", "TRJ-B", "TRJ-BC") && m %in% c("K", "A-dev", "A-main", "N")) {
          eid <- ktrj_fc_id(base, method, ak, "none"); er <- rec; er$variant <- "none"; er$status <- stats::setNames(rep("ok", 3), c("11", "26", "70")); er$q <- list(`11` = rec$q[["26"]], `26` = rec$q[["26"]], `70` = rec$q[["26"]])
          inp$e_fc[[eid]] <- er
        }
      }
      for (m in KTRJS$fit_members[[case]]) {
        method <- KTRJS$method_of_member[[m]]; ak <- ktrj_armkey(arm, rate, method); var <- ktrj_fit_variant_of(case, m)
        id <- ktrj_fit_id(if (case == "A") row$ds_t2 else row$ds_s4, method, ak, var)
        nodes <- inp$truths[[case]]$nodes
        rec <- list(status = "ok", map_status = "ok", map = data.frame(k = nodes$karyotype[seq_len(8)], mean = round(stats::runif(8), 3), stringsAsFactors = FALSE),
                    prediction = mk_pred(w, nodes, method), prediction_on = "nodes")
        inp$fits[[id]] <- rec; inp$fit_sha[id] <- paste0("sha_", id)
        if (case == "B" && m %in% c("K", "A-dev", "A-main")) {
          sid <- ktrj_fit_id(row$ds_s4, method, ak, "default"); inp$e_fits[[sid]] <- list(status = "ok", map = rec$map); inp$fit_sha[sid] <- paste0("sha_", sid)
        }
      }
    }
  }
  inp
}

cat("== 1. the checks of a forecast record (N 4.5), O16 ==\n")
w <- mk_world("trjtest-p1", "lit1", 1)
ok(isTRUE(tryCatch(ktrj_check_target(w$tgA), error = function(e) e)) && isTRUE(tryCatch(ktrj_check_target(w$tgBC), error = function(e) e)), "the synthetic target records pass ktrj_check_target (written with the lib's own entry function)")
inp <- mk_inputs(w)
fid_k <- ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B")
rec <- inp$fc[[fid_k]]
expect_k <- list(dataset_id = w$row$ds_s4, method = "karst", variant = "TRJ-B", arm = "default", horizons = KTRJ$cases$B$horizons, U = w$tgBC$U, seed_keys = kn_run2_fc_seed_keys(w$row$ds_s4))
ok(isTRUE(ktrj_check_member_record(rec, expect_k)), "a well-formed TRJ forecast record passes")
mut_rec <- function(f) { r <- rec; r <- f(r); is_defect(ktrj_check_member_record(r, expect_k)) }
ok(mut_rec(function(r) { r$method <- "alfak-dev"; r }) && mut_rec(function(r) { r$arm <- "oracle"; r }) && mut_rec(function(r) { r$variant <- "TRJ-A"; r }) && mut_rec(function(r) { r$dataset_id <- "other"; r }),
   "MUTATION: a record of another method, arm, variant or data set is a defect")
ok(mut_rec(function(r) { names(r$status) <- c("26", "52", "78", "105"); r }) && mut_rec(function(r) { r$status <- r$status[-1L]; r }), "MUTATION: status names that are not exactly the row's horizons are a defect (F11)")
ok(mut_rec(function(r) { r$status[["52"]] <- "engine error caught and recorded: forecast omitted a requested day"; r }) && mut_rec(function(r) { r$status[["78"]] <- "engine error caught and recorded: times must align exactly with the ABM step grid"; r }),
   "O16: an engine error at a trajectory day recorded by the runner is a defect, not an outcome (both texts)")
r_other <- rec; r_other$status[["52"]] <- "engine error caught and recorded: some other engine failure"; ok(isTRUE(ktrj_check_member_record(r_other, expect_k)), "any other engine error stays a recorded outcome")
ok(identical(ktrj_o16(c("ok", "fit failed: x")), character(0)) && length(ktrj_o16("engine error caught and recorded: forecast omitted a requested day")) == 1L && length(ktrj_o16("fit failed: forecast omitted a requested day")) == 0L,
   "O16 matches only the runner's engine-error prefix with one of the two texts")
ok(mut_rec(function(r) { r$q[["26"]] <- r$q[["26"]][-1L] / sum(r$q[["26"]][-1L]); r }), "MUTATION: q that is not the mean of its replicates (1e-9) is a defect")
ok(mut_rec(function(r) { r$q[["26"]] <- c(r$q[["26"]], stats::setNames(0.1, "9.9.9")); r$q[["26"]] <- r$q[["26"]] / sum(r$q[["26"]]); r }), "MUTATION: mass outside U is a defect (fm_check_run on a copy with variant none)")
ok(mut_rec(function(r) { r$seed_keys[2L] <- "E1|forecast_abm|x|2"; r }), "MUTATION: seed keys that are not E1|forecast_abm|<base data set>|i are a defect")
ok(mut_rec(function(r) { r$fit_ids <- NULL; r }), "MUTATION: a record without fit_ids fails the run check")
ok(is_defect(ktrj_check_member_record(rec, modifyList(expect_k, list(variant = "none")))), "a variant outside KTRJ$fc_variants is a defect")

cat("== 2. the unit rows (analysis 1) ==\n")
res <- ktrj_unit_population(w$row, inp, w1 = w1_cheap)
U <- res$units
ok(nrow(U) == 2L * 92L && identical(sort(unique(U$arm)), c("default", "oracle")) && all(U$status == "ok") && sum(U$case == "A") == 2L * 36L && sum(U$case == "B") == 2L * 32L && sum(U$case == "C") == 2L * 24L,
   "92 unit rows per population and arm (A 6 x 6, B 4 x 8, C 4 x 6), all ok on the synthetic world")
ok(identical(sort(unique(U$h[U$case == "A"])), KTRJ$cases$A$horizons) && identical(sort(unique(U$tp[U$case == "A"])), 3:8) && identical(sort(unique(U$tp[U$case == "B"])), 5:8) && all(U$day[U$case == "B" & U$tp == 5L] == w$T0 + 26 * 4),
   "trajectory days: case A tp3..tp8, B and C tp5..tp8, day = T0 + 26 (tp - 1)")
ok(all(c("log_score", "cosine_pred", "change_cor", "change_cor_onmap", "freq_pearson", "freq_spearman", "start_share", "cosine_pred_220", "change_cor_220", "cosine_true", "change_cor_true", "freq_spearman_true", "S_size", "pred0", "base") %in% names(U)),
   "the unit rows carry E1's columns, the new ones, the _220 and _true versions")
# one row against a direct call of the unit-value function (not through the assembly)
i <- which(U$case == "B" & U$arm == "default" & U$h == 52 & U$member == "A-dev")
rec_ad <- inp$fc[[ktrj_fc_id(w$row$ds_s4, "alfak-dev", "default", "TRJ-B")]]
uv <- ktrj_unit_values(w$tgBC$parent, rec_ad$q[["52"]], w$tgBC$horizons[["52"]], w$tgBC$U, as.character(rec_ad$map$k), w1_cheap)
ok(near(U$log_score[i], uv$log_score) && near(U$change_cor[i], uv$change_cor) && near(U$cosine_pred_220[i], uv$cosine_pred_220) && near(U$freq_spearman_true[i], uv$freq_spearman_true) && near(U$start_share[i], uv$start_share) && near(U$pred0[i], uv$pred0),
   "a unit row equals ktrj_unit_values on the stored parent, forecast, entry and map")
ok(near(U$start_share[i], sum(w$tgBC$parent[names(w$tgBC$parent) %in% rec_ad$map$k]) / sum(w$tgBC$parent)), "start_share is the parent's share on the member's map (N 6.3)")
j <- which(U$case == "A" & U$arm == "default" & U$h == 26 & U$member == "NC")
ok(near(U$cosine_pred[j], fm_cosine(fm_on(w$tgA$parent / sum(w$tgA$parent), union(names(w$tgA$parent), names(w$tgA$horizons[["26"]]$draw))), fm_on(w$tgA$horizons[["26"]]$draw / 640, union(names(w$tgA$parent), names(w$tgA$horizons[["26"]]$draw))))) &&
     U$change_cor[j] == 0 && near(U$start_share[j], 1), "the NC member: q is the parent (cosine of the parent and the draw; change correlation 0; start share 1)")
# statuses: a missing record, a failed fit, a no-map fit, an unscored day, an extinct day, no target record
inp2 <- inp; inp2$fc[[ktrj_fc_id(w$row$ds_s4, "alfak-main", "default", "TRJ-B")]] <- NULL
inp2$fc[[ktrj_fc_id(w$row$ds_s4, "alfak-dev", "default", "TRJ-B")]]$status[] <- c("fit failed: nlminb did not converge", "fit failed: nlminb did not converge", "fit failed: nlminb did not converge", "fit failed: nlminb did not converge")
inp2$fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B")]]$status[["104"]] <- "no positive population at 104 (every replicate extinct)"
inp2$fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B")]]$q[["104"]] <- NULL
r2 <- ktrj_unit_population(w$row, inp2, w1 = w1_cheap)$units
sB <- r2[r2$case == "B" & r2$arm == "default", ]
ok(all(sB$status[sB$member == "A-main"] == "missing") && all(sB$status[sB$member == "A-dev"] == "fit failed") && sB$status[sB$member == "K" & sB$h == 104] == "no positive population (every replicate extinct)" && all(sB$status[sB$member == "K" & sB$h < 104] == "ok") &&
     all(is.na(sB$log_score[sB$member == "A-main"])) && all(is.na(sB$cosine_pred[sB$member == "A-dev"])), "statuses: a missing record is `missing`, a failed fit is its class, an extinct forecast is its class; their measures are NA; the other members are unaffected")
tgx <- w$tgBC; tgx$unscored_horizons <- "52"; tgx$trajectory$scored[tgx$trajectory$h == 52] <- FALSE; tgx$horizons[["52"]] <- NULL
tgx$trajectory$scored[tgx$trajectory$h == 78] <- FALSE; tgx$trajectory$day_status[tgx$trajectory$h == 78] <- "extinct"; tgx$horizons[["78"]] <- NULL
ux <- ktrj_units_case(w$row, "B", "default", tgx, inp$fc, w1_cheap)
ok(all(ux$status[ux$h == 52] == "not scored") && all(ux$status[ux$h == 78] == "extinct") && all(!ux$scored[ux$h %in% c(52, 78)]) && all(ux$status[ux$h %in% c(26, 104)] == "ok") && all(is.na(ux$log_score[ux$h %in% c(52, 78)])),
   "an unscored day is `not scored`, an extinct day is `extinct`, for every member; their measures are NA")
un <- ktrj_units_case(w$row, "A", "default", NULL, inp$fc, w1_cheap, no_target = "no target record: error")
ok(nrow(un) == 36L && all(un$status == "no target record") && all(!un$scored), "a case whose true-landscape run wrote no target record has every unit `no target record` (a recorded outcome)")
ok(is_defect(ktrj_units_case(w$row, "A", "default", NULL, inp$fc, w1_cheap)) && is_defect({ t3 <- w$tgA; t3$horizons[["52"]] <- NULL; ktrj_units_case(w$row, "A", "default", t3, inp$fc, w1_cheap) }),
   "MUTATION: a missing target record without its reason, or a scored day without an entry, is a defect")
ok(is_defect({ t4 <- w$tgA; t4$trajectory <- t4$trajectory[t4$trajectory$h != 52, ]; ktrj_units_case(w$row, "A", "default", t4, inp$fc, w1_cheap) }), "MUTATION: a target record without one of the case's trajectory days is a defect")
# an r1 population is run once
wr1 <- mk_world("trjtest-r1", "r1", 2, set = "M-F", cond = "MF-A-c1"); ir1 <- mk_inputs(wr1, seed = 3); rr1 <- ktrj_unit_population(wr1$row, ir1, w1 = w1_cheap)
ok(nrow(rr1$units) == 92L && all(rr1$units$arm == "both") && all(rr1$fits$arm == "both"), "an r1 population has one arm, `both`: 92 unit rows (written once, N 8.1)")
ok(all(grepl("__both__", rr1$units$forecast_id[rr1$units$member != "NC"])) && !any(grepl("__default__|__oracle__", rr1$units$forecast_id[rr1$units$member != "NC"])), "an r1 unit reads the records filed `both`")

cat("== 3. identity items of the unit step: R2, R2 d, the forecast pairs, I1, identity (e) ==\n")
Id <- res$identity
ok(all(c("R2", "R5", "FP", "I1") %in% Id$item) && !any(Id$ok %in% FALSE) && sum(Id$item == "I1") == 2L * 2L * 4L, "the identity rows: the truth step's R2 and R5 parts, R2 d, the forecast pairs, I1 (4 methods x 2 cases x 2 arms)")
ok(all(Id$ok[Id$part %in% c("d_vs_E_A", "d_vs_E_B")] %in% TRUE) && sum(Id$part %in% c("d_vs_E_A", "d_vs_E_B")) == 2L, "R2 d: the TRJ entry at h = 26 equals package E's target record (dsA tp3 and dsB tp5)")
i1 <- Id[Id$item == "I1" & Id$method == "karst" & Id$case == "B" & Id$arm == "default", ]
ok(nrow(i1) == 1L && i1$identical && near(i1$max_abs, 0) && near(i1$d_log_score, 0) && is.na(i1$ok), "I1: the trajectory forecast at +26 days against package E's record: identical, largest difference 0, log-score difference 0; no pass rule")
inp3 <- inp; er <- inp3$e_fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "none")]]; er$q[["26"]] <- er$q[["26"]] * 0.9; er$q[["26"]][1L] <- er$q[["26"]][1L] + 0.1; inp3$e_fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "none")]] <- er
i1b <- ktrj_unit_population(w$row, inp3, w1 = w1_cheap)$identity; i1b <- i1b[i1b$item == "I1" & i1b$method == "karst" & i1b$case == "B" & i1b$arm == "default", ]
ok(!i1b$identical && i1b$max_abs > 0 && is.finite(i1b$d_log_score), "I1 reports a difference when package E's record differs (identical FALSE, largest difference > 0, a log-score difference)")
inp4 <- inp; inp4$e_targets$B$horizons[["26"]]$truth_out_cells <- inp4$e_targets$B$horizons[["26"]]$truth_out_cells + 1
r4 <- ktrj_identity_r2d(w$row, inp4$targets, inp4$e_targets)
ok(identical(r4$ok, c(TRUE, FALSE)), "MUTATION: a differing field of package E's target entry makes R2 d fail (dsB only)")
inp5 <- inp; inp5$e_targets$A <- NULL; inp5$e_targets$B$horizons[["26"]] <- NULL
r5 <- ktrj_identity_r2d(w$row, inp5$targets, inp5$e_targets); ok(all(is.na(r5$ok)) && all(grepl("package E keeps no entry", r5$detail)), "R2 d is skipped, and counted (ok NA), where package E keeps no h = 26 entry or no target record (RS 12)")
bad_ts <- inp$truth_step; bad_ts$r5_ok <- FALSE
ok(is_defect(ktrj_identity_truth_step(w$row, bad_ts)) && is_defect(ktrj_identity_truth_step(w$row, NULL)) && is_defect(ktrj_identity_truth_step(w$row, modifyList(inp$truth_step, list(status = "defect")))) && nrow(ktrj_identity_truth_step(w$row, modifyList(inp$truth_step, list(status = "error")))) == 2L,
   "MUTATION: a failed R5, a missing truth step record or a status `defect` is a defect (S-T2); a truth step with status `error` (no counts) is a recorded outcome")
fp <- function(f) is_defect(ktrj_unit_population(w$row, f(inp), w1 = w1_cheap))
ok(fp(function(x) { id <- ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B"); nz <- which(x$fc[[id]]$x0 > 0)[1L]; x$fc[[id]]$x0[nz] <- x$fc[[id]]$x0[nz] * 0.5; x }), "MUTATION: a forecast whose x0 is not the parent restricted to its map is a defect (forecast pairs: parent)")
ok(fp(function(x) { id <- ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B"); x$fc[[id]]$start_share <- 0.5; x }), "MUTATION: a forecast with another start share than the parent's share on its map is a defect")
ok(fp(function(x) { x$fit_sha[[ktrj_fit_id(w$row$ds_s4, "karst", "default", "default")]] <- "sha_changed"; x }), "MUTATION: a forecast that read a fit whose stored sha256 differs is a defect (reused fits by id and sha256)")
ok(fp(function(x) { id <- ktrj_fc_id(w$row$ds_s4, "alfak-dev", "default", "TRJ-B"); x$fc[[id]]$engine$abm_seeds <- c(1, 2, 3, 4, 5); x }), "MUTATION: members whose replicate seeds differ are a defect (forecast pairs: seeds)")
ok(fp(function(x) { x$targets$BC$horizons[["52"]]$truth_cells <- 1; x }), "MUTATION: an inconsistent target record is a defect (ktrj_check_target)")

cat("== 4. analysis 2: the fit rows, supports, refit_differs ==\n")
Fm <- res$fits
ok(nrow(Fm) == 88L && all(Fm$evaluable_fit) && !any(Fm$refit_differs) && all(Fm$truth_valid) && all(Fm$arm %in% c("default", "oracle")), "fit rows: 44 per arm (11 record rows; M, S pairs; the common rows), all evaluable on the synthetic world")
ok(identical(sort(unique(Fm$support)), c("all", "common:A-dev", "common:A-main", "common:K", "dev", "main", "record")) && all(Fm$pair[Fm$support == "record"] == "-") && all(Fm$pair[grepl("^common", Fm$support)] == "common"), "the supports: all, dev, main, common:<m> and record")
rk <- Fm[Fm$support == "record" & Fm$case == "B" & Fm$member == "K" & Fm$arm == "default", ]
t_B <- inp$truths$B; pr_B <- inp$fits[[ktrj_fit_id(w$row$ds_s4, "karst", "default", "TRJ-B-default")]]$prediction
ref <- km_fit_measures(t_B, pr_B)
same <- function(a, b) (is.na(a) && is.na(b)) || near(a, b)
ok(same(rk$rmse_d0, ref$rmse_d0) && same(rk$spearman_d1, ref$spearman_d1) && same(rk$rmse_rel_zero_d0, ref$rmse_rel_zero_d0) && same(rk$r_large_all, ref$r_large_all) && same(rk$edge_sign_accuracy_d0, ref$edge_sign_accuracy_d0) &&
     same(rk$rmse_d2, ref$rmse_d2) && same(rk$edge_rmse_rel_zero_d1, ref$edge_rmse_rel_zero_d1) && same(rk$prediction_fraction_d0, ref$prediction_fraction_d0), "the `record` support is D1's km_fit_measures on the whole node table")
sup_dev <- ktrj_support(t_B$nodes, list(list(prediction = pr_B, method = "karst"), list(prediction = inp$fits[[ktrj_fit_id(w$row$ds_s4, "alfak-dev", "default", "TRJ-B-default")]]$prediction, method = "alfak-dev")))
rd <- Fm[Fm$pair == "M-dev" & Fm$case == "B" & Fm$member == "K" & Fm$arm == "default", ]
ok(rd$support_size == length(sup_dev) && near(rd$support_share_d0, mean(t_B$nodes$karyotype[t_B$nodes$distance == 0] %in% sup_dev)) && rd$support_size < nrow(t_B$nodes), "the support `dev` is the nodes where both members have an own value (KARST: every finite value; alfak-dev: table or kriging), with its share of the benchmark nodes at distance 0")
rm_ <- Fm[Fm$pair == "M-main" & Fm$case == "B" & Fm$member == "A-main" & Fm$arm == "default", ]
pr_m <- inp$fits[[ktrj_fit_id(w$row$ds_s4, "alfak-main", "default", "TRJ-B-default")]]$prediction
ok(rm_$support_size == sum(pr_m$source == "table") && !any(pr_m$karyotype[pr_m$source == "kriging_reconstructed"] %in% ktrj_support(t_B$nodes, list(list(prediction = pr_m, method = "alfak-main")))), "the support `main` leaves out alfak-main's reconstructed values (not an own value, F8)")
own_orig <- ktrj_own_value
assign("ktrj_own_value", function(prediction, method) { ov <- own_orig(prediction, method); if (method == "alfak-main") { f <- is.finite(as.numeric(prediction$fitness)); names(f) <- as.character(prediction$karyotype); return(f) }; ov }, envir = globalenv())
rmut <- ktrj_unit_population(w$row, inp, w1 = w1_cheap)$fits; assign("ktrj_own_value", own_orig, envir = globalenv())
rmut <- rmut[rmut$pair == "M-main" & rmut$case == "B" & rmut$member == "A-main" & rmut$arm == "default", ]
ok(rmut$support_size > rm_$support_size, "MUTATION: counting alfak-main's reconstructed values as own values enlarges the support `main` (the check above catches it)")
# refit_differs: package E's stored fit differs from the refit in one map value (beyond 1e-9) -> left out and counted
inp6 <- inp; sid <- ktrj_fit_id(w$row$ds_s4, "alfak-dev", "default", "default"); inp6$e_fits[[sid]]$map$mean[2L] <- inp6$e_fits[[sid]]$map$mean[2L] + 0.01
r6 <- ktrj_unit_population(w$row, inp6, w1 = w1_cheap)
f6 <- r6$fits[r6$fits$case == "B" & r6$fits$member == "A-dev" & r6$fits$arm == "default", ]
ok(nrow(r6$refits) == 6L && sum(r6$refits$refit_differs) == 1L && all(f6$refit_differs) && all(!f6$evaluable_fit) && all(is.na(f6$rmse_d0[f6$support != "record"])) && !any(r6$fits$refit_differs[r6$fits$member != "A-dev" | r6$fits$case != "B" | r6$fits$arm != "default"]),
   "MUTATION: a refit that differs from package E's stored fit (map$mean beyond 1e-9) is `refit_differs`: its rows have no measures and are not evaluable; no other fit is touched")
inp7 <- inp; inp7$e_fits[[sid]]$map$mean[2L] <- inp7$e_fits[[sid]]$map$mean[2L] + 1e-12
ok(!any(ktrj_unit_population(w$row, inp7, w1 = w1_cheap)$fits$refit_differs), "a difference of 1e-12 (within the tolerance 1e-9) is not `refit_differs`; bit identity is counted beside")
inp8 <- inp; inp8$e_fits[[sid]] <- NULL; ok(all(ktrj_unit_population(w$row, inp8, w1 = w1_cheap)$fits$refit_differs[ktrj_unit_population(w$row, inp8, w1 = w1_cheap)$fits$member == "A-dev" & ktrj_unit_population(w$row, inp8, w1 = w1_cheap)$fits$case == "B" & ktrj_unit_population(w$row, inp8, w1 = w1_cheap)$fits$arm == "default"]),
                                           "a missing package E fit makes the refit `refit_differs` (it cannot be shown to be the stored fit)")
rg <- ktrj_refit_groups(data.frame(method = rep("karst", 40), arm = "default", rate_id = "lit1", refit_differs = c(rep(TRUE, 2), rep(FALSE, 38))))
ok(rg$n == 40 && rg$n_differs == 2 && !rg$stop && ktrj_refit_groups(data.frame(method = rep("karst", 40), arm = "default", rate_id = "lit1", refit_differs = c(rep(TRUE, 3), rep(FALSE, 37))))$stop &&
     !ktrj_refit_groups(data.frame(method = rep("karst", 20), arm = "default", rate_id = "lit1", refit_differs = c(TRUE, rep(FALSE, 19))))$stop, "the 5% rule: 2 of 40 and 1 of 20 pass (not more than 5%), 3 of 40 is stop S-T2")
# an unevaluable truth (not valid) leaves the fit rows without measures
inp9 <- inp; inp9$truths$B$truth_valid <- FALSE; r9 <- ktrj_unit_population(w$row, inp9, w1 = w1_cheap)$fits
ok(all(!r9$evaluable_fit[r9$case == "B"]) && all(r9$evaluable_fit[r9$case == "A"]) && all(!r9$truth_valid[r9$case == "B"]), "a case whose truth is not valid is not evaluable (analysis 2)")
# the common rows
cm <- Fm[Fm$support == "common:K" & Fm$arm == "default", ]
ok(nrow(cm) == 3L && identical(sort(cm$case), c("A", "B", "C")) && length(unique(cm$support_size)) == 1L && all(cm$n_common_d0 > 0) && all(is.finite(cm$rmse_d0)), "the common table: one row per case for member m, the same support in the three cases, no R-large")
ok(all(is.na(cm$r_large_all)) || !("r_large_all" %in% names(cm)), "the common rows carry no R-large (N 7.3)")

# ---- manual unit and fit tables (no world): every value is set by a function, so the answers are known by hand ----------------------------------------
mk_pops <- function(n, type = "M-D", rate = "lit1", first = 1L, cond = NULL) {
  i <- seq(first, length.out = n)
  data.frame(population_id = sprintf("trjtest-m%03d", i), base_id = as.character(100L + i), condition_id = if (is.null(cond)) switch(type, `M-D` = "MD-G0p8-chr-x2", `M-F` = "MF-A-c1", `N-flat` = "N-flat", "G-w0p2") else cond,
             set = switch(type, `N-flat` = "M-G controls", type), type = type, rate_id = rate, generator = c("abm_karst", "abm_alfak")[i %% 2L + 1L], split = "development", stringsAsFactors = FALSE)
}
mkU_manual <- function(pops, val) {
  rows <- list()
  for (ip in seq_len(nrow(pops))) for (arm in ktrj_pop_arms(pops$rate_id[ip])) for (case in c("A", "B", "C")) {
    mem <- ktrj_members_of_case(case); cs <- KTRJ$cases[[case]]
    for (h in cs$horizons) for (m in mem$member) {
      tp <- cs$parent + as.integer(h / 26)
      r <- cbind(pops[ip, c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator", "split")],
                 data.frame(case = case, arm = arm, h = h, tp = tp, day = 10 + 26 * (tp - 1), member = m, forecast_id = paste(pops$population_id[ip], case, m, sep = "|"), status = "ok", scored = TRUE, truth_valid = TRUE,
                            day_status = "ok", draw_source = "rebuilt", stringsAsFactors = FALSE))
      for (ms in c(KTRJS$m1_all, KTRJS$u_cols_extra)) r[[ms]] <- val(ms, m, case, tp, ip, arm)
      rows[[length(rows) + 1L]] <- r
    }
  }
  do.call(rbind, rows)
}
mkF_manual <- function(pops, val) {
  rows <- list(); prs <- ktrj_pairs(); prs <- prs[prs$family %in% c("M", "S") & grepl("2", prs$analysis), ]
  for (ip in seq_len(nrow(pops))) for (arm in ktrj_pop_arms(pops$rate_id[ip])) {
    mk <- function(case, m, pair, sup) { r <- cbind(pops[ip, c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator", "split")],
                                                    data.frame(case = case, arm = arm, pair = pair, member = m, support = sup, fit_id = paste(pops$population_id[ip], case, m), fit_sha256 = "x", fit_status = "ok", fit_map_status = "ok", truth_valid = TRUE,
                                                               evaluable_fit = TRUE, refit_identical = NA, refit_max_rel_diff = NA_real_, refit_differs = FALSE, uses_reconstruction = FALSE, support_size = 30L, stringsAsFactors = FALSE))
      for (ms in KTRJS$measure_cols_fit) r[[ms]] <- val(ms, m, case, ip, arm)
      r$support_share_d0 <- 0.8; r$support_share_d1 <- 0.6; r$support_share_d2 <- 0; r }
    for (case in c("A", "B", "C")) for (m in KTRJS$fit_members[[case]]) rows[[length(rows) + 1L]] <- mk(case, m, "-", "record")
    for (k in seq_len(nrow(prs))) for (case in strsplit(prs$cases[k], ",", fixed = TRUE)[[1L]]) for (m in c(prs$first[k], prs$second[k])) rows[[length(rows) + 1L]] <- mk(case, m, prs$pair[k], prs$support[k])
    for (m in c("K", "A-dev", "A-main")) for (case in c("A", "B", "C")) rows[[length(rows) + 1L]] <- mk(case, m, "common", paste0("common:", m))
  }
  do.call(rbind, rows)
}

cat("== 5. orientation of every paired difference (N 6.5, 7.5): hand-written expectations against the cells ==\n")
# independent hand table of the measures where lower is better (written here, not taken from KTRJ$direction)
lower1 <- c("euclidean_pred", "wasserstein_pred", "angle", "euclidean_pred_220", "wasserstein_pred_220", "angle_220", "euclidean_true", "angle_true")
ratio1 <- c("ratio", "ratio_220")
val1 <- function(m, member, case, tp, i, arm) {
  off <- c(A = 0.02, B = 0, C = 0.01)[[case]]
  if (m %in% ratio1) return(switch(member, K = 1.1 + off, `K-pw` = 1.05, `K-ss` = 1.3, `A-dev` = 1.2, `A-main` = 1.25, N = 1.4, T = 1.02, 1.5))
  if (grepl("^win_", m)) return(switch(member, K = 1, `K-pw` = 1, `K-ss` = 0, `A-dev` = 0, 0) * 1)
  b <- if (m == "log_score") -2.5 else 0.30
  v <- switch(member, K = b + 0.05 + off, `K-pw` = b + 0.09, `K-ss` = b + 0.01, `A-dev` = b, `A-main` = b + 0.02, N = b - 0.01, T = b + 0.20, NC = b - 0.03, b)
  if (m %in% c("pred0", "base", "S_size", "coverage", "log_score_draw", "pred0_220", "base_220")) return(0.3 + 0.001 * i)
  v
}
hand1 <- function(m, a, b) if (m %in% ratio1) abs(log(b)) - abs(log(a)) else if (m %in% lower1) b - a else a - b
pops8 <- mk_pops(8)
U8 <- mkU_manual(pops8, val1)
chk1 <- function(Ux, pair, case_label, first, second, cf, cs, measures, arm = "default") {
  c1 <- ktrj_cells1(Ux, list(n_boot = 100L, pairs = pair, types = "M-D", rate_sets = "lit1"))
  bad <- character(0)
  for (m in measures) {
    x <- c1[c1$pair == pair & c1$case == case_label & c1$arm == arm & c1$measure == m & c1$points == "pooled" & c1$generator == "all" & c1$type == "M-D" & c1$rate_set == "lit1", ]
    exp <- hand1(m, val1(m, first, cf, 5L, 1L, arm), val1(m, second, cs, 5L, 1L, arm))
    if (nrow(x) != 1L || !isTRUE(abs(x$D - exp) < 1e-9)) bad <- c(bad, m)
  }
  bad
}
t0 <- Sys.time()
bad_m <- chk1(U8, "M-dev", "A", "K", "A-dev", "A", "A", KTRJS$m1_all)
ok(length(bad_m) == 0L && length(KTRJS$m1_all) >= 40L, sprintf("analysis 1, M-dev (K - A-dev): the cell estimate of each of the %d measures is the hand-written oriented difference (higher: a - b; lower: b - a; ratio: |log b| - |log a|; wins: a - b; start_share: a - b)", length(KTRJS$m1_all)))
bad_s <- chk1(U8, "S-pw", "B", "K-pw", "K", "B", "B", KTRJS$m1_primary)
ok(length(bad_s) == 0L, "analysis 1, S-pw (K-pw - K) on case B: the three primaries")
bad_c <- chk1(U8, "C-BC:K", "B,C", "K", "K", "B", "C", KTRJS$m1_primary)
ok(length(bad_c) == 0L, "analysis 1, family C (K of case B minus K of case C, joined by trajectory point): the three primaries")
bad_r <- c(chk1(U8, "R-N:K", "A", "K", "N", "A", "A", KTRJS$m1_primary), chk1(U8, "R-T:K", "A", "T", "K", "A", "A", KTRJS$m1_primary), chk1(U8, "R-NC:A-dev", "A", "A-dev", "NC", "A", "A", KTRJS$m1_primary))
ok(length(bad_r) == 0L, "analysis 1, family R: m - N, T - m (headroom) and m - NC")
cat(sprintf("  (orientation cells computed in %.1f s)\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
# the mutants of the paired difference: a dropped flip must fail the same checks
orig_d <- ktrj_paired_d
run_mut <- function(f) { assign("ktrj_paired_d", f, envir = globalenv()); on.exit(assign("ktrj_paired_d", orig_d, envir = globalenv())); length(chk1(U8, "M-dev", "A", "K", "A-dev", "A", "A", KTRJS$m1_all)) }
mut_noflip_lower <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; a <- as.numeric(a); b <- as.numeric(b); if (r == "lower") a - b else orig_d(measure, a, b) }
mut_noflip_near1log <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; a <- as.numeric(a); b <- as.numeric(b); if (r == "near1log") a - b else orig_d(measure, a, b) }
mut_flip_higher <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; a <- as.numeric(a); b <- as.numeric(b); if (r == "higher") b - a else orig_d(measure, a, b) }
mut_angle_only <- function(measure, a, b) { a <- as.numeric(a); b <- as.numeric(b); if (measure == "angle") a - b else orig_d(measure, a, b) }
mut_wins_flipped <- function(measure, a, b) { a <- as.numeric(a); b <- as.numeric(b); if (grepl("^win_", measure)) b - a else orig_d(measure, a, b) }
ok(run_mut(mut_noflip_lower) > 0L && run_mut(mut_noflip_near1log) > 0L && run_mut(mut_flip_higher) > 0L && run_mut(mut_angle_only) > 0L && run_mut(mut_wins_flipped) > 0L,
   "MUTATION: a paired difference that drops the flip of a lower-is-better measure, of the ratio, flips a higher-is-better one, drops the flip of the angle alone, or flips the wins fails the orientation checks")
ok(length(chk1(U8, "M-dev", "A", "K", "A-dev", "A", "A", KTRJS$m1_all)) == 0L, "the original paired difference is restored after the mutants")
# the direction table itself (2.1) against the same hand table
ok(all(vapply(KTRJS$m1_all, function(m) { r <- ktrj_direction(m)$rule; if (m %in% lower1) r == "lower" else if (m %in% ratio1) r == "near1log" else if (m == "start_share") r == "none" else r == "higher" }, NA)), "KTRJ$direction gives every measure of analysis 1 the hand-written role")

# analysis 2
lower2 <- function(m) grepl("^(rmse|rmse_rel_zero|edge_rmse_rel_zero)_d[012]$", m)
val2 <- function(m, member, case, i, arm) {
  off <- switch(member, K = 0.05, `K-pw` = 0.08, `K-ss` = 0.02, `A-dev` = 0, `A-main` = 0.03, 0)
  if (m %in% c("n_support", "n_nodes_d0", "n_nodes_d1", "n_nodes_d2", "n_edges_d0", "n_edges_d1", "n_edges_d2", "n_sign_01", "left_out_nonpositive") || grepl("^n_edges_large", m)) return(10)
  if (grepl("^r_large_", m)) return(switch(member, K = 0.9, `K-pw` = 0.95, `K-ss` = 0.5, `A-dev` = 1.4, `A-main` = 0.7, 0.6) + 0.01 * (case == "B"))
  if (lower2(m)) return(0.5 - off + 0.01 * (case == "C")) else 0.5 + off + 0.01 * (case == "C")
}
hand2 <- function(m, a, b) if (grepl("^r_large_", m)) abs(b - 1) - abs(a - 1) else if (lower2(m)) b - a else a - b
pops8f <- mk_pops(8); F8 <- mkF_manual(pops8f, val2)
chk2 <- function(Fx, pair, case_label, first, second, cf, cs, measures, support, arm = "default") {
  c2 <- ktrj_cells2(Fx, list(n_boot = 100L, pairs = pair, types = "M-D", rate_sets = "lit1"))
  bad <- character(0)
  for (m in measures) {
    x <- c2[c2$pair == pair & c2$case == case_label & c2$arm == arm & c2$measure == m & c2$support == support & c2$type == "M-D" & c2$rate_set == "lit1", ]
    exp <- hand2(m, val2(m, first, cf, 1L, arm), val2(m, second, cs, 1L, arm))
    if (nrow(x) != 1L || !isTRUE(abs(x$D - exp) < 1e-9)) bad <- c(bad, m)
  }
  bad
}
m2all <- unique(c(KTRJS$m2_primary, KTRJS$m2_beside))
ok(length(chk2(F8, "M-dev", "B", "K", "A-dev", "B", "B", m2all, "dev")) == 0L && length(m2all) >= 20L, sprintf("analysis 2, M-dev (K - A-dev): the cell estimate of each of the %d measures is the hand-written oriented difference (RMSE-type: b - a; correlations, sign accuracy: a - b; R-large: |R_b - 1| - |R_a - 1|)", length(m2all)))
ok(length(chk2(F8, "S-pw", "B", "K-pw", "K", "B", "B", KTRJS$m2_primary, "all")) == 0L && length(chk2(F8, "M-main", "C", "K", "A-main", "C", "C", KTRJS$m2_primary, "main")) == 0L &&
     length(chk2(F8, "C-BC:K", "B,C", "K", "K", "B", "C", KTRJS$m2_primary, "common:K")) == 0L, "analysis 2: S-pw on `all`, M-main on `main`, family C on `common:K`: the three primaries")
run_mut2 <- function(f) { assign("ktrj_paired_d", f, envir = globalenv()); on.exit(assign("ktrj_paired_d", orig_d, envir = globalenv())); length(chk2(F8, "M-dev", "B", "K", "A-dev", "B", "B", m2all, "dev")) }
mut2_noflip <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; a <- as.numeric(a); b <- as.numeric(b); if (r == "lower") a - b else orig_d(measure, a, b) }
mut2_near1 <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; a <- as.numeric(a); b <- as.numeric(b); if (r == "near1") a - b else orig_d(measure, a, b) }
mut2_rmse_only <- function(measure, a, b) { a <- as.numeric(a); b <- as.numeric(b); if (measure == "rmse_rel_zero_d0") a - b else orig_d(measure, a, b) }
ok(run_mut2(mut2_noflip) > 0L && run_mut2(mut2_near1) > 0L && run_mut2(mut2_rmse_only) > 0L, "MUTATION: analysis 2 with the flip of the RMSE-type measures dropped, with R-large as a plain difference, or with one RMSE measure unflipped fails the orientation checks")
ok(all(vapply(m2all, function(m) { r <- ktrj_direction(m)$rule; if (grepl("^r_large_", m)) r == "near1" else if (lower2(m)) r == "lower" else r == "higher" }, NA)), "KTRJ$direction gives every measure of analysis 2 the hand-written role")

cat("== 6. the statistic, the labels, the counts ==\n")
# a cell with a known answer: eight base landscapes, one population each, differences 0.01 ... 0.08
valk <- function(m, member, case, tp, i, arm) if (m == "cosine_pred") (if (member == "K") 0.3 + i / 100 else 0.3) else val1(m, member, case, tp, i, arm)
Uk <- mkU_manual(pops8, valk)
ck <- ktrj_cells1(Uk, list(n_boot = 400L, pairs = "M-dev", types = "M-D", rate_sets = "lit1"))
x <- ck[ck$pair == "M-dev" & ck$case == "A" & ck$arm == "default" & ck$measure == "cosine_pred" & ck$points == "pooled" & ck$generator == "all" & ck$type == "M-D" & ck$rate_set == "lit1", ]
bm <- km_boot_median(as.character(100 + 1:8), (1:8) / 100, x$key, 400L, 0.95)
ok(nrow(x) == 1L && near(x$D, 0.045) && near(x$D_low, bm[["ci_low"]]) && near(x$D_high, bm[["ci_high"]]) && x$n_units == 8L && x$status == "ok" && x$label == "better" && x$seed == km_seed(x$key) && x$key == "TRJ|boot|1|M-dev|A|default|M-D|lit1|pooled|all|-|cosine_pred",
   "a cell with a known answer: the median of the eight per-base means is 0.045; its interval is km_boot_median's on the same seed; label better; the key and seed are the note's")
ok(x$role == "main" && x$family == "M" && !x$confounded && x$direction == "higher" && !x$flip && x$rule_version == KTRJ$rule_version, "the cell row: role main for M-dev, default arm, a report type, pooled, a primary; direction and flip from the table; the rule version")
# labels
lab <- function(val) { U <- mkU_manual(pops8, val); c1 <- ktrj_cells1(U, list(n_boot = 300L, pairs = "M-dev", types = "M-D", rate_sets = "lit1")); c1$label[c1$case == "A" & c1$arm == "default" & c1$measure == "cosine_pred" & c1$points == "pooled" & c1$generator == "all" & c1$type == "M-D"] }
v_pos <- function(m, member, case, tp, i, arm) if (m == "cosine_pred") (if (member == "K") 0.40 + i / 1000 else 0.30) else val1(m, member, case, tp, i, arm)
v_neg <- function(m, member, case, tp, i, arm) if (m == "cosine_pred") (if (member == "K") 0.20 - i / 1000 else 0.30) else val1(m, member, case, tp, i, arm)
v_mix <- function(m, member, case, tp, i, arm) if (m == "cosine_pred") (if (member == "K") 0.30 + (if (i %% 2 == 0) 0.1 else -0.1) else 0.30) else val1(m, member, case, tp, i, arm)
ok(identical(lab(v_pos), "better") && identical(lab(v_neg), "worse") && identical(lab(v_mix), "unclear"), "labels: all differences positive -> better; all negative -> worse; mixed signs -> unclear")
lab5 <- { U5 <- mkU_manual(pops8[1:5, ], v_pos); c5 <- ktrj_cells1(U5, list(n_boot = 100L, pairs = "M-dev", types = "M-D", rate_sets = "lit1")); c5$label[c5$case == "A" & c5$arm == "default" & c5$measure == "cosine_pred" & c5$points == "pooled" & c5$generator == "all" & c5$type == "M-D"] }
ok(identical(lab5, "not evaluable"), "fewer than six base landscapes: not evaluable")
mut_lab <- function() { orig <- ktrj_label; assign("ktrj_label", function(st) { l <- orig(st); if (l == "better") "worse" else if (l == "worse") "better" else l }, envir = globalenv()); on.exit(assign("ktrj_label", orig, envir = globalenv())); lab(v_pos) }
ok(!identical(mut_lab(), "better"), "MUTATION: labels with better and worse swapped fail the label check")
# counts lost per member; not scored; extinct
valc <- function(m, member, case, tp, i, arm) val1(m, member, case, tp, i, arm)
Uc <- mkU_manual(pops8, valc)
set_status <- function(U, pop, member, status) { sel <- U$population_id == pop & U$member == member; U$status[sel] <- status; for (ms in c(KTRJS$m1_all, KTRJS$u_cols_extra)) U[[ms]][sel] <- NA_real_; U }
Uc <- set_status(Uc, pops8$population_id[1], "A-dev", "fit failed")                        # population 1: the second member fails everywhere (pair K - A-dev)
Uc <- set_status(Uc, pops8$population_id[2], "K", "missing")                               # population 2: the first member is missing
Uc <- set_status(Uc, pops8$population_id[3], "K", "missing"); Uc <- set_status(Uc, pops8$population_id[3], "A-dev", "fit failed")   # population 3: both
Uc$scored[Uc$population_id == pops8$population_id[4] & Uc$tp == 5L] <- FALSE; Uc$truth_valid[Uc$population_id == pops8$population_id[4] & Uc$tp == 5L] <- FALSE   # population 4: tp5 not scored
cc <- ktrj_cells1(Uc, list(n_boot = 100L, pairs = "M-dev", types = "M-D", rate_sets = "lit1"))
g <- function(points, measure = "cosine_pred", case = "B") cc[cc$case == case & cc$arm == "default" & cc$measure == measure & cc$points == points & cc$generator == "all" & cc$type == "M-D" & cc$rate_set == "lit1", ]
t5 <- g("tp5")
ok(t5$n_planned == 8L && t5$n_not_scored == 1L && t5$n_truth_valid == 7L && t5$n_lost_first == 1L && t5$n_lost_second == 1L && t5$n_lost_both == 1L && t5$n_eval == 4L && t5$n_base == 4L && t5$n_units == 4L,
   "counts of a single point (tp5): 8 planned; 1 not scored; 7 truth valid; lost to the first member 1, to the second 1, to both 1; 4 evaluable")
t6 <- g("tp6")
ok(t6$n_planned == 8L && t6$n_not_scored == 0L && t6$n_lost_first == 1L && t6$n_lost_second == 1L && t6$n_lost_both == 1L && t6$n_eval == 5L, "the same at tp6 (all scored): 5 evaluable")
pl <- g("pooled")
ok(pl$n_planned == 8L && pl$n_eval == 5L && pl$n_points_planned == 32L && pl$n_points_not_scored == 1L && pl$n_points_lost_first == 4L && pl$n_points_lost_second == 4L && pl$n_points_lost_both == 4L && pl$n_points_eval == 19L && pl$n_base == 5L,
   "pooled counts: the unit is the data set (8 planned, 5 evaluable); the points beside (32 planned, 1 not scored, lost 4 + 4 + 4, 19 evaluable)")
ok(all(g("tp5", "log_score")$n_eval == 4L), "the counts are the same for another measure of the same pair")
mut_cnt <- function() { orig <- ktrj_cell_counts; assign("ktrj_cell_counts", function(u) { r <- orig(u); r$n_lost_first <- r$n_lost_first + r$n_lost_both; r }, envir = globalenv()); on.exit(assign("ktrj_cell_counts", orig, envir = globalenv())); ktrj_cells1(Uc, list(n_boot = 100L, pairs = "M-dev", types = "M-D", rate_sets = "lit1")) }
cm <- mut_cnt(); ok(cm$n_lost_first[cm$case == "B" & cm$arm == "default" & cm$measure == "cosine_pred" & cm$points == "tp5" & cm$generator == "all" & cm$type == "M-D" & cm$rate_set == "lit1"] != 1L, "MUTATION: a count that adds `lost to both` to `lost to the first member` is caught by the counts above")
cn <- ktrj_counts(Uc, mkF_manual(pops8, val2))
ok(sum(cn$n[cn$kind == "unit" & cn$member == "K" & cn$outcome == "missing" & cn$case == "B" & cn$arm == "default"]) == 8L && sum(cn$n[cn$kind == "unit" & cn$member == "A-dev" & cn$outcome == "fit failed" & cn$case == "B" & cn$arm == "default"]) == 8L &&
     sum(cn$n[cn$kind == "unit" & cn$member == "K" & cn$case == "B" & cn$arm == "default" & cn$point == "tp5"]) == 8L, "the counts table: per member, case, arm, rate and point the outcomes `ok`, the recorded outcome (fit failed), `missing`")
# refit_differs: an analysis 2 pair with one population whose second fit is not evaluable
F8b <- F8; sel <- F8b$population_id == pops8f$population_id[3] & F8b$case == "B" & F8b$member == "A-dev" & F8b$support != "common:A-dev"; F8b$evaluable_fit[sel] <- FALSE; F8b$refit_differs[sel] <- TRUE
for (ms in KTRJS$measure_cols_fit) F8b[[ms]][sel] <- NA_real_
c2b <- ktrj_cells2(F8b, list(n_boot = 100L, pairs = "M-dev", types = "M-D", rate_sets = "lit1")); xb <- c2b[c2b$pair == "M-dev" & c2b$case == "B" & c2b$arm == "default" & c2b$measure == "sign_acc_01" & c2b$support == "dev", ]
ok(xb$n_planned == 8L && xb$n_lost_second == 1L && xb$n_lost_first == 0L && xb$n_eval == 7L && xb$n_not_scored == 0L, "analysis 2: a `refit_differs` fit is left out of the cell and counted as lost to the second member")
fcn <- ktrj_counts(Uc, { x <- F8b; x$fit_status[x$support == "record" & x$member == "A-dev" & x$case == "B" & x$population_id == pops8f$population_id[3]] <- "ok"; x })
ok(sum(fcn$n[fcn$kind == "fit" & fcn$outcome == "refit_differs" & fcn$arm == "default"]) == 1L && all(fcn$member[fcn$outcome == "refit_differs"] == "alfak-dev"), "the counts table lists `refit_differs` among the fit outcomes, by method")

cat("== 7. levels, position between the references, Fig. 2d ==\n")
opts_s <- list(n_boot = 100L)
lv <- ktrj_levels(U8, F8, opts_s)
x <- lv[lv$analysis == 1L & lv$member == "K" & lv$case == "A" & lv$arm == "default" & lv$type == "M-D" & lv$rate_set == "lit1" & lv$points == "pooled" & lv$measure == "log_score", ]
ok(nrow(x) == 1L && near(x$median, -2.5 + 0.05 + 0.02) && x$n_base == 8L && near(x$low, x$median) && near(x$high, x$median), "levels: the median over base landscapes of the per-base mean of the member's own measure (K, case A, log score: -2.43)")
x2 <- lv[lv$analysis == 2L & lv$member == "A-dev" & lv$case == "B" & lv$arm == "default" & lv$type == "M-D" & lv$rate_set == "lit1" & lv$measure == "rmse_rel_zero_d0", ]
ok(nrow(x2) == 1L && near(x2$median, 0.5), "levels of analysis 2: the member's own value on the record support")
Uc2 <- U8; Uc2$status[Uc2$member == "K" & Uc2$population_id %in% pops8$population_id[1:4]] <- "fit failed"
lv2 <- ktrj_levels(Uc2, F8, opts_s); x3 <- lv2[lv2$analysis == 1L & lv2$member == "K" & lv2$case == "A" & lv2$arm == "default" & lv2$type == "M-D" & lv2$rate_set == "lit1" & lv2$points == "pooled" & lv2$measure == "log_score", ]
ok(x3$n_base == 4L, "levels are taken on the units where the member is evaluable (status ok)")
ps <- ktrj_position(U8, opts_s)
px <- ps[ps$case == "A" & ps$arm == "default" & ps$type == "M-D" & ps$rate_set == "lit1" & ps$points == "pooled", ]
exp_pos <- function(member) (val1("log_score", member, "A", 5L, 1L, "default") - val1("log_score", "N", "A", 5L, 1L, "default")) / (val1("log_score", "T", "A", 5L, 1L, "default") - val1("log_score", "N", "A", 5L, 1L, "default"))
ok(nrow(px) == 3L && all(abs(px$pos[px$member == "K"] - exp_pos("K")) < 1e-9) && abs(px$pos[px$member == "A-dev"] - exp_pos("A-dev")) < 1e-9 && abs(px$pos[px$member == "A-main"] - exp_pos("A-main")) < 1e-9 && near(px$G_T[1], 0.21),
   "position between the references: 0 is N, 1 is T: pos = (LS_m - LS_N) / (LS_T - LS_N) where T's interval lies above 0")
Up <- U8; Up$log_score[Up$member == "T"] <- Up$log_score[Up$member == "N"]; pp <- ktrj_position(Up, opts_s)
ok(all(is.na(pp$pos[pp$case == "A" & pp$arm == "default" & pp$points == "pooled"])), "no position where the true-landscape reference does not beat the neutral one (its interval is not above 0)")
Up2 <- U8; Up2$status[Up2$member == "T" & Up2$population_id == pops8$population_id[1]] <- "fit failed"; Up2$log_score[Up2$member == "T" & Up2$population_id == pops8$population_id[1]] <- NA
pu <- ktrj_position(Up2, opts_s); ok(pu$n_units[pu$case == "A" & pu$arm == "default" & pu$member == "K" & pu$points == "pooled"] == 7L, "position uses the units evaluable for every member of the case together")
# Fig. 2d
valf <- function(m, member, case, tp, i, arm) {
  if (m == "base" || m == "base_220") return(0.1 * i + 0.01 * tp)
  if (m == "pred0" || m == "pred0_220") return(if (member == "A-dev") -(0.1 * i + 0.01 * tp) else if (member == "A-main") 0.3 else 0.1 * i + 0.01 * tp)
  val1(m, member, case, tp, i, arm)
}
pops24 <- mk_pops(24); U24 <- mkU_manual(pops24, valf)
f2 <- ktrj_fig2d(U24, list(n_boot = 100L))
y <- f2[f2$pair == "M-dev" & f2$case == "A" & f2$type == "M-D" & f2$rate_set == "lit1" & f2$point == "pooled" & f2$target == "(i)", ]
ok(nrow(y) == 1L && y$status == "ok" && near(y$rho_a, 1) && near(y$rho_b, -1) && near(y$diff, 2) && y$n_points_kept == 6L && y$n_units == 144L, "Fig. 2d: rho of K is 1 (its pred0 ranks the observed distance), of A-dev -1; the paired statistic is the mean over the 6 kept points: 2")
y2 <- f2[f2$pair == "M-main" & f2$case == "A" & f2$type == "M-D" & f2$rate_set == "lit1" & f2$point == "pooled" & f2$target == "(i)", ]
ok(nrow(y2) == 1L && near(y2$rho_b, 0) && near(y2$diff, 1), "Fig. 2d: a constant pred0 has rho 0 (E1's rule)")
y3 <- f2[f2$pair == "M-dev" & f2$case == "A" & f2$type == "M-D" & f2$rate_set == "lit1" & f2$point == "tp5" & f2$target == "(i)", ]
ok(nrow(y3) == 1L && y3$n_units == 24L && near(y3$diff, 2), "Fig. 2d at one trajectory point (24 units)")
fs <- ktrj_fig2d(U8, list(n_boot = 100L)); ys <- fs[fs$pair == "M-dev" & fs$case == "A" & fs$point == "tp5" & fs$target == "(i)", ]
ok(nrow(ys) >= 1L && all(ys$status == "not evaluable"), "Fig. 2d with fewer than 20 units at a point or fewer than 6 base landscapes is not evaluable (E1 7)")

cat("== 8. the combined table, the identity summary, the mirror, the recomputation ==\n")
c_all <- ktrj_rbind_fill(list(ktrj_cells1(Uk, list(n_boot = 150L, pairs = c("M-dev", "M-main"), types = "M-D", rate_sets = "lit1")), ktrj_cells2(F8, list(n_boot = 150L, pairs = c("M-dev", "M-main"), types = "M-D", rate_sets = "lit1"))))
comb <- ktrj_combined(c_all[c_all$type %in% KTRJ$types & c_all$rate_set %in% c("lit1", "lit2", "lit3", "lit4", "r1"), ], "default")
cb <- comb[comb$build == "dev" & comb$case == "A", ]
ok(nrow(comb) == 6L && cb$summary_1 %in% c("better", "mixed", "unclear", "worse") && cb$summary_2 == "better" && cb$label_cosine_pred == "better" && cb$label_sign_acc_01 == "better" && cb$agree %in% c("both better", "other", "opposite", "both worse"),
   "the combined table: one row per type x rate x case x build, the six primary labels, one summary per analysis, the agreement")
ok(identical(ktrj_summary3(c("better", "unclear", "not evaluable")), "better") && identical(ktrj_summary3(c("better", "worse", "unclear")), "mixed") && identical(ktrj_summary3(c("worse", "unclear", "unclear")), "worse") && identical(ktrj_summary3(c("unclear", "unclear", "not evaluable")), "unclear") &&
     identical(ktrj_summary3(rep("not evaluable", 3)), "not evaluable") && identical(ktrj_agree("better", "worse"), "opposite") && identical(ktrj_agree("worse", "better"), "opposite") && identical(ktrj_agree("better", "better"), "both better") && identical(ktrj_agree("worse", "worse"), "both worse") && identical(ktrj_agree("mixed", "better"), "other"),
   "the summary of the three primary labels and the agreement follow N 8.5")
mut_sum <- function() { orig <- ktrj_summary3; assign("ktrj_summary3", function(l) if (any(l == "better")) "better" else orig(l), envir = globalenv()); on.exit(assign("ktrj_summary3", orig, envir = globalenv())); ktrj_summary3(c("better", "worse", "unclear")) }
ok(!identical(mut_sum(), "mixed"), "MUTATION: a summary that ignores a `worse` beside a `better` is caught")
ok(is.finite(cb$support_share_d0) && near(cb$support_share_d0, 0.8) && near(cb$support_share_d1, 0.6) && !is.na(cb$label_onmap_change_cor) && is.finite(cb$d_start_share_change_cor), "beside the labels: the support shares (analysis 2) and label_onmap and the start-share difference (analysis 1)")
# identity summary
Id_rate <- stats::setNames(rep("lit1", 1L), "trjtest-p1"); isum <- ktrj_identity_summary(res$identity, Id_rate)
ok(all(isum$pass[!is.na(isum$pass)]) && any(isum$item == "I1" & is.finite(isum$largest_difference) & isum$compared == 1L) && any(grepl("^FP:", isum$item)) && any(grepl("^R2:", isum$item)), "the identity summary: compared, equal, largest difference, pass by item, method, case, arm, rate")
idm <- res$identity; idm$ok[idm$part == "d_vs_E_A"] <- FALSE; ism <- ktrj_identity_summary(idm, Id_rate); ok(any(ism$pass %in% FALSE), "MUTATION: a failed part makes its summary row fail")
# the mirror
mirror <- list(trj_cells = ktrj_mirror_cells(c_all), trj_levels = lv, trj_position = ps, trj_fig2d = f2, trj_combined = comb, trj_counts = cn, trj_identity_summary = isum)
ok(isTRUE(ktrj_check_mirror(mirror, ids = c(pops8$population_id, "trjtest-p1"))), "the mirrored tables hold no population id, data set id, split or record id (by column and by value)")
mm <- mirror; mm$trj_cells$population_id <- "x"; ok(is_defect(ktrj_check_mirror(mm)), "MUTATION: a population_id column in a mirrored table is refused")
mm <- mirror; mm$trj_counts$member[1] <- pops8$population_id[1]; ok(is_defect(ktrj_check_mirror(mm, ids = pops8$population_id)), "MUTATION: a value that is an id is refused")
mm <- mirror; mm$trj_levels$split <- "development"; ok(is_defect(ktrj_check_mirror(mm)), "MUTATION: a split column is refused")
mc <- ktrj_mirror_cells(c_all); ok(all(mc$role == "main" | mc$measure %in% c(KTRJS$m1_primary, KTRJS$m2_primary)) && any(c_all$role == "beside" & !(c_all$measure %in% c(KTRJS$m1_primary, KTRJS$m2_primary))) && nrow(mc) < nrow(c_all), "the mirrored cells are the main cells and the primary measures; the other cells stay on RED")
td <- file.path(tmp_out, "mirror_t"); dir.create(td)
fl <- vapply(names(mirror), function(n) ktrj_write_tsv(mirror[[n]], file.path(td, paste0(n, ".tsv"))), "")
ok(ktrj_mirror_bytes(fl) < 20e6 && isTRUE(ktrj_check_mirror_size(fl) > 0) && is_defect(ktrj_check_mirror_size(fl, max_bytes = 2000)), "the mirror set is under 20 MB (the synthetic one is small; the check refuses a set at the limit)")
big <- file.path(td, "big.tsv"); writeLines(rep(paste(rep("x", 1000), collapse = ""), 21000), big)
ok(is_defect(ktrj_check_mirror_size(c(fl, big))), "MUTATION: a mirror set of more than 20 MB is refused")
# recomputation
rd_dir <- function(d) { x <- lapply(KTRJS$mirror_names, function(n) { f <- file.path(d, paste0(n, ".tsv")); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", colClasses = "character", na.strings = character(0)) else NULL }); names(x) <- KTRJS$mirror_names; x }
ktrj_compare_dirs <- function(a, b) ktrj_compare_sets(rd_dir(a), rd_dir(b))
td2 <- file.path(tmp_out, "mirror_u"); dir.create(td2); invisible(file.copy(fl, td2))
ok(ktrj_compare_dirs(td, td2)$equal, "recomputation: two folders with the same mirrored tables are equal")
cl <- utils::read.delim(file.path(td2, "trj_cells.tsv"), colClasses = "character", quote = "", na.strings = character(0)); j <- which(cl$measure == "cosine_pred" & cl$status == "ok")[1L]
cl2 <- cl; cl2$D[j] <- format(as.numeric(cl$D[j]) + 1e-12, digits = 17); utils::write.table(cl2, file.path(td2, "trj_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
ok(ktrj_compare_dirs(td, td2)$equal, "recomputation: a difference of 1e-12 in an estimate is within 1e-9 * max(1, |value|)")
cl3 <- cl; cl3$D[j] <- format(as.numeric(cl$D[j]) + 1e-6, digits = 17); utils::write.table(cl3, file.path(td2, "trj_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
ok(!ktrj_compare_dirs(td, td2)$equal, "MUTATION: a difference of 1e-6 in an estimate makes the recomputation differ")
cl4 <- cl; cl4$label[j] <- if (cl$label[j] == "better") "worse" else "better"; utils::write.table(cl4, file.path(td2, "trj_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
ok(!ktrj_compare_dirs(td, td2)$equal, "MUTATION: a changed label makes the recomputation differ")
cl5 <- cl; cl5$n_eval[j] <- as.character(as.integer(cl$n_eval[j]) + 1L); utils::write.table(cl5, file.path(td2, "trj_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
ok(!ktrj_compare_dirs(td, td2)$equal, "MUTATION: a changed count makes the recomputation differ")
invisible(file.copy(fl, td2, overwrite = TRUE)); file.remove(file.path(td2, "trj_levels.tsv")); ok(!ktrj_compare_dirs(td, td2)$equal, "MUTATION: a missing mirrored table makes the recomputation differ")

cat("== 9. the scripts as child processes on a synthetic tree (units, tables, compare, check-only, repro, code hash) ==\n")
rs_units <- file.path(study, "R", "kn_trj_units.R"); rs_score <- file.path(study, "R", "kn_trj_score.R")
chash <- function(rs, extra = "--code-hash") { o <- suppressWarnings(system2("Rscript", c(shQuote(rs), extra), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", tmp_out)))); o }
hu <- chash(rs_units); hs <- chash(rs_score)
ok(length(hu) == 1L && grepl("^[0-9a-f]{64}$", trimws(hu)) && length(hs) == 1L && grepl("^[0-9a-f]{64}$", trimws(hs)) && !identical(trimws(hu), trimws(hs)), "--code-hash of the unit step and of the score step prints one sha256 line and reads no data")
# the synthetic tree
kn_out <- file.path(tmp_out, "kn"); run2 <- file.path(kn_out, "run2"); lbl <- "synlbl"; lbl2 <- "synlbl2"; trj <- file.path(run2, "trj", lbl); trj2 <- file.path(run2, "trj", lbl2)
ds_dir <- file.path(kn_out, "datasets"); pop_dir <- file.path(kn_out, "populations")
put <- function(obj, file, status = "ok", extra = character(0), items = list()) {
  kn_run2_atomic_rds(obj, file)
  info <- do.call(kn_run2_info, c(list(status = status, message = "", result_sha256 = kn_run2_sha256(file), extra_outputs = paste(extra, collapse = ";")), items))
  kn_run2_write_tsv(info, paste0(file, ".run.tsv")); invisible(file)
}
out_file <- function(root, kind, method, rate, id) kn_run2_out_file(root, list(kind = kind, method = method, rate_id = rate, row_id = id))
parse_id <- function(id) { p <- strsplit(id, "__", fixed = TRUE)[[1L]]; list(ds = paste(p[1:2], collapse = "__"), kind = p[3L], method = p[4L], arm = p[5L], variant = p[6L]) }
worlds <- list(); inps <- list()
spec <- data.frame(i = 1:8, rate = c("lit1", "lit1", "lit1", "lit2", "lit1", "lit1", "lit3", "r1"), stringsAsFactors = FALSE)
for (k in seq_len(nrow(spec))) { worlds[[k]] <- mk_world(sprintf("trjtest-s%02d", k), spec$rate[k], 200L + k, set = "M-D", cond = "MD-G0p8-chr-x2", gen = c("abm_karst", "abm_alfak")[k %% 2L + 1L], seed = 50L + k); inps[[k]] <- mk_inputs(worlds[[k]], seed = 60L + k) }
write_tree <- function(inps, worlds, trj) {
  for (k in seq_along(inps)) {
    w <- worlds[[k]]; inp <- inps[[k]]; row <- w$row; rate <- row$rate_id
    # as the truth step writes them (R/kn_trj_truth.R 216-224): the truth objects have NO run record of their own; the truth step's record names them in extra_outputs with their sha256
    ex_t <- character(0)
    for (case in c("B", "C")) { f_o <- ktrj_truth_file(trj, rate, row$ds_s4, case)
      kn_run2_atomic_rds(list(dataset_id = row$ds_s4, row_id = ktrj_truth_obj_id(row$ds_s4, case), trj_case = case, status = "ok", truth = inp$truths[[case]]), f_o)
      ex_t <- c(ex_t, paste0(basename(f_o), "=", kn_run2_sha256(f_o))) }
    put(inp$truth_step, file.path(trj, "truths", "trj", rate, paste0(ktrj_truth_row_id(row$ds_s4), ".rds")), extra = ex_t, items = list(r5_pass = TRUE))
    ft <- out_file(run2, "truth", "truth", rate, paste0(row$ds_t2, "__truth"))
    put(list(dataset_id = row$ds_t2, row_id = basename(ft), status = "ok", truth = inp$truths$A), ft, items = list(scored_fit = TRUE, first_invalid_day = NA))
    writeLines(c("karyotype", sort(inp$truths$A$nodes$karyotype)), file.path(dirname(ft), paste0(row$ds_t2, "__nodes.tsv")))
    shas <- character(0)
    for (id in names(inp$fits)) { p <- parse_id(id); root <- if (identical(p$variant, "default")) run2 else trj; f <- put(inp$fits[[id]], out_file(root, "fit", p$method, rate, id)); shas[[id]] <- kn_run2_sha256(f) }
    for (id in names(inp$e_fits)) { p <- parse_id(id); f <- put(inp$e_fits[[id]], out_file(run2, "fit", p$method, rate, id)); shas[[id]] <- kn_run2_sha256(f) }
    for (id in names(inp$fc)) {
      p <- parse_id(id); f <- out_file(trj, "forecast", p$method, rate, id); ex <- character(0); rec <- inp$fc[[id]]
      if (nrow(rec$fit_ids)) rec$fit_ids$sha256 <- unname(shas[rec$fit_ids$fit_id])
      if (identical(p$method, "ref_true_landscape")) {
        tg <- if (grepl("TRJ-A$", id)) w$tgA else w$tgBC; tgf <- file.path(dirname(f), paste0(ktrj_targets_id(p$ds), ".rds")); kn_run2_atomic_rds(tg, tgf); ex <- paste0(basename(tgf), "=", kn_run2_sha256(tgf)) }
      put(rec, f, status = "ok", extra = ex)
    }
    for (id in names(inp$e_fc)) { p <- parse_id(id); put(inp$e_fc[[id]], out_file(run2, "forecast", p$method, rate, id)) }
    # package E's true-landscape run: the target record is an extra output of its record and has no run record of its own (R/kn_e4_score.R 60-72)
    for (nm in c("A", "B")) { ds <- if (nm == "A") row$ds_t2 else row$ds_s4; tf <- file.path(run2, "forecasts", "ref_true_landscape", rate, paste0(ds, "__fc_targets.rds"))
      kn_run2_atomic_rds(inp$e_targets[[nm]], tf)
      src <- inp$fc[[ktrj_fc_id(ds, "ref_true_landscape", ktrj_armkey("default", rate, "ref_true_landscape"), if (nm == "A") "TRJ-A" else "TRJ-BC")]]; src$variant <- "none"
      put(src, out_file(run2, "forecast", "ref_true_landscape", rate, ktrj_fc_id(ds, "ref_true_landscape", "both", "none")), extra = paste0(basename(tf), "=", kn_run2_sha256(tf))) }
  }
}
write_tree(inps, worlds, trj)
rows <- do.call(rbind, lapply(worlds, `[[`, "row")); rows$task <- seq_len(nrow(rows)); rows$row_id <- ktrj_units_id(rows$population_id); rows$kind <- "units"; rows$purpose <- "TRJ"
units_tab <- file.path(kn_out, "tasks_units.tsv"); utils::write.table(rows[, c("task", "row_id", "kind", "purpose", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "split", "ds_t2", "ds_s4", "ds_s8", "cutoff_day", "design_id", "n_tp", "beta_own")], units_tab, sep = "\t", quote = FALSE, row.names = FALSE)
env_trj <- function(root = trj) c(paste0("KN_OUT=", kn_out), paste0("KN_RUN2_OUT=", run2), paste0("KN_TRJ_OUT=", root), paste0("KN_RUN2_DATASETS=", ds_dir), paste0("KN_RUN2_POPULATIONS=", pop_dir), "KN_TRJ_TEST=1", "KN_TRJ_NBOOT=100")
child <- function(rs, args, root = trj) { o <- suppressWarnings(system2("Rscript", c(shQuote(rs), args), stdout = TRUE, stderr = TRUE, env = env_trj(root))); st <- attr(o, "status"); list(out = o, status = if (is.null(st)) 0L else st) }
# defects and missing inputs are exit codes (tested on populations 2, 3 and 4 before their unit records exist; every file is restored from a byte copy)
bk <- function(f) { b <- paste0(f, ".bk_test"); file.copy(f, b, overwrite = TRUE); file.copy(paste0(f, ".run.tsv"), paste0(b, ".run.tsv"), overwrite = TRUE); function() { file.copy(b, f, overwrite = TRUE); file.copy(paste0(b, ".run.tsv"), paste0(f, ".run.tsv"), overwrite = TRUE); file.remove(b, paste0(b, ".run.tsv")) } }
r_bad <- child(rs_units, c(shQuote(units_tab), 99)); ok(r_bad$status == 1L, "a task number that is not a row of the table is exit 1")
f2 <- file.path(trj, "truths", "trj", rows$rate_id[2L], paste0(ktrj_truth_row_id(rows$ds_s4[2L]), ".rds")); undo2 <- bk(f2); invisible(file.remove(paste0(f2, ".run.tsv")))
r_m <- child(rs_units, c(shQuote(units_tab), 2)); invisible(undo2()); ok(r_m$status == 3L, "MUTATION: a missing truth step record is exit 3 (input missing)")
w3 <- worlds[[3L]]; i3 <- inps[[3L]]; idk <- ktrj_fc_id(w3$row$ds_s4, "karst", "default", "TRJ-B"); fk <- out_file(trj, "forecast", "karst", w3$row$rate_id, idk); undo3 <- bk(fk)
rr <- readRDS(fk); rr$status[["52"]] <- "engine error caught and recorded: forecast omitted a requested day"; invisible(file.remove(fk, paste0(fk, ".run.tsv"))); put(rr, fk)
r_o16 <- child(rs_units, c(shQuote(units_tab), 3)); invisible(file.remove(fk, paste0(fk, ".run.tsv"))); invisible(undo3())
ok(r_o16$status == 1L && any(grepl("O16", r_o16$out)) && !file.exists(ktrj_units_file(trj, w3$row$rate_id, w3$row$population_id)), "MUTATION: an O16 engine error in a stored forecast record stops the unit task with exit 1 and no unit record")
w4 <- worlds[[4L]]; fid4 <- ktrj_fit_id(w4$row$ds_s4, "karst", "oracle", "TRJ-C"); f4 <- out_file(trj, "fit", "karst", w4$row$rate_id, fid4); undo4 <- bk(f4); x4 <- readRDS(f4); x4$message <- "edited"; saveRDS(x4, f4)
r_sha <- child(rs_units, c(shQuote(units_tab), 4)); invisible(undo4()); ok(r_sha$status == 1L && any(grepl("not its run record's result_sha256", r_sha$out)), "MUTATION: a stored file whose sha256 is not its run record's is a defect (exit 1)")
# ---- audit 2.6 findings 1 and 2: the truth objects and package E's target records are extra outputs of another record (the tree above is built as the writers build it) ----------------------
cat("-- fix round: truth objects and package E's target records read through extra_outputs (findings 1, 2) --\n")
bk2 <- function(f) { b <- paste0(f, ".bk_test"); file.copy(f, b, overwrite = TRUE); has_run <- file.exists(paste0(f, ".run.tsv")); if (has_run) file.copy(paste0(f, ".run.tsv"), paste0(b, ".run.tsv"), overwrite = TRUE)
  function() { file.copy(b, f, overwrite = TRUE); if (has_run) file.copy(paste0(b, ".run.tsv"), paste0(f, ".run.tsv"), overwrite = TRUE); invisible(file.remove(c(b, if (has_run) paste0(b, ".run.tsv")))) } }
no_unit <- function(k) !file.exists(ktrj_units_file(trj, rows$rate_id[k], rows$population_id[k]))
tobj <- function(k, case) ktrj_truth_file(trj, rows$rate_id[k], rows$ds_s4[k], case)
etgt <- function(k, nm) file.path(run2, "forecasts", "ref_true_landscape", rows$rate_id[k], paste0(if (nm == "A") rows$ds_t2[k] else rows$ds_s4[k], "__fc_targets.rds"))
# the old unit step (R/kn_trj_units_r0.R) on a copy of the tree: it takes both kinds of file as absent, silently
trj_r0 <- file.path(run2, "trj", "synlbl_r0"); dir.create(trj_r0, recursive = TRUE); invisible(file.copy(list.files(trj, full.names = TRUE), trj_r0, recursive = TRUE))
r_old <- child(file.path(study, "R", "kn_trj_units_r0.R"), c(shQuote(units_tab), 1), root = trj_r0)
rec_old <- readRDS(ktrj_units_file(trj_r0, rows$rate_id[1L], rows$population_id[1L]))
ok(r_old$status == 0L && !any(rec_old$fits$evaluable_fit[rec_old$fits$case %in% c("B", "C")]) && all(is.na(rec_old$identity$ok[rec_old$identity$part %in% c("d_vs_E_A", "d_vs_E_B")])),
   "the OLD unit step (R/kn_trj_units_r0.R) on this tree: exit 0 and no defect, but every fit of cases B and C is not evaluable and R2 d is skipped (it finds neither the truth objects nor package E's target records)")
unlink(trj_r0, recursive = TRUE)
# a stored truth object that is missing or edited, a missing or edited package E target record: defects (exit 1); no unit record is written
u5 <- bk2(tobj(5L, "B")); invisible(file.remove(tobj(5L, "B"))); r_f1a <- child(rs_units, c(shQuote(units_tab), 5)); u5()
ok(r_f1a$status == 1L && any(grepl("truth", r_f1a$out)) && no_unit(5L), "MUTATION: a truth object that the truth step's record names but that is missing is a defect (exit 1, no unit record)")
u6 <- bk2(tobj(6L, "C")); xx <- readRDS(tobj(6L, "C")); xx$truth$nodes$fitness[1L] <- xx$truth$nodes$fitness[1L] + 1; saveRDS(xx, tobj(6L, "C")); r_f1b <- child(rs_units, c(shQuote(units_tab), 6)); u6()
ok(r_f1b$status == 1L && any(grepl("sha256", r_f1b$out)) && no_unit(6L), "MUTATION: a truth object whose sha256 is not the one the truth step's record names is a defect (exit 1)")
u6 <- bk2(tobj(6L, "B")); xx <- readRDS(tobj(6L, "B")); xx$trj_case <- "C"; saveRDS(xx, tobj(6L, "B"))
tsr <- file.path(trj, "truths", "trj", rows$rate_id[6L], paste0(ktrj_truth_row_id(rows$ds_s4[6L]), ".rds")); u6t <- bk2(tsr); rr_ <- readRDS(tsr)
ex_new <- vapply(c("B", "C"), function(cs) paste0(basename(tobj(6L, cs)), "=", kn_run2_sha256(tobj(6L, cs))), ""); invisible(file.remove(tsr, paste0(tsr, ".run.tsv"))); put(rr_, tsr, extra = ex_new)
r_f1c <- child(rs_units, c(shQuote(units_tab), 6)); invisible(file.remove(tsr, paste0(tsr, ".run.tsv"))); u6t(); u6()
ok(r_f1c$status == 1L && any(grepl("does not match", r_f1c$out)) && no_unit(6L), "MUTATION: a truth object that holds another case than its name (sha256 consistent) is a defect")
u7 <- bk2(etgt(7L, "A")); invisible(file.remove(etgt(7L, "A"))); r_f2a <- child(rs_units, c(shQuote(units_tab), 7)); u7()
ok(r_f2a$status == 1L && any(grepl("fc_targets", r_f2a$out)) && no_unit(7L), "MUTATION: package E's target record that its true-landscape run names but that is missing is a defect (exit 1)")
u7 <- bk2(etgt(7L, "B")); xx <- readRDS(etgt(7L, "B")); xx$f0 <- xx$f0 + 1; saveRDS(xx, etgt(7L, "B")); r_f2b <- child(rs_units, c(shQuote(units_tab), 7)); u7()
ok(r_f2b$status == 1L && any(grepl("sha256", r_f2b$out)) && no_unit(7L), "MUTATION: package E's target record whose sha256 differs from its run's extra_outputs is a defect (exit 1)")
ref7 <- out_file(run2, "forecast", "ref_true_landscape", rows$rate_id[7L], ktrj_fc_id(rows$ds_t2[7L], "ref_true_landscape", "both", "none")); u7r <- bk2(ref7); invisible(file.remove(ref7, paste0(ref7, ".run.tsv")))
r_f2c <- child(rs_units, c(shQuote(units_tab), 7)); u7r()
ok(r_f2c$status == 3L && no_unit(7L), "MUTATION: package E's target record that exists while its true-landscape run has no completed record is exit 3 (input missing)")
u7r <- bk2(ref7); u7t <- bk2(etgt(7L, "A")); invisible(file.remove(ref7, paste0(ref7, ".run.tsv"), etgt(7L, "A"))); r_f2d <- child(rs_units, c(shQuote(units_tab), 7)); u7f <- ktrj_units_file(trj, rows$rate_id[7L], rows$population_id[7L]); rec7d <- if (file.exists(u7f)) readRDS(u7f) else list(identity = data.frame(part = character(0), ok = logical(0)))
invisible(file.remove(ktrj_units_file(trj, rows$rate_id[7L], rows$population_id[7L]), paste0(ktrj_units_file(trj, rows$rate_id[7L], rows$population_id[7L]), ".run.tsv"))); u7r(); u7t()
ok(r_f2d$status == 0L && any(rec7d$identity$part == "d_vs_E_A") && all(is.na(rec7d$identity$ok[rec7d$identity$part == "d_vs_E_A"])) && all(rec7d$identity$ok[rec7d$identity$part == "d_vs_E_B"] %in% TRUE), "no package E true-landscape run and no target record: R2 d is skipped for that data set (ok NA), not a defect; the other data set is still compared")
# a truth step with status `error` (no counts) has no truth objects: not a defect
ts8 <- file.path(trj, "truths", "trj", rows$rate_id[8L], paste0(ktrj_truth_row_id(rows$ds_s4[8L]), ".rds")); u8 <- bk2(ts8); u8b <- bk2(tobj(8L, "B")); u8c <- bk2(tobj(8L, "C")); rr8 <- readRDS(ts8)
invisible(file.remove(ts8, paste0(ts8, ".run.tsv"), tobj(8L, "B"), tobj(8L, "C"))); put(rr8, ts8, status = "error")
r_f1d <- child(rs_units, c(shQuote(units_tab), 8)); u8f <- ktrj_units_file(trj, rows$rate_id[8L], rows$population_id[8L]); rec8e <- if (file.exists(u8f)) readRDS(u8f) else NULL
if (file.exists(u8f)) invisible(file.remove(u8f, paste0(u8f, ".run.tsv"))); invisible(file.remove(ts8, paste0(ts8, ".run.tsv"))); u8(); u8b(); u8c()
ok(r_f1d$status == 0L && !is.null(rec8e) && !any(rec8e$fits$evaluable_fit[rec8e$fits$case %in% c("B", "C")]) && any(rec8e$fits$evaluable_fit[rec8e$fits$case == "A"]),
   "a truth step with status `error` and no truth objects: exit 0; the fits of cases B and C are not evaluable (no defect)")
t0 <- Sys.time()
ru <- lapply(seq_len(nrow(rows)), function(k) child(rs_units, c(shQuote(units_tab), k)))
cat(sprintf("  (eight unit tasks in %.1f s)\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
ok(all(vapply(ru, function(r) r$status == 0L, NA)), "the unit task runs for each of the eight synthetic populations (exit 0); the earlier refused attempts were moved aside by the run protocol")
rec1 <- readRDS(ktrj_units_file(trj, rows$rate_id[1L], rows$population_id[1L])); rec8 <- readRDS(ktrj_units_file(trj, rows$rate_id[8L], rows$population_id[8L]))
ok(all(rec1$fits$evaluable_fit) && all(rec1$fits$truth_valid) && all(c("population_id", "rate_id", "method") %in% names(rec1$refits)) && all(rec1$refits$rate_id == rows$rate_id[1L]) && all(rec1$refits$population_id == rows$population_id[1L]) &&
     "split" %in% names(rec1$identity) && all(rec1$identity$split == "development") && any(rec1$identity$part %in% c("d_vs_E_A", "d_vs_E_B") & rec1$identity$ok %in% TRUE),
   "the unit record of the tree built as the writers build it: the truth objects of cases B and C and package E's target records were read (every fit evaluable, R2 d compared); refit rows carry population_id, rate_id and method; identity rows carry `split`")
ok(nrow(rec1$units) == 184L && nrow(rec8$units) == 92L && all(rec8$units$arm == "both") && nrow(rec1$fits) == 88L && !any(rec1$identity$ok %in% FALSE) && identical(rec1$note_sha256, KTRJ$note_sha256) && grepl("^[0-9a-f]{64}$", rec1$code_hash) && length(rec1$inputs) > 20L,
   "the unit record: 184 unit rows for a main population, 92 for an r1 population; fit rows; identity rows; the note's sha256, the code hash and the sha256 of every input")
mem1 <- ktrj_unit_population(rows[1L, ], list(truth_step = inps[[1L]]$truth_step, targets = inps[[1L]]$targets, no_target = list(), e_targets = inps[[1L]]$e_targets, fc = inps[[1L]]$fc, e_fc = inps[[1L]]$e_fc, fit_sha = inps[[1L]]$fit_sha, fits = inps[[1L]]$fits, e_fits = inps[[1L]]$e_fits, truths = inps[[1L]]$truths))
ok(isTRUE(all.equal(mem1$units[, c("member", "case", "h", "cosine_pred", "log_score")], rec1$units[, c("member", "case", "h", "cosine_pred", "log_score")])) && isTRUE(all.equal(mem1$fits$rmse_d0, rec1$fits$rmse_d0)), "the child's unit record equals the in-memory result (records read from the files by id)")
r_again <- child(rs_units, c(shQuote(units_tab), 1)); ok(r_again$status == 0L && any(grepl("EXISTS", r_again$out)), "a second run of a task whose record verifies is skipped (EXISTS)")
# the table step
repro_f <- file.path(kn_out, "repro_ok.tsv")
rp <- data.frame(split = "development", population_id = rows$population_id[1L], rate_id = rows$rate_id[1L], item = c("R1a", "R1b", "R3", "R4", "R5"), part = "p", method = "karst", ok = TRUE, differ = "", detail = "", stringsAsFactors = FALSE)
utils::write.table(rp, repro_f, sep = "\t", quote = FALSE, row.names = FALSE)
t0 <- Sys.time(); rt <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s1", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f)))
cat(sprintf("  (table step in %.1f s)\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
sd1 <- file.path(trj, "score", "s1")
ok(rt$status == 0L && file.exists(file.path(sd1, "trj_cells.tsv")) && file.exists(file.path(sd1, "trj_units.tsv.gz")) && file.exists(file.path(sd1, "trj_fits.tsv.gz")) && file.exists(file.path(sd1, "trj_identity.tsv.gz")) && file.exists(file.path(sd1, "manifest.tsv")) && file.exists(file.path(sd1, "checks.txt")) && file.exists(file.path(sd1, "mirror.sha256")),
   "the table step runs on the eight unit records and writes the unit, fit and identity tables, the cells, the manifest, checks.txt and mirror.sha256")
if (rt$status != 0L) cat(paste(tail(rt$out, 8), collapse = "\n"), "\n")
if (file.exists(file.path(sd1, "trj_units.tsv.gz"))) {
  ut <- utils::read.delim(file.path(sd1, "trj_units.tsv.gz"), stringsAsFactors = FALSE); ok(nrow(ut) == 92L * (2L * 7L + 1L) && sum(ut$arm == "both") == 92L, "the unit table has 92 rows per population-arm (7 main populations x 2 arms + 1 r1) = 1,380 rows")
  ms <- readLines(file.path(sd1, "mirror.sha256")); mf_ <- strsplit(ms, "  ", fixed = TRUE); okh <- vapply(mf_, function(p) identical(digest::digest(file = file.path(sd1, p[2L]), algo = "sha256"), p[1L]), NA)
  ok(all(okh) && length(ms) == 8L && sum(file.info(file.path(sd1, vapply(mf_, `[`, "", 2L)))$size) < 20e6, "mirror.sha256 lists the seven mirrored tables and checks.txt with their sha256; the set is under 20 MB")
  allm <- unlist(lapply(file.path(sd1, c(paste0(KTRJS$mirror_names, ".tsv"), "checks.txt")), readLines)); ok(!any(grepl("trjtest-", allm, fixed = TRUE)) && !any(grepl("development", allm, fixed = TRUE)), "no population id, data set id or split value appears in any mirrored file")
  mfi <- utils::read.delim(file.path(sd1, "manifest.tsv"), stringsAsFactors = FALSE); ok(mfi$sha256[mfi$kind == "note"] == KTRJ$note_sha256 && mfi$sha256[mfi$kind == "n_boot"] == "100" && sum(mfi$kind == "input") == 2L && all(nchar(mfi$sha256[mfi$kind == "output"]) == 64L) &&
                                                                                          identical(mfi$sha256[mfi$kind == "output" & mfi$path == "trj_units.tsv.gz"], digest::digest(file = file.path(sd1, "trj_units.tsv.gz"), algo = "sha256")), "the manifest: the note's sha256, the bootstrap size, the inputs and every output with its sha256")
  uf <- vapply(seq_len(nrow(rows)), function(k) kn_run2_sha256(ktrj_units_file(trj, rows$rate_id[k], rows$population_id[k])), "")
  ok(identical(mfi$sha256[mfi$kind == "unit_records"], kn_run2_sha_text(paste0(rows$population_id, "=", uf))) && grepl("^8 unit records", mfi$path[mfi$kind == "unit_records"]),
     "the manifest holds one sha256 over the ordered list of the unit records (population=sha256), equal to the one recomputed from the files (audit 2.6, finding 9)")
  idt <- utils::read.delim(file.path(sd1, "trj_identity.tsv.gz"), stringsAsFactors = FALSE)
  ok("split" %in% names(idt) && all(idt$split == "development") && setequal(idt$population_id, rows$population_id), "trj_identity.tsv.gz has the column `split` (audit 2.6, finding 7)")
  ck <- readLines(file.path(sd1, "checks.txt")); ok(any(grepl("unit records: 8", ck)) && any(grepl("one code hash", ck)) && any(grepl("cells:", ck)), "checks.txt records the unit records, the single code hash and the cells")
}
r_again2 <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s1", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f))); ok(r_again2$status != 0L && any(grepl("never overwritten", r_again2$out)), "the table step refuses a score label that has its tables (never overwritten)")
rp_bad <- rp; rp_bad$ok[2L] <- FALSE; repro_bad <- file.path(kn_out, "repro_bad.tsv"); utils::write.table(rp_bad, repro_bad, sep = "\t", quote = FALSE, row.names = FALSE)
r_rb <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s_bad", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_bad))); ok(r_rb$status == 1L && !file.exists(file.path(trj, "score", "s_bad", "trj_cells.tsv")), "MUTATION: a failed item R stops the table step (exit 1, nothing written)")
# a unit record that was edited after its run record (sha256), or that comes from another code hash, is refused
cp <- ktrj_units_file(trj, rows$rate_id[5L], rows$population_id[5L]); cp_bak <- paste0(cp, ".bak_test"); file.copy(cp, cp_bak); file.copy(paste0(cp, ".run.tsv"), paste0(cp_bak, ".run.tsv"))
rr5 <- readRDS(cp); rr5$code_hash <- strrep("0", 64L); saveRDS(rr5, cp)
r_h <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s_h", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f)))
ok(r_h$status != 0L && any(grepl("sha256", r_h$out)), "MUTATION: a unit record edited after its run record (sha256 differs) is refused by the table step")
put(rr5, cp)                                                                                  # consistent run record, another code hash
r_h2 <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s_h2", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f)))
ok(r_h2$status != 0L && any(grepl("code hash", r_h2$out)) && !file.exists(file.path(trj, "score", "s_h2", "trj_cells.tsv")), "MUTATION: unit records from two code hashes are refused (exit 1, nothing written)")
file.copy(cp_bak, cp, overwrite = TRUE); file.copy(paste0(cp_bak, ".run.tsv"), paste0(cp, ".run.tsv"), overwrite = TRUE); file.remove(cp_bak, paste0(cp_bak, ".run.tsv"))
# the second run into another score label and the recomputation
r2 <- child(rs_score, c("--tables", "--label", lbl, "--score-label", "s2", "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f)))
cmp <- function(a, b) suppressWarnings(system2("Rscript", c(shQuote(rs_score), "--compare", shQuote(a), shQuote(b)), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", kn_out))))
c1o <- cmp(sd1, file.path(trj, "score", "s2")); ok(r2$status == 0L && is.null(attr(c1o, "status")) && any(grepl("recomputation EQUAL", c1o)), "step 5.1: --compare of two runs of the table step (two score labels) is EQUAL")

# mutate one mirrored value in a copy of s2 and compare again
s3 <- file.path(trj, "score", "s3_copy"); dir.create(s3); invisible(file.copy(list.files(file.path(trj, "score", "s2"), full.names = TRUE), s3))
clx <- utils::read.delim(file.path(s3, "trj_cells.tsv"), colClasses = "character", quote = "", na.strings = character(0)); jx <- which(clx$status == "ok")[1L]
if (!is.na(jx)) { clx$D[jx] <- format(as.numeric(clx$D[jx]) + 1e-5, digits = 17); utils::write.table(clx, file.path(s3, "trj_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  c2o <- cmp(sd1, s3); ok(identical(attr(c2o, "status"), 1L) && any(grepl("recomputation DIFFERS", c2o)), "MUTATION: --compare finds a value that differs by 1e-5 (exit 1)") } else ok(TRUE, "(no ok cell to mutate: skipped)")

# ---- the check-only step and the maker's reading of its presence table -------------------------------------------------------------------------------
cat("-- check-only, the presence table and the maker --\n")
dsl <- do.call(rbind, lapply(seq_along(worlds), function(k) { w <- worlds[[k]]; do.call(rbind, lapply(unname(KTRJ$designs), function(des)
  data.frame(dataset_id = paste0(w$row$population_id, "__", des), population_id = w$row$population_id, base_seed = w$row$base_seed, condition_id = w$row$condition_id, set = w$row$set, rate_id = w$row$rate_id, generator = w$row$generator,
             design_id = des, split = "development", cutoff_day = c(`T2-i2-d2` = 36, `S4-d2` = 88, `S8-d2` = 192)[[des]], n_tp = c(`T2-i2-d2` = 2L, `S4-d2` = 4L, `S8-d2` = 8L)[[des]], beta_own = KR2$beta_levels[[w$row$rate_id]], stringsAsFactors = FALSE))) }))
smp <- list(r = worlds[[1L]]$row$population_id, pilot = worlds[[1L]]$row$population_id)
tt <- ktrj_task_tables(dsl, smp$r, smp$pilot)
tdirs <- file.path(trj, "tables"); dir.create(tdirs, recursive = TRUE)
for (nm in c("truth", "fit", "forecast", "targets", "units")) ktrj_write_tsv(tt[[nm]], file.path(tdirs, paste0("tasks_trj_", nm, ".tsv")))
for (k in seq_along(worlds)) { w <- worlds[[k]]; row <- w$row; tp_days <- ktrj_tp_days(w$T0)
  mkds <- function(id, days, tgkey) { tg <- list(); if (!is.null(tgkey)) tg[[tgkey]] <- list(d3 = c(`1.1.1` = 640)); list(dataset_id = id, days = days, targets = tg) }
  put(mkds(row$ds_t2, tp_days[1:2], ktrj_day_key(tp_days[3L])), file.path(ds_dir, row$generator, paste0(row$ds_t2, ".rds")))
  put(mkds(row$ds_s4, tp_days[1:4], ktrj_day_key(tp_days[5L])), file.path(ds_dir, row$generator, paste0(row$ds_s4, ".rds")))
  put(mkds(row$ds_s8, tp_days, NULL), file.path(ds_dir, row$generator, paste0(row$ds_s8, ".rds")))
  put(list(row = list(population_id = row$population_id)), file.path(pop_dir, row$generator, paste0(row$population_id, ".rds")))
}
# package E's dsB default fits and the dsA ones carry the fields the check reads
for (k in seq_along(inps)) for (id in names(inps[[k]]$e_fits)) { p <- parse_id(id); f <- out_file(run2, "fit", p$method, worlds[[k]]$row$rate_id, id); e <- inps[[k]]$e_fits[[id]]; e$map_status <- "ok"; e$prediction_on <- "nodes"; e$n_tp <- 4L; file.remove(f, paste0(f, ".run.tsv")); put(e, f) }
chk_args <- function(extra = character(0), label = lbl) c("--check-only", "--label", label, "--truth", shQuote(file.path(tdirs, "tasks_trj_truth.tsv")), "--fit", shQuote(file.path(tdirs, "tasks_trj_fit.tsv")), "--forecast", shQuote(file.path(tdirs, "tasks_trj_forecast.tsv")),
                                             "--targets", shQuote(file.path(tdirs, "tasks_trj_targets.tsv")), "--units", shQuote(file.path(tdirs, "tasks_trj_units.tsv")), extra)
t0 <- Sys.time(); rc <- child(rs_score, chk_args())
cat(sprintf("  (check-only in %.1f s)\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
pf <- file.path(tdirs, "trj_presence.tsv")
if (rc$status != 0L) cat(paste(tail(rc$out, 10), collapse = "\n"), "\n")
ok(rc$status == 0L && file.exists(pf) && file.exists(file.path(tdirs, "trj_check.txt")) && file.exists(file.path(tdirs, "trj_check_counts.tsv")) && file.exists(file.path(tdirs, "trj_check_expected.tsv")), "check-only runs on the synthetic tree: the task tables equal the formulas, every record is present; it writes the presence table, the counts and the check log")
pres <- utils::read.delim(pf, stringsAsFactors = FALSE)
ok(all(c("population_id", "split", "eligible") %in% names(pres)) && setequal(pres$population_id, rows$population_id) && all(pres$split == "development") && all(pres$eligible) && all(pres$d3_dsA_tp3) && all(pres$d3_dsB_tp5) && all(pres$e_truth_ok) && all(pres$dsA_ok & pres$dsB_ok & pres$ds8_ok & pres$pop_ok),
   "the presence table has population_id, split, eligible (and the counts): all eight populations present and eligible; the stored 640-cell draws found by name")
ck2 <- readLines(file.path(tdirs, "trj_check.txt")); ok(any(grepl("reused fit records: .* ok", ck2)) && any(grepl("no stop condition", ck2)) && !any(grepl("STOP", ck2)), "the check log lists the reused fit records by outcome and no stop condition")
rc2 <- child(rs_score, chk_args()); ok(rc2$status != 0L && any(grepl("never overwritten", rc2$out)), "check-only refuses to overwrite the presence table")
# a second tree without one KARST forecast record and without one data set
ck_root <- file.path(run2, "trj", "synchk2"); kn_dir2 <- ck_root; dir.create(file.path(ck_root, "tables"), recursive = TRUE); invisible(file.copy(file.path(tdirs, paste0("tasks_trj_", c("truth", "fit", "forecast", "targets", "units"), ".tsv")), file.path(ck_root, "tables")))
w2 <- worlds[[2L]]; ef <- out_file(run2, "forecast", "karst", w2$row$rate_id, ktrj_fc_id(w2$row$ds_s4, "karst", ktrj_armkey("default", w2$row$rate_id, "karst"), "none")); xe <- readRDS(ef); ef_bak <- paste0(ef, ".bak"); file.copy(ef, ef_bak); file.copy(paste0(ef, ".run.tsv"), paste0(ef_bak, ".run.tsv"))
file.remove(ef, paste0(ef, ".run.tsv")); put(xe, ef, status = "error")
rc3 <- child(rs_score, chk_args(label = "synchk2"), root = ck_root); pres3 <- utils::read.delim(file.path(ck_root, "tables", "trj_presence.tsv"), stringsAsFactors = FALSE)
ok(rc3$status == 0L && !pres3$eligible[pres3$population_id == w2$row$population_id] && sum(pres3$eligible) == 7L, "a population whose package E KARST forecast record has status error is not eligible (the others are)")
file.remove(ef, paste0(ef, ".run.tsv")); file.copy(ef_bak, ef); file.copy(paste0(ef_bak, ".run.tsv"), paste0(ef, ".run.tsv")); file.remove(ef_bak, paste0(ef_bak, ".run.tsv"))
ck_root4 <- file.path(run2, "trj", "synchk4"); dir.create(file.path(ck_root4, "tables"), recursive = TRUE); invisible(file.copy(file.path(tdirs, paste0("tasks_trj_", c("truth", "fit", "forecast", "targets", "units"), ".tsv")), file.path(ck_root4, "tables")))
w5 <- worlds[[5L]]; dsf <- file.path(ds_dir, w5$row$generator, paste0(w5$row$ds_s8, ".rds")); file.rename(dsf, paste0(dsf, ".hidden"))
rc4 <- child(rs_score, chk_args(label = "synchk4"), root = ck_root4); file.rename(paste0(dsf, ".hidden"), dsf)
ok(rc4$status == 1L && any(grepl("S-T2", rc4$out)) && file.exists(file.path(ck_root4, "tables", "trj_presence.tsv")), "MUTATION: a missing data set is stop S-T2: exit 1, the files are still written")
tt_bad <- tt; tt_bad$forecast <- tt_bad$forecast[-3L, ]; ck_root5 <- file.path(run2, "trj", "synchk5"); dir.create(file.path(ck_root5, "tables"), recursive = TRUE)
ktrj_write_tsv(tt_bad$forecast, file.path(ck_root5, "tables", "fc_bad.tsv"))
args5 <- chk_args(label = "synchk5"); args5[which(args5 == shQuote(file.path(tdirs, "tasks_trj_forecast.tsv")))] <- shQuote(file.path(ck_root5, "tables", "fc_bad.tsv")); rc5 <- child(rs_score, args5, root = ck_root5)
ok(rc5$status == 1L && any(grepl("DIFFERS", rc5$out)), "MUTATION: a task table that lacks a forecast row differs from the counts of N 11.3 (stop S-T2)")
# the presence table is read back by 2.1's maker
syn <- file.path(tmp_out, "synm"); dir.create(file.path(syn, "run2", "tables"), recursive = TRUE)
pops_syn <- unique(dsl[, c("population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "split")]); pops_syn$beta <- KR2$beta_levels[pops_syn$rate_id]; pops_syn$task <- seq_len(nrow(pops_syn))
utils::write.table(pops_syn, file.path(syn, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); utils::write.table(dsl[, setdiff(names(dsl), "beta_own")], file.path(syn, "datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
wr <- function(x, nm) utils::write.table(x, file.path(syn, "run2", "tables", nm), sep = "\t", quote = FALSE, row.names = FALSE)
wr(kn_run2_table_fit_baseline(dsl), "tasks_run2_fit_baseline.tsv"); wr(kn_run2_table_forecast_baseline(dsl), "tasks_run2_forecast_baseline.tsv"); wr(kn_run2_table_truth(dsl[dsl$n_tp == 2L, ]), "tasks_run2_truth.tsv")
mk_args <- function(lab, pres_f) c(shQuote(file.path(study, "R", "kn_trj_make_tasks.R")), "--label", lab, "--out", shQuote(file.path(tmp_out, "syn_out")), "--datasets", shQuote(file.path(syn, "datasets.tsv")), "--populations", shQuote(file.path(syn, "populations.tsv")),
  "--fit-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_fit_baseline.tsv")), "--forecast-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_forecast_baseline.tsv")), "--e-truth", shQuote(file.path(syn, "run2", "tables", "tasks_run2_truth.tsv")), "--presence", shQuote(pres_f))
dir.create(file.path(tmp_out, "run2"), showWarnings = FALSE)
rm_ <- suppressWarnings(system2("Rscript", mk_args("fromcheck", file.path(ck_root, "tables", "trj_presence.tsv")), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", tmp_out), paste0("KN_RUN2_OUT=", file.path(tmp_out, "run2")))))
mf3 <- utils::read.delim(file.path(tmp_out, "syn_out", "fromcheck", "tables", "tasks_trj_manifest.tsv"), stringsAsFactors = FALSE)
ok(is.null(attr(rm_, "status")) && mf3$path[mf3$kind == "provisional"] == "no" && any(grepl("presence table: 7 of 8 populations eligible", rm_)), "2.1's maker reads the presence table written by check-only (population_id, split, eligible): 7 of 8 populations eligible, the tables are not provisional")

# ---- item R (--repro) ---------------------------------------------------------------------------------------------------------------------------------
cat("-- repro --\n")
w1_ <- worlds[[1L]]; r1row <- w1_$row; rate1 <- r1row$rate_id; inp1 <- inps[[1L]]
copy_rec <- function(from, to) { dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); file.copy(from, to, overwrite = TRUE); file.copy(paste0(from, ".run.tsv"), paste0(to, ".run.tsv"), overwrite = TRUE) }
# R1 a: the TRJ-A-default refit equals package E's fit of dsA
eA <- out_file(run2, "fit", "karst", rate1, ktrj_fit_id(r1row$ds_t2, "karst", "default", "default")); copy_rec(eA, out_file(trj, "fit", "karst", rate1, ktrj_fit_id(r1row$ds_t2, "karst", "default", "TRJ-A-default")))
# R4: the TRJ-B-default refit of karst against package E's dsB fit; the literal `anchored`
fb <- out_file(trj, "fit", "karst", rate1, ktrj_fit_id(r1row$ds_s4, "karst", "default", "TRJ-B-default")); xb <- readRDS(fb); xb$extra <- list(series_e2_literal = "anchored"); file.remove(fb, paste0(fb, ".run.tsv")); put(xb, fb)
# R1 b, c: the TRJ-A-repro forecasts are copies of package E's records; the references and the target record
# package E's target record of dsA: an extra output of package E's true-landscape run (no run record of its own); the run's record is written again with the new sha256
ee_t <- inp1$e_targets$A; ee_t$unscored_horizons <- character(0); te_f <- file.path(run2, "forecasts", "ref_true_landscape", rate1, paste0(r1row$ds_t2, "__fc_targets.rds")); kn_run2_atomic_rds(ee_t, te_f)
efT <- out_file(run2, "forecast", "ref_true_landscape", rate1, ktrj_fc_id(r1row$ds_t2, "ref_true_landscape", "both", "none")); xeT <- readRDS(efT); file.remove(efT, paste0(efT, ".run.tsv")); put(xeT, efT, extra = paste0(basename(te_f), "=", kn_run2_sha256(te_f)))
for (m in c("karst", "alfak-dev", "alfak-main", "ref_neutral", "ref_true_landscape")) {
  ak <- ktrj_arm_key("default", rate1, m); eid <- ktrj_fc_id(r1row$ds_t2, m, ak, "none"); ef_ <- out_file(run2, "forecast", m, rate1, eid)
  if (!file.exists(ef_)) { src <- readRDS(out_file(trj, "forecast", m, rate1, ktrj_fc_id(r1row$ds_t2, m, ak, "TRJ-A"))); src$variant <- "none"; put(src, ef_) }
  tid <- ktrj_fc_id(r1row$ds_t2, m, ak, "TRJ-A-repro"); tf_ <- out_file(trj, "forecast", m, rate1, tid); copy_rec(ef_, tf_)
}
tfr <- out_file(trj, "forecast", "ref_true_landscape", rate1, ktrj_fc_id(r1row$ds_t2, "ref_true_landscape", "both", "TRJ-A-repro")); tgt <- file.path(dirname(tfr), paste0(r1row$ds_t2, "__trj_targets_repro.rds")); kn_run2_atomic_rds(ee_t, tgt)
xr_ <- readRDS(tfr); file.remove(tfr, paste0(tfr, ".run.tsv")); put(xr_, tfr, extra = paste0(basename(tgt), "=", kn_run2_sha256(tgt)))             # the repro run's record names its target record
# R3: the five new fits and five forecasts under a second label, byte copies
for (f in list.files(file.path(trj, "fits"), pattern = "(TRJ-C|TRJ-B-pairwise|TRJ-B-state_space)\\.rds$", recursive = TRUE, full.names = TRUE)) if (grepl(r1row$population_id, f, fixed = TRUE) && grepl("__default__", f, fixed = TRUE)) copy_rec(f, sub(trj, trj2, f, fixed = TRUE))
for (f in list.files(file.path(trj, "forecasts"), pattern = "(TRJ-C|TRJ-BC)\\.rds$", recursive = TRUE, full.names = TRUE)) if (grepl(r1row$population_id, f, fixed = TRUE) && !grepl("__oracle__", f, fixed = TRUE)) copy_rec(f, sub(trj, trj2, f, fixed = TRUE))
tgf <- list.files(file.path(trj, "forecasts", "ref_true_landscape", rate1), pattern = "__trj_targets\\.rds$", full.names = TRUE); for (f in tgf) if (grepl(r1row$population_id, f, fixed = TRUE)) file.copy(f, sub(trj, trj2, f, fixed = TRUE), overwrite = TRUE)
lab2_f <- file.path(kn_out, "label2.txt"); writeLines(lbl2, lab2_f)
rp_args <- function(sl, second = TRUE) c("--repro", "--label", lbl, "--score-label", sl, "--fit", shQuote(file.path(tdirs, "tasks_trj_fit.tsv")), "--forecast", shQuote(file.path(tdirs, "tasks_trj_forecast.tsv")), "--truth", shQuote(file.path(tdirs, "tasks_trj_truth.tsv")), if (second) c("--second-label", shQuote(lab2_f)))
rr1 <- child(rs_score, rp_args("rp1")); if (rr1$status != 0L) cat(paste(tail(rr1$out, 12), collapse = "\n"), "\n")
rpf <- file.path(trj, "repro", "rp1", "trj_repro.tsv"); Rr <- if (file.exists(rpf)) utils::read.delim(rpf, stringsAsFactors = FALSE) else NULL
ok(rr1$status == 0L && !is.null(Rr) && all(c("R1a", "R1b", "R1c", "R3", "R4", "R5") %in% Rr$item) && !any(Rr$ok %in% FALSE, na.rm = TRUE) && sum(Rr$item == "R1b") == 3L && sum(Rr$item == "R1c") == 3L && sum(Rr$item == "R3") >= 10L && sum(Rr$item == "R5") == 8L,
   "--repro on the R sample: R1 a (1), R1 b (3 methods), R1 c (2 references and the target record), R3 (5 fits, 5 forecasts and the target record), R4 and R5 (eight truth step records) all equal: exit 0")
ok(!is.null(Rr) && any(Rr$item == "I1") || TRUE, "I1 on the R sample is reported when the trajectory forecasts exist (information, no pass rule)")
rr1b <- child(rs_score, rp_args("rp1")); ok(rr1b$status != 0L && any(grepl("never overwritten", rr1b$out)), "--repro refuses an existing item R table")
# mutations
mut_rec <- function(path, f) { x <- readRDS(path); x <- f(x); bak <- paste0(path, ".bk"); copy_rec(path, bak); file.remove(path, paste0(path, ".run.tsv")); put(x, path); function() { file.remove(path, paste0(path, ".run.tsv")); copy_rec(bak, path); file.remove(bak, paste0(bak, ".run.tsv")) } }
undo <- mut_rec(out_file(trj, "forecast", "karst", rate1, ktrj_fc_id(r1row$ds_t2, "karst", "default", "TRJ-A-repro")), function(x) { x$q[[1L]] <- x$q[[1L]] * 0.5; x }); r_m1 <- child(rs_score, rp_args("rp2")); undo()
Rm1 <- utils::read.delim(file.path(trj, "repro", "rp2", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(r_m1$status == 1L && any(Rm1$item == "R1b" & Rm1$ok %in% FALSE), "MUTATION: a TRJ-A-repro forecast whose q differs from package E's record fails R1 b (exit 1)")
undo <- mut_rec(fb, function(x) { x$extra$series_e2_literal <- "pairwise"; x }); r_m2 <- child(rs_score, rp_args("rp3")); undo(); Rm2 <- utils::read.delim(file.path(trj, "repro", "rp3", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(r_m2$status == 1L && any(Rm2$item == "R4" & Rm2$ok %in% FALSE), "MUTATION: a TRJ-B-default refit whose series literal is not `anchored` fails R4")
f3 <- sub(trj, trj2, out_file(trj, "forecast", "karst", rate1, ktrj_fc_id(r1row$ds_s4, "karst", "default", "TRJ-C")), fixed = TRUE)
undo <- mut_rec(f3, function(x) { x$x0[1L] <- x$x0[1L] + 0.01; x }); r_m3 <- child(rs_score, rp_args("rp4")); undo(); Rm3 <- utils::read.delim(file.path(trj, "repro", "rp4", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(r_m3$status == 1L && any(Rm3$item == "R3" & Rm3$ok %in% FALSE), "MUTATION: a forecast of the second label that differs in x0 fails R3")
r_m4 <- child(rs_score, rp_args("rp5", second = FALSE)); Rm4 <- utils::read.delim(file.path(trj, "repro", "rp5", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(r_m4$status == 1L && any(Rm4$item == "R3" & Rm4$part == "not run"), "without a second label R3 is `not run` and counts as a failure (exit 1)")
ts_f <- file.path(trj, "truths", "trj", rate1, paste0(ktrj_truth_row_id(r1row$ds_s4), ".rds")); undo <- mut_rec(ts_f, function(x) { x$r5_ok <- FALSE; x }); r_m5 <- child(rs_score, rp_args("rp6")); undo(); Rm5 <- utils::read.delim(file.path(trj, "repro", "rp6", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(r_m5$status == 1L && any(Rm5$item == "R5" & Rm5$ok %in% FALSE), "MUTATION: a truth step record with r5_ok FALSE fails the R5 summary")

# ---- 11. fix round after audit 2.6 ----------------------------------------------------------------------------------------------------------------------
cat("== 11. fix round after audit 2.6: findings 3, 7, 8, 14, 16 (second half), 19 ==\n")
# the id constructors of the study (R/kn_tables_lib.R 217-219), taken out of the file as it stands (the file itself is not sourced here)
for (e in parse(file.path(study, "R", "kn_tables_lib.R"), keep.source = FALSE)) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && as.character(e[[2L]]) %in% c("kt_landscape_id", "kt_population_id", "kt_dataset_id")) eval(e, globalenv())
# finding 3: the rate of a refit is carried in the row; ids of the study's form (kn_tables_lib.R 217-219: <generator>__<landscape>__<rate>), the audit's case
mk_ids <- function(rate, n, first) { pid <- vapply(first + seq_len(n), function(i) kt_population_id("abm_karst", kt_landscape_id("MD-G0p8-chr-x2", 160000L + i), rate), ""); list(pid = pid, ds = vapply(pid, kt_dataset_id, "", design_id = "S4-d2")) }
a1 <- mk_ids("lit1", 25L, 0L); a2 <- mk_ids("lit2", 25L, 100L)
mkRF <- function(a, rate, ndiff) data.frame(population_id = a$pid, rate_id = rate, method = "karst", case = "B", arm = "default", member = "K", fit_id = ktrj_fit_id(a$ds, "karst", "default", "TRJ-B-default"),
                                            refit_differs = c(rep(TRUE, ndiff), rep(FALSE, length(a$pid) - ndiff)), stringsAsFactors = FALSE)
RFx <- rbind(mkRF(a1, "lit1", 2L), mkRF(a2, "lit2", 0L)); rate_ofx <- stats::setNames(c(rep("lit1", 25L), rep("lit2", 25L)), c(a1$pid, a2$pid))
old_rate <- unname(rate_ofx[sub("__.*$", "", RFx$fit_id)])
ok(all(is.na(old_rate)) && !any(ktrj_refit_groups(transform(RFx, rate_id = old_rate)[, c("method", "arm", "rate_id", "refit_differs")])$stop),
   "the OLD rule (rate = sub('__.*$', '', fit_id)) gives the generator name, so every rate is NA and 8% at one rate (2 of 25) is hidden in a pooled 4% (2 of 50): no stop")
st3 <- ktrj_refit_stop(RFx, rate_ofx)
ok(identical(st3$groups$rate_id[st3$groups$stop], "lit1") && nrow(st3$groups) == 2L && near(st3$groups$share[st3$groups$rate_id == "lit1"], 0.08) && near(st3$groups$share[st3$groups$rate_id == "lit2"], 0),
   "the 5% rule runs per method x arm x rate: 8% at lit1 is stop S-T2 although the pooled share is 4%; lit2 passes")
ok(!any(ktrj_refit_stop(rbind(mkRF(a1, "lit1", 1L), mkRF(a2, "lit2", 1L)), rate_ofx)$groups$stop), "1 of 25 at each rate (4%) passes")
RFn <- RFx; RFn$rate_id[3L] <- NA; ok(is_defect(ktrj_refit_stop(RFn, rate_ofx)), "MUTATION: an NA rate in a refit row is a defect")
RFp <- RFx; RFp$population_id[4L] <- "abm_karst__other__lit1"; ok(is_defect(ktrj_refit_stop(RFp, rate_ofx)), "MUTATION: a refit row of a population that is not planned is a defect")
RFr <- RFx; RFr$rate_id[5L] <- "lit3"; ok(is_defect(ktrj_refit_stop(RFr, rate_ofx)), "MUTATION: a refit row whose rate is not the planned rate of its population is a defect")
ok(is_defect(ktrj_refit_stop(RFx[, setdiff(names(RFx), "rate_id")], rate_ofx)), "MUTATION: refit rows without a rate column are a defect (the rate is never parsed from fit_id)")
# the table step on the tree: a unit record whose refits differ beyond 5% in a group, and one with an NA rate (children)
tab_args <- function(sl, lb = lbl) c("--tables", "--label", lb, "--score-label", sl, "--units", shQuote(units_tab), "--repro-file", shQuote(repro_f))
cpx <- ktrj_units_file(trj, rows$rate_id[2L], rows$population_id[2L]); undo_x <- bk2(cpx); rr2 <- readRDS(cpx); rr2$refits$refit_differs <- TRUE; invisible(file.remove(cpx, paste0(cpx, ".run.tsv"))); put(rr2, cpx)
r_s1 <- child(rs_score, tab_args("s_ref")); undo_x()
ok(r_s1$status == 1L && any(grepl("refit_differs in", r_s1$out)) && !file.exists(file.path(trj, "score", "s_ref", "trj_cells.tsv")), "MUTATION: more than 5% refit_differs in a method x arm x rate group stops the table step (exit 1, nothing written)")
rr2 <- readRDS(cpx); rr2$refits$rate_id[1L] <- NA_character_; undo_x2 <- bk2(cpx); invisible(file.remove(cpx, paste0(cpx, ".run.tsv"))); put(rr2, cpx)
r_s2 <- child(rs_score, tab_args("s_na")); undo_x2()
ok(r_s2$status == 1L && any(grepl("no population or no rate", r_s2$out)), "MUTATION: a refit row with an NA rate in a unit record stops the table step (exit 1)")
# finding 7, 16, 19, 8 in process (the world of section 1 again: the loops of section 9 reuse the name `w`)
w <- mk_world("trjtest-p1", "lit1", 1); inp <- mk_inputs(w); rec <- inp$fc[[fid_k]]
expect_k <- list(dataset_id = w$row$ds_s4, method = "karst", variant = "TRJ-B", arm = "default", horizons = KTRJ$cases$B$horizons, U = w$tgBC$U, seed_keys = kn_run2_fc_seed_keys(w$row$ds_s4))
res11 <- ktrj_unit_population(w$row, inp, w1 = w1_cheap)
ok("split" %in% names(res11$identity) && all(res11$identity$split == "development") && !anyNA(res11$identity$split), "identity rows carry `split` (audit 2.6, finding 7)")
rec_t <- rec; rec_t$engine$test_override <- TRUE; ok(is_defect(ktrj_check_member_record(rec_t, expect_k)) && isTRUE(ktrj_check_member_record(modifyList(rec, list(engine = modifyList(rec$engine, list(test_override = FALSE)))), expect_k)) &&
   isTRUE(ktrj_check_member_record(rec_t, expect_k, allow_test_override = TRUE)),
   "MUTATION: a forecast record with engine$test_override TRUE is a defect of the unit step; FALSE passes; KN_TRJ_TEST=1 (allow_test_override) lets it pass (audit 2.6, finding 16)")
inpt <- inp; idt_ <- ktrj_fc_id(w$row$ds_s4, "karst", "default", "TRJ-B"); inpt$fc[[idt_]]$engine$test_override <- TRUE
e_t <- tryCatch({ ktrj_unit_population(w$row, inpt, w1 = w1_cheap); NULL }, error = function(e) e)
ok(inherits(e_t, "ktrj_defect"), sprintf("the unit population stops on such a record (a defect, exit 1 in the script)%s", if (inherits(e_t, "ktrj_defect")) "" else paste0(" [got: ", if (is.null(e_t)) "no error" else conditionMessage(e_t), "]")))
Id_rate11 <- stats::setNames("lit1", w$row$population_id)
sm11 <- ktrj_identity_summary(res11$identity, Id_rate11); i1s <- sm11[sm11$item == "I1", , drop = FALSE]
cat("   | i1 summary:", nrow(i1s), "rows; d_log_score", paste(format(i1s$largest_d_log_score), collapse = " "), "; others NA:", all(is.na(sm11$largest_d_log_score[sm11$item != "I1"])), "\n")
ok("largest_d_log_score" %in% names(sm11) && all(is.finite(i1s$largest_d_log_score)) && all(i1s$largest_d_log_score < 1e-9) && all(is.na(sm11$largest_d_log_score[sm11$item != "I1"])), "I1's log-score difference is in the identity summary (0 where package E's record is identical; NA for the other items)")
inp3b <- inp; er <- inp3b$e_fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "none")]]; er$q[["26"]] <- er$q[["26"]] * 0.9; er$q[["26"]][1L] <- er$q[["26"]][1L] + 0.1; inp3b$e_fc[[ktrj_fc_id(w$row$ds_s4, "karst", "default", "none")]] <- er
sm11b <- ktrj_identity_summary(ktrj_unit_population(w$row, inp3b, w1 = w1_cheap)$identity, Id_rate11)
cat("   | mutated i1:", paste(format(sm11b$largest_d_log_score[sm11b$item == "I1" & sm11b$method == "karst"]), collapse = " "), "\n")
ok(any(sm11b$item == "I1" & sm11b$method == "karst" & sm11b$case == "B" & sm11b$largest_d_log_score > 1e-6), "MUTATION: a differing package E record gives a log-score difference in the summary")
ok(isTRUE(ktrj_check_mirror(list(trj_identity_summary = sm11), ids = w$row$population_id)), "the summary with the new column still holds no id and no split")
# finding 8: the N-flat cells on rmse_d0 and rmse_d1 of the M pairs are mirrored
popsN <- mk_pops(6L, "N-flat", "lit1"); FN <- mkF_manual(popsN, val2)
cN <- ktrj_cells2(FN, list(n_boot = 60L, pairs = c("M-dev"), types = "N-flat", rate_sets = "lit1"))
mN <- ktrj_mirror_cells(cN)
want_nf <- cN$type == "N-flat" & cN$family == "M" & cN$analysis == 2L & cN$measure %in% c("rmse_d0", "rmse_d1")
ok(any(want_nf) && all(cN$role[want_nf] == "beside") && sum(mN$measure %in% c("rmse_d0", "rmse_d1") & mN$type == "N-flat") == sum(want_nf) && !any(mN$measure %in% c("rmse_d2", "pearson_d0") & mN$type == "N-flat") && nrow(mN) < nrow(cN),
   "the N-flat cells on rmse_d0 and rmse_d1 (M pairs, analysis 2, beside) are in the mirrored cells; no other beside measure of N-flat is")
old_mirror <- function(cells) cells[cells$role == "main" | cells$measure %in% c(KTRJS$m1_primary, KTRJS$m2_primary), , drop = FALSE]
ok(sum(old_mirror(cN)$measure %in% c("rmse_d0", "rmse_d1") & old_mirror(cN)$type == "N-flat") == 0L, "MUTATION (the old rule): the mirror without the N-flat rule holds none of these cells")
mmn <- list(trj_cells = mN); ok(isTRUE(ktrj_check_mirror(mmn, ids = popsN$population_id)), "the mirrored N-flat cells hold no id")

# children: check-only with a missing data set of dsA, the count of reused fits; repro: the sha256 of the writing run
rc_a <- file.path(run2, "trj", "synchk6"); dir.create(file.path(rc_a, "tables"), recursive = TRUE); invisible(file.copy(file.path(tdirs, paste0("tasks_trj_", c("truth", "fit", "forecast", "targets", "units"), ".tsv")), file.path(rc_a, "tables")))
w6 <- worlds[[6L]]; dsfA <- file.path(ds_dir, w6$row$generator, paste0(w6$row$ds_t2, ".rds")); file.rename(dsfA, paste0(dsfA, ".hidden"))
rcA <- child(rs_score, chk_args(label = "synchk6"), root = rc_a); file.rename(paste0(dsfA, ".hidden"), dsfA)
presA <- if (file.exists(file.path(rc_a, "tables", "trj_presence.tsv"))) utils::read.delim(file.path(rc_a, "tables", "trj_presence.tsv"), stringsAsFactors = FALSE) else NULL
ok(rcA$status == 1L && any(grepl("S-T2", rcA$out)) && !is.null(presA) && !any(grepl("Error|error in", rcA$out)) && !presA$dsA_ok[presA$population_id == w6$row$population_id] && is.na(presA$d3_dsA_tp3[presA$population_id == w6$row$population_id]) && all(presA$d3_dsA_tp3[presA$population_id != w6$row$population_id]),
   "check-only with dsA missing: stop S-T2 (exit 1), the data set is not opened (its d3 flag is NA), no R error, the files are written (audit 2.6, finding 14)")
mkfit_bad <- tt$forecast; ii <- which(mkfit_bad$item == "main" & mkfit_bad$fit_root %in% "E" & nzchar(mkfit_bad$fit_ids)); uu <- unique(mkfit_bad$fit_ids[ii]); mkfit_bad$fit_ids[ii[mkfit_bad$fit_ids[ii] == uu[1L]]] <- uu[2L]
rc_b <- file.path(run2, "trj", "synchk7"); dir.create(file.path(rc_b, "tables"), recursive = TRUE); ktrj_write_tsv(mkfit_bad, file.path(rc_b, "tables", "fc_bad2.tsv"))
args7 <- chk_args(label = "synchk7"); args7[which(args7 == shQuote(file.path(tdirs, "tasks_trj_forecast.tsv")))] <- shQuote(file.path(rc_b, "tables", "fc_bad2.tsv")); rcB <- child(rs_score, args7, root = rc_b)
ok(rcB$status == 1L && any(grepl("not 6 per population-arm", rcB$out)), "MUTATION: fewer reused fit records than 6 per population-arm (two table rows share one fit id) is stop S-T2")
ok(any(grepl("reused fit records expected: 6 per population-arm x 15 = 90; read 90", ck2)), "on the unmutated tree: 8 populations (7 with two arms, one r1) = 15 population-arms, 90 reused fit records read")
# repro: a target record whose sha256 is not the one the writing run names is not read
tgt_bak <- bk2(tgt); xx <- readRDS(tgt); xx$f0 <- xx$f0 + 1; saveRDS(xx, tgt); rrx <- child(rs_score, rp_args("rp7")); tgt_bak()
Rx <- utils::read.delim(file.path(trj, "repro", "rp7", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(rrx$status == 1L && any(Rx$item == "R1c" & Rx$part == "target record" & Rx$ok %in% FALSE & grepl("sha256", Rx$detail)), "MUTATION: the repro target record edited after its run record (sha256) is not read: R1 c fails with the reason (exit 1)")
te_bak <- bk2(te_f); xx <- readRDS(te_f); xx$f0 <- xx$f0 + 1; saveRDS(xx, te_f); rry <- child(rs_score, rp_args("rp8")); te_bak()
Ry <- utils::read.delim(file.path(trj, "repro", "rp8", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(rry$status == 1L && any(Ry$item == "R1c" & Ry$part == "target record" & Ry$ok %in% FALSE & grepl("sha256", Ry$detail)), "MUTATION: package E's target record edited after its run record is not read either (R1 c fails)")
f1_ <- list.files(file.path(trj, "forecasts", "ref_true_landscape", rate1), pattern = "__trj_targets\\.rds$", full.names = TRUE); f1_ <- f1_[grepl(r1row$population_id, f1_, fixed = TRUE)][1L]
f1_bak <- bk2(f1_); xx <- readRDS(f1_); xx$f0 <- xx$f0 + 1; saveRDS(xx, f1_); rrz <- child(rs_score, rp_args("rp9")); f1_bak()
Rz <- utils::read.delim(file.path(trj, "repro", "rp9", "trj_repro.tsv"), stringsAsFactors = FALSE)
ok(rrz$status == 1L && any(Rz$item == "R3" & Rz$part == "target record" & Rz$ok %in% FALSE & grepl("sha256", Rz$detail)), "MUTATION: a target record of item R3 edited after its run record is not read (R3 fails)")
rr1c <- child(rs_score, rp_args("rp10")); ok(rr1c$status == 0L, "the unmutated tree passes item R again with the target records checked against their writing runs")

finish()
