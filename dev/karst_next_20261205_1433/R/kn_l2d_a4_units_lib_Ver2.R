# L2D-A4s fix1: Ver2 of R/kn_l2d_a4_units_lib.R (sha256 6e297276509c81e9e1ce47c57ebaee889d4cee63200304d6bf2c3655ac9ba91a), which is unchanged; fix round after the audit log/L2D_A4_1.3b.md (findings 1, 2, 3, 5); changed lines are marked `L2D-A4s fix1`.
# kn_l2d_a4_units_lib_Ver2.R -- the unit step of line L2d, Amendment 4, step 1.2 part b (L2D_A4_1.2b): names, ids, identity checks, the units table and the record of one data set and arm. Pure: it reads no file (the guarded
# readers are in R/kn_l2d_a4_units_own_Ver2.R, which starts the split guard).
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.6, 2.10, 3.13; design/D2d_STAGE4_r2.md 9.1, 9.4; design/D2d_COUPLING_FC_r4.md 6.
# It holds MARKED COPIES (marked `copied from`) of functions of R/kn_l2d_s6_fc_lib.R (sha256 1e3e47a6c33fa2d12e263fd728bc37fdd9c3badaa4e708eb501137de86f9d911) and R/kn_l2d_s6_fc_units_Ver4.R
# (sha256 7d6ab538776af669bd29332cfb026ea4706cff7bdde24dea7906ffa2f2ecfd2d). Stage 6's files are not sourced; part a's files are not sourced. It sources ONE file of O-L1e, R/kn_l1e_fc_lib.R (code only).
# Needs, sourced by the caller before the functions are CALLED: R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_measures.R, R/kn_forecast_measures.R, R/kn_e4_lib.R, R/kn_e2_lib.R.
# The record of this step (format a4_unit_record_v2, L2D-A4s fix1) is the CONTRACT for step 2.1 (the coupling study writes the same records); R/kn_l2d_a4_score_lib_Ver2.R reads them.

if (!exists("KL1F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l1e_fc_lib.R"))

KA4U <- list(
  version = "L2d a4 units Ver2 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",   # L2D-A4s fix1
  amendment_sha256 = "e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5",
  format = "a4_unit_record_v2",                                        # L2D-A4s fix1: the check rows hold engine_error and stored_due
  purpose = "L2d-a4o-units",
  label_re = "^l2d_a4own_[0-9]{8}$",                                   # step 2.1 adds its own pattern in its copy
  s4_label = "l2d_s4_20261219", s4_label_re = "^l2d_s4_[0-9]{8}$",     # stage 4: U2 and the replacement F-L2d-U0, read only
  forms = c("U1", "U2", "U3", "U4a", "U4b"),
  new_forms = c("U1", "U3", "U4a", "U4b"),                             # fitted and forecast under the new label; U2 is stage 4's
  members = c("K0", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T", "P"),
  fc_variant = c(U1 = "F-L2d-U1", U2 = "F-L2d-U2", U3 = "F-L2d-U3", U4a = "F-L2d-U4a", U4b = "F-L2d-U4b"),
  fit_variant = c(U1 = "L2d-U1", U2 = "L2d-U2", U3 = "L2d-U3", U4a = "L2d-U4a", U4b = "L2d-U4b"),
  replacement = "F-L2d-U0",                                            # S4 9.1
  alfak = c(Am = "alfak-main", Ad = "alfak-dev"),
  slots = c("K0", "U0r", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T"),
  karst_slots = c("K0", "U0r", "U1", "U2", "U3", "U4a", "U4b"),
  stored_slots = c("K0", "U0r", "U2", "Am", "Ad", "N", "T"),           # records that may have a stored score record
  stored_members = c("K0", "U2", "Am", "Ad", "N", "T"),                # L2D-A4s fix1: members whose completed records on the own landscapes have a stored score (3.13)
  engine_error_text = "engine error caught and recorded",               # L2D-A4s fix1 (3.13; part a's kl2f_engine_share)
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"),
  event_groups = c("iso", "chr", "ctx"),                               # these hold a driver event (amendment 1)
  rates = c("lit1", "lit2", "lit3", "r1"),
  from_values = c("run2", "new_run2", "new_label"),                    # alfak: record in package E; record new, fit in package E; record and fit new
  expected = c(datasets = 2828L, rows = 4576L)
)

ka4u_defect <- function(msg, stop = NULL)
  base::stop(structure(class = c("ka4u_defect", "kl1f_defect", "error", "condition"), list(message = if (is.null(stop)) msg else sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
ka4u_fail <- function(msg, code = 1L, class = "kn_run2_fail")
  base::stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
ka4u_label_ok <- function(x, re = KA4U$label_re) is.character(x) && length(x) == 1L && !is.na(x) && grepl(re, x)
ka4u_tag_ok <- function(tag) is.character(tag) && length(tag) == 1L && !is.na(tag) && grepl("^u[0-9]+$", tag)

# ---- names and ids ------------------------------------------------------------------------------------------------------------

ka4u_arms_of <- function(rate_id) if (rate_id == "r1") "both" else c("oracle", "default")
ka4u_arm_key <- function(arm, rate_id, method) if (arm == "both") "both" else kn_run2_arm_key(arm, rate_id, method)
ka4u_beta_row <- function(arm, beta_own) if (arm == "oracle") beta_own else 5e-5
ka4u_units_id <- function(dataset_id) paste0(dataset_id, "__l2d_a4o_units")
ka4u_units_dir <- function(root, tag) { if (!ka4u_tag_ok(tag)) ka4u_defect("the unit-folder tag must be u followed by digits"); file.path(root, paste0("a4_units_", tag)) }
ka4u_units_file <- function(root, tag, rate_id, row_id) file.path(ka4u_units_dir(root, tag), rate_id, paste0(row_id, ".rds"))

# The place of each record slot: method, forecast variant, arm key. A record that claims another is a defect.
ka4u_places <- function(arm, rate_id) {
  ak <- ka4u_arm_key(arm, rate_id, "karst")
  x <- list(K0 = c(method = "karst", variant = "none", arm = ak),
            U0r = c(method = "karst", variant = KA4U$replacement, arm = ak))
  for (f in KA4U$forms) x[[f]] <- c(method = "karst", variant = KA4U$fc_variant[[f]], arm = ak)
  for (a in names(KA4U$alfak)) x[[a]] <- c(method = KA4U$alfak[[a]], variant = "none", arm = ka4u_arm_key(arm, rate_id, KA4U$alfak[[a]]))
  x$N <- c(method = "ref_neutral", variant = "none", arm = ka4u_arm_key(arm, rate_id, "ref_neutral"))
  x$T <- c(method = "ref_true_landscape", variant = "none", arm = "both")
  x
}
ka4u_fc_id <- function(dataset_id, arm, rate_id, slot) { p <- ka4u_places(arm, rate_id)[[slot]]; kn_run2_fc_id(dataset_id, p[["method"]], p[["arm"]], p[["variant"]]) }
# The fit of a fit slot: default (K0 and the replacement), a form, or an alfak build. list(method, id).
ka4u_fit_of <- function(dataset_id, arm, rate_id, fit_slot) {
  method <- if (fit_slot %in% names(KA4U$alfak)) KA4U$alfak[[fit_slot]] else "karst"
  variant <- if (fit_slot %in% KA4U$forms) KA4U$fit_variant[[fit_slot]] else "default"
  list(method = method, id = kn_run2_fit_id(dataset_id, method, ka4u_arm_key(arm, rate_id, method), variant))
}
ka4u_fit_slot <- function(slot) if (slot %in% c("K0", "U0r")) "default" else slot

# ---- identity, unit measures -------------------------------------------------------------------------------------------------------

# L2D-A4s fix1 (begin; finding 3): FC 6 (b) for EVERY member, T and N included (stage C's version, R/kn_l2d_cpl_fc_lib_Ver3.R lines 361-367), in two parts.
# What one record must hold by itself: the rate (the row's; for T the population's own; relative 1e-12), the engine settings, 5 replicates, test_override FALSE, the five seeds of the data set.
ka4u_abs_b <- function(x, d, beta_want) {
  bad <- character(0)
  if (!isTRUE(length(x$beta_forecast) == 1L && abs(x$beta_forecast - beta_want) <= 1e-12 * beta_want)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(x$engine$settings, KE2$abm) || !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) || !identical(x$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  if (!identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")
  bad
}
# What it must share with a reference record that has an engine: the build and the parent; with `same_rate`, the identical rate.
ka4u_rel_b <- function(info, ref, same_rate) {
  bad <- character(0)
  if (same_rate && !identical(info$rec$beta_forecast, ref$rec$beta_forecast)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(info$rec$engine$build$build_id, ref$rec$engine$build$build_id)) bad <- c(bad, "b4: engine build")
  if (!(identical(info$parent_sha, ref$parent_sha) && !is.na(info$parent_sha))) bad <- c(bad, "b5: parent")
  bad
}
# Check (b) of the record in slot `s`. `engines`: the completed records with an engine, by slot; `def_slot`: the default's slot (K0, U0r or NA). The reference is the first of the default, T and N that has an engine
# and is not the record itself; T's parent is compared as well. ok NA: the check was not made (no engine of its own, or no reference and nothing wrong in itself).
ka4u_check_b <- function(s, engines, def_slot, d, beta_row, beta_own) {
  info <- engines[[s]]
  if (is.null(info)) return(list(ok = NA, reason = ""))
  bad <- ka4u_abs_b(info$rec, d, if (s == "T") beta_own else beta_row)
  cand <- setdiff(c(if (!is.na(def_slot)) def_slot, "T", "N"), s)
  cand <- cand[cand %in% names(engines)]
  if (!length(cand)) return(if (length(bad)) list(ok = FALSE, reason = paste(bad, collapse = "; ")) else list(ok = NA, reason = "b: not made (no record to compare with)"))
  r <- cand[1L]
  bad <- c(bad, ka4u_rel_b(info, engines[[r]], same_rate = s != "T" && r != "T"))
  if (s != "T" && r != "T" && !is.null(engines$T) && !identical(info$parent_sha, engines$T$parent_sha)) bad <- c(bad, "b5: parent")
  bad <- unique(bad)
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))
}
# L2D-A4s fix1 (end)
# copied from kl2f_units_of: the checks of the scorer on a copy whose variant is none, then package E's ke4_units_of_run. `run` NULL = no change. A data frame by horizon.
ka4u_units_of <- function(run, target, scored, no_target = NULL, w1 = kl1f_w1) {
  hz <- KE4$horizons
  if (!is.null(no_target)) return(ka4u_units_blank(NA, no_target))
  if (!is.null(run)) {
    known <- c(unname(KA4U$fc_variant), KA4U$replacement)
    if (!(run$variant %in% known || run$variant %in% fm_rules$variants)) ka4u_defect(paste("unknown variant in a record:", run$variant))
    r2 <- run; if (run$variant %in% known) r2$variant <- "none"
    d <- ke4_run_defect(r2, target$U)
    if (nzchar(d)) ka4u_defect(paste0(run$dataset_id, ": ", d))
  }
  th <- ke4_target_horizons(target)
  ke4_units_of_run(run, th$target, th$scored, w1 = w1)
}
# Rows without measures: a status per horizon and the scored flags.
ka4u_units_blank <- function(scored, status) {
  u <- data.frame(horizon = KE4$horizons, scored = unname(scored), status = status, stringsAsFactors = FALSE)
  for (v in KE4$unit_values) u[[v]] <- NA_real_
  u$w1_failed <- NA; u$truth_out_share <- NA_real_
  u
}

# S4 9.1: the default member. K0 (package E's) where it is completed and passes identity (a) against package E's default fit; else the replacement F-L2d-U0 of stage 4; else none.
ka4u_default <- function(recs, fit_default) {
  ida_k0 <- kl1f_id_a(recs$K0, fit_default)
  if (isTRUE(ida_k0$ok)) return(list(slot = "K0", ida = ida_k0, note = ""))
  if (kl1f_done(recs$U0r)) return(list(slot = "U0r", ida = kl1f_id_a(recs$U0r, fit_default), note = ida_k0$reason))
  list(slot = NA_character_, ida = list(ok = NA, reason = ""), note = paste("no default forecast:", ida_k0$reason))
}

# ---- the record of one data set and arm (pure) ----------------------------------------------------------------------------------------

# id     one-row data frame: dataset_id, base_id (text), landscape_set, group, level, rate_id, seeds, generator, design_id, condition_id, event, twin, beta_own
# arm    "oracle", "default" or "both"
# recs   named list of record infos (slots KA4U$slots; NULL where absent)
# fits   named list by fit slot (default, U1 ... U4b, Am, Ad): list(id, sha_now, result_sha) of that fit
# facts  named list by fit slot: list(has_map, map_outside_Rd)
# target, no_target   the target record, or its recorded reason
# stored named list by slot (KA4U$stored_slots): the stored score units, or NULL
# due    L2D-A4s fix1 (finding 1): the members whose completed record must have a stored score (a record made anew has none)
ka4u_record <- function(id, arm, recs, fits, facts, target, no_target = NULL, stored = list(), due = KA4U$stored_members) {
  d <- id$dataset_id; rate <- id$rate_id
  if (is.null(target) && is.null(no_target)) ka4u_defect(paste0(d, ": neither a target record nor its recorded reason"))
  th <- NULL
  if (is.null(no_target)) { th <- ke4_target_horizons(target); fm_check_target(th$target) }
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  places <- ka4u_places(arm, rate)
  for (nm in names(recs)) {
    info <- recs[[nm]]; if (!kl1f_done(info)) next
    rc <- info$rec; w <- places[[nm]]
    if (is.null(w)) ka4u_defect(paste("unknown record slot", nm))
    if (!identical(as.character(rc$dataset_id), d) || !identical(as.character(rc$method), w[["method"]]) || !identical(as.character(rc$variant), w[["variant"]]) || !identical(as.character(rc$arm), w[["arm"]]))
      ka4u_defect(sprintf("%s: the record of %s is not the record of its place (data set %s, method %s, variant %s, arm %s; wanted %s, %s, %s)", d, nm, rc$dataset_id, rc$method, rc$variant, rc$arm, w[["method"]], w[["variant"]], w[["arm"]]))
  }
  beta_row <- ka4u_beta_row(arm, id$beta_own)
  def <- ka4u_default(recs, fits$default)
  dinfo <- if (is.na(def$slot)) NULL else recs[[def$slot]]
  engines <- Filter(function(i) !is.null(i) && kl1f_done(i) && !is.null(i$rec$engine), recs)                  # L2D-A4s fix1
  cache <- list()
  units_of <- function(info) {
    key <- info$forecast_id %||% paste(info$rec$method, info$rec$arm, info$rec$variant, sep = "|")
    if (!is.null(cache[[key]])) return(cache[[key]])
    u <- ka4u_units_of(info$rec, target, scored, no_target)
    cache[[key]] <<- u
    u
  }
  # L2D-A4s fix1 (begin; findings 1, 3, 5): the check row of one member, with (b) for every member, (c) against another KARST map when the default has none, the engine error and the stored score due
  check_c <- function(member, x) {
    others <- c(if (!is.na(def$slot)) def$slot, setdiff(KA4U$forms, member))
    for (o in others) {
      i <- recs[[o]]
      if (!is.null(i) && kl1f_done(i) && !is.null(i$rec$map)) return(kl1f_id_c(x, i$rec))
    }
    list(ok = NA, reason = "")
  }
  check <- function(member, slot, info, fit_slot, form) {
    done <- !is.null(info) && kl1f_done(info)
    f <- (if (is.null(fit_slot)) NULL else facts[[fit_slot]]) %||% list(has_map = NA, map_outside_Rd = NA_integer_)
    ck <- data.frame(member = member, done = done, source_member = NA_character_, id_a = NA, id_b = NA, id_c = NA, reason = "", map_outside_Rd = as.integer(f$map_outside_Rd), has_map = f$has_map, usable = TRUE,
                     engine_error = done && any(grepl(KA4U$engine_error_text, c(unname(info$rec$status), info$rec$message), fixed = TRUE)), stored_due = done && member %in% due, stringsAsFactors = FALSE)
    why <- character(0)
    if (done) {
      if (!is.null(fit_slot)) {
        a <- if (member == "K0") def$ida else kl1f_id_a(info, fits[[fit_slot]])
        ck$id_a <- a$ok; if (isFALSE(a$ok)) why <- c(why, a$reason)
      }
      b <- ka4u_check_b(slot, engines, def$slot, d, beta_row, id$beta_own)
      ck$id_b <- b$ok; if (nzchar(b$reason)) why <- c(why, b$reason)
      if (form) { cc <- check_c(member, info$rec); ck$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason) }
    }
    if (!is.null(fit_slot) && member != "K0" && isFALSE(def$ida$ok)) ck$usable <- FALSE
    if (isFALSE(ck$id_a) || isFALSE(ck$id_b) || isFALSE(ck$id_c)) ck$usable <- FALSE
    ck$reason <- paste(why, collapse = "; ")
    ck
  }
  checks <- list(); rows <- list()
  add <- function(member, slot, info, source, fit_slot = NULL, form = FALSE) {
    done <- !is.null(info) && kl1f_done(info)
    u <- if (done) units_of(info) else ka4u_units_blank(unname(scored), "missing")
    if (member == "P") u <- ka4u_units_of(NULL, target, scored, no_target)
    u$member <- member; u$source_member <- source
    u$forecast_id <- if (member == "P") paste(d, "fc", "no_change", "both", "none", sep = "__") else if (is.null(info)) NA_character_ else info$forecast_id %||% NA_character_
    u$start_share <- if (member == "P") 1 else if (done) as.numeric(info$rec$start_share %||% NA_real_) else NA_real_
    rows[[length(rows) + 1L]] <<- u
    ck <- check(member, slot, info, fit_slot, form); ck$source_member <- source
    if (member == "P") ck$done <- TRUE                        # "no change" is not a record
    if (member == "K0" && nzchar(def$note)) ck$reason <- paste(c(ck$reason[nzchar(ck$reason)], def$note), collapse = "; ")
    checks[[length(checks) + 1L]] <<- ck
  }
  add("K0", def$slot, dinfo, if (is.na(def$slot)) NA_character_ else if (def$slot == "K0") "K0" else KA4U$replacement, "default")
  for (f in KA4U$forms) add(f, f, recs[[f]], f, f, form = TRUE)
  for (a in names(KA4U$alfak)) add(a, a, recs[[a]], a, a)
  add("N", "N", recs$N, "N")
  add("T", "T", recs$T, "T")
  add("P", NA_character_, NULL, "P")
  # L2D-A4s fix1 (end)
  members <- do.call(rbind, rows); rownames(members) <- NULL
  checks <- do.call(rbind, checks); rownames(checks) <- NULL
  # item D: the KARST records of one data set and arm with equal forecast rate and equal map give identical forecasts
  phys <- recs[intersect(KA4U$karst_slots, names(recs))]
  item_d <- kl1f_item_d(lapply(phys, function(i) if (kl1f_done(i)) i$rec else NULL))
  # item S (L2D-A4s fix1; findings 1, 2): every completed record whose stored score is due; one row per compared horizon and column, one row "not compared" where no stored score was read
  item_s <- do.call(rbind, lapply(due, function(m) {
    s <- if (m == "K0") def$slot else m
    info <- if (is.na(s)) NULL else recs[[s]]
    done <- !is.null(info) && kl1f_done(info)
    if (!done || !(m %in% due)) return(NULL)
    r <- if (!is.null(stored[[s]])) kl1f_item_s_rows(units_of(info), stored[[s]]) else NULL
    if (is.null(r)) data.frame(member = m, compared = FALSE, horizon = NA_real_, column = NA_character_, abs_diff = NA_real_, ours = NA_real_, stringsAsFactors = FALSE)
    else cbind(data.frame(member = m, compared = TRUE, stringsAsFactors = FALSE), r)
  }))
  list(id = id, arm = arm, members = members, checks = checks, item_d = item_d, item_s = item_s)
}

# ---- the units table (pure) --------------------------------------------------------------------------------------------------------------

# One row per data set. `fc`: the rows of part a's two form forecast tables (development rows; id fields, n_tp, beta_own, arm, group, variant). `alfak`: named list by method of part a's alfak forecast tables (rows with fit_from) or NULL.
# Every (data set, arm) must hold exactly the four forecasts of the new forms. `expected`: the counts of the frame, or NULL (tests on small made-up tables).
ka4u_units_table <- function(fc, alfak = list(), expected = KA4U$expected) {
  need <- c(KR2$id_fields, "n_tp", "beta_own", "arm", "group", "variant")
  miss <- setdiff(need, names(fc)); if (length(miss)) ka4u_defect(paste("the forecast rows lack:", paste(miss, collapse = ", ")))
  want <- sort(unname(KA4U$fc_variant[KA4U$new_forms]))
  key <- paste(fc$dataset_id, fc$arm, sep = "\r")
  bad <- tapply(as.character(fc$variant), key, function(v) !identical(sort(v), want))
  if (any(bad)) ka4u_defect(sprintf("%d (data set, arm) row(s) of the forecast tables do not hold exactly the four forms", sum(bad)))
  if (!all(fc$split == "development")) ka4u_defect("a row of the forecast tables is not development")
  if (!all(fc$group %in% KA4U$groups) || !all(fc$rate_id %in% KA4U$rates)) ka4u_defect("an unknown group or rate in the forecast tables")
  if (!all(ifelse(fc$rate_id == "r1", fc$arm == "both", fc$arm %in% c("oracle", "default")))) ka4u_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)")
  one <- fc[!duplicated(key), , drop = FALSE]
  ds <- one[!duplicated(one$dataset_id), , drop = FALSE]
  ds <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]
  arms <- vapply(ds$dataset_id, function(d) paste(sort(one$arm[one$dataset_id == d], method = "radix"), collapse = ";"), "")
  out <- data.frame(task = seq_len(nrow(ds)), chunk = seq_len(nrow(ds)), row_id = ka4u_units_id(ds$dataset_id), kind = "units", purpose = KA4U$purpose,
                    ds[, KR2$id_fields], n_tp = ds$n_tp, beta_own = ds$beta_own, group = ds$group, arms = unname(arms), stringsAsFactors = FALSE)
  from <- function(method, arm) {
    pl <- paste(out$dataset_id, arm, sep = "\r") %in% paste(one$dataset_id, one$arm, sep = "\r")
    v <- ifelse(pl, "run2", "")
    t <- alfak[[method]]
    if (!is.null(t) && nrow(t)) {
      s <- t[t$arm == arm, , drop = FALSE]
      if (!all(s$fit_from %in% c("run2", "label"))) ka4u_defect("an alfak row has a fit_from other than run2 or label")
      m <- match(out$dataset_id, s$dataset_id)
      v[!is.na(m)] <- ifelse(s$fit_from[m[!is.na(m)]] == "label", "new_label", "new_run2")
      if (any(!(paste(s$dataset_id, s$arm, sep = "\r") %in% paste(one$dataset_id, one$arm, sep = "\r")))) ka4u_defect("an alfak row is not a (data set, arm) row of the forms")
    }
    v
  }
  for (a in c("oracle", "default", "both")) { out[[paste0("am_from_", a)]] <- from("alfak-main", a); out[[paste0("ad_from_", a)]] <- from("alfak-dev", a) }
  if (anyDuplicated(out$row_id)) ka4u_defect("duplicate units row id")
  if (!is.null(expected)) {
    nr <- length(unique(key))
    if (nrow(out) != expected[["datasets"]] || nr != expected[["rows"]]) ka4u_defect(sprintf("the forecast tables hold %d data sets and %d (data set, arm) rows; the frame has %d and %d", nrow(out), nr, expected[["datasets"]], expected[["rows"]]), "S-A4-2")
  }
  rownames(out) <- NULL
  out
}
