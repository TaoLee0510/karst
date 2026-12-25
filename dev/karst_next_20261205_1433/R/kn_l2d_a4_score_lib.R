# kn_l2d_a4_score_lib.R -- pure functions of the scorer of line L2d, Amendment 4 (step 1.2 part b, L2D_A4_1.2b): unit table, build choice, cells, words, lines, overall answers, pairs, places, stage C's rows again.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2, 3, 5, 6.2; design/D2d_COUPLING_FC_r4.md 5 and 6 (stage C's rows).
# This file reads no file and runs no engine. Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_measures.R, R/kn_forecast_measures.R, R/kn_e4_lib.R, R/kn_l2d_a4_units_lib.R (which
# sources R/kn_l1e_fc_lib.R). Functions used of other files: fm_boot_indices, fm_interval, km_seed (measures); kl1f_dg, kl1f_item_s_judge, kl1f_status_class, kl1f_write_tsv, kl1f_check_mirror; ke4_join_cells.
# `split_by` names below are reading names, not the data split; this file holds no data set table.

KA4S <- list(
  version = "L2d a4 score Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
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
  tol_stagec = 1e-9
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
                   "status", "cause", "pending", "scored", "log_score", "id_a", "id_b", "id_c", "map_outside_Rd", "has_map", "source_member")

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

# recs: a list of arm records (id, arm, members, checks, item_d, item_s). cells: package E's consequence-4 cells file (used where the record's members hold no truth_valid, the own landscapes). rows: the classification
# rows, or NULL. Returns the long unit table with the columns of KA4S$contract plus the other unit values.
ka4s_unit_table <- function(recs, cells = NULL, rows = NULL) {
  if (!length(recs)) ka4s_defect("no unit record")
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
    for (cn in c("usable", "id_a", "id_b", "id_c", "map_outside_Rd", "has_map", "done")) x[[cn]] <- ck[[cn]][k]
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
    U$cause[miss] <- paste("missing:", ifelse(is.na(c1), "not classified", c1))
    U$pending[miss] <- !(c1 %in% c("input_missing", KA4S$classes_final))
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
  bad <- U$usable %in% FALSE | (!is.na(U$map_outside_Rd) & U$map_outside_Rd > 0L) | (fitted & U$has_map %in% TRUE & is.na(U$map_outside_Rd)) | U$pending %in% TRUE
  BAD[idx] <- bad
  HM[idx] <- U$has_map; ST[idx] <- U$status; CA[idx] <- U$cause
  for (j in seq_along(M)) if (nrow(UF) && !all(paste(UF$landscape_set, UF$dataset_id, UF$arm, UF$horizon, sep = "\r") %in% key[U$member == M[j]])) ka4s_defect(paste("member", M[j], "has no row for some unit"))
  list(UF = UF, LS = LS, OK = OK, BAD = BAD, HM = HM, ST = ST, CA = CA)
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
    for (j in 1:2) {
      mine <- bases[fold[bases] == j]
      other <- d[bases[fold[bases] != j]]; other <- other[is.finite(other)]
      med <- if (length(other)) stats::median(other) else NA_real_
      pick <- if (length(other) < KA4S$build_min_bases) "Ad" else if (med > 0) "Ad" else if (med < 0) "Am" else "Ad"
      tabs[[length(tabs) + 1L]] <- data.frame(group = grid$group[g], arm = grid$arm[g], fold = j, n_bases_judged = length(mine), build = pick, other_fold_median = med, other_fold_bases = length(other),
                                              other_fold_units = sum(use & UF$base %in% bases[fold[bases] != j]), stringsAsFactors = FALSE)
      if (length(mine)) ch[[length(ch) + 1L]] <- data.frame(group = grid$group[g], arm = grid$arm[g], base = mine, fold = j, build = pick, stringsAsFactors = FALSE)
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
ka4s_build_values <- function(W, astar) {
  i <- cbind(seq_len(nrow(W$UF)), match(astar, colnames(W$LS)))
  list(LS = W$LS[i], OK = W$OK[i], BAD = W$BAD[i])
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
  open <- .ka4s_open(W, ya, c(x, y, "T"), scope)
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
    out[[length(out) + 1L]] <- data.frame(cell = cell, reading = rd$reading, member = m, against = ref, n_units = sum(Lr), n_lost_ref = sum(L & !W$OK[, ref]), n_base = st$n_base,
                                          D = st$D, D_low = st$lo[1L], D_high = st$hi[1L], place = ka4s_place_word(st$n_base, st$lo[1L], st$hi[1L]), stringsAsFactors = FALSE)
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
      ya <- ka4s_build_values(W, astar)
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
  `not read` = sprintf("The place of %s against the neutral forecast is not read.", tolower(subject)),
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
ka4s_overall <- function(words, cells, dagger = rep(FALSE, length(words))) {
  if (length(words) != length(cells) || length(cells) > 6L) ka4s_defect("the overall answer takes at most six main cells")
  n <- ka4s_count(words)
  ans <- ka4s_answer(n$K, n$b, n$w, n$u)
  nr <- cells[words %in% c("not read", "not_readable", "fail")]
  text <- ans
  if (ans == "In part" && n$K < 6L && n$b == n$K) text <- sprintf("In part: better in all %d sets that could be read.", n$K)
  if (ans == "In part" && n$b == 1L) text <- paste(text, "One of six; a single one can be chance.")
  text <- paste(text, sprintf("Six sets were looked at, %d could be read.", n$K))
  if (length(nr)) text <- paste0(text, " Not read: ", paste(nr, collapse = ", "), ".")
  dg <- dagger %in% TRUE & !(words %in% c("not read", "not_readable", "fail"))
  without <- ""
  if (any(dg)) {
    m <- ka4s_count(words[!dg]); without <- ka4s_answer(m$K, m$b, m$w, m$u)
    text <- paste(text, sprintf("The fit of this form may depend on where it starts here (%s). Without those sets: %s.", paste(cells[dg], collapse = ", "), without))
  }
  list(K = n$K, b = n$b, w = n$w, u = n$u, answer = ans, not_read = paste(nr, collapse = ", "), dagger_cells = paste(cells[dg], collapse = ", "), answer_without_dagger = without, text = text)
}
# The single answer to Tao: the best any one form reaches.
ka4s_single <- function(answers) {
  if (!length(answers)) return(list(answer = "No answer", forms = "", others = ""))
  best <- KA4S$answers[min(match(unname(answers), KA4S$answers))]
  list(answer = best, forms = paste(names(answers)[answers == best], collapse = ", "), others = paste(sprintf("%s: %s", names(answers)[answers != best], answers[answers != best]), collapse = "; "))
}
# The tables of the overall answers (question A once, question B per form) from the cell table.
ka4s_overall_tables <- function(cells) {
  m <- cells[cells$main_cell & cells$reading == "main" & cells$list == "main", , drop = FALSE]
  six <- ka4s_cells()$cell[ka4s_cells()$main]
  one <- function(question, form) {
    x <- m[m$question == question & m$form == form, , drop = FALSE]
    k <- match(six, x$cell)                                            # a main cell with no data is a cell not read
    o <- ka4s_overall(ifelse(is.na(k), "not read", x$word[k]), six, !is.na(k) & x$dagger[k] %in% TRUE)
    data.frame(question = question, form = form, K = o$K, b = o$b, w = o$w, u = o$u, answer = o$answer, not_read = o$not_read, dagger_cells = o$dagger_cells,
               answer_without_dagger = o$answer_without_dagger, text = o$text, stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, c(list(one("A", "K0")), lapply(KA4S$forms, function(f) one("B", f))))
  s <- ka4s_single(stats::setNames(tab$answer[tab$question == "B"], tab$form[tab$question == "B"]))
  list(overall = tab, single = data.frame(answer = s$answer, forms = s$forms, others = s$others, stringsAsFactors = FALSE))
}

# ---- 8. First lines (2.5, 2.6, 2.1, 3.17) ------------------------------------------------------------------------------------------------

ka4s_first_lines <- function(cells) {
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
      if (differs) row("reading_differs", m$cell[i], m$question[i], m$form[i], r, m$word[i], y$word,
                       if (r == "new10") "The sign of the difference on the ten new base landscapes alone differs." else sprintf("The word differs in the reading %s.", r))
    }
    if (isTRUE(m$depends_on_draw[i])) row("draw", m$cell[i], m$question[i], m$form[i], "200k", m$word[i], m$word_200k[i], "The word depends on the draw.")
  }
  for (cell in unique(m$cell)) {
    x <- m[m$cell == cell & m$question == "A", , drop = FALSE]
    row("share_lost", cell, text = sprintf("Units with valid truth not on the main list: %s of %s (%s%%).", x$n_valid_units - x$n_units, x$n_valid_units, .ka4s_pct(100 * x$share_lost)))
  }
  b <- m[m$question == "B", , drop = FALSE]
  if (nrow(b) && sum(b$word %in% c("ahead", "behind", "not decided")) > nrow(b) / 2) {
    row("do_not_decide", text = "These data do not decide whether KARST with a U form forecasts better than alfak.")
    for (i in seq_len(nrow(b))) {
      t <- if (isTRUE(b$gamma_low[i] > 0)) sprintf("largest advantage still allowed: %s%% of the possible gain for KARST, %s%% for alfak", .ka4s_pct(100 * b$D_high[i] / b$gamma[i]), .ka4s_pct(-100 * b$D_low[i] / b$gamma[i]))
           else "no possible gain is measured here"
      row("do_not_decide_cell", b$cell[i], "B", b$form[i], text = sprintf("Difference %s nat per cell [%s, %s]; %s.", .ka4s_pct(b$D[i]), .ka4s_pct(b$D_low[i]), .ka4s_pct(b$D_high[i]), t))
    }
  }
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
# Section 5, point 8: per member, the share of planned (data set, arm) rows that are final failures; the share with a recorded outcome where the default has none.
ka4s_failshare <- function(W) {
  UF <- W$UF
  k <- !duplicated(paste(UF$landscape_set, UF$dataset_id, UF$arm))
  final <- function(m) grepl(paste0("^missing: (", paste(KA4S$classes_final, collapse = "|"), ")$"), W$CA[k, m])
  out <- lapply(setdiff(KA4S$members, "P"), function(m) {
    d <- data.frame(landscape_set = UF$landscape_set[k], member = m, final = final(m), outcome = startsWith(W$CA[k, m], "outcome: ") & !startsWith(W$CA[k, "K0"], "outcome: "), stringsAsFactors = FALSE)
    a <- stats::aggregate(cbind(n_rows = 1L, n_final = final, n_outcome_default_none = outcome) ~ landscape_set + member, data = d, FUN = sum)
    a
  })
  x <- do.call(rbind, out)
  x$share_final <- x$n_final / x$n_rows; x$share_outcome <- x$n_outcome_default_none / x$n_rows
  x$stop_S_A4_6 <- x$share_final > KA4S$fail_share | x$share_outcome > KA4S$fail_share
  x
}
# Items S and D of the unit records. Returns list(s_ok, d_ok, lines, table).
ka4s_item_checks <- function(recs) {
  s <- ka4s_bind(lapply(recs, function(r) if (is.null(r$item_s) || !nrow(r$item_s)) NULL else cbind(data.frame(uid = paste(r$id$dataset_id, r$arm, sep = "|"), stringsAsFactors = FALSE), r$item_s)))
  tab <- NULL; s_ok <- TRUE; lines <- character(0)
  if (!is.null(s)) {
    nc <- s[!s$compared, , drop = FALSE]
    cm <- s[s$compared, , drop = FALSE]
    for (m in sort(unique(s$member), method = "radix")) {
      x <- cm[cm$member == m, , drop = FALSE]
      j <- if (nrow(x)) { x$unit_key <- paste(x$uid, x$horizon, sep = "|"); kl1f_item_s_judge(x) } else list(n_compared = 0L, n_equal = 0L, max_abs = NA_real_)
      tab <- rbind(tab, data.frame(member = m, n_units_compared = j$n_compared, n_units_equal = j$n_equal, n_records_not_compared = length(unique(nc$uid[nc$member == m])), max_abs = j$max_abs, stringsAsFactors = FALSE))
    }
    s_ok <- all(tab$n_units_compared == tab$n_units_equal)
  }
  d <- lapply(recs, function(r) r$item_d)
  nc <- sum(vapply(d, function(x) if (is.null(x)) 0L else x$n_compared, 0)); ne <- sum(vapply(d, function(x) if (is.null(x)) 0L else x$n_equal, 0))
  lines <- c(sprintf("item S (stored scores again): %s; units compared %d, equal %d; records not compared %d", if (s_ok) "PASS" else "FAIL", sum(tab$n_units_compared), sum(tab$n_units_equal), sum(tab$n_records_not_compared)),
             sprintf("item D (same rate and map, same forecast): %s; pairs %d, equal %d", if (nc == ne) "PASS" else "FAIL", nc, ne))
  list(s_ok = s_ok, d_ok = nc == ne, lines = lines, table = tab)
}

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
  diffs <- list()
  note <- function(f, s, field, a, b) diffs[[length(diffs) + 1L]] <<- data.frame(form = f, set = s, field = field, ours = as.character(a), stored = as.character(b), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(ours))) {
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
