# kn_trj_score_lib.R -- pure functions of the unit step and the scoring step of line TRJ (PLAN_TRJ.md + PLAN_TRJ_AMENDMENT_1.md step 2.4;
# design/DT_TRJ.md revision 1, sha256 058ab6397cd858b5695eca0ecf7ecc599272aad92bfc94719aa3db16c84407f4).
#
# This file reads no file and runs no engine. R/kn_trj_units.R and R/kn_trj_score.R read the records (behind the split guard, PLAN_Ver5 section 5, rules 1 to 10)
# and pass them here as objects. Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_measures.R, R/kn_forecast_measures.R,
# R/kn_trj_lib.R (KTRJ and every ktrj_* of step 2.1: unit measures, direction table, cell statistic, labels, combined table, writers).
# Sections: 1 constants   2 helpers   3 checks of a forecast record   4 the unit step, analysis 1   5 the unit step, identity items   6 the unit step, analysis 2
#           7 the unit record   8 scoring: pair tables and cells of analysis 1   9 scoring: cells of analysis 2   10 levels, position, Fig. 2d
#           11 counts, identity summary, checks, mirror   12 recomputation (--compare)
# Numbers of the note are cited as "N 6.3" (section 6.3 of design/DT_TRJ.md).

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------------

KTRJS <- list(
  version = "TRJ score Ver1 (design/DT_TRJ.md revision 1, 058ab639)",
  # O16 (N 15; log/TRJ_2_3.md finding 3): an engine that omits or rejects a trajectory day is a defect of the code, never an outcome.
  o16_pattern = "forecast omitted a requested day|times must align exactly",
  # measures of analysis 1 (N 6.2 to 6.4), paired as N 6.5: the three primaries, then the beside columns
  m1_primary = KTRJ$primary1,
  m1_e1 = c("overlap_pred", "euclidean_pred", "wasserstein_pred", "angle", "ratio", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein"),
  m1_new = c("change_cor_onmap", "freq_pearson", "freq_spearman", "start_share"),
  m1_220 = c("log_score", "cosine_pred", "overlap_pred", "euclidean_pred", "wasserstein_pred", "angle", "ratio", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein",
             "change_cor", "change_cor_onmap", "freq_pearson", "freq_spearman"),
  m1_true = c("change_cor_true", "change_cor_onmap_true", "cosine_true", "freq_pearson_true", "freq_spearman_true", "overlap_true", "euclidean_true", "angle_true",
              "win_overlap_true", "win_cosine_true", "win_euclidean_true"),
  m1_all = NULL,
  # measures of analysis 2 (N 7.4)
  m2_primary = KTRJ$primary2,
  m2_beside = c(paste0(rep(c("rmse_d", "rmse_rel_zero_d", "pearson_d", "spearman_d", "edge_sign_accuracy_d", "edge_rmse_rel_zero_d"), each = 3), 0:2),
                "sign_acc_01_half", "r_large_all", "r_large_obs", "r_large_unobs", "r_large_event"),
  # the beside measures that are also computed with the measure of the table "levels" (member level, N 8.2)
  levels1 = c(KTRJ$primary1, "start_share", "coverage", "log_score_draw"),
  # the members that have a record of a trajectory forecast; the members of the case (N 2.3) incl. `NC`
  members_nc = c("NC"),
  # arms of a population: the main populations have both arms, an r1 population is run once ("both"; N 8.1)
  main_arms = c("default", "oracle"),
  points_all = c("pooled", "tp5-8", paste0("tp", 3:8)),
  # names of the mirrored files (N 11.2; trj_units, trj_fits, trj_identity stay on RED)
  mirror_names = c("trj_cells", "trj_levels", "trj_position", "trj_fig2d", "trj_combined", "trj_counts", "trj_identity_summary"),
  cells_status_cols = c("n_units", "status", "D", "D_low", "D_high", "label"),
  unit_defect_classes = c("ktrj_defect", "kn_run2_fail")
)

# ---- 2. Helpers -------------------------------------------------------------------------------------------------------------------

# Binds data frames that have different columns; a column that a frame lacks is NA there.
ktrj_rbind_fill <- function(rows) {
  rows <- Filter(function(x) !is.null(x) && nrow(x) > 0L, rows)
  if (!length(rows)) return(NULL)
  nm <- unique(unlist(lapply(rows, names), use.names = FALSE))
  rows <- lapply(rows, function(x) { for (n in setdiff(nm, names(x))) x[[n]] <- rep(NA, nrow(x)); x[nm] })
  out <- do.call(rbind, rows); rownames(out) <- NULL; out
}
# The report type of a population (N 8.1): the record's `set`, with condition N-flat taken out. A set outside the seven types is a defect.
ktrj_type_of <- function(set, condition_id) {
  t <- ifelse(as.character(condition_id) == "N-flat", "N-flat", as.character(set))
  if (!all(t %in% KTRJ$types)) ktrj_defect(paste("a population of an unknown report type:", paste(unique(t[!(t %in% KTRJ$types)]), collapse = ", ")))
  t
}
# The beside types (N 8.1): `all but N-flat`, M-F:<family letter>, M-D:<chr, ctx, iso>.
KTRJS$beside_types <- c("all but N-flat", paste0("M-F:", c("A", "E", "D", "P", "K")), paste0("M-D:", c("chr", "ctx", "iso")))
# Mask of the rows of `meta` (columns type, condition_id) that belong to `type` (a report type or a beside type).
ktrj_type_mask <- function(meta, type) {
  if (type %in% KTRJ$types) return(meta$type == type)
  if (identical(type, "all but N-flat")) return(meta$type != "N-flat")
  if (startsWith(type, "M-F:")) return(meta$type == "M-F" & sub("^MF-([A-Z]).*$", "\\1", meta$condition_id) == sub("^M-F:", "", type))
  if (startsWith(type, "M-D:")) return(meta$type == "M-D" & km_group_of(meta$condition_id) %in% sub("^M-D:", "", type))
  ktrj_defect(paste("unknown type", type))
}
ktrj_rate_mask <- function(rate_id, rate_set) if (identical(rate_set, "lit1-3")) rate_id %in% c("lit1", "lit2", "lit3") else rate_id == rate_set
# The class of a recorded outcome (E1 6): the outcome text up to its first colon, without a horizon number.
ktrj_status_class <- function(status) {
  s <- as.character(status); x <- sub(":.*$", "", s); x <- gsub(" at [0-9]+ \\(", " (", x)
  ifelse(is.na(s), NA_character_, ifelse(s == "ok", "ok", x))
}
# Members of a case (N 2.3) with `NC` (no change: no record) in KTRJ$members order: columns member, method, fc_variant.
ktrj_members_of_case <- function(case) {
  mt <- ktrj_member_table(); mt <- mt[mt$case == case, c("member", "method", "fc_variant"), drop = FALSE]
  mt <- rbind(mt, data.frame(member = "NC", method = NA_character_, fc_variant = NA_character_, stringsAsFactors = FALSE))
  mt <- mt[order(match(mt$member, KTRJ$members)), , drop = FALSE]; rownames(mt) <- NULL; mt
}
# Method of a member (analysis 2: the fit members only).
KTRJS$fit_members <- list(A = c("K", "A-dev", "A-main"), B = c("K", "K-pw", "K-ss", "A-dev", "A-main"), C = c("K", "A-dev", "A-main"))
KTRJS$method_of_member <- c(K = "karst", `K-pw` = "karst", `K-ss` = "karst", `A-dev` = "alfak-dev", `A-main` = "alfak-main")
# Fit variant of a member's fit in a case (N 2.2): A: package E's default fit; B: the prediction refits TRJ-B-default and the two series fits; C: TRJ-C.
ktrj_fit_variant_of <- function(case, member) {
  switch(case, A = "default", C = "TRJ-C",
         B = switch(member, `K-pw` = "TRJ-B-pairwise", `K-ss` = "TRJ-B-state_space", "TRJ-B-default"),
         ktrj_defect(paste("unknown case", case)))
}
ktrj_base_ds <- function(row, case) if (identical(case, "A")) row$ds_t2 else row$ds_s4
# The arms of a population and the arm key of a record (r1: both; the true-landscape reference: both).
ktrj_pop_arms <- function(rate_id) if (identical(as.character(rate_id), "r1")) "both" else KTRJS$main_arms
ktrj_armkey <- function(arm, rate_id, method) ktrj_arm_key(if (identical(arm, "both")) "default" else arm, rate_id, method)
.ktrj_num <- function(x) { x <- as.numeric(x); if (!length(x)) NA_real_ else x }
.ktrj_member_ok <- function(measure, v) is.finite(v) & (ktrj_direction(measure)$rule != "near1log" | v > 0)

# ---- 3. Checks of a forecast record ----------------------------------------------------------------------------------------------

# O16: an engine error at a trajectory day recorded by the runner is a defect, not an outcome. Returns the offending status texts (character(0): none).
ktrj_o16 <- function(status) {
  s <- as.character(status); s[is.na(s)] <- ""
  unique(s[startsWith(s, "engine error caught and recorded") & grepl(KTRJS$o16_pattern, s)])
}
# The checks of a TRJ forecast record in the scorer (N 4.5): its identity (data set, method, variant, arm), `names(status)` exactly the row's horizons (F11),
# O16, fm_check_run on a copy with variant `none` and an empty named status, q equal to the mean of its replicates within 1e-9, the seed keys. A failure is a defect.
#   expect: list(dataset_id, method, variant, arm (the arm key), horizons (numeric), U, seed_keys)
ktrj_check_member_record <- function(rec, expect, allow_test_override = FALSE) {
  id <- paste0(expect$dataset_id, "/", expect$method, "/", expect$variant, "/", expect$arm)
  for (k in c("dataset_id", "method", "arm", "variant")) if (!identical(as.character(rec[[k]]), as.character(expect[[k]])))
    ktrj_defect(sprintf("the forecast record %s holds %s %s, not %s", id, k, paste(rec[[k]], collapse = ","), expect[[k]]))
  if (!(expect$variant %in% KTRJ$fc_variants)) ktrj_defect(paste("a forecast variant outside KTRJ$fc_variants:", expect$variant))
  hz <- as.character(expect$horizons)
  if (!identical(names(rec$status), hz)) ktrj_defect(sprintf("the forecast record %s: the status names (%s) are not the row's horizons (%s)", id, paste(names(rec$status), collapse = ","), paste(hz, collapse = ",")))
  if (isTRUE(rec$engine$test_override) && !isTRUE(allow_test_override)) ktrj_defect(sprintf("the forecast record %s was made with the test population size of the engine (engine$test_override is TRUE)", id))   # audit 2.6, finding 16: outside a test (KN_TRJ_TEST=1) such a record is a defect
  o <- ktrj_o16(rec$status)
  if (length(o)) ktrj_defect(sprintf("the forecast record %s holds an engine error at a trajectory day (O16, a defect, not an outcome): %s", id, o[1L]))
  r2 <- rec; r2$variant <- "none"; r2$status <- stats::setNames(character(0), character(0))
  m <- tryCatch({ fm_check_run(r2, expect$U); "" }, error = function(e) conditionMessage(e))
  if (nzchar(m)) ktrj_defect(sprintf("the forecast record %s fails fm_check_run: %s", id, m))
  if (!is.null(rec$replicates) && length(rec$replicates)) for (h in names(rec$q)) {
    reps <- lapply(rec$replicates, function(r) { v <- r[[h]]; if (is.null(v) || identical(v, "extinct") || is.character(v)) NULL else v })
    qm <- fm_replicate_mean(reps); q <- rec$q[[h]]
    same <- (is.null(qm) && is.null(q)) || (!is.null(qm) && !is.null(q) && setequal(names(qm), names(q)) && max(abs(qm[names(q)] - q)) < 1e-9)
    if (!same) ktrj_defect(sprintf("the forecast record %s: q at %s is not the mean of its replicates (N 4.5)", id, h))
  }
  if (!is.null(expect$seed_keys) && !identical(as.character(rec$seed_keys), as.character(expect$seed_keys)))
    ktrj_defect(sprintf("the forecast record %s: its seed keys are not E1|forecast_abm|<base data set>|i", id))
  invisible(TRUE)
}

# ---- 4. The unit step, analysis 1 -----------------------------------------------------------------------------------------------

# The identity columns of a unit row (and of a fit row) from the task row.
ktrj_row_meta <- function(row) data.frame(population_id = as.character(row$population_id), base_id = as.character(row$base_seed), condition_id = as.character(row$condition_id),
                                          set = as.character(row$set), type = ktrj_type_of(row$set, row$condition_id), rate_id = as.character(row$rate_id),
                                          generator = as.character(row$generator), split = as.character(row$split), stringsAsFactors = FALSE)
# The forecast id of a member of a case in an arm (the TRJ records; N 2.2, 2.5). NC has none.
ktrj_member_fc_id <- function(row, case, arm, method, fc_variant) {
  if (is.na(method)) return(NA_character_)
  ktrj_fc_id(ktrj_base_ds(row, case), method, ktrj_armkey(arm, row$rate_id, method), fc_variant)
}
# The unit rows of one case and arm (N 6): one row per horizon and member. `target`: the trajectory target record of the case (A: <dsA>__trj_targets; B, C: <dsB>__trj_targets);
# `recs`: the TRJ forecast records by id (NULL = missing); `w1`: the W1 function. A member that is not ok has NA measures and its outcome as status.
ktrj_units_case <- function(row, case, arm, target, recs, w1 = fm_w1, no_target = NULL) {
  cs <- KTRJ$cases[[case]]; mem <- ktrj_members_of_case(case); meta <- ktrj_row_meta(row)
  rows <- list()
  if (is.null(target)) {                       # the true-landscape run of the case wrote no target record (a recorded outcome of its own): every unit is `no target record`
    if (is.null(no_target)) ktrj_defect("a case without a target record needs the recorded reason")
    for (h in cs$horizons) for (j in seq_len(nrow(mem)))
      rows[[length(rows) + 1L]] <- cbind(meta, data.frame(case = case, arm = arm, h = h, tp = cs$parent + as.integer(h / KTRJ$step_days), day = NA_real_, member = mem$member[j],
                                                          forecast_id = ktrj_member_fc_id(row, case, arm, mem$method[j], mem$fc_variant[j]), status = "no target record", scored = FALSE,
                                                          truth_valid = FALSE, day_status = "no target record", draw_source = NA_character_, stringsAsFactors = FALSE))
    return(ktrj_rbind_fill(rows))
  }
  tj <- target$trajectory; parent <- target$parent; U <- target$U
  for (h in cs$horizons) {
    i <- match(h, tj$h)
    if (is.na(i)) ktrj_defect(sprintf("the target record has no trajectory day at h = %s", h))
    scored <- isTRUE(tj$scored[i]); hk <- as.character(h)
    entry <- target$horizons[[hk]]
    if (scored && is.null(entry)) ktrj_defect(sprintf("the target record has no entry at the scored day h = %s", h))
    for (j in seq_len(nrow(mem))) {
      m <- mem$member[j]; fcid <- ktrj_member_fc_id(row, case, arm, mem$method[j], mem$fc_variant[j]); rec <- if (is.na(fcid)) NULL else recs[[fcid]]
      uv <- NULL; status <- NA_character_
      if (!scored) status <- if (identical(tj$day_status[i], "extinct")) "extinct" else "not scored"
      else if (identical(m, "NC")) { status <- "ok"; uv <- ktrj_unit_values(parent, NULL, entry, U, NULL, w1) }
      else if (is.null(rec)) status <- "missing"
      else {
        s <- rec$status[hk]
        if (is.null(s) || !length(s) || is.na(s)) status <- "no status at this horizon"
        else if (!identical(unname(s), "ok")) status <- ktrj_status_class(unname(s))
        else {
          q <- rec$q[[hk]]
          if (is.null(q)) status <- "no forecast at an ok horizon"
          else { status <- "ok"; mk <- if (is.data.frame(rec$map) && "k" %in% names(rec$map)) as.character(rec$map$k) else NULL
                 uv <- ktrj_unit_values(parent, q, entry, U, mk, w1) }
        }
      }
      r <- cbind(meta, data.frame(case = case, arm = arm, h = h, tp = tj$tp[i], day = tj$day[i], member = m, forecast_id = fcid, status = status, scored = scored, truth_valid = scored,
                                  day_status = tj$day_status[i], draw_source = if (scored) entry$draw_source else NA_character_, stringsAsFactors = FALSE))
      if (!is.null(uv)) { for (cn in grep("^win_", names(uv), value = TRUE)) uv[[cn]] <- as.numeric(uv[[cn]]); uv$obs_change_zero <- as.numeric(uv$obs_change_zero); uv$obs_change_zero_220 <- as.numeric(uv$obs_change_zero_220); r <- cbind(r, uv) }
      rows[[length(rows) + 1L]] <- r
    }
  }
  ktrj_rbind_fill(rows)
}

# ---- 5. The unit step, identity items ---------------------------------------------------------------------------------------------

.ktrj_idrow <- function(row, item, part, ok, detail = "", case = NA_character_, arm = NA_character_, method = NA_character_, identical = NA, max_abs = NA_real_, d_log_score = NA_real_)
  data.frame(population_id = as.character(row$population_id), split = as.character(row$split), item = item, part = part, case = case, arm = arm, method = method, ok = ok, identical = identical,
             max_abs = max_abs, d_log_score = d_log_score, detail = detail, stringsAsFactors = FALSE)       # `split` (audit 2.6, finding 7): a later reader takes the table through kn_dev_rows
# The checks of the truth step (R2 a, b, c, e and R5, as its record holds them) as rows; a record that is missing or not ok is a defect (stop S-T2).
ktrj_identity_truth_step <- function(row, ts) {
  if (is.null(ts)) ktrj_defect("the truth step's record of the population is missing")
  if (!(ts$status %in% c("ok", "error"))) ktrj_defect(sprintf("the truth step's record has status %s: %s", ts$status, ts$message))   # `error`: a data set without counts (a recorded outcome)
  if (!isTRUE(ts$r2_ok) || !isTRUE(ts$r5_ok)) ktrj_defect("the truth step's record says that an identity check (R2 or R5) failed (stop S-T2)")
  ck <- ts$checks
  if (is.null(ck) || !nrow(ck)) ktrj_defect("the truth step's record holds no checks")
  do.call(rbind, lapply(seq_len(nrow(ck)), function(i) .ktrj_idrow(row, ck$item[i], ck$part[i], ck$ok[i], ck$detail[i])))
}
# R2 d (N 3.2): at the day package E also holds (h = 26: tp3 for dsA, tp5 for dsB), the TRJ target entry equals package E's target record in the fields of ktrj_r2_d; the
# fields are compared as stored (log/TRJ_2_3.md item 4). Where package E's record keeps no horizon 26 the part is skipped and counted (ok = NA).
ktrj_identity_r2d <- function(row, targets, e_targets) {
  rows <- list()
  for (nm in c("A", "B")) {
    tr <- targets[[if (nm == "A") "A" else "BC"]]; e <- e_targets[[nm]]
    res <- if (is.null(tr) || is.null(e) || is.null(e$horizons[["26"]]) || is.null(tr$horizons[["26"]])) .ktrj_chk("d_vs_E", NA, "package E keeps no entry at h = 26 (RS 12), or a record is absent") else
      ktrj_r2_d(tr$horizons[["26"]], e$horizons[["26"]], tr, e)
    rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "R2", paste0("d_vs_E_", nm), res$ok, res$detail)
  }
  do.call(rbind, rows)
}
# The forecast pairs (the brief: parent, support, seeds, targets): per case and arm, every fit-based member's x0 is the parent restricted to its map, normalised, and its
# start share is the parent share on the map; the replicate seeds (`engine$abm_seeds`) are the same in every member that has an engine; and the fits a forecast read are the
# stored files (id and sha256). `fit_sha`: named character, fit id -> sha256 of the file read. Failures are defects.
ktrj_identity_pairs <- function(row, case, arm, target, recs, fit_sha) {
  mem <- ktrj_members_of_case(case); mem <- mem[!is.na(mem$method), , drop = FALSE]
  rows <- list(); seeds <- list()
  for (j in seq_len(nrow(mem))) {
    fcid <- ktrj_member_fc_id(row, case, arm, mem$method[j], mem$fc_variant[j]); rec <- recs[[fcid]]
    if (is.null(rec)) next
    if (mem$method[j] %in% KR2$fit_methods && is.data.frame(rec$map) && !is.null(rec$x0)) {
      x0 <- fm_x0(target$parent, as.character(rec$map$k))
      ok <- !is.null(x0) && setequal(names(x0), names(rec$x0)) && max(abs(x0[names(rec$x0)] - rec$x0)) < 1e-9 &&
            isTRUE(abs(sum(target$parent[names(target$parent) %in% as.character(rec$map$k)]) / sum(target$parent) - rec$start_share) < 1e-9)
      if (!ok) ktrj_defect(sprintf("the forecast %s does not start from the target record's parent on its map (x0 or start_share)", fcid))
      rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "FP", "parent_x0", TRUE, fcid, case, arm, mem$method[j])
    }
    if (!is.null(rec$engine$abm_seeds)) seeds[[fcid]] <- rec$engine$abm_seeds
    if (nrow(rec$fit_ids)) for (k in seq_len(nrow(rec$fit_ids))) {
      id <- rec$fit_ids$fit_id[k]; sh <- unname(fit_sha[id])
      if (is.na(sh) || !identical(sh, rec$fit_ids$sha256[k])) ktrj_defect(sprintf("the forecast %s read the fit %s with sha256 %s, but the stored file has %s", fcid, id, rec$fit_ids$sha256[k], sh))
      rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "FP", "fit_sha256", TRUE, id, case, arm, mem$method[j])
    }
  }
  if (length(seeds) > 1L) {
    same <- all(vapply(seeds[-1L], function(s) identical(s, seeds[[1L]]), NA))
    if (!same) ktrj_defect(sprintf("the replicate seeds differ between the members of case %s, arm %s", case, arm))
    rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "FP", "abm_seeds", TRUE, paste(length(seeds), "members"), case, arm)
  }
  ktrj_rbind_fill(rows)
}
# I1 (information, N 9.2): the trajectory forecast at +26 days against package E's record at the same day, per method (three fits and the neutral reference), case A (dsA, tp3)
# and case B (dsB, tp5), per arm. `e_fc`: package E's forecast records by id (NULL = absent). No pass rule (ok is NA).
ktrj_identity_i1 <- function(row, arm, targets, recs, e_fc) {
  rows <- list()
  for (case in c("A", "B")) {
    tg <- targets[[if (case == "A") "A" else "BC"]]; en <- if (is.null(tg)) NULL else tg$horizons[["26"]]
    for (m in c(KR2$fit_methods, "ref_neutral")) {
      mt <- ktrj_member_table(); mt <- mt[mt$case == case & mt$method == m, , drop = FALSE]
      fcid <- ktrj_member_fc_id(row, case, arm, m, mt$fc_variant[1L])
      efid <- ktrj_fc_id(ktrj_base_ds(row, case), m, ktrj_armkey(arm, row$rate_id, m), "none")
      a <- recs[[fcid]]; b <- e_fc[[efid]]
      if (is.null(a) || is.null(b) || is.null(en) || !identical(unname(a$status["26"]), "ok") || !identical(unname(b$status["26"]), "ok")) {
        rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "I1", paste0(m, "|", case), NA, "a record, an entry or an ok status is missing", case, arm, m); next }
      r <- ktrj_i1_compare(a$q[["26"]], b$q[["26"]], en$truth_on_U, en$truth_out_cells, en$S_size)
      rows[[length(rows) + 1L]] <- .ktrj_idrow(row, "I1", paste0(m, "|", case), NA, "", case, arm, m, identical = r$identical, max_abs = r$max_abs, d_log_score = r$d_log_score)
    }
  }
  do.call(rbind, rows)
}

# ---- 6. The unit step, analysis 2 ----------------------------------------------------------------------------------------------------

# The columns of a fit row that hold measures (N 7.4); a row that could not be scored has them NA.
KTRJS$measure_cols_fit <- c(unlist(lapply(0:2, function(d) paste0(c("n_nodes_d", "rmse_d", "rmse_zero_d", "rmse_rel_zero_d", "spearman_d", "pearson_d", "n_edges_d", "edge_rmse_rel_zero_d",
                                                                   "edge_sign_accuracy_d", "prediction_fraction_d"), d))),
                            "sign_acc_01", "n_sign_01", "zero_share_01", "sign_acc_01_half", paste0("r_large_", c("all", "obs", "unobs", "event")),
                            paste0("n_edges_large_", c("all", "obs", "unobs", "event")), "left_out_nonpositive", "n_support")
# The measures of one fit on the common table (N 7.3: only km_whole_landscape; no R-large). `common`: the common table; `support`: its karyotypes with an own value.
ktrj_common_measures <- function(common, support, prediction) {
  nodes <- common[common$karyotype %in% support, , drop = FALSE]
  wl <- km_whole_landscape(nodes, prediction); ex <- ktrj_landscape_extra(nodes, prediction)
  out <- data.frame(n_support = length(support), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(wl))) {
    d <- wl$distance[i]
    for (nm in c("n_nodes", "rmse", "rmse_zero", "rmse_rel_zero", "spearman", "n_edges", "edge_rmse_rel_zero", "edge_sign_accuracy", "prediction_fraction")) out[[paste0(nm, "_d", d)]] <- wl[[nm]][i]
    out[[paste0("pearson_d", d)]] <- ex$per_distance$pearson[ex$per_distance$distance == d]
  }
  for (nm in names(ex$sign01)) out[[nm]] <- ex$sign01[[nm]]
  out$left_out_nonpositive <- wl$left_out_nonpositive[1L]
  out
}
# Whether a fit record can be scored in analysis 2: the case's truth is valid, status ok, a prediction, and no `refit_differs`.
.ktrj_fit_info <- function(rec, truth, refit_differs) {
  st <- if (is.null(rec)) "missing" else as.character(rec$status)
  has_pred <- !is.null(rec) && is.data.frame(rec$prediction) && nrow(rec$prediction) > 0L
  list(status = st, map_status = if (is.null(rec)) NA_character_ else as.character(rec$map_status), has_pred = has_pred, truth_valid = !is.null(truth) && isTRUE(truth$truth_valid),
       evaluable = !is.null(rec) && identical(st, "ok") && has_pred && !is.null(truth) && isTRUE(truth$truth_valid) && !isTRUE(refit_differs))
}
# The fit rows of one arm of a population (analysis 2; N 7, 11.2). Inputs, all by id: `truths` list(A, B, C) of truth objects (NULL = absent), `fits` fit records (package E's default fits of
# dsA, the TRJ fits of dsB), `fit_sha` their sha256, `e_fits` package E's default fits of dsB (identity (e)). Returns list(fits = data frame, refit = data frame per case-B fit).
ktrj_fits_arm <- function(row, arm, truths, fits, fit_sha, e_fits) {
  meta <- ktrj_row_meta(row); rate <- row$rate_id
  fid <- function(case, member) ktrj_fit_id(ktrj_base_ds(row, case), KTRJS$method_of_member[[member]], ktrj_armkey(arm, rate, KTRJS$method_of_member[[member]]), ktrj_fit_variant_of(case, member))
  info <- list(); refit <- list()
  for (case in c("A", "B", "C")) for (m in KTRJS$fit_members[[case]]) {
    id <- fid(case, m); rec <- fits[[id]]; diff <- FALSE; ie <- list(ok = NA, bit_identical = NA, max_rel = NA_real_)
    if (identical(case, "B") && !is.null(rec) && m %in% c("K", "A-dev", "A-main")) {         # identity (e), N 4.3: the refit against package E's stored fit of dsB
      sid <- ktrj_fit_id(row$ds_s4, KTRJS$method_of_member[[m]], ktrj_armkey(arm, rate, KTRJS$method_of_member[[m]]), "default"); st <- e_fits[[sid]]
      ie <- if (is.null(st)) list(ok = FALSE, bit_identical = FALSE, max_rel = NA_real_, reason = "package E's stored fit is missing") else
        ktrj_identity_e(list(status = rec$status, map = rec$map), list(status = st$status, map = st$map))
      diff <- !isTRUE(ie$ok)
      refit[[id]] <- data.frame(population_id = as.character(row$population_id), rate_id = as.character(rate), method = KTRJS$method_of_member[[m]], case = case, arm = arm, member = m, fit_id = id, refit_identical = isTRUE(ie$bit_identical), refit_ok = isTRUE(ie$ok), refit_max_rel_diff = ie$max_rel, refit_differs = diff, stringsAsFactors = FALSE)
    }
    info[[paste(case, m)]] <- c(.ktrj_fit_info(rec, truths[[case]], diff), list(id = id, rec = rec, case = case, member = m, refit_ok = ie$ok, refit_bit = ie$bit_identical, refit_max = ie$max_rel, refit_differs = diff))
  }
  fkey <- function(case, m) paste(case, m)
  recon <- function(rec) !is.null(rec) && is.data.frame(rec$prediction) && "source" %in% names(rec$prediction) && any(rec$prediction$source %in% "kriging_reconstructed")
  edges <- list(); get_edges <- function(case) { if (is.null(edges[[case]])) edges[[case]] <<- km_edge_truth(truths[[case]]); edges[[case]] }
  cache <- new.env()
  measure_row <- function(case, m, support) {
    key <- paste(case, m, digest::digest(sort(support), "sha1"))
    if (!is.null(cache[[key]])) return(cache[[key]])
    f <- info[[fkey(case, m)]]
    r <- ktrj_fit_on_support(truths[[case]], f$rec$prediction, support, get_edges(case)); r$dataset_id <- NULL
    cache[[key]] <- r; r
  }
  base_row <- function(case, m, pair, support_id) {
    f <- info[[fkey(case, m)]]
    cbind(meta, data.frame(case = case, arm = arm, pair = pair, member = m, support = support_id, fit_id = f$id, fit_sha256 = unname(fit_sha[f$id]), fit_status = f$status, fit_map_status = f$map_status,
                           truth_valid = f$truth_valid, evaluable_fit = f$evaluable, refit_identical = f$refit_bit, refit_max_rel_diff = f$refit_max, refit_differs = f$refit_differs,
                           uses_reconstruction = recon(f$rec), stringsAsFactors = FALSE))
  }
  rows <- list()
  # (a) support `record`: the whole node table, the record's prediction as it is (N 7.3), per fit
  for (case in c("A", "B", "C")) for (m in KTRJS$fit_members[[case]]) {
    f <- info[[fkey(case, m)]]; b <- base_row(case, m, "-", "record")
    if (f$evaluable) { s <- truths[[case]]$nodes$karyotype; b <- cbind(b, measure_row(case, m, s)); b$support_size <- length(s) } else b$support_size <- NA_integer_
    rows[[length(rows) + 1L]] <- b
  }
  # (b) the supports of the pairs of families M and S (N 2.4, 7.3)
  prs <- ktrj_pairs(); prs <- prs[prs$family %in% c("M", "S") & grepl("2", prs$analysis), , drop = FALSE]
  for (i in seq_len(nrow(prs))) {
    p <- prs[i, ]
    for (case in strsplit(p$cases, ",", fixed = TRUE)[[1L]]) {
      fa <- info[[fkey(case, p$first)]]; fb <- info[[fkey(case, p$second)]]
      both <- fa$evaluable && fb$evaluable
      sup <- if (both) ktrj_support(truths[[case]]$nodes, list(list(prediction = fa$rec$prediction, method = KTRJS$method_of_member[[p$first]]),
                                                               list(prediction = fb$rec$prediction, method = KTRJS$method_of_member[[p$second]]))) else character(0)
      sh <- if (both) ktrj_support_share(truths[[case]]$nodes, sup) else c(support_share_d0 = NA_real_, support_share_d1 = NA_real_, support_share_d2 = NA_real_)
      for (m in c(p$first, p$second)) {
        b <- base_row(case, m, p$pair, p$support)
        if (both) { b <- cbind(b, measure_row(case, m, sup)); b$support_size <- length(sup) } else b$support_size <- NA_integer_
        for (nm in names(sh)) b[[nm]] <- unname(sh[[nm]])
        rows[[length(rows) + 1L]] <- b
      }
    }
  }
  # (c) the common table of family C (N 7.3): per member m of the three cases
  for (m in c("K", "A-dev", "A-main")) {
    fs <- lapply(c("A", "B", "C"), function(case) info[[fkey(case, m)]]); names(fs) <- c("A", "B", "C")
    ok <- all(vapply(fs, function(f) f$evaluable, NA)) && all(vapply(c("A", "B", "C"), function(case) !is.null(truths[[case]]), NA))
    common <- NULL; sup <- character(0)
    if (ok) {
      common <- ktrj_common_table(lapply(truths[c("A", "B", "C")], function(t) t$nodes))
      own <- Reduce(intersect, lapply(fs, function(f) { ov <- ktrj_own_value(f$rec$prediction, KTRJS$method_of_member[[m]]); names(ov)[ov] }))
      sup <- common$karyotype[common$karyotype %in% own]
    }
    nc <- if (is.null(common)) c(NA_integer_, NA_integer_, NA_integer_) else vapply(0:2, function(d) sum(common$distance == d & common$in_benchmark %in% TRUE), 0L)
    for (case in c("A", "B", "C")) {
      b <- base_row(case, m, "common", paste0("common:", m))
      if (ok) { b <- cbind(b, ktrj_common_measures(common, sup, fs[[case]]$rec$prediction)); b$support_size <- length(sup) } else b$support_size <- NA_integer_
      b$n_common_d0 <- nc[1L]; b$n_common_d1 <- nc[2L]; b$n_common_d2 <- nc[3L]
      rows[[length(rows) + 1L]] <- b
    }
  }
  list(fits = ktrj_rbind_fill(rows), refit = ktrj_rbind_fill(refit))
}

# ---- 7. The unit record -----------------------------------------------------------------------------------------------------------------

# The whole of one population (the unit task): units of cases A, B, C per arm, the fit rows per arm, the identity rows. `inp`: list(
#   truth_step, targets (A, BC), e_targets (A, B), fc (TRJ forecast records by id), e_fc (package E's by id), fit_sha, fits, e_fits, truths (A, B, C), w1 ).
# A defect (ktrj_defect) stops the task: the caller turns it into exit 1.
ktrj_unit_population <- function(row, inp, w1 = fm_w1) {
  meta <- ktrj_row_meta(row)
  idr <- list(ktrj_identity_truth_step(row, inp$truth_step), ktrj_identity_r2d(row, inp$targets, inp$e_targets))
  for (nm in c("A", "BC")) { tg <- inp$targets[[nm]]; if (is.null(tg) && is.null(inp$no_target[[nm]])) ktrj_defect(sprintf("the target record of case %s is missing", nm)); if (!is.null(tg)) ktrj_check_target(tg) }
  units <- list(); fitrows <- list(); refits <- list()
  allow_test <- if (is.null(inp$allow_test_override)) identical(Sys.getenv("KN_TRJ_TEST"), "1") else isTRUE(inp$allow_test_override)       # a record made with the engine's test size: a defect outside a test
  for (arm in ktrj_pop_arms(row$rate_id)) {
    for (case in c("A", "B", "C")) {
      tgn <- if (case == "A") "A" else "BC"; tg <- inp$targets[[tgn]]; mem <- ktrj_members_of_case(case); mem <- mem[!is.na(mem$method), , drop = FALSE]
      base <- ktrj_base_ds(row, case); seed_keys <- kn_run2_fc_seed_keys(base)
      if (is.null(tg)) { units[[length(units) + 1L]] <- ktrj_units_case(row, case, arm, NULL, inp$fc, w1, no_target = inp$no_target[[tgn]]); next }
      for (j in seq_len(nrow(mem))) {                                                          # the checks of every record read (N 4.5), once per member
        fcid <- ktrj_member_fc_id(row, case, arm, mem$method[j], mem$fc_variant[j]); rec <- inp$fc[[fcid]]
        if (!is.null(rec)) ktrj_check_member_record(rec, allow_test_override = allow_test, expect = list(dataset_id = base, method = mem$method[j], variant = mem$fc_variant[j], arm = ktrj_armkey(arm, row$rate_id, mem$method[j]),
                                                              horizons = KTRJ$cases[[case]]$horizons, U = tg$U, seed_keys = seed_keys))
      }
      idr[[length(idr) + 1L]] <- ktrj_identity_pairs(row, case, arm, tg, inp$fc, inp$fit_sha)
      units[[length(units) + 1L]] <- ktrj_units_case(row, case, arm, tg, inp$fc, w1)
    }
    idr[[length(idr) + 1L]] <- ktrj_identity_i1(row, arm, inp$targets, inp$fc, inp$e_fc)
    fa <- ktrj_fits_arm(row, arm, inp$truths, inp$fits, inp$fit_sha, inp$e_fits)
    fitrows[[length(fitrows) + 1L]] <- fa$fits; refits[[length(refits) + 1L]] <- fa$refit
  }
  # a refit that differs is counted; more than 5% in a method x arm x rate group is stop S-T2 (N 4.3): the score step decides on all populations
  list(population_id = as.character(row$population_id), meta = meta, units = ktrj_rbind_fill(units), fits = ktrj_rbind_fill(fitrows), refits = ktrj_rbind_fill(refits),
       identity = ktrj_rbind_fill(idr), note_sha256 = KTRJ$note_sha256, version = KTRJS$version)
}

# ---- 8. Scoring: pair tables and cells of analysis 1 --------------------------------------------------------------------------------------

# The units of an arm: the rows filed `arm`, and for the default arm the r1 rows filed `both` (N 8.1).
ktrj_arm_rows <- function(x, arm) if (identical(arm, "default")) x$arm %in% c("default", "both") else x$arm == arm
# The paired table of one comparison of analysis 1 (N 2.4, 6.5): the rows of the first member (case cf) joined with the rows of the second (case cs) by population and tp.
# Returns list(meta = identity, tp, scored, truth_valid, A, B (the member columns), g_log_score (d(T, second) for pairs inside one case, else NA)).
ktrj_pair1 <- function(U, first, second, cf, cs, arm) {
  U <- .ktrj_ensure_cols(U, c(KTRJS$m1_all, KTRJS$u_cols_extra))
  ua <- U[ktrj_arm_rows(U, arm), , drop = FALSE]
  a <- ua[ua$case == cf & ua$member == first, , drop = FALSE]; b <- ua[ua$case == cs & ua$member == second, , drop = FALSE]
  ka <- paste(a$population_id, a$tp); kb <- paste(b$population_id, b$tp)
  if (anyDuplicated(ka) || anyDuplicated(kb)) ktrj_defect("a member has two unit rows at one population and trajectory point")
  common <- ka[ka %in% kb]
  a <- a[match(common, ka), , drop = FALSE]; b <- b[match(common, kb), , drop = FALSE]
  if (!nrow(a)) return(NULL)
  g <- rep(NA_real_, nrow(a))
  if (identical(cf, cs) && !(second == "T") && !(first == "T")) {
    t <- ua[ua$case == cf & ua$member == "T", , drop = FALSE]; kt <- paste(t$population_id, t$tp)
    t <- t[match(common, kt), , drop = FALSE]
    g <- ktrj_paired_d("log_score", t$log_score, b$log_score)
  }
  list(meta = a[, c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator")], tp = a$tp, h_a = a$h, scored = a$scored & b$scored, truth_valid = a$truth_valid & b$truth_valid,
       status_a = a$status, status_b = b$status, A = a, B = b, g_log_score = g)
}
# Every measure column of analysis 1 (E1's, the new ones, the `_220` and `_true` versions); the unit table always holds all of them (NA where not computed).
KTRJS$m1_all <- c(KTRJS$m1_primary, KTRJS$m1_e1, KTRJS$m1_new, paste0(KTRJS$m1_220, "_220"), KTRJS$m1_true)
KTRJS$u_cols_extra <- c("pred0", "base", "pred0_220", "base_220", "coverage", "log_score_draw", "S_size")
ktrj_measures1_all <- function(U = NULL) KTRJS$m1_all
# Columns a table must hold; a missing one is added as NA (a unit table in which no member was ok has no measure columns).
.ktrj_ensure_cols <- function(x, cols) { for (n in setdiff(cols, names(x))) x[[n]] <- rep(NA_real_, nrow(x)); x }
# The unit values of one cell of analysis 1: `pt` is the paired table cut to the cell's rows; points: pooled, tp5-8 or tpK. Returns list(units = data frame unit, base_id, value; counts).
ktrj_cell_values1 <- function(pt, measure, points, d = NULL) {
  tp_ok <- switch(points, pooled = rep(TRUE, length(pt$tp)), `tp5-8` = pt$tp %in% 5:8, pt$tp == as.integer(sub("^tp", "", points)))
  a <- pt$A[[measure]]; b <- pt$B[[measure]]
  if (is.null(d)) d <- ktrj_paired_d(measure, a, b)
  ev1 <- .ktrj_member_ok(measure, a); ev2 <- .ktrj_member_ok(measure, b)
  pts <- data.frame(unit = pt$meta$population_id, base_id = pt$meta$base_id, scored = pt$scored, truth_valid = pt$truth_valid, ev_first = ev1, ev_second = ev2, stringsAsFactors = FALSE)[tp_ok, , drop = FALSE]
  dd <- d[tp_ok]
  dd[!(pts$scored %in% TRUE & pts$truth_valid %in% TRUE)] <- NA_real_          # an unscored or truth-invalid unit has no value (N 3.5 of plan: plan 3.5)
  if (points %in% c("pooled", "tp5-8")) {
    uv <- ktrj_pooled_unit_values(pts$unit, dd)
    uv$base_id <- pts$base_id[match(uv$unit, pts$unit)]
    list(units = uv[, c("unit", "base_id", "value")], counts = ktrj_cell_counts_pooled(pts))
  } else list(units = data.frame(unit = pts$unit, base_id = pts$base_id, value = dd, stringsAsFactors = FALSE), counts = ktrj_cell_counts(pts))
}
# One cell: the statistic, the counts, the row (N 8.1, 8.2, 11.2). `keys`: as ktrj_cell_row; `uv`: ktrj_cell_values1's result.
ktrj_make_cell <- function(keys, measure, uv, opts) {
  key <- ktrj_boot_key(keys$analysis, keys$pair, keys$case, keys$arm, keys$type, keys$rate_set, keys$points %||% "-", keys$generator %||% "all", if (is.null(keys$support) || is.na(keys$support)) "-" else keys$support, measure)
  st <- ktrj_cell_stat(uv$units$base_id, uv$units$value, key, n_boot = opts$n_boot)
  row <- ktrj_cell_row(keys, measure, st, uv$counts)
  if (identical(row$direction, "none")) row$label <- "no label"          # start_share stands beside change_cor without a label (N 6.5)
  list(row = row, st = st)
}
# opts: n_boot (resamples), and, for a test or a restricted run only, pairs (pair ids), types, rate_sets (cut the grid; NULL = the whole grid of the log).
KTRJS$default_opts <- list(n_boot = KTRJ$n_boot, full = TRUE, pairs = NULL, types = NULL, rate_sets = NULL)

# The cells of analysis 1 for one pair, case pair, arm: every cell of the grid (types x rate sets x points x generators x measures), as documented in the log. Returns
# list(cells (data frame), dg (the log-score columns are already merged)). `pt`: ktrj_pair1's table.
ktrj_cells1_pair <- function(pt, p, arm, opts = KTRJS$default_opts) {
  cs <- paste(unique(c(p$case_first, p$case_second)[!is.na(c(p$case_first, p$case_second))]), collapse = ",")
  meta <- pt$meta
  rate_sets <- if (identical(arm, "oracle")) c("lit1", "lit2", "lit3", "lit4", "lit1-3") else c("lit1", "lit2", "lit3", "lit4", "r1", "lit1-3")
  if (!is.null(opts$rate_sets)) rate_sets <- intersect(rate_sets, opts$rate_sets)
  is_main_pair <- p$family == "M"
  all_m <- ktrj_measures1_all()
  measures_for <- function(points, type_kind, gen) {
    if (is_main_pair && identical(arm, "default") && identical(points, "pooled") && identical(type_kind, "report") && identical(gen, "all")) all_m else KTRJS$m1_primary
  }
  point_list <- c("pooled", "tp5-8", if (is_main_pair) paste0("tp", sort(unique(pt$tp))) else character(0))
  rows <- list(); dgs <- list()
  cache_d <- new.env()
  dget <- function(m) { if (is.null(cache_d[[m]])) cache_d[[m]] <- ktrj_paired_d(m, pt$A[[m]], pt$B[[m]]); cache_d[[m]] }
  combos <- list()
  for (ty in KTRJ$types) combos[[length(combos) + 1L]] <- list(type = ty, kind = "report", gen = "all")
  if (is_main_pair && identical(arm, "default")) {
    for (ty in KTRJS$beside_types) combos[[length(combos) + 1L]] <- list(type = ty, kind = "beside", gen = "all")
    for (g in c("abm_karst", "abm_alfak")) for (ty in c(KTRJ$types, "all but N-flat")) combos[[length(combos) + 1L]] <- list(type = ty, kind = "report", gen = g)
  }
  if (!is.null(opts$types)) combos <- Filter(function(cb) cb$type %in% opts$types, combos)
  for (cb in combos) {
    tmask <- ktrj_type_mask(meta, cb$type) & (cb$gen == "all" | meta$generator == cb$gen)
    if (!any(tmask)) next
    for (rs in rate_sets) {
      rmask <- ktrj_rate_mask(meta$rate_id, rs); sel <- tmask & rmask
      if (!any(sel)) next
      sub <- list(meta = meta[sel, , drop = FALSE], tp = pt$tp[sel], scored = pt$scored[sel], truth_valid = pt$truth_valid[sel], A = pt$A[sel, , drop = FALSE], B = pt$B[sel, , drop = FALSE])
      pts_here <- if (cb$kind == "beside" || cb$gen != "all") "pooled" else point_list
      for (pn in pts_here) {
        for (m in measures_for(pn, cb$kind, cb$gen)) {
          dd <- dget(m)[sel]
          uv <- ktrj_cell_values1(sub, m, pn, dd)
          keys <- list(analysis = 1L, family = p$family, pair = p$pair, case = if (nzchar(cs)) cs else NA_character_, arm = arm, type = cb$type, rate_set = rs, points = pn, generator = cb$gen, support = NULL,
                       role = if (is_main_pair && identical(arm, "default") && cb$kind == "report" && cb$type %in% KTRJ$types && rs != "lit1-3" && pn == "pooled" && cb$gen == "all" && m %in% KTRJS$m1_primary) "main" else "beside",
                       confounded = p$confounded)
          cell <- ktrj_make_cell(keys, m, uv, opts)
          r <- cell$row
          if (identical(m, "change_cor") && "change_cor_onmap" %in% names(pt$A)) {            # beside every change_cor cell (N 8.2): label_onmap, D_onmap, d_start_share
            uo <- ktrj_cell_values1(sub, "change_cor_onmap", pn, dget("change_cor_onmap")[sel]); so <- ktrj_make_cell(modifyList(keys, list(role = "beside")), "change_cor_onmap", uo, opts)
            us <- ktrj_cell_values1(sub, "start_share", pn, dget("start_share")[sel]); ss <- ktrj_make_cell(modifyList(keys, list(role = "beside")), "start_share", us, opts)
            r$label_onmap <- so$row$label; r$D_onmap <- so$row$D; r$D_onmap_low <- so$row$D_low; r$D_onmap_high <- so$row$D_high
            r$d_start_share <- ss$row$D; r$d_start_share_low <- ss$row$D_low; r$d_start_share_high <- ss$row$D_high
          }
          if (identical(m, "log_score") && !all(is.na(pt$g_log_score))) {                       # D_E, Gamma, ratio, headroom (N 8.2): units evaluable for first, second and T
            g <- pt$g_log_score[sel]; ok <- is.finite(dd) & is.finite(g) & sub$scored %in% TRUE & sub$truth_valid %in% TRUE
            tp_ok <- switch(pn, pooled = rep(TRUE, length(sub$tp)), `tp5-8` = sub$tp %in% 5:8, sub$tp == as.integer(sub("^tp", "", pn)))
            sel2 <- ok & tp_ok
            if (any(sel2)) {
              un <- sub$meta$population_id[sel2]; bs <- sub$meta$base_id[sel2]
              uvs <- ktrj_pooled_unit_values(un, dd[sel2]); uvg <- ktrj_pooled_unit_values(un, g[sel2]); bsu <- bs[match(uvs$unit, un)]
              dg <- ktrj_dg(bsu, uvs$value, uvg$value, paste0(r$key, "|dg"), n_boot = opts$n_boot)
              for (nm in c("D_E", "gamma", "gamma_low", "gamma_high", "ratio", "ratio_low", "ratio_high", "headroom", "n_boot_gamma_nonpos")) r[[nm]] <- dg[[nm]]
            }
          }
          rows[[length(rows) + 1L]] <- r
        }
      }
    }
  }
  ktrj_rbind_fill(rows)
}

# All cells of analysis 1 (N 8): every pair of the comparison table with analysis 1 and every arm. `U`: the unit table.
ktrj_cells1 <- function(U, opts = KTRJS$default_opts) {
  pairs <- ktrj_pairs(); pairs <- pairs[grepl("1", pairs$analysis), , drop = FALSE]
  rows <- list()
  if (!is.null(opts$pairs)) pairs <- pairs[pairs$pair %in% opts$pairs, , drop = FALSE]
  for (i in seq_len(nrow(pairs))) {
    p <- pairs[i, ]
    case_specs <- if (!is.na(p$case_first)) list(c(p$case_first, p$case_second)) else lapply(strsplit(p$cases, ",", fixed = TRUE)[[1L]], function(cc) c(cc, cc))
    for (cp in case_specs) for (arm in c("default", "oracle")) {
      pt <- ktrj_pair1(U, p$first, p$second, cp[1L], cp[2L], arm)
      if (is.null(pt)) next
      p2 <- p; if (is.na(p$case_first)) { p2$case_first <- cp[1L]; p2$case_second <- NA_character_ }
      rows[[length(rows) + 1L]] <- ktrj_cells1_pair(pt, p2, arm, opts)
    }
  }
  ktrj_rbind_fill(rows)
}

# ---- 9. Scoring: cells of analysis 2 ------------------------------------------------------------------------------------------------------

# The paired fit table of a pair (analysis 2; N 7.5): the rows of the first member and of the second, joined by population. Returns list(meta, truth_valid, evaluable (both fits),
# A, B, share (the support shares of the first member's row)).
ktrj_pair2 <- function(Fm, p, case_first, case_second, arm, support) {
  Fm <- .ktrj_ensure_cols(Fm, KTRJS$measure_cols_fit)
  fa <- Fm[ktrj_arm_rows(Fm, arm), , drop = FALSE]
  pair_id <- if (identical(support, "record")) "-" else if (identical(p$family, "C")) "common" else p$pair
  a <- fa[fa$case == case_first & fa$member == p$first & fa$support == support & fa$pair == pair_id, , drop = FALSE]
  b <- fa[fa$case == case_second & fa$member == p$second & fa$support == support & fa$pair == pair_id, , drop = FALSE]
  common <- intersect(a$population_id, b$population_id)
  if (!length(common)) return(NULL)
  a <- a[match(common, a$population_id), , drop = FALSE]; b <- b[match(common, b$population_id), , drop = FALSE]
  list(meta = a[, c("population_id", "base_id", "condition_id", "set", "type", "rate_id", "generator")], truth_valid = a$truth_valid & b$truth_valid,
       ev_fit_first = a$evaluable_fit %in% TRUE, ev_fit_second = b$evaluable_fit %in% TRUE, A = a, B = b)
}
# The unit values and counts of one cell of analysis 2 (the unit is the population in an arm and case; n_not_scored = 0).
ktrj_cell_values2 <- function(pt2, measure, d = NULL) {
  a <- pt2$A[[measure]]; b <- pt2$B[[measure]]
  if (is.null(d)) d <- ktrj_paired_d(measure, a, b)
  ev1 <- pt2$ev_fit_first & is.finite(a); ev2 <- pt2$ev_fit_second & is.finite(b)
  u <- data.frame(unit = pt2$meta$population_id, base_id = pt2$meta$base_id, scored = TRUE, truth_valid = pt2$truth_valid, ev_first = ev1, ev_second = ev2, stringsAsFactors = FALSE)
  d[!(ev1 & ev2)] <- NA_real_
  list(units = data.frame(unit = u$unit, base_id = u$base_id, value = d, stringsAsFactors = FALSE), counts = ktrj_cell_counts(u))
}
# The cells of analysis 2 (N 8): pairs of families M, S (supports dev, main, all) and C (the common tables), the three primaries, and the beside measures for M pairs in the default arm.
ktrj_cells2 <- function(Fm, opts = KTRJS$default_opts) {
  pairs <- ktrj_pairs(); pairs <- pairs[grepl("2", pairs$analysis), , drop = FALSE]
  if (!is.null(opts$pairs)) pairs <- pairs[pairs$pair %in% opts$pairs, , drop = FALSE]
  rows <- list()
  for (i in seq_len(nrow(pairs))) {
    p <- pairs[i, ]
    case_specs <- if (!is.na(p$case_first)) list(c(p$case_first, p$case_second)) else lapply(strsplit(p$cases, ",", fixed = TRUE)[[1L]], function(cc) c(cc, cc))
    for (cp in case_specs) for (arm in c("default", "oracle")) for (sup in unique(c(p$support, "record"))) {
      if (identical(p$family, "C") && identical(sup, "record")) next
      p2 <- p; p2$pair <- p$pair
      pt <- ktrj_pair2(Fm, p, cp[1L], cp[2L], arm, sup)
      if (is.null(pt)) next
      meta <- pt$meta
      rate_sets <- if (identical(arm, "oracle")) c("lit1", "lit2", "lit3", "lit4", "lit1-3") else c("lit1", "lit2", "lit3", "lit4", "r1", "lit1-3")
      if (!is.null(opts$rate_sets)) rate_sets <- intersect(rate_sets, opts$rate_sets)
      main_pair <- p$family == "M" && identical(arm, "default") && !identical(sup, "record")
      measures <- unique(c(KTRJS$m2_primary, if (main_pair) intersect(KTRJS$m2_beside, names(pt$A)) else character(0)))
      if (identical(sup, "record")) measures <- KTRJS$m2_primary
      for (ty in (if (is.null(opts$types)) KTRJ$types else intersect(KTRJ$types, opts$types))) for (rs in rate_sets) {
        sel <- (meta$type == ty) & ktrj_rate_mask(meta$rate_id, rs)
        if (!any(sel)) next
        sub <- list(meta = meta[sel, , drop = FALSE], truth_valid = pt$truth_valid[sel], ev_fit_first = pt$ev_fit_first[sel], ev_fit_second = pt$ev_fit_second[sel], A = pt$A[sel, , drop = FALSE], B = pt$B[sel, , drop = FALSE])
        for (m in measures) {
          uv <- ktrj_cell_values2(sub, m)
          keys <- list(analysis = 2L, family = p$family, pair = p$pair, case = if (is.na(p$case_first)) cp[1L] else paste(cp, collapse = ","), arm = arm, type = ty, rate_set = rs, points = "-",
                       generator = "all", support = if (identical(p$family, "C")) p$support else sup,
                       role = if (p$family == "M" && identical(arm, "default") && !identical(sup, "record") && rs != "lit1-3" && m %in% KTRJS$m2_primary) "main" else "beside", confounded = p$confounded)
          r <- ktrj_make_cell(keys, m, uv, opts)$row
          ev <- sub$ev_fit_first & sub$ev_fit_second & is.finite(sub$A[[m]]) & is.finite(sub$B[[m]])
          for (nm in c("support_share_d0", "support_share_d1")) r[[nm]] <- if (any(ev) && nm %in% names(sub$A)) stats::median(sub$A[[nm]][ev], na.rm = TRUE) else NA_real_
          rows[[length(rows) + 1L]] <- r
        }
      }
    }
  }
  out <- ktrj_rbind_fill(rows)
  if (is.null(out)) return(NULL)
  # label_record: the label of the same cell on the support `record` (beside; N 8.2, 11.2)
  rec <- out[out$support == "record", , drop = FALSE]
  k_of <- function(x) paste(x$pair, x$case, x$arm, x$type, x$rate_set, x$measure, sep = "|")
  out$label_record <- ifelse(out$support == "record", NA_character_, rec$label[match(k_of(out), k_of(rec))])
  out
}

# ---- 10. Levels, position, Fig. 2d ------------------------------------------------------------------------------------------------------------

# Levels (figure 1; N 8.2): per member and cell, the median over base landscapes of the per-base mean of the measure itself, with its interval, on the units where the member is evaluable.
ktrj_levels <- function(U, Fm, opts = KTRJS$default_opts) {
  rows <- list()
  for (case in c("A", "B", "C")) for (arm in c("default", "oracle")) {
    ua <- U[ktrj_arm_rows(U, arm) & U$case == case & U$status == "ok", , drop = FALSE]
    for (m in unique(ua$member)) {
      um <- ua[ua$member == m, , drop = FALSE]
      for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) {
        if (identical(arm, "oracle") && rs == "r1") next
        sel <- um$type == ty & um$rate_id == rs
        if (!any(sel)) next
        for (pn in c("pooled", "tp5-8")) {
          x <- um[sel & (pn == "pooled" | um$tp %in% 5:8), , drop = FALSE]
          for (ms in intersect(KTRJS$levels1, names(x))) {
            uv <- ktrj_pooled_unit_values(x$population_id, x[[ms]]); uv$base_id <- x$base_id[match(uv$unit, x$population_id)]
            key <- paste("TRJ|levels", m, case, arm, ty, rs, pn, ms, sep = "|")
            st <- ktrj_cell_stat(uv$base_id, uv$value, key, n_boot = opts$n_boot)
            rows[[length(rows) + 1L]] <- data.frame(analysis = 1L, member = m, case = case, arm = arm, type = ty, rate_set = rs, points = pn, generator = "all", support = NA_character_, measure = ms,
                                                    n_units = st$n_units, n_base = st$n_base, median = st$D, low = st$D_low, high = st$D_high, stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  if (!is.null(Fm)) for (case in c("A", "B", "C")) for (arm in c("default", "oracle")) {
    fa <- Fm[ktrj_arm_rows(Fm, arm) & Fm$case == case & Fm$support == "record" & Fm$evaluable_fit %in% TRUE, , drop = FALSE]
    for (m in unique(fa$member)) {
      fm_ <- fa[fa$member == m, , drop = FALSE]
      for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) {
        if (identical(arm, "oracle") && rs == "r1") next
        x <- fm_[fm_$type == ty & fm_$rate_id == rs, , drop = FALSE]
        if (!nrow(x)) next
        for (ms in KTRJS$m2_primary) {
          key <- paste("TRJ|levels", m, case, arm, ty, rs, "-", ms, sep = "|")
          st <- ktrj_cell_stat(x$base_id, x[[ms]], key, n_boot = opts$n_boot)
          rows[[length(rows) + 1L]] <- data.frame(analysis = 2L, member = m, case = case, arm = arm, type = ty, rate_set = rs, points = NA_character_, generator = "all", support = "record", measure = ms,
                                                  n_units = st$n_units, n_base = st$n_base, median = st$D, low = st$D_low, high = st$D_high, stringsAsFactors = FALSE)
        }
      }
    }
  }
  ktrj_rbind_fill(rows)
}
# Position between the references (figure 4; N 8.2, D1e-F 7.3): per case, arm, type, rate set and points, on the units evaluable for every member of the case together:
# G_m = the statistic of LS_m - LS_N; pos_m = G_m / G_T where G_T's interval lies above 0 (ktrj_dg gives D_E / Gamma with the same index matrix).
ktrj_position <- function(U, opts = KTRJS$default_opts) {
  rows <- list()
  for (case in c("A", "B", "C")) for (arm in c("default", "oracle")) {
    ua <- U[ktrj_arm_rows(U, arm) & U$case == case, , drop = FALSE]
    mem <- setdiff(unique(ua$member[ua$member != "NC"]), c("N", "T"))
    wide <- function(m) { x <- ua[ua$member == m, , drop = FALSE]; stats::setNames(x$log_score, paste(x$population_id, x$tp)) }
    key_all <- unique(paste(ua$population_id[ua$member == "N"], ua$tp[ua$member == "N"]))
    L <- lapply(c(mem, "N", "T"), function(m) unname(wide(m)[key_all])); names(L) <- c(mem, "N", "T")
    allok <- Reduce(`&`, lapply(L, is.finite))
    if (!any(allok)) next
    info <- ua[ua$member == "N", , drop = FALSE][match(key_all, paste(ua$population_id[ua$member == "N"], ua$tp[ua$member == "N"])), , drop = FALSE]
    for (ty in KTRJ$types) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) {
      if (identical(arm, "oracle") && rs == "r1") next
      for (pn in c("pooled", "tp5-8")) {
        sel <- allok & info$type == ty & info$rate_id == rs & (pn == "pooled" | info$tp %in% 5:8)
        if (!any(sel)) next
        un <- info$population_id[sel]; bs <- info$base_id[sel]
        gT <- ktrj_pooled_unit_values(un, L$T[sel] - L$N[sel]); bsu <- bs[match(gT$unit, un)]
        for (m in mem) {
          gm <- ktrj_pooled_unit_values(un, L[[m]][sel] - L$N[sel])
          dg <- ktrj_dg(bsu, gm$value, gT$value, paste("TRJ|pos", m, case, arm, ty, rs, pn, sep = "|"), n_boot = opts$n_boot)
          rows[[length(rows) + 1L]] <- data.frame(case = case, arm = arm, type = ty, rate_set = rs, points = pn, member = m, n_units = length(unique(un)), n_base = dg$n_base, G = dg$D_E, G_low = dg$D_E_low, G_high = dg$D_E_high,
                                                  G_T = dg$gamma, G_T_low = dg$gamma_low, G_T_high = dg$gamma_high, pos = dg$ratio, pos_low = dg$ratio_low, pos_high = dg$ratio_high, stringsAsFactors = FALSE)
        }
      }
    }
  }
  ktrj_rbind_fill(rows)
}
# Fig. 2d (E1 2.5, 7): per member, cell and trajectory point, rho = fm_spearman(base, pred0); per pair of the main family the paired statistic fm_stat_rho(fm_rho_units(...)) with the trajectory
# point in the place of the horizon (mean over the points kept, cluster bootstrap). Target (i); the `_220` version beside for the type "all but N-flat". Default arm.
ktrj_fig2d <- function(U, opts = KTRJS$default_opts) {
  rows <- list(); rules <- utils::modifyList(fm_rules, list(n_boot = opts$n_boot))
  ua <- U[ktrj_arm_rows(U, "default"), , drop = FALSE]
  for (p in list(c("M-dev", "K", "A-dev"), c("M-main", "K", "A-main"))) for (case in c("A", "B", "C")) {
    a <- ua[ua$case == case & ua$member == p[2L] & ua$status == "ok" & ua$scored, , drop = FALSE]; b <- ua[ua$case == case & ua$member == p[3L] & ua$status == "ok" & ua$scored, , drop = FALSE]
    for (suf in c("", "_220")) {
      p0 <- paste0("pred0", suf); bs <- paste0("base", suf)
      if (!all(c(p0, bs) %in% names(a))) next
      kk <- intersect(paste(a$population_id, a$tp), paste(b$population_id, b$tp))
      a1 <- a[match(kk, paste(a$population_id, a$tp)), , drop = FALSE]; b1 <- b[match(kk, paste(b$population_id, b$tp)), , drop = FALSE]
      ok <- is.finite(a1[[p0]]) & is.finite(b1[[p0]]) & is.finite(a1[[bs]])
      a1 <- a1[ok, , drop = FALSE]; b1 <- b1[ok, , drop = FALSE]
      for (ty in (if (suf == "") KTRJ$types else "all but N-flat")) for (rs in c("lit1", "lit2", "lit3", "lit4", "r1")) {
        sel <- ktrj_type_mask(a1, ty) & a1$rate_id == rs
        if (!any(sel)) next
        for (pt_ in c("pooled", paste0("tp", sort(unique(a1$tp[sel]))))) {
          s2 <- sel & (if (pt_ == "pooled") rep(TRUE, length(sel)) else a1$tp == as.integer(sub("^tp", "", pt_)))
          if (!any(s2)) next
          u <- data.frame(unit_id = paste(a1$population_id, a1$tp)[s2], base_id = a1$base_id[s2], horizon = a1$tp[s2], base = a1[[bs]][s2], pred0_a = a1[[p0]][s2], pred0_b = b1[[p0]][s2], stringsAsFactors = FALSE)
          key <- paste("TRJ|fig2d", p[1L], case, ty, rs, pt_, suf, sep = "|")
          st <- fm_stat_rho(u, key, rules)
          rows[[length(rows) + 1L]] <- data.frame(pair = p[1L], case = case, arm = "default", type = ty, rate_set = rs, point = pt_, target = if (suf == "") "(i)" else "(ii)", n_units = nrow(u),
                                                  rho_a = fm_spearman(u$base, u$pred0_a), rho_b = fm_spearman(u$base, u$pred0_b), diff = st$estimate, ci_low = st$ci_low, ci_high = st$ci_high, status = st$status,
                                                  n_points_kept = if (nzchar(st$horizons)) length(strsplit(st$horizons, ";", fixed = TRUE)[[1L]]) else 0L, stringsAsFactors = FALSE)
        }
      }
    }
  }
  ktrj_rbind_fill(rows)
}

# ---- 11. Counts, identity summary, checks, mirror -------------------------------------------------------------------------------------------------

# Counts per member, case, arm, rate and point (N 8.3; trj_counts.tsv): ok, each recorded outcome, not scored, extinct, missing; for fits by method: ok, error, no map, refit_differs, missing.
ktrj_counts <- function(U, Fm) {
  u <- data.frame(kind = "unit", member = U$member, case = U$case, arm = U$arm, rate_id = U$rate_id, point = paste0("tp", U$tp), outcome = U$status, stringsAsFactors = FALSE)
  f <- Fm[Fm$support == "record", , drop = FALSE]
  out <- ifelse(f$fit_status == "missing", "missing", ifelse(f$fit_status != "ok", "recorded error", ifelse(f$refit_differs %in% TRUE, "refit_differs",
         ifelse(is.na(f$fit_map_status) | f$fit_map_status != "ok", "no map", "ok"))))
  fi <- data.frame(kind = "fit", member = unname(KTRJS$method_of_member[f$member]), case = f$case, arm = f$arm, rate_id = f$rate_id, point = "-", outcome = out, stringsAsFactors = FALSE)
  x <- rbind(u, fi)
  r <- stats::aggregate(n ~ kind + member + case + arm + rate_id + point + outcome, data = transform(x, n = 1L), FUN = sum)
  r[order(r$kind, r$member, r$case, r$arm, r$rate_id, r$point, r$outcome, method = "radix"), , drop = FALSE]
}
# The 5% rule on the refits (N 4.3, stop S-T2), by method x arm x rate (audit 2.6, finding 3). `RF`: the refit rows of the unit records (columns population_id, rate_id, member, arm,
# refit_differs); `rate_of`: the planned rate of each population (names = population ids). The rate is carried in the row, not parsed from `fit_id` (population ids hold `__`); an NA
# rate, a population that is not planned, or a rate that is not the planned one is a defect. Returns list(RF (with method and rate), groups (ktrj_refit_groups)).
ktrj_refit_stop <- function(RF, rate_of) {
  need <- c("population_id", "rate_id", "member", "arm", "refit_differs")
  if (!all(need %in% names(RF))) ktrj_defect(sprintf("the refit rows lack the column(s) %s", paste(setdiff(need, names(RF)), collapse = ", ")))
  if (anyNA(RF$rate_id) || anyNA(RF$population_id)) ktrj_defect("a refit row has no population or no rate (the rate must not be parsed from fit_id)")
  planned <- unname(rate_of[as.character(RF$population_id)])
  if (anyNA(planned)) ktrj_defect(sprintf("a refit row names a population that is not planned (first: %s)", RF$population_id[is.na(planned)][1L]))
  if (any(planned != RF$rate_id)) ktrj_defect(sprintf("a refit row's rate differs from the planned rate of its population (first: %s)", RF$population_id[planned != RF$rate_id][1L]))
  RF$method <- unname(KTRJS$method_of_member[RF$member])
  if (anyNA(RF$method)) ktrj_defect("a refit row names a member that has no method")
  list(RF = RF, groups = ktrj_refit_groups(RF[, c("method", "arm", "rate_id", "refit_differs")]))
}
# The mirrored identity summary (N 11.2): item, method, case, arm, rate, compared, equal, largest difference, pass. R2 and R5 parts are compared as counts of ok parts.
ktrj_identity_summary <- function(Id, rate_of) {
  x <- Id; x$rate_id <- unname(rate_of[x$population_id])
  for (cn in c("method", "case", "arm")) x[[cn]][is.na(x[[cn]])] <- "-"
  x$item_g <- ifelse(x$item %in% c("R2", "R5", "FP"), paste0(x$item, ":", sub("_(tp[0-9]+|A|B|[0-9]+)$", "", x$part)), x$item)
  rows <- lapply(split(x, list(x$item_g, x$method, x$case, x$arm, x$rate_id), drop = TRUE), function(g) {
    isI1 <- identical(g$item[1L], "I1")
    data.frame(item = g$item_g[1L], method = g$method[1L], case = g$case[1L], arm = g$arm[1L], rate_id = g$rate_id[1L], compared = sum(!is.na(if (isI1) g$identical else g$ok)),
               equal = sum(if (isI1) g$identical %in% TRUE else g$ok %in% TRUE), largest_difference = if (isI1) suppressWarnings(max(g$max_abs, na.rm = TRUE)) else NA_real_,
               largest_d_log_score = if (isI1) suppressWarnings(max(abs(g$d_log_score), na.rm = TRUE)) else NA_real_,         # I1's difference of the log score (N 9.2; audit 2.6, finding 19)
               pass = if (isI1) NA else !any(g$ok %in% FALSE), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out$largest_difference[is.infinite(out$largest_difference)] <- NA_real_
  out$largest_d_log_score[is.infinite(out$largest_d_log_score)] <- NA_real_
  out
}
# The combined size check of the mirror (N 11.1): the tables written must total under 20 MB.
ktrj_mirror_bytes <- function(files) sum(file.info(files)$size)
ktrj_check_mirror_size <- function(files, max_bytes = KTRJ$mirror_max_bytes) {
  n <- ktrj_mirror_bytes(files)
  if (n >= max_bytes) ktrj_defect(sprintf("the mirror set is %.1f MB, not under %.0f MB: restrict the grid", n / 1e6, max_bytes / 1e6))
  invisible(n)
}
# The mirrored cells: the main cells and the primary measures (the full cells stay on RED with the unit table).
# `N-flat` is read on rmse_d0 and rmse_d1 of the M pairs of analysis 2, beside (N 7.4, 8.5; audit 2.6, finding 8): those cells are mirrored too.
ktrj_mirror_cells <- function(cells) {
  nflat <- cells$analysis %in% 2L & cells$family %in% "M" & cells$type %in% "N-flat" & cells$measure %in% KTRJS$nflat_measures
  cells[cells$role == "main" | cells$measure %in% c(KTRJS$m1_primary, KTRJS$m2_primary) | nflat, , drop = FALSE]
}
KTRJS$nflat_measures <- c("rmse_d0", "rmse_d1")
# Complete-case rule of the combined table's inputs: a cell of the main reading exists for every pair x type x rate x case x primary (a missing one is `not evaluable` in ktrj_combined).

# ---- 12. Recomputation (--compare) ----------------------------------------------------------------------------------------------------------------

# Compares two sets of mirrored tables, each a named list of data frames read as character (a table that is absent is NULL): estimates and interval ends within
# 1e-9 * max(1, |value|), labels, flags and counts identical (N 11.2). The readers are in R/kn_trj_score.R (--compare), which reads these files by name and nothing else.
ktrj_compare_sets <- function(A, B, names_ = KTRJS$mirror_names) {
  detail <- character(0); equal <- TRUE
  for (n in names_) {
    a <- A[[n]]; b <- B[[n]]
    if (is.null(a) && is.null(b)) { detail[n] <- "absent in both"; next }
    if (is.null(a) || is.null(b)) { detail[n] <- "present in one folder only"; equal <- FALSE; next }
    r <- ktrj_compare_tables(a, b)
    detail[n] <- if (r$equal) sprintf("equal (%d rows)", nrow(a)) else sprintf("DIFFERS (%s differences)", r$n_bad)
    if (!r$equal) equal <- FALSE
  }
  list(equal = equal, detail = detail)
}
