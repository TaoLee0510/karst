# kn_tables_lib.R -- the design of design/DESIGN.md (version 3) as functions (package C5b).
#
# Pure R plus the digest package. No simulator, no landscape code, no file outside the study.
# The tables of design/tables/ are made from these functions by design/tables/kn_make_tables.R;
# the task scripts (R/kn_population_task.R, R/kn_dataset_task.R) read the tables, never the formulas.
#
# Sections of DESIGN.md that each function implements are named in its header.

KT <- list(
  rates = c(r1 = 5e-5, r4 = 2e-4, r16 = 8e-4),                  # section 4
  generators = c("abm_karst", "abm_alfak"),
  t0_all = c(30L, 60L, 120L, 240L, 480L, 960L, 1920L, 3840L),   # 30 x 2^k (DESIGN v3 8.1)   # section 8.1
  t0_start = c(60L, 120L, 240L, 480L, 960L, 1920L),
  # placeholders of section 7.6 (dry runs only; not evidence)
  placeholder_I = c(180, 360, 1080), placeholder_D = c(50, 200, 500),
  # founder fitness and division time of section 7.2: r_ref = log(1 + 0.1 f0) / 0.1, f0 as written in DESIGN.md
  founder_f = 0.459894905394435, dt = 0.1,
  base_first = 165000L, n_rep = 30L, pilot_seeds = 160501:160510, pilot_end = 2520,
  maintenance = c("2026-12-08 12:00:00", "2026-12-11 18:00:00"),   # scontrol show reservation: 2026Q4Maintenance (MAINT, IGNORE_JOBS, ALL_NODES),
  tiers = c("4G", "8G", "16G", "32G", "64G", "128G", "256G", "512G", "1000G")
)
# Literature-rate pilot (design/RATE_PILOT.md 2.2): four levels equally spaced on the log scale between the lowest (0.00011) and the highest
# (0.01) source value of cards/DESIGN_RANGES.tsv line 76, rounded half up to two significant digits. Kept apart from KT$rates: the production
# tables use names(KT$rates) and must not change.
KT$lit_ends <- c(0.00011, 0.01)
KT$rates_lit <- stats::setNames(vapply(0:3, function(i) { x <- KT$lit_ends[1] * (KT$lit_ends[2] / KT$lit_ends[1])^(i / 3)
  e <- floor(log10(x)); sc <- 10^(1 - e); floor(x * sc + 0.5) / sc }, 1), paste0("lit", 1:4))
KT$division_days <- log(2) / (log(1 + KT$dt * KT$founder_f) / KT$dt)   # 1.5416 days

# ---- seeds (DEFINITION.md section 10; same body as landscape/code/sim/landscape/kn_landscape.R) ----
if (!exists("kn_seed", mode = "function")) {
  kn_seed <- function(key) {
    vapply(key, function(k) {
      h <- digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE)
      v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
      as.integer(v %% 2147483647)
    }, 1L, USE.NAMES = FALSE)
  }
}

# the seed of a key into R's generator (as kn_landscape.R's; defined here so that scripts without the simulators can use it)
if (!exists("kn_set_seed", mode = "function")) kn_set_seed <- function(key) { RNGkind("Mersenne-Twister", "Inversion", "Rejection"); s <- kn_seed(key); set.seed(s); invisible(s) }

kt_tag <- function(x) gsub(".", "p", as.character(x), fixed = TRUE)

# ---- conditions (DESIGN.md section 2) ----------------------------------------------------------
# One row per condition with the columns the builder needs (kind and its arguments). The listing of
# C5a (design/seed_check/out/conditions_listing.tsv) is the reference: kt_check_against_listing().
#   kind: control_grf | control_flat | family_level | mixture | driver
#   comps: semicolon list of component specifications (NA: a mixed GRF, J or J_set given)
kt_conditions <- function() {
  rows <- list()
  add <- function(id, set, block, kind, sealed_only = FALSE, extra_rates = FALSE, lambda = NA, comps = NA_character_,
                  comp_index = NA, J = NA, J_set = NA_character_, continuous = FALSE, gate = NA_character_,
                  patch = NA, boundary = NA_character_, eta = NA, scale = NA_character_, background = NA_character_,
                  drv_kind = NA_character_, effect = NA)
    rows[[length(rows) + 1L]] <<- data.frame(
      condition_id = id, set = set, block_id = block, kind = kind, sealed_only = sealed_only, extra_rates = extra_rates,
      lambda = lambda, comps = comps, comp_index = comp_index, J = J, J_set = J_set, continuous = continuous,
      gate = gate, patch = patch, boundary = boundary, eta = eta, scale = scale, background = background,
      drv_kind = drv_kind, effect = effect, stringsAsFactors = FALSE)
  for (w in c(0.2, 0.4, 0.8, 1.6))
    add(paste0("G-w", kt_tag(w)), "M-G controls", paste0("G-w", kt_tag(w)), "control_grf", extra_rates = w == 0.8, lambda = w)
  add("N-flat", "M-G controls", "N-flat", "control_flat", extra_rates = TRUE)
  for (J in 2:4)
    add(sprintf("MG-J%d-global", J), "M-G global", sprintf("J%dP4", J), "mixture", extra_rates = J == 3L, J = J,
        gate = "global", eta = 0.5, scale = "1")
  for (J in 2:4) for (L in c(2, 4, 8)) for (b in c("g", "s"))
    add(sprintf("MG-J%d-P%d-%s", J, L, b), "M-G patchy", sprintf("J%dP%d", J, L), "mixture",
        extra_rates = ((J - 2L) - match(L, c(2, 4, 8)) + 1L) %% 3L == 0L, J = J, gate = "softmax", patch = L,
        boundary = if (b == "g") "gradual" else "sharp", eta = 0.5, scale = "1")
  add("MG-cont-P4-g", "M-G variants", "cont", "mixture", J_set = "2;3;4;5;6", continuous = TRUE, gate = "softmax",
      patch = 4, boundary = "gradual", eta = 0.5, scale = "1")
  add("MG-J3-P4-g-eqh", "M-G variants", "J3P4", "mixture", extra_rates = TRUE, J = 3, gate = "softmax", patch = 4,
      boundary = "gradual", eta = 0, scale = "1")
  add("MG-J3-P4-g-match", "M-G variants", "J3P4", "mixture", J = 3, gate = "softmax", patch = 4,
      boundary = "gradual", eta = 0.5, scale = "matched")
  mf <- list(A = c("A:3@1.6", "A:8@0.4"), E = c("E:10@1.6", "E:40@0.4"), D = c("D:weak@0.8", "D:strong@0.8"),
             P = c("P:near@1.6", "P:far@0.4"), K = c("K:k1", "K:k4"), T = c("T:4@1.6", "T:12@0.4"),
             S = c("S:disjoint", "S:shared"))
  for (f in names(mf)) {
    so <- f %in% c("T", "S"); blk <- paste0("MF-", f)
    add(sprintf("MF-%s-c1", f), "M-F", blk, "family_level", so, comps = mf[[f]][1], comp_index = 1L)
    add(sprintf("MF-%s-c2", f), "M-F", blk, "family_level", so, comps = mf[[f]][2], comp_index = 2L)
    for (b in c("g", "s"))
      add(sprintf("MF-%s-P4-%s", f, b), "M-F", blk, "mixture", so, extra_rates = b == "g", comps = paste(mf[[f]], collapse = ";"),
          gate = "softmax", patch = 4, boundary = if (b == "g") "gradual" else "sharp", eta = 0.5, scale = "1")
  }
  bgs <- c("G0p8", "J3P4g"); bg_cond <- c("G-w0p8", "MG-J3-P4-g"); bg_block <- c("G-w0p8", "J3P4")
  kinds <- c("chr", "ctx", "iso"); kinds_long <- c("chromosome", "context", "isolated"); effs <- c("x1p3", "x2"); eff_v <- c(1.3, 2)
  for (b in 1:2) for (k in 1:3) for (e in 1:2)
    add(sprintf("MD-%s-%s-%s", bgs[b], kinds[k], effs[e]), "M-D", bg_block[b], "driver",
        extra_rates = ((b - 1L) + (k - 1L) + (e - 1L)) %% 3L == 0L, background = bg_cond[b], drv_kind = kinds_long[k],
        effect = eff_v[e])
  mx <- c(G = "G:0.4", T = "T:12@0.4", K = "K:k4", S = "S:shared")
  pairs <- utils::combn(names(mx), 2L)
  for (i in seq_len(ncol(pairs))) {
    p <- pairs[, i]
    add(paste0("MX-", p[1], p[2]), "M-X", paste0("MX-", p[1], p[2]), "mixture", TRUE, extra_rates = i %in% c(1L, ncol(pairs)),
        comps = paste(mx[p], collapse = ";"), gate = "softmax", patch = 4, boundary = "gradual", eta = 0.5, scale = "1")
  }
  out <- do.call(rbind, rows)
  out$index <- seq_len(nrow(out))
  out
}

# ---- first-time-point day (DESIGN.md section 8.1) ------------------------------------------------
# `all_days` = the days permuted (DESIGN.md 8.1), `active` = the active candidate set. Both come from
# design/tables/t0_candidates.tsv (columns day, role = start | widen) when it exists (DESIGN.md version 3),
# else the version-2 constants. The permutation covers all days of the file in increasing order.
kt_t0_candidates <- function(file) {
  if (!file.exists(file)) return(list(all = KT$t0_all, start = KT$t0_start, source = "built-in constants (DESIGN v3: 30 x 2^k, start 60-1920)"))
  x <- utils::read.delim(file, stringsAsFactors = FALSE)
  stopifnot(all(c("day", "role") %in% names(x)), all(x$role %in% c("start", "widen")))
  list(all = sort(as.integer(x$day)), start = sort(as.integer(x$day[x$role == "start"])), source = file)
}
kt_t0 <- function(S, active = KT$t0_start, all_days = KT$t0_all) {
  vapply(S, function(s) {
    RNGkind("Mersenne-Twister", "Inversion", "Rejection")
    set.seed(kn_seed(sprintf("t0|%d", s)))
    p <- sample(all_days)
    p[p %in% active][1L]
  }, 1L)
}

# ---- observation designs (DESIGN.md section 7) ------------------------------------------------------
# DESIGN_RANGES.tsv (B5): assumed long layout with columns quantity, subset, n, q10, q25, q50, q75, q90
# (section 7.7). quantity: interval_divisions_est (subset tier1), interval_days (subset
# tier1_pdx_organoid_cellline), cells_per_timepoint_qc (subset tier1). A column not found is an error,
# not a silent default. The reader is tested on a synthetic file (design/tables/test_ranges.R).
kt_read_ranges <- function(file) {
  x <- utils::read.delim(file, stringsAsFactors = FALSE)
  need <- c("quantity", "subset", "n", "q10", "q25", "q50", "q75", "q90")
  if (!all(need %in% names(x))) stop("DESIGN_RANGES.tsv lacks columns: ", paste(setdiff(need, names(x)), collapse = ", "), call. = FALSE)
  x
}
# half up (ruling after C6 re-check 2): R's round() takes a half to the even number
kt_round_half_up <- function(x) floor(x + 0.5)
kt_signif_half_up <- function(x, d = 2L) { e <- floor(log10(abs(x))); sc <- 10^(d - 1L - e); floor(x * sc + 0.5) / sc }
kt_tie_fix <- function(v, lo10, hi90) {   # v = c(low, mid, high) after rounding; section 7.2 rule 4 (and 7.3 rule 2)
  if (v[1] == v[2]) v[1] <- if (lo10 < v[2]) lo10 else kt_round_half_up(v[2] / 2)
  if (v[3] == v[2]) v[3] <- if (hi90 > v[2]) hi90 else 2 * v[2]
  v
}
kt_observation_params <- function(ranges_file = NULL) {
  if (is.null(ranges_file) || !file.exists(ranges_file)) {
    return(list(mode = "placeholder", I = KT$placeholder_I, D = KT$placeholder_D, source = "DESIGN.md 7.6 placeholders",
                card_I = rep(NA_real_, 3), card_D = rep(NA_real_, 3)))
  }
  r <- kt_read_ranges(ranges_file)
  pick <- function(q, s) { x <- r[r$quantity == q & r$subset == s, ]; if (nrow(x) != 1L) stop("DESIGN_RANGES.tsv: need exactly one row for ", q, "/", s, call. = FALSE); x }
  g <- pick("interval_divisions_est", "tier1")
  if (g$n >= 10) {
    I <- kt_round_half_up(c(g$q25, g$q50, g$q75) * KT$division_days); lo <- kt_round_half_up(g$q10 * KT$division_days); hi <- kt_round_half_up(g$q90 * KT$division_days)
    mode <- "G"; card_I <- c(g$q25, g$q50, g$q75)
  } else {
    d <- pick("interval_days", "tier1_pdx_organoid_cellline")
    I <- kt_round_half_up(c(d$q25, d$q50, d$q75)); lo <- kt_round_half_up(d$q10); hi <- kt_round_half_up(d$q90); mode <- "D"; card_I <- c(d$q25, d$q50, d$q75)
  }
  I <- pmax(I, 2); lo <- max(lo, 2)
  I <- kt_tie_fix(I, lo, hi)
  I <- pmax(I, 2)   # the minimum of 2 days holds after the tie rule too (DESIGN 7.2 rule 3)
  cd <- pick("cells_per_timepoint_qc", "tier1")
  D <- kt_signif_half_up(c(cd$q25, cd$q50, cd$q75), 2)
  D <- kt_tie_fix(D, kt_signif_half_up(cd$q10, 2), kt_signif_half_up(cd$q90, 2))
  stopifnot(all(diff(I) > 0), all(diff(D) > 0))
  # for reading (m9 of C6): card quartiles in both units, the number of before-QC data sets, tier-2 quartiles beside the grid
  card_I_days <- if (mode == "G") card_I * KT$division_days else card_I
  card_I_div <- if (mode == "G") card_I else card_I / KT$division_days
  t2 <- r[r$quantity == "cells_per_timepoint_qc" & r$subset == "tier2", ]
  nb <- if ("n_before_qc" %in% names(cd)) cd$n_before_qc else NA
  list(mode = mode, I = I, D = D, source = sub(paste0("^", normalizePath(file.path(dirname(ranges_file), "..")), "/"), "", normalizePath(ranges_file)),
       card_I = card_I, card_D = c(cd$q25, cd$q50, cd$q75), card_I_days = card_I_days, card_I_div = card_I_div, n_before_qc = nb,
       tier2_D = if (nrow(t2) == 1L) c(t2$q25, t2$q50, t2$q75) else rep(NA_real_, 3), n_tier1_depth = cd$n)
}
# DESIGN 7.3 point 3: each depth against the cells bins of the pooled summary (smallest cells_lo to the largest cells_hi; an open
# top bin counts with its lower edge). Only the two bin columns are read; the flags are written, the bin edges are not.
kt_second_source <- function(D, card_file) {
  if (!file.exists(card_file)) return(rep(NA_character_, length(D)))
  x <- utils::read.delim(card_file, stringsAsFactors = FALSE, check.names = FALSE)[, c("cells_lo", "cells_hi")]
  lo <- min(x$cells_lo, na.rm = TRUE); hi <- max(ifelse(is.na(x$cells_hi), x$cells_lo, x$cells_hi), na.rm = TRUE)
  ifelse(D < lo, "below the card bins", ifelse(D > hi, "above the card bins", "inside the card bins"))
}

# the 11 designs (section 7.1); offsets are days after T0
kt_designs <- function(par) {
  I <- par$I; D <- par$D
  rows <- list()
  for (a in 1:3) for (b in 1:3)
    rows[[length(rows) + 1L]] <- data.frame(design_id = sprintf("T2-i%d-d%d", a, b), n_tp = 2L, interval_id = a, depth_id = b,
                                            interval_days = I[a], depth = D[b], offsets = paste(c(0, I[a]), collapse = ";"),
                                            cutoff_offset = I[a], stringsAsFactors = FALSE)
  for (n in c(4L, 8L))
    rows[[length(rows) + 1L]] <- data.frame(design_id = sprintf("S%d-d2", n), n_tp = n, interval_id = 2L, depth_id = 2L,
                                            interval_days = I[2], depth = D[2], offsets = paste(I[2] * (0:(n - 1L)), collapse = ";"),
                                            cutoff_offset = I[2] * (n - 1L), stringsAsFactors = FALSE)
  d <- do.call(rbind, rows)
  d$interval_divisions_for_reading <- d$interval_days / KT$division_days   # a computed double as decimal text: read by no step
  d$mode <- par$mode
  d$second_source <- if (!is.null(par$second_source)) par$second_source[d$depth_id] else NA_character_
  d$targets_offsets <- vapply(seq_len(nrow(d)), function(i) paste(d$cutoff_offset[i] + I, collapse = ";"), "")
  d
}

kt_num <- function(s) if (is.na(s) || !nzchar(s)) numeric(0) else as.numeric(strsplit(as.character(s), ";", fixed = TRUE)[[1L]])
kt_end_day <- function(T0, I) T0 + max(7 * I[2], I[3]) + I[3]            # section 9
# record days of a base seed (section 9): 30-day grid to END (next multiple of 30), the design days, the targets
kt_record_days <- function(T0, I) {
  end <- kt_end_day(T0, I)
  grid <- seq(30, ceiling(end / 30) * 30, by = 30)
  days <- T0 + c(0, I, 2:7 * I[2])
  targets <- unlist(lapply(c(I[1], I[2], I[3], 3 * I[2], 7 * I[2]), function(c0) T0 + c0 + I))
  sort(unique(c(grid, days, targets)))
}

# ---- identifiers (section 5) -------------------------------------------------------------------------
kt_landscape_id <- function(condition_id, S) sprintf("%s__S%d", condition_id, S)
kt_population_id <- function(generator, landscape_id, rate_id) sprintf("%s__%s__%s", generator, landscape_id, rate_id)
kt_dataset_id <- function(population_id, design_id) sprintf("%s__%s", population_id, design_id)
kt_beta <- function(rate_id) unname(c(KT$rates, KT$rates_lit)[rate_id])   # the value of any rate id (production r1/r4/r16 or lit1..lit4)
kt_pop_seed <- function(S, generator, rate_id) kn_seed(sprintf("pop|%d|%s|%s", S, generator, rate_id))

# One pilot table (the columns of pilot_populations_ext.tsv): every pilot condition (DESIGN 10 rows 1-14) at every rate id in `rate_ids`,
# ABM-Karst on all ten calibration seeds, ABM-alfak on the first three. Used by the literature-rate pilot (design/RATE_PILOT.md 3.1).
kt_pilot_populations <- function(cond, rate_ids, end_day, days_id, seeds = KT$pilot_seeds, alfak_seeds = KT$pilot_seeds[1:3]) {
  ps <- kt_pilot_spec()
  rows <- list()
  for (i in seq_len(nrow(ps))) for (r in rate_ids) for (S in seeds) for (g in c("abm_karst", "abm_alfak")) {
    if (g == "abm_alfak" && !(S %in% alfak_seeds)) next
    rows[[length(rows) + 1L]] <- data.frame(condition_id = ps$condition_id[i], base_seed = S, generator = g, rate_id = r, stringsAsFactors = FALSE)
  }
  x <- do.call(rbind, rows)
  x$landscape_id <- kt_landscape_id(x$condition_id, x$base_seed)
  x$population_id <- kt_population_id(x$generator, x$landscape_id, x$rate_id)
  x$beta <- kt_beta(x$rate_id); x$pop_seed <- kt_pop_seed(x$base_seed, x$generator, x$rate_id)
  x$set <- cond$set[match(x$condition_id, cond$condition_id)]; x$block_id <- cond$block_id[match(x$condition_id, cond$condition_id)]
  x$slot <- NA_integer_; x$replicate <- NA_integer_; x$split <- "calibration"; x$t0 <- NA_integer_
  x$end_day <- end_day; x$days_id <- days_id; x$task <- seq_len(nrow(x))
  x[, c("task", "population_id", "generator", "landscape_id", "condition_id", "set", "block_id", "slot", "replicate", "split", "base_seed", "rate_id", "beta", "pop_seed", "t0", "end_day", "days_id")]
}

# ---- the pilot (section 10) ---------------------------------------------------------------------------
kt_pilot_spec <- function() {
  data.frame(
    row = 1:14,
    condition_id = c("G-w0p2", "G-w0p8", "G-w1p6", "N-flat", "MG-J3-P4-g", "MG-J4-P2-s", "MG-cont-P4-g", "MD-J3P4g-chr-x2",
                     "MD-G0p8-iso-x2", "MF-A-P4-g", "MF-D-P4-g", "MF-K-P4-g", "MF-S-P4-g", "MX-GK"),
    rates = c("r1", "r1;r4;r16", "r1", "r1", "r1;r4;r16", rep("r1", 9)), stringsAsFactors = FALSE)
}

# ---- reading the listing of C5a ------------------------------------------------------------------------
kt_check_against_listing <- function(cond, listing_file) {
  l <- utils::read.delim(listing_file, stringsAsFactors = FALSE)
  m <- merge(cond[, c("index", "condition_id", "set", "block_id", "sealed_only", "extra_rates")],
             l[, c("index", "condition_id", "set", "block", "sealed_only", "extra_rates")], by = "index", suffixes = c("", ".l"))
  nrow(m) == nrow(l) && nrow(l) == nrow(cond) &&
    identical(m$condition_id, m$condition_id.l) && identical(m$set, m$set.l) && identical(m$block_id, m$block) &&
    identical(as.logical(m$sealed_only), as.logical(m$sealed_only.l)) && identical(as.logical(m$extra_rates), as.logical(m$extra_rates.l))
}

kt_write_tsv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
kt_sha256 <- function(files) vapply(files, function(f) digest::digest(file = f, algo = "sha256"), "", USE.NAMES = FALSE)
