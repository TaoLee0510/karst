# L2D-S6 change (begin; replaces lines 1-8 of the original)
# kn_l2d_s6_fc_lib.R -- pure functions of the forecast side of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 14.4, 15.1, 15.2, 15.3;
# PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 6.3, 6.5, 13). A MARKED COPY of R/kn_l2d_fc_lib_Ver2.R (stage 4's forecast library, sha256
# b7ccf55781776b6a0806a6b9f6660319926c447d7f3aaed45239f71213ee7f15, the version in force: stage-4 code set in force v3). Every change is marked `L2D-S6 change` (one line, or a block between
# `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is the original's. The form is an argument here (review R5): the variants are F-L2d-U3, F-L2d-U4a, F-L2d-U4b (rule (a) of D4, the rule of
# record) and, beside, F-L2d-U3-xb, F-L2d-U4a-xb, F-L2d-U4b-xb (the second export under rule (b), Tao at S-6a 2026-12-20: run beside), and F-L2d-U0 for item R; stage 4's F-L2d-U2 is read only, as a member.
# This file reads no file and runs no engine. It sources ONE file of O-L1e, R/kn_l1e_fc_lib.R (code only, as the original does), and uses from it, as they are, the functions the original used.
# L2D-S6 change (end)
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R (KR2, ids), R/kn_measures.R (km_*), R/kn_forecast_measures.R (fm_*), R/kn_e4_lib.R (KE4, ke4_*), R/kn_e2_lib.R (KE2).
# Sections:  1 constants   2 names, ids, planned rows   3 task tables   4 identity (b), unit measures, map facts   5 the record of one data set and arm   6 row F (words, rows, sentences)
#            7 assembly of the tables   8 writers, the cells file, the protocol check
# Numbers of the note are cited as "N 9.3" (section 9.3 of design/D2d_STAGE4_r2.md).

if (!exists("KL1F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l1e_fc_lib.R"))

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------

# L2D-S6 change (begin; replaces lines 18-66 of the original: the constants of stage 6)
.kl2f_fit_members <- c("F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b")                                    # forecasts of the fits of the new forms, rule (a) of D4 (the rule of record)
.kl2f_xb_members <- c("F-L2d-U3-xb", "F-L2d-U4a-xb", "F-L2d-U4b-xb")                            # forecasts of the second export, rule (b), beside (U 15.3)
KL2F <- list(
  version = "L2d stage 6 forecast Ver1 (design/D2d_U3U4_r2.md 083f41fe)",
  note_sha256 = "083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27",
  rule_version = "D2d_U3U4_r2 14.4, 15.1 to 15.3",
  label_re = "^l2d_s6_[A-Za-z0-9_.-]+$",
  purpose = "L2d-s6-fc", purpose_units = "L2d-s6-fc-units", purpose_xb = "L2d-s6-fc-xb",
  s4_label = "l2d_s4_20261219", s4_label_re = "^l2d_s4_[A-Za-z0-9_.-]+$",                       # stage 4's label folder of record: its U2 forecasts and fits are read, never written (U 15.2)
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"), driver_groups = c("iso", "chr", "ctx"), bg_groups = c("bg-G", "bg-MG"),
  group_sets = list(pool3 = c("iso", "chr", "ctx"), iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG"),
  rates_main = c("lit1", "lit2", "lit3"), rate_r1 = "r1",
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3"),
  beta_default = 5e-5,
  # the forecast variants of stage 6 (U 15.2, 15.3): "F-" + the fit variant; none is a name of RECORD_SPEC 1
  forms = c("U3", "U4a", "U4b"),
  fit_members = .kl2f_fit_members, xb_members = .kl2f_xb_members, u2_member = "F-L2d-U2",
  fc_variants = c(.kl2f_fit_members, .kl2f_xb_members, "F-L2d-U0"),
  default_members = c("K0", "F-L2d-U0"),                                                   # the default member fixed at step 6.12 (U 14.4), by (data set, arm)
  fit_variant_of = c(`F-L2d-U3` = "L2d-U3", `F-L2d-U4a` = "L2d-U4a", `F-L2d-U4b` = "L2d-U4b", `F-L2d-U3-xb` = "L2d-U3-xb", `F-L2d-U4a-xb` = "L2d-U4a-xb", `F-L2d-U4b-xb` = "L2d-U4b-xb",
                     `F-L2d-U0` = "default", `F-L2d-U2` = "L2d-U2"),
  fit_id_end = c(`F-L2d-U3` = "__L2d-U3", `F-L2d-U4a` = "__L2d-U4a", `F-L2d-U4b` = "__L2d-U4b", `F-L2d-U3-xb` = "__L2d-U3-xb", `F-L2d-U4a-xb` = "__L2d-U4a-xb", `F-L2d-U4b-xb` = "__L2d-U4b-xb",
                 `F-L2d-U0` = "__default", `F-L2d-U2` = "__L2d-U2"),
  members = c("default", .kl2f_fit_members, .kl2f_xb_members, "F-L2d-U2", "N", "T", "NC"),
  baseline = "default",
  # the pairs of the cells: a member against the default member (the three rows F; U2 and the -xb members beside) and the direct comparisons (D only, no word): U3 - U2, U4a - U3, U4b - U4a (U 6.5) and (b) - (a) per form (15.3)
  pairs = data.frame(first = c(.kl2f_fit_members, "F-L2d-U2", .kl2f_xb_members, "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b", .kl2f_xb_members),
                     baseline = c(rep("default", 7L), "F-L2d-U2", "F-L2d-U3", "F-L2d-U4a", .kl2f_fit_members),
                     kind = c(rep("vs_default", 7L), rep("direct", 6L)), stringsAsFactors = FALSE),
  generators = c("abm_alfak", "abm_karst"), horizons = c(11, 26, 70),
  tables = c(repro = "tasks_l2d_s6_fc_repro.tsv", fc = "tasks_l2d_s6_fc_fc.tsv", probe = "tasks_l2d_s6_fc_probe.tsv", u0 = "tasks_l2d_s6_fc_u0.tsv", units = "tasks_l2d_s6_fc_units.tsv",
             xb = "tasks_l2d_s6_fc_xb.tsv", xbprobe = "tasks_l2d_s6_fc_xbprobe.tsv"),
  manifest = "tasks_l2d_s6_fc_manifest.tsv",
  gate_fc = "log/gate_l2d_s6_fc.txt", gate_xb = "log/gate_l2d_s6_xb.txt", gate_checks = "log/gate_l2d_s6_checks.txt", gated = c("fc", "u0"),
  repro_prefix = "karst_next|l2d|s6|repro|", probe_prefix = "karst_next|l2d|s6|probe|",
  # the counts of the plan (U 15.2, 16; amendment 6.3): 576 planned (data set, arm) rows (and the hng rows beside), the check set 30 rows (item R, the probes), 476 data sets
  expected = c(planned = 576L, repro = 30L, probe_form = 30L, units = 476L, main_datasets = 368L, main_units = 1104L),
  fail_share = 0.05, s6d_share = 0.05,
  # stage 3's strata (its selection table): `avg` is avg_core and avg_ext; the cells are (stratum set, arm, rate set) as code A's scorer has them (KSC$cells)
  strata_sets = list(avg = c("avg_core", "avg_ext"), avg_core = "avg_core", evt = "evt", bkg = "bkg", hng = "hng"),
  mirror_names = c("l2d_s6_fc_cells", "l2d_s6_fc_rowF", "l2d_s6_fc_position", "l2d_s6_fc_fig2d", "l2d_s6_fc_mapfacts", "l2d_s6_fc_counts", "l2d_s6_fc_identity", "l2d_s6_fc_diff"),
  main_reading = "main",
  status_pending = c("oom", "cancelled", "active", "not_submitted"),
  status_final = c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal"),
  default_arm_caveat = paste("In the default arm the true-landscape forecast runs at the population's own rate and the two members at 5e-5.",
                             "The headroom here therefore holds the gap of the rate as well as of the landscape, the margin is wider than in the main cell, and `none` is easier to reach.")
)
# The cells (U 14.4, 6.5): the nine (stratum set, arm, rate set) cells of code A's scorer, and on the main cell the splits by group and by horizon
KL2F$cells <- data.frame(
  set = c("avg", "avg", "avg", "avg", "avg_core", "avg_core", "evt", "bkg", "hng", rep("avg", 6L)),
  arm = c(rep("oracle", 5L), "default", rep("oracle", 3L), rep("oracle", 6L)),
  rate_set = c("lit1-3", "lit1", "lit2", "lit3", "lit1-3", "lit1-3", "lit1-3", "lit1-3", "lit1-3", rep("lit1-3", 6L)),
  split_by = c(rep("none", 9L), rep("group", 3L), rep("horizon", 3L)),
  level = c(rep("all", 9L), "iso", "chr", "ctx", "11", "26", "70"), stringsAsFactors = FALSE)
# The readings of row F (U 6.5): reading name, and the cell it reads
KL2F$readings <- data.frame(
  reading = c("main", "lit1", "lit2", "lit3", "core_oracle", "default_arm", "evt", "bkg", "hng", "iso", "chr", "ctx", "h11", "h26", "h70"),
  set = KL2F$cells$set, arm = KL2F$cells$arm, rate_set = KL2F$cells$rate_set, split_by = KL2F$cells$split_by, level = KL2F$cells$level, stringsAsFactors = FALSE)
KL2F$readings$main <- KL2F$readings$reading == "main"
KL2F$main_cell <- list(set = "avg", arm = "oracle", rate_set = "lit1-3", split_by = "none", level = "all", measure = "log_score")
# L2D-S6 change (end)

`%||%` <- function(a, b) if (is.null(a)) b else a

# A defect of stage 6's forecast code or inputs; `stop` names the stop of the plan that it is ("S-6b" .. "S-6d"), or NULL.   # L2D-S6 change
kl2f_defect <- function(msg, stop = NULL)
  base::stop(structure(class = c("kl2f_defect", "kl1f_defect", "error", "condition"), list(message = if (is.null(stop)) msg else sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kl2f_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KL2F$label_re, x)

# ---- 2. Names, ids, planned rows -------------------------------------------------------------------------------------------

# The arm key of a record (RECORD_SPEC 1): both at r1 (and always for the true-landscape reference), else the arm. `arm` may already be "both".
kl2f_arm_key <- function(arm, rate_id, method = "karst") ifelse(arm == "both", "both", kn_run2_arm_key(ifelse(arm == "both", "default", arm), rate_id, method))
kl2f_fit_id <- function(dataset_id, arm, rate_id, variant) kn_run2_fit_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), variant)
kl2f_fc_id <- function(dataset_id, arm, rate_id, fc_variant) kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), fc_variant)
# package E's records (N 9.1): K0 = the forecast of the stored default fit (variant none); N the neutral forecast; T the true-landscape forecast (the same record for every arm)
kl2f_e_fc_id <- function(dataset_id, arm, rate_id, member) {
  switch(member,
         K0 = kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), "none"),
         N = kn_run2_fc_id(dataset_id, "ref_neutral", kl2f_arm_key(arm, rate_id, "ref_neutral"), "none"),
         T = kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"),
         stop("not a package E member: ", member, call. = FALSE))
}
kl2f_e_method <- function(member) c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[member]]
kl2f_units_id <- function(dataset_id) paste0(dataset_id, "__l2d_s6_fc_units")   # L2D-S6 change
kl2f_units_file <- function(root, rate_id, dataset_id) file.path(root, "fc_units", rate_id, paste0(kl2f_units_id(dataset_id), ".rds"))
kl2f_score_file <- function(run2_root, member, rate_id, forecast_id) file.path(run2_root, "scores", kl2f_e_method(member), rate_id, paste0(forecast_id, "__score.rds"))
kl2f_target_file <- function(run2_root, rate_id, dataset_id) file.path(run2_root, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))
# the forecast rate of a row (N 9.1): oracle the population's own rate; default and both 5e-5
kl2f_beta_row <- function(arm, beta_own) ifelse(arm == "oracle", beta_own, KL2F$beta_default)
# The arms of a data set: oracle and default at lit1 to lit3, both at r1
kl2f_arms_of <- function(rate_id) if (identical(rate_id, "r1")) "both" else c("oracle", "default")

# L2D-S6 change (begin; replaces lines 99-120 of the original: the planned rows of stage 6)
# The planned (data set, arm) rows of stage 6 (amendment 6.1, 7: step 6.10; U 15.2), from the two fit task tables of code A that hold the new forms: `first` = the check table (tasks_l2d_s6_check.tsv: the check set's rows,
# five variants each), `fit` = the pilot table (tasks_l2d_s6_pilot.tsv: three variants each, and the hng rows). A (data set, arm) is planned when its L2d-U3 row is in one of the two; its L2d-U4a and L2d-U4b rows must be in the
# same table (a difference is a stop S-6b). `frame`: data frame dataset_id, base_id, group, rate_id (the kept data sets of stage 1). One row per planned pair: the id fields, n_tp, beta_own, arm, group, fit_id (the L2d-U3
# fit's id), fit_table ("check" or "pilot") and in_check.
kl2f_planned <- function(first, fit, frame) {
  need <- c(KR2$id_fields, "kind", "method", "variant", "arm", "n_tp", "beta_own", "beta_fit", "row_id")
  for (nm in c("first", "fit")) { t <- get(nm); miss <- setdiff(need, names(t)); if (length(miss)) kl2f_defect(sprintf("the %s table lacks: %s", nm, paste(miss, collapse = ", ")), "S-6b") }
  both <- rbind(cbind(first[, need], fit_table = rep("check", nrow(first)), stringsAsFactors = FALSE), cbind(fit[, need], fit_table = rep("pilot", nrow(fit)), stringsAsFactors = FALSE))
  if (!nrow(both)) kl2f_defect("no planned fit rows", "S-6b")
  if (!all(both$kind == "fit" & both$method == "karst")) kl2f_defect("a row of the fit tables is not a karst fit row", "S-6b")
  if (anyDuplicated(both$row_id)) kl2f_defect(sprintf("a fit id is in two fit tables: %s", both$row_id[duplicated(both$row_id)][1L]), "S-6b")
  x <- both[both$variant == "L2d-U3", , drop = FALSE]
  if (!nrow(x)) kl2f_defect("no planned L2d-U3 fit rows", "S-6b")
  kx <- paste(x$dataset_id, x$arm, x$fit_table)
  for (v in c("L2d-U4a", "L2d-U4b")) if (!all(kx %in% paste(both$dataset_id, both$arm, both$fit_table)[both$variant == v])) kl2f_defect(sprintf("a planned (data set, arm) has no %s row in its table", v), "S-6b")
  if (!all(x$split == "development")) kl2f_defect("a planned row is not a development row")
  m <- match(x$dataset_id, frame$dataset_id)
  if (anyNA(m)) kl2f_defect(sprintf("%d planned data set(s) are not in the frame (first: %s)", sum(is.na(m)), x$dataset_id[is.na(m)][1L]), "S-6b")
  if (!all(as.character(frame$rate_id[m]) == x$rate_id) || !all(as.character(frame$base_id[m]) == as.character(x$base_seed))) kl2f_defect("the frame's rate or base of a planned data set differs from its fit row's", "S-6b")
  x$group <- as.character(frame$group[m]); x$fit_id <- x$row_id
  if (!all(x$group %in% KL2F$groups)) kl2f_defect("a planned data set has a group outside the five", "S-6b")
  ok_arm <- ifelse(x$rate_id == "r1", x$arm == "both", x$arm %in% c("oracle", "default"))
  if (!all(ok_arm)) kl2f_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)", "S-6b")
  if (!all(x$fit_id == kl2f_fit_id(x$dataset_id, x$arm, x$rate_id, "L2d-U3"))) kl2f_defect("a fit id is not the U3 fit id of its data set and arm", "S-6b")
  x$in_check <- x$fit_table == "check"
  x <- x[order(x$dataset_id, x$arm, method = "radix"), c(KR2$id_fields, "n_tp", "beta_own", "arm", "group", "fit_id", "fit_table", "in_check"), drop = FALSE]; rownames(x) <- NULL
  x
}
# The fit root of a forecast row's variant (U 15.2, 15.3): the new forms' fits and the export records of the -xb variants lie under the stage-6 label folder `fc_root`; F-L2d-U0 reads package E's `out_root`; anything else stops.
kl2f_fit_root <- function(variant, fc_root, out_root) {
  if (variant %in% c(KL2F$fit_members, KL2F$xb_members)) fc_root else if (identical(variant, "F-L2d-U0")) out_root else stop(sprintf("no fit root for variant %s", variant), call. = FALSE)
}
# TRUE where the karyotype label (copy numbers joined by `.`) has every copy number inside the fitted set `levels` (the p x 2 matrix of the lowest and highest copy number of each chromosome); NA when `levels` is NULL.
kl2f_in_set <- function(labels, levels) {
  if (is.null(levels)) return(rep(NA, length(labels)))
  lv <- matrix(as.integer(levels), ncol = 2L)
  vapply(as.character(labels), function(l) { cn <- as.integer(strsplit(l, ".", fixed = TRUE)[[1L]]); length(cn) == nrow(lv) && all(cn >= lv[, 1L] & cn <= lv[, 2L]) }, NA, USE.NAMES = FALSE)
}
# The strata of a (data set, arm) from stage 3's selection table (columns dataset_id, stratum, arms: a comma list) and the hng list (column dataset_id; the oracle arm): the names, sorted, joined by `;`.
# The arm `both` (r1) is in a stratum when any arm is.
kl2f_strata_of <- function(sel, dataset_id, arm, hng = NULL) {
  arms_of_row <- strsplit(sel$arms, ",", fixed = TRUE)
  want <- if (identical(arm, "both")) c("oracle", "default", "both") else arm
  s <- sel$stratum[sel$dataset_id == dataset_id & vapply(arms_of_row, function(z) any(want %in% z), NA)]
  if (!is.null(hng) && arm %in% c("oracle", "both") && dataset_id %in% hng$dataset_id) s <- c(s, "hng")
  paste(sort(unique(s), method = "radix"), collapse = ";")
}
# TRUE where a `;`-joined strata text holds a stratum of the set (`avg` is avg_core or avg_ext).
.kl2f_set_has <- function(strata, set) {
  want <- KL2F$strata_sets[[set]]
  vapply(strsplit(ifelse(is.na(strata), "", strata), ";", fixed = TRUE), function(z) any(z %in% want), NA)
}
# The short name of a member in a key and in a table: F-L2d-U3 -> U3, F-L2d-U3-xb -> U3xb, default -> U0.
kl2f_token <- function(member) ifelse(member == "default", "U0", sub("-xb$", "xb", sub("^F-L2d-", "", member)))
# L2D-S6 change (end)

# N 9.3: the draw. `elig`: data frame dataset_id, group, rate_id, arm. Per cell (group, rate_id, arm) the first `n` in radix order of the hex digits of sha256(prefix + group|rate_id|arm|dataset_id).
# Returns list(sample = rows with rank and hash, cells = every cell with the count of eligible rows and of rows taken). The 35 cells are the five groups x (lit1..lit3 in oracle and default, r1 in both).
kl2f_cells_of_draw <- function() {
  g <- KL2F$groups
  x <- rbind(expand.grid(group = g, rate_id = KL2F$rates_main, arm = c("oracle", "default"), stringsAsFactors = FALSE),
             data.frame(group = g, rate_id = "r1", arm = "both", stringsAsFactors = FALSE))
  x <- x[order(match(x$group, g), match(x$rate_id, c(KL2F$rates_main, "r1")), match(x$arm, c("oracle", "default", "both")), method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
kl2f_draw <- function(elig, prefix, n) {
  cells <- kl2f_cells_of_draw()
  elig$hash <- if (nrow(elig)) vapply(seq_len(nrow(elig)), function(i)
    digest::digest(enc2utf8(paste0(prefix, elig$group[i], "|", elig$rate_id[i], "|", elig$arm[i], "|", elig$dataset_id[i])), algo = "sha256", serialize = FALSE), "") else character(0)
  out <- list(); cells$n_eligible <- 0L; cells$n_taken <- 0L
  for (i in seq_len(nrow(cells))) {
    e <- elig[elig$group == cells$group[i] & elig$rate_id == cells$rate_id[i] & elig$arm == cells$arm[i], , drop = FALSE]
    e <- e[order(e$hash, method = "radix"), , drop = FALSE]
    k <- e[seq_len(min(n, nrow(e))), , drop = FALSE]
    cells$n_eligible[i] <- nrow(e); cells$n_taken[i] <- nrow(k)
    if (nrow(k)) { k$rank <- seq_len(nrow(k)); out[[length(out) + 1L]] <- k }
  }
  list(sample = if (length(out)) do.call(rbind, out) else elig[0, , drop = FALSE], cells = cells)
}
kl2f_repro_set <- function(elig, n = KL2F$n_repro) kl2f_draw(elig, KL2F$repro_prefix, n)
kl2f_probe_set <- function(elig, n = KL2F$n_probe) kl2f_draw(elig, KL2F$probe_prefix, n)

# ---- 3. Task tables ---------------------------------------------------------------------------------------------------------

.kl2f_task_cols <- c(.kn_run2_cols, "fit_variant", "group")

# Forecast rows of one stage-6 variant on the planned (data set, arm) rows `ds` (kl2f_planned form). Oracle rows: oracle arm (beta_own); default and r1 rows: default arm (5e-5).   # L2D-S6 change
kl2f_rows <- function(ds, variant, purpose = if (variant %in% KL2F$xb_members) KL2F$purpose_xb else KL2F$purpose) {   # L2D-S6 change
  if (!nrow(ds)) return(NULL)
  if (!(variant %in% KL2F$fc_variants)) kl2f_defect(sprintf("not a stage-6 forecast variant: %s", variant))   # L2D-S6 change
  fv <- KL2F$fit_variant_of[[variant]]
  one <- function(d, arm) if (nrow(d)) kn_run2_rows(d, "forecast", purpose, "karst", arm, variant, fit_variant = fv) else NULL
  x <- do.call(rbind, list(one(ds[ds$arm %in% c("default", "both"), , drop = FALSE], "default"), one(ds[ds$arm == "oracle", , drop = FALSE], "oracle")))
  x$fit_variant <- fv; x$group <- ds$group[match(x$dataset_id, ds$dataset_id)]
  x[, .kl2f_task_cols]
}
# The finished table (task numbers 1..n, ids checked by the runner's own kn_run2_finish) and its checks.
kl2f_finish <- function(rows, kind) {
  x <- kn_run2_finish(Filter(Negate(is.null), rows))
  x <- x[, .kl2f_task_cols]
  kl2f_check_task_table(x, kind)
  x
}
# L2D-S6 change (begin; replaces lines 169-186 of the original: the checks of a stage-6 forecast task table, per kind)
# The checks of a stage-6 forecast task table (U 15.2, 15.3); `kind` is the table's kind: repro and u0 (variant F-L2d-U0, package E's fit root), fc and probe (the three variants of the new forms, purpose L2d-s6-fc),
# xb and xbprobe (the three -xb variants, purpose L2d-s6-fc-xb).
kl2f_check_task_table <- function(x, kind) {
  want_v <- switch(kind, repro = , u0 = "F-L2d-U0", fc = , probe = KL2F$fit_members, xb = , xbprobe = KL2F$xb_members, kl2f_defect(sprintf("unknown table kind %s", kind)))
  want_p <- if (kind %in% c("xb", "xbprobe")) KL2F$purpose_xb else KL2F$purpose
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == "karst" & x$purpose == want_p)) kl2f_defect(sprintf("a row is not a stage-6 forecast row (kind forecast, method karst, purpose %s)", want_p))
  if (!all(x$variant %in% want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", kind, paste(want_v, collapse = ", ")))
  if (!all(x$fit_variant == unname(KL2F$fit_variant_of[x$variant])) || !all(endsWith(x$fit_ids, unname(KL2F$fit_id_end[x$variant])))) kl2f_defect(sprintf("a fit id of the %s table does not end as its variant's fit does (__L2d-U3, __L2d-U4a, __L2d-U4b, the same with -xb, or __default)", kind))
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")
  if (!all(ifelse(x$rate_id == "r1", x$arm == "both", x$arm %in% c("oracle", "default")))) kl2f_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, "karst", x$arm, x$variant))) kl2f_defect("a row id is not the forecast id of its variant")
  if (!all(x$fit_ids == kn_run2_fit_id(x$dataset_id, "karst", x$arm, x$fit_variant))) kl2f_defect("a row's fit id is not the fit of its variant")
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")
  br <- kl2f_beta_row(x$arm, x$beta_own)
  if (!all(abs(x$beta_fit - br) <= 1e-12 * br) || !all(abs(x$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a beta is not the row's forecast rate (oracle: the own rate; default and both: 5e-5)")
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}
# L2D-S6 change (end)
# L2D-S6 change (begin; replaces lines 187-197 of the original: the probe table and the xb probe table are taken from their parent table)
# The probe table (U 15.2): rows taken from the fc table (kind probe) or from the xb table (kind xbprobe), equal to their rows in every column but `task` (asserted); `task` runs 1..n.
kl2f_probe_table <- function(src, ids, kind = "probe") {
  p <- src[src$row_id %in% ids, , drop = FALSE]
  if (length(ids) != nrow(p)) kl2f_defect(sprintf("a probe row is not a row of the %s table", if (kind == "xbprobe") "xb" else "fc"))
  p <- p[match(ids, p$row_id), , drop = FALSE]; p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  m <- src[match(p$row_id, src$row_id), setdiff(names(src), "task"), drop = FALSE]; rownames(m) <- NULL
  if (!identical(m, p[, setdiff(names(p), "task"), drop = FALSE]) && !isTRUE(all.equal(m, p[, setdiff(names(p), "task"), drop = FALSE], check.attributes = FALSE)))
    kl2f_defect("a probe row differs from its parent row in a column other than task")
  kl2f_check_task_table(p, kind)
  p
}
# L2D-S6 change (end)
# The units table: one row per data set of the pilot (one unit task each; N 9.2). `ds`: the data sets (id fields, n_tp, beta_own, group, in_pilot, dm_oracle, dm_default, dm_both).   # L2D-S6 change
kl2f_units_table <- function(ds) {
  d <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]
  d <- d[!duplicated(d$dataset_id), , drop = FALSE]
  # L2D-FC fix1 (finding 1): the columns dm_oracle, dm_default, dm_both hold the default member fixed at step 4.10 for each arm of the data set (K0 or F-L2d-U0; empty where the data set has no such arm)
  out <- data.frame(task = seq_len(nrow(d)), chunk = seq_len(nrow(d)), row_id = kl2f_units_id(d$dataset_id), kind = "units", purpose = KL2F$purpose_units,
                    d[, c(KR2$id_fields, "n_tp", "beta_own", "group", "in_pilot", "dm_oracle", "dm_default", "dm_both", "strata_oracle", "strata_default", "strata_both")], stringsAsFactors = FALSE)   # L2D-S6 change
  if (anyDuplicated(out$row_id)) kl2f_defect("duplicate units row id")
  if (!all(out$split == "development")) kl2f_defect("a row of the units table is not development")
  rownames(out) <- NULL
  out
}
# The manifest of the five forecast tables (the form the submit script reads: role, file, sha256). `old`: the manifest so far or NULL; `new`: rows to add or replace (same form).
kl2f_manifest_update <- function(old, new) {
  cols <- c("role", "file", "sha256")
  if (!is.null(old) && nrow(old)) { old <- old[, cols]; keep <- !(paste(old$role, old$file) %in% paste(new$role, new$file)) & old$role != "provisional"; old <- old[keep, , drop = FALSE] } else old <- NULL
  x <- rbind(old, new[, cols], data.frame(role = "provisional", file = "no", sha256 = "NA", stringsAsFactors = FALSE))
  rownames(x) <- NULL
  x
}

# ---- 4. Identity (b), unit measures, map facts ------------------------------------------------------------------------------

# N 9.4 (b): the forecast rate equal in both members and equal to the row's (relative 1e-12); engine settings, 5 replicates, test_override FALSE, the abm seeds, the build, and the parent of both
# members and of T. NA when a member has no engine (a recorded outcome: the pair is not evaluable, not a difference). `beta_row`: the row's forecast rate.
kl2f_id_b <- function(x, y, d, beta_row, parent_x, parent_y, parent_T, T_done = TRUE) {   # L2D-FC fix1 (finding 2): T_done
  if (is.null(x$engine) || is.null(y$engine)) return(list(ok = NA, reason = ""))
  bad <- character(0)
  if (!identical(x$beta_forecast, y$beta_forecast) || !isTRUE(abs(x$beta_forecast - beta_row) <= 1e-12 * beta_row)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(x$engine$settings, y$engine$settings) || !identical(x$engine$settings, KE2$abm) ||
      !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) || !identical(as.integer(y$engine$replicates), KL1F$engine_replicates) ||
      !identical(x$engine$test_override, FALSE) || !identical(y$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  if (!identical(x$engine$abm_seeds, y$engine$abm_seeds) || !identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")
  if (!identical(x$engine$build$build_id, y$engine$build$build_id)) bad <- c(bad, "b4: engine build")
  # L2D-FC fix1 (begin; finding 2): the parent of T is compared only when T is a completed record; without T the two members are compared with each other (T is then a lost unit of the cell, not a failure of the pair)
  if (!(identical(parent_x, parent_y) && !is.na(parent_x) && (!isTRUE(T_done) || identical(parent_x, parent_T)))) bad <- c(bad, "b5: parent")
  # L2D-FC fix1 (end)
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))
}

# The unit rows of one record against the target (N 9.5; E1 6): the checks of the scorer, then package E's ke4_units_of_run. `run` NULL = no change. Returns a data frame by horizon.
# Written anew: kl1f_units_of stops on a variant outside stage F's and package E's lists, so on F-L2d-U2.
kl2f_units_of <- function(run, target, scored, no_target = NULL, w1 = kl1f_w1) {
  hz <- KE4$horizons
  blank <- function(status, scored_h) {
    u <- data.frame(horizon = hz, scored = scored_h, status = status, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) u[[v]] <- NA_real_
    u$w1_failed <- NA; u$truth_out_share <- NA_real_
    u
  }
  if (!is.null(no_target)) return(blank(no_target, NA))
  if (!is.null(run)) {
    if (!(run$variant %in% c(KL2F$fc_variants, KL2F$u2_member) || run$variant %in% fm_rules$variants)) kl2f_defect(paste("unknown variant in a record:", run$variant))   # L2D-S6 change
    r2 <- run; if (run$variant %in% c(KL2F$fc_variants, KL2F$u2_member)) r2$variant <- "none"   # L2D-S6 change
    d <- ke4_run_defect(r2, target$U)
    if (nzchar(d)) kl2f_defect(paste0(run$dataset_id, ": ", d))
  }
  th <- ke4_target_horizons(target)
  ke4_units_of_run(run, th$target, th$scored, w1 = w1)
}
kl2f_units_of_missing <- function(scored, why = "missing") {
  u <- data.frame(horizon = KE4$horizons, scored = unname(scored), status = why, stringsAsFactors = FALSE)
  for (v in KE4$unit_values) u[[v]] <- NA_real_
  u$w1_failed <- NA; u$truth_out_share <- NA_real_
  u
}

# L2D-S6 change (begin; replaces lines 266-292 of the original: T-f, the facts are written inside the domain, outside it within the fitted set, and outside the fitted set)
# U 14.4 T-f and 15.3: the facts of two maps of one pair (x: a member, y: the member it is read against). Over the karyotypes both maps hold: inside the fit's domain (in_domain, asserted identical in both maps), outside
# the domain but within the fitted set `levels` (the p x 2 matrix of the lowest and highest copy number per chromosome, from the fit record, NULL when unknown), and outside the fitted set; and outside the domain as a whole (the
# original's `out`). For each class: the number, the share of values that differ, the largest absolute difference and the largest difference relative to the largest absolute value of y. NA when a map is missing or the karyotypes differ.
kl2f_map_facts <- function(x, y, levels = NULL) {
  cls <- c("in", "out_in", "out_out", "out")
  na <- list(n_map = NA_integer_, same_keys = NA, in_domain_equal = NA, map_identical = NA)
  for (k in cls) { na[[paste0("n_", k)]] <- NA_integer_; na[[paste0("share_diff_", k)]] <- NA_real_; na[[paste0("max_abs_", k)]] <- NA_real_; na[[paste0("max_rel_", k)]] <- NA_real_ }
  if (is.null(x$map) || is.null(y$map)) return(na)
  kx <- as.character(x$map$k); ky <- as.character(y$map$k)
  out <- na; out$n_map <- length(kx)
  out$same_keys <- identical(kx, ky)
  if (!out$same_keys) return(out)
  dx <- x$map$in_domain; dy <- y$map$in_domain
  out$in_domain_equal <- !is.null(dx) && !is.null(dy) && identical(as.logical(dx), as.logical(dy))
  mx <- as.numeric(x$map$mean); my <- as.numeric(y$map$mean)
  out$map_identical <- identical(mx, my)
  if (!isTRUE(out$in_domain_equal)) return(out)
  dif <- mx != my; ab <- abs(mx - my)
  one <- function(sel) {
    if (!any(sel)) return(c(NA_real_, NA_real_, NA_real_))
    sc <- max(abs(my[sel]))
    c(mean(dif[sel]), max(ab[sel]), if (isTRUE(sc > 0)) max(ab[sel]) / sc else NA_real_)
  }
  d <- as.logical(dx); ins <- kl2f_in_set(kx, levels)
  sel <- list(`in` = d, out_in = !d & ins %in% TRUE, out_out = !d & ins %in% FALSE, out = !d)
  for (k in cls) {
    r <- one(sel[[k]])
    out[[paste0("n_", k)]] <- if (k %in% c("out_in", "out_out") && is.null(levels)) NA_integer_ else sum(sel[[k]])
    out[[paste0("share_diff_", k)]] <- r[1L]; out[[paste0("max_abs_", k)]] <- r[2L]; out[[paste0("max_rel_", k)]] <- r[3L]
  }
  out
}
# L2D-S6 change (end)

# ---- 5. The record of one data set and arm (the unit step's result) ------------------------------------------------------------

.kl2f_run_value <- function(info, item) if (is.null(info$run)) NA_character_ else kn_run2_record_value(info$run, item)

# L2D-S6 change (begin; replaces lines 298-305 of the original: the places of the members of stage 6)
# The place a record must have (a record that claims another variant, method or arm is a defect). `arm`: the arm key of the pair (oracle, default or both).
kl2f_places <- function(arm, rate_id) {
  ak <- kl2f_arm_key(arm, rate_id)
  x <- list(K0 = c(method = "karst", variant = "none", arm = ak),
            N = c(method = "ref_neutral", variant = "none", arm = kl2f_arm_key(arm, rate_id, "ref_neutral")),
            T = c(method = "ref_true_landscape", variant = "none", arm = "both"))
  for (v in c("F-L2d-U0", KL2F$fit_members, KL2F$xb_members, KL2F$u2_member)) x[[v]] <- c(method = "karst", variant = v, arm = ak)
  x
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 307-371 of the original: the unit record with the three forms, their -xb members and stage 4's U2 member)
# One (data set, arm) of the unit step. Everything it needs is in memory; the script reads the files.
#   id      one-row data frame: dataset_id, base_id, group, condition_id, rate_id, generator, design_id, beta_own, in_pilot ("in" or "out"), strata (the `;`-joined strata of this arm; NA when not given)
#   arm     the arm key of this pair (oracle, default or both)
#   recs    named list of record infos (kl1f_done): K0, F-L2d-U0, F-L2d-U3, F-L2d-U4a, F-L2d-U4b, F-L2d-U3-xb, F-L2d-U4a-xb, F-L2d-U4b-xb, F-L2d-U2 (stage 4's, read only), N, T (NULL where absent).
#           An info is list(rec, status, result_sha, parent_sha, forecast_id, run)
#   fits    list(default, L2d-U3, L2d-U4a, L2d-U4b, L2d-U3-xb, L2d-U4a-xb, L2d-U4b-xb, L2d-U2), each list(id, sha_now, result_sha): the stored default fit, the new forms' fits, the export records, the U2 fit
#   target  the target record (NULL when none) and no_target its recorded reason; stored: package E's score units by member (K0, N, T)
# Returns members (one row per member and horizon), pair (one row per member against the default member: identity (a), (b), (c) and the map facts against it), facts (the map facts of a member against U2 and of an
# -xb member against its fit's member), item_d and item_s.
kl2f_unit_record <- function(id, arm, recs, fits, target, no_target = NULL, stored = list(), planned_default) {
  d <- id$dataset_id; rate <- id$rate_id
  # the default member is the one fixed at step 6.12 (K0 where it was completed and passed (a), else F-L2d-U0); the unit step does not choose it again
  if (missing(planned_default) || !(length(planned_default) == 1L && planned_default %in% KL2F$default_members)) kl2f_defect(sprintf("%s: the default member fixed at step 6.12 (K0 or F-L2d-U0) is not given", d))
  beta_row <- kl2f_beta_row(arm, id$beta_own)
  if (is.null(target) && is.null(no_target)) kl2f_defect(paste0(d, ": neither a target record nor its recorded reason"))
  th <- NULL
  if (is.null(no_target)) { th <- ke4_target_horizons(target); fm_check_target(th$target) }
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  places <- kl2f_places(arm, rate)
  for (nm in names(recs)) {
    info <- recs[[nm]]; if (!kl1f_done(info)) next
    rc <- info$rec; w <- places[[nm]]
    if (!identical(as.character(rc$dataset_id), d) || !identical(as.character(rc$method), w[["method"]]) || !identical(as.character(rc$variant), w[["variant"]]) || !identical(as.character(rc$arm), w[["arm"]]))
      kl2f_defect(sprintf("%s: the record of %s is not the record of its place (data set %s, method %s, variant %s, arm %s; wanted %s, %s, %s)", d, nm, rc$dataset_id, rc$method, rc$variant, rc$arm, w[["method"]], w[["variant"]], w[["arm"]]))
  }
  ida_k0 <- kl1f_id_a(recs[["K0"]], fits$default)
  ida_u0 <- kl1f_id_a(recs[["F-L2d-U0"]], fits$default)
  xm <- c(KL2F$fit_members, KL2F$xb_members, KL2F$u2_member)
  ida_x <- stats::setNames(lapply(xm, function(m) kl1f_id_a(recs[[m]], fits[[KL2F$fit_variant_of[[m]]]])), xm)
  # (a) is evaluated again on the member fixed at 6.12 and a failure is a defect (S-6d, U 14.4). A K0 chosen at 6.12 that is absent or fails now stops the task; a K0 that passes now but was replaced at 6.12 is not used (the
  # 6.12 member is). Only a planned F-L2d-U0 without a completed record leaves the default member missing (the class of N 9.7 says why; its units are `missing`).
  if (planned_default == "K0") {
    if (!kl1f_done(recs[["K0"]])) kl2f_defect(sprintf("%s: K0 was chosen as the default member at step 6.12 and has no completed record now", d), "S-6d")
    if (!isTRUE(ida_k0$ok)) kl2f_defect(sprintf("%s: K0 was chosen as the default member at step 6.12 and fails identity (a) now: %s", d, ida_k0$reason), "S-6d")
    default_src <- "E"; ida_default <- ida_k0
  } else if (kl1f_done(recs[["F-L2d-U0"]])) { default_src <- "L2d"; ida_default <- ida_u0
  } else { default_src <- NA_character_; ida_default <- list(ok = NA, reason = "a: the planned F-L2d-U0 has no completed record (its class, N 9.7)") }
  mem <- list(default = if (identical(default_src, "E")) list(info = recs[["K0"]], source = "K0") else if (identical(default_src, "L2d")) list(info = recs[["F-L2d-U0"]], source = "F-L2d-U0") else list(info = NULL, source = NA_character_))
  for (m in xm) mem[[m]] <- list(info = recs[[m]], source = m)
  mem$N <- list(info = recs[["N"]], source = "N"); mem$T <- list(info = recs[["T"]], source = "T"); mem$NC <- list(info = NULL, source = "NC")
  mem <- mem[KL2F$members]
  cache <- list()
  units_of_info <- function(info) {
    key <- info$forecast_id %||% paste(info$rec$method, info$rec$arm, info$rec$variant, sep = "|")
    if (!is.null(cache[[key]])) return(cache[[key]])
    u <- kl2f_units_of(info$rec, target, scored, no_target)
    cache[[key]] <<- u
    u
  }
  rows <- lapply(names(mem), function(m) {
    x <- mem[[m]]
    u <- if (m == "NC") kl2f_units_of(NULL, target, scored, no_target) else if (is.null(x$info) || !kl1f_done(x$info)) kl2f_units_of_missing(scored, "missing") else units_of_info(x$info)
    u$member <- m; u$source_member <- x$source %||% NA_character_
    u$forecast_id <- if (m == "NC") paste(d, "fc", "no_change", "both", "none", sep = "__") else if (is.null(x$info)) NA_character_ else x$info$forecast_id %||% NA_character_
    u$start_share <- if (m == "NC") 1 else if (!is.null(x$info) && kl1f_done(x$info)) as.numeric(x$info$rec$start_share) else NA_real_
    u
  })
  members <- do.call(rbind, rows); rownames(members) <- NULL
  pair <- do.call(rbind, lapply(xm, function(m) kl2f_pair_row(id, arm, beta_row, mem, recs, ida_default, ida_x[[m]], default_src, m)))
  facts <- kl2f_facts_rows(id, arm, mem)
  phys <- recs[intersect(c("K0", "F-L2d-U0", xm), names(recs))]
  item_d <- kl1f_item_d(lapply(phys, function(i) if (kl1f_done(i)) i$rec else NULL))
  item_s <- do.call(rbind, lapply(c("K0", "N", "T"), function(m) {
    info <- recs[[m]]
    rows <- if (kl1f_done(info) && !is.null(stored[[m]])) kl1f_item_s_rows(units_of_info(info), stored[[m]]) else NULL
    if (is.null(rows)) data.frame(member = m, record_present = kl1f_done(info), stored_present = !is.null(stored[[m]]), horizon = NA_real_, column = NA_character_, abs_diff = NA_real_, ours = NA_real_, stringsAsFactors = FALSE)
    else cbind(data.frame(member = m, record_present = TRUE, stored_present = TRUE, stringsAsFactors = FALSE), rows)
  }))
  list(id = id, arm = arm, members = members, scored = scored, pair = pair, facts = facts, item_d = item_d, item_s = item_s)
}
# The map facts of the comparisons beside the pair with the default member (U 14.4 T-f, 15.3): each new form against U2 (stage 4's record), each -xb member against its fit's member ((b) against (a)).
# One row per (member, versus) where both records are completed and hold maps; the fitted set is the one the forecast record carries (the fit's, copied by the forecast task).
kl2f_facts_rows <- function(id, arm, mem) {
  one <- function(m, v, label) {
    fx <- mem[[m]]$info; fy <- mem[[v]]$info
    if (!(kl1f_done(fx) && kl1f_done(fy))) return(NULL)
    f <- kl2f_map_facts(fx$rec, fy$rec, fx$rec$fit_info$levels)
    cbind(data.frame(dataset_id = id$dataset_id, group = id$group, rate_id = id$rate_id, arm = arm, strata = id$strata %||% NA_character_, member = m, versus = label, stringsAsFactors = FALSE), as.data.frame(f, stringsAsFactors = FALSE))
  }
  r <- c(lapply(KL2F$fit_members, function(m) one(m, KL2F$u2_member, "U2")), lapply(seq_along(KL2F$xb_members), function(i) one(KL2F$xb_members[i], KL2F$fit_members[i], "fit")))
  r <- Filter(Negate(is.null), r)
  if (!length(r)) NULL else { x <- do.call(rbind, r); rownames(x) <- NULL; x }
}
# L2D-S6 change (end)

.kl2f_q_same <- function(x, y, h) if (is.null(x) || is.null(y)) NA else identical(x$q[[h]], y$q[[h]])

# L2D-S6 change (begin; replaces lines 375-396 of the original: one pair row per member against the default member)
# The pair row of (member, default) (U 14.4; N 9.6). `ida_x`: identity (a) of the member's record against its fit.
kl2f_pair_row <- function(id, arm, beta_row, mem, recs, ida_default, ida_x, default_src, member) {
  fx <- mem[[member]]$info; fy <- mem[["default"]]$info
  row <- data.frame(dataset_id = id$dataset_id, base_id = id$base_id, group = id$group, rate_id = id$rate_id, arm = arm, strata = id$strata %||% NA_character_, member = member, default_source = default_src %||% NA_character_,
                    id_a = NA, id_b = NA, id_c = NA, reason = "", stringsAsFactors = FALSE)
  why <- character(0)
  a_ok <- c(ida_default$ok, if (kl1f_done(fx)) ida_x$ok)                       # NA entries are members that do not exist
  row$id_a <- if (any(a_ok %in% FALSE)) FALSE else if (kl1f_done(fx) && isTRUE(ida_default$ok) && isTRUE(ida_x$ok)) TRUE else NA
  if (isFALSE(ida_default$ok)) why <- c(why, ida_default$reason)
  if (kl1f_done(fx) && isFALSE(ida_x$ok)) why <- c(why, sub("^a:", "a (first member):", ida_x$reason))
  mf <- kl2f_map_facts(list(map = NULL), list(map = NULL))
  if (kl1f_done(fx) && kl1f_done(fy)) {
    x <- fx$rec; y <- fy$rec
    b <- kl2f_id_b(x, y, id$dataset_id, beta_row, fx$parent_sha, fy$parent_sha, recs[["T"]]$parent_sha %||% NA_character_, T_done = kl1f_done(recs[["T"]]))
    row$id_b <- b$ok; if (isFALSE(b$ok)) why <- c(why, b$reason)
    cc <- kl1f_id_c(x, y); row$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason)
    mf <- kl2f_map_facts(x, y, x$fit_info$levels)
    for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- .kl2f_q_same(x, y, h)
  } else for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- NA
  row$reason <- paste(why, collapse = "; ")
  cbind(row, as.data.frame(mf, stringsAsFactors = FALSE))
}
# L2D-S6 change (end)

# ---- 6. Row F (N 10) -----------------------------------------------------------------------------------------------------------

# N 10.1: the word of a cell. `st`: a cell row with n_base, D, D_low, D_high, gamma, gamma_low. Tested in this order; the first rule that holds gives the word:
# "no word" (fewer than 6 bases), "open" (gamma's lower end not above 0: no margin exists), "cost", "help", "none", "open".
kl2f_word <- function(st, margin = KL1F$margin) {
  if (!isTRUE(st$n_base >= KL1F$min_base) || !identical(as.character(st$status), "ok") || !isTRUE(is.finite(st$D_low))) return("no word")
  if (!isTRUE(st$gamma_low > 0)) return("open")
  m <- margin * st$gamma
  if (isTRUE(st$D < -m) && isTRUE(st$D_high < 0)) return("cost")
  if (isTRUE(st$D > m) && isTRUE(st$D_low > 0)) return("help")
  if (isTRUE(st$D_low >= -m) && isTRUE(st$D_high <= m)) return("none")
  "open"
}
.kl2f_num <- function(x) if (is.finite(x)) formatC(x, digits = 3, format = "g", width = 1L) else "NA"
.kl2f_where <- function(lo, hi) if (isTRUE(hi < 0)) "below 0" else if (isTRUE(lo > 0)) "above 0" else "across 0"
# The sentences of A 5.5, word for word (N 10.2); "x% of the headroom" is 100 * D / gamma with the interval of D* / gamma*.
kl2f_sentence <- function(row, st, reading = "", form = "U2") {   # L2D-S6 change
  d <- sprintf("%s [%s, %s]", .kl2f_num(st$D), .kl2f_num(st$D_low), .kl2f_num(st$D_high))
  # L2D-FC fix1 (begin; finding 10): `cost` states the fall as a positive size, with its interval [-D_high, -D_low]; x% of the headroom is 100 * D / gamma with the interval of D* / gamma* (N 10.2), for cost as its magnitude
  pctx <- function(r, lo, hi) if (isTRUE(is.finite(r))) sprintf("%s%% [%s%%, %s%%]", .kl2f_num(100 * r), .kl2f_num(100 * lo), .kl2f_num(100 * hi)) else "NA%"
  fall <- sprintf("%s [%s, %s]", .kl2f_num(-st$D), .kl2f_num(-st$D_high), .kl2f_num(-st$D_low))
  s <- switch(row,
    fail = sprintf("`%s` gives no forecast in %s%% of the cases where `U0` does. The forecast row is not read.", form, .kl2f_num(100 * st$share_no_forecast)),   # L2D-S6 change
    `open (counts)` = "Too little to tell.",
    cost = sprintf("`%s` costs in forecasts: the log score falls by %s nat per cell, which is %s of the headroom.", form, fall, pctx(-st$ratio, -st$ratio_high, -st$ratio_low)),   # L2D-S6 change
    help = sprintf("`%s` helps in forecasts on these simulations: %s, %s of the headroom. The simulator holds no general direction, so this is a property of its landscapes.", form, d, pctx(st$ratio, st$ratio_low, st$ratio_high)),   # L2D-S6 change
  # L2D-FC fix1 (end)
    none = "No material difference in forecasts: the change is within one tenth of the headroom.",
    open = sprintf("Too little to tell within the margin: %s nat per cell; its interval lies %s; headroom %s.", d, .kl2f_where(st$D_low, st$D_high),
                   if (isTRUE(st$gamma_low > 0)) .kl2f_num(st$gamma) else "none measured"),
    not_readable = "",
    "")
  if (identical(reading, "default_arm") && row != "not_readable") s <- paste(s, KL2F$default_arm_caveat)
  s
}
# N 10.2: the row of a cell, tested from the top.
#   st      the cell's statistics (kl1f_cell_stat on log_score) plus n_fail_den, n_fail_num (the denominator and numerator of `fail`)
#   ready   list(class_table = TRUE/FALSE, s6d_open = TRUE/FALSE, n_not_complete = integer): the state of the classification of N 9.7 for this cell   # L2D-S6 change
# Returns list(row, word, sentence, share_no_forecast).
kl2f_row <- function(st, ready, reading = "", margin = KL1F$margin, form = "U2") {   # L2D-S6 change
  share <- if (isTRUE(st$n_fail_den > 0)) st$n_fail_num / st$n_fail_den else NA_real_
  st$share_no_forecast <- share
  if (!isTRUE(ready$class_table) || isTRUE(ready$s6d_open) || isTRUE(ready$n_not_complete > 0))   # L2D-S6 change
    return(list(row = "not_readable", word = NA_character_, sentence = "", share_no_forecast = share))
  if (isTRUE(share > KL2F$fail_share)) return(list(row = "fail", word = NA_character_, sentence = kl2f_sentence("fail", st, reading, form), share_no_forecast = share))   # L2D-S6 change
  w <- kl2f_word(st, margin)
  if (w == "no word") return(list(row = "open (counts)", word = w, sentence = kl2f_sentence("open (counts)", st, reading, form), share_no_forecast = share))   # L2D-S6 change
  list(row = w, word = w, sentence = kl2f_sentence(w, st, reading, form), share_no_forecast = share)   # L2D-S6 change
}

# ---- 7. Cells and assembly of the tables (N 9.5, 9.6) ------------------------------------------------------------------------

.kl2f_ev <- function(M, member, ms) M[[member]]$status == "ok" & is.finite(as.numeric(M[[member]][[ms]]))
kl2f_boot_key <- function(pair, group_set, arm, rate_set, stratum, level, measure) paste("L2F|boot", pair, "l2d_s6", group_set, arm, rate_set, stratum, level, measure, sep = "|")   # L2D-S6 change
# L2D-S6 change (begin; replaces lines 452-459 of the original: the cells of stage 6 are (stratum set, arm, rate set, split, level), U 14.4)
# The units of one cell `cd` (a row of KL2F$cells): the unit frame's stratum set, arm and rate set, and the split (none, group, horizon).
.kl2f_in_cell <- function(UF, cd) {
  sel <- UF[[paste0("in_", cd$set)]] %in% TRUE & UF$arm == cd$arm & UF$rate_id %in% KL2F$rate_sets[[cd$rate_set]]
  switch(cd$split_by, none = sel, group = sel & UF$group == cd$level, horizon = sel & UF$horizon == as.numeric(cd$level), stop("unknown split ", cd$split_by, call. = FALSE))
}
# The same for the planned rows (one per data set and arm; every horizon is planned, so the unit count is three per row, one for a horizon split).
.kl2f_plan_cell <- function(planned, cd) {
  sel <- .kl2f_set_has(planned$strata, cd$set) & planned$arm == cd$arm & planned$rate_id %in% KL2F$rate_sets[[cd$rate_set]]
  if (cd$split_by == "group") sel <- sel & planned$group == cd$level
  sel
}
# L2D-S6 change (end)

# The position (N 9.5) of one cell: G_m = median over bases of the per-base mean of the member's log score minus N's, on the units evaluable for default, F-L2d-U2, N and T together;
# pos = G_m / G_T where G_T's interval lies above 0. 0 is the neutral forecast, 1 the true-landscape forecast. Written anew: the original names O-L1e's member list.
kl2f_position_cell <- function(UF, M, keep, key, members = c("default", "F-L2d-U2", "N", "T")) {   # L2D-S6 change
  all_m <- members   # L2D-S6 change
  ok <- keep & UF$truth_valid %in% TRUE
  for (m in all_m) ok <- ok & .kl2f_ev(M, m, "log_score")
  base <- UF$base_key[ok]
  ids <- sort(unique(as.character(base)), method = "radix")
  rows <- lapply(all_m, function(m) data.frame(member = m, n_units = sum(ok), n_base = length(ids), mean_level = NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_,
                                               pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, stringsAsFactors = FALSE))
  names(rows) <- all_m
  if (length(ids) < KL1F$min_base) return(do.call(rbind, rows))
  bi <- fm_boot_indices(ids, key, KL1F$n_boot)
  ls_of <- function(m) as.numeric(M[[m]][["log_score"]])[ok]
  lsn <- ls_of("N")
  gstar <- list()
  for (m in all_m) {
    v <- ls_of(m) - lsn
    b <- .kl1f_base_means(base, v, ids)
    gstar[[m]] <- .kl1f_rowmed(matrix(b[bi$idx], nrow = KL1F$n_boot))
    ci <- fm_interval(gstar[[m]])
    rows[[m]]$G <- stats::median(b); rows[[m]]$G_low <- ci[1L]; rows[[m]]$G_high <- ci[2L]
    rows[[m]]$mean_level <- stats::median(.kl1f_base_means(base, ls_of(m), ids))
    r <- as.numeric(M[[m]][["ratio"]])[ok]
    rb <- vapply(ids, function(bb) { z <- r[as.character(base) == bb & is.finite(r)]; if (length(z)) stats::median(z) else NA_real_ }, 0)
    if (any(is.finite(rb))) {
      rs <- fm_interval(.kl1f_rowmed(matrix(rb[bi$idx], nrow = KL1F$n_boot), na_rm = TRUE))
      rows[[m]]$ratio_median <- stats::median(rb, na.rm = TRUE); rows[[m]]$ratio_low <- rs[1L]; rows[[m]]$ratio_high <- rs[2L]
    }
  }
  gt <- rows[["T"]]
  if (isTRUE(gt$G_low > 0)) for (m in all_m) {
    pos <- gstar[["T"]] > 0
    q <- fm_interval((gstar[[m]] / gstar[["T"]])[pos])
    rows[[m]]$pos <- rows[[m]]$G / gt$G; rows[[m]]$pos_low <- q[1L]; rows[[m]]$pos_high <- q[2L]
  }
  do.call(rbind, rows)
}

.kl2f_bind <- function(rows) { rows <- Filter(Negate(is.null), rows); if (!length(rows)) NULL else { x <- do.call(rbind, rows); rownames(x) <- NULL; x } }

# The unit table and the unit frame from the records of all (data set, arm) pairs. `cells`: package E's consequence-4 cells file (ke4_join_cells).
kl2f_unit_tables <- function(recs, cells) {
  if (!length(recs)) kl2f_defect("no unit record")
  U <- .kl2f_bind(lapply(recs, function(r) {
    i <- r$id; m <- r$members
    base <- data.frame(dataset_id = i$dataset_id, base_id = as.character(i$base_id), group = i$group, condition_id = i$condition_id, rate_id = i$rate_id, generator = i$generator,
                       design_id = i$design_id, arm = r$arm, in_pilot = i$in_pilot, strata = i$strata %||% NA_character_, stringsAsFactors = FALSE)   # L2D-S6 change
    cbind(base[rep(1L, nrow(m)), , drop = FALSE], m)
  }))
  U <- ke4_join_cells(U, cells)
  U$unit_id <- paste(U$dataset_id, U$arm, U$horizon, sep = "|")
  U <- U[order(U$dataset_id, U$arm, U$horizon, match(U$member, KL2F$members), method = "radix"), , drop = FALSE]; rownames(U) <- NULL
  UF <- U[U$member == "NC", , drop = FALSE]; rownames(UF) <- NULL
  UF$base_key <- UF$base_id
  for (s in names(KL2F$strata_sets)) UF[[paste0("in_", s)]] <- .kl2f_set_has(UF$strata, s)   # L2D-S6 change: the stratum sets of the unit frame (U 14.4)
  M <- lapply(KL2F$members, function(mm) {
    x <- U[U$member == mm, , drop = FALSE]
    x <- x[match(UF$unit_id, x$unit_id), , drop = FALSE]
    x$status[is.na(x$status)] <- "missing"
    x
  }); names(M) <- KL2F$members
  list(U = U, UF = UF, M = M)
}

# L2D-S6 change (begin; replaces lines 525-690 of the original: the assembly of stage 6)
# Everything of step 6.13 and the scoring from the unit records (N 9.4 to 9.6, 10; U 14.4, 15.2, 15.3). `recs`: the unit records (kl2f_unit_record), one per (data set, arm); `planned`: kl2f_planned rows with `strata` added
# (the `;`-joined strata of the arm); `cells`: consequence-4 cells; `repro`: item R rows (group, rate_id, arm, rank, ok, differ, node_K0, node_F) or NULL;
# `ready`: list(class_table, s6d_open, pending = data frame dataset_id, arm, variant of the fc, xb and u0 rows that are pending). Stops (class kl2f_defect) on a defect of the checks of N 9.4: no table is made then.
# One row F per new form (U 6.5) on the main cell and its readings; beside, the same cell for stage 4's U2 member and for the -xb members (no row of record: `record` is FALSE), the paired differences of 14.4 and 15.3
# (U3 - U2, U4a - U3, U4b - U4a; (b) - (a) per form; D with its interval, no word), the position per member, the rho of Fig. 2d, and the map facts of T-f (inside the domain, outside it within the fitted set, outside the fitted set).
kl2f_assemble <- function(recs, planned, cells, repro = NULL, ready = list(class_table = TRUE, s6d_open = FALSE, pending = NULL), require_repro = TRUE, require_s = TRUE, item_s_params = KL1F$item_s_params) {
  checks <- character(0); note <- function(...) checks <<- c(checks, sprintf(...))
  T0 <- kl2f_unit_tables(recs, cells); U <- T0$U; UF <- T0$UF; M <- T0$M
  if (!("strata" %in% names(planned))) planned$strata <- NA_character_
  note("planned (data set, arm) rows %d, unit records %d, units %d", nrow(planned), length(recs), nrow(UF))
  PT <- .kl2f_bind(lapply(recs, function(r) r$pair))
  FA <- .kl2f_bind(lapply(recs, function(r) r$facts))
  # ---- items D, S, R ----
  idD <- do.call(rbind, lapply(recs, function(r) data.frame(group = r$id$group, arm = r$arm, rate_id = r$id$rate_id, n_compared = r$item_d$n_compared, n_equal = r$item_d$n_equal)))
  if (sum(idD$n_compared - idD$n_equal) > 0L) kl2f_defect(sprintf("item D: %d pair(s) of forecasts with equal maps and rate differ (a wrapper that is not deterministic); no table is made", sum(idD$n_compared - idD$n_equal)), "S-6d")
  note("item D: %d pairs compared, %d equal", sum(idD$n_compared), sum(idD$n_equal))
  S <- .kl2f_bind(lapply(recs, function(r) cbind(dataset_id = r$id$dataset_id, group = r$id$group, rate_id = r$id$rate_id, arm = r$arm, r$item_s)))
  Sx <- S[S$stored_present %in% TRUE & !is.na(S$horizon), , drop = FALSE]
  Sx$unit_key <- paste(Sx$dataset_id, Sx$arm, Sx$member, Sx$horizon, sep = "|")
  ju <- kl1f_item_s_judge(Sx, item_s_params)
  Sx$row_ok <- ju$row_ok; Sx$exempt <- ju$exempt
  unit_ok <- tapply(Sx$row_ok, Sx$unit_key, all)
  mem_of_unit <- vapply(strsplit(names(unit_ok), "|", fixed = TRUE), function(p) p[length(p) - 1L], "")
  s_members <- c("K0", "N", "T")
  s_comp <- vapply(s_members, function(m) sum(mem_of_unit == m), 0L); s_eq <- vapply(s_members, function(m) sum(unit_ok[mem_of_unit == m]), 0L)
  s_nc <- vapply(s_members, function(m) sum(S$member == m & S$record_present %in% TRUE & !(S$stored_present %in% TRUE)), 0L)       # a record, no stored score record: not compared (N 9.4)
  if (any(!unit_ok)) kl2f_defect(sprintf("item S: %d of %d unit measure rows (data set x arm x member x horizon) of package E's members differ from the stored scores under the parameter set '%s' (largest judged difference %g)",
                                         sum(!unit_ok), length(unit_ok), item_s_params$name, ju$max_abs), "S-6d")
  note("item S under the parameter set '%s': %s", item_s_params$name, paste(sprintf("%s compared %d equal %d not compared %d", s_members, s_comp, s_eq, s_nc), collapse = "; "))
  note("item S: %d win_wasserstein tie row(s) (%d of them would have differed), %d ratio_consistency row(s) judged", ju$n_ties, ju$n_tie_exempt, ju$n_ratio_consistency)
  if (require_s && any(s_comp == 0L)) kl2f_defect(sprintf("item S: member(s) %s have 0 rows compared (no stored score record found): item S cannot pass on nothing", paste(s_members[s_comp == 0L], collapse = ", ")), "S-6d")
  if (is.null(repro)) { if (require_repro) kl2f_defect("item R has not been run (no reproduction table)", "S-6c"); note("item R: not given (tests only)") }
  else {
    if (!all(repro$ok)) kl2f_defect(sprintf("item R: %d of %d reproductions of package E differ: %s", sum(!repro$ok), nrow(repro), paste(unique(repro$differ[!repro$ok]), collapse = " | ")), "S-6c")
    note("item R: %d reproductions, all identical", nrow(repro))
  }
  # ---- the checks (a), (b), (c) of N 9.4, per member ----
  if (any(PT$id_a %in% FALSE)) kl2f_defect(sprintf("identity (a) fails for %d pair(s) on the member actually used (a defect; first: %s)", sum(PT$id_a %in% FALSE), PT$reason[PT$id_a %in% FALSE][1L]), "S-6d")
  main_pair <- PT$arm == "oracle" & PT$rate_id %in% KL2F$rates_main & PT$member %in% KL2F$fit_members
  if (any(PT$id_b %in% FALSE & main_pair)) kl2f_defect(sprintf("%d pair(s) of the main cell fail identity (b)", sum(PT$id_b %in% FALSE & main_pair)), "S-6d")
  if (any(PT$id_c %in% FALSE)) kl2f_defect(sprintf("%d pair(s) fail identity (c) (the karyotypes or the start differ; it cannot happen for two KARST maps of one data set)", sum(PT$id_c %in% FALSE)), "S-6d")
  note("identity (a): %d pairs asked, %d failed; (b): %d asked, %d failed (main cell 0); (c): %d asked, %d failed", sum(!is.na(PT$id_a)), sum(PT$id_a %in% FALSE),
       sum(!is.na(PT$id_b)), sum(PT$id_b %in% FALSE), sum(!is.na(PT$id_c)), sum(PT$id_c %in% FALSE))
  # ---- the units a member can be read on: its pair holds no failed identity (a pair that fails (b) outside the main cell is left out and counted) ----
  usable_of <- function(m) {
    pm <- PT[PT$member == m, , drop = FALSE]
    i <- match(paste(UF$dataset_id, UF$arm), paste(pm$dataset_id, pm$arm))
    !is.na(i) & !(pm$id_a %in% FALSE | pm$id_b %in% FALSE | pm$id_c %in% FALSE)[i]
  }
  xm <- c(KL2F$fit_members, KL2F$xb_members, KL2F$u2_member)
  usable <- stats::setNames(lapply(xm, usable_of), xm)
  # ---- cells ----
  C_rows <- list(); n_row <- 0L
  for (ip in seq_len(nrow(KL2F$pairs))) {
    pr <- KL2F$pairs[ip, ]
    tok <- paste0(kl2f_token(pr$first), "-", kl2f_token(pr$baseline))
    ok_pair <- usable[[pr$first]] & (if (pr$baseline == "default") TRUE else usable[[pr$baseline]])
    for (k in seq_len(nrow(KL2F$cells))) {
      cd <- KL2F$cells[k, ]
      keep <- .kl2f_in_cell(UF, cd) & ok_pair
      pl <- .kl2f_plan_cell(planned, cd)
      for (ms in if (pr$kind == "vs_default") KL1F$paired_measures else "log_score") {
        key <- kl2f_boot_key(tok, cd$set, cd$arm, cd$rate_set, cd$split_by, cd$level, ms); keyW <- kl2f_boot_key(tok, cd$set, cd$arm, cd$rate_set, paste0(cd$split_by, "_wide"), cd$level, ms)
        cs <- kl1f_cell_stat(UF, M, pr$first, pr$baseline, ms, keep, key, keyW, acted = NULL)
        n_row <- n_row + 1L
        # the cell's fields: the pair, the cell and the measure, then the statistics of kl1f_cell_stat, then the key and its seed
        cs <- cs[setdiff(names(cs), c("n_ds_acted", "n_base_acted", "w1ratio_first", "w1ratio_first_low", "w1ratio_first_high", "D_interval_degenerate", "n_base_wide", "label_wide"))]
        C_rows[[n_row]] <- c(list(pair = tok, member = pr$first, baseline = pr$baseline, kind = pr$kind, record = pr$kind == "vs_default" && pr$first %in% KL2F$fit_members,
                                  set = cd$set, arm = cd$arm, rate_set = cd$rate_set, split_by = cd$split_by, level = cd$level, measure = ms,
                                  main = pr$kind == "vs_default" && pr$first %in% KL2F$fit_members && identical(c(cd$set, cd$arm, cd$rate_set, cd$split_by, cd$level, ms), unlist(KL2F$main_cell[c("set", "arm", "rate_set", "split_by", "level", "measure")], use.names = FALSE)),
                                  n_ds_planned = sum(pl), n_units_planned = sum(pl) * (if (cd$split_by == "horizon") 1L else length(KL2F$horizons))),
                             cs, list(key = key, seed = km_seed(key)))
      }
    }
  }
  C <- .kl2f_rows_df(C_rows)
  note("cells: %d rows (%d with status ok)", nrow(C), sum(C$status == "ok"))
  mc <- C[C$main, , drop = FALSE]
  for (i in seq_len(nrow(mc))) note("main cell of %s: %d data sets and %d units planned (the plan: %d and %d), %d base(s) evaluable", mc$member[i], mc$n_ds_planned[i], mc$n_units_planned[i], KL2F$expected[["main_datasets"]], KL2F$expected[["main_units"]], mc$n_base[i])
  # ---- row F, per member against the default member: the three forms are the rows of record; U2 and the -xb members are beside ----
  vs <- KL2F$pairs[KL2F$pairs$kind == "vs_default", , drop = FALSE]
  RF <- .kl2f_bind(lapply(seq_len(nrow(vs)), function(ip) {
    pr <- vs[ip, ]; tok <- paste0(kl2f_token(pr$first), "-U0"); disp <- sub("xb$", "-xb", kl2f_token(pr$first))
    .kl2f_bind(lapply(seq_len(nrow(KL2F$readings)), function(i) {
      rd <- KL2F$readings[i, ]
      x <- C[C$pair == tok & C$kind == "vs_default" & C$set == rd$set & C$arm == rd$arm & C$rate_set == rd$rate_set & C$split_by == rd$split_by & C$level == rd$level & C$measure == "log_score", , drop = FALSE]
      if (!nrow(x)) return(NULL)
      in_cell <- .kl2f_in_cell(UF, rd)
      tv <- in_cell & UF$truth_valid %in% TRUE
      den <- tv & .kl2f_ev(M, KL2F$baseline, "log_score")
      num <- den & (!.kl2f_ev(M, pr$first, "log_score") | !usable[[pr$first]])
      pend <- ready$pending
      n_nc <- if (is.null(pend) || !nrow(pend)) 0L else {
        pv <- if ("variant" %in% names(pend)) pend$variant %in% c(pr$first, "F-L2d-U0") else rep(TRUE, nrow(pend))
        sum(paste(pend$dataset_id, pend$arm)[pv] %in% unique(paste(UF$dataset_id, UF$arm)[in_cell]))
      }
      st <- as.list(x[1L, ]); st$n_fail_den <- sum(den); st$n_fail_num <- sum(num)
      rw <- kl2f_row(st, list(class_table = isTRUE(if (pr$first %in% KL2F$xb_members) (ready$class_table_xb %||% ready$class_table) else ready$class_table), s6d_open = isTRUE(ready$s6d_open), n_not_complete = n_nc), rd$reading, form = disp)
      st$share_no_forecast <- rw$share_no_forecast
      data.frame(form = kl2f_token(pr$first), member = pr$first, record = pr$first %in% KL2F$fit_members, reading = rd$reading, n_fail_den = st$n_fail_den, n_fail_num = st$n_fail_num, share_no_forecast = rw$share_no_forecast,
                 n_not_complete = n_nc, n_base = x$n_base, D = x$D, D_low = x$D_low, D_high = x$D_high, gamma = x$gamma, gamma_low = x$gamma_low, gamma_high = x$gamma_high, margin = KL1F$margin * x$gamma,
                 ratio = x$ratio, ratio_low = x$ratio_low, ratio_high = x$ratio_high, word = rw$word, row = rw$row, sentence = rw$sentence,
                 label_F = kl1f_label(x), within_margin = kl1f_margin_holds(x), headroom = isTRUE(x$gamma_low > 0), main = rd$main, stringsAsFactors = FALSE)
    }))
  }))
  note("row F (main reading): %s", paste(sprintf("%s=%s", RF$form[RF$main], RF$row[RF$main]), collapse = " "))
  # ---- position, Fig. 2d: per member against the default member ----
  Ps <- list(); Fg <- list()
  for (ip in seq_len(nrow(vs))) {
    pr <- vs[ip, ]; tok <- kl2f_token(pr$first); ok_pair <- usable[[pr$first]]
    for (k in seq_len(nrow(KL2F$cells))) {
      cd <- KL2F$cells[k, ]
      keep <- .kl2f_in_cell(UF, cd) & ok_pair
      key <- kl2f_boot_key(paste0(tok, "-position"), cd$set, cd$arm, cd$rate_set, cd$split_by, cd$level, "log_score")
      p <- kl2f_position_cell(UF, M, keep, key, members = c("default", pr$first, "N", "T"))
      Ps[[length(Ps) + 1L]] <- cbind(data.frame(form = tok, set = cd$set, arm = cd$arm, rate_set = cd$rate_set, split_by = cd$split_by, level = cd$level, stringsAsFactors = FALSE), p[, "member", drop = FALSE], measure = "log_score",
                                     p[, setdiff(names(p), "member")], key = key, seed = km_seed(key))
    }
    for (k in which(KL2F$cells$split_by == "none")) {
      cd <- KL2F$cells[k, ]
      keep <- .kl2f_in_cell(UF, cd) & ok_pair
      for (m in c("default", pr$first)) for (h in KL2F$horizons) {
        r <- kl1f_rho_member(UF, M, m, keep, h)
        Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = cd$set, arm = cd$arm, rate_set = cd$rate_set, member = m, horizon = as.character(h), n_units = r$n, rho_first = NA_real_, rho_default = NA_real_,
                                            rho = r$rho, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (is.finite(r$rho)) "ok" else "not evaluable", stringsAsFactors = FALSE)
      }
      # the paired statistic of rho: the member against the default member (a key of its own)
      key <- kl2f_boot_key(paste0(tok, "-U0"), cd$set, cd$arm, cd$rate_set, "all", "all", "fig2d")
      z <- kl1f_rho_pair(UF, M, pr$first, KL2F$baseline, keep, key)
      Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = cd$set, arm = cd$arm, rate_set = cd$rate_set, member = "pair", horizon = "all", n_units = z$stat$n_units, rho_first = NA_real_, rho_default = NA_real_,
                                          rho = NA_real_, diff = z$stat$estimate, ci_low = z$stat$ci_low, ci_high = z$stat$ci_high, status = z$stat$status, stringsAsFactors = FALSE)
      if (!is.null(z$by)) for (j in seq_len(nrow(z$by))) Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = cd$set, arm = cd$arm, rate_set = cd$rate_set, member = "pair", horizon = as.character(z$by$horizon[j]),
        n_units = z$by$n_units[j], rho_first = z$by$rho_a[j], rho_default = z$by$rho_b[j], rho = NA_real_, diff = z$by$diff[j], ci_low = NA_real_, ci_high = NA_real_,
        status = if (z$by$n_units[j] >= KL1F$min_units_rho) "ok" else "below 20 units", stringsAsFactors = FALSE)
    }
    # (the position and the rho of this member are done)
  }
  Pos <- .kl2f_bind(Ps); Fig <- .kl2f_bind(Fg)
  # ---- map facts (T-f): per member, against the default member, against U2 (the new forms) and against the fit's member ((b) against (a)), per cell of the nine base cells ----
  fcols <- names(kl2f_map_facts(list(map = NULL), list(map = NULL)))
  idc <- c("dataset_id", "group", "rate_id", "arm", "strata", "member")
  p0 <- PT[, c(idc, fcols), drop = FALSE]; p0$versus <- "default"
  src <- .kl2f_bind(list(p0, if (!is.null(FA)) FA[, c(idc, "versus", fcols), drop = FALSE]))
  MFr <- list()
  for (mm in unique(src$member)) for (vv in unique(src$versus[src$member == mm])) for (k in which(KL2F$cells$split_by == "none")) {
    cd <- KL2F$cells[k, ]
    p <- src[src$member == mm & src$versus == vv & .kl2f_set_has(src$strata, cd$set) & src$arm == cd$arm & src$rate_id %in% KL2F$rate_sets[[cd$rate_set]], , drop = FALSE]
    if (!nrow(p)) next
    f <- function(v, fun) { z <- v[is.finite(v)]; if (length(z)) fun(z) else NA_real_ }
    row <- data.frame(member = mm, versus = vv, set = cd$set, arm = cd$arm, rate_set = cd$rate_set, n_pairs = nrow(p), n_with_maps = sum(!is.na(p$same_keys)), n_keys_differ = sum(p$same_keys %in% FALSE), stringsAsFactors = FALSE)
    for (cl in c("in", "out_in", "out_out", "out")) {
      sh <- p[[paste0("share_diff_", cl)]]
      row[[paste0("n_", cl)]] <- f(p[[paste0("n_", cl)]], sum)
      row[[paste0("share_pairs_diff_", cl)]] <- if (any(!is.na(sh))) mean(sh[!is.na(sh)] > 0) else NA_real_
      row[[paste0("median_share_diff_", cl)]] <- f(sh, stats::median)
      row[[paste0("median_max_abs_", cl)]] <- f(p[[paste0("max_abs_", cl)]], stats::median); row[[paste0("max_abs_", cl)]] <- f(p[[paste0("max_abs_", cl)]], max)
      row[[paste0("median_max_rel_", cl)]] <- f(p[[paste0("max_rel_", cl)]], stats::median); row[[paste0("max_rel_", cl)]] <- f(p[[paste0("max_rel_", cl)]], max)
    }
    MFr[[length(MFr) + 1L]] <- row
  }
  MF <- .kl2f_bind(MFr)
  # ---- counts ----
  cnt <- list()
  add <- function(g, arm, r, member, h, cls, n) cnt[[length(cnt) + 1L]] <<- data.frame(group = g, arm = arm, rate_id = r, member = member, horizon = as.character(h), status_class = cls, n = n, stringsAsFactors = FALSE)
  for (g in KL2F$groups) for (r in c(KL2F$rates_main, KL2F$rate_r1)) for (a in kl2f_arms_of(r)) {
    pl <- planned[planned$group == g & planned$rate_id == r & planned$arm == a, , drop = FALSE]; if (!nrow(pl)) next
    add(g, a, r, "(data sets)", "all", "planned", nrow(pl))
    ufr <- U[U$group == g & U$rate_id == r & U$arm == a, , drop = FALSE]
    add(g, a, r, "(data sets)", "all", "with a unit record", length(unique(ufr$dataset_id)))
    for (m in KL2F$members) for (h in KL2F$horizons) {
      x <- ufr[ufr$member == m & ufr$horizon == h, , drop = FALSE]; if (!nrow(x)) next
      cls <- ifelse(x$status == "ok", ifelse(x$truth_valid, "ok", "truth invalid"), ifelse(x$status == "missing", "missing", ifelse(grepl("^not scored", x$status), "not scored", kl1f_status_class(x$status))))
      for (cl in unique(cls)) add(g, a, r, m, h, cl, sum(cls == cl))
    }
    for (m in xm) {
      y <- PT[PT$group == g & PT$rate_id == r & PT$arm == a & PT$member == m, , drop = FALSE]
      vals <- c(n_pair = nrow(y), n_fail_a = sum(y$id_a %in% FALSE), n_fail_b = sum(y$id_b %in% FALSE), n_fail_c = sum(y$id_c %in% FALSE), n_default_L2d = sum(y$default_source %in% "L2d"))
      for (nm in names(vals)) add(g, a, r, paste0("pair:", m), "all", nm, vals[[nm]])
    }
  }
  Cn <- .kl2f_bind(cnt)
  # ---- the identity table ----
  idr <- list()
  if (!is.null(repro)) for (j in seq_len(nrow(repro))) idr[[length(idr) + 1L]] <- data.frame(item = "R", group = repro$group[j], arm = repro$arm[j], rate_id = repro$rate_id[j], key = as.character(repro$rank[j]), compared = 1L,
                                                                                         equal = as.integer(repro$ok[j]), not_compared = NA_integer_, largest = NA_real_, node_first = repro$node_K0[j], node_second = repro$node_F[j], pass = repro$ok[j], stringsAsFactors = FALSE)
  idr[[length(idr) + 1L]] <- data.frame(item = "D", group = "all", arm = "all", rate_id = "all", key = "all", compared = sum(idD$n_compared), equal = sum(idD$n_equal), not_compared = NA_integer_, largest = NA_real_,
                                        node_first = NA_character_, node_second = NA_character_, pass = sum(idD$n_compared) == sum(idD$n_equal), stringsAsFactors = FALSE)
  for (i in seq_along(s_members)) { z <- Sx[Sx$member == s_members[i] & Sx$column %in% names(item_s_params$tol) & !Sx$exempt, , drop = FALSE]
    idr[[length(idr) + 1L]] <- data.frame(item = "S", group = "all", arm = "all", rate_id = "all", key = s_members[i], compared = s_comp[i], equal = s_eq[i], not_compared = s_nc[i],
                                          largest = if (nrow(z)) max(z$abs_diff, na.rm = TRUE) else NA_real_, node_first = NA_character_, node_second = NA_character_, pass = s_comp[i] > 0L && s_eq[i] == s_comp[i], stringsAsFactors = FALSE) }
  Id <- .kl2f_bind(idr)
  list(units = U[, c("dataset_id", "base_id", "group", "rate_id", "generator", "in_pilot", "strata", "arm", "horizon", "member", "source_member", "forecast_id", "status", "scored", "truth_valid", KE4$unit_values, "w1_failed", "truth_out_share", "start_share")],
       pairs = PT, facts = FA, cells = C[C$kind == "vs_default", , drop = FALSE], diff = C[C$kind == "direct", , drop = FALSE], rowF = RF, position = Pos, fig2d = Fig, mapfacts = MF, counts = Cn, identity = Id, checks = checks)
}
# L2D-S6 change (end)
.kl2f_rows_df <- function(rows) {                     # a list of equal named lists of scalars -> a data frame
  nm <- names(rows[[1L]])
  out <- lapply(nm, function(n) unlist(lapply(rows, function(r) r[[n]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}

# ---- 8. Writers, the cells file, the protocol check ---------------------------------------------------------------------------

# No mirrored file holds a data set id, a forecast id, a fit id, a population id or a split (N 9.6): by column name and by value against the ids given.
kl2f_check_mirror <- function(tables, ids = character(0)) {
  bad <- character(0)
  for (nm in names(tables)) {
    x <- tables[[nm]]
    if (any(c("dataset_id", "split", "forecast_id", "population_id", "fit_id", "row_id") %in% names(x))) bad <- c(bad, paste0(nm, ": a column that must not be mirrored"))
    if (length(ids)) for (cn in names(x)) if (is.character(x[[cn]]) && any(x[[cn]] %in% ids)) bad <- c(bad, paste0(nm, ": column ", cn, " holds an id"))
  }
  if (length(bad)) kl2f_defect(paste(bad, collapse = "; "))
  invisible(TRUE)
}
# The files of a score label (N 9.6): the unit and pair tables (gz, stay on RED), the mirrored summaries and checks.txt. Returns the file names.
kl2f_write_outputs <- function(res, dir, ids = character(0)) {
  mirror <- list(l2d_s6_fc_cells = res$cells, l2d_s6_fc_rowF = res$rowF, l2d_s6_fc_position = res$position, l2d_s6_fc_fig2d = res$fig2d,   # L2D-S6 change
                 l2d_s6_fc_mapfacts = res$mapfacts, l2d_s6_fc_counts = res$counts, l2d_s6_fc_identity = res$identity, l2d_s6_fc_diff = res$diff)   # L2D-S6 change
  kl2f_check_mirror(mirror, ids)
  f <- character(0)
  f <- c(f, kl1f_write_tsv(res$units, file.path(dir, "l2d_s6_fc_units.tsv.gz"), gz = TRUE), kl1f_write_tsv(res$pairs, file.path(dir, "l2d_s6_fc_pairs.tsv.gz"), gz = TRUE))   # L2D-S6 change
  if (!is.null(res$facts)) f <- c(f, kl1f_write_tsv(res$facts, file.path(dir, "l2d_s6_fc_facts.tsv.gz"), gz = TRUE))   # L2D-S6 change
  for (nm in names(mirror)) f <- c(f, kl1f_write_tsv(mirror[[nm]], file.path(dir, paste0(nm, ".tsv"))))
  cf <- file.path(dir, "checks.txt"); writeLines(res$checks, cf); f <- c(f, cf)
  size <- sum(file.info(f[!grepl("\\.gz$", f)])$size)
  if (size > KL1F$mirror_max_bytes) kl2f_defect(sprintf("the mirrored summaries are %g bytes, above the 20 MB limit", size))
  f
}

# N 9.5 (r2): which truth-cells file. `files`: data frame file, sha256 of every <run2>/truth_counts/<label>/truth_cells.tsv found; `e4_inputs`: the sha256 values the manifest of package E's own table
# folder names as inputs (character, possibly empty). One distinct sha256: that file. More than one: the one whose sha256 the manifest names (exactly one must). Returns list(file, sha256, rule) or list(file = NA, rule = why not).
kl2f_choose_cells_file <- function(files, e4_inputs = character(0)) {
  if (!nrow(files)) return(list(file = NA_character_, sha256 = NA_character_, rule = "no truth_cells.tsv found"))
  u <- unique(files$sha256)
  if (length(u) == 1L) return(list(file = files$file[1L], sha256 = u, rule = "one distinct sha256"))
  hit <- intersect(u, e4_inputs)
  if (length(hit) == 1L) return(list(file = files$file[files$sha256 == hit][1L], sha256 = hit, rule = "the sha256 named by package E's table manifest"))
  list(file = NA_character_, sha256 = NA_character_, rule = sprintf("%d distinct sha256 values and %d of them named by the manifest: not settled; the main session is told", length(u), length(hit)))
}

# N 12: the protocol hash file lists `<sha256>  <path>`; today's sha256 of every file named must equal the listed one. `listed`: data frame sha256, path; `now`: named character path -> sha256 today.
# Stops on a difference or on a file that is sourced and not listed. Returns the number of files compared.
kl2f_protocol_compare <- function(listed, now) {
  miss <- setdiff(names(now), listed$path)
  if (length(miss)) kl2f_defect(sprintf("a sourced file is not in the protocol hash file: %s", paste(miss, collapse = ", ")))
  bad <- names(now)[now != listed$sha256[match(names(now), listed$path)]]
  if (length(bad)) kl2f_defect(sprintf("a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")))
  length(now)
}
kl2f_protocol_parse <- function(lines) {
  m <- regmatches(lines, regexec("^([0-9a-f]{64})[ \t]+([^ \t]+)[ \t]*$", lines))
  m <- Filter(function(z) length(z) == 3L, m)
  data.frame(sha256 = vapply(m, `[`, "", 2L), path = vapply(m, `[`, "", 3L), stringsAsFactors = FALSE)
}
