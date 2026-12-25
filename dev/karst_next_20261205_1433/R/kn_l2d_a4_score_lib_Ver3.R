# L2D-A4s fix2: Ver3 of R/kn_l2d_a4_score_lib_Ver2.R (sha256 bd046cc3538c165f40bd2345273793aeaef1c4252fcf27d20d752dd240e9e7d3), which is unchanged; second fix after the re-check log/L2D_A4_1.3b_recheck.md (findings A, B, C).
# Changed lines are marked `L2D-A4s fix2`. The unit step's files are those of the second version, unchanged.
# L2D-A4s fix1: Ver2 of R/kn_l2d_a4_score_lib.R (sha256 55390be43d2f634ae27aea57a6f8a89b43e9c099e600be056959a150776e2259), which is unchanged; fix round after the audit log/L2D_A4_1.3b.md (findings 1, 3 to 6, 8 to 15,
# remark 19). Changed lines are marked `L2D-A4s fix1` (one line, or a block).
# kn_l2d_a4_score_lib_Ver3.R -- pure functions of the scorer of line L2d, Amendment 4 (step 1.2 part b, L2D_A4_1.2b): unit table, build choice, cells, words, lines, overall answers, pairs, places, stage C's rows again.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2, 3, 5, 6.2; design/D2d_COUPLING_FC_r4.md 5 and 6 (stage C's rows).
# This file reads no file and runs no engine. Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_measures.R, R/kn_forecast_measures.R, R/kn_e4_lib.R, R/kn_l2d_a4_units_lib_Ver2.R (which
# sources R/kn_l1e_fc_lib.R). Functions used of other files: fm_boot_indices, fm_interval, km_seed (measures); kl1f_dg, kl1f_item_s_judge, kl1f_status_class, kl1f_write_tsv, kl1f_check_mirror; ke4_join_cells.
# `split_by` names below are reading names, not the data split; this file holds no data set table.

KA4S <- list(
  version = "L2d a4 score Ver3 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",   # L2D-A4s fix2
  forms = c("U1", "U2", "U3", "U4a", "U4b"),
  members = c("K0", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T", "P"),
  builds = c("Am", "Ad"),
  horizons = c(11, 26, 70),
  # plain names for the sentences; the report may change them here
  names = c(K0 = "the default", U1 = "the form with one shared scale for all copy-number effects", U2 = "the form that separates gain from loss at the reference copy number",
            U3 = "the form that separates gain from loss at every copy number", U4a = "the form with a learned step continuation (starting at 0.5)", U4b = "the form with a learned step continuation (starting at 0.1)",
            alfak = "alfak"),
  margin = 0.10,
  conf_ab = 0.99, conf_c = 0.95, conf_column = 0.95, conf_place = 0.95,
  min_ab = 8L, min_c = 6L, min_column = 6L, min_side = 6L,
  n_boot = 10000L, n_boot2 = 200000L,
  fail_share = 0.05,
  build_min_bases = 3L,
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  pool3_groups = c("iso", "chr", "ctx"), main_rates = c("lit1", "lit2", "lit3"),
  # the ten pairs of forms beside question C (3.20): first minus second
  pairs = data.frame(first = c("U2", "U3", "U4a", "U4b", "U3", "U4a", "U4b", "U4a", "U4b", "U4b"), second = c("U1", "U1", "U1", "U1", "U2", "U2", "U2", "U3", "U3", "U4a"), stringsAsFactors = FALSE),
  classes_final = c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal"),
  left_out_data_sets = 142L,
  unit_values = NULL,
  words = c("not read", "better", "worse", "no difference", "ahead", "behind", "not decided"),
  answers = c("Yes", "In part", "It depends on the landscape", "Not shown", "No", "No answer"),
  tol_stagec = 1e-9,
  # L2D-A4s fix1 (begin): plain names of the six main sets and of the readings (no bare code in a sentence); the stored members item S demands per landscape set; the planned bases of a coupling level
  set_names = c(own_pool3 = "the study's own landscapes with a driver event (missegregation rates 1.1e-4 to 2.2e-3)",
                cpl_str = "the coupled landscapes built as a straight line per chromosome (strongest coupling)",
                cpl_m0p50 = "the coupled landscapes at set coupling -0.50", cpl_m0p25 = "the coupled landscapes at set coupling -0.25",
                cpl_p0p00 = "the coupled landscapes at set coupling 0", cpl_p0p25 = "the coupled landscapes at set coupling +0.25",
                cpl_hng = "the hinge landscapes shown beside set coupling -0.25"),
  reading_names = c(default_arm = "at the default missegregation rate 5e-5", event_free = "on data without an event", sim_abm_karst = "with KARST's simulator alone",
                    build_Am = "against alfak-main", build_Ad = "against alfak-dev", second = "in the second version, where a missing forecast counts as no change", new10 = "on the ten new base landscapes"),
  s_demand = list(own = c("K0", "U2", "Am", "Ad", "N", "T"), cpl = c("K0", "U2", "U3", "U4a", "U4b", "T")),
  s_demand_default_arm = "T",   # L2D-A4s fix2 (finding A): coupling study, old seeds, default arm: stage C forecast only the oracle arm; `T` is one record for both arms, so its stored units are the comparison in both
  no_marks_text = "No start marks were given: no form and level is marked as one whose fit may depend on where it starts.",   # L2D-A4s fix2 (finding B)
  plan_bases = 25L, twin_bases = 15L, events = c("no", "yes")   # per level and event condition 25 (15 old, 10 new); the hinge twin: 15 old, without an event
  # L2D-A4s fix1 (end)
)

ka4s_defect <- function(msg) stop(structure(class = c("ka4s_defect", "kl1f_defect", "error", "condition"), list(message = msg, call = NULL)))

# Bind a list of data frames with the same columns in the same order, column by column (rbind of thousands of frames is slow).
ka4s_bind <- function(x) {
  x <- x[!vapply(x, is.null, NA)]
  if (!length(x)) return(NULL)
  nm <- names(x[[1L]])
  if (anyDuplicated(nm)) ka4s_defect("a table to bind has a column name twice")
  if (!all(vapply(x, function(d) identical(names(d), nm), NA))) ka4s_defect("tables to bind do not have the same columns")
  out <- lapply(nm, function(n) unlist(lapply(x, function(d) d[[n]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}

# ---- 1. The unit table (the contract of step 2.1) -------------------------------------------------------------------------------------

KA4S$contract <- c("landscape_set", "group", "level", "rate", "base", "seeds", "simulator", "event", "design", "twin", "dataset_id", "arm", "horizon", "member", "planned", "usable", "truth_valid",
                   "status", "cause", "pending", "scored", "log_score", "id_a", "id_b", "id_c", "map_outside_Rd", "has_map", "source_member",
                   "engine_error", "stored_due")   # L2D-A4s fix1

# The classes of the planned records that are not completed (6.1 / RS 10): `rows` has dataset_id, arm, method, variant, class.
.ka4s_class_key <- function(dataset_id, arm, method, variant) paste(dataset_id, arm, method, variant, sep = "\r")
# The (method, variant) a member's forecast has, by the source named in the unit record.
ka4s_member_record <- function(member, source_member) {
  if (member == "K0") return(c(method = "karst", variant = if (identical(source_member, KA4U$replacement)) KA4U$replacement else "none"))
  if (member %in% KA4U$forms) return(c(method = "karst", variant = KA4U$fc_variant[[member]]))
  if (member %in% names(KA4U$alfak)) return(c(method = KA4U$alfak[[member]], variant = "none"))
  if (member == "N") return(c(method = "ref_neutral", variant = "none"))
  if (member == "T") return(c(method = "ref_true_landscape", variant = "none"))
  c(method = "none", variant = "none")
}

# L2D-A4s fix1 (finding 14): the fit a member's forecast rests on (NULL for N and T, which have none).
ka4s_fit_variant <- function(member) if (member %in% KA4S$forms) KA4U$fit_variant[[member]] else if (member %in% c("K0", names(KA4U$alfak))) "default" else NULL
# recs: a list of arm records (id, arm, members, checks, item_d, item_s). cells: package E's consequence-4 cells file (used where the record's members hold no truth_valid, the own landscapes). rows: the classification
# rows, or NULL. Returns the long unit table with the columns of KA4S$contract plus the other unit values.
ka4s_unit_table <- function(recs, cells = NULL, rows = NULL, fit_rows = NULL) {   # L2D-A4s fix1
  if (!length(recs)) ka4s_defect("no unit record")
  fl <- if (is.null(fit_rows) || !nrow(fit_rows)) character(0) else stats::setNames(as.character(fit_rows$class), .ka4s_class_key(fit_rows$dataset_id, fit_rows$arm, fit_rows$method, fit_rows$variant))   # L2D-A4s fix1
  cl <- if (is.null(rows) || !nrow(rows)) character(0) else stats::setNames(as.character(rows$class), .ka4s_class_key(rows$dataset_id, rows$arm, rows$method, rows$variant))
  one <- lapply(recs, function(r) {
    i <- r$id; m <- r$members; ck <- r$checks
    names(m)[names(m) == "base"] <- "w1_base"                        # package E's measure `base` (a W1 distance); `base` here is the base landscape
    n <- nrow(m)
    base <- data.frame(landscape_set = as.character(i$landscape_set), group = as.character(i$group), level = as.character(i$level), rate = as.character(i$rate_id), base = as.character(i$base_id),
                       seeds = as.character(i$seeds), simulator = as.character(i$generator), event = as.character(i$event), design = as.character(i$design_id), twin = as.character(i$twin),
                       dataset_id = as.character(i$dataset_id), arm = as.character(r$arm), stringsAsFactors = FALSE)
    x <- cbind(base[rep(1L, n), , drop = FALSE], m)
    k <- match(x$member, ck$member)
    if (anyNA(k)) ka4s_defect(sprintf("%s: a member of the record has no check row", i$dataset_id))
    lack <- setdiff(c("member", "done", "source_member", "id_a", "id_b", "id_c", "map_outside_Rd", "has_map", "usable", "engine_error", "stored_due"), names(ck))   # L2D-A4s fix1
    if (length(lack)) ka4s_defect(sprintf("%s: the check rows lack: %s", i$dataset_id, paste(lack, collapse = ", ")))                                              # L2D-A4s fix1
    for (cn in c("usable", "id_a", "id_b", "id_c", "map_outside_Rd", "has_map", "done", "engine_error", "stored_due")) x[[cn]] <- ck[[cn]][k]                     # L2D-A4s fix1
    x$condition_id <- as.character(i$condition_id); x$design_id <- as.character(i$design_id); x$generator <- as.character(i$generator); x$rate_id <- as.character(i$rate_id)
    x$beta_own <- as.numeric(i$beta_own)
    tv <- if ("truth_valid" %in% names(x)) as.logical(x$truth_valid) else rep(NA, n)        # the same columns in the same order for records with and without it
    x$truth_valid <- NULL; x$truth_valid <- tv
    if (anyDuplicated(names(x))) ka4s_defect(paste("a column name appears twice in the unit table:", paste(unique(names(x)[duplicated(names(x))]), collapse = ", ")))
    x
  })
  U <- ka4s_bind(one)
  U$planned <- TRUE
  # truth validity: the record's own (the coupling study), else the cells file (the own landscapes)
  need <- is.na(U$truth_valid)
  if (any(need)) {
    if (is.null(cells)) ka4s_defect("the cells file of package E is needed for the truth validity of the own landscapes")
    J <- ke4_join_cells(U[need, , drop = FALSE], cells)
    U$truth_valid[need] <- J$truth_valid
  }
  U$truth_valid <- U$truth_valid %in% TRUE
  U$cause <- ""
  U$pending <- FALSE
  miss <- U$status == "missing" & U$member != "P"
  if (any(miss)) {
    rk <- vapply(which(miss), function(j) {
      mr <- ka4s_member_record(U$member[j], U$source_member[j])
      ak <- ka4u_arm_key(U$arm[j], U$rate[j], mr[["method"]])
      .ka4s_class_key(U$dataset_id[j], ak, mr[["method"]], mr[["variant"]])
    }, "")
    c1 <- unname(cl[rk])
    # L2D-A4s fix1 (begin; finding 14): `input_missing` is settled only when the fit's own class is final; the row then counts as that failure of the member. Without the fit rows it stays open.
    im <- which(!is.na(c1) & c1 == "input_missing")
    for (k in im) {
      j <- which(miss)[k]
      v <- ka4s_fit_variant(U$member[j])
      if (is.null(v)) next
      mr <- ka4s_member_record(U$member[j], U$source_member[j])
      fc <- unname(fl[.ka4s_class_key(U$dataset_id[j], ka4u_arm_key(U$arm[j], U$rate[j], mr[["method"]]), mr[["method"]], v)])
      if (!is.na(fc) && fc %in% KA4S$classes_final) c1[k] <- fc
    }
    U$cause[miss] <- paste("missing:", ifelse(is.na(c1), "not classified", c1))
    U$pending[miss] <- !(c1 %in% KA4S$classes_final)
    # L2D-A4s fix1 (end)
  }
  other <- U$status != "ok" & !miss
  if (any(other)) U$cause[other] <- kl1f_status_class(U$status[other])
  dup <- duplicated(paste(U$landscape_set, U$dataset_id, U$arm, U$horizon, U$member, sep = "\r"))
  if (any(dup)) ka4s_defect("a data set, arm, horizon and member appears twice in the unit table")
  first <- KA4S$contract
  U <- U[, c(first, setdiff(names(U), c(first, "condition_id", "design_id", "generator", "rate_id", "beta_own", "done", "forecast_id"))), drop = FALSE]
  U[order(U$landscape_set, U$dataset_id, U$arm, U$horizon, match(U$member, KA4S$members), method = "radix"), , drop = FALSE]
}

# The wide frame: one row per unit (landscape set, data set, arm, horizon) and one column per member.
ka4s_wide <- function(U) {
  key <- paste(U$landscape_set, U$dataset_id, U$arm, U$horizon, sep = "\r")
  ids <- unique(key)
  U$k <- match(key, ids)
  UF <- U[!duplicated(U$k), c("landscape_set", "group", "level", "rate", "base", "seeds", "simulator", "event", "design", "twin", "dataset_id", "arm", "horizon", "truth_valid"), drop = FALSE]
  UF <- UF[order(U$k[!duplicated(U$k)]), , drop = FALSE]; rownames(UF) <- NULL
  n <- length(ids); M <- KA4S$members
  blank <- function(v) matrix(v, n, length(M), dimnames = list(NULL, M))
  LS <- blank(NA_real_); OK <- blank(FALSE); BAD <- blank(FALSE); HM <- blank(NA); ST <- blank("missing"); CA <- blank("")
  idx <- cbind(U$k, match(U$member, M))
  if (anyNA(idx)) ka4s_defect("an unknown member in the unit table")
  LS[idx] <- U$log_score
  OK[idx] <- U$status == "ok" & is.finite(U$log_score) & !(U$usable %in% FALSE)
  fitted <- U$member %in% c("K0", KA4S$forms, KA4S$builds)
  # L2D-A4s fix1 (begin; findings 3, 5): a completed forecast whose check was not made is open: (b) for every member, (a) and map_outside_Rd for the fitted ones, (c) for the forms
  done_ok <- U$status == "ok" & U$member != "P"
  not_made <- (done_ok & is.na(U$id_b)) | (done_ok & fitted & (is.na(U$id_a) | is.na(U$map_outside_Rd))) | (done_ok & U$member %in% KA4S$forms & is.na(U$id_c))
  bad <- U$usable %in% FALSE | (!is.na(U$map_outside_Rd) & U$map_outside_Rd > 0L) | (fitted & U$has_map %in% TRUE & is.na(U$map_outside_Rd)) | U$pending %in% TRUE | not_made
  BAD[idx] <- bad
  ER <- blank(FALSE); ER[idx] <- U$engine_error %in% TRUE
  CF <- blank(FALSE); CF[idx] <- U$id_c %in% FALSE
  OR <- blank(FALSE); OR[idx] <- !is.na(U$map_outside_Rd) & U$map_outside_Rd > 0L
  # L2D-A4s fix1 (end)
  HM[idx] <- U$has_map; ST[idx] <- U$status; CA[idx] <- U$cause
  for (j in seq_along(M)) if (nrow(UF) && !all(paste(UF$landscape_set, UF$dataset_id, UF$arm, UF$horizon, sep = "\r") %in% key[U$member == M[j]])) ka4s_defect(paste("member", M[j], "has no row for some unit"))
  list(UF = UF, LS = LS, OK = OK, BAD = BAD, HM = HM, ST = ST, CA = CA, ER = ER, CF = CF, OR = OR)   # L2D-A4s fix1
}

# ---- 2. The alfak build (3.14) ---------------------------------------------------------------------------------------------------------

ka4s_build_group <- function(UF) ifelse(UF$landscape_set == "cpl", "cpl", ifelse(UF$rate == "r1", "r1", ifelse(UF$group %in% KA4S$pool3_groups, "pool3", UF$group)))

# Folds: order by the sha256 of `L2A|fold|<group>|<base>`, alternating 1, 2; in the coupling study separately within old and new seeds. `bases`, `seeds` aligned.
ka4s_folds <- function(bases, seeds, group) {
  h <- vapply(bases, function(b) digest::digest(enc2utf8(paste("L2A|fold", group, b, sep = "|")), algo = "sha256", serialize = FALSE), "")
  part <- if (group == "cpl") as.character(seeds) else rep("all", length(bases))
  fold <- integer(length(bases))
  for (p in unique(part)) { i <- which(part == p); o <- i[order(h[i], method = "radix")]; fold[o] <- rep_len(1:2, length(o)) }
  stats::setNames(fold, bases)
}
# The choice per (build group, arm, base): list(table, choice). The fold's build is judged on the OTHER fold's bases.
ka4s_builds <- function(W) {
  UF <- W$UF
  bg <- ka4s_build_group(UF)
  tw <- UF$twin == "yes"
  grid <- unique(data.frame(group = bg[!tw], arm = UF$arm[!tw], stringsAsFactors = FALSE))
  grid <- grid[order(grid$group, grid$arm, method = "radix"), , drop = FALSE]
  tabs <- list(); ch <- list()
  for (g in seq_len(nrow(grid))) {
    sel <- bg == grid$group[g] & UF$arm == grid$arm[g] & !tw
    bases <- sort(unique(UF$base[sel]), method = "radix")
    seeds <- UF$seeds[sel][match(bases, UF$base[sel])]
    fold <- ka4s_folds(bases, seeds, grid$group[g])
    use <- sel & UF$truth_valid & W$OK[, "Am"] & W$OK[, "Ad"]
    d <- tapply(W$LS[use, "Ad"] - W$LS[use, "Am"], factor(UF$base[use], levels = bases), mean)
    d <- stats::setNames(as.numeric(d), bases)
    open <- any(W$BAD[sel, c("Am", "Ad")])                                       # L2D-A4s fix1 (finding 4): an open check on either build leaves the choice of this group and arm open
    for (j in 1:2) {
      mine <- bases[fold[bases] == j]
      other <- d[bases[fold[bases] != j]]; other <- other[is.finite(other)]
      med <- if (length(other)) stats::median(other) else NA_real_
      pick <- if (length(other) < KA4S$build_min_bases) "Ad" else if (med > 0) "Ad" else if (med < 0) "Am" else "Ad"
      tabs[[length(tabs) + 1L]] <- data.frame(group = grid$group[g], arm = grid$arm[g], fold = j, n_bases_judged = length(mine), build = pick, other_fold_median = med, other_fold_bases = length(other),
                                              other_fold_units = sum(use & UF$base %in% bases[fold[bases] != j]), open_check = open, stringsAsFactors = FALSE)   # L2D-A4s fix1
      if (length(mine)) ch[[length(ch) + 1L]] <- data.frame(group = grid$group[g], arm = grid$arm[g], base = mine, fold = j, build = pick, open_check = open, stringsAsFactors = FALSE)
    }
  }
  list(table = do.call(rbind, tabs), choice = do.call(rbind, ch))
}
# The chosen build of every unit ("Am" or "Ad"). A twin unit takes its base's build (3.18).
ka4s_astar <- function(W, builds) {
  k <- match(paste(ka4s_build_group(W$UF), W$UF$arm, W$UF$base, sep = "\r"), paste(builds$choice$group, builds$choice$arm, builds$choice$base, sep = "\r"))
  if (anyNA(k)) ka4s_defect("a unit's base has no build choice")
  builds$choice$build[k]
}

# L2D-A4s fix1 (finding 4): per unit, whether the choice of its build group and arm is open.
ka4s_aopen <- function(W, builds) {
  k <- match(paste(ka4s_build_group(W$UF), W$UF$arm, W$UF$base, sep = "\r"), paste(builds$choice$group, builds$choice$arm, builds$choice$base, sep = "\r"))
  if (anyNA(k)) ka4s_defect("a unit's base has no build choice")
  builds$choice$open_check[k]
}

# ---- 3. Cells and readings (2.5) ---------------------------------------------------------------------------------------------------------

ka4s_cells <- function() {
  own <- c("pool3", "lit1", "lit2", "lit3", "r1", "bg-G", "bg-MG", "iso", "chr", "ctx")
  cpl <- c(KA4S$levels, KA4S$twin)
  data.frame(cell = c(paste0("own_", own), paste0("cpl_", cpl)), landscape_set = c(rep("own", length(own)), rep("cpl", length(cpl))), key = c(own, cpl),
             main = c(own == "pool3", cpl %in% KA4S$levels), stringsAsFactors = FALSE)
}
ka4s_in_cell <- function(UF, cell) {
  set <- sub("_.*$", "", cell); k <- sub("^[a-z]+_", "", cell)
  if (set == "cpl") return(UF$landscape_set == "cpl" & UF$level == k & UF$twin == (if (k == KA4S$twin) "yes" else "no"))
  own <- UF$landscape_set == "own"
  p3 <- UF$group %in% KA4S$pool3_groups; lit <- UF$rate %in% KA4S$main_rates
  switch(k, pool3 = own & p3 & lit, lit1 = , lit2 = , lit3 = own & p3 & UF$rate == k, r1 = own & UF$rate == "r1",
         `bg-G` = , `bg-MG` = own & UF$group == k & lit, iso = , chr = , ctx = own & UF$group == k & lit, ka4s_defect(paste("unknown cell", cell)))
}
ka4s_readings <- function(cell) {
  base <- data.frame(reading = c("main", "day11", "day26", "day70", "default_arm", "sim_abm_karst", "sim_abm_alfak", "build_Am", "build_Ad"),
                     arm_view = c("oracle", "oracle", "oracle", "oracle", "default", "oracle", "oracle", "oracle", "oracle"),
                     day = c(NA, 11, 26, 70, NA, NA, NA, NA, NA), sim = c(NA, NA, NA, NA, NA, "abm_karst", "abm_alfak", NA, NA),
                     event = NA_character_, seeds = NA_character_, build = c(rep("chosen", 7L), "Am", "Ad"), stringsAsFactors = FALSE)
  # L2D-A4s fix1 (begin; finding 11): own_r1 pools data with and without an event; the two stand beside it
  if (cell == "own_r1")
    return(rbind(base, data.frame(reading = c("event_free", "event_with"), arm_view = "oracle", day = NA_real_, sim = NA_character_, event = c("no", "yes"), seeds = NA_character_, build = "chosen", stringsAsFactors = FALSE)))
  # L2D-A4s fix1 (end)
  if (sub("_.*$", "", cell) != "cpl") return(base)
  more <- data.frame(reading = c("event_free", "event_with"), arm_view = "oracle", day = NA_real_, sim = NA_character_, event = c("no", "yes"), seeds = NA_character_, build = "chosen", stringsAsFactors = FALSE)
  if (sub("^cpl_", "", cell) != KA4S$twin)
    more <- rbind(more, data.frame(reading = c("new10", "old15"), arm_view = "oracle", day = NA_real_, sim = NA_character_, event = NA_character_, seeds = c("new", "old"), build = "chosen", stringsAsFactors = FALSE))
  rbind(base, more)
}
# The units of one cell and reading (before any missing-result rule): a logical per unit.
ka4s_scope <- function(UF, cell, rd) {
  arms <- if (rd$arm_view == "oracle") c("oracle", "both") else c("default", "both")
  s <- ka4s_in_cell(UF, cell) & UF$arm %in% arms
  if (!is.na(rd$day)) s <- s & UF$horizon == rd$day
  if (!is.na(rd$sim)) s <- s & UF$simulator == rd$sim
  if (!is.na(rd$event)) s <- s & UF$event == rd$event
  if (!is.na(rd$seeds)) s <- s & UF$seeds == rd$seeds
  s
}

# ---- 4. Statistics and words (2.1) --------------------------------------------------------------------------------------------------------

ka4s_boot_key <- function(cell, reading) paste("L2A|boot", cell, reading, sep = "|")
.ka4s_rowmed <- function(m) if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(m) else apply(m, 1L, stats::median)

# A cache of the index matrices: the same key and the same base landscapes give the same resamples (all members of a cell share them).
ka4s_new_cache <- function() new.env(parent = emptyenv())
.ka4s_idx <- function(cache, key, ids, n_boot) {
  k <- paste(key, n_boot, paste(ids, collapse = ","), sep = "#")
  if (is.null(cache[[k]])) cache[[k]] <- fm_boot_indices(ids, key, n_boot)$idx
  cache[[k]]
}
# D, Gamma and their intervals. `base` per unit, `s` = LS(X) - LS(Y), `g` = LS(T) - LS(Y). D = median over bases of the per-base mean; one index matrix for D and Gamma (and for D / Gamma).
# `conf` may hold several levels; the intervals come back per level. Returns list(n_base, D, gamma, ratio, lo, hi, g_lo, g_hi, r_lo, r_hi (matrices or vectors by conf)).
ka4s_stat <- function(base, s, g, key, n_boot, conf, cache = ka4s_new_cache()) {
  ids <- sort(unique(as.character(base)), method = "radix")
  nc <- length(conf)
  out <- list(n_base = length(ids), D = NA_real_, gamma = NA_real_, ratio = NA_real_, lo = rep(NA_real_, nc), hi = rep(NA_real_, nc), g_lo = rep(NA_real_, nc), g_hi = rep(NA_real_, nc),
              r_lo = rep(NA_real_, nc), r_hi = rep(NA_real_, nc))
  if (!length(ids)) return(out)
  f <- factor(as.character(base), levels = ids)
  sb <- as.numeric(tapply(s, f, mean)); gb <- as.numeric(tapply(g, f, mean))
  idx <- .ka4s_idx(cache, key, ids, n_boot)
  Dstar <- .ka4s_rowmed(matrix(sb[idx], nrow = n_boot)); Gstar <- .ka4s_rowmed(matrix(gb[idx], nrow = n_boot))
  out$D <- stats::median(sb); out$gamma <- stats::median(gb)
  pos <- Gstar > 0
  if (isTRUE(out$gamma > 0)) out$ratio <- out$D / out$gamma
  for (i in seq_len(nc)) {
    d <- fm_interval(Dstar, conf[i]); gg <- fm_interval(Gstar, conf[i]); r <- fm_interval((Dstar / Gstar)[pos], conf[i])
    out$lo[i] <- d[1L]; out$hi[i] <- d[2L]; out$g_lo[i] <- gg[1L]; out$g_hi[i] <- gg[2L]; out$r_lo[i] <- r[1L]; out$r_hi[i] <- r[2L]
  }
  out
}
# The word of a comparison, in the order of 2.1. `open`: a check of section 5 on one of the two members is open. Returns list(word, why) (why: "bases" or "check" for `not read`).
ka4s_word <- function(n_base, D, D_lo, D_hi, gamma, g_lo, min_base, open = FALSE, margin = KA4S$margin) {
  r <- function(w, why = "") list(word = w, why = why)
  if (isTRUE(open)) return(r("not read", "check"))
  if (!isTRUE(n_base >= min_base) || !isTRUE(is.finite(D_lo)) || !isTRUE(is.finite(D_hi))) return(r("not read", "bases"))
  if (isTRUE(g_lo > 0)) {
    m <- margin * gamma
    if (isTRUE(D > m) && isTRUE(D_lo > 0)) return(r("better"))
    if (isTRUE(D < -m) && isTRUE(D_hi < 0)) return(r("worse"))
    if (isTRUE(D_lo >= -m) && isTRUE(D_hi <= m)) return(r("no difference"))
  }
  if (isTRUE(D_lo > 0)) return(r("ahead"))
  if (isTRUE(D_hi < 0)) return(r("behind"))
  r("not decided")
}
# The word of question C: FC's row states first (not_readable, then fail), then the word.
ka4s_word_c <- function(n_base, D, D_lo, D_hi, gamma, g_lo, open, share_no_form, margin = KA4S$margin) {
  if (isTRUE(open)) return(list(word = "not_readable", why = "check"))
  if (isTRUE(share_no_form > KA4S$fail_share)) return(list(word = "fail", why = ""))
  ka4s_word(n_base, D, D_lo, D_hi, gamma, g_lo, KA4S$min_c, FALSE, margin)
}
ka4s_place_word <- function(n_base, lo, hi) {
  if (!isTRUE(n_base >= KA4S$min_side) || !is.finite(lo) || !is.finite(hi)) return("not read")
  if (lo > 0) "above" else if (hi < 0) "below" else "not shown to differ"
}
ka4s_sign_word <- function(n_base, lo, hi) {
  if (!isTRUE(n_base >= KA4S$min_side) || !is.finite(lo) || !is.finite(hi)) return("not read")
  if (lo > 0) "higher" else if (hi < 0) "lower" else "no difference shown"
}

# ---- 5. The values and lists of one cell and reading ------------------------------------------------------------------------------------

# Values of the chosen (or fixed) alfak build per unit: list(LS, OK, BAD).
ka4s_build_values <- function(W, astar, open = NULL) {   # L2D-A4s fix1: `open`: the choice is open for these units (chosen build only)
  i <- cbind(seq_len(nrow(W$UF)), match(astar, colnames(W$LS)))
  list(LS = W$LS[i], OK = W$OK[i], BAD = W$BAD[i], OPEN = if (is.null(open)) rep(FALSE, nrow(W$UF)) else open)
}
# The lists of 2.6. `list`: main (K0, all five forms, the build, T), second (every unit with valid truth; a missing forecast is scored as P), fc53 (the form, K0, T; question C).
ka4s_list <- function(W, scope, ya, list_name, form = NULL) {
  tv <- scope & W$UF$truth_valid
  switch(list_name,
         main = tv & W$OK[, "K0"] & apply(W$OK[, KA4S$forms, drop = FALSE], 1L, all) & ya$OK & W$OK[, "T"],
         second = tv & W$OK[, "P"],
         fc53 = tv & W$OK[, form] & W$OK[, "K0"] & W$OK[, "T"],
         ka4s_defect(paste("unknown list", list_name)))
}
# The log score of a member on the units of a list; in the second version a missing forecast takes P's.
.ka4s_vals <- function(W, ya, member, L, second) {
  v <- if (member == "Astar") ya$LS[L] else W$LS[L, member]
  if (!second) return(v)
  ok <- if (member == "Astar") ya$OK[L] else W$OK[L, member]
  ifelse(ok, v, W$LS[L, "P"])
}
# Any check open on a member (or the chosen build) in the units of a scope.
.ka4s_open <- function(W, ya, members, scope) {
  for (m in members) {
    b <- if (m == "Astar") ya$BAD else W$BAD[, m]
    if (any(b[scope])) return(TRUE)
  }
  FALSE
}

# One question of one cell and reading on one list. question: "A" (K0 vs the build), "B" (form vs the build), "C" (form vs K0). Returns a one-row data frame.
ka4s_question <- function(W, ya, cell, rd, question, form, list_name, scope, cache, n_boot) {
  x <- if (question == "A") "K0" else form
  y <- if (question == "C") "K0" else "Astar"
  L <- ka4s_list(W, scope, ya, list_name, form = x)
  second <- list_name == "second"
  s <- .ka4s_vals(W, ya, x, L, second) - .ka4s_vals(W, ya, y, L, second)
  g <- .ka4s_vals(W, ya, "T", L, second) - .ka4s_vals(W, ya, y, L, second)
  open <- .ka4s_open(W, ya, c(x, y, "T"), scope) || (y == "Astar" && any(ya$OPEN[scope]))   # L2D-A4s fix1 (finding 4)
  conf <- if (question == "C") KA4S$conf_c else c(KA4S$conf_ab, KA4S$conf_column)
  key <- ka4s_boot_key(cell, rd$reading)
  st <- ka4s_stat(W$UF$base[L], s, g, key, n_boot, conf, cache)
  tv <- scope & W$UF$truth_valid
  den <- sum(tv & W$OK[, "K0"]); num <- if (question == "A") 0L else sum(tv & W$OK[, "K0"] & !W$OK[, x])
  share <- if (question == "C" && den > 0) num / den else NA_real_
  if (question == "C") {
    w <- ka4s_word_c(st$n_base, st$D, st$lo[1L], st$hi[1L], st$gamma, st$g_lo[1L], open, share)
    w95 <- list(word = NA_character_)
  } else {
    w <- ka4s_word(st$n_base, st$D, st$lo[1L], st$hi[1L], st$gamma, st$g_lo[1L], KA4S$min_ab, open)
    w95 <- ka4s_word(st$n_base, st$D, st$lo[2L], st$hi[2L], st$gamma, st$g_lo[2L], KA4S$min_column, open)
  }
  # the word under the margin T - K0 (2.1, for the appendix): the same D and resamples, the yardstick from the default
  k0 <- list(word = NA_character_); gamma_k0 <- NA_real_
  if (question != "C") {
    st0 <- ka4s_stat(W$UF$base[L], s, .ka4s_vals(W, ya, "T", L, second) - .ka4s_vals(W, ya, "K0", L, second), key, n_boot, KA4S$conf_ab, cache)
    k0 <- ka4s_word(st0$n_base, st0$D, st0$lo[1L], st0$hi[1L], st0$gamma, st0$g_lo[1L], KA4S$min_ab, open)
    gamma_k0 <- st0$gamma
  }
  pos <- isTRUE(st$g_lo[1L] > 0)
  n_valid <- sum(tv)
  data.frame(cell = cell, reading = rd$reading, question = question, form = if (question == "A") "K0" else form, list = list_name,
             n_valid_units = n_valid, n_units = sum(L), share_lost = if (n_valid > 0) 1 - sum(L) / n_valid else NA_real_, n_base = st$n_base,
             fewer_than_10_bases = st$n_base < 10L && st$n_base >= (if (question == "C") KA4S$min_c else KA4S$min_ab),
             D = st$D, D_low = st$lo[1L], D_high = st$hi[1L], gamma = st$gamma, gamma_low = st$g_lo[1L], gamma_high = st$g_hi[1L], margin = KA4S$margin * st$gamma,
             pct = if (pos) 100 * st$ratio else NA_real_, pct_low = if (pos) 100 * st$r_lo[1L] else NA_real_, pct_high = if (pos) 100 * st$r_hi[1L] else NA_real_,
             word = w$word, not_read_why = w$why, word95 = w95$word, gamma_T_minus_K0 = gamma_k0, word_margin_T_minus_K0 = k0$word,
             D_low95 = if (question == "C") NA_real_ else st$lo[2L], D_high95 = if (question == "C") NA_real_ else st$hi[2L], gamma_low95 = if (question == "C") NA_real_ else st$g_lo[2L],
             n_fail_den = if (question == "C") den else NA_integer_, n_fail_num = if (question == "C") num else NA_integer_, share_no_form = share,
             word_200k = NA_character_, depends_on_draw = NA, dagger = FALSE, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
}
# The second look of a main word (2.1): 200,000 resamples, key with |200k. Returns the word.
ka4s_second_look <- function(W, ya, cell, rd, question, form, scope, cache, n_boot2, row) {
  x <- if (question == "A") "K0" else form
  y <- if (question == "C") "K0" else "Astar"
  L <- ka4s_list(W, scope, ya, "main", form = x)
  s <- .ka4s_vals(W, ya, x, L, FALSE) - .ka4s_vals(W, ya, y, L, FALSE)
  g <- .ka4s_vals(W, ya, "T", L, FALSE) - .ka4s_vals(W, ya, y, L, FALSE)
  conf <- if (question == "C") KA4S$conf_c else KA4S$conf_ab
  st <- ka4s_stat(W$UF$base[L], s, g, paste0(ka4s_boot_key(cell, rd$reading), "|200k"), n_boot2, conf, cache)
  open <- identical(row$not_read_why, "check")
  if (question == "C") ka4s_word_c(st$n_base, st$D, st$lo[1L], st$hi[1L], st$gamma, st$g_lo[1L], open, row$share_no_form)$word
  else ka4s_word(st$n_base, st$D, st$lo[1L], st$hi[1L], st$gamma, st$g_lo[1L], KA4S$min_ab, open)$word
}

# The places of the members against neutral and "no change" (2.4): 95%, on the main list (where N has a result for the place against N).
ka4s_place <- function(W, ya, cell, rd, scope, cache, n_boot) {
  L <- ka4s_list(W, scope, ya, "main")
  key <- ka4s_boot_key(cell, rd$reading)
  out <- list()
  for (m in c("K0", KA4S$forms, "Astar")) for (ref in c("N", "P")) {
    Lr <- L & W$OK[, ref]
    s <- .ka4s_vals(W, ya, m, Lr, FALSE) - W$LS[Lr, ref]
    st <- ka4s_stat(W$UF$base[Lr], s, s, key, n_boot, KA4S$conf_place, cache)
    open <- .ka4s_open(W, ya, c(m, ref), scope) || (m == "Astar" && any(ya$OPEN[scope]))   # L2D-A4s fix1 (finding 10)
    out[[length(out) + 1L]] <- data.frame(cell = cell, reading = rd$reading, member = m, against = ref, n_units = sum(Lr), n_lost_ref = sum(L & !W$OK[, ref]), n_base = st$n_base,
                                          D = st$D, D_low = st$lo[1L], D_high = st$hi[1L], place = if (open) "not read" else ka4s_place_word(st$n_base, st$lo[1L], st$hi[1L]), check_open = open, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
# The ten pairs of forms (3.20): D with its 95% interval on the main list with the cell's resamples; sign word.
ka4s_pairs_cell <- function(W, ya, cell, rd, scope, cache, n_boot) {
  L <- ka4s_list(W, scope, ya, "main")
  key <- ka4s_boot_key(cell, rd$reading)
  out <- lapply(seq_len(nrow(KA4S$pairs)), function(i) {
    a <- KA4S$pairs$first[i]; b <- KA4S$pairs$second[i]
    s <- W$LS[L, a] - W$LS[L, b]
    st <- ka4s_stat(W$UF$base[L], s, s, key, n_boot, KA4S$conf_c, cache)
    open <- .ka4s_open(W, ya, c(a, b), scope)
    data.frame(pair = paste(a, b, sep = "-"), cell = cell, reading = rd$reading, n_units = sum(L), n_base = st$n_base, D = st$D, D_low = st$lo[1L], D_high = st$hi[1L],
               sign = if (open) "not read" else ka4s_sign_word(st$n_base, st$lo[1L], st$hi[1L]), check_open = open, stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# All cells, readings, questions. builds: ka4s_builds(W). dagger: data frame form, level, seeds (or NULL). Returns list(cells, place, pairs, units_per_base).
ka4s_tables <- function(W, builds, dagger = NULL, n_boot = KA4S$n_boot, n_boot2 = KA4S$n_boot2) {
  cache <- ka4s_new_cache()
  chosen <- ka4s_astar(W, builds)
  aopen <- ka4s_aopen(W, builds)   # L2D-A4s fix1
  cells <- ka4s_cells()
  R <- list(); P <- list(); Q <- list(); B <- list()
  for (ci in seq_len(nrow(cells))) {
    cell <- cells$cell[ci]
    if (!any(ka4s_in_cell(W$UF, cell))) next
    rds <- ka4s_readings(cell)
    for (ri in seq_len(nrow(rds))) {
      rd <- rds[ri, , drop = FALSE]
      scope <- ka4s_scope(W$UF, cell, rd)
      if (!any(scope)) next
      astar <- if (rd$build == "chosen") chosen else rep(rd$build, nrow(W$UF))
      ya <- ka4s_build_values(W, astar, if (rd$build == "chosen") aopen else NULL)   # L2D-A4s fix1
      rows <- list()
      for (list_name in if (rd$reading == "main") c("main", "second") else "main") {
        rows <- c(rows, list(ka4s_question(W, ya, cell, rd, "A", "K0", list_name, scope, cache, n_boot)))
        for (f in KA4S$forms) rows <- c(rows, list(ka4s_question(W, ya, cell, rd, "B", f, list_name, scope, cache, n_boot), ka4s_question(W, ya, cell, rd, "C", f, list_name, scope, cache, n_boot)))
      }
      if (rd$reading == "main") for (f in KA4S$forms) rows <- c(rows, list(ka4s_question(W, ya, cell, rd, "C", f, "fc53", scope, cache, n_boot)))
      rows <- do.call(rbind, rows)
      rows$landscape_set <- cells$landscape_set[ci]; rows$main_cell <- cells$main[ci]
      if (!is.null(dagger) && nrow(dagger) && cell != paste0("cpl_", KA4S$twin) && cells$landscape_set[ci] == "cpl") {
        seeds_in <- unique(W$UF$seeds[scope])
        mk <- dagger$form[dagger$level == sub("^cpl_", "", cell) & dagger$seeds %in% seeds_in]
        rows$dagger <- rows$question != "A" & rows$form %in% mk
      }
      if (cells$main[ci] && rd$reading == "main") {
        for (i in which(rows$list == "main" & !(rows$word %in% c("fail", "not_readable")) & rows$not_read_why != "check")) {
          rows$word_200k[i] <- ka4s_second_look(W, ya, cell, rd, rows$question[i], rows$form[i], scope, cache, n_boot2, rows[i, ])
          rows$depends_on_draw[i] <- !identical(rows$word_200k[i], rows$word[i])
        }
        L <- ka4s_list(W, scope, ya, "main")
        if (any(L)) { t1 <- table(W$UF$base[L]); B[[length(B) + 1L]] <- data.frame(cell = cell, base = names(t1), n_units = as.integer(t1), stringsAsFactors = FALSE) }
      }
      R[[length(R) + 1L]] <- rows
      P[[length(P) + 1L]] <- ka4s_place(W, ya, cell, rd, scope, cache, n_boot)
      if (cells$main[ci] && rd$reading %in% c("main", "new10", "old15", "day11", "day26", "day70")) Q[[length(Q) + 1L]] <- ka4s_pairs_cell(W, ya, cell, rd, scope, cache, n_boot)
    }
  }
  bind <- function(x) { if (!length(x)) return(NULL); y <- do.call(rbind, x); rownames(y) <- NULL; y }
  list(cells = bind(R), place = bind(P), pairs = bind(Q), units_per_base = bind(B))
}

# ---- 6. Lines (2.3) ----------------------------------------------------------------------------------------------------------------------

.ka4s_pct <- function(x) formatC(x, digits = 3, format = "g", width = 1L)
# One part of a line: `subject` compared with `target`.
ka4s_part <- function(subject, target, word, why = "", n_base = NA) {
  switch(word,
         better = sprintf("%s forecasts better than %s.", subject, target),
         worse = sprintf("%s forecasts worse than %s.", subject, target),
         `no difference` = sprintf("%s forecasts no differently from %s (to within 10%% of the possible gain).", subject, target),
         ahead = sprintf("%s is ahead of %s, size open.", subject, target),
         behind = sprintf("%s is behind %s, size open.", subject, target),
         `not decided` = sprintf("%s is not decided against %s.", subject, target),
         `not read` = if (identical(why, "check")) sprintf("%s is not read against %s: a check is open.", subject, target)
                      else sprintf("%s is not read against %s: too few base landscapes (%s).", subject, target, n_base),
         ka4s_defect(paste("unknown word", word)))
}
ka4s_part_c <- function(word, why = "", n_base = NA, share = NA) {
  if (word == "fail") return(sprintf("The form has no forecast on %s%% of the data where the default has one, so the two are not compared.", .ka4s_pct(100 * share)))
  if (word == "not_readable") return("The form is not compared with the default: a check is open.")
  ka4s_part("The form", "the default", word, why, n_base)
}
# The reason, only where B is `better`: list(row, text). Total over A in KA4S$words and C in KA4S$words + fail, not_readable.
ka4s_reason <- function(word_a, word_b, word_c) {
  if (word_b != "better") return(list(row = 0L, text = ""))
  if (!(word_a %in% KA4S$words) || !(word_c %in% c(KA4S$words, "fail", "not_readable"))) ka4s_defect(paste("unknown words:", word_a, word_c))
  if (word_a %in% c("better", "ahead")) return(list(row = 1L, text = "The advantage is not the form's alone: the default has one too."))
  if (word_a %in% c("no difference", "worse", "behind") && word_c == "better") return(list(row = 2L, text = "The form makes the difference."))
  if (word_a %in% c("not decided", "not read") && word_c == "better") return(list(row = 3L, text = "The form adds to the forecast; how much of the lead over alfak is the default's own is not known."))
  list(row = 4L, text = "The form is not shown to make the difference.")
}
ka4s_place_sentence <- function(subject, place) switch(place,
  above = sprintf("%s is above the neutral forecast.", subject),
  below = sprintf("%s is worse than assuming equal fitness.", subject),
  `not shown to differ` = sprintf("%s is not shown to be better than assuming equal fitness.", subject),
  `not read` = sprintf("%s is not placed against the neutral forecast.", subject),   # L2D-A4s fix1 (finding 6)
  ka4s_defect(paste("unknown place", place)))
# The line of one cell and form. a, b, c: list(word, why, n_base); c also share. draws: which of "A", "B", "C" depend on the draw. sizes: text for a B that is not read for lack of bases.
# yard: alfak is not shown to be below the true-landscape forecast. dagger: the fit of the form may depend on its start here.
ka4s_line <- function(form_name, a, b, c, place_form = "not read", place_k0 = "not read", yard = FALSE, dagger = FALSE, draws = character(0), sizes = "") {
  sb <- paste("With", form_name, "KARST")
  text_b <- ka4s_part(sb, KA4S$names[["alfak"]], b$word, b$why, b$n_base)
  if (b$word == "not read") return(list(reason_row = 0L, text = if (identical(b$why, "bases") && nzchar(sizes)) paste(text_b, sizes) else text_b))
  reason <- ka4s_reason(a$word, b$word, c$word)
  out <- c(text_b, ka4s_part("The default", KA4S$names[["alfak"]], a$word, a$why, a$n_base), ka4s_part_c(c$word, c$why, c$n_base, c$share), reason$text)
  if (b$word %in% c("better", "ahead")) out <- c(out, ka4s_place_sentence("With the form KARST", place_form))
  if (a$word %in% c("better", "ahead")) out <- c(out, ka4s_place_sentence("The default", place_k0))
  if (isTRUE(yard) && any(c(a$word, b$word) %in% c("ahead", "behind", "not decided"))) out <- c(out, "Alfak is not shown to be below the true-landscape forecast here.")
  if (isTRUE(dagger)) out <- c(out, "The fit of this form may depend on where it starts here.")
  if (length(draws)) out <- c(out, paste(vapply(draws, function(d) sprintf("The word for %s depends on the draw.", switch(d, A = "the default against alfak", B = "the form against alfak", C = "the form against the default")), ""), collapse = " "))
  list(reason_row = reason$row, text = paste(out[nzchar(out)], collapse = " "))
}

# The lines of the six main cells and five forms, from the cell table and the place table.
ka4s_lines <- function(cells, place) {
  m <- cells[cells$main_cell & cells$reading == "main" & cells$list == "main", , drop = FALSE]
  out <- list()
  for (cell in unique(m$cell)) for (f in KA4S$forms) {
    get <- function(q, ff) m[m$cell == cell & m$question == q & m$form == ff, , drop = FALSE]
    a <- get("A", "K0"); b <- get("B", f); cc <- get("C", f)
    if (nrow(a) != 1L || nrow(b) != 1L || nrow(cc) != 1L) ka4s_defect(paste("a main cell lacks a question:", cell, f))
    pl <- function(mem) { x <- place[place$cell == cell & place$reading == "main" & place$member == mem & place$against == "N", , drop = FALSE]; if (nrow(x) != 1L) "not read" else x$place }
    draws <- c(if (isTRUE(a$depends_on_draw)) "A", if (isTRUE(b$depends_on_draw)) "B", if (isTRUE(cc$depends_on_draw)) "C")
    sizes <- if (is.finite(b$D)) sprintf("Sizes: difference %s nat per cell [%s, %s], %s base landscapes.", .ka4s_pct(b$D), .ka4s_pct(b$D_low), .ka4s_pct(b$D_high), b$n_base) else ""
    ln <- ka4s_line(KA4S$names[[f]], list(word = a$word, why = a$not_read_why, n_base = a$n_base), list(word = b$word, why = b$not_read_why, n_base = b$n_base),
                    list(word = cc$word, why = cc$not_read_why, n_base = cc$n_base, share = cc$share_no_form), place_form = pl(f), place_k0 = pl("K0"),
                    yard = !isTRUE(b$gamma_low > 0), dagger = isTRUE(b$dagger) || isTRUE(cc$dagger), draws = draws, sizes = sizes)
    out[[length(out) + 1L]] <- data.frame(cell = cell, form = f, word_A = a$word, word_B = b$word, word_C = cc$word, reason_row = ln$reason_row, dagger = isTRUE(b$dagger), line = ln$text, stringsAsFactors = FALSE)
  }
  if (length(out)) do.call(rbind, out) else NULL
}

# ---- 7. Overall answers (2.5) -------------------------------------------------------------------------------------------------------------

# words: the words of the six main cells (NA or missing cells: not read), cells: their names, dagger: which of them carry the mark.
ka4s_count <- function(words) {
  read <- !(words %in% c("not read", "not_readable", "fail"))
  list(K = sum(read), b = sum(words == "better"), w = sum(words %in% c("worse", "behind")), u = sum(words %in% c("ahead", "not decided")))
}
ka4s_answer <- function(K, b, w, u) {
  if (K == 0L) return("No answer")
  if (b == 6L) return("Yes")
  if (b >= 1L && w >= 1L) return("It depends on the landscape")
  if (b >= 1L) return("In part")
  if (u >= 1L || K < 6L) return("Not shown")
  "No"
}
# L2D-A4s fix1 (begin; finding 6): whole sentences with plain names; `It depends on the landscape` names both groups of sets, `In part` its sets.
ka4s_set_name <- function(cells) unname(ifelse(cells %in% names(KA4S$set_names), KA4S$set_names[cells], cells))
ka4s_answer_text <- function(ans, K, better, worse) {
  switch(ans,
         `Yes` = "Yes: better in all six sets.",
         `It depends on the landscape` = sprintf("It depends on the landscape. Better in: %s. Worse or behind in: %s.", paste(better, collapse = "; "), paste(worse, collapse = "; ")),
         `In part` = if (K < 6L && length(better) == K) sprintf("In part: better in all %d sets that could be read. Better in: %s.", K, paste(better, collapse = "; "))
                     else sprintf("In part. Better in: %s.", paste(better, collapse = "; ")),
         `Not shown` = "Not shown: better in none of the sets that could be read.",
         `No` = "No: no different, worse or behind in all six sets.",
         `No answer` = "No answer: none of the six sets could be read.",
         ka4s_defect(paste("unknown answer", ans)))
}
ka4s_overall <- function(words, cells, dagger = rep(FALSE, length(words)), subject = "KARST") {
  if (length(words) != length(cells) || length(cells) > 6L) ka4s_defect("the overall answer takes at most six main cells")
  n <- ka4s_count(words)
  ans <- ka4s_answer(n$K, n$b, n$w, n$u)
  read <- !(words %in% c("not read", "not_readable", "fail"))
  better <- ka4s_set_name(cells[words == "better"]); worse <- ka4s_set_name(cells[words %in% c("worse", "behind")]); nr <- ka4s_set_name(cells[!read])
  text <- sprintf("%s against alfak. %s", subject, ka4s_answer_text(ans, n$K, better, worse))
  if (ans == "In part" && n$b == 1L) text <- paste(text, "One of six; a single one can be chance.")
  text <- paste(text, sprintf("Six sets of landscapes were looked at, %d could be read.", n$K))
  if (length(nr)) text <- paste0(text, " Not read: ", paste(nr, collapse = "; "), ".")
  dg <- dagger %in% TRUE & read
  without <- ""
  if (any(dg)) {
    m <- ka4s_count(words[!dg]); without <- ka4s_answer(m$K, m$b, m$w, m$u)
    text <- paste(text, sprintf("The fit of this form may depend on where it starts here: %s. Without those sets the answer is: %s.", paste(ka4s_set_name(cells[dg]), collapse = "; "), without))
  }
  list(K = n$K, b = n$b, w = n$w, u = n$u, answer = ans, better_sets = paste(better, collapse = "; "), worse_sets = paste(worse, collapse = "; "), not_read = paste(nr, collapse = "; "),
       dagger_cells = paste(ka4s_set_name(cells[dg]), collapse = "; "), answer_without_dagger = without, text = text)
}
# The single answer to Tao: the best any one form reaches. `answers` named by form code; the result holds plain names only.
ka4s_single <- function(answers) {
  if (!length(answers)) return(list(answer = "No answer", forms = "", others = "", text = "No answer: no form was read."))
  nm <- unname(KA4S$names[names(answers)])
  best <- KA4S$answers[min(match(unname(answers), KA4S$answers))]
  forms <- paste(nm[answers == best], collapse = "; "); others <- paste(sprintf("%s: %s", nm[answers != best], answers[answers != best]), collapse = "; ")
  text <- sprintf("The best answer any one form reaches is: %s. It is reached by: %s.%s", best, forms, if (nzchar(others)) sprintf(" The answers of the other forms: %s.", others) else "")
  list(answer = best, forms = forms, others = others, text = text)
}
# The tables of the overall answers (question A once, question B per form) from the cell table.
ka4s_overall_tables <- function(cells) {
  m <- cells[cells$main_cell & cells$reading == "main" & cells$list == "main", , drop = FALSE]
  six <- ka4s_cells()$cell[ka4s_cells()$main]
  one <- function(question, form) {
    x <- m[m$question == question & m$form == form, , drop = FALSE]
    k <- match(six, x$cell)                                            # a main cell with no data is a cell not read
    o <- ka4s_overall(ifelse(is.na(k), "not read", x$word[k]), six, !is.na(k) & x$dagger[k] %in% TRUE,
                      subject = if (question == "A") "The default KARST" else sprintf("KARST with %s", KA4S$names[[form]]))
    data.frame(question = question, form = form, K = o$K, b = o$b, w = o$w, u = o$u, answer = o$answer, better_sets = o$better_sets, worse_sets = o$worse_sets, not_read = o$not_read,
               dagger_cells = o$dagger_cells, answer_without_dagger = o$answer_without_dagger, text = o$text, stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, c(list(one("A", "K0")), lapply(KA4S$forms, function(f) one("B", f))))
  s <- ka4s_single(stats::setNames(tab$answer[tab$question == "B"], tab$form[tab$question == "B"]))
  list(overall = tab, single = data.frame(answer = s$answer, forms = s$forms, others = s$others, text = s$text, stringsAsFactors = FALSE))
}
# L2D-A4s fix1 (end)

# ---- 8. First lines (2.5, 2.6, 2.1, 3.17) ------------------------------------------------------------------------------------------------

ka4s_first_lines <- function(cells, n_pending = 0L, ruling = NULL, n_marks = NULL) {   # L2D-A4s fix1 (remark 19, finding 8); L2D-A4s fix2 (finding B): `n_marks`, the rows of the marks file when the coupling study is here
  m <- cells[cells$main_cell & cells$reading == "main" & cells$list == "main", , drop = FALSE]
  add <- list()
  row <- function(kind, cell = "", question = "", form = "", reading = "", main_word = "", reading_word = "", text = "")
    add[[length(add) + 1L]] <<- data.frame(kind = kind, cell = cell, question = question, form = form, reading = reading, main_word = main_word, reading_word = reading_word, text = text, stringsAsFactors = FALSE)
  pick <- function(x, i) x[x$cell == m$cell[i] & x$question == m$question[i] & x$form == m$form[i], , drop = FALSE]
  for (i in seq_len(nrow(m))) {
    for (r in c("default_arm", "event_free", "sim_abm_karst", "build_Am", "build_Ad", "second", "new10")) {
      y <- if (r == "second") pick(cells[cells$reading == "main" & cells$list == "second", , drop = FALSE], i) else pick(cells[cells$reading == r & cells$list == "main", , drop = FALSE], i)
      if (nrow(y) != 1L) next
      differs <- if (r == "new10") is.finite(y$D) && is.finite(m$D[i]) && sign(y$D) != sign(m$D[i]) else !identical(y$word, m$word[i])
      # L2D-A4s fix1 (begin; finding 6): plain names
      who <- switch(m$question[i], A = "the default against alfak", B = sprintf("%s against alfak", KA4S$names[[m$form[i]]]), C = sprintf("%s against the default", KA4S$names[[m$form[i]]]))
      if (differs) row("reading_differs", m$cell[i], m$question[i], m$form[i], r, m$word[i], y$word,
                       if (r == "new10") sprintf("For %s, on %s: the sign of the difference on the ten new base landscapes alone differs.", who, ka4s_set_name(m$cell[i]))
                       else sprintf("For %s, on %s: the word differs %s.", who, ka4s_set_name(m$cell[i]), KA4S$reading_names[[r]]))
    }
    who <- switch(m$question[i], A = "the default against alfak", B = sprintf("%s against alfak", KA4S$names[[m$form[i]]]), C = sprintf("%s against the default", KA4S$names[[m$form[i]]]))
    if (isTRUE(m$depends_on_draw[i])) row("draw", m$cell[i], m$question[i], m$form[i], "200k", m$word[i], m$word_200k[i], sprintf("For %s, on %s: the word depends on the draw.", who, ka4s_set_name(m$cell[i])))
    # L2D-A4s fix1 (end)
  }
  for (cell in unique(m$cell)) {
    x <- m[m$cell == cell & m$question == "A", , drop = FALSE]
    row("share_lost", cell, text = sprintf("Units with valid truth not on the main list: %s of %s (%s%%).", x$n_valid_units - x$n_units, x$n_valid_units, .ka4s_pct(100 * x$share_lost)))
  }
  b <- m[m$question == "B", , drop = FALSE]
  if (nrow(b) && sum(b$word %in% c("ahead", "behind", "not decided")) > nrow(b) / 2) {
    row("do_not_decide", text = "These data do not decide whether KARST with a U form forecasts better than alfak.")
    for (i in seq_len(nrow(b))) {
      # L2D-A4s fix1 (begin; finding 9): no row where a check is open; a side the interval rules out gets 0 (none), never a negative share
      if (b$not_read_why[i] %in% "check" || !is.finite(b$D[i])) next
      side <- function(x) if (x > 0) sprintf("%s%% of the possible gain", .ka4s_pct(100 * x)) else "0 (none)"
      t <- if (isTRUE(b$gamma_low[i] > 0)) sprintf("largest advantage still allowed: %s for KARST, %s for alfak", side(max(0, b$D_high[i] / b$gamma[i])), side(max(0, -b$D_low[i] / b$gamma[i])))
           else "no possible gain is measured here"
      # L2D-A4s fix1 (end)
      row("do_not_decide_cell", b$cell[i], "B", b$form[i], text = sprintf("Difference %s nat per cell [%s, %s]; %s.", .ka4s_pct(b$D[i]), .ka4s_pct(b$D_low[i]), .ka4s_pct(b$D_high[i]), t))
    }
  }
  if (n_pending > 0L) row("not_final", text = sprintf("not final: %d planned records are pending", n_pending))   # L2D-A4s fix1 (remark 19)
  if (!is.null(ruling) && nrow(ruling)) for (i in seq_len(nrow(ruling)))                                            # L2D-A4s fix1 (finding 8)
    row("plan_ruling", cell = paste0("cpl_", ruling$level[i]), text = sprintf("A smaller plan was ruled for %s: %s base landscapes (%s).", ka4s_set_name(paste0("cpl_", ruling$level[i])), ruling$planned_bases[i], ruling$reason[i]))
  if (!is.null(n_marks) && n_marks == 0L) row("no_marks", text = KA4S$no_marks_text)   # L2D-A4s fix2 (finding B)
  row("left_out", text = sprintf("%d data sets are not in the own landscapes' frame (the default KARST fit failed there); this can favour KARST in A and B.", KA4S$left_out_data_sets))
  do.call(rbind, add)
}

# ---- 9. Counts, checks (2.6, 3.13, 5.8) -----------------------------------------------------------------------------------------------------

# Units with valid truth, by which side is missing (2.6) and the causes. KARST: K0 or one of the forms; Am; Ad.
ka4s_missing <- function(W) {
  UF <- W$UF; tv <- UF$truth_valid
  grp <- ifelse(UF$landscape_set == "cpl", UF$level, UF$group)
  karst <- c("K0", KA4S$forms)
  mk <- !apply(W$OK[, karst, drop = FALSE], 1L, all); ma <- !W$OK[, "Am"]; md <- !W$OK[, "Ad"]
  cat_of <- ifelse(mk & ma & md, "all", ifelse(mk & !ma & !md, "only KARST", ifelse(!mk & ma & !md, "only Am", ifelse(!mk & !ma & md, "only Ad",
            ifelse(mk & ma, "KARST and Am", ifelse(mk & md, "KARST and Ad", ifelse(ma & md, "Am and Ad", "none")))))))
  cause <- vapply(seq_len(nrow(UF)), function(i) {
    if (cat_of[i] == "none") return("")
    mem <- c(if (mk[i]) karst[!W$OK[i, karst]], if (ma[i]) "Am", if (md[i]) "Ad")
    paste(sort(unique(sprintf("%s", ifelse(nzchar(W$CA[i, mem]), W$CA[i, mem], "not usable"))), method = "radix"), collapse = " | ")
  }, "")
  d <- data.frame(landscape_set = UF$landscape_set, group = grp, rate = UF$rate, arm = UF$arm, category = cat_of, cause = cause, T_missing = !W$OK[, "T"], stringsAsFactors = FALSE)[tv, , drop = FALSE]
  if (!nrow(d)) return(NULL)
  d$n_units <- 1L
  a <- stats::aggregate(cbind(n_units, T_missing) ~ landscape_set + group + rate + arm + category + cause, data = d, FUN = sum)
  a[order(a$landscape_set, a$group, a$rate, a$arm, a$category, a$cause, method = "radix"), , drop = FALSE]
}
# Data sets on which an alfak build has no landscape (no map), per group and rate.
ka4s_alfak_nomap <- function(W) {
  UF <- W$UF
  grp <- ifelse(UF$landscape_set == "cpl", UF$level, UF$group)
  k <- !duplicated(paste(UF$landscape_set, UF$dataset_id, UF$arm))
  out <- lapply(KA4S$builds, function(b) {
    d <- data.frame(landscape_set = UF$landscape_set[k], group = grp[k], rate = UF$rate[k], arm = UF$arm[k], build = b, without = !(W$HM[k, b] %in% TRUE), stringsAsFactors = FALSE)
    a <- stats::aggregate(cbind(n_datasets = 1L, n_without = without) ~ landscape_set + group + rate + arm + build, data = d, FUN = sum)
    a
  })
  x <- do.call(rbind, out)
  x[order(x$landscape_set, x$group, x$rate, x$arm, x$build, method = "radix"), , drop = FALSE]
}
# L2D-A4s fix1 (begin; findings 5, 15): stop S-A4-6 per member and landscape set over the planned (data set, arm) rows: final failures above 5%; recorded ENGINE errors (any horizon) above 5% of the completed rows whose
# default has none (none to count in with completed rows: the share cannot be read, a stop); one failed check (c), one karyotype outside R_d, one guard refusal; in the coupling study one final failure or one engine error of T or N.
# `guard`: guard refusals found in the classification files themselves (fits included).
ka4s_failshare <- function(W, guard = 0L) {
  UF <- W$UF
  k <- !duplicated(paste(UF$landscape_set, UF$dataset_id, UF$arm))
  final <- function(m) grepl(paste0("^missing: (", paste(KA4S$classes_final, collapse = "|"), ")$"), W$CA[k, m])
  out <- list()
  for (set in sort(unique(UF$landscape_set[k]), method = "radix")) for (m in setdiff(KA4S$members, "P")) {
    i <- UF$landscape_set[k] == set
    done <- (W$ST[k, m] != "missing")[i]
    err <- W$ER[k, m][i]; den <- done & !W$ER[k, "K0"][i]
    fin <- final(m)[i]
    n <- sum(i); n_final <- sum(fin); n_den <- sum(den); n_num <- sum(den & err)
    share_engine <- if (n_den) n_num / n_den else NA_real_
    n_c <- sum(W$CF[k, m][i]); n_out <- sum(W$OR[k, m][i]); n_guard <- sum(grepl("guard_refusal", W$CA[k, m][i], fixed = TRUE))
    why <- c(if (n_final / n > KA4S$fail_share) "final failures above 5%",
             if (isTRUE(share_engine > KA4S$fail_share)) "engine errors above 5% where the default has none",
             if (!n_den && sum(done)) "no row where the default has no engine error: the share cannot be read",
             if (n_c) "check (c) failed", if (n_out) "a karyotype outside R_d", if (n_guard) "a guard refusal",
             if (set == "cpl" && m %in% c("T", "N") && (n_final || sum(err))) "a failed T or N in the coupling study")
    out[[length(out) + 1L]] <- data.frame(landscape_set = set, member = m, n_rows = n, n_completed = sum(done), n_final = n_final, share_final = n_final / n, n_engine_den = n_den, n_engine_error = n_num,
                                          share_engine = share_engine, n_engine_error_all = sum(err), n_fail_c = n_c, n_outside_Rd = n_out, n_guard_refusal = n_guard, stop_S_A4_6 = length(why) > 0L,
                                          stop_why = paste(why, collapse = "; "), stringsAsFactors = FALSE)
  }
  x <- do.call(rbind, out)
  if (guard > 0L) x <- rbind(x, data.frame(landscape_set = "all", member = "classification files", n_rows = NA_integer_, n_completed = NA_integer_, n_final = NA_integer_, share_final = NA_real_, n_engine_den = NA_integer_,
                                           n_engine_error = NA_integer_, share_engine = NA_real_, n_engine_error_all = NA_integer_, n_fail_c = NA_integer_, n_outside_Rd = NA_integer_, n_guard_refusal = as.integer(guard),
                                           stop_S_A4_6 = TRUE, stop_why = "a guard refusal", stringsAsFactors = FALSE))
  x
}
# L2D-A4s fix1 (end)
# L2D-A4s fix1 (begin; findings 1, 2, 12): items S and D of the unit records. Item S demands, per landscape set and member, as many compared units as are planned, all equal; the members of KA4S$s_demand must plan at least one.
# Own landscapes: planned = every completed record whose stored score is due, three horizons each; every completed record of a demanded member (but alfak, which may be made anew) must be due.
# L2D-A4s fix2 (finding A): coupling study: the scorer says what is demanded, not the record: old seeds only; oracle arm: the default, U2, U3, U4a, U4b, T; default arm: T alone. planned = the completed records so demanded.
# A completed record that is not demanded is no failure; a comparison that was made for it and differs still is. Returns list(s_ok, d_ok, lines, table).
ka4s_item_checks <- function(recs, U) {
  s <- ka4s_bind(lapply(recs, function(r) if (is.null(r$item_s) || !nrow(r$item_s)) NULL else
    cbind(data.frame(uid = paste(r$id$dataset_id, r$arm, sep = "|"), set = as.character(r$id$landscape_set), stringsAsFactors = FALSE), r$item_s)))
  if (is.null(s)) s <- data.frame(uid = character(0), set = character(0), member = character(0), compared = logical(0), horizon = numeric(0), column = character(0), abs_diff = numeric(0), ours = numeric(0), stringsAsFactors = FALSE)
  tab <- NULL; bad <- character(0)
  for (set in sort(unique(U$landscape_set), method = "radix")) {
    x <- U[U$landscape_set == set & U$member != "P", , drop = FALSE]
    demand <- KA4S$s_demand[[set]]
    members <- KA4S$members[KA4S$members %in% c(demand, x$member[x$stored_due %in% TRUE], s$member[s$set == set])]
    for (m in members) {
      cm <- s[s$set == set & s$member == m & s$compared, , drop = FALSE]
      judge <- function(z) if (nrow(z)) { z$unit_key <- paste(z$uid, z$horizon, sep = "|"); kl1f_item_s_judge(z) } else list(n_compared = 0L, n_equal = 0L, max_abs = NA_real_)
      not_due <- 0L; extra_differs <- FALSE
      if (set == "cpl") {                                                      # L2D-A4s fix2 (begin; finding A)
        want <- x$member == m & m %in% demand & x$seeds == "old" & (x$arm != "default" | m %in% KA4S$s_demand_default_arm) & x$status != "missing"
        planned <- sum(want)
        asked <- paste(cm$uid, cm$horizon, sep = "|") %in% paste(x$dataset_id, x$arm, x$horizon, sep = "|")[want]
        other <- judge(cm[!asked, , drop = FALSE]); extra_differs <- other$n_equal != other$n_compared
        cm <- cm[asked, , drop = FALSE]                                       # L2D-A4s fix2 (end)
      } else {
        planned <- sum(x$member == m & x$stored_due %in% TRUE)
        if (m %in% demand && !(m %in% KA4S$builds)) not_due <- sum(x$member == m & x$status != "missing" & !(x$stored_due %in% TRUE))
      }
      j <- judge(cm)
      why <- c(if (m %in% demand && !planned) "none planned", if (j$n_compared != planned) "fewer or more compared than planned", if (j$n_equal != j$n_compared) "differs",
               if (extra_differs) "a comparison that was not asked for differs",   # L2D-A4s fix2
               if (not_due) "completed records whose stored score is not asked for")
      if (length(why)) bad <- c(bad, sprintf("%s %s: %s", set, m, paste(why, collapse = ", ")))
      tab <- rbind(tab, data.frame(landscape_set = set, member = m, n_units_planned = planned, n_units_compared = j$n_compared, n_units_equal = j$n_equal,
                                   n_records_not_compared = length(unique(s$uid[s$set == set & s$member == m & !s$compared])), max_abs = j$max_abs, pass = !length(why), stringsAsFactors = FALSE))
    }
  }
  s_ok <- !length(bad) && !is.null(tab) && sum(tab$n_units_compared) > 0L
  d <- lapply(recs, function(r) r$item_d)
  nc <- sum(vapply(d, function(x) if (is.null(x)) 0L else x$n_compared, 0)); ne <- sum(vapply(d, function(x) if (is.null(x)) 0L else x$n_equal, 0))
  lines <- c(sprintf("item S (stored scores again): %s; units planned %d, compared %d, equal %d%s", if (s_ok) "PASS" else "FAIL", sum(tab$n_units_planned), sum(tab$n_units_compared), sum(tab$n_units_equal),
                     if (length(bad)) paste0(" (", paste(bad, collapse = "; "), ")") else ""),
             sprintf("item D (same rate and map, same forecast): %s; pairs %d, equal %d", if (nc != ne) "FAIL" else if (!nc) "not tested" else "PASS", nc, ne))
  list(s_ok = s_ok, d_ok = nc == ne, lines = lines, table = tab)
}
# L2D-A4s fix1 (end)

# L2D-A4s fix1 (begin; finding 8): the frame. `specs`: one per units table: list(tab, by_row (the arm records of each row), name). own: the planned data sets and rows (`small`: tests only) ; every record is its table
# row's and holds the arms the row plans; no data set twice. cpl: per level and event condition (BOTH conditions at every level) the planned bases (25, or a ruling of the main session: data frame landscape_set, level,
# planned_bases, reason), from both old and new seeds; the hinge twin: its 15 old bases without an event (a ruling may lower them, to 0 if the twin was cut). Returns the lines for checks.txt; a shortfall is a defect.
ka4s_frame <- function(specs, ruling = NULL, small = FALSE, expected = KA4U$expected) {
  fail <- function(...) ka4s_defect(paste0("the frame is not complete: ", sprintf(...)))
  if (!is.null(ruling) && nrow(ruling)) {
    miss <- setdiff(c("landscape_set", "level", "planned_bases", "reason"), names(ruling)); if (length(miss)) fail("the plan ruling lacks: %s", paste(miss, collapse = ", "))
    pb <- suppressWarnings(as.integer(ruling$planned_bases))
    tw <- ruling$level == KA4S$twin
    if (any(ruling$landscape_set != "cpl") || !all(ruling$level %in% c(KA4S$levels, KA4S$twin)) || anyDuplicated(ruling$level) || anyNA(pb) || any(pb < ifelse(tw, 0L, 1L) | pb > ifelse(tw, KA4S$twin_bases, KA4S$plan_bases)) ||
        any(!nzchar(ruling$reason))) fail("a plan ruling is for a level of the coupling study (cpl), once, with planned_bases 1 to %d (the twin: 0 to %d) and a reason", KA4S$plan_bases, KA4S$twin_bases)
  }
  own <- list(); cpl <- list(); seen <- character(0)
  for (s in specs) {
    tab <- s$tab
    set <- unique(unlist(lapply(s$by_row, function(R) vapply(R, function(r) as.character(r$id$landscape_set), ""))))
    if (length(set) != 1L || !(set %in% c("own", "cpl"))) fail("the records of %s are not of one landscape set", s$name)
    need <- c("dataset_id", "rate_id", "arms", if (set == "own") "group" else c("base_seed", "level", "event", "seeds"))
    miss <- setdiff(need, names(tab)); if (length(miss)) fail("the units table %s lacks: %s", s$name, paste(miss, collapse = ", "))
    for (i in seq_len(nrow(tab))) {
      R <- s$by_row[[i]]
      have <- sort(vapply(R, function(r) as.character(r$arm), ""), method = "radix")
      plan <- sort(strsplit(as.character(tab$arms[i]), ";", fixed = TRUE)[[1L]], method = "radix")
      if (!length(plan) || !identical(have, plan)) fail("row %d of %s holds the arms %s; its table row plans %s", i, s$name, paste(have, collapse = ";"), paste(plan, collapse = ";"))
      for (r in R) {
        cols <- if (set == "own") c(dataset_id = "dataset_id", rate_id = "rate_id", group = "group") else c(dataset_id = "dataset_id", rate_id = "rate_id", base_id = "base_seed", level = "level", event = "event", seeds = "seeds")
        for (nm in names(cols)) if (!identical(as.character(r$id[[nm]]), as.character(tab[[cols[[nm]]]][i]))) fail("row %d of %s: the record's %s is not the table row's", i, s$name, nm)
      }
    }
    seen <- c(seen, paste(set, tab$dataset_id))
    if (set == "own") own[[length(own) + 1L]] <- data.frame(n_arms = lengths(strsplit(as.character(tab$arms), ";", fixed = TRUE)), stringsAsFactors = FALSE)
    else cpl[[length(cpl) + 1L]] <- data.frame(level = as.character(tab$level), event = as.character(tab$event), seeds = as.character(tab$seeds), base = as.character(tab$base_seed), stringsAsFactors = FALSE)
  }
  if (anyDuplicated(seen)) fail("a data set is in two units tables")
  lines <- character(0)
  if (length(own)) {
    x <- do.call(rbind, own)
    if (!small && (nrow(x) != expected[["datasets"]] || sum(x$n_arms) != expected[["rows"]]))
      fail("own landscapes: %d data sets and %d (data set, arm) rows; the plan has %d and %d", nrow(x), sum(x$n_arms), expected[["datasets"]], expected[["rows"]])
    lines <- c(lines, sprintf("frame, own landscapes: %d data sets, %d (data set, arm) rows%s", nrow(x), sum(x$n_arms), if (small) " (test: the counts are not asked)" else " (as planned)"))
  }
  if (length(cpl)) {
    x <- do.call(rbind, cpl)
    if (!all(x$level %in% c(KA4S$levels, KA4S$twin))) fail("an unknown level in the units tables of the coupling study")
    if (!all(x$seeds %in% c("old", "new"))) fail("seeds are old or new")
    ruled <- if (is.null(ruling)) character(0) else as.character(ruling$level)
    if (!any(x$seeds == "old") || (!any(x$seeds == "new") && !all(KA4S$levels %in% ruled))) fail("the coupling study needs the units tables of both the old and the new seeds")
    for (lv in KA4S$levels) {
      planned <- if (lv %in% ruled) as.integer(ruling$planned_bases[ruling$level == lv]) else KA4S$plan_bases
      for (ev in union(KA4S$events, sort(unique(x$event[x$level == lv]), method = "radix"))) {
        y <- x[x$level == lv & x$event == ev, , drop = FALSE]
        nb <- length(unique(y$base))
        if (nb != planned) fail("coupling level %s, event %s: %d base landscapes, %d planned (a smaller plan needs --plan-ruling)", lv, ev, nb, planned)
        if (!(lv %in% ruled) && !all(c("old", "new") %in% y$seeds)) fail("coupling level %s, event %s: both old and new seeds are required", lv, ev)
        lines <- c(lines, sprintf("frame, coupling level %s, event %s: %d base landscapes of %d planned", lv, ev, nb, planned))
      }
    }
    planned <- if (KA4S$twin %in% ruled) as.integer(ruling$planned_bases[ruling$level == KA4S$twin]) else KA4S$twin_bases
    nb <- length(unique(x$base[x$level == KA4S$twin & x$event == "no" & x$seeds == "old"]))
    if (nb != planned) fail("the hinge twin: %d old base landscapes without an event, %d planned (a smaller plan needs --plan-ruling)", nb, planned)
    lines <- c(lines, sprintf("frame, coupling hinge twin: %d base landscapes of %d planned", nb, planned))
    lines <- c(lines, sprintf("frame, coupling data sets: old seeds %d (of them the hinge twin %d), new seeds %d", sum(x$seeds == "old"), sum(x$seeds == "old" & x$level == KA4S$twin), sum(x$seeds == "new")))   # L2D-A4s fix2 (finding C)
  }
  lines
}
# Finding 13: one code hash per units folder, the audited one: for the own landscapes the current units code; for the coupling study a hash the main session gives (--units-code-hash).
ka4s_code_check <- function(specs, own_hash, given = character(0)) {
  for (s in specs) {
    set <- unique(unlist(lapply(s$by_row, function(R) vapply(R, function(r) as.character(r$id$landscape_set), ""))))
    if (length(s$code) != 1L) ka4s_defect(sprintf("the unit records of %s were written by %d code versions; one is allowed", s$name, length(s$code)))
    allowed <- if (identical(set, "own")) own_hash else given
    if (!(s$code %in% allowed)) ka4s_defect(sprintf("the unit records of %s were not written by the audited unit code (their code hash %s; %s)", s$name, s$code,
                                                    if (identical(set, "own")) paste("the current units code has", own_hash) else "give the audited hash with --units-code-hash"))
  }
  invisible(TRUE)
}
# L2D-A4s fix1 (end)

# ---- 10. Stage C's 20 rows again (3.15) ------------------------------------------------------------------------------------------------------

# Question C exactly as stage C made it: old 15 bases, event-free, both simulators, oracle arm, FC 5.3's unit list, 95%, FC 5.8's keys.
ka4s_stagec_key <- function(form, level) paste("L2F|boot", paste0(form, "-U0"), "l2d_cpl", level, "oracle", "lit2", "none", "all", "log_score", sep = "|")
ka4s_stagec <- function(W, n_boot = KL1F$n_boot) {
  UF <- W$UF
  out <- list()
  for (lv in KA4S$levels) for (f in c("U2", "U3", "U4a", "U4b")) {
    cell <- UF$landscape_set == "cpl" & UF$level == lv & UF$twin == "no" & UF$seeds == "old" & UF$event == "no" & UF$arm %in% c("oracle", "both")
    tv <- cell & UF$truth_valid
    E <- tv & W$OK[, f] & W$OK[, "K0"] & W$OK[, "T"]
    st <- kl1f_dg(UF$base[E], W$LS[E, f] - W$LS[E, "K0"], W$LS[E, "T"] - W$LS[E, "K0"], ka4s_stagec_key(f, lv), n_boot = n_boot)
    den <- sum(tv & W$OK[, "K0"]); num <- sum(tv & W$OK[, "K0"] & !W$OK[, f])
    share <- if (den > 0) num / den else NA_real_
    word <- if (!isTRUE(st$n_base >= KL1F$min_base) || st$status != "ok" || !is.finite(st$D_low)) "no word"
            else if (!isTRUE(st$gamma_low > 0)) "open"
            else if (st$D < -KL1F$margin * st$gamma && st$D_high < 0) "cost"
            else if (st$D > KL1F$margin * st$gamma && st$D_low > 0) "help"
            else if (st$D_low >= -KL1F$margin * st$gamma && st$D_high <= KL1F$margin * st$gamma) "none"
            else "open"
    row <- if (isTRUE(share > KA4S$fail_share)) "fail" else if (word == "no word") "open (counts)" else word
    if (row == "fail") word <- NA_character_
    out[[length(out) + 1L]] <- data.frame(form = f, set = lv, n_base = st$n_base, fewer_than_10_bases = isTRUE(st$n_base < 10L && st$n_base >= KL1F$min_base), D = st$D, D_low = st$D_low, D_high = st$D_high,
                                          gamma = st$gamma, gamma_low = st$gamma_low, gamma_high = st$gamma_high, margin = KL1F$margin * st$gamma, ratio = st$ratio, word = word, row = row, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
# `stored`: the stored stage C level table read as text. Numbers within 1e-9 * max(1, |v|), counts and words identical. Returns list(ok, table (one line per differing field), n_rows).
ka4s_stagec_compare <- function(ours, stored, tol = KA4S$tol_stagec) {
  nums <- c("D", "D_low", "D_high", "gamma", "gamma_low", "gamma_high", "margin", "ratio")
  txts <- c("n_base", "fewer_than_10_bases", "word", "row")
  miss <- setdiff(c("form", "set", nums, txts), names(stored)); if (length(miss)) ka4s_defect(paste("the stored stage C table lacks:", paste(miss, collapse = ", ")))
  if (nrow(ours) != length(KA4S$levels) * 4L) ka4s_defect("stage C's comparison takes 20 rows")   # L2D-A4s fix1
  diffs <- list()
  note <- function(f, s, field, a, b) diffs[[length(diffs) + 1L]] <<- data.frame(form = f, set = s, field = field, ours = as.character(a), stored = as.character(b), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(ours))) {
    if (!isTRUE(ours$n_base[i] >= 1L)) note(ours$form[i], ours$set[i], "n_base", ours$n_base[i], "at least 1 (a row with no data compares nothing)")   # L2D-A4s fix1
    k <- which(stored$form == ours$form[i] & stored$set == ours$set[i])
    if (length(k) != 1L) { note(ours$form[i], ours$set[i], "row", "one row", sprintf("%d rows", length(k))); next }
    for (cn in nums) {
      a <- ours[[cn]][i]; b <- suppressWarnings(as.numeric(stored[[cn]][k]))
      same <- (is.na(a) && is.na(b)) || (!is.na(a) && !is.na(b) && (a == b || abs(a - b) <= tol * max(1, abs(b))))
      if (!same) note(ours$form[i], ours$set[i], cn, format(a, digits = 15), stored[[cn]][k])
    }
    for (cn in txts) {
      a <- as.character(ours[[cn]][i]); b <- as.character(stored[[cn]][k])
      if (is.na(a)) a <- "NA"; if (is.na(b) || !nzchar(b)) b <- "NA"
      if (!identical(a, b)) note(ours$form[i], ours$set[i], cn, a, b)
    }
  }
  list(ok = !length(diffs), table = if (length(diffs)) do.call(rbind, diffs) else data.frame(form = character(0), set = character(0), field = character(0), ours = character(0), stored = character(0)), n_rows = nrow(ours))
}

# ---- 11. The code files of the score step, third version -----------------------------------------------------------------------------------
# L2D-A4s fix2: R/kn_l2d_a4_units_own_Ver2.R must stay as it is (the unit records of stage 1 carry its code hash), and it names the scorer's second version in ka4u_code_files("score"). So the list of the SCORE step alone is
# given again here, for the processes that load this file (the scorer and the tests; the unit step never does). The list of the unit step is the unchanged one. Needs R/kn_l2d_a4_units_own_Ver2.R loaded before this file.
if (!exists("ka4u_code_files_v2", inherits = FALSE)) ka4u_code_files_v2 <- ka4u_code_files
ka4u_code_files <- function(mode = "units")
  if (identical(mode, "score")) c("R/kn_l2d_a4_score_Ver3.R", "R/kn_l2d_a4_score_lib_Ver3.R", ka4u_code_files_v2("units")) else ka4u_code_files_v2(mode)
