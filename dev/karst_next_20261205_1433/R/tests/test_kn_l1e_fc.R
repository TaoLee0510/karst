# Tests of stage F (code): R/kn_l1e_fc_lib.R, R/kn_l1e_fc_plugins.R, R/kn_l1e_fc_task.R, R/kn_l1e_fc_make_tasks.R, R/kn_l1e_fc_units.R,
# R/kn_l1e_fc_score.R, hpc/l1e_fc_*.sh (design/D1e_FORECAST.md revision 1, sha256 3729bc3a...).
#   Rscript R/tests/test_kn_l1e_fc.R          (from anywhere; one R process; a few minutes)
# Works on SYNTHETIC records only (made-up ids "l1etest-..."), in memory or under a temporary folder. No population, data set, fit,
# forecast, score or results table of the study is read; no forecast engine of the study runs on study data (the one engine test uses a tiny
# synthetic parent and KN_E2_TEST_ENGINE_POP). Every check of the note has a mutation test: a changed input makes the check fail as it should.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "l1e_fc_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_e4_lib.R"))
source(file.path(study, "R", "kn_e2_lib.R"))
source(file.path(study, "R", "kn_l1e_lib.R"))
source(file.path(study, "R", "kn_l1e_fc_lib.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
finish <- function() { cat(sprintf("\n%d checks passed, %d failed\n", n_ok, fails)); quit(status = if (fails) 1L else 0L) }
STOP_AFTER <- Sys.getenv("KN_TEST_STOP", "")
mut <- function(cond, msg) ok(cond, paste0("MUTATION fails as it should: ", msg))
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
is_defect <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "kl1f_defect")

# ---- the synthetic world: 81 karyotypes on a lattice; records in the formats of RECORD_SPEC 7 and E1 10 ----------------------------------
G <- as.matrix(expand.grid(1:3, 1:3, 1:3, 1:3)); U <- apply(G, 1L, paste, collapse = ".")
dist_to <- function(k) rowSums(abs(sweep(G, 2L, k)))
HZ <- c(11, 26, 70)
psha <- "parentsha"
engine_of <- function(d, beta) list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L,
  abm_seeds = as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L), replicate_seeds = kn_run2_seed(kn_run2_fc_seed_keys(d)),
  replicate_seed_keys = kn_run2_fc_seed_keys(d), test_override = FALSE, build = list(package = "alfakR", version = "t", remote_sha = NA_character_, build_id = "build1"))
parent_of <- function(i) { set.seed(900 + i); p <- stats::setNames(as.numeric(stats::rmultinom(1, 65, exp(-1.5 * dist_to(c(2, 2, 2, 2))))), U); p[p > 0] }
propagate <- function(map, parent, d) {
  x0 <- fm_on(parent, as.character(map$k)); x0 <- x0 / sum(x0)
  reps <- lapply(1:5, function(i) { set.seed(sum(utf8ToInt(d)) * 7L + i); nz <- stats::setNames(stats::rnorm(length(U)), U)
    stats::setNames(lapply(HZ, function(h) { v <- x0 * exp(map$mean * h); v <- v * (1 + 0.05 * nz[as.character(map$k)]); v <- v / sum(v); v[v > 0] }), as.character(HZ)) })
  q <- stats::setNames(lapply(as.character(HZ), function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), as.character(HZ))
  list(x0 = x0, replicates = reps, q = q)
}
make_rec <- function(d, method, arm, variant, map, parent, beta, fit_id, fit_sha) {
  pr <- propagate(map, parent, d)
  list(dataset_id = d, method = method, arm = arm, variant = variant, beta_fit = beta, beta_forecast = beta,
       fit_ids = if (is.null(fit_id)) data.frame(fit_id = character(0), sha256 = character(0), stringsAsFactors = FALSE) else data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE),
       map = map, x0 = pr$x0, start_share = 1, engine = engine_of(d, beta), replicates = pr$replicates, q = pr$q,
       status = stats::setNames(rep("ok", 3L), as.character(HZ)), run_status = "ok", message = "", extra = list())
}
make_target <- function(d, parent, ftrue, i) {
  hz <- stats::setNames(lapply(HZ, function(h) { p <- fm_on(parent, U) * exp(ftrue * h); p <- p / sum(p)
    set.seed(5000 + i + h); tr <- stats::setNames(round(1e5 * p), U); tr <- tr[tr > 0]; dr <- stats::setNames(as.numeric(stats::rmultinom(1, 640, p)), U); dr <- dr[dr > 0]
    list(target_day = 10 + h, scored_forecast = TRUE, draw = dr, truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0, S_size = length(U), truth_cells = sum(tr)) }), as.character(HZ))
  list(dataset_id = d, parent = parent, U = U, ref_set = NULL, f0 = 0.1, horizons = hz, unscored_horizons = character(0))
}
# One data set: the inputs of kl1f_unit_record. `acted`: the residual-prior options act (the F-O-L1 maps differ from the default's).
make_dataset <- function(i, base, rate, group = "iso", acted = TRUE, l1b = list(reference_wide = TRUE, n_wide = 3L), generator = "abm_karst") {
  d <- sprintf("l1etest-%s-b%d-i%d__T2-d%d", group, base, i, i); beta <- KR2$beta_levels[[rate]]
  center <- c(2, 2, 2, 2) + c(base %% 2, 0, base %% 3 - 1, 0); ftrue <- 0.12 - 0.03 * dist_to(center)
  parent <- parent_of(i + base); a <- kl1f_arm_key(rate)
  set.seed(77 + i + base); jit <- stats::rnorm(length(U), 0, 0.01)
  mean_def <- 0.4 * ftrue + jit; mean_b7b <- 0.45 * ftrue + jit
  mean_l1 <- if (acted) 0.8 * ftrue + jit else mean_def; mean_l1b <- if (acted) 0.7 * ftrue + jit else mean_def
  mean_l1_b7b <- if (acted) 0.85 * ftrue + jit else mean_b7b; mean_l1b_b7b <- if (acted) 0.75 * ftrue + jit else mean_b7b
  fitsha <- function(v) paste0("sha-", d, "-", v)
  mapof <- function(m, ks = U) data.frame(k = ks, mean = m[match(ks, U)], in_domain = TRUE, stringsAsFactors = FALSE)
  fits <- stats::setNames(lapply(KL1F$fit_variants[1:6], function(v) list(id = kl1f_fit_id(d, rate, v), status = "ok", sha_now = fitsha(v), result_sha = fitsha(v),
              acts = switch(v, `O-L1` = c(`O-L1` = acted), `O-L1+B7b` = c(`O-L1` = acted, B7b = TRUE), `O-L1b` = c(`O-L1b` = acted), `O-L1b+B7b` = c(`O-L1b` = acted, B7b = TRUE), B7b = c(B7b = TRUE), NULL),
              frame_sha = if (grepl("B7b", v)) paste0("frame-", d) else NULL, l1b_block = if (v == "O-L1b") l1b else NULL)), KL1F$fit_variants[1:6])
  info <- function(rec, fid) list(rec = rec, status = "ok", result_sha = "x", sha_now = "y", parent_sha = psha, node = "nodeA", forecast_id = fid)
  recs <- list()
  recs[["K0"]] <- info(make_rec(d, "karst", a, "none", mapof(mean_def), parent, beta, kl1f_fit_id(d, rate, "default"), fitsha("default")), kl1f_e_fc_id(d, rate, "K0"))
  for (v in c("F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b")) {
    m <- switch(v, `F-B7b` = mean_b7b, `F-O-L1` = mean_l1, `F-O-L1+B7b` = mean_l1_b7b, `F-O-L1b` = mean_l1b, `F-O-L1b+B7b` = mean_l1b_b7b)
    fv <- kl1f_fit_variant_of(v)
    recs[[v]] <- info(make_rec(d, "karst", a, v, mapof(m), parent, beta, kl1f_fit_id(d, rate, fv), fitsha(fv)), kl1f_fc_id(d, rate, v))
  }
  ks_a <- U[-(1:5)]
  recs[["A-dev"]] <- info(make_rec(d, "alfak-dev", kn_run2_arm_key("oracle", rate, "alfak-dev"), "none", mapof(0.3 * ftrue + 3 * jit, ks_a), parent, beta, kl1f_fit_id(d, rate, "default"), "other"), kl1f_e_fc_id(d, rate, "A-dev"))
  recs[["A-main"]] <- info(make_rec(d, "alfak-main", kn_run2_arm_key("oracle", rate, "alfak-main"), "none", mapof(0.25 * ftrue + 3 * jit, ks_a), parent, beta, kl1f_fit_id(d, rate, "default"), "other"), kl1f_e_fc_id(d, rate, "A-main"))
  f0 <- sum(fm_on(parent, U) * ftrue) / sum(parent)
  recs[["N"]] <- info(make_rec(d, "ref_neutral", a, "none", mapof(rep(f0, length(U))), parent, beta, NULL, NULL), kl1f_e_fc_id(d, rate, "N"))
  recs[["T"]] <- info(make_rec(d, "ref_true_landscape", "both", "none", mapof(ftrue), parent, beta, NULL, NULL), kl1f_e_fc_id(d, rate, "T"))
  id <- data.frame(split = "development", dataset_id = d, base_id = as.character(base), group = group, condition_id = "MD-G0p8-iso-x1p3", rate_id = rate, generator = generator,
                   design_id = "T2-i1-d1", view = unname(KL1F$view_of_rate[rate]), beta_own = beta, stringsAsFactors = FALSE)
  list(id = id, recs = recs, fits = fits, target = make_target(d, parent, ftrue, i + base))
}
unit_rec <- function(w, ...) kl1f_unit_record(w$id, w$recs, w$fits, w$target, ...)

# Physical stage F records for O-L1c (group C only), added to a data set.
add_c_records <- function(w) {
  d <- w$id$dataset_id; rate <- w$id$rate_id; beta <- w$id$beta_own; a <- kl1f_arm_key(rate)
  parent <- w$target$parent; ftrue <- NULL
  base_rec <- w$recs[["F-O-L1b"]]$rec
  for (v in c("F-O-L1c", "F-O-L1c+B7b")) {
    m <- base_rec$map; m$mean <- m$mean * 1.05
    fv <- kl1f_fit_variant_of(v)
    w$recs[[v]] <- list(rec = make_rec(d, "karst", a, v, m, parent, beta, kl1f_fit_id(d, rate, fv), paste0("sha-", d, "-", fv)), status = "ok", result_sha = "x", sha_now = "y",
                        parent_sha = psha, node = "nodeA", forecast_id = kl1f_fc_id(d, rate, v))
  }
  w
}
set_rec <- function(w, name, f) { w$recs[[name]]$rec <- f(w$recs[[name]]$rec); w }
pair_of <- function(r, p) r$pairs[r$pairs$pair == p, , drop = FALSE]
GRP_A <- list(reference_wide = FALSE, n_wide = 0L); GRP_B <- list(reference_wide = TRUE, n_wide = 1L); GRP_C <- list(reference_wide = TRUE, n_wide = 3L)

cat("== 0. constants of the note ==\n")
note_file <- file.path(study, "design", "D1e_FORECAST.md")
ok(identical(digest::digest(file = note_file, algo = "sha256"), KL1F$note_sha256), "KL1F$note_sha256 is the sha256 of design/D1e_FORECAST.md (revision 1)")
ok(KL1F$min_base == fm_rules$min_base && KL1F$min_units_rho == fm_rules$min_units_rho && KL1F$n_boot == fm_rules$n_boot && KL1F$conf == fm_rules$conf,
   "the smallest numbers, the resamples and the interval are E1's (6 base landscapes, 20 units, 10,000, 95%)")
ok(KL1F$margin == 0.10 && KL1F$tol_map_rel == 1e-12 && KL1F$item_s_params$name == "option A, Tao 2026-12-17, ledger 517" && all(KL1F$item_s_params$tol[setdiff(names(KL1F$item_s_params$tol), c(KL1F$item_s_w1_judged, "status", "w1_failed"))] == 1e-12) && all(KL1F$item_s_params$tol[KL1F$item_s_w1_judged] == 1e-6) && !("ratio" %in% names(KL1F$item_s_params$tol)) && KL1F$item_s_params$tie$bound == 2e-6 && all(KL1F$item_s_params$tol[c("status", "w1_failed")] == 0) && setequal(KL1F$item_s_columns[1:19], KE4$unit_values) && KL1F$tol_unit_equal == 1e-9 && KL1F$tol_recompute == 1e-9, "the judgement values of N 12: 0.10, 1e-12, 1e-12, 1e-9, 1e-9")
ok(nrow(KL1F$pairs) == 11L && identical(KL1F$main_pairs, c("P1", "P2", "P3", "P4", "P5")) && identical(KL1F$noise_pairs, c("P1", "P2", "P4", "P5")), "eleven pairs; five main (P1 to P5); four with a noise floor (P1, P2, P4, P5)")
ok(!any(KL1F$fc_variants %in% fm_rules$variants) && all(startsWith(KL1F$fc_variants, "F-")), "no stage F variant is a name of RECORD_SPEC 1 (a stage F record can never be taken for package E's)")
ok(identical(kl1f_fc_id("d1", "lit1", "F-O-L1+B7b"), "d1__fc__karst__oracle__F-O-L1_B7b") && identical(kl1f_fc_id("d1", "r1", "F-default"), "d1__fc__karst__both__F-default"), "forecast ids: + becomes _, the arm is both at r1")
ok(identical(kl1f_e_fc_id("d1", "lit2", "T"), "d1__fc__ref_true_landscape__both__none") && identical(kl1f_e_fc_id("d1", "r1", "A-dev"), "d1__fc__alfak-dev__both__none"), "package E's forecast ids")
ok(identical(kl1f_fit_id("d1", "lit1", "O-L1c+B7b"), "d1__fit__karst__oracle__O-L1c_B7b"), "fit ids of the logical variants")
ok(identical(sort(setdiff(KL1F$members, "T")), sort(unique(c(KL1F$pairs$first, KL1F$pairs$baseline)))), "the members are the first members and baselines of the pairs, and T (the reference of Gamma)")

cat("== 1. planned rows, the item R sample, the task tables ==\n")
mk_ds <- function(group, base, rate, i) {
  cond <- c(iso = "MD-G0p8-iso-x1p3", chr = "MD-G0p8-chr-x1p3", ctx = "MD-G0p8-ctx-x1p3")[[group]]
  pid <- sprintf("l1etest-%s-S%d-%s", group, base, rate)
  data.frame(dataset_id = sprintf("%s__T2-d%d", pid, i), population_id = pid, base_seed = base, condition_id = cond, set = "M-D", rate_id = rate, generator = "abm_karst",
             design_id = sprintf("T2-d%d", i), split = "development", cutoff_day = 10, n_tp = 2L, beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)
}
dsr <- NULL; for (g in c("iso", "chr", "ctx")) for (r_ in c("lit1", "lit2", "lit3", "r1")) for (b_ in 1:4) dsr <- rbind(dsr, mk_ds(g, 100 + b_, r_, 1))
fit_rows <- function(variants) { R_ <- function(v) kn_run2_rows(dsr, "fit", "test", "karst", "oracle", v); do.call(rbind, lapply(variants, R_)) }
tab_base <- fit_rows("default"); tab_d4 <- fit_rows(c("B7b", "O-L1", "O-L1+B7b")); tab_ol1b <- fit_rows(c("O-L1b", "O-L1b+B7b"))
for (nm in c("tab_base", "tab_d4", "tab_ol1b")) { x <- get(nm); x$task <- seq_len(nrow(x)); assign(nm, x) }
ds <- kl1f_planned_ds(tab_ol1b)
ok(nrow(ds) == 48L && all(ds$group %in% KL1F$groups) && all(ds$arm_key == ifelse(ds$rate_id == "r1", "both", "oracle")) && identical(ds$dataset_id, sort(ds$dataset_id, method = "radix")), "planned data sets: 48, groups from the condition, arm key both at r1, radix order")
ok(is_defect(kl1f_planned_ds(transform(tab_ol1b, split = "sealed"))), "MUTATION: a planned row that is not development is a defect")
x2 <- tab_ol1b; x2$n_tp <- 4L
ok(nrow(kl1f_planned_ds(rbind(tab_ol1b, transform(x2, dataset_id = paste0(dataset_id, "x"))))) == 48L, "rows with more than two time points are not planned")
fr <- kl1f_check_fit_rows(ds, list(tab_base, tab_d4, tab_ol1b))
ok(fr$ok && fr$n_planned == 48L * 6L, "every planned fit row (6 variants x 48 data sets) is in the three fit tables")
fr2 <- kl1f_check_fit_rows(ds, list(tab_base, tab_d4[-1L, ], tab_ol1b))
ok(!fr2$ok && nrow(fr2$missing) == 1L, "MUTATION: a fit row missing from the tables is found")
elig <- ds[, c("dataset_id", "group", "rate_id")]
smp <- kl1f_repro_sample(elig)
ok(nrow(smp$sample) == 24L && is.null(smp$short) && all(table(smp$sample$group, smp$sample$rate_id) == 2L), "item R sample: 2 data sets in each of the 12 cells (24)")
h <- function(d) digest::digest(enc2utf8(paste0("karst_next|l1e_fc|repro|", d)), "sha256", serialize = FALSE)
cell <- elig[elig$group == "iso" & elig$rate_id == "lit1", ]
want <- cell$dataset_id[order(vapply(cell$dataset_id, h, ""), method = "radix")][1:2]
ok(identical(smp$sample$dataset_id[smp$sample$group == "iso" & smp$sample$rate_id == "lit1"], want), "the first two in radix order of sha256('karst_next|l1e_fc|repro|<id>') (T9: the study's seed prefix)")
ok(identical(kl1f_repro_sample(elig[rev(seq_len(nrow(elig))), ])$sample$dataset_id, smp$sample$dataset_id), "the sample does not depend on the order of the input")
h0 <- function(d) digest::digest(enc2utf8(paste0("l1e_fc|repro|", d)), "sha256", serialize = FALSE)
want0 <- cell$dataset_id[order(vapply(cell$dataset_id, h0, ""), method = "radix")][1:2]
ok(!identical(want0, want), "MUTATION: without the study's seed prefix the sample is another (the prefix matters)")
sm1 <- kl1f_repro_sample(elig[!(elig$group == "ctx" & elig$rate_id == "r1") | elig$dataset_id == elig$dataset_id[elig$group == "ctx" & elig$rate_id == "r1"][1L], ])
ok(nrow(sm1$sample) == 23L && nrow(sm1$short) == 1L && sm1$short$group == "ctx" && sm1$short$n_eligible == 1L, "a cell with fewer than two eligible data sets takes what it has and is reported")
gc <- ds$dataset_id[ds$group == "iso" & ds$rate_id %in% c("lit1", "r1")][c(1, 3, 5)]
tk <- kl1f_task_table(ds, smp$sample$dataset_id, gc)
ok(nrow(tk) == 24L + 5L * 48L + 2L * 3L && sum(tk$item == "repro") == 24L && sum(tk$item == "main") == 240L && sum(tk$item == "beside") == 6L, "task table: 24 repro, 5 x 48 main, 2 x 3 beside rows")
ok(all(tk$task == seq_len(nrow(tk))) && identical(match(tk$item, KL1F$items), sort(match(tk$item, KL1F$items))), "tasks run 1..n in the order item (repro, main, beside)")
mm <- tk[tk$item == "main", ]
ok(identical(match(mm$group, KL1F$groups), sort(match(mm$group, KL1F$groups))) && all(tapply(match(mm$variant, KL1F$fc_variants), mm$group, function(z) !is.unsorted(z))), "within the main rows: group, then variant, so that an array is a range")
ok(all(tk$kind == "forecast" & tk$method == "karst" & tk$purpose == "L1E-FC" & tk$arm == ifelse(tk$rate_id == "r1", "both", "oracle") & tk$beta_fit == tk$beta_own & tk$beta_forecast == tk$beta_own), "rows: KARST forecast, arm oracle (both at r1), beta = the population's own rate")
ok(all(tk$fit_ids == kn_run2_fit_id(tk$dataset_id, "karst", tk$arm, tk$fit_variant)) && all(tk$seed_key == paste0("E1|forecast_abm|", tk$dataset_id)) && all(tk$row_id == kn_run2_fc_id(tk$dataset_id, "karst", tk$arm, tk$variant)), "rows: the fit named is the variant's, the seed key is E1|forecast_abm|<data set id>, the id is the forecast id")
ok(all(tk$variant[tk$item == "beside"] %in% KL1F$beside_variants) && all(tk$group[tk$item == "beside"] == "iso") && all(tk$variant[tk$item == "repro"] == "F-default"), "beside rows: O-L1c and O-L1c+B7b, iso; repro rows: F-default")
ok(!any(duplicated(tk$row_id)) && identical(tk$fit_ids[tk$variant == "F-O-L1c"][1L], kn_run2_fit_id(tk$dataset_id[tk$variant == "F-O-L1c"][1L], "karst", tk$arm[tk$variant == "F-O-L1c"][1L], "O-L1c")), "ids unique; a beside row names the physical O-L1c fit")
mt <- function(f) is_defect(kl1f_check_task_table(f(tk)))
ok(!mt(identity), "the checker accepts the table")
ok(mt(function(x) { x$arm[1L] <- "default"; x }), "MUTATION: an arm that is not oracle (both at r1) is a defect")
ok(mt(function(x) { x$row_id[2L] <- x$row_id[1L]; x }), "MUTATION: a duplicate forecast id is a defect")
ok(mt(function(x) { x$variant[1L] <- "none"; x }), "MUTATION: a variant outside the stage F names is a defect")
ok(mt(function(x) { x$fit_ids[1L] <- x$fit_ids[2L]; x }), "MUTATION: a fit id that is not the variant's fit is a defect")
ok(mt(function(x) { x$seed_key[1L] <- "E1|forecast_abm|other"; x }), "MUTATION: a seed key that is not the data set's is a defect")
ok(mt(function(x) { x$split[1L] <- "sealed"; x }), "MUTATION: a row that is not development is a defect")
ok(mt(function(x) { x$task[3L] <- 99L; x }), "MUTATION: task numbers that are not 1..n are a defect")
df_ids <- ds$dataset_id[c(2, 5, 7)]
dt <- kl1f_default_table(ds, df_ids, smp$sample$dataset_id)
ok(!is.null(dt) && all(dt$variant == "F-default") && all(dt$item == "main") && !any(dt$dataset_id %in% smp$sample$dataset_id) && setequal(dt$dataset_id, setdiff(df_ids, smp$sample$dataset_id)), "the F-default table: one row per data set where identity (a) fails, without the item R sample")
ok(is.null(kl1f_default_table(ds, smp$sample$dataset_id, smp$sample$dataset_id)), "no F-default row when every such data set is in the sample")
ut <- kl1f_units_table(ds)
ok(nrow(ut) == 48L && all(ut$kind == "units") && all(ut$row_id == paste0(ut$dataset_id, "__l1e_fc_units")) && all(ut$task == seq_len(48L)), "the units table: one row per planned data set, ids begin with the data set id")

cat("== 2. one data set: the record, identity (a), (b), (c) ==\n")
w <- make_dataset(1, 1, "lit1")
r <- unit_rec(w)
ok(isTRUE(r$kept) && nrow(r$members) == 13L * 3L && setequal(r$members$member, KL1F$members) && nrow(r$pairs) == 11L, "a kept iso data set: 13 members x 3 horizons; 11 pairs")
ok(all(r$pairs$id_a[r$pairs$pair %in% c("P1", "P2", "P3", "P4", "P5", "A1", "A2", "R-N", "R-NC")] %in% TRUE) && all(r$pairs$id_b[r$pairs$pair %in% c("P1", "P2", "P3", "P4", "P5", "A1", "A2", "R-N")] %in% TRUE) &&
   all(r$pairs$id_c[r$pairs$pair %in% KL1F$main_pairs] %in% TRUE) && all(is.na(r$pairs$id_c[r$pairs$pair %in% c("A1", "A2", "R-N", "R-NC")])) && all(r$pairs$default_source == "E"),
   "a clean data set: (a), (b), (c) hold; (c) is not asked of A1, A2, R-N, R-NC; the default member is K0")
ok(all(is.na(r$pairs$id_b[r$pairs$pair == "R-NC"])) && is.na(pair_of(r, "P6")$id_b) && is.na(pair_of(r, "P6")$id_a) == FALSE, "R-NC (no record) has no (b); P6 (no physical O-L1c in this data set) is not asked")
ok(identical(r$ol1c_group, "C") && all(r$members$source_member[r$members$member == "F-O-L1c"] == "F-O-L1c"), "the O-L1c group C is read from the O-L1b fit block; its member is F-O-L1c")
# ---- identity (a): the baseline is the forecast of stage 1's default fit
fit_d <- list(id = "f1", sha_now = "s1", result_sha = "s1")
k0i <- list(rec = list(fit_ids = data.frame(fit_id = "f1", sha256 = "s1", stringsAsFactors = FALSE)), status = "ok")
ok(kl1f_id_a(k0i, fit_d)$ok, "identity (a): record, fit_ids with one row naming the fit, sha256 equal to the fit file now and to its run record")
ok(!kl1f_id_a(NULL, fit_d)$ok && !kl1f_id_a({ z <- k0i; z$status <- NA_character_; z }, fit_d)$ok, "MUTATION (a1): K0 absent or without a completed run record fails")
with_fi <- function(fi, st = "ok") { z <- k0i; z$rec$fit_ids <- fi; z$status <- st; z }
ok(!kl1f_id_a(with_fi(data.frame(fit_id = "f2", sha256 = "s1")), fit_d)$ok, "MUTATION (a2): fit_ids names another fit fails")
ok(!kl1f_id_a(with_fi(data.frame(fit_id = c("f1", "f1"), sha256 = c("s1", "s1"))), fit_d)$ok, "MUTATION (a2'): fit_ids with two rows fails")
ok(!kl1f_id_a(k0i, list(id = "f1", sha_now = "s9", result_sha = "s1"))$ok, "MUTATION (a3): the fit file changed since (sha256 now differs) fails")
ok(!kl1f_id_a(k0i, list(id = "f1", sha_now = "s1", result_sha = "s9"))$ok, "MUTATION (a3'): sha256 differs from the fit's run record fails")
ok(!kl1f_id_a(k0i, list(id = "f1", sha_now = NA_character_, result_sha = "s1"))$ok, "MUTATION (a3''): the fit file is missing fails")
w_a <- w; w_a$recs[["K0"]]$rec$fit_ids$sha256 <- "other"
r_a <- unit_rec(w_a)
ok(all(is.na(r_a$pairs$default_source)) && all(is.na(r_a$pairs$id_a[r_a$pairs$pair %in% c("P1", "P2", "P3", "A1", "R-NC")])), "K0 fails (a) and F-default is absent: no default member (id_a unknown), no label from these pairs")
w_a2 <- w_a; w_a2$recs[["F-default"]] <- w$recs[["K0"]]; w_a2$recs[["F-default"]]$rec$variant <- "F-default"; w_a2$recs[["F-default"]]$forecast_id <- kl1f_fc_id(w$id$dataset_id, "lit1", "F-default")
r_a2 <- unit_rec(w_a2)
ok(all(r_a2$pairs$default_source == "F") && all(pair_of(r_a2, "P1")$id_a) && all(r_a2$members$source_member[r_a2$members$member == "default"] == "F-default"), "K0 fails (a) and F-default exists: it is the pair's baseline (default_source F)")
w_a3 <- w; w_a3$recs[["K0"]] <- NULL; w_a3$recs[["F-default"]] <- w_a2$recs[["F-default"]]
ok(all(unit_rec(w_a3)$pairs$default_source == "F"), "K0 absent: F-default is the baseline")
w_b <- w; w_b$fits[["B7b"]]$sha_now <- "changed"
r_b <- unit_rec(w_b)
ok(isFALSE(pair_of(r_b, "P4")$id_a) && isFALSE(pair_of(r_b, "P5")$id_a) && isFALSE(pair_of(r_b, "P3")$id_a) && isTRUE(pair_of(r_b, "P1")$id_a) && grepl("^a:", pair_of(r_b, "P4")$reason) && grepl("^a \\(first member\\)", pair_of(r_b, "P3")$reason),
   "MUTATION (a4): F-B7b as a baseline must name its B7b fit with the sha256 now: P4 and P5 fail (a); P3 (F-B7b first) fails the first-member check of audit R2; P1 is unaffected; the reasons are written")
# ---- identity (b): parent, beta, engine and seeds
mutb <- function(name, f) { z <- set_rec(w, name, f); pair_of(unit_rec(z), if (name == "F-O-L1") "P1" else "P3") }
ok(isTRUE(pair_of(r, "P1")$id_b), "identity (b) holds on the clean data set")
x <- mutb("F-O-L1", function(rc) { rc$beta_forecast <- rc$beta_forecast * 2; rc }); ok(isFALSE(x$id_b) && grepl("b1", x$reason), "MUTATION (b1): beta_forecast differs: fails")
w_b1 <- set_rec(set_rec(w, "F-O-L1", function(rc) { rc$beta_forecast <- 3e-5; rc }), "K0", function(rc) { rc$beta_forecast <- 3e-5; rc })
ok(isFALSE(pair_of(unit_rec(w_b1), "P1")$id_b), "MUTATION (b1'): both members at another beta than the population's own: fails")
x <- mutb("F-O-L1", function(rc) { rc$engine$settings$abm_pop_size <- 1e5; rc }); ok(isFALSE(x$id_b) && grepl("b2", x$reason), "MUTATION (b2): engine settings differ: fails")
x <- mutb("F-O-L1", function(rc) { rc$engine$replicates <- 4L; rc }); ok(isFALSE(x$id_b) && grepl("b2", x$reason), "MUTATION (b2'): 4 replicates: fails")
x <- mutb("F-O-L1", function(rc) { rc$engine$test_override <- TRUE; rc }); ok(isFALSE(x$id_b) && grepl("b2", x$reason), "MUTATION (b2''): a test override in the engine: fails")
x <- mutb("F-O-L1", function(rc) { rc$engine$abm_seeds[1L] <- rc$engine$abm_seeds[1L] + 1L; rc }); ok(isFALSE(x$id_b) && grepl("b3", x$reason), "MUTATION (b3): abm_seeds differ: fails")
w_b3 <- w; for (m in c("K0", "F-O-L1")) w_b3 <- set_rec(w_b3, m, function(rc) { rc$engine$abm_seeds <- rc$engine$abm_seeds + 1L; rc })
ok(isFALSE(pair_of(unit_rec(w_b3), "P1")$id_b), "MUTATION (b3'): equal in both members but not the seeds of the data set: fails")
x <- mutb("F-O-L1", function(rc) { rc$engine$build$build_id <- "build2"; rc }); ok(isFALSE(x$id_b) && grepl("b4", x$reason), "MUTATION (b4): another alfakR build: fails")
w_b5 <- w; w_b5$recs[["F-O-L1"]]$parent_sha <- "other"; x <- pair_of(unit_rec(w_b5), "P1"); ok(isFALSE(x$id_b) && grepl("b5", x$reason), "MUTATION (b5): another parent in one member's run record: fails")
w_b5b <- w; w_b5b$recs[["T"]]$parent_sha <- "other"; ok(isFALSE(pair_of(unit_rec(w_b5b), "P1")$id_b), "MUTATION (b5'): the true-landscape run's parent differs: fails")
w_b5c <- w; w_b5c$recs[["F-O-L1"]]$parent_sha <- NA_character_; w_b5c$recs[["K0"]]$parent_sha <- NA_character_; ok(isFALSE(pair_of(unit_rec(w_b5c), "P1")$id_b), "MUTATION (b5''): no parent hash in the run records: fails")
x <- mutb("F-O-L1", function(rc) { rc["engine"] <- list(NULL); rc }); ok(is.na(x$id_b), "a member without an engine (a recorded outcome) has no (b): the pair is not evaluable, not a difference")
# ---- identity (c): the same karyotypes in the same order, x0 equal bit for bit
x <- mutb("F-O-L1", function(rc) { rc$map <- rc$map[rev(seq_len(nrow(rc$map))), ]; rc }); ok(isFALSE(x$id_c) && grepl("^c:|; c:", x$reason), "MUTATION (c1): the same karyotypes in another order: fails")
x <- mutb("F-O-L1", function(rc) { rc$map <- rc$map[-1L, ]; rc }); ok(isFALSE(x$id_c), "MUTATION (c2): a karyotype missing: fails")
x <- mutb("F-O-L1", function(rc) { rc$x0[1L] <- rc$x0[1L] + 1e-15; rc }); ok(isFALSE(x$id_c), "MUTATION (c3): x0 differs in the last digits: fails (bit for bit)")
x <- mutb("F-O-L1", function(rc) { rc["map"] <- list(NULL); rc }); ok(is.na(x$id_c), "a member without a map: (c) is not asked (NA)")
ok(isTRUE(pair_of(r, "P1")$id_c) && is.na(pair_of(r, "A1")$id_c), "(c) is asked of the KARST pairs only")
# ---- the pair table facts, the noise-floor read, the O-L1c groups
ok(isTRUE(pair_of(r, "P1")$acted) && isTRUE(pair_of(r, "P2")$acted) && isTRUE(pair_of(r, "P4")$acted) && isTRUE(pair_of(r, "P5")$acted) && is.na(pair_of(r, "P3")$acted) && is.na(pair_of(r, "A1")$acted), "acted: read from the first member's fit for P1, P2, P4, P5 only")
wn <- make_dataset(2, 1, "lit1", acted = FALSE); rn <- unit_rec(wn)
ok(all(vapply(c("P1", "P2", "P4", "P5"), function(p) isFALSE(pair_of(rn, p)$acted), NA)) && isTRUE(pair_of(rn, "P1")$map_identical) && pair_of(rn, "P1")$map_max_rel_diff == 0 && isTRUE(pair_of(rn, "P4")$frame_sha_equal), "a data set where the option did not act: not acted, the maps are bit-identical, the frame hashes are equal")
ok(isTRUE(pair_of(rn, "P1")$q_identical_11) && isTRUE(pair_of(rn, "P1")$q_identical_70) && !isTRUE(pair_of(r, "P1")$q_identical_26), "q bit-identical per horizon where the maps are; not where the option acted")
w_f <- wn; w_f$fits[["O-L1+B7b"]]$frame_sha <- "other"; ok(isFALSE(pair_of(unit_rec(w_f), "P4")$frame_sha_equal), "MUTATION: a frame hash that differs between the O-L1+B7b and the B7b fit is found")
ok(isTRUE(kl1f_acted(list(status = "ok", acts = c(`O-L1` = TRUE)), "O-L1")) && isFALSE(kl1f_acted(list(status = "ok", acts = c(`O-L1` = FALSE)), "O-L1")) && is.na(kl1f_acted(list(status = "error", acts = c(`O-L1` = TRUE)), "O-L1")) &&
   is.na(kl1f_acted(NULL, "O-L1")) && is.na(kl1f_acted(list(status = "ok", acts = NULL), "O-L1")) && is.na(kl1f_acted(list(status = "ok", acts = c(B7b = TRUE)), "O-L1")), "kl1f_acted: TRUE, FALSE, and NA where the fit is not ok or holds no acts")
wA <- make_dataset(1, 2, "lit1", l1b = GRP_A); rA <- unit_rec(wA)
wB <- make_dataset(1, 3, "lit1", l1b = GRP_B); rB <- unit_rec(wB)
wC <- add_c_records(make_dataset(1, 4, "lit1", l1b = GRP_C)); rC <- unit_rec(wC)
src <- function(rr, m) unique(rr$members$source_member[rr$members$member == m])
ok(identical(rA$ol1c_group, "A") && src(rA, "F-O-L1c") == "F-O-L1b" && src(rA, "F-O-L1c+B7b") == "F-O-L1b+B7b", "O-L1c group A: the members are F-O-L1b and F-O-L1b+B7b")
ok(identical(rB$ol1c_group, "B") && src(rB, "F-O-L1c") == "K0" && src(rB, "F-O-L1c+B7b") == "F-B7b", "O-L1c group B: the default member (K0) and F-B7b")
ok(identical(rC$ol1c_group, "C") && src(rC, "F-O-L1c") == "F-O-L1c" && src(rC, "F-O-L1c+B7b") == "F-O-L1c+B7b" && isTRUE(pair_of(rC, "P6")$id_c), "O-L1c group C: the physical records; P6 is asked identity (c)")
ok(all(pair_of(rA, "P6")$map_identical %in% FALSE) && isTRUE(pair_of(rB, "P7")$map_identical) && pair_of(rB, "P7")$map_max_rel_diff == 0, "group A reuses another member's forecast (P6 differs from the default); group B: F-O-L1c+B7b is F-B7b itself, so P7 is exactly 0 (a difference of 0, N 8.3 limit 12)")
ok(all(pair_of(rA, "P6")$ol1c_group == "A") && all(is.na(pair_of(r, "P1")$ol1c_group)), "the pair table carries the group of the O-L1c pairs only")
wD <- make_dataset(1, 5, "lit1", l1b = GRP_C); wD$fits[["O-L1b"]]$status <- "error"
rD <- unit_rec(wD); ok(is.na(rD$ol1c_group) && all(rD$members$status[rD$members$member == "F-O-L1c"] == "O-L1c group not defined (the O-L1b record is not ok)"), "the O-L1b fit is not ok: no O-L1c group; the member says so")
wE <- make_dataset(1, 6, "lit1", group = "chr"); rE <- unit_rec(wE)
ok(nrow(rE$pairs) == 9L && !any(rE$pairs$pair %in% c("P6", "P7")) && all(rE$members$status[rE$members$member == "F-O-L1c"] == "not applicable (O-L1c is a variant of iso data sets)"), "a chr data set: no P6 or P7 and no O-L1c member (iso only)")
ok(is_defect(unit_rec(wA, mapping_group = "B")) && !is_defect(unit_rec(wA, mapping_group = "A")) && !is_defect(unit_rec(wA, mapping_group = NA_character_)), "MUTATION: the O-L1c group of the record differs from the frozen mapping: a defect stop; equal or no mapping: none")
# ---- kept, target, missing members, defects of a record
wk <- w; wk$fits[["default"]]$status <- "error"; rk <- unit_rec(wk)
ok(!isTRUE(rk$kept) && is.null(rk$members), "the default fit is not ok: the data set is not kept, no member rows")
wk2 <- w; wk2$fits[["default"]] <- NULL; ok(!isTRUE(unit_rec(wk2)$kept), "the default fit has no completed record: not kept")
w_nt <- w; w_nt$target <- NULL
rnt <- unit_rec(w_nt, no_target = "no target record: start mean fitness not positive")
have <- rnt$members$member %in% c("default", "F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b", "A-dev", "A-main", "N", "T", "NC")
ok(all(rnt$members$status[have] == "no target record: start mean fitness not positive") && all(is.na(rnt$members$scored[have])), "no target record: every member with a record gets the recorded reason at every horizon")
ok(is_defect(unit_rec(w_nt)), "MUTATION: neither a target record nor its reason is a defect")
wm <- w; wm$recs[["N"]] <- NULL; rm_ <- unit_rec(wm)
ok(all(rm_$members$status[rm_$members$member == "N"] == "missing") && is.na(pair_of(rm_, "R-N")$id_b), "a member without a completed record: status missing at every horizon; its pair has no (b)")
for (nm_ in c("variant", "method", "arm", "dataset_id")) { zz <- set_rec(w, "F-O-L1", function(rc) { rc[[nm_]] <- "other"; rc }); ok(grepl("not the record of its place", err_msg(unit_rec(zz))), sprintf("MUTATION: a stage F record whose %s is not its place's is a defect", nm_)) }
zz <- set_rec(w, "K0", function(rc) { rc$variant <- "F-default"; rc }); ok(grepl("not the record of its place", err_msg(unit_rec(zz))), "MUTATION: a package E record that claims a stage F variant is a defect (the two can never be taken for each other)")
zz <- set_rec(w, "T", function(rc) { rc$arm <- "oracle"; rc }); ok(grepl("not the record of its place", err_msg(unit_rec(zz))), "MUTATION: the true-landscape record must be filed under arm both")
wq <- set_rec(w, "F-O-L1", function(rc) { rc$q[["26"]][1L] <- rc$q[["26"]][1L] * 1.001; rc })
ok(is_defect(unit_rec(wq)), "MUTATION: q that is not the mean of the replicates is a defect of the record (the scorer's check)")
wq2 <- set_rec(w, "F-O-L1", function(rc) { rc$q[["11"]] <- c(rc$q[["11"]], `9.9.9.9` = 0.1); rc })
ok(is_defect(unit_rec(wq2)), "MUTATION: mass outside U is a defect of the record (fm_check_run)")
wq3 <- set_rec(w, "F-O-L1", function(rc) { rc$status[["26"]] <- "no positive population at 26 (every replicate extinct)"; rc$q[["26"]] <- NULL; rc$replicates <- lapply(rc$replicates, function(z) { z[["26"]] <- NULL; z }); rc })
rq3 <- unit_rec(wq3); ok(any(rq3$members$status[rq3$members$member == "F-O-L1"] == "no positive population at 26 (every replicate extinct)") && sum(rq3$members$status[rq3$members$member == "F-O-L1"] == "ok") == 2L, "a recorded outcome of the engine at one horizon stays that horizon's status; the others are ok")
wt <- w; wt$target$horizons <- lapply(w$target$horizons, function(h) { h$truth_cells <- h$truth_cells + 5; h })
ok(grepl("truth_on_U", err_msg(unit_rec(wt))), "MUTATION: a target record that is not consistent stops (fm_check_target)")

cat("== 3. items R, D, N, S ==\n")
k0 <- w$recs[["K0"]]$rec
fR <- k0; fR$variant <- "F-default"
ok(kl1f_item_r(fR, k0)$ok, "item R: F-default equals K0 on every field of the note (the variant name is not compared)")
nz1 <- function(r) which(r$x0 > 0)[1L]
mutR <- list(x0 = function(r) { i <- nz1(r); r$x0[i] <- r$x0[i] * (1 + 1e-15); r }, replicates = function(r) { r$replicates[[1L]][["11"]][1L] <- r$replicates[[1L]][["11"]][1L] * (1 + 1e-15); r },
             q = function(r) { r$q[["26"]][2L] <- r$q[["26"]][2L] * (1 + 1e-15); r }, status = function(r) { r$status[["70"]] <- "x"; r }, start_share = function(r) { r$start_share <- 0.99; r },
             beta_forecast = function(r) { r$beta_forecast <- r$beta_forecast * 1.0000001; r }, map = function(r) { r$map$mean[3L] <- r$map$mean[3L] + 1e-15; r },
             fit_ids = function(r) { r$fit_ids$sha256 <- "z"; r }, engine_settings = function(r) { r$engine$settings$abm_delta_t <- 0.2; r },
             abm_seeds = function(r) { r$engine$abm_seeds[2L] <- 1L; r }, build_id = function(r) { r$engine$build$build_id <- "other"; r })
for (nm in names(mutR)) { z <- kl1f_item_r(mutR[[nm]](fR), k0); ok(!z$ok && identical(z$differ, nm), sprintf("MUTATION item R: a change in %s (even in the last digit) is found, and only it", nm)) }
fR2 <- fR; fR2$map$in_domain <- !fR2$map$in_domain; ok(kl1f_item_r(fR2, k0)$ok, "item R compares map k and mean only: in_domain is not compared")
fR3 <- fR; fR3$map <- fR3$map[rev(seq_len(nrow(fR3$map))), ]; ok(!kl1f_item_r(fR3, k0)$ok, "MUTATION item R: the same map in another row order differs")
dl <- function(wd) kl1f_item_d(lapply(wd$recs, function(i) i$rec))
d0 <- dl(wn)
ok(d0$n_compared == 6L && d0$n_equal == 6L && !length(d0$unequal), "item D: of the 11 physical records of a not-acted data set, the 6 pairs with equal maps and beta have identical q, replicates and x0")
mutD <- list(q = function(rc) { rc$q[["11"]][1L] <- rc$q[["11"]][1L] * (1 + 1e-15); rc }, replicates = function(rc) { rc$replicates[[2L]][["26"]][1L] <- rc$replicates[[2L]][["26"]][1L] * (1 + 1e-15); rc },
             x0 = function(rc) { i <- which(rc$x0 > 0)[1L]; rc$x0[i] <- rc$x0[i] * (1 + 1e-15); rc })
for (nm in names(mutD)) { z <- dl(set_rec(wn, "F-O-L1", mutD[[nm]])); ok(z$n_compared == 6L && z$n_equal == 4L && length(z$unequal) == 2L, sprintf("MUTATION item D: a change in %s of one record makes its 2 pairs unequal", nm)) }
z <- dl(set_rec(wn, "F-O-L1", function(rc) { rc$beta_forecast <- 3e-5; rc })); ok(z$n_compared == 4L && z$n_equal == 4L, "item D compares only pairs with equal beta_forecast (a record at another beta is not compared)")
z <- dl(set_rec(wn, "F-O-L1", function(rc) { rc$map$mean[1L] <- rc$map$mean[1L] + 1e-9; rc })); ok(z$n_compared == 4L && z$n_equal == 4L, "item D compares only pairs with identical maps (a map that differs is not compared)")
ok(dl(w)$n_compared < d0$n_compared, "item D covers few pairs where the options acted (the maps differ)")
th <- ke4_target_horizons(w$target)
ours <- kl1f_units_of(k0, w$target, th$scored)
ok(identical(kl1f_item_s(ours, ours)$n_equal, 3L) && kl1f_item_s(ours, ours)$max_abs == 0 && kl1f_item_s(ours, ours)$n_compared == 3L, "item S: the unit measures equal themselves at 3 horizons (identity)")
rows0 <- kl1f_item_s_rows(ours, ours)
ok(nrow(rows0) == 3L * 24L && setequal(unique(rows0$column), c(KL1F$item_s_columns, "ratio_consistency", "win_gap")) && all(rows0$abs_diff[!rows0$column %in% "win_gap"] == 0), "audit B2: the item S rows hold the difference of every column (19 unit values, truth_out_share, status, w1_failed) and 2 pseudo columns, one set per horizon, not one maximum")
ok(all(is.finite(rows0$ours[rows0$column == "win_gap"])) && !any(c("stored") %in% names(rows0)), "the pseudo column win_gap holds our own distance gap; no stored value is kept in the rows")
bump <- function(f) { x <- ours; x <- f(x); kl1f_item_s(ours, x) }
dcol <- function(r, cn, h = 26) r$rows$abs_diff[r$rows$column == cn & r$rows$horizon == h]
b1 <- bump(function(x) { x$log_score[2L] <- x$log_score[2L] + 1e-10; x })
ok(b1$n_equal == 2L && abs(dcol(b1, "log_score") - 1e-10) < 1e-14 && dcol(b1, "angle") == 0, "MUTATION item S: a log score that differs by 1e-10 (above 1e-12) is found, in its own column (the others are 0)")
ok(bump(function(x) { x$log_score[2L] <- x$log_score[2L] + 1e-13; x })$n_equal == 3L, "item S: a difference of 1e-13 is within the 1e-12 of the parameter set")
b3 <- bump(function(x) { x$status[3L] <- "something else"; x }); ok(b3$n_equal == 2L && is.infinite(dcol(b3, "status", 70)), "MUTATION item S: a status that differs is found (Inf in the status column)")
b4 <- bump(function(x) { x$wasserstein_pred[1L] <- NA; x }); ok(b4$n_equal == 2L && is.infinite(dcol(b4, "wasserstein_pred", 11)), "MUTATION item S: a value that is NA in one and finite in the other is found")
b5 <- bump(function(x) { x$w1_failed[1L] <- TRUE; x }); ok(b5$n_equal == 2L && is.infinite(dcol(b5, "w1_failed", 11)), "MUTATION item S: a W1 failure flag that differs is found")
ok(kl1f_item_s(ours, NULL)$n_compared == 0L, "item S: no stored score record: nothing compared (counted)")
r_s <- unit_rec(w, stored = list(K0 = ours, `A-dev` = kl1f_units_of(w$recs[["A-dev"]]$rec, w$target, th$scored)))
rk <- r_s$item_s[r_s$item_s$member == "K0", ]; ra <- r_s$item_s[r_s$item_s$member == "A-dev", ]
ok(nrow(rk) == 72L && nrow(ra) == 72L && all(rk$abs_diff[rk$column != "win_gap"] == 0) && all(r_s$item_s$stored_present[r_s$item_s$member %in% c("K0", "A-dev")]) &&
   !any(r_s$item_s$stored_present[r_s$item_s$member %in% c("A-main", "N", "T")]) && all(is.na(r_s$item_s$horizon[r_s$item_s$member == "N"])), "the unit record carries the item S rows (per column, per horizon) for the members whose stored score exists; our own unit values are deterministic (seeded W1)")
x_bad <- ours; x_bad$log_score[1L] <- x_bad$log_score[1L] + 1e-9
rb <- unit_rec(w, stored = list(K0 = x_bad))$item_s; ok(abs(max(rb$abs_diff[rb$column == "log_score"], na.rm = TRUE) - 1e-9) < 1e-12 && sum(rb$abs_diff[rb$column != "win_gap"] > 1e-12, na.rm = TRUE) == 1L, "the unit record shows a stored score that differs, by how much, in which column")
# Item S, option A (Tao 2026-12-17, ledger 517): the rule is ONE parameter set (KL1F$item_s_params). Each clause: a case that passes, one that fails.
w1d <- function(col, d) { x <- ours; x[[col]][2L] <- x[[col]][2L] + d; x }
ok(kl1f_item_s(ours, w1d("wasserstein_pred", 5e-7))$n_equal == 3L, "item S option A: a W1 value (wasserstein_pred) that differs by 5e-7 passes (bound 1e-6)")
ok(kl1f_item_s(ours, w1d("wasserstein_pred", 2e-6))$n_equal == 2L && kl1f_item_s(ours, w1d("wasserstein_base", 2e-6))$n_equal == 2L, "item S option A MUTATION: a W1 value that differs by 2e-6 fails (wasserstein_pred and wasserstein_base)")
x_pb <- ours; x_pb$pred0[2L] <- x_pb$pred0[2L] + 5e-7; x_pb$ratio[2L] <- x_pb$pred0[2L] / x_pb$base[2L]                     # a stored ratio that follows its own stored inputs
rpb <- kl1f_item_s(ours, x_pb)
ok(rpb$n_equal == 3L && rpb$rows$abs_diff[rpb$rows$column == "ratio" & rpb$rows$horizon == 26] > 0 && rpb$n_ratio_consistency == 3L, "item S option A: the ratio column differs from ours (through pred0 at 5e-7) and passes because stored ratio = stored pred0 / stored base; the ratio column itself is not judged")
x_pb2 <- ours; x_pb2$pred0[2L] <- x_pb2$pred0[2L] + 2e-6; x_pb2$ratio[2L] <- x_pb2$pred0[2L] / x_pb2$base[2L]
ok(kl1f_item_s(ours, x_pb2)$n_equal == 2L, "item S option A MUTATION: pred0 that differs by 2e-6 fails (its own bound), though the stored ratio follows it")
x_rc <- ours; x_rc$ratio[1L] <- x_rc$ratio[1L] + 1e-11
rrc <- kl1f_item_s(ours, x_rc)
ok(rrc$n_equal == 2L && abs(dcol(rrc, "ratio_consistency", 11) - 1e-11) < 1e-13 && dcol(rrc, "ratio", 11) > 0, "item S option A MUTATION: a stored ratio that is 1e-11 off stored pred0 / stored base fails (ratio_consistency within 1e-12)")
x_rc2 <- ours; x_rc2$ratio[1L] <- x_rc2$ratio[1L] + 0.01
ok(kl1f_item_s(ours, x_rc2)$n_equal == 2L && abs(dcol(kl1f_item_s(ours, x_rc2), "ratio_consistency", 11) - 0.01) < 1e-9, "item S option A MUTATION: a stored ratio that is 0.01 off fails; ratio_consistency carries |stored ratio - stored pred0 / stored base|")
x_rc3 <- ours; x_rc3$ratio[1L] <- x_rc3$ratio[1L] + 1e-13
ok(kl1f_item_s(ours, x_rc3)$n_equal == 3L, "item S option A: a stored ratio 1e-13 off its inputs passes")
# win_wasserstein: a tie when our two distances are within 2e-6 of each other
tie_ours <- function(gap) { o <- ours; o$wasserstein_base <- o$wasserstein_pred + gap; o }
o_t <- tie_ours(1e-6); x_t <- o_t; x_t$win_wasserstein[1L] <- 1 - x_t$win_wasserstein[1L]
rt <- kl1f_item_s(o_t, x_t)
ok(rt$n_equal == 3L && rt$n_ties == 3L && rt$n_tie_exempt == 1L && dcol(rt, "win_wasserstein", 11) == 1, "item S option A: win_wasserstein that differs with win_gap 1e-6 is a tie, exempt and counted (3 tie rows, 1 would have differed)")
o_n <- tie_ours(1e-3); x_n <- o_n; x_n$win_wasserstein[1L] <- 1 - x_n$win_wasserstein[1L]
rn <- kl1f_item_s(o_n, x_n)
ok(rn$n_equal == 2L && rn$n_ties == 0L, "item S option A MUTATION: win_wasserstein that differs with win_gap 1e-3 fails (no tie)")
o_e <- tie_ours(1.99e-6); x_e <- o_e; x_e$win_wasserstein[1L] <- 1 - x_e$win_wasserstein[1L]; o_f <- tie_ours(2.01e-6); x_f <- o_f; x_f$win_wasserstein[1L] <- 1 - x_f$win_wasserstein[1L]
ok(kl1f_item_s(o_e, x_e)$n_equal == 3L && kl1f_item_s(o_f, x_f)$n_equal == 2L, "item S option A: the tie bound is 2e-6 (win_gap 1.99e-6 ties, 2.01e-6 does not)")
ok(kl1f_item_s(ours, x_bad)$n_equal == 2L && kl1f_item_s(ours, w1d("log_score", 1e-11))$n_equal == 2L && kl1f_item_s(ours, w1d("log_score", 1e-13))$n_equal == 3L && kl1f_item_s(ours, w1d("angle", 1e-11))$n_equal == 2L && kl1f_item_s(ours, w1d("truth_out_share", 1e-11))$n_equal == 2L,
   "item S option A MUTATION: a non-W1 column (log_score, angle, truth_out_share) that differs by 1e-11 fails; 1e-13 passes")
P_custom <- KL1F$item_s_params; P_custom$tol["log_score"] <- 1e-8; P_custom$name <- "test: log score 1e-8"
ok(kl1f_item_s(ours, x_bad)$n_equal == 2L && kl1f_item_s(ours, x_bad, P_custom)$n_equal == 3L, "item S: the rule reads the one parameter set (a set with 1e-8 for log_score lets 1e-9 pass; the default does not)")
cnw <- matrix(c(1, 2, 3, 4, 2, 3, 3, 3, 4, 1, 1, 1), 4, 3); ow <- c(0.4, 0.3, 0.2, 0.1); fw <- c(0.1, 0.2, 0.3, 0.4)
ok(identical(kl1f_w1(cnw, ow, fw), kl1f_w1(cnw, ow, fw)), "our W1 call is deterministic (seeded)")
set.seed(5); xa <- stats::runif(1); set.seed(5); invisible(kl1f_w1(cnw, ow, fw)); xb <- stats::runif(1); ok(identical(xa, xb), "our W1 call leaves the caller's random state as it was")

cat("== 4. statistics, labels, floor, outcome ==\n")
set.seed(11); base10 <- rep(paste0("b", 1:10), each = 3); sv <- stats::rnorm(30, 0.2); gv <- stats::rnorm(30, 1)
st <- kl1f_dg(base10, sv, gv, "L1F|boot|t", n_boot = 2000)
sb <- tapply(sv, base10, mean); kb <- km_boot_median(names(sb), as.numeric(sb), "L1F|boot|t", 2000)
ok(abs(st$D - kb[["median"]]) < 1e-12 && abs(st$D_low - kb[["ci_low"]]) < 1e-12 && abs(st$D_high - kb[["ci_high"]]) < 1e-12 && st$n_base == 10L, "D and its interval equal km_boot_median's on the base-landscape means (E1 7)")
gb <- tapply(gv, base10, mean); kg <- km_boot_median(names(gb), as.numeric(gb), "L1F|boot|t", 2000)
ok(abs(st$gamma - kg[["median"]]) < 1e-12 && abs(st$gamma_low - kg[["ci_low"]]) < 1e-12, "Gamma uses the same resamples (one index matrix): its interval equals km_boot_median's under the same key")
ok(is.finite(st$ratio) && abs(st$ratio - st$D / st$gamma) < 1e-12 && st$ratio_low <= st$ratio_high && st$n_boot_gamma_nonpos == 0L, "D / Gamma written where Gamma's interval lies above 0, with the number of resamples with Gamma* <= 0")
st0 <- kl1f_dg(base10, sv, -abs(gv) - 1, "L1F|boot|t", n_boot = 500)
ok(is.na(st0$ratio) && st0$gamma_high < 0 && st0$n_boot_gamma_nonpos == 500L, "no D / Gamma where Gamma's interval is not above 0")
ok(kl1f_dg(base10[1:15], sv[1:15], gv[1:15], "k", n_boot = 100)$status == "not evaluable", "fewer than 6 base landscapes: not evaluable")
ok(kl1f_dg(base10[1:18], sv[1:18], gv[1:18], "k", n_boot = 100)$status == "ok", "exactly 6 base landscapes: evaluable")
stR <- kl1f_dg(base10, sv, gv, "L1F|boot|t", r = abs(sv) + 1, n_boot = 500)
ok(is.finite(stR$w1ratio) && stR$w1ratio_low <= stR$w1ratio_high && abs(stR$ratio - stR$D / stR$gamma) < 1e-12, "audit C3: ratio is D / Gamma; the first member's distance ratio (median per base landscape, then over base landscapes, E1 2.6) is w1ratio")
sx <- function(...) { d <- list(status = "ok", D_low = -0.2, D_high = 0.2, gamma = 1, gamma_low = 0.5); utils::modifyList(d, list(...)) }
ok(kl1f_label(sx(status = "not evaluable")) == "not evaluable" && kl1f_label(sx(D_low = NA_real_)) == "not evaluable", "label rule 0: not evaluable")
ok(kl1f_label(sx(D_low = 0.01, D_high = 0.3)) == "better", "label rule 1: better (the interval lies above 0)")
ok(kl1f_label(sx(D_low = -0.3, D_high = -0.01)) == "worse", "label rule 2: worse (the interval lies below 0)")
ok(kl1f_label(sx(D_low = -0.05, D_high = 0.04)) == "no change", "label rule 3: no change (headroom and D inside +-0.10 * gamma)")
ok(kl1f_label(sx(D_low = -0.2, D_high = 0.2, gamma_low = -0.1)) == "no headroom", "label rule 4: no headroom (Gamma's interval does not lie above 0)")
ok(kl1f_label(sx(D_low = -0.2, D_high = 0.05)) == "unclear" && kl1f_label(sx(D_low = -0.05, D_high = 0.2)) == "unclear", "label rule 5: unclear (headroom, D wider than the margin, not above or below 0)")
ok(kl1f_label(sx(D_low = 0.001, D_high = 0.002)) == "better" && kl1f_margin_holds(sx(D_low = 0.001, D_high = 0.002)), "the order: better before no change; a small certain difference is better, and within_margin shows it")
ok(kl1f_label(sx(D_low = -0.002, D_high = -0.001)) == "worse" && kl1f_margin_holds(sx(D_low = -0.002, D_high = -0.001)), "the order treats worse like better: a small certain loss is worse, within_margin is TRUE")
ok(kl1f_label(sx(D_low = 0.01, D_high = 0.3, gamma_low = -1)) == "better", "the order: better before no headroom")
ok(kl1f_label(sx(D_low = -0.1, D_high = 0.1)) == "no change" && kl1f_label(sx(D_low = -0.1000001, D_high = 0.1)) == "unclear", "'inside' is the closed bound: exactly +-0.10 * gamma is no change, a hair outside is unclear")
ok(kl1f_label(sx(D_low = -0.05, D_high = 0.04), margin = 0.03) == "unclear", "MUTATION: another margin changes the label (the margin is 0.10)")
ok(kl1f_label(sx(D_low = -0.05, D_high = 0.04, gamma = 2, gamma_low = 1.2)) == "no change" && kl1f_label(sx(D_low = -0.05, D_high = 0.04, gamma = 0.4, gamma_low = 0.1)) == "unclear", "the margin scales with gamma_hat (Gamma's estimate)")
ok(kl1f_label(sx(D_low = 0, D_high = 0, gamma_low = NA_real_)) == "no headroom", "a missing Gamma interval is no headroom")
ok(kl1f_label_wide(sx(D_low = 0.1, D_high = 0.2)) == "better" && kl1f_label_wide(sx(D_low = -1, D_high = 0.2)) == "neither" && kl1f_label_wide(sx(status = "not evaluable")) == "not evaluable" && kl1f_label_wide(sx(D_low = -2, D_high = -1)) == "worse", "label_wide: rules 0 to 2 alone")
fv <- function(...) { a <- list(gamma = 1, gamma_low = 0.5, D0_low = -0.05, D0_high = 0.04, D0_source = "cell", n_units0 = 10, A0 = 0.01); a <- utils::modifyList(a, list(...)); do.call(kl1f_floor_verdict, a) }
ok(fv() == "pass" && fv(D0_source = "pooled") == "pass", "floor: D0's interval inside +-0.10 * gamma_hat passes (cell or pooled)")
ok(fv(D0_high = 0.2) == "fail" && fv(D0_low = -0.2) == "fail", "MUTATION floor: D0's interval outside the bound fails")
ok(fv(gamma_low = -0.1) == "not judged" && fv(gamma_low = NA_real_) == "not judged", "floor: Gamma's interval not above 0: not judged (does not pass)")
ok(fv(D0_source = "not measured", D0_low = NA_real_, D0_high = NA_real_) == "pass", "floor: not measured passes when there is a noise-floor unit and A0 is inside the bound")
ok(fv(D0_source = "not measured", D0_low = NA_real_, D0_high = NA_real_, A0 = 0.5) == "not measured" && fv(D0_source = "not measured", D0_low = NA_real_, D0_high = NA_real_, n_units0 = 0) == "not measured", "MUTATION floor: not measured without a pass (A0 outside, or no noise-floor unit)")
L5 <- function(...) { x <- c(P1 = "no change", P2 = "no change", P3 = "no change", P4 = "no change", P5 = "no change"); x[names(list(...))] <- unlist(list(...)); x }
F4 <- function(...) { x <- c(P1 = "pass", P2 = "pass", P4 = "pass", P5 = "pass"); x[names(list(...))] <- unlist(list(...)); x }
o1 <- kl1f_outcome(L5(P2 = "better", P4 = "worse"), F4()); ok(o1$issued && o1$outcome == 1L && o1$variants == "P2" && o1$also_worse == "P4", "outcome 1: a better label wins; the worse one is shown beside (also_worse)")
o2 <- kl1f_outcome(L5(P5 = "worse"), F4()); ok(o2$outcome == 2L && o2$variants == "P5", "outcome 2: none better and one worse")
o3 <- kl1f_outcome(L5(P3 = "better"), F4()); ok(o3$outcome == 3L, "outcome 3: P1, P2, P4, P5 all no change (P3 is not among them: its better does not decide)")
o4 <- kl1f_outcome(L5(P1 = "unclear"), F4()); ok(o4$outcome == 4L, "outcome 4: otherwise (unclear)")
o4b <- kl1f_outcome(L5(P1 = "no headroom", P2 = "not evaluable"), F4()); ok(o4b$outcome == 4L, "outcome 4: no headroom or not evaluable in a mix")
for (p in c("P1", "P2", "P4", "P5")) { o <- kl1f_outcome(L5(P1 = "better"), do.call(F4, stats::setNames(list("fail"), p))); ok(!o$issued && o$outcome == 0L, sprintf("MUTATION (F1 gate): the floor of %s fails: none of the five labels is issued", p)) }
ok(!kl1f_outcome(L5(P1 = "better"), F4(P2 = "not judged"))$issued && !kl1f_outcome(L5(P1 = "better"), F4(P4 = "not measured"))$issued, "MUTATION (F1 gate): a floor that is not judged or only not measured does not pass: not issued")

cat("== 4b. fix round fc_r1: labels, paths, pooled key, counts, mapping, first member ==\n")
ok(all(vapply(c("a", "t1", "_x", "a.b-c", "A_1"), kl1f_label_ok, NA)) && !any(vapply(c(".", "..", ".x", "-a", "a/b", "a b", "", "../x"), kl1f_label_ok, NA)), "audit C1: a label matches [A-Za-z0-9_][A-Za-z0-9_.-]*: `.`, `..`, a leading dot or dash, a slash are refused")
ok(grepl("\\.\\. component", err_msg(kl1f_norm("/tmp/a/../b"))) && grepl("component", err_msg(kl1f_norm("/tmp/./b"))) && is_defect(kl1f_norm("x/new/../..")) && identical(kl1f_norm(file.path(tmp_out, "newdir", "sub")), file.path(kl1f_norm(tmp_out), "newdir", "sub")), "audit C1: kl1f_norm stops on a . or .. component, also in a part that does not exist yet; a path below an existing folder is resolved")
UFt <- data.frame(dataset_id = paste0("d", 1:8), group = rep(c("iso", "chr"), each = 4), arm = "oracle", base_id = as.character(rep(1:4, 2)), truth_valid = TRUE, stringsAsFactors = FALSE)
Mt <- list(`F-O-L1` = data.frame(status = "ok", log_score = rep(0.1, 8), stringsAsFactors = FALSE), default = data.frame(status = "ok", log_score = rep(0.1, 8), stringsAsFactors = FALSE))
prt <- KL1F$pairs[KL1F$pairs$pair == "P1", ]; PAt <- list(usable = rep(TRUE, 8), acted = rep(FALSE, 8))
ok(kl1f_unit_floor(UFt, Mt, prt, PAt, rep(TRUE, 8))$n_base0 == 4L, "audit C4: the same base id in two groups is one base landscape (N 7.1: base landscape = base_seed): 4, not 8")
UFt2 <- UFt; UFt2$group <- "iso"; UFt2$base_id <- as.character(1:8)
ok(kl1f_unit_floor(UFt2, Mt, prt, PAt, rep(TRUE, 8))$n_base0 == 8L, "the count follows the base id (8 distinct ids: 8)")
ok(identical(kl1f_status_class(c("fit failed: boom", "fit has no map: none", "engine error caught and recorded: x", "no positive population at 26 (every replicate extinct)", "not applicable (O-L1c is a variant of iso data sets)",
                                 "no target record: start mean fitness not positive", "O-L1c group not defined (the O-L1b record is not ok)")),
            c("outcome: fit failed", "outcome: fit has no map", "outcome: engine error caught and recorded", "outcome: no positive population (every replicate extinct)", "not applicable",
              "outcome: no target record", "outcome: O-L1c group not defined (the O-L1b record is not ok)")), "audit C8: the class of a recorded outcome is its text up to the first colon, without the horizon; a member that does not apply is its own class")
wc5 <- make_dataset(3, 7, "lit1", l1b = GRP_A)
ok(grepl("no row", err_msg(unit_rec(wc5, mapping_given = TRUE))) && !is_defect(unit_rec(wc5, mapping_group = "A", mapping_given = TRUE)) && !is_defect(unit_rec(wc5)) && !is_defect(unit_rec(make_dataset(3, 8, "lit1", group = "chr"), mapping_given = TRUE)), "audit C5 MUTATION: with a mapping given an iso data set whose record has an O-L1c group but has no mapping row is a defect; with the row, with no mapping given, or not iso: none")
wc5b <- wc5; wc5b$fits[["O-L1b"]]$status <- "error"; ok(!is_defect(unit_rec(wc5b, mapping_given = TRUE)), "no mapping row is no defect where the record has no group (the O-L1b fit is not ok)")
w_r2 <- w; w_r2$recs[["F-O-L1"]]$rec$fit_ids$sha256 <- "other"; rr2 <- unit_rec(w_r2)
ok(isFALSE(pair_of(rr2, "P1")$id_a) && grepl("a \\(first member\\)", pair_of(rr2, "P1")$reason) && isTRUE(pair_of(rr2, "P2")$id_a) && isTRUE(pair_of(rr2, "P3")$id_a), "audit R2 MUTATION: the first member's fit_ids must name its planned fit with the sha256 of the file now: P1 fails (a), the other pairs do not")
w_r2b <- w; w_r2b$fits[["O-L1b"]]$sha_now <- "changed"; rr2b <- unit_rec(w_r2b)
ok(isFALSE(pair_of(rr2b, "P2")$id_a) && isTRUE(pair_of(rr2b, "P5")$id_a) && isTRUE(pair_of(rr2b, "P1")$id_a), "audit R2 MUTATION: the O-L1b fit file changed since the forecast: P2 fails (a); P1 and P5 (other fits) do not")
ok(identical(KL1F$w1_seed_key, "l1e_fc|w1") && is.integer(km_seed(KL1F$w1_seed_key)), "audit R5: the W1 seed is km_seed('l1e_fc|w1') (SHA-256 of an identity key)")
ok(identical(KL1F$mirror_names, c("l1e_fc_cells", "l1e_fc_labels", "l1e_fc_outcome", "l1e_fc_floor", "l1e_fc_position", "l1e_fc_fig2d", "l1e_fc_counts", "l1e_fc_identity")), "the eight mirrored summaries, by name (--compare reads exactly these)")

cat("== 5. assembly: cells, labels, floor, gate, tables ==\n")
asm <- function(recs, planned, cells, repro = NULL, require_repro = FALSE, ...) kl1f_assemble(recs, planned, cells, repro, require_repro, require_s = FALSE, ...)   # no stored scores in the synthetic world
KL1F$n_boot <- 300L                                                       # the resamples of the synthetic world (E1 asks 10,000; the code reads KL1F$n_boot)
t_build <- proc.time()[["elapsed"]]
mk_world <- function(bases, rates = c("lit1", "lit2"), acted_of = function(b) b <= 14L) {
  out <- list(); k <- 0L
  for (b in bases) for (ri in seq_along(rates)) { k <- k + 1L
    out[[k]] <- make_dataset(ri, b, rates[ri], acted = acted_of(b), generator = if (b %% 2L == 1L) "abm_karst" else "abm_alfak") }
  out
}
W40 <- mk_world(1:20)
R40 <- lapply(W40, unit_rec)
planned <- do.call(rbind, lapply(W40, function(x) data.frame(dataset_id = x$id$dataset_id, group = x$id$group, rate_id = x$id$rate_id, generator = x$id$generator, stringsAsFactors = FALSE)))
cells_df <- do.call(rbind, lapply(c("forecast_h1", "forecast_h2", "forecast_h3"), function(m) do.call(rbind, lapply(c("abm_karst", "abm_alfak"), function(g)
  data.frame(condition_id = "MD-G0p8-iso-x1p3", design_id = "T2-i1-d1", generator = g, measure = m, rate_set = c("main", "r1 control"),
             label = if (m == "forecast_h3" && g == "abm_alfak") KE4$cell_label else "", stringsAsFactors = FALSE)))))
cat(sprintf("   (40 synthetic data sets built and recorded in %.0f s)\n", proc.time()[["elapsed"]] - t_build))
t_asm <- proc.time()[["elapsed"]]
res <- asm(R40, planned, cells_df, repro = NULL, require_repro = FALSE)
cat(sprintf("   (assembled in %.0f s; %d cell rows)\n", proc.time()[["elapsed"]] - t_asm, nrow(res$cells)))
cl <- res$cells; lb <- res$labels
mcell <- function(p, ms = "log_score", st = "all", lv = "all", g = "iso", rs = "lit1-3", arm = "oracle") cl[cl$pair == p & cl$group == g & cl$arm == arm & cl$rate_set == rs & cl$stratum == st & cl$level == lv & cl$measure == ms, , drop = FALSE]
mlab <- function(p, st = "all", lv = "all", g = "iso", rs = "lit1-3", arm = "oracle") lb[lb$pair == p & lb$group == g & lb$arm == arm & lb$rate_set == rs & lb$stratum == st & lb$level == lv, , drop = FALSE]
ok(all(KL1F$pairs$pair %in% cl$pair) && all(KL1F$paired_measures %in% cl$measure) && all(c("all", "horizon", "generator", "acted", "support") %in% cl$stratum), "the cell table has every pair, every paired measure and every stratum")
ok(all(cl$role[cl$pair %in% KL1F$main_pairs & cl$group == "iso" & cl$arm == "oracle" & cl$rate_set == "lit1-3" & cl$stratum == "all" & cl$measure == "log_score"] == "main") && sum(cl$role == "main") == 5L, "role main: P1 to P5, iso, oracle, lit1-3, stratum all, log_score only (5 cells); every other cell is beside")
ok(all(!duplicated(cl[, c("pair", "group", "arm", "rate_set", "stratum", "level", "measure")])) && all(cl$seed == vapply(cl$key, km_seed, 0L)), "cell keys are unique; each seed is km_seed(key)")
m1 <- mcell("P1")
ok(m1$n_base == 20L && m1$status == "ok" && m1$D > 0 && m1$gamma_low > 0 && is.finite(m1$ratio) && abs(m1$ratio - m1$D / m1$gamma) < 1e-12 && is.finite(m1$w1ratio_first), "P1, main cell: 20 base landscapes, D > 0, Gamma's interval above 0, D / Gamma written")
ok(m1$n_units == 40L * 3L - sum(W40_alfak_h3 <- vapply(W40, function(x) x$id$generator == "abm_alfak", NA)) && m1$n_units_ab >= m1$n_units, "the truth-invalid cells are dropped from the unit set (alfak-generated data sets at horizon 70): 120 - 20 = 100")
ok(identical(mlab("P1")$label, "better") && mlab("P1")$headroom && is.finite(mlab("P1")$ratio_low) && !any(grepl("^DG", names(lb))) && !any(grepl("^DG", names(cl))) && is.finite(mlab("P1")$ratio) && mlab("P1")$ratio == m1$ratio, "P1 is better (the options acted on 14 of 20 base landscapes), with headroom")
ok(isTRUE(mlab("P3")$label %in% c("better", "unclear", "no change")) && mlab("P3")$D > 0, "P3 (the start alone) has its own label and D")
ok(m1$D_wide == m1$D || is.finite(m1$D_wide), "D_wide (the amendment's own set) is written beside")
mn <- mcell("P1", st = "acted", lv = "no"); my <- mcell("P1", st = "acted", lv = "yes")
ok(mn$status == "ok" && mn$n_base == 6L && mn$D == 0 && mn$D_low == 0 && mn$D_high == 0 && my$n_base == 14L && my$D > m1$D, "strata acted: the noise-floor set (6 base landscapes) has D exactly 0; the acting set has a larger D than the pooled cell")
ok(identical(mlab("P1", st = "acted", lv = "no")$label, "no change") && mlab("P1", st = "acted", lv = "no")$D_interval_degenerate, "the noise-floor cell reads no change; its interval is degenerate (width 0)")
l1 <- mlab("P1")
ok(l1$D0_source == "cell" && l1$D0 == 0 && l1$floor == "pass" && l1$A0 == 0 && identical(l1$label_acted, "better") && l1$n_ds_acted == 28L && l1$n_base_acted == 14L, "labels carry D0 (source cell, 0), the floor (pass), A0 (0), label_acted and the acting counts (28 data sets, 14 base landscapes)")
ok(res$issued && all(lb$issued[lb$role == "main"]) && res$outcome$outcome == 1L && grepl("P1", res$outcome$variants) && all(res$outcome[paste0("floor_", KL1F$noise_pairs)] == "pass"), "the floors of P1, P2, P4, P5 pass: the five labels are issued; outcome 1 names the better variants")
ok(identical(res$outcome$label_P1, "better") && res$outcome$seed_reading == "confirmed (item N)" && res$seed_reading == "confirmed (item N)", "the outcome row carries the five labels and the reading of the seed question (item N: 0 pairs above 1e-12)")
ok(all(c("floor_P1", "floor_P2", "floor_P4", "floor_P5") %in% names(lb)) && all(lb$floor_P1[lb$pair == "P3"] == "pass"), "the labels of P3, P6, P7 show the four floors beside")
fl <- res$floor
ok("share_within_1e9" %in% names(fl) && nrow(fl) == 8L && all(fl$floor == "pass") && all(fl$share_q_identical == 1) && all(fl$share_within_1e9 == 1) && all(fl$A0 == 0) && all(fl$n_ds0 == 12L) && all(fl$D0[fl$scope == "cell"] == 0), "the floor table: 4 pairs x (cell, pooled); every unit of the noise-floor set has q identical and d = 0; 12 not-acted data sets")
ok(all(mlab("P1", g = "chr")$label == "not evaluable") && mcell("P1", g = "chr")$status == "not evaluable" && mcell("P1", g = "chr")$n_base == 0L, "a group with no data (chr): the cell is not evaluable, the label rule 0")
ok(all(mlab("P1", st = "horizon", lv = "70")$n_base == 10L) && mcell("P1", st = "generator", lv = "abm_alfak")$n_base == 10L && mcell("P1", st = "horizon", lv = "70", ms = "log_score")$n_units == 20L, "strata: horizon 70 holds only the abm_karst data sets (10 base landscapes); abm_alfak 10 base landscapes")
ok(mcell("P1", st = "generator", lv = "abm_alfak")$n_units == 40L && mcell("P1", st = "horizon", lv = "11")$n_units == 40L, "horizon strata pool nothing else; the generator stratum pools the horizons that are truth-valid")
ok(all(res$units$truth_valid[res$units$generator == "abm_alfak" & res$units$horizon == 70]) == FALSE && all(res$units$cell_invalid[res$units$generator == "abm_alfak" & res$units$horizon == 70]), "consequence 4: the cells labelled truth-invalid make their units truth-invalid")
pp <- res$pairs
ok(nrow(pp) == 40L * 11L && all(c("id_a", "id_b", "id_c", "acted", "ol1c_group", "map_identical", "map_max_rel_diff", "q_identical_11", "n_map", "default_source", "reason") %in% names(pp)), "the pair table: one row per data set and pair, with the columns of N 10")
ok(!("outcome" %in% res$counts$status_class) && "missing" %in% res$counts$status_class, "audit C8: no lumped class `outcome` in the counts table")
ok(all(res$units$member %in% KL1F$members) && nrow(res$units) == 40L * 3L * 13L && all(c("split", "base_id", "forecast_id", "source_member", "truth_valid", "log_score", "w1_failed", "start_share") %in% names(res$units)), "the unit table: 40 x 3 x 13 rows with the columns of N 10")
ps <- res$position[res$position$group == "iso" & res$position$rate_set == "lit1-3" & res$position$stratum == "all", ]
ok(nrow(ps) == 11L && abs(ps$pos[ps$member == "T"] - 1) < 1e-12 && ps$pos[ps$member == "N"] == 0 && ps$G[ps$member == "N"] == 0 && ps$G[ps$member == "T"] > 0 && ps$pos[ps$member == "default"] > 0 && ps$pos[ps$member == "default"] < 1, "position: 1 for the true-landscape reference, 0 for the neutral reference, the default between")
ok(ps$pos[ps$member == "F-O-L1"] > ps$pos[ps$member == "default"] && all(is.finite(ps$ratio_median[ps$member != "NC"])), "position: F-O-L1 is nearer the true landscape than the default; the ratio is written per member")
fg <- res$fig2d
ok(any(fg$status == "ok" & !is.na(fg$pair)) && any(!is.na(fg$rho) & !is.na(fg$member)) && all(is.na(fg$rho[!is.na(fg$pair)])), "Fig. 2d: rho per member and horizon, the paired statistic per pair")
cn <- res$counts
ok(cn$n[cn$member == "(data sets)" & cn$status_class == "planned" & cn$rate_id == "lit1" & cn$group == "iso"] == 20L && sum(cn$n[cn$member == "default" & cn$status_class == "ok"]) + sum(cn$n[cn$member == "default" & cn$status_class == "truth invalid"]) == 120L, "counts: planned and kept per group and rate; every unit of a member is ok or truth-invalid")
ok(all(res$identity$pass[res$identity$item != "S"]) && !any(res$identity$pass[res$identity$item == "S"]) && all(res$identity$compared[res$identity$item == "S"] == 0L) && any(res$identity$item == "N" & res$identity$key == "P1" & res$identity$compared == 12L) && res$identity$compared[res$identity$item == "D"] > 0, "the identity table: items D and N pass; item S has 0 rows compared and does not pass (audit C6; the synthetic world has no stored scores); 12 noise-floor pairs for P1")
ok(is.data.frame(res$outcome) && nrow(res$outcome) == 1L && all(c("issued", "outcome", "also_worse", "seed_reading", "n_ds_acted_P1", "n_base_acted_P1", "label_acted_P1", "D_interval_degenerate_P1") %in% names(res$outcome)), "the outcome row has the columns of N 10")
ok(length(res$checks) > 8L && any(grepl("item N", res$checks)) && any(grepl("floors", res$checks)), "checks: every assertion with its count")

# ---- gate, floor variants, defects, support ----
R_no <- function(R, keep) R[keep]
base_of <- function(R) vapply(R, function(r) as.integer(r$id$base_id), 0L)
shift_first <- function(w, v, factor) {                         # a stage F record whose map is the default's scaled: its q differs although the option did not act
  d <- w$id$dataset_id; rate <- w$id$rate_id; rc <- w$recs[[v]]$rec; m <- rc$map; m$mean <- m$mean * factor
  fv <- kl1f_fit_variant_of(v); w$recs[[v]]$rec <- make_rec(d, "karst", kl1f_arm_key(rate), v, m, w$target$parent, w$id$beta_own, kl1f_fit_id(d, rate, fv), paste0("sha-", d, "-", fv)); w
}
labels_of <- function(rs) rs$labels[rs$labels$role == "main", ]
cat("-- floor: D0 pooled / not measured --\n")
KL1F$n_boot <- 200L
R3 <- R40[base_of(R40) <= 17L]; pl3 <- planned[planned$dataset_id %in% vapply(R3, function(r) r$id$dataset_id, ""), ]
res3 <- asm(R3, pl3, cells_df, repro = NULL, require_repro = FALSE)
l3 <- res3$labels[res3$labels$pair == "P1" & res3$labels$group == "iso" & res3$labels$arm == "oracle" & res3$labels$rate_set == "lit1-3" & res3$labels$stratum == "all", ]
ok(l3$D0_source == "not measured" && l3$floor == "pass" && l3$A0 == 0 && res3$issued, "3 not-acted base landscapes: D0 is not measured (the pooled set has 3 too); it passes because the unit-level A0 (0) is inside the bound")
fl3 <- res3$floor
ok(all(fl3$D0_low[fl3$scope == "pooled"] %in% NA_real_) && all(fl3$floor == "pass") && all(fl3$n_base0 == 3L), "the floor table: pooled D0 not evaluable, 3 base landscapes in the noise-floor set")
R2 <- R40[base_of(R40) <= 14L]; pl2 <- planned[planned$dataset_id %in% vapply(R2, function(r) r$id$dataset_id, ""), ]
res2 <- asm(R2, pl2, cells_df, repro = NULL, require_repro = FALSE)
ok(!res2$issued && all(res2$floor$floor[res2$floor$scope == "cell"] == "not measured") && res2$outcome$outcome == 0L && res2$outcome$label_P1 == "" && all(res2$outcome[paste0("label_", KL1F$main_pairs)] == ""), "MUTATION (F1 gate): no noise-floor set at all (the options acted everywhere): the floor is not measured, none of the five labels is issued, S-F3 text")
lm2 <- res2$labels[res2$labels$role == "main", ]
ok(nrow(lm2) == 5L && !any(lm2$issued) && all(res2$labels$issued[res2$labels$role == "beside"]) && grepl("S-F3", res2$outcome$outcome_text), "the main rows say issued FALSE; the beside rows stay issued TRUE; the outcome names S-F3")
ok(!is.na(res2$labels$label[res2$labels$role == "main" & res2$labels$pair == "P1"]) && length(res2$labels$label[res2$labels$role == "main"]) == 5L, "the labels themselves are still computed (beside the refusal), for Tao's information")
cat("-- floor: D0 outside the bound --\n")
W_bad <- lapply(W40, function(x) if (as.integer(x$id$base_id) >= 15L) shift_first(x, "F-O-L1", 2.5) else x)
R_bad <- lapply(W_bad, unit_rec)
res_b <- asm(R_bad, planned, cells_df, repro = NULL, require_repro = FALSE)
lb_b <- res_b$labels[res_b$labels$pair == "P1" & res_b$labels$group == "iso" & res_b$labels$arm == "oracle" & res_b$labels$rate_set == "lit1-3" & res_b$labels$stratum == "all", ]
ok(lb_b$floor == "fail" && lb_b$D0_source == "cell" && !res_b$issued && lb_b$D0_low != 0 && is.finite(lb_b$A0) && lb_b$A0 > 0, "MUTATION (F1 gate): the noise-floor set differs although the option did not act: the floor of P1 fails, none of the five labels is issued")
ok(all(res_b$floor$floor[res_b$floor$pair != "P1" & res_b$floor$scope == "cell"] == "pass") && res_b$outcome$floor_P1 == "fail" && res_b$outcome$outcome == 0L, "only P1's floor fails; the gate still refuses all five labels (including P3's)")
ok(any(res_b$identity$item == "N" & res_b$identity$key == "P1" & !res_b$identity$pass) && res_b$seed_reading == "refuted (item N)", "item N: the map of a not-acted pair differs: the reading is refuted (item N)")
cat("-- support, defects, tolerances --\n")
R_sup <- R40; for (i in seq_along(R_sup)) if (as.integer(R_sup[[i]]$id$base_id) <= 8L) R_sup[[i]]$pairs$id_c[R_sup[[i]]$pairs$pair == "P1"] <- FALSE
res_s <- asm(R_sup, planned, cells_df, repro = NULL, require_repro = FALSE)
c_all <- res_s$cells[res_s$cells$pair == "P1" & res_s$cells$group == "iso" & res_s$cells$rate_set == "lit1-3" & res_s$cells$stratum == "all" & res_s$cells$measure == "log_score", ]
c_sup <- res_s$cells[res_s$cells$pair == "P1" & res_s$cells$group == "iso" & res_s$cells$rate_set == "lit1-3" & res_s$cells$stratum == "support" & res_s$cells$measure == "log_score", ]
ok(c_all$n_ds_kept == 40L && c_all$n_ds_usable == 24L && c_sup$n_ds_usable == 16L, "audit R8: n_ds_kept counts the kept data sets of the cell, n_ds_usable those usable for the pair (kept and no identity failure)")
ok(c_all$n_base == 12L && c_sup$n_base == 8L && c_sup$level == "differs" && c_all$n_units < m1$n_units, "a pair that fails (c) is kept out of the main cell (12 base landscapes) and enters the beside cell support = differs (8)")
ok(all(res_s$cells$n_units[res_s$cells$pair == "P3" & res_s$cells$stratum == "all" & res_s$cells$group == "iso" & res_s$cells$rate_set == "lit1-3"] > 0) && res_s$counts$n[res_s$counts$member == "P1" & res_s$counts$status_class == "n_fail_c" & res_s$counts$rate_id == "lit1" & res_s$counts$group == "iso"] > 0, "the other pairs are unaffected; the counts hold n_fail_c")
chk_defect <- function(f, pat) { z <- tryCatch({ f(); "" }, error = function(e) conditionMessage(e)); grepl(pat, z) }
Rb <- R40; Rb[[1]]$item_d$n_equal <- Rb[[1]]$item_d$n_compared - 1L
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "item D"), "MUTATION item D: a pair of forecasts with equal maps and beta that differ is a defect stop (no label)")
s_row <- function(m, cn, d, h = 11) data.frame(member = m, record_present = TRUE, stored_present = TRUE, horizon = h, column = cn, abs_diff = d, ours = NA_real_, stringsAsFactors = FALSE)
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "log_score", 1e-9))
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "item S"), "MUTATION item S: a unit measure that differs from package E's stored score (1e-9 in the log score) is a defect stop")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "wasserstein_pred", 1e-9))
ok(!chk_defect(function() asm(Rb[1:12], planned[1:12, ], cells_df, NULL, FALSE), "item S"), "item S option A: W1 columns that differ by the solver's noise (1e-9) pass")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "wasserstein_pred", 2e-6))
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "item S"), "MUTATION item S option A: a W1 column that differs by 2e-6 is a defect stop")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "log_score", 1e-9))
Rw <- asm(Rb[1:12], planned[1:12, ], cells_df, NULL, FALSE, item_s_params = P_custom)
ok(any(grepl("parameter set 'test: log score 1e-8'", Rw$checks)) && all(Rw$identity$pass[Rw$identity$item == "S" & Rw$identity$key == "K0"]), "a filled parameter set (here log_score at 1e-8) lets item S pass; the checks name the set that was used")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "win_gap", NA_real_), s_row("K0", "ratio", 5))
ok(!chk_defect(function() asm(Rb[1:12], planned[1:12, ], cells_df, NULL, FALSE), "item S"), "item S option A: win_gap and the ratio column are not judged")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], s_row("K0", "ratio_consistency", 1e-11))
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "item S"), "MUTATION item S option A: ratio_consistency 1e-11 is a defect stop")
sw_row <- function(cn, d, o = NA_real_) { z <- s_row("K0", cn, d); z$ours <- o; z }
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], sw_row("win_wasserstein", 1), sw_row("win_gap", NA_real_, 1e-6))
Rtie <- asm(Rb[1:12], planned[1:12, ], cells_df, NULL, FALSE)
ok(any(grepl("1 win_wasserstein tie row", Rtie$checks)) && all(Rtie$identity$pass[Rtie$identity$item == "S" & Rtie$identity$key == "K0"]), "item S option A: a win_wasserstein row that differs with win_gap 1e-6 is a tie; the checks count it")
Rb <- R40; Rb[[2]]$item_s <- rbind(Rb[[2]]$item_s[0, ], sw_row("win_wasserstein", 1), sw_row("win_gap", NA_real_, 1e-3))
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "item S"), "MUTATION item S option A: a win_wasserstein row that differs with win_gap 1e-3 is a defect stop")
# audit C6: item S cannot pass on nothing
ok(chk_defect(function() kl1f_assemble(R40, planned, cells_df, NULL, FALSE), "0 rows compared"), "audit C6 MUTATION: no stored score record at all (a wrong path, a missing score array): 0 rows compared stops the table step")
Rc <- lapply(R40[1:12], function(r) { for (m in c("K0", "A-dev", "A-main", "N", "T")) r$item_s <- rbind(r$item_s[r$item_s$member != m, ], s_row(m, "log_score", 0)); r$item_s$dataset_id <- NULL; r })
Rc[[1]]$item_s <- Rc[[1]]$item_s[Rc[[1]]$item_s$member != "N", ]; Rc[[1]]$item_s <- rbind(Rc[[1]]$item_s, data.frame(member = "N", record_present = TRUE, stored_present = FALSE, horizon = NA_real_, column = NA_character_, abs_diff = NA_real_, ours = NA_real_, stringsAsFactors = FALSE))
rc6 <- kl1f_assemble(Rc, planned[1:12, ], cells_df, NULL, FALSE)
ok(all(c("compared", "equal", "not_compared") %in% names(rc6$identity)) && rc6$identity$not_compared[rc6$identity$item == "S" & rc6$identity$key == "N"] == 1L && rc6$identity$compared[rc6$identity$item == "S" & rc6$identity$key == "N"] == 11L &&
   any(grepl("GATE NOTE: item S", rc6$checks)) && all(rc6$identity$pass[rc6$identity$item == "S"]), "audit C6: per member the columns compared and not compared; a record without a stored score is counted (not compared 1) and goes to the gate note; the others pass")
Rb <- R40; Rb[[3]]$pairs$id_b[Rb[[3]]$pairs$pair == "P1"] <- FALSE
ok(chk_defect(function() asm(Rb, planned, cells_df, NULL, FALSE), "identity \\(b\\)"), "MUTATION: a pair of the main reading fails identity (b): S-F2, a defect stop")
Rb <- R40; Rb[[3]]$pairs$id_b[Rb[[3]]$pairs$pair == "P6"] <- FALSE
ok(!chk_defect(function() asm(Rb[1:10], planned[1:10, ], cells_df, NULL, FALSE), "identity"), "a beside pair failing (b) is not an S-F2 stop (it is excluded and counted)")
ok(chk_defect(function() asm(R40, planned, cells_df, NULL, TRUE), "item R"), "MUTATION: item R not run: F.7 stops")
rp_ok <- data.frame(group = "iso", rate_id = "lit1", rank = 1:2, ok = TRUE, differ = "", node_K0 = "a", node_F = "b", stringsAsFactors = FALSE)
rp_bad <- rp_ok; rp_bad$ok[2L] <- FALSE; rp_bad$differ[2L] <- "q"
ok(chk_defect(function() asm(R40, planned, cells_df, rp_bad, TRUE), "item R"), "MUTATION: one of the reproductions of package E differs: S-F2, a defect stop")
ok(!chk_defect(function() asm(R40[1:10], planned[1:10, ], cells_df, rp_ok, TRUE), "item R"), "item R passes: the assembly goes on; its rows enter the identity table")
Rn <- R40; for (i in seq_along(Rn)) { p <- Rn[[i]]$pairs; j <- p$pair == "P1" & p$acted %in% FALSE; if (any(j)) { Rn[[i]]$pairs$map_identical[j] <- FALSE; Rn[[i]]$pairs$map_max_rel_diff[j] <- 1e-13 } }
resN1 <- asm(Rn[1:30], planned[1:30, ], cells_df, NULL, FALSE)
ok(resN1$seed_reading == "confirmed (item N)" && all(resN1$identity$pass[resN1$identity$item == "N"]), "item N: maps that differ by 1e-13 relative (rounding) are within 1e-12: confirmed")
for (i in seq_along(Rn)) { p <- Rn[[i]]$pairs; j <- p$pair == "P1" & p$acted %in% FALSE; if (any(j)) Rn[[i]]$pairs$map_max_rel_diff[j] <- 1e-9 }
resN2 <- asm(Rn[1:30], planned[1:30, ], cells_df, NULL, FALSE)
ok(resN2$seed_reading == "refuted (item N)" && any(!resN2$identity$pass[resN2$identity$item == "N"]), "MUTATION item N: maps that differ by 1e-9 relative are above 1e-12: refuted (item N)")
Rn2 <- R40; for (i in seq_along(Rn2)) { p <- Rn2[[i]]$pairs; j <- p$pair == "P4" & p$acted %in% FALSE; if (any(j)) Rn2[[i]]$pairs$frame_sha_equal[j] <- FALSE }
ok(asm(Rn2[1:30], planned[1:30, ], cells_df, NULL, FALSE)$seed_reading == "refuted (item N)", "MUTATION item N: P4's frame hash differs between the two fits: refuted")
if (STOP_AFTER == "5") finish()

cat("== 6. the tables on disk, the mirror, the recomputation ==\n")
KL1F$n_boot <- 300L
odir_a <- file.path(tmp_out, "score_a")
files_a <- kl1f_write_outputs(res, odir_a, ids = planned$dataset_id)
bn <- basename(files_a)
ok(all(c("l1e_fc_units.tsv.gz", "l1e_fc_pairs.tsv.gz", "l1e_fc_cells.tsv", "l1e_fc_labels.tsv", "l1e_fc_outcome.tsv", "l1e_fc_floor.tsv", "l1e_fc_position.tsv", "l1e_fc_fig2d.tsv", "l1e_fc_counts.tsv", "l1e_fc_identity.tsv", "checks.txt") %in% bn), "the score label holds the unit and pair tables (gz), the eight mirrored summaries and checks.txt")
mir <- lapply(setNames(bn[grepl("^l1e_fc_.*\\.tsv$", bn)], sub("\\.tsv$", "", bn[grepl("^l1e_fc_.*\\.tsv$", bn)])), function(f) utils::read.delim(file.path(odir_a, f), stringsAsFactors = FALSE, quote = "", colClasses = "character", na.strings = character(0)))
ok(!any(vapply(mir, function(x) any(c("dataset_id", "split", "forecast_id", "population_id") %in% names(x)), NA)) && !any(vapply(mir, function(x) any(vapply(x, function(cn) any(cn %in% planned$dataset_id), NA)), NA)), "the mirrored summaries hold no data set id, no split and no forecast id (by name and by value)")
ok("share_within_1e-9" %in% strsplit(readLines(file.path(odir_a, "l1e_fc_floor.tsv"), n = 1L), "\t")[[1L]], "the floor table has the column share_within_1e-9 of N 10")
ok(sum(file.info(file.path(odir_a, bn[grepl("\\.tsv$|checks", bn)]))$size) < 20e6, "the mirrored summaries are under 20 MB")
ug <- utils::read.delim(gzfile(file.path(odir_a, "l1e_fc_units.tsv.gz")), stringsAsFactors = FALSE, quote = "")
pg <- utils::read.delim(gzfile(file.path(odir_a, "l1e_fc_pairs.tsv.gz")), stringsAsFactors = FALSE, quote = "")
ok(nrow(ug) == nrow(res$units) && nrow(pg) == nrow(res$pairs) && all(ug$split == "development") && all(pg$split == "development") && "dataset_id" %in% names(ug), "the unit and pair tables stay on RED: they hold the data set ids and the split")
ok(is_defect(kl1f_check_mirror(list(x = data.frame(dataset_id = "a")))) && is_defect(kl1f_check_mirror(list(x = data.frame(a = "l1etest-x")), ids = "l1etest-x")) && is_defect(kl1f_check_mirror(list(x = data.frame(split = "development")))), "MUTATION: a data set id, a split column or a forecast id in a mirrored table is a defect")
dd <- mir$l1e_fc_cells$D[mir$l1e_fc_cells$pair == "P1" & mir$l1e_fc_cells$measure == "log_score"][1]
xs <- as.numeric(mir$l1e_fc_cells$D[!mir$l1e_fc_cells$D %in% "NA"])
ok(length(xs) > 100L && all(signif(xs, 12) == xs), "numbers are written with 12 significant digits (every written value equals its 12-digit rounding)")
ok(identical(kl1f_fmt(data.frame(x = 1 / 3, y = NA_real_, z = "a\tb", stringsAsFactors = FALSE))$x, "0.333333333333") && kl1f_fmt(data.frame(y = NA_real_))$y == "NA" && kl1f_fmt(data.frame(z = "a\tb", stringsAsFactors = FALSE))$z == "a b", "kl1f_fmt: 12 significant digits, NA as NA, no tab inside a field")
res_again <- asm(R40, planned, cells_df, repro = NULL, require_repro = FALSE)
odir_b <- file.path(tmp_out, "score_b"); invisible(kl1f_write_outputs(res_again, odir_b, ids = planned$dataset_id))
rd <- function(d) { fs <- list.files(d, pattern = "^l1e_fc_.*\\.tsv$", full.names = TRUE); x <- lapply(fs, utils::read.delim, stringsAsFactors = FALSE, quote = "", colClasses = "character", na.strings = character(0)); names(x) <- sub("\\.tsv$", "", basename(fs)); x }
ca <- rd(odir_a); cb <- rd(odir_b)
cmp0 <- kl1f_compare_tables(ca, cb)
ok(cmp0$equal && all(unlist(cmp0$detail) == "equal"), "F.7 recomputation: the tables of a second assembly equal the first (estimates within 1e-9 relative, labels, flags and counts identical)")
cb2 <- cb; cb2$l1e_fc_cells$D[5L] <- as.character(as.numeric(cb2$l1e_fc_cells$D[5L]) + 1e-6)
ok(!kl1f_compare_tables(ca, cb2)$equal, "MUTATION recomputation: an estimate that differs by 1e-6 is found")
cb3 <- cb; cb3$l1e_fc_cells$D[5L] <- as.character(as.numeric(cb3$l1e_fc_cells$D[5L]) * (1 + 1e-12))
ok(kl1f_compare_tables(ca, cb3)$equal, "recomputation: a relative difference of 1e-12 is within the tolerance")
cb4 <- cb; i4 <- which(cb4$l1e_fc_labels$label == "better")[1L]; cb4$l1e_fc_labels$label[i4] <- "unclear"
ok(!kl1f_compare_tables(ca, cb4)$equal, "MUTATION recomputation: a label that differs is found (labels are never within a tolerance)")
cb5 <- cb; cb5$l1e_fc_counts$n[3L] <- as.character(as.numeric(cb5$l1e_fc_counts$n[3L]) + 1)
ok(!kl1f_compare_tables(ca, cb5)$equal, "MUTATION recomputation: a count that differs by one is found")
cb6 <- cb; cb6$l1e_fc_labels$within_margin[2L] <- if (cb6$l1e_fc_labels$within_margin[2L] == "TRUE") "FALSE" else "TRUE"
ok(!kl1f_compare_tables(ca, cb6)$equal && !kl1f_compare_tables(ca, cb[-1L])$equal, "MUTATION recomputation: a flag that differs, or a missing table, is found")
if (STOP_AFTER == "6") finish()

cat("== 7. the scripts, end to end on synthetic records (child processes; the real task script runs a tiny forecast) ==\n")
run2 <- file.path(tmp_out, "run2"); dir.create(run2, recursive = TRUE, showWarnings = FALSE)
child <- function(script, args = character(0), env = character(0), fc = NULL, run2_root = run2) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("KN_RUN2_OUT=", run2_root), if (!is.null(fc)) paste0("KN_L1E_FC_OUT=", fc), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tail_out <- function(r, n = 3L) paste(utils::tail(r$out, n), collapse = " | ")
tdir7 <- file.path(tmp_out, "tables7"); dir.create(tdir7, recursive = TRUE, showWarnings = FALSE)
wr <- function(x, f) { kn_run2_write_tsv(x, f); f }
# -- the three synthetic data sets and their planned tables
W3 <- list(w = add_c_records(make_dataset(1, 1, "lit1", l1b = GRP_C)), wn = make_dataset(2, 1, "lit1", acted = FALSE, l1b = GRP_B), wa = make_dataset(1, 2, "lit2", l1b = GRP_A))
ds3 <- do.call(rbind, lapply(W3, function(x) data.frame(dataset_id = x$id$dataset_id, population_id = sub("__.*$", "", x$id$dataset_id), base_seed = as.integer(x$id$base_id), condition_id = x$id$condition_id,
                                                         set = "M-D", rate_id = x$id$rate_id, generator = x$id$generator, design_id = x$id$design_id, split = "development", cutoff_day = 10, n_tp = 2L,
                                                         beta_own = x$id$beta_own, stringsAsFactors = FALSE)))
rownames(ds3) <- NULL
fit_tab3 <- function(variants) { x <- do.call(rbind, lapply(variants, function(v) kn_run2_rows(ds3, "fit", "test", "karst", "oracle", v))); x$task <- seq_len(nrow(x)); x }
f_base <- wr(fit_tab3("default"), file.path(tdir7, "fit_base.tsv")); f_d4 <- wr(fit_tab3(c("B7b", "O-L1", "O-L1+B7b")), file.path(tdir7, "fit_d4.tsv")); f_ol1b <- wr(fit_tab3(c("O-L1b", "O-L1b+B7b")), file.path(tdir7, "fit_ol1b.tsv"))
map3 <- do.call(rbind, lapply(names(W3), function(n) { x <- W3[[n]]; g <- c(w = "C", wn = "B", wa = "A")[[n]]
  data.frame(dataset_id = x$id$dataset_id, variant = c("O-L1c", "O-L1c+B7b"), frame_group = g, row_id = kn_run2_fit_id(x$id$dataset_id, "karst", kl1f_arm_key(x$id$rate_id), c("O-L1c", "O-L1c+B7b")), split = "development", stringsAsFactors = FALSE) }))
f_map <- wr(map3, file.path(tdir7, "mapping.tsv"))
cells_f <- wr(cells_df, file.path(tdir7, "truth_cells.tsv"))
# -- the records on disk (package E's, as the scripts read them)
put <- function(obj, file, status = "ok", parent = psha, extra_outputs = "", message = "") {
  kn_run2_atomic_rds(obj, file)
  items <- kn_run2_info(row_id = basename(file), status = status, message = message, result_sha256 = digest::digest(file = file, algo = "sha256"), extra_outputs = extra_outputs, node = "nodeX")
  if (!is.null(parent)) items <- rbind(items, data.frame(item = "cmp:input_sha256:dataset", value = parent, stringsAsFactors = FALSE))
  kn_run2_write_tsv(items, paste0(file, ".run.tsv")); invisible(file)
}
sha_of <- function(f) digest::digest(file = f, algo = "sha256")
put_world <- function(x, root = run2, fc = file.path(run2, "l1e_fc", "t1"), fits = TRUE, target = TRUE, ref_done = TRUE) {
  d <- x$id$dataset_id; rate <- x$id$rate_id; fsha <- list()
  if (fits) for (v in KL1F$fit_variants[1:6]) {
    ff <- x$fits[[v]]; rec <- list(status = "ok", message = "", extra = list(oracle = list(acts = ff$acts, `O-L1b` = ff$l1b_block), frame_sha256 = ff$frame_sha))
    fl <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate, row_id = ff$id)); put(rec, fl, parent = NULL); fsha[[ff$id]] <- sha_of(fl)
  }
  if (fits && !is.null(x$recs[["F-O-L1c"]])) for (v in c("O-L1c", "O-L1c+B7b")) {            # group C: the physical O-L1c fit records (audit C7)
    id <- kl1f_fit_id(d, rate, v); put(list(status = "ok", message = "", map = data.frame(k = "2.2.2.2", mean = 0.1, in_domain = TRUE, stringsAsFactors = FALSE), extra = list()), kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate, row_id = id)), parent = NULL)
  }
  fix <- function(rec) { if (nrow(rec$fit_ids)) { k <- match(rec$fit_ids$fit_id, names(fsha)); if (!is.na(k)) rec$fit_ids$sha256 <- fsha[[k]] }; rec }
  tf <- ke4_target_file(root, list(rate_id = rate, dataset_id = d))
  if (target) { dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(x$target, tf) }
  scored <- ke4_target_horizons(x$target)$scored
  for (m in c("K0", "A-dev", "A-main", "N", "T")) {
    i <- x$recs[[m]]; rec <- fix(i$rec); fl <- kn_run2_out_file(root, list(kind = "forecast", method = kl1f_e_method(m), rate_id = rate, row_id = i$forecast_id))
    if (m == "T") { if (ref_done) put(rec, fl, extra_outputs = if (target) paste0(basename(tf), "=", sha_of(tf)) else "") }
    else put(rec, fl)
    sf <- kl1f_score_file(root, m, rate, i$forecast_id); put(list(defect = "", units = kl1f_units_of(rec, x$target, scored)), sf, parent = NULL)
  }
  for (v in KL1F$fc_variants) { i <- x$recs[[v]]; if (is.null(i)) next; put(fix(i$rec), kl1f_fc_file(fc, rate, i$forecast_id)) }
  invisible(fsha)
}
for (n in names(W3)) put_world(W3[[n]])
ok(all(file.exists(vapply(names(W3), function(n) kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = W3[[n]]$id$rate_id, row_id = W3[[n]]$recs$K0$forecast_id)), ""))), "(the synthetic world is on disk: fits, package E's forecasts, targets, score records, stage F forecasts)")
cat("-- 7a. R/kn_l1e_fc_make_tasks.R --\n")
mt_args <- function(label, extra = character(0)) c("--baseline", f_base, "--d4", f_d4, "--ol1b", f_ol1b, "--ol1c-map", f_map, "--label", label, extra)
r <- child("kn_l1e_fc_make_tasks.R", mt_args("mt1"))
td <- file.path(run2, "l1e_fc", "mt1", "tables")
ok(r$status == 0L && all(file.exists(file.path(td, c("tasks_l1e_fc.tsv", "tasks_l1e_fc_units.tsv", "tasks_l1e_fc_counts.tsv", "tasks_l1e_fc_checks.txt", "tasks_l1e_fc_manifest.tsv")))), sprintf("make_tasks without a presence table: exit 0, the tables and the manifest are written (%s)", tail_out(r, 1)))
tk1 <- utils::read.delim(file.path(td, "tasks_l1e_fc.tsv"), stringsAsFactors = FALSE, quote = "")
mf1 <- utils::read.delim(file.path(td, "tasks_l1e_fc_manifest.tsv"), stringsAsFactors = FALSE, quote = "")
ok(mf1$path[mf1$kind == "provisional"] == "yes" && sum(tk1$item == "main") == 15L && sum(tk1$item == "repro") == 3L && sum(tk1$item == "beside") == 2L && all(tk1$variant[tk1$item == "beside"] %in% KL1F$beside_variants) &&
   identical(tk1$dataset_id[tk1$item == "beside"], rep(W3$w$id$dataset_id, 2L)), "the table is PROVISIONAL (manifest); repro 3 (a cell with one data set takes what it has), main 5 x 3, beside: group C data set only, 2 variants")
ok(all(mf1$sha256[mf1$kind == "output" & mf1$path == "tasks_l1e_fc.tsv"] == sha_of(file.path(td, "tasks_l1e_fc.tsv"))) && mf1$sha256[mf1$kind == "note"] == KL1F$note_sha256 && sum(mf1$kind == "input") == 4L, "the manifest: the note's sha256, the input hashes, the output hashes (the table's matches the file)")
ok(child("kn_l1e_fc_make_tasks.R", mt_args("mt1"))$status != 0L, "MUTATION: a table that exists is never overwritten (the same label is refused)")
pres <- data.frame(split = "development", dataset_id = ds3$dataset_id, group = "iso", rate_id = ds3$rate_id, kept = c(TRUE, TRUE, FALSE), k0_eligible = c(TRUE, FALSE, FALSE), id_a_k0 = c(TRUE, FALSE, NA), stringsAsFactors = FALSE)
f_pres <- wr(pres, file.path(tdir7, "presence.tsv"))
r <- child("kn_l1e_fc_make_tasks.R", mt_args("mt2", c("--presence", f_pres)))
td2 <- file.path(run2, "l1e_fc", "mt2", "tables"); tk2 <- utils::read.delim(file.path(td2, "tasks_l1e_fc.tsv"), stringsAsFactors = FALSE, quote = ""); df2 <- utils::read.delim(file.path(td2, "tasks_l1e_fc_default.tsv"), stringsAsFactors = FALSE, quote = "")
ok(r$status == 0L && !any(tk2$dataset_id == ds3$dataset_id[3]) && sum(tk2$item == "main") == 10L && identical(tk2$dataset_id[tk2$item == "repro"], ds3$dataset_id[1]) && nrow(df2) == 1L && df2$dataset_id == ds3$dataset_id[2] && df2$variant == "F-default" &&
   utils::read.delim(file.path(td2, "tasks_l1e_fc_manifest.tsv"), stringsAsFactors = FALSE, quote = "")$path[3] == "no", sprintf("with a presence table: the data set that is not kept gets no row; the item R sample is among K0-eligible ones; an F-default row where identity (a) fails; not provisional (%s)", tail_out(r, 1)))
ok(all(utils::read.delim(file.path(td2, "tasks_l1e_fc_units.tsv"), stringsAsFactors = FALSE, quote = "")$task == 1:3), "the units table lists every planned data set (also the one that is not kept)")
pres_bad <- pres[1:2, ]; f_pb <- wr(pres_bad, file.path(tdir7, "presence_bad.tsv"))
ok(child("kn_l1e_fc_make_tasks.R", mt_args("mt3", c("--presence", f_pb)))$status != 0L, "MUTATION: a presence table that does not name exactly the planned data sets is refused")
f_d4b <- wr(utils::read.delim(f_d4, stringsAsFactors = FALSE, quote = "")[-1L, ], file.path(tdir7, "fit_d4_short.tsv"))
ok(child("kn_l1e_fc_make_tasks.R", c("--baseline", f_base, "--d4", f_d4b, "--ol1b", f_ol1b, "--ol1c-map", f_map, "--label", "mt4"))$status != 0L, "MUTATION (S-F2): a planned fit row missing from the fit tables stops")
map2g <- rbind(map3, transform(map3[1, ], frame_group = "A")); f_m2 <- wr(map2g, file.path(tdir7, "mapping2.tsv"))
ok(child("kn_l1e_fc_make_tasks.R", c("--baseline", f_base, "--d4", f_d4, "--ol1b", f_ol1b, "--ol1c-map", f_m2, "--label", "mt5"))$status != 0L, "MUTATION: two O-L1c groups for one data set in the frozen mapping stop")
ok(child("kn_l1e_fc_make_tasks.R", mt_args("mt6", "--bogus"))$status != 0L, "an unknown option is refused")
for (bad_label in c("..", ".", ".hidden")) { rl <- child("kn_l1e_fc_make_tasks.R", mt_args(bad_label)); ok(rl$status != 0L && any(grepl("--label", rl$out)), sprintf("audit C1 MUTATION: make_tasks --label %s is refused (it would write below package E's task tables)", bad_label)) }
ok(!file.exists(file.path(run2, "tables")) && !file.exists(file.path(run2, "l1e_fc", "tables")), "(nothing was written by the refused labels)")
rl2 <- child("kn_l1e_fc_make_tasks.R", mt_args("mt7", c("--out", run2))); ok(rl2$status != 0L && any(grepl("not below", rl2$out)), "audit C1 MUTATION: make_tasks with an output folder inside <run2> but not below <run2>/l1e_fc/ is refused")
rl3 <- child("kn_l1e_fc_make_tasks.R", mt_args("mt8", c("--out", file.path(tdir7, "elsewhere")))); ok(rl3$status == 0L && file.exists(file.path(tdir7, "elsewhere", "mt8", "tables", "tasks_l1e_fc.tsv")), "an output folder outside <run2> (a test folder) is allowed")

cat("-- 7b. R/kn_l1e_fc_task.R (the runner of the stage F forecasts) --\n")
eng <- list(dataset_id = "l1etest-eng-S1-lit1__T2-d1", population_id = "l1etest-eng-S1-lit1", base_seed = 1L, condition_id = "MD-G0p8-iso-x1p3", set = "M-D", rate_id = "lit1", generator = "abm_karst", design_id = "T2-d1",
            split = "development", cutoff_day = 10, n_tp = 2L, beta_own = KR2$beta_levels[["lit1"]])
dse <- as.data.frame(eng, stringsAsFactors = FALSE)
ks3 <- c("2.2.2", "3.2.2", "2.3.2", "2.2.3")
ds_obj <- list(dataset_id = eng$dataset_id, counts = matrix(c(30, 10, 5, 2, 25, 12, 8, 3), 4, 2, dimnames = list(ks3, c("0", "5"))), days = c(0, 5), days_rel = c(0, 5), depth = c(47, 48), cutoff_day = 5, t0 = 0, scored_fit = TRUE)
dsf <- file.path(tmp_out, "datasets", "abm_karst", paste0(eng$dataset_id, ".rds")); dir.create(dirname(dsf), recursive = TRUE, showWarnings = FALSE); saveRDS(ds_obj, dsf)
kn_run2_write_tsv(kn_run2_info(row_id = eng$dataset_id, status = "ok"), paste0(dsf, ".run.tsv"))
fit_e <- list(status = "ok", message = "", method = "karst", variant = "default", arm = "oracle", beta_given = eng$beta_own, minobs = 10L, map = data.frame(k = ks3, mean = c(0.10, 0.12, 0.08, 0.09), in_domain = TRUE, stringsAsFactors = FALSE))
fit_file_e <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kl1f_fit_id(eng$dataset_id, "lit1", "default"))); put(fit_e, fit_file_e, parent = NULL)
fc_rows <- do.call(rbind, list(kn_run2_rows(dse, "forecast", "L1E-FC", "karst", "oracle", "F-default", fit_variant = "default"), kn_run2_rows(dse, "forecast", "L1E-FC", "karst", "oracle", "none", fit_variant = "default"),
                               kn_run2_rows(dse, "forecast", "OTHER", "karst", "oracle", "F-B7b", fit_variant = "B7b")))
fc_rows$fit_variant <- c("default", "default", "B7b"); fc_rows$group <- "iso"; fc_rows$item <- "repro"; fc_rows$task <- seq_len(nrow(fc_rows)); rownames(fc_rows) <- NULL
f_fc <- wr(fc_rows, file.path(tdir7, "tasks_fc.tsv"))
tno <- function(v, p = "L1E-FC") fc_rows$task[fc_rows$variant == v & fc_rows$purpose == p]
fcl_e <- file.path(run2, "l1e_fc", "e1")
rt_env <- c("KN_RUN2_PLUGINS=R/kn_l1e_fc_plugins.R", "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_E2_TEST_ENGINE_POP=2000")
r_hash <- child("kn_l1e_fc_task.R", c("--code-hash", "forecast", "karst", "R/kn_l1e_fc_plugins.R"), c(rt_env, "KN_RUN2_KIND=forecast"), fc = fcl_e)
ok(r_hash$status == 0L && grepl("^[0-9a-f]{64}$", r_hash$out[1L]) && any(grepl("^runner [0-9a-f]{64}$", r_hash$out)) && any(grepl("^method [0-9a-f]{64}$", r_hash$out)) && any(grepl("^code_file R/kn_l1e_fc_lib.R$", r_hash$out)), "--code-hash prints the combined hash, the runner, method and library hashes, and the code files (the stage F library among them)")
before <- sort(list.files(run2, recursive = TRUE))
r_f <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), rt_env, fc = fcl_e)
out_f <- kl1f_fc_file(fcl_e, "lit1", kl1f_fc_id(eng$dataset_id, "lit1", "F-default"))
rec_f <- if (file.exists(out_f)) readRDS(out_f) else NULL
ok(r_f$status == 0L && !is.null(rec_f) && file.exists(paste0(out_f, ".run.tsv")), sprintf("a stage F forecast runs end to end (a tiny engine population): exit 0, the record and its run record are under the label folder (%s)", tail_out(r_f, 1)))
ok(!is.null(rec_f) && identical(rec_f$variant, "F-default") && identical(rec_f$method, "karst") && identical(rec_f$arm, "oracle") && identical(rec_f$dataset_id, eng$dataset_id) && all(c(fm_run_fields) %in% names(rec_f)) && identical(rec_f$fit_ids$fit_id, kl1f_fit_id(eng$dataset_id, "lit1", "default")) &&
   identical(rec_f$fit_ids$sha256, sha_of(fit_file_e)) && identical(rec_f$beta_forecast, eng$beta_own) && identical(rec_f$engine$abm_seeds, as.integer(kn_run2_seed(kn_run2_fc_seed_keys(eng$dataset_id)) %% 2147483646L + 1L)) && identical(rec_f$run_status, "ok"),
   "the record: variant F-default, the fit named with its sha256 now, beta the population's own rate, the engine seeds E1|forecast_abm|<data set id>|i, status ok (RS 7 fields)")
after <- sort(list.files(run2, recursive = TRUE)); new <- setdiff(after, before)
ok(length(new) >= 2L && all(startsWith(new, "l1e_fc/e1/")), sprintf("F.4 (6): nothing is written under the run2 folder outside the label folder (%d new files, all under l1e_fc/e1)", length(new)))
r_again <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), rt_env, fc = fcl_e); ok(r_again$status == 0L && any(grepl("EXISTS, not rerun", r_again$out)), "a rerun of a completed row says EXISTS (the record verifies) and does not run again")
r_x <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), rt_env, fc = file.path(tmp_out, "elsewhere")); ok(r_x$status != 0L && any(grepl("KN_L1E_FC_OUT", r_x$out)), "F.4 (1) MUTATION: a write root that is not below <run2>/l1e_fc/ is refused")
r_x1b <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), rt_env, fc = file.path(run2, "l1e_fc", "new", "..", "..", "forecasts"))
ok(r_x1b$status != 0L && any(grepl("\\.\\. component|KN_L1E_FC_OUT", r_x1b$out)) && !file.exists(file.path(run2, "forecasts", "karst", "lit1", paste0(kl1f_fc_id(eng$dataset_id, "lit1", "F-default"), ".rds"))), "audit C1 MUTATION: a write root with a .. component that climbs out of <run2>/l1e_fc/ is refused (nothing written under package E's forecasts)")
r_x2 <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), rt_env, fc = run2); ok(r_x2$status != 0L, "F.4 (1) MUTATION: the run2 folder itself as the write root is refused")
r_x3 <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), c(rt_env, "KN_SUPERSEDE=1"), fc = fcl_e); ok(r_x3$status != 0L && any(grepl("SUPERSEDE", r_x3$out)), "F.4 (7) MUTATION: KN_SUPERSEDE=1 is refused (a label is never overwritten)")
r_x4 <- child("kn_l1e_fc_task.R", c(f_fc, tno("none")), rt_env, fc = fcl_e); ok(r_x4$status == 1L, "MUTATION: a row whose variant is not a stage F variant (package E's none) is refused (exit 1)")
r_x5 <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-B7b", "OTHER")), rt_env, fc = fcl_e); ok(r_x5$status == 1L, "MUTATION: a row of another purpose is refused (exit 1)")
r_x6 <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), c(rt_env[-1L], "KN_RUN2_PLUGINS=R/kn_e2_plugins.R"), fc = fcl_e); ok(r_x6$status != 0L, "MUTATION: another plug-in file (package E's) is refused")
r_x7 <- child("kn_l1e_fc_task.R", c(f_fc, tno("F-default")), c(rt_env[-3L], "KN_RUN2_METHOD=alfak-dev"), fc = fcl_e); ok(r_x7$status != 0L, "MUTATION: another method than karst is refused")
orig <- readLines(file.path(study, "R", "kn_run2_task.R")); copy <- readLines(file.path(study, "R", "kn_l1e_fc_task.R"))
gone <- setdiff(orig, copy); marked <- sum(grepl("L1E-FC change", copy))
ok(length(gone) <= 6L && marked >= 8L && all(vapply(gone, function(l) grepl("kn_run2_task|kn_run2_out_file\\(out_root, row\\)|usage|kn_guard_install|tab <- kn_split_guard_start|^out_root <-", l), NA)), sprintf("the runner is a copy of R/kn_run2_task.R: %d of its %d lines changed, all marked (%d marked lines); everything else is the original", length(gone), length(orig), marked))
ok(identical(digest::digest(file = file.path(study, "R", "kn_run2_task.R"), algo = "sha256"), "63d2a608e895ee702164f6e96e3a43dba1d500518f36d0d5673a49ca7ee67f3d") && any(grepl("63d2a608e895ee702164f6e96e3a43dba1d500518f36d0d5673a49ca7ee67f3d", copy)), "the copy names the sha256 of the original (63d2a608...), which has not changed")
if (STOP_AFTER == "7b") finish()

cat("-- 7c. R/kn_l1e_fc_units.R (one task per data set) --\n")
ds_of <- function(x) { d <- data.frame(dataset_id = x$id$dataset_id, population_id = sub("__.*$", "", x$id$dataset_id), base_seed = as.integer(x$id$base_id), condition_id = x$id$condition_id, set = "M-D",
                                       rate_id = x$id$rate_id, generator = x$id$generator, design_id = x$id$design_id, split = "development", cutoff_day = 10, n_tp = 2L, beta_own = x$id$beta_own, group = x$id$group, stringsAsFactors = FALSE); d }
W_extra <- list(wx = make_dataset(1, 3, "lit1"), wy = make_dataset(1, 4, "lit1"), wz = make_dataset(1, 5, "lit1"), wa2 = make_dataset(1, 6, "lit2", l1b = GRP_A))
put_world(W_extra$wx, target = FALSE)                                       # the true-landscape run completed ok but wrote no target record
put_world(W_extra$wy, target = FALSE, ref_done = FALSE)                     # the true-landscape run has not completed
put_world(W_extra$wz); { x <- W_extra$wz; put(list(status = "error", message = "no fit", extra = list()), kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = x$id$rate_id, row_id = x$fits[["default"]]$id)), status = "error", parent = NULL) }
put_world(W_extra$wa2)
ds7 <- rbind(do.call(rbind, lapply(W3, ds_of)), do.call(rbind, lapply(W_extra, ds_of))); rownames(ds7) <- NULL
f_units7 <- wr(kl1f_units_table(ds7), file.path(tdir7, "units7.tsv"))
u7 <- utils::read.delim(f_units7, stringsAsFactors = FALSE, quote = ""); tno_u <- function(x) u7$task[u7$dataset_id == x$id$dataset_id]
fc_t1 <- file.path(run2, "l1e_fc", "t1"); env_u <- c(paste0("KN_L1E_FC_MAP=", f_map))
r_uh <- child("kn_l1e_fc_units.R", "--code-hash", fc = fc_t1); ok(r_uh$status == 0L && grepl("^[0-9a-f]{64}$", r_uh$out[1L]) && length(r_uh$out) == 1L, "--code-hash prints one sha256 (no data read)")
ru <- lapply(W3, function(x) child("kn_l1e_fc_units.R", c(f_units7, tno_u(x)), env_u, fc = fc_t1))
ok(all(vapply(ru, function(r) r$status == 0L, NA)), sprintf("the unit task of each of the 3 data sets: exit 0 (%s)", tail_out(ru[[1]], 1)))
urec <- function(x) { f <- kl1f_units_file(fc_t1, x$id$rate_id, x$id$dataset_id); if (file.exists(f)) readRDS(f) else NULL }
U3 <- lapply(W3, urec)
ok(all(vapply(U3, function(z) !is.null(z) && isTRUE(z$kept) && nrow(z$pairs) %in% c(11L, 9L) && nrow(z$members) == 39L && identical(z$code_hash, U3[[1]]$code_hash), NA)) && file.exists(paste0(kl1f_units_file(fc_t1, "lit1", W3$w$id$dataset_id), ".run.tsv")), "each unit record: kept, 11 pairs, 13 members x 3 horizons, one code hash; its run record is complete")
pw <- U3$w$pairs
ok(all(pw$id_a[pw$pair %in% c("P1", "P2", "P3", "P4", "P5", "A1", "A2", "R-N", "R-NC")] %in% TRUE) && all(pw$id_b[!pw$pair %in% "R-NC"] %in% TRUE) && all(pw$id_c[pw$pair %in% KL1F$main_pairs] %in% TRUE) && identical(U3$w$ol1c_group, "C") && identical(U3$wn$ol1c_group, "B") && identical(U3$wa$ol1c_group, "A"), "read from disk: (a) holds against the fit files now, (b) from the run records' parent hashes, (c); the O-L1c groups agree with the frozen mapping")
ok(isTRUE(pw$id_c[pw$pair == "P6"]) && isTRUE(pw$id_b[pw$pair == "P6"]) && isFALSE(pair_of(list(pairs = U3$wn$pairs), "P1")$acted) && isTRUE(pair_of(list(pairs = U3$w$pairs), "P1")$acted) && isTRUE(pair_of(list(pairs = U3$wn$pairs), "P4")$frame_sha_equal), "the physical O-L1c records of group C are paired; the acts and the frame hashes are read from the fit records")
si <- U3$w$item_s; ok(all(si$stored_present[si$member %in% c("K0", "A-dev", "A-main", "N", "T")]) && all(si$abs_diff[si$column != "win_gap"] == 0) && nrow(si) == 5L * 3L * 24L, "item S: the stored score records of package E equal the unit values of the unit step (5 members x 3 horizons x 24 columns, the difference of each stored)")
ok(U3$wn$item_d$n_compared > 0L && U3$wn$item_d$n_compared == U3$wn$item_d$n_equal && U3$w$item_d$n_equal == U3$w$item_d$n_compared, "item D on disk: every pair compared is equal")
ok(!is.null(U3$w$nodes) && all(U3$w$nodes == "nodeX") && length(U3$w$inputs) > 8L && all(grepl("^input_sha256:", names(U3$w$inputs))) && identical(U3$w$note_sha256, KL1F$note_sha256), "the record keeps the nodes of the runs, the sha256 of every input it read, and the note's sha256")
ru2 <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W3$wn)), env_u, fc = fc_t1); ok(ru2$status == 0L && any(grepl("EXISTS, not rerun", ru2$out)), "a rerun of a completed unit task says EXISTS and does not run again")
k0f <- kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = "lit1", row_id = W3$wn$recs$K0$forecast_id)); k0_old <- readRDS(k0f); k0_mod <- k0_old; k0_mod$start_share <- 0.5
put(k0_mod, k0f); ru3 <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W3$wn)), env_u, fc = fc_t1)
ok(ru3$status != 0L && any(grepl("does not match the current task", ru3$out)), "MUTATION: an input record changed since the unit task ran: the rerun does not keep the old result silently (exit 1)")
put(k0_old, k0f)
rx <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W_extra$wx)), env_u, fc = fc_t1); ok(rx$status == 1L && any(grepl("S-F2", rx$out)), "MUTATION: the true-landscape run completed ok but its target record is missing: S-F2, exit 1")
ry <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W_extra$wy)), env_u, fc = fc_t1); ok(ry$status == 3L, "MUTATION: the true-landscape run has not completed: input missing, exit 3")
rz <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W_extra$wz)), env_u, fc = fc_t1); uz <- urec(W_extra$wz)
ok(rz$status == 0L && !is.null(uz) && !isTRUE(uz$kept) && is.null(uz$members) && kn_run2_record_value(kn_run2_read_record(paste0(kl1f_units_file(fc_t1, "lit1", W_extra$wz$id$dataset_id), ".run.tsv")), "status") == "not kept", "a data set whose default fit is not ok: not kept (a record that says so, exit 0)")
f_mapw <- wr(rbind(map3, data.frame(dataset_id = W_extra$wa2$id$dataset_id, variant = c("O-L1c", "O-L1c+B7b"), frame_group = "B", row_id = "x", split = "development", stringsAsFactors = FALSE)), file.path(tdir7, "mapping_B.tsv"))
rm_ <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W_extra$wa2)), c(paste0("KN_L1E_FC_MAP=", f_mapw)), fc = fc_t1)
ok(rm_$status != 0L, "MUTATION: the O-L1c group of the record (A) differs from the frozen mapping's (B) for a data set the mapping names: a defect stop")
f_mapa <- wr(rbind(map3, data.frame(dataset_id = W_extra$wa2$id$dataset_id, variant = c("O-L1c", "O-L1c+B7b"), frame_group = "A", row_id = "x", split = "development", stringsAsFactors = FALSE)), file.path(tdir7, "mapping_A.tsv"))
rm2 <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W_extra$wa2)), c(paste0("KN_L1E_FC_MAP=", f_mapa)), fc = fc_t1); ok(rm2$status == 0L, "the same data set with its group in the mapping: exit 0")
r_nm <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W3$w)), character(0), fc = fc_t1)
ok(r_nm$status != 0L && any(grepl("KN_L1E_FC_MAP", r_nm$out)), "audit C5 MUTATION: without the frozen mapping (KN_L1E_FC_MAP empty) the unit step stops")
W_nm <- make_dataset(1, 9, "lit1", l1b = GRP_A); put_world(W_nm)
f_units_nm <- wr(kl1f_units_table(ds_of(W_nm)), file.path(tdir7, "units_nm.tsv"))
r_nm2 <- child("kn_l1e_fc_units.R", c(f_units_nm, 1L), env_u, fc = fc_t1)
ok(r_nm2$status == 1L && any(grepl("no row for it", r_nm2$out)), "audit C5 MUTATION: an iso data set whose record has an O-L1c group but whose row is missing in the frozen mapping: a defect stop (exit 1), as in stage 1")
ok(child("kn_l1e_fc_units.R", c(f_units7, tno_u(W3$w)), env_u, fc = file.path(tmp_out, "elsewhere"))$status != 0L, "MUTATION: a label folder outside <run2>/l1e_fc/ is refused")
ru_dd <- child("kn_l1e_fc_units.R", c(f_units7, tno_u(W3$w)), env_u, fc = file.path(run2, "l1e_fc", "x", "..", ".."))
ok(ru_dd$status != 0L && any(grepl("component|KN_L1E_FC_OUT", ru_dd$out)), "audit C1 MUTATION: the unit step refuses a label folder with a .. component")
ok(child("kn_l1e_fc_units.R", c(f_units7, 99L), env_u, fc = fc_t1)$status == 1L, "MUTATION: a task number that is not a row of the table is refused")

cat("-- 7d. R/kn_l1e_fc_score.R --check-only (F.5) --\n")
f_units3 <- wr(kl1f_units_table(ds7[1:3, ]), file.path(tdir7, "units3.tsv"))
ck_args <- c("--check-only", "--baseline", f_base, "--d4", f_d4, "--ol1b", f_ol1b, "--ol1c-map", f_map, "--truth-cells", cells_f)
fc_c1 <- file.path(run2, "l1e_fc", "c1"); rck <- child("kn_l1e_fc_score.R", ck_args, fc = fc_c1)
pr_f <- file.path(fc_c1, "tables", "l1e_fc_presence.tsv"); pc <- if (file.exists(pr_f)) utils::read.delim(pr_f, stringsAsFactors = FALSE, quote = "") else NULL
ok(rck$status == 0L && !is.null(pc) && nrow(pc) == 3L && all(pc$kept) && all(pc$id_a_k0) && all(pc$k0_eligible) && all(pc$target_present) && identical(pc$acts_P1, c(TRUE, FALSE, TRUE)) && all(pc$n_fit_missing == 0L), sprintf("F.5 check-only on the 3 synthetic data sets: exit 0; presence: kept, K0 ok with identity (a), targets present, acts read (%s)", tail_out(rck, 1)))
ck <- utils::read.delim(file.path(fc_c1, "tables", "l1e_fc_check_counts.tsv"), stringsAsFactors = FALSE, quote = "")
ok(all(ck$n_ds_not_acted[ck$scope == "widest pooling" & ck$pair == "P1"] == 1L) && all(c("n_ds_not_acted", "n_base_not_acted", "n_ds_acted") %in% names(ck)) && any(grepl("cells file", readLines(file.path(fc_c1, "tables", "l1e_fc_check.txt")))), "check-only counts the not-acted data sets and base landscapes of P1, P2, P4, P5 (main cell and widest pooling) and names the cells file with its sha256")
ok(any(grepl("O-L1c group C fit records of kept data sets: 2 planned, 2 present, 2 with status ok, 2 with a map", readLines(file.path(fc_c1, "tables", "l1e_fc_check.txt")))) && any(grepl("base ids shared by more than one group", readLines(file.path(fc_c1, "tables", "l1e_fc_check.txt")))), "audit C7: check-only confirms the two O-L1c fit records of the group C data set (present, ok, with a map) and reports the base ids shared across groups (C4)")
ok(child("kn_l1e_fc_score.R", ck_args, fc = fc_c1)$status != 0L, "MUTATION: the presence table is never overwritten (the same label is refused)")
oc_f <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kl1f_fit_id(W3$w$id$dataset_id, "lit1", "O-L1c"))); invisible(file.rename(paste0(oc_f, ".run.tsv"), paste0(oc_f, ".run.tsv.away")))
rck7 <- child("kn_l1e_fc_score.R", ck_args, fc = file.path(run2, "l1e_fc", "c7")); invisible(file.rename(paste0(oc_f, ".run.tsv.away"), paste0(oc_f, ".run.tsv")))
ok(rck7$status == 1L && any(grepl("STOP S-F2: 1 planned O-L1c group C fit record", rck7$out)), "audit C7 MUTATION (S-F2): an O-L1c group C fit record of a kept data set without its completed run record stops check-only")
bf <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = W3$w$fits[["B7b"]]$id)); invisible(file.rename(bf, paste0(bf, ".away"))); invisible(file.rename(paste0(bf, ".run.tsv"), paste0(bf, ".run.tsv.away")))
rck2 <- child("kn_l1e_fc_score.R", ck_args, fc = file.path(run2, "l1e_fc", "c2")); invisible(file.rename(paste0(bf, ".away"), bf)); invisible(file.rename(paste0(bf, ".run.tsv.away"), paste0(bf, ".run.tsv")))
ok(rck2$status == 1L && any(grepl("STOP S-F2", rck2$out)) && any(grepl("planned fit record", rck2$out)), "MUTATION (S-F2): a planned fit record of a kept data set is missing (no completed run record): check-only stops (exit 1, files still written)")
ok(rck2$status == 1L && file.exists(file.path(run2, "l1e_fc", "c2", "tables", "l1e_fc_presence.tsv")), "the presence table is written also when a stop condition holds (so that the stop can be read)")
tf_w <- ke4_target_file(run2, list(rate_id = "lit1", dataset_id = W3$w$id$dataset_id)); invisible(file.rename(tf_w, paste0(tf_w, ".away")))
rck3 <- child("kn_l1e_fc_score.R", ck_args, fc = file.path(run2, "l1e_fc", "c3")); invisible(file.rename(paste0(tf_w, ".away"), tf_w))
ok(rck3$status == 1L && any(grepl("true-landscape run but no target", rck3$out)), "MUTATION (S-F2): a completed ok true-landscape run without its target record: check-only stops")
cmod <- W3; K0w <- kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = "lit1", row_id = W3$w$recs$K0$forecast_id)); k0w_old <- readRDS(K0w)
k0w_bad <- k0w_old; k0w_bad$fit_ids$sha256 <- "someotherhash"; put(k0w_bad, K0w)
rck4 <- child("kn_l1e_fc_score.R", ck_args, fc = file.path(run2, "l1e_fc", "c4")); put(k0w_old, K0w)
pc4 <- utils::read.delim(file.path(run2, "l1e_fc", "c4", "tables", "l1e_fc_presence.tsv"), stringsAsFactors = FALSE, quote = "")
ok(rck4$status == 0L && identical(pc4$id_a_k0, c(FALSE, TRUE, TRUE)) && grepl("^a:", pc4$id_a_reason[1L]) && pc4$k0_eligible[1L], "identity (a) fails for a K0 whose fit_ids sha256 is not the fit's: the data set is listed (id_a_k0 FALSE with the reason); K0 is still eligible for item R")

cat("-- 7e. R/kn_l1e_fc_score.R --repro (item R) --\n")
tasks_mt1 <- file.path(td, "tasks_l1e_fc.tsv")
fc_r1 <- file.path(run2, "l1e_fc", "r1")
put_fdef <- function(x, fc, f = identity) { rec <- f(readRDS(kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = x$id$rate_id, row_id = x$recs$K0$forecast_id)))); rec$variant <- "F-default"; put(rec, kl1f_fc_file(fc, x$id$rate_id, kl1f_fc_id(x$id$dataset_id, x$id$rate_id, "F-default"))) }
for (x in W3) put_fdef(x, fc_r1)
rr <- child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "s1"), fc = fc_r1)
rf1 <- file.path(fc_r1, "repro", "s1", "l1e_fc_repro.tsv"); rp1 <- if (file.exists(rf1)) utils::read.delim(rf1, stringsAsFactors = FALSE, quote = "") else NULL
ok(rr$status == 0L && !is.null(rp1) && nrow(rp1) == 3L && all(rp1$ok) && all(rp1$node_K0 == "nodeX") && all(rp1$node_F == "nodeX") && all(c("dataset_id", "split", "group", "rate_id", "rank", "ok", "differ", "node_K0", "node_F") %in% names(rp1)), sprintf("item R on disk: F-default equals K0 on all fields for the 3 sampled data sets; the check table names the node of both runs (%s)", tail_out(rr, 1)))
ok(child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "s1"), fc = fc_r1)$status != 0L, "MUTATION: the item R table is never overwritten")
fc_r2 <- file.path(run2, "l1e_fc", "r2"); for (x in W3) put_fdef(x, fc_r2); put_fdef(W3$wn, fc_r2, function(r) { r$q[["26"]][1L] <- r$q[["26"]][1L] * (1 + 1e-12); r$q[["26"]] <- r$q[["26"]] / sum(r$q[["26"]]); r })
rr2 <- child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "s1"), fc = fc_r2); rp2 <- utils::read.delim(file.path(fc_r2, "repro", "s1", "l1e_fc_repro.tsv"), stringsAsFactors = FALSE, quote = "")
ok(rr2$status == 1L && sum(!rp2$ok) == 1L && grepl("q", rp2$differ[!rp2$ok]) && any(grepl("STOP S-F2", rr2$out)), "MUTATION (S-F2): one reproduction differs in q (a change of 1e-12): any difference stops, exit 1, the field is named")
fc_r3 <- file.path(run2, "l1e_fc", "r3"); for (x in W3[c("w", "wn")]) put_fdef(x, fc_r3)
rr3 <- child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "s1"), fc = fc_r3); rp3 <- utils::read.delim(file.path(fc_r3, "repro", "s1", "l1e_fc_repro.tsv"), stringsAsFactors = FALSE, quote = "")
ok(rr3$status == 1L && sum(!rp3$ok) == 1L && grepl("missing", rp3$differ[!rp3$ok]), "MUTATION (S-F2): an F-default record that is missing counts as a difference")
fc_r4 <- file.path(run2, "l1e_fc", "r4"); for (x in W3) put_fdef(x, fc_r4, function(r) { r$engine$build$build_id <- "other"; r })
ok(child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "s1"), fc = fc_r4)$status == 1L, "MUTATION (S-F2): a record from another engine build differs")

cat("-- 7f. R/kn_l1e_fc_score.R --tables (F.7), --compare --\n")
tb_args <- function(sl, extra = character(0)) c("--tables", "--units-table", f_units3, "--truth-cells", cells_f, "--score-label", sl, extra)
rt1 <- child("kn_l1e_fc_score.R", tb_args("sc1", c("--repro-file", rf1)), fc = fc_t1)
sd1 <- file.path(fc_t1, "score", "sc1")
ok(rt1$status == 0L && all(file.exists(file.path(sd1, c("l1e_fc_units.tsv.gz", "l1e_fc_pairs.tsv.gz", "l1e_fc_cells.tsv", "l1e_fc_labels.tsv", "l1e_fc_outcome.tsv", "l1e_fc_floor.tsv", "l1e_fc_position.tsv", "l1e_fc_fig2d.tsv", "l1e_fc_counts.tsv", "l1e_fc_identity.tsv", "checks.txt", "manifest.tsv", "mirror.sha256")))), sprintf("the table step on the 3 unit records: exit 0; the tables, checks.txt, manifest.tsv and mirror.sha256 are written (%s)", tail_out(rt1, 1)))
lb1 <- utils::read.delim(file.path(sd1, "l1e_fc_labels.tsv"), stringsAsFactors = FALSE, quote = "")
oc1 <- utils::read.delim(file.path(sd1, "l1e_fc_outcome.tsv"), stringsAsFactors = FALSE, quote = "")
ok(any(grepl("STOP S-F3", rt1$out)), "audit R4: the table step prints STOP S-F3 on stderr when no label is issued")
ok(all(lb1$label == "not evaluable") && oc1$issued == FALSE && oc1$outcome == 0L && any(grepl("item R: 3 reproductions", readLines(file.path(sd1, "checks.txt")))), "with 3 data sets (fewer than 6 base landscapes) every cell is not evaluable; no label is issued; the checks name the item R rows")
mf <- utils::read.delim(file.path(sd1, "manifest.tsv"), stringsAsFactors = FALSE, quote = ""); msha <- readLines(file.path(sd1, "mirror.sha256"))
ok(all(mf$sha256[mf$kind == "output"] == vapply(file.path(sd1, mf$path[mf$kind == "output"]), sha_of, "")) && sum(mf$kind == "input") == 3L && length(msha) == 9L && all(vapply(strsplit(msha, "  "), function(z) identical(sha_of(file.path(sd1, z[2L])), z[1L]), NA)), "manifest.tsv: every output with its sha256, the inputs, the code hash and the note; mirror.sha256 lists the 8 mirrored files and checks.txt with their hashes")
ok(child("kn_l1e_fc_score.R", tb_args("sc1", c("--repro-file", rf1)), fc = fc_t1)$status != 0L, "MUTATION: a score label that has its tables is never overwritten")
rt3 <- child("kn_l1e_fc_score.R", tb_args("sc3"), fc = fc_t1); ok(rt3$status == 1L && any(grepl("item R", rt3$out)), "MUTATION: no item R table: F.7 stops (exit 1)")
rt4 <- child("kn_l1e_fc_score.R", tb_args("sc4", c("--repro-file", file.path(fc_r2, "repro", "s1", "l1e_fc_repro.tsv"))), fc = fc_t1); ok(rt4$status == 1L && any(grepl("item R", rt4$out)), "MUTATION (S-F2): an item R table with a difference stops the table step")
uf <- kl1f_units_file(fc_t1, "lit2", W3$wa$id$dataset_id); invisible(file.rename(uf, paste0(uf, ".away")))
rt5 <- child("kn_l1e_fc_score.R", tb_args("sc5", c("--repro-file", rf1)), fc = fc_t1); invisible(file.rename(paste0(uf, ".away"), uf))
ok(rt5$status == 3L, "MUTATION: a unit record that is missing: input missing, exit 3")
uw <- kl1f_units_file(fc_t1, "lit1", W3$w$id$dataset_id); uw_old <- readRDS(uw); uw_bad <- uw_old; uw_bad$code_hash <- "other"; kn_run2_atomic_rds(uw_bad, uw)
rt6 <- child("kn_l1e_fc_score.R", tb_args("sc6", c("--repro-file", rf1)), fc = fc_t1); kn_run2_atomic_rds(uw_old, uw)
ok(rt6$status == 1L && any(grepl("code hashes", rt6$out)), "MUTATION: unit records of two code hashes are refused")
uw_d <- uw_old; uw_d$item_d$n_equal <- uw_d$item_d$n_compared - 1L; kn_run2_atomic_rds(uw_d, uw)
rt7 <- child("kn_l1e_fc_score.R", tb_args("sc7", c("--repro-file", rf1)), fc = fc_t1); kn_run2_atomic_rds(uw_old, uw)
ok(rt7$status == 1L && any(grepl("item D", rt7$out)), "MUTATION: a unit record with an item D difference stops the table step (no label)")
uw_s <- uw_old; uw_s$item_s <- rbind(uw_s$item_s[0, ], data.frame(member = "K0", record_present = TRUE, stored_present = TRUE, horizon = 11, column = "wasserstein_pred", abs_diff = 2e-6, ours = NA_real_, stringsAsFactors = FALSE)); kn_run2_atomic_rds(uw_s, uw)
rt8 <- child("kn_l1e_fc_score.R", tb_args("sc8", c("--repro-file", rf1)), fc = fc_t1); kn_run2_atomic_rds(uw_old, uw)
ok(rt8$status == 1L && any(grepl("item S", rt8$out)) && any(grepl("option A, Tao 2026-12-17, ledger 517", rt8$out)), "item S under option A stops on a W1 difference of 2e-6 (the bound is 1e-6) and names the parameter set")
ok(!any(grepl("tol-item-s-w1|tol_item_s_w1", c(readLines(file.path(study, "R", "kn_l1e_fc_score.R")), readLines(file.path(study, "R", "kn_l1e_fc_lib.R")), readLines(file.path(study, "hpc", "l1e_fc_job_submit.sh"))))), "audit B2: no tolerance can be given on a command line; item S reads the one parameter set only")
cn1 <- utils::read.delim(file.path(sd1, "l1e_fc_counts.tsv"), stringsAsFactors = FALSE, quote = "")
ok(!("outcome" %in% cn1$status_class) && "ok" %in% cn1$status_class && !any(cn1$status_class == "outcome: not applicable"), "audit C8: the counts table has no lumped class outcome")
rt2 <- child("kn_l1e_fc_score.R", tb_args("sc2", c("--repro-file", rf1)), fc = fc_t1)
rc <- child("kn_l1e_fc_score.R", c("--compare", sd1, file.path(fc_t1, "score", "sc2")), fc = fc_t1)
ok(rt2$status == 0L && rc$status == 0L && any(grepl("recomputation EQUAL", rc$out)), "F.7 recomputation: a second table step on the same records gives equal tables (--compare exit 0)")
cm <- file.path(fc_t1, "score", "sc2", "l1e_fc_counts.tsv"); cx <- utils::read.delim(cm, stringsAsFactors = FALSE, quote = "", colClasses = "character"); cx$n[2L] <- as.character(as.numeric(cx$n[2L]) + 1); utils::write.table(cx, cm, sep = "\t", quote = FALSE, row.names = FALSE)
rc2 <- child("kn_l1e_fc_score.R", c("--compare", sd1, file.path(fc_t1, "score", "sc2")), fc = fc_t1); ok(rc2$status == 1L && any(grepl("differ", rc2$out)), "MUTATION recomputation: a count that differs by one: --compare exit 1")
for (x in W3) put_fdef(x, fc_t1)
rb1 <- child("kn_l1e_fc_score.R", c("--repro", "--tasks", tasks_mt1, "--score-label", "scb1"), fc = fc_t1)
ok(rb1$status == 0L && file.exists(file.path(fc_t1, "repro", "scb1", "l1e_fc_repro.tsv")) && !file.exists(file.path(fc_t1, "score", "scb1", "l1e_fc_repro.tsv")), "audit B1: --repro writes l1e_fc_repro.tsv to <fc>/repro/<S>/, not into the score folder")
rtb1 <- child("kn_l1e_fc_score.R", tb_args("scb1"), fc = fc_t1); rtb2 <- child("kn_l1e_fc_score.R", tb_args("scb2", c("--repro-file", file.path(fc_t1, "repro", "scb1", "l1e_fc_repro.tsv"))), fc = fc_t1)
ok(rtb1$status == 0L && rtb2$status == 0L && any(grepl("item R: 3 reproductions", readLines(file.path(fc_t1, "score", "scb1", "checks.txt")))), "audit B1: the table step finds the item R table at the default place <fc>/repro/<S>/ (the same label as the tables)")
writeLines("junk", file.path(fc_t1, "score", "scb1", "l1e_fc_zzz.tsv"))
rcb <- child("kn_l1e_fc_score.R", c("--compare", file.path(fc_t1, "score", "scb1"), file.path(fc_t1, "score", "scb2")), fc = fc_t1)
ok(rcb$status == 0L && any(grepl("recomputation EQUAL", rcb$out)) && !any(grepl("zzz|repro", rcb$out)), "audit B1: --compare reads exactly the eight summaries by name; a table of the same score folder (the tables run with the repro file of the same label, one run with --repro-file) is no difference, and no other file is read")
rcb2 <- child("kn_l1e_fc_score.R", c("--compare", file.path(fc_t1, "score", "scb1"), file.path(fc_t1, "score", "nonexistent")), fc = fc_t1)
ok(rcb2$status == 1L, "MUTATION: a folder without the summaries is not equal")
ok(child("kn_l1e_fc_score.R", c("--tables", "--score-label", "x"), fc = fc_t1)$status != 0L && child("kn_l1e_fc_score.R", c("--bogus"), fc = fc_t1)$status != 0L, "a missing option or an unknown mode is refused")

cat("== 8. the HPC scripts (syntax and refusals; nothing is submitted, no HPC access) ==\n")
sh <- function(script, args, env = character(0)) {
  o <- suppressWarnings(system2("bash", c(file.path(study, "hpc", script), args), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_DIR=", study), paste0("HOME=", tmp_out), env)))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
for (f in c("l1e_fc_submit.sh", "l1e_fc_array_task.sh", "l1e_fc_job_submit.sh", "l1e_fc_job.sh")) ok(system2("bash", c("-n", file.path(study, "hpc", f))) == 0L, sprintf("bash -n %s", f))
sub_ok <- c("--fc-label", "x", "--mem", "4G")
sj <- function(...) sh("l1e_fc_job_submit.sh", c(...))
sub_txt <- readLines(file.path(study, "hpc", "l1e_fc_submit.sh")); jsub_txt <- readLines(file.path(study, "hpc", "l1e_fc_job_submit.sh"))
ok(!any(grepl("kn_rscript|Rscript ", sub("#.*$", "", c(sub_txt, jsub_txt)))) && !any(grepl("^[^#]*(kn_rscript|Rscript) ", sub_txt)), "audit R1: no R command runs in the two submit scripts (the login node): the R helpers run in hpc/l1e_fc_prep.sh and hpc/l1e_fc_job.sh, on compute nodes")
prep_txt <- readLines(file.path(study, "hpc", "l1e_fc_prep.sh")); job_txt <- readLines(file.path(study, "hpc", "l1e_fc_job.sh"))
ok(system2("bash", c("-n", file.path(study, "hpc", "l1e_fc_prep.sh"))) == 0L && all(vapply(c("--code-hash", "kn_split_guard_check.R", "kn_e4_task_list.R", "kn_run2_arrays.R"), function(k) any(grepl(k, prep_txt, fixed = TRUE)), NA)) && any(grepl("sbatch --wait", sub_txt, fixed = TRUE)) && any(grepl("kn_split_guard_check.R", job_txt, fixed = TRUE)) && any(grepl("KN_L1E_FC_OWN", job_txt, fixed = TRUE)), "audit R1: the prep job runs the code hash, the split-guard check, the task list and the array pieces; the submitter waits for it (sbatch --wait); the single job runs the split-guard check before its mode")
ok(any(grepl("KN_L1E_FC_OUT}/failed", readLines(file.path(study, "hpc", "l1e_fc_array_task.sh")), fixed = TRUE)) && !any(grepl("run2/failed", readLines(file.path(study, "hpc", "l1e_fc_array_task.sh")), fixed = TRUE)), "audit C2: the final-memory list is written under the label folder, not under <run2>/failed")
ok(any(grepl("readlink -f", sub_txt, fixed = TRUE)), "audit R6: the submitter resolves both sides of the table-folder comparison")
r_s1 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", sub_ok, "--supersede")); ok(r_s1$status == 1L && any(grepl("never overwritten", r_s1$out)), "submit: --supersede is refused (a label is never overwritten)")
r_s2 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", sub_ok, "--time", "13:00:00")); ok(r_s2$status == 1L && any(grepl("above 12:00:00", r_s2$out)), "submit: a time limit above 12:00:00 is refused")
r_s3 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", sub_ok, "--list", "1-9%2")); ok(r_s3$status == 1L && any(grepl("throttle", r_s3$out)), "submit: a % throttle is refused (no throttle)")
r_s4 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", "--fc-label", "x", "--mem", "5G")); ok(r_s4$status == 1L && any(grepl("--mem must be a tier", r_s4$out)), "submit: a memory that is not a tier is refused")
r_s5 <- sh("l1e_fc_submit.sh", c("score", "t.tsv", sub_ok)); ok(r_s5$status == 1L && any(grepl("STEP must be", r_s5$out)), "submit: a step other than forecast or units is refused")
r_s6 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", "--fc-label", "x/y", "--mem", "4G")); ok(r_s6$status == 1L, "submit: a label with a slash is refused")
r_s7 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", sub_ok, "--final")); ok(r_s7$status == 1L && any(grepl("only at the top tier", r_s7$out)), "submit: --final below 1000G is refused")
r_s8 <- sh("l1e_fc_submit.sh", c("forecast", "/abs/t.tsv", sub_ok)); ok(r_s8$status == 1L && any(grepl("relative to KN_DIR", r_s8$out)), "submit: an absolute table path is refused")
for (bl in c("..", ".", ".x")) { rr_ <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", "--fc-label", bl, "--mem", "4G")); ok(rr_$status == 1L && any(grepl("--fc-label", rr_$out)), sprintf("audit C1 MUTATION: submit refuses --fc-label %s", bl)) }
ok(sj("tables", "--fc-label", "..", "--score-label", "s", "--", "--units-table", "u.tsv", "--truth-cells", "c.tsv")$status == 1L && sj("tables", "--fc-label", "x", "--score-label", "..", "--", "--units-table", "u.tsv", "--truth-cells", "c.tsv")$status == 1L, "audit C1 MUTATION: the job submitter refuses a run label or a score label `..`")
r_s9 <- sh("l1e_fc_submit.sh", c("forecast", "t.tsv", sub_ok, "--map", "m.tsv")); ok(r_s9$status == 1L, "submit: --map belongs to the units step only")
ok(sj("bogus", "--fc-label", "x", "--", "a")$status == 1L && sj("repro", "--fc-label", "x", "--", "--tasks", "t.tsv")$status == 1L && sj("tables", "--fc-label", "x/y", "--score-label", "s", "--", "--units-table", "u.tsv")$status == 1L, "job submit: an unknown mode, a missing --score-label and a label with a slash are refused")
ok(sj("make-tasks", "--fc-label", "x", "--", "--baseline", "../a.tsv", "--d4", "b", "--ol1b", "c", "--ol1c-map", "d")$status == 1L && sj("make-tasks", "--fc-label", "x", "--", "--baseline", "/a.tsv", "--d4", "b", "--ol1b", "c", "--ol1c-map", "d")$status == 1L, "job submit: a path with .. or an absolute path is refused")
ok(sj("make-tasks", "--fc-label", "x", "--", "--baseline", "a", "--d4", "b", "--ol1b", "c")$status == 1L && sj("check-only", "--fc-label", "x", "--", "--baseline", "a", "--d4", "b", "--ol1b", "c", "--ol1c-map", "d", "--bogus", "e")$status == 1L, "job submit: a missing required argument and an unknown argument are refused")
ok(sj("tables", "--fc-label", "x", "--score-label", "s", "--", "--label", "z", "--units-table", "u", "--truth-cells", "c")$status == 1L && sj("make-tasks", "--fc-label", "x", "--", "--check-only", "--baseline", "a", "--d4", "b", "--ol1b", "c", "--ol1c-map", "d")$status == 1L, "job submit: --label and --check-only are not for ARGS (the mode and the labels are options of the submitter)")
txt <- paste(readLines(file.path(study, "hpc", "l1e_fc_submit.sh")), collapse = "\n"); txt_j <- paste(readLines(file.path(study, "hpc", "l1e_fc_job_submit.sh")), collapse = "\n"); txt_a <- paste(readLines(file.path(study, "hpc", "l1e_fc_array_task.sh")), collapse = "\n")
ok(grepl("--qos=xxlarge", txt, fixed = TRUE) && grepl("--qos=small", txt, fixed = TRUE) && grepl("submit_hourly_add_hours", txt, fixed = TRUE) && !grepl("%[0-9]", sub("%A_%a", "", txt)) && grepl("PROVISIONAL", txt, fixed = TRUE) && grepl("kn_static_check.sh", txt, fixed = TRUE) && grepl("kn_split_guard_check.R", txt, fixed = TRUE), "submit: qos xxlarge, one add-hours monitor in qos small, no throttle, a provisional table refused, both static checks")
ok(grepl("--qos=xxlarge", txt_j, fixed = TRUE) && grepl("submit_hourly_add_hours", txt_j, fixed = TRUE) && grepl("never run on a login", paste(readLines(file.path(study, "hpc", "l1e_fc_job.sh")), collapse = "\n"), fixed = TRUE) && grepl("KN_SUPERSEDE", txt_a, fixed = TRUE), "job scripts: compute-node jobs with a monitor; the array task refuses KN_SUPERSEDE=1")
ok(!any(grepl("rm -rf|mv |ln -s|setwd\\(", c(readLines(file.path(study, "hpc", "l1e_fc_submit.sh")), readLines(file.path(study, "hpc", "l1e_fc_array_task.sh")), readLines(file.path(study, "hpc", "l1e_fc_job.sh")), readLines(file.path(study, "hpc", "l1e_fc_job_submit.sh"))))), "no rm -rf, no mv, no symlink in the HPC scripts")

cat("== 9. static checks of this stage's files ==\n")
own_files <- c("R/kn_l1e_fc_lib.R", "R/kn_l1e_fc_plugins.R", "R/kn_l1e_fc_task.R", "R/kn_l1e_fc_make_tasks.R", "R/kn_l1e_fc_units.R", "R/kn_l1e_fc_score.R", "R/tests/test_kn_l1e_fc.R",
               "hpc/l1e_fc_submit.sh", "hpc/l1e_fc_prep.sh", "hpc/l1e_fc_array_task.sh", "hpc/l1e_fc_job_submit.sh", "hpc/l1e_fc_job.sh")
o1 <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, own_files)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o1, "status")) && any(grepl("clean", o1)), sprintf("scripts/kn_static_check.sh is clean on this stage's files (%s)", utils::tail(o1, 1)))
o2 <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_split_guard_check.R"), file.path(study, own_files[grepl("\\.R$", own_files)])), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o2, "status")) && any(grepl("0 do not", o2)) && any(grepl("scanned 7 R file", o2)), sprintf("R/kn_split_guard_check.R: every reading script calls the guard (%s)", utils::tail(o2, 1)))
fin <- readLines(file.path(study, "R", "kn_l1e_fc_lib.R"))
ok(!any(grepl("readRDS\\(|readLines\\(|read\\.delim|read\\.table|read\\.csv|fread\\(|scan\\(", sub("#.*$", "", fin))), "the library reads no file (no reader call in R/kn_l1e_fc_lib.R)")
ok(!any(grepl("kn_l1e_toy|D1e_FORM|results_local", c(readLines(file.path(study, "R", "kn_l1e_fc_lib.R")), readLines(file.path(study, "R", "kn_l1e_fc_score.R"))))), "no use of the other agent's files (R/kn_l1e_toy.R, design/D1e_FORM*, results_local/l1e_toy)")

finish()
