# kn_run2_lib.R -- shared runner of stage 2 (step RUN-2; PLAN_Ver5.md 5, 11.3, 12, 13): the functions.
#
# Used by every stage-2 array: the baseline fits of E2, the oracle fits of D4, the forecasts of E2 and E4.
# This file holds no method. A method is a plug-in (section 5 below) that E2 or D2 registers; R/kn_run2_stub.R
# holds the stub used by the tests.
#
# Sections
#   1. constants (KR2)                      5. plug-in registry and checks of what a plug-in returns
#   2. small helpers (seeds, tiers, lists)  6. run protocol: begin, verify (skip), complete; run records
#   3. ids and arms                         7. failed rows, tier reruns and the 5% stop rule
#   4. task tables (pure, on data frames)   8. resources from pilot run records
#   9. guard helpers (every reader of this file calls kn_run2_assert_guard() first)
#
# Rules followed (PLAN_Ver5 section 5, rules 1 to 10):
#   * the readers here stop unless kn_split_guard_active() is TRUE (rule 2);
#   * the rows of a table with a `split` column come only through kn_split_guard_start / kn_dev_rows (rule 3);
#   * every per-row file name begins with the row id, and a row id begins with its data set id (rule 5);
#   * no symlink, no setwd(), no reads in other processes (rules 6, 7);
#   * a hash of a file (digest(file =) is a compiled reader the guard does not see, audit A5 B17) is taken
#     only after kn_assert_dev_path() of that path.
# Copied pieces (originals not edited; sha256 of the originals on 2026-12-12):
#   [C1] R/kn_task_common.R e4088a28b88e92181dd8a08ea492d54c7694a1ba4638b0910504aebe44591c2c:
#        kn_atomic_rds, the begin/complete protocol of kn_run_begin/kn_run_complete, kn_peak_memory_mb
#   [C2] R/kn_resources.R b8a884d46d32dc8967735b5a398c1efd65869bc80aef2069fe72bbee3e2481ce:
#        kn_compress_ints, kn_expand_ints, kn_split_list (the 4,000-character cut), the tier rule "2 x peak"
#   [C3] R/kn_missing.R fecdb91dabb225b16dadc7301d7a3cbdc0c2edcdcb4664838b1dc111c914d60c:
#        reading sacct's task records and range records; the busy states
#   [C4] R/kn_tables_lib.R d3099e38b0f97b42b274c97f2414962e821675f0045cb5707b8d7342b042ee53: the seed formula of kn_seed
# Needs the R package digest.

# ---- 1. Constants ----------------------------------------------------------------------------------------

KR2 <- list(
  version = "RUN-2 Ver1",
  record_spec = "design/RECORD_SPEC.md Ver1 + sections 10-12 (2026-12-12)",   # stamped into every fit and forecast record
  beta_default = 5e-5,                                                     # PLAN 3 (P1 = B5), default arm
  # generating levels (DESIGN 4.1; checked against the `beta` column of populations.tsv when a table is built)
  beta_levels = c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01),
  main_levels = c("lit1", "lit2", "lit3", "lit4"),
  fit_methods = c("karst", "alfak-dev", "alfak-main"),                     # D1 9.2 names
  references = c("ref_neutral", "ref_true_landscape"),                     # E1 10.2 names (no change: no run)
  # D4 (PLAN 8.2, 12): the 9 variants on every D4 data set, and the 2 on the chromosome events only
  d4_variants = c("O-L1", "O-L1+B7b", "O-L3", "O-L3+B7b", "O-L4", "O-L4+B7b", "O-all", "O-all+B7b", "B7b"),
  d4_chr_variants = c("O-L2", "O-L2+B7b"),
  d4_large_step_variants = c("O-L1", "O-L1+B7b"),                          # D1 4.2: O-L1 only where large steps exist
  d4_no_large_step_groups = "flat",                                        # D1 4.2: every condition but N-flat has large steps
  arms = c("default", "oracle", "both"),                                   # "both": the same run serves both arms
  tiers = c("4G", "8G", "16G", "32G", "64G", "128G", "256G", "512G", "1000G"),   # hpc/env.sh KN_TIERS
  fit_ladder = c("128G", "256G", "512G", "1000G"),                         # Tao's ladder for fits (PLAN 12)
  top_tier = "1000G",
  stop_share = 0.05,                                                       # PLAN 13, counted per fit
  max_array_index = 99999L,                                                # MaxArraySize 100001: indices below 100,000
  max_array_chars = 4000L,                                                 # slurmctld refuses --array above 4,096 characters
  time_max = "12:00:00",
  replicates = 5L,                                                         # E1 3
  horizons = c(11, 26, 70),                                                # E1 1, DESIGN 7.5
  # what a forecast run record must hold (E1 10.2 = fm_run_fields of R/kn_forecast_measures.R; the test
  # checks that the two lists are equal). The runner adds the first seven; the plug-in returns the rest.
  fc_runner_fields = c("dataset_id", "method", "arm", "variant", "beta_fit", "beta_forecast", "fit_ids"),
  fc_plugin_fields = c("map", "x0", "start_share", "engine", "replicates", "q", "status"),
  # identity fields every record carries (E1 10 first paragraph; D1 9.2)
  id_fields = c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator",
                "design_id", "split", "cutoff_day"),
  # sacct states of a task that is active or will be requeued by Slurm: its row is never listed for a rerun [C3]
  busy_states = "^(RUNNING|PENDING|REQUEUE|RESIZING|SUSPENDED|CONFIGURING|COMPLETING|NODE_FAIL|PREEMPTED)",
  # an R error with one of these messages is a lack of memory, not a method outcome: the task fails
  resource_error = "cannot allocate|memory exhausted|vector memory|std::bad_alloc|out of memory",
  exit_input_missing = 3L,                                                 # a forecast whose fit record is missing
  exit_memory = 4L,                                                        # R itself ran out of memory (treated as out of memory)
  exit_guard = 5L                                                          # a guard refused a read: stop rule of PLAN 13
)

# ---- 2. Small helpers --------------------------------------------------------------------------------------

# Seed of an identity key [C4]: first 8 hex digits of SHA-256 of "karst_next|<key>", modulo 2^31 - 1. No path.
kn_run2_seed <- function(key) {
  stopifnot(is.character(key), length(key) >= 1L, !any(grepl("/", key, fixed = TRUE)))
  vapply(key, function(k) {
    h <- digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE)
    v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
    as.integer(v %% 2147483647)
  }, 1L, USE.NAMES = FALSE)
}
kn_run2_sha_text <- function(x) digest::digest(enc2utf8(paste(x, collapse = "\n")), algo = "sha256", serialize = FALSE)

# Integer lists [C2]: "1-5,8" <-> c(1:5, 8)
kn_run2_compress <- function(v) {
  v <- sort(unique(as.integer(v)))
  if (!length(v)) return("")
  r <- split(v, cumsum(c(1, diff(v) != 1)))
  paste(vapply(r, function(z) if (length(z) == 1L) as.character(z) else paste0(z[1L], "-", z[length(z)]), ""), collapse = ",")
}
kn_run2_expand <- function(txt) {
  if (is.null(txt) || is.na(txt) || !nzchar(txt)) return(integer(0))
  out <- unlist(lapply(strsplit(txt, ",", fixed = TRUE)[[1L]], function(p) {
    if (grepl("-", p, fixed = TRUE)) { ab <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); stopifnot(length(ab) == 2L, ab[1L] <= ab[2L]); seq(ab[1L], ab[2L]) }
    else as.integer(p)
  }))
  if (anyNA(out)) stop("not an integer list: ", txt, call. = FALSE)
  out
}

# Cuts a set of task numbers into Slurm arrays below both limits. Each piece: offset (task = index + offset), the
# --array list of indices (starting at 1), the number of tasks, and the task numbers covered. Indices stay at most
# max_index (MaxArraySize 100001) and the list at most max_chars characters.
kn_run2_cut_arrays <- function(tasks, max_index = KR2$max_array_index, max_chars = KR2$max_array_chars) {
  tasks <- sort(unique(as.integer(tasks)))
  if (!length(tasks)) return(data.frame(offset = integer(0), array = character(0), n = integer(0), first = integer(0), last = integer(0)))
  stopifnot(all(tasks >= 1L))
  out <- list(); i <- 1L
  while (i <= length(tasks)) {
    off <- tasks[i] - 1L
    j <- i
    # extend while the index stays below the limit; the list length is checked on the compressed form
    lim <- which(tasks - off <= max_index)
    jmax <- max(lim[lim >= i])
    piece <- tasks[i:jmax]
    s <- kn_run2_compress(piece - off)
    if (nchar(s) > max_chars) {                      # too long: shrink at run boundaries
      runs <- strsplit(s, ",", fixed = TRUE)[[1L]]
      keep <- character(0)
      for (r in runs) { if (length(keep) && nchar(paste(c(keep, r), collapse = ",")) > max_chars) break; keep <- c(keep, r) }
      s <- paste(keep, collapse = ",")
      piece <- kn_run2_expand(s) + off
      jmax <- i + length(piece) - 1L
    }
    out[[length(out) + 1L]] <- data.frame(offset = off, array = s, n = length(piece), first = min(piece), last = max(piece), stringsAsFactors = FALSE)
    i <- jmax + 1L
  }
  res <- do.call(rbind, out)
  stopifnot(sum(res$n) == length(tasks), all(nchar(res$array) <= max_chars))
  res
}

# Memory tiers. kn_run2_tier_gb("128G") = 128. kn_run2_tier_of_mb(131072) = "128G" (the smallest tier holding it).
kn_run2_tier_gb <- function(tier) as.numeric(sub("G$", "", tier))
kn_run2_tier_of_gb <- function(gb) {
  t <- KR2$tiers[which(kn_run2_tier_gb(KR2$tiers) >= gb - 1e-9)[1L]]
  if (is.na(t)) KR2$top_tier else t
}
# A sacct ReqMem ("128G", "131072M", "1000Gn", "1T") as a tier.
kn_run2_reqmem_tier <- function(x) {
  vapply(as.character(x), function(s) {
    m <- regmatches(s, regexec("^([0-9.]+)([KMGT])[nc]?$", s))[[1L]]
    if (length(m) != 3L) return(NA_character_)
    gb <- as.numeric(m[2L]) * c(K = 1 / 1048576, M = 1 / 1024, G = 1, T = 1024)[[m[3L]]]
    kn_run2_tier_of_gb(gb)
  }, "", USE.NAMES = FALSE)
}
# The tier of the rerun after running out of memory at `tier`. Fits follow Tao's ladder 128G -> 256G -> 512G -> 1000G
# (a fit below 128G goes to 128G first); populations, data sets, forecasts and truth objects take the next tier (E3 F1:
# kind "truth" added). NA at the top: final.
kn_run2_next_tier <- function(tier, kind = c("fit", "forecast", "truth")) {
  kind <- match.arg(kind)
  vapply(tier, function(t) {
    if (!(t %in% KR2$tiers)) stop("not a memory tier: ", t, call. = FALSE)
    if (t == KR2$top_tier) return(NA_character_)
    if (kind == "fit") {
      up <- KR2$fit_ladder[kn_run2_tier_gb(KR2$fit_ladder) > kn_run2_tier_gb(t)]
      return(up[1L])
    }
    KR2$tiers[match(t, KR2$tiers) + 1L]
  }, "", USE.NAMES = FALSE)
}

# "HH:MM:SS" <-> seconds
kn_run2_hms <- function(sec) { sec <- as.integer(ceiling(sec)); sprintf("%02d:%02d:%02d", sec %/% 3600L, (sec %% 3600L) %/% 60L, sec %% 60L) }
kn_run2_secs <- function(hms) { p <- as.integer(strsplit(hms, ":", fixed = TRUE)[[1L]]); stopifnot(length(p) == 3L); p[1L] * 3600L + p[2L] * 60L + p[3L] }

# ---- 3. Ids and arms ------------------------------------------------------------------------------------------

# The arm a run is filed under. A run whose β is the same in both arms is one run, filed as "both": every r1 row
# (the generating rate is 5e-5, PLAN 3) and the true-landscape reference (propagated at the own rate in both arms,
# E1 3). Readers that select an arm take its rows and the "both" rows (kn_run2_in_arm).
kn_run2_arm_key <- function(arm, rate_id, method) {
  stopifnot(all(arm %in% c("default", "oracle", "both")))
  ifelse(rate_id == "r1" | method == "ref_true_landscape", "both", arm)
}
kn_run2_in_arm <- function(arm_col, arm) arm_col == arm | arm_col == "both"

# Variant tag in an id: "+" becomes "_" ("O-L1+B7b" -> "O-L1_B7b"); "__" never occurs in a tag.
kn_run2_vtag <- function(variant) gsub("+", "_", variant, fixed = TRUE)
kn_run2_fit_id <- function(dataset_id, method, arm, variant) paste(dataset_id, "fit", method, arm, kn_run2_vtag(variant), sep = "__")
kn_run2_fc_id <- function(dataset_id, method, arm, variant) paste(dataset_id, "fc", method, arm, kn_run2_vtag(variant), sep = "__")
# The id of the fit a reader wants, given the arm asked for (maps r1 rows to "both").
kn_run2_fit_id_for <- function(dataset_id, method, arm, variant, rate_id) kn_run2_fit_id(dataset_id, method, kn_run2_arm_key(arm, rate_id, method), variant)
kn_run2_id_ok <- function(id) grepl("^[A-Za-z0-9][A-Za-z0-9_.+-]*$", id) & !grepl("/", id, fixed = TRUE)

# Seed keys (DESIGN 6.2; E1 3): a fit `fit|<data set>|<method>|<variant>` (the same in both arms: common random
# numbers); forecast replicate i `E1|forecast_abm|<data set>|<i>`, shared by every method, arm and variant.
kn_run2_fit_seed_key <- function(dataset_id, method, variant) sprintf("fit|%s|%s|%s", dataset_id, method, variant)
kn_run2_fc_seed_keys <- function(dataset_id, n = KR2$replicates) sprintf("E1|forecast_abm|%s|%d", dataset_id, seq_len(n))

# ---- 4. Task tables (pure; the caller passes development rows taken through the split guard) --------------------

# Adds `beta_own` (the population's generating rate, from populations.tsv) to the data-set rows and checks it
# against the levels of DESIGN 4.1. `ds`, `pops`: development rows (kn_dev_rows).
kn_run2_join_rates <- function(ds, pops) {
  stopifnot(all(c("dataset_id", "population_id", "rate_id", "split") %in% names(ds)), all(c("population_id", "beta") %in% names(pops)))
  m <- match(ds$population_id, pops$population_id)
  if (anyNA(m)) stop(sum(is.na(m)), " data set(s) have no development population row (first: ", ds$dataset_id[is.na(m)][1L], ")", call. = FALSE)
  ds$beta_own <- as.numeric(pops$beta[m])
  want <- KR2$beta_levels[ds$rate_id]
  if (anyNA(want)) stop("unknown rate id: ", paste(unique(ds$rate_id[is.na(want)]), collapse = ", "), call. = FALSE)
  bad <- abs(ds$beta_own - want) > 1e-12 * want
  if (any(bad)) stop(sum(bad), " population(s) have a beta that is not their level's (first: ", ds$population_id[bad][1L], ")", call. = FALSE)
  ds
}

.kn_run2_cols <- c("task", "row_id", "kind", "purpose", KR2$id_fields, "n_tp", "method", "arm", "variant",
                   "beta_own", "beta_fit", "beta_forecast", "fit_ids", "seed_key")

# Rows for one (method, arm, variant) on the data sets `ds` (with beta_own). kind "fit" or "forecast".
kn_run2_rows <- function(ds, kind, purpose, method, arm, variant, fit_variant = "default") {
  if (!nrow(ds)) return(NULL)
  stopifnot(kind %in% c("fit", "forecast"), arm %in% c("default", "oracle"))
  a <- kn_run2_arm_key(arm, ds$rate_id, method)
  beta_arm <- if (arm == "oracle") ds$beta_own else rep(KR2$beta_default, nrow(ds))
  if (kind == "fit") {
    stopifnot(method %in% KR2$fit_methods)
    id <- kn_run2_fit_id(ds$dataset_id, method, a, variant)
    bf <- beta_arm; bfc <- NA_real_; fid <- ""; sk <- kn_run2_fit_seed_key(ds$dataset_id, method, variant)
  } else {
    id <- kn_run2_fc_id(ds$dataset_id, method, a, variant)
    sk <- sprintf("E1|forecast_abm|%s", ds$dataset_id)
    if (method %in% KR2$fit_methods) {
      bf <- beta_arm; bfc <- beta_arm
      fid <- kn_run2_fit_id(ds$dataset_id, method, a, fit_variant)
    } else if (method == "ref_neutral") {
      bf <- NA_real_; bfc <- beta_arm; fid <- ""
    } else if (method == "ref_true_landscape") {
      bf <- NA_real_; bfc <- ds$beta_own; fid <- ""
    } else stop("unknown forecast method: ", method, call. = FALSE)
  }
  out <- data.frame(task = NA_integer_, row_id = id, kind = kind, purpose = purpose, ds[, KR2$id_fields], n_tp = ds$n_tp,
                    method = method, arm = a, variant = variant, beta_own = ds$beta_own, beta_fit = bf, beta_forecast = bfc,
                    fit_ids = fid, seed_key = sk, stringsAsFactors = FALSE)
  out[, .kn_run2_cols]
}

# Final form of a task table: rows ordered so that every (method, arm, rate, variant) group is one run of task numbers,
# task numbers 1..n, ids checked (unique, no path, begin with the data set id), split column present and development.
kn_run2_finish <- function(rows, order_by = c("method", "variant", "rate_id", "arm")) {
  x <- do.call(rbind, rows)
  if (is.null(x) || !nrow(x)) stop("an empty task table", call. = FALSE)
  lev <- function(v, first) factor(v, levels = unique(c(first, sort(unique(v)))))
  keys <- list(method = lev(x$method, c(KR2$fit_methods, KR2$references)), variant = lev(x$variant, c("default", "none", KR2$d4_variants, KR2$d4_chr_variants)),
               rate_id = lev(x$rate_id, c("r1", KR2$main_levels)), arm = lev(x$arm, KR2$arms))
  o <- do.call(order, c(lapply(order_by, function(k) keys[[k]]), list(x$dataset_id)))
  x <- x[o, , drop = FALSE]
  x$task <- seq_len(nrow(x)); rownames(x) <- NULL
  if (anyDuplicated(x$row_id)) stop("duplicate row ids (first: ", x$row_id[duplicated(x$row_id)][1L], ")", call. = FALSE)
  if (!all(kn_run2_id_ok(x$row_id))) stop("a row id holds a character outside [A-Za-z0-9_.+-]", call. = FALSE)
  if (!all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) stop("a row id does not begin with its data set id", call. = FALSE)
  if (!all(x$split == "development")) stop("a row of a task table is not development", call. = FALSE)
  x
}

# E2: baseline fits. Default arm on every data set; oracle arm on the main populations (lit1 to lit4); r1 once ("both").
kn_run2_table_fit_baseline <- function(ds) {
  main <- ds[ds$rate_id %in% KR2$main_levels, , drop = FALSE]
  rows <- list()
  for (m in KR2$fit_methods) {
    rows[[length(rows) + 1L]] <- kn_run2_rows(ds, "fit", "E2", m, "default", "default")
    rows[[length(rows) + 1L]] <- kn_run2_rows(main, "fit", "E2", m, "oracle", "default")
  }
  kn_run2_finish(rows)
}

# D4: oracle fits of KARST in the oracle arm, two-time-point designs of the D4 conditions (km_group_of not NA),
# main populations at lit1 to lit3 and the r1 controls ("both"); never lit4 (PLAN 8.2). With `d1_applicability`
# (default) O-L1 and O-L1+B7b are left out of N-flat (D1 4.2, last bullet); without it the table has PLAN 12's
# "at most" count. `group_of`: km_group_of of R/kn_measures.R.
kn_run2_table_fit_d4 <- function(ds, group_of, d1_applicability = TRUE) {
  g <- group_of(ds$condition_id)
  d <- ds[ds$n_tp == 2L & !is.na(g) & ds$rate_id %in% c("r1", "lit1", "lit2", "lit3"), , drop = FALSE]
  gd <- group_of(d$condition_id)
  rows <- list()
  for (v in KR2$d4_variants) {
    keep <- if (d1_applicability && v %in% KR2$d4_large_step_variants) !(gd %in% KR2$d4_no_large_step_groups) else rep(TRUE, nrow(d))
    rows[[length(rows) + 1L]] <- kn_run2_rows(d[keep, , drop = FALSE], "fit", "D4", "karst", "oracle", v)
  }
  for (v in KR2$d4_chr_variants) rows[[length(rows) + 1L]] <- kn_run2_rows(d[gd == "chr", , drop = FALSE], "fit", "D4", "karst", "oracle", v)
  kn_run2_finish(rows)
}

# E2: baseline forecasts. Default arm: the three methods and the neutral reference on every data set, the true-landscape
# reference once per data set ("both"); oracle arm: the three methods and the neutral reference on the main populations.
kn_run2_table_forecast_baseline <- function(ds) {
  main <- ds[ds$rate_id %in% KR2$main_levels, , drop = FALSE]
  rows <- list()
  for (m in c(KR2$fit_methods, "ref_neutral")) {
    rows[[length(rows) + 1L]] <- kn_run2_rows(ds, "forecast", "E2", m, "default", "none")
    rows[[length(rows) + 1L]] <- kn_run2_rows(main, "forecast", "E2", m, "oracle", "none")
  }
  rows[[length(rows) + 1L]] <- kn_run2_rows(ds, "forecast", "E2", "ref_true_landscape", "default", "none")
  kn_run2_finish(rows)
}

# Truth objects (RECORD_SPEC 3; D3 F2): one row per two-time-point development data set, every rate (lit4 and r1 included),
# both generators. Run before any fit of a two-time-point data set (the fit reads its node file).
kn_run2_table_truth <- function(ds) {
  d <- ds[ds$n_tp == 2L, , drop = FALSE]
  x <- data.frame(task = NA_integer_, row_id = paste0(d$dataset_id, "__truth"), kind = "truth", purpose = "truth", d[, KR2$id_fields],
                  n_tp = d$n_tp, method = "truth", arm = "none", variant = "none", beta_own = d$beta_own, beta_fit = NA_real_,
                  beta_forecast = NA_real_, fit_ids = "", seed_key = paste0("nodes|", d$dataset_id), stringsAsFactors = FALSE)
  kn_run2_finish(list(x[, .kn_run2_cols]), order_by = c("rate_id", "method"))
}

# PLAN 12's upper bounds of E4's attribution, as counts only (the tables are made by E4 once the deficit groups are
# known): fits = B7b in the default arm on every non-lit4 data set (the r1 two-time-point ones are D4's "B7b" rows,
# same id, reused); forecasts = R_fit and R_forecast on the main non-lit4 data sets, and L_in, L_out, B7b, S, H on
# every non-lit4 data set.
kn_run2_attribution_upper <- function(ds) {
  nl4 <- ds[ds$rate_id != "lit4", , drop = FALSE]
  main <- nl4[nl4$rate_id != "r1", , drop = FALSE]
  r1_2tp <- sum(nl4$rate_id == "r1" & nl4$n_tp == 2L)
  c(fits = nrow(nl4), fits_reused_from_d4 = r1_2tp, fits_new = nrow(nl4) - r1_2tp,
    forecasts = 2L * nrow(main) + 5L * nrow(nl4))
}

# Counts of a task table by its key columns (for the log).
kn_run2_counts <- function(x, by = c("kind", "purpose", "method", "arm", "variant", "rate_id")) {
  a <- stats::aggregate(list(n = rep(1L, nrow(x))), x[, by, drop = FALSE], sum)
  a[do.call(order, unname(as.list(a[by]))), , drop = FALSE]
}

# ---- 5. Plug-ins --------------------------------------------------------------------------------------------
#
# A plug-in is a named list. E2 registers KARST 1.1.4 rc, alfak-dev, alfak-main and the forecast task; D2 the oracle
# variants (they are variants of the method "karst"). Fields:
#   name         the method as in the task table: "karst", "alfak-dev", "alfak-main" (kind "fit"); "karst", "alfak-dev",
#                "alfak-main", "ref_neutral", "ref_true_landscape" (kind "forecast"); or a stub name
#   kind         "fit" or "forecast"
#   variants     the variants it runs ("default" and the D1 names for fits; "none" and E1's names for forecasts)
#   packages     namespaces the runner loads BEFORE the split guard is started (rule 1); loading later is refused
#   code_files   files whose content decides a result (absolute, or relative to KN_STUDY); hashed into method_hash
#   library_hash function() -> one string (optional; default: sha256 of each package's DESCRIPTION and R/<pkg>.rdb)
#   needs_truth  TRUE gives ctx$dataset_full() and ctx$read_population() (oracles, B7b, references); FALSE: the method
#                sees only the training counts
#   run          function(input, ctx) -> list (below). An R error is caught: a recorded outcome ("error" + message),
#                unless it is a guard refusal or a lack of memory, which fail the task.
#   predict      (kind "fit") function(state, karyotypes) -> data.frame(karyotype, fitness, sd[, sd_model, in_domain]).
#                Called by the runner AFTER run() has returned, with the node labels of the data set (D1 3.0, sorted),
#                so the fit itself never sees the node table (which holds the event partners chosen with the truth).
#   keep_state   (kind "fit") TRUE keeps `state` in the fit record (default FALSE: dropped after predict)
#
# input (fit):      row (the task row: ids, method, arm, variant, beta_fit, ...), train (dataset_id, counts: karyotype x
#                   time point matrix, days, days_rel, depth, cutoff_day, t0), beta (= row$beta_fit), seed, seed_key
# input (forecast): row, train, beta_fit, beta_forecast, parent (named counts at the cutoff = last training time point),
#                   horizons (days after the cutoff), replicate_seeds, replicate_seed_keys, fits (named list: fit id ->
#                   the fit record; status "ok" for every one, else the runner records "fit failed" itself)
# ctx:              dataset_full(), read_population() (only when needs_truth), tmp (a temporary folder), memory_tier, log(msg)
#
# returns (fit):      status ("ok" | "error"; default "ok"), message, convergence, minobs, minobs_source,
#                     map = data.frame(k, mean[, in_domain][, fq, nn][, source]) at the map's absolute level (as_alfak()'s
#                       or alfak's landscape) on R_d; karst: in_domain (logical, every row) and domain (labels, majors
#                       first) are required; alfak-dev / alfak-main: fq and nn (logical) are required;
#                       or map = NULL with no_map_reason (a fit that succeeded without an alfak-format map; RECORD_SPEC 10),
#                     state (whatever predict() needs), extra (list: patch hash, frame hash of B7b, as_alfak seed, ...)
# returns (forecast): map, x0, start_share, engine, replicates, q, status (one per horizon, "ok" or the outcome text of
#                     E1 6), extra (optional; c_T, c_A, b, mu of a variant, ...)
# The full record layout is design/RECORD_SPEC.md.

.kn_run2_registry <- new.env(parent = emptyenv())
kn_run2_register <- function(plugin) {
  need <- c("name", "kind", "variants", "run")
  miss <- setdiff(need, names(plugin))
  if (length(miss)) stop("plug-in lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  stopifnot(plugin$kind %in% c("fit", "forecast"), is.function(plugin$run), is.character(plugin$variants))
  if (is.null(plugin$packages)) plugin$packages <- character(0)
  if (is.null(plugin$code_files)) plugin$code_files <- character(0)
  if (is.null(plugin$needs_truth)) plugin$needs_truth <- FALSE
  key <- paste(plugin$kind, plugin$name, sep = "|")
  assign(key, plugin, envir = .kn_run2_registry)
  invisible(key)
}
kn_run2_plugin <- function(kind, method) {
  key <- paste(kind, method, sep = "|")
  if (!exists(key, envir = .kn_run2_registry, inherits = FALSE)) stop("no plug-in registered for ", key, call. = FALSE)
  get(key, envir = .kn_run2_registry, inherits = FALSE)
}
kn_run2_registered <- function() sort(ls(.kn_run2_registry))

# Absolute paths of a plug-in's code files (relative ones are taken from the study folder).
kn_run2_abs <- function(f, study) ifelse(grepl("^/", f), f, file.path(study, f))

# Checks a fit result. Stops (a defect of the plug-in, never a method outcome) when a required field is missing.
kn_run2_check_fit_result <- function(res, method, variant = "default") {
  if (!is.list(res)) stop("the fit plug-in returned no list", call. = FALSE)
  st <- if (is.null(res$status)) "ok" else res$status
  if (!(st %in% c("ok", "error"))) stop("fit status must be ok or error, not ", st, call. = FALSE)
  if (st == "error") return(invisible(TRUE))
  m <- res$map
  # Tao 2026-12-12 (E3 F4): a fit that succeeded without an alfak-format map is a scored fit: status ok, map NULL and the
  # reason in `no_map_reason` (RECORD_SPEC 10); its forecasts get the outcome "fit has no map"
  if (is.null(m)) {
    if (!is.character(res$no_map_reason) || length(res$no_map_reason) != 1L || !nzchar(res$no_map_reason))
      stop("a fit with status ok and no map must give no_map_reason (RECORD_SPEC 10)", call. = FALSE)
    m <- NULL
  } else if (!is.data.frame(m) || !all(c("k", "mean") %in% names(m))) stop("the fit result has no map (k, mean)", call. = FALSE)
  if (!is.null(m) && !nrow(m)) stop("the fit result has an empty map; give map = NULL with no_map_reason, or status 'error'", call. = FALSE)
  if (!is.null(m) && anyDuplicated(m$k)) stop("the map repeats a karyotype", call. = FALSE)
  if (!is.null(m) && !is.numeric(m$mean)) stop("map$mean is not numeric", call. = FALSE)
  if (!is.null(m) && method == "karst") {
    if (!("in_domain" %in% names(m)) || !is.logical(m$in_domain) || anyNA(m$in_domain)) stop("a karst map needs in_domain (logical, every karyotype)", call. = FALSE)
    if (!is.character(res$domain) || !length(res$domain)) stop("a karst fit needs `domain` (labels, majors first)", call. = FALSE)
  }
  if (!is.null(m) && method %in% c("alfak-dev", "alfak-main")) {
    if (!all(c("fq", "nn") %in% names(m)) || !is.logical(m$fq) || !is.logical(m$nn)) stop("an alfak map needs fq and nn (logical)", call. = FALSE)
  }
  # RECORD_SPEC 4: an oracle or B7b fit names its patch and build; a B7b fit its initial-state frame
  if (variant %in% c(KR2$d4_variants, KR2$d4_chr_variants)) {
    need <- c("patch_sha256", "build_sha256", if (grepl("B7b", variant, fixed = TRUE)) "frame_sha256")
    miss <- need[!vapply(need, function(k) is.character(res$extra[[k]]) && length(res$extra[[k]]) == 1L && nzchar(res$extra[[k]]), NA)]
    if (length(miss)) stop("an oracle fit (", variant, ") must give extra$", paste(miss, collapse = ", extra$"), call. = FALSE)
  }
  invisible(TRUE)
}
# Checks a prediction on the node labels (D1 9.2: one row per node, fitness and sd).
kn_run2_check_prediction <- function(p, nodes) {
  if (!is.data.frame(p) || !all(c("karyotype", "fitness", "sd") %in% names(p))) stop("the prediction needs karyotype, fitness, sd", call. = FALSE)
  if (anyDuplicated(p$karyotype)) stop("the prediction repeats a karyotype", call. = FALSE)
  if (!setequal(as.character(p$karyotype), nodes)) stop("the prediction is not on the node table (one row per node)", call. = FALSE)
  if (!is.numeric(p$fitness)) stop("prediction$fitness is not numeric", call. = FALSE)
  invisible(TRUE)
}

kn_run2_check_fc_result <- function(res) {
  if (!is.list(res)) stop("the forecast plug-in returned no list", call. = FALSE)
  miss <- setdiff(KR2$fc_plugin_fields, names(res))
  if (length(miss)) stop("the forecast result lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!is.character(res$status) || is.null(names(res$status)) || !length(res$status)) stop("forecast status must be a named character vector (one per horizon)", call. = FALSE)
  invisible(TRUE)
}

# TRUE for an error that must fail the task instead of being recorded as the method's outcome.
kn_run2_fatal_error <- function(e) {
  inherits(e, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read", "interrupt", "kn_run2_fail")) ||
    grepl(KR2$resource_error, conditionMessage(e), ignore.case = TRUE)
}

# ---- 6. Run protocol [C1] -------------------------------------------------------------------------------------------
# Files of a row: <dir>/<row_id>.rds (the result), <row_id>.run.tsv (record of a completed row), <row_id>.run.tsv.started
# (record of an attempt), and extra outputs <data set id>__<suffix>.rds named in the record.
#   * result + completed record, every "cmp:" item equal and the result's sha256 equal to the recorded one -> "exists"
#     (skipped); a difference stops the task (never a silent keep), unless KN_SUPERSEDE=1 (renamed .superseded.<time>);
#   * anything else is an earlier attempt that died (out of memory, time-out, NODE_FAIL requeue): moved aside to
#     <file>.died.<job or time>, and the row runs again.

kn_run2_atomic_rds <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  saveRDS(x, tmp)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
kn_run2_write_tsv <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
# A record value must not hold a tab or a newline (one item per line).
kn_run2_clean <- function(x) gsub("[\t\r\n]+", " ", as.character(x))
kn_run2_info <- function(...) {
  v <- list(...)
  data.frame(item = names(v), value = vapply(v, function(z) kn_run2_clean(paste(z, collapse = ";")), ""), stringsAsFactors = FALSE)
}
kn_run2_read_record <- function(file) {
  kn_run2_assert_guard()
  utils::read.delim(file, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
}
kn_run2_record_value <- function(rec, item) { v <- rec$value[rec$item == item]; if (length(v)) v[length(v)] else NA_character_ }

kn_run2_begin <- function(out, info) {
  kn_run2_assert_guard()
  rec <- paste0(out, ".run.tsv"); st <- paste0(out, ".run.tsv.started")
  want <- Sys.getenv("KN_CODE_HASH", "")
  have <- kn_run2_record_value(info, "cmp:code_hash")
  if (nzchar(want) && !identical(want, have)) stop("the task's code hash ", have, " differs from the array's ", want, " (a file changed during the array)", call. = FALSE)
  if (file.exists(out) && file.exists(rec)) {
    old <- kn_run2_read_record(rec)
    a <- old[startsWith(old$item, "cmp:"), ]; b <- info[startsWith(info$item, "cmp:"), ]
    m <- merge(a, b, by = "item", all = TRUE, suffixes = c(".old", ".new"))
    bad <- m$item[is.na(m$value.old) | is.na(m$value.new) | m$value.old != m$value.new]
    have_sha <- kn_run2_sha256(out)
    if (!identical(have_sha, kn_run2_record_value(old, "result_sha256"))) bad <- c(bad, "result_sha256")
    ex <- kn_run2_record_value(old, "extra_outputs")
    if (!is.na(ex) && nzchar(ex)) for (p in strsplit(ex, ";", fixed = TRUE)[[1L]]) {
      kv <- strsplit(p, "=", fixed = TRUE)[[1L]]
      f <- file.path(dirname(out), kv[1L])
      if (!file.exists(f) || !identical(kn_run2_sha256(f), kv[2L])) bad <- c(bad, paste0("extra_output:", kv[1L]))
    }
    if (length(bad) && Sys.getenv("KN_SUPERSEDE") == "1") {
      tag <- format(Sys.time(), "%Y%m%dT%H%M%S"); for (f in c(out, rec)) file.rename(f, paste0(f, ".superseded.", tag))
      message("superseded an existing result (", length(bad), " item(s) differ, e.g. ", paste(utils::head(bad, 3L), collapse = ", "), ")")
      info <- rbind(info, kn_run2_info(superseded = paste(bad, collapse = ",")))
      kn_run2_write_tsv(info, st); return("run")
    }
    if (length(bad)) stop("an existing result does not match the current task (", length(bad), " item(s) differ: ",
                          paste(utils::head(bad, 6L), collapse = ", "), "). Not kept silently; look at the cause.", call. = FALSE)
    return("exists")
  }
  tag <- if (nzchar(Sys.getenv("SLURM_JOB_ID"))) Sys.getenv("SLURM_JOB_ID") else format(Sys.time(), "%Y%m%dT%H%M%S")
  moved <- character(0)
  for (f in c(out, rec, st)) if (file.exists(f)) {
    to <- paste0(f, ".died.", tag); k <- 1L
    while (file.exists(to)) { to <- paste0(f, ".died.", tag, ".", k); k <- k + 1L }
    if (!file.rename(f, to)) stop("could not move aside ", f, call. = FALSE)
    moved <- c(moved, basename(to))
  }
  if (length(moved)) message("moved aside an earlier attempt: ", paste(moved, collapse = ", "))
  info <- rbind(info, kn_run2_info(moved_aside = paste(moved, collapse = ",")))
  kn_run2_write_tsv(info, st)
  "run"
}

kn_run2_complete <- function(out, final_items) {
  st <- paste0(out, ".run.tsv.started")
  x <- kn_run2_read_record(st)
  x <- rbind(x, final_items, kn_run2_info(finished = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")))
  kn_run2_write_tsv(x, st)
  if (!file.rename(st, paste0(out, ".run.tsv"))) stop("could not complete the run record of ", out, call. = FALSE)
  invisible(TRUE)
}

# State of a row from its files only (no sacct): "ok" / "error" (completed, with the recorded status), "started" (an
# attempt without completion), "absent". Result present without record counts as "started".
kn_run2_row_state <- function(out) {
  kn_run2_assert_guard()
  rec <- paste0(out, ".run.tsv")
  if (file.exists(out) && file.exists(rec)) {
    s <- kn_run2_record_value(kn_run2_read_record(rec), "status")
    return(if (is.na(s)) "started" else s)
  }
  if (file.exists(paste0(out, ".run.tsv.started")) || file.exists(out) || file.exists(rec)) return("started")
  "absent"
}

# Status and message of a completed row (for the error tables of the pilot, E3 F15); NA for a row without a completed record.
kn_run2_row_message <- function(out) {
  kn_run2_assert_guard()
  rec <- paste0(out, ".run.tsv")
  if (!(file.exists(out) && file.exists(rec))) return(NA_character_)
  kn_run2_record_value(kn_run2_read_record(rec), "message")
}

kn_run2_peak_memory_mb <- function() {   # VmHWM on Linux (the peak); on the Mac the current resident size (no peak available)
  if (file.exists("/proc/self/status"))
    return(tryCatch(as.numeric(sub("[^0-9]*([0-9]+).*", "\\1", grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024, error = function(e) NA_real_))
  tryCatch(as.numeric(system2("ps", c("-o", "rss=", "-p", Sys.getpid()), stdout = TRUE)) / 1024, error = function(e) NA_real_, warning = function(w) NA_real_)
}
kn_run2_memory_tier <- function() {
  t <- Sys.getenv("KN_MEM_TIER", "")
  if (nzchar(t)) return(t)
  mb <- suppressWarnings(as.numeric(Sys.getenv("SLURM_MEM_PER_NODE", "")))
  if (is.finite(mb)) return(kn_run2_tier_of_gb(mb / 1024))
  "local"
}

# Where a row's files live: <root>/<kind>s/<method>/<rate_id>/<row_id>.rds (folders named by method and rate, never by an id).
kn_run2_out_file <- function(root, row) file.path(root, paste0(row$kind, "s"), row$method, row$rate_id, paste0(row$row_id, ".rds"))

# ---- 7. Failed rows, tier reruns, the 5% rule ------------------------------------------------------------------------

# sacct records (JobID|State|ReqMem|ExitCode, -P -n -X) -> one row per (array job, index) [C3]. Range records of tasks
# that have not started (<job>_[1-5,7%10]) are expanded; a record that cannot be read stops (never skipped).
kn_run2_read_sacct <- function(lines) {
  lines <- lines[nzchar(lines)]
  if (!length(lines)) return(data.frame(job = character(0), index = integer(0), state = character(0), reqmem = character(0), exit = character(0)))
  p <- strsplit(lines, "|", fixed = TRUE)
  rows <- lapply(p, function(f) {
    f <- c(f, rep("", 4L - length(f)))
    jid <- f[1L]
    if (grepl("^[0-9]+_[0-9]+$", jid)) return(data.frame(job = sub("_.*", "", jid), index = as.integer(sub("^[0-9]+_", "", jid)), state = f[2L], reqmem = f[3L], exit = f[4L], stringsAsFactors = FALSE))
    m <- regmatches(jid, regexec("^([0-9]+)_\\[([0-9,%-]+)\\]$", jid))[[1L]]
    if (length(m) == 3L) {
      idx <- kn_run2_expand(sub("%.*", "", m[3L]))
      return(data.frame(job = m[2L], index = idx, state = f[2L], reqmem = f[3L], exit = f[4L], stringsAsFactors = FALSE))
    }
    if (grepl("^[0-9]+_\\[", jid)) stop("cannot read the task range '", jid, "' in the sacct output (use SLURM_BITSTR_LEN=0)", call. = FALSE)
    NULL
  })
  do.call(rbind, rows)
}

# Classifies the rows of one table (or of a list of task numbers).
#   rows:  task-table rows (task, row_id, kind, ...)
#   state: kn_run2_row_state() per row ("ok", "error", "started", "absent")
#   sacct: kn_run2_read_sacct() output; jobs: data.frame(job, offset, order) of the arrays that ran these rows
#   input_missing: logical per row (a forecast whose fit record does not exist); NULL = none
# Returns one row per task: class, final (TRUE when it counts as failed for the 5% rule), tier of the last attempt,
# next tier (OOM below the top) and the last Slurm state.
#   ok / error           completed; "error" is a recorded method outcome (never counted)
#   active               the last state is running, pending or requeued (NODE_FAIL is requeued by Slurm): left alone
#   oom                  out of memory below the top tier: rerun alone at next_tier (not yet a failure)
#   failed_oom_top       out of memory at 1000G: final
#   failed_timeout       TIMEOUT (12:00:00 is the limit): final
#   failed_crash         FAILED, not OOM: final
#   failed_missing_file  COMPLETED in Slurm but no completed result: final
#   input_missing        a forecast whose fit is missing (counted in the fit's array, not here)
#   guard_refusal        the task stopped on a guard refusal (exit 5): final, and a stop rule of PLAN 13 by itself
#   cancelled            CANCELLED: listed for a rerun at the same tier, not counted
#   not_submitted        no Slurm record and no file
kn_run2_classify <- function(rows, state, sacct, jobs, input_missing = NULL) {
  n <- nrow(rows)
  out <- data.frame(task = rows$task, row_id = rows$row_id, kind = rows$kind, file_state = state,
                    last_job = NA_character_, last_state = NA_character_, tier = NA_character_, class = NA_character_,
                    final = FALSE, next_tier = NA_character_, stringsAsFactors = FALSE)
  if (nrow(sacct) && nrow(jobs)) {
    j <- merge(sacct, jobs, by = "job")
    j$task <- j$index + j$offset
    j <- j[order(j$order, j$job), , drop = FALSE]
    last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
    m <- match(out$task, last$task)
    out$last_job <- last$job[m]; out$last_state <- last$state[m]; out$tier <- kn_run2_reqmem_tier(ifelse(is.na(last$reqmem[m]), "", last$reqmem[m]))
    exit <- last$exit[m]
  } else exit <- rep(NA_character_, n)
  ls <- ifelse(is.na(out$last_state), "", out$last_state)
  for (i in seq_len(n)) {
    if (state[i] %in% c("ok", "error")) { out$class[i] <- state[i]; next }
    s <- ls[i]
    if (grepl(KR2$busy_states, s)) { out$class[i] <- "active"; next }
    if (!is.null(input_missing) && isTRUE(input_missing[i])) { out$class[i] <- "input_missing"; next }
    if (grepl("^OUT_OF_ME", s)) {
      t <- out$tier[i]
      if (is.na(t)) stop("task ", out$task[i], ": out of memory but its memory request cannot be read", call. = FALSE)
      nt <- kn_run2_next_tier(t, rows$kind[i])
      if (is.na(nt)) { out$class[i] <- "failed_oom_top"; out$final[i] <- TRUE } else { out$class[i] <- "oom"; out$next_tier[i] <- nt }
      next
    }
    if (grepl("^TIMEOUT", s)) { out$class[i] <- "failed_timeout"; out$final[i] <- TRUE; next }
    if (grepl("^FAILED", s)) {
      ec <- if (is.na(exit[i])) NA_integer_ else suppressWarnings(as.integer(sub(":.*", "", exit[i])))
      if (identical(ec, KR2$exit_input_missing)) { out$class[i] <- "input_missing"; next }
      if (identical(ec, KR2$exit_guard)) { out$class[i] <- "guard_refusal"; out$final[i] <- TRUE; next }
      if (identical(ec, KR2$exit_memory)) {      # R ran out of memory: the same ladder as a Slurm OUT_OF_MEMORY
        t <- out$tier[i]
        if (is.na(t)) stop("task ", out$task[i], ": out of memory but its memory request cannot be read", call. = FALSE)
        nt <- kn_run2_next_tier(t, rows$kind[i])
        if (is.na(nt)) { out$class[i] <- "failed_oom_top"; out$final[i] <- TRUE } else { out$class[i] <- "oom"; out$next_tier[i] <- nt }
        next
      }
      out$class[i] <- "failed_crash"; out$final[i] <- TRUE; next
    }
    if (grepl("^COMPLETED", s)) { out$class[i] <- "failed_missing_file"; out$final[i] <- TRUE; next }
    if (grepl("^CANCELLED", s)) { out$class[i] <- "cancelled"; next }
    out$class[i] <- if (state[i] == "started") "failed_missing_file" else "not_submitted"
    out$final[i] <- state[i] == "started"
  }
  out
}

# The 5% stop rule (PLAN 12, 13; DESIGN 16.3), counted per fit (per row) and judged PER SUBMITTED GROUP (E3 F2): `group`
# is one label per row (kind|method|arm|rate_id, the groups R/kn_run2_resources.R cuts and hpc/run2_submit.sh submits as
# arrays). In each group: final failures over the rows that were submitted (rows never submitted are not in the
# denominator). The rule stops when any group is above 5% or any row stopped on a guard refusal. A recorded error is
# an outcome and does not count; an OOM below the top tier is not yet a failure (shown as pending).
# Returns one row per group and, first, a row "all" (the pooled count, shown; `stop` of "all" = any group stops).
kn_run2_stop_rule <- function(cls, share = KR2$stop_share, group = NULL) {
  one <- function(z, g) {
    sub <- z[z$class != "not_submitted", , drop = FALSE]
    n <- nrow(sub); nf <- sum(sub$final); pend <- sum(sub$class == "oom")
    data.frame(group = g, n_rows = nrow(z), n_planned = n, n_ok = sum(z$class == "ok"), n_error_recorded = sum(z$class == "error"),
               n_active = sum(z$class == "active"), n_oom_pending = pend, n_failed_final = nf,
               n_input_missing = sum(z$class == "input_missing"), n_cancelled = sum(z$class == "cancelled"),
               n_not_submitted = sum(z$class == "not_submitted"), n_guard_refusal = sum(z$class == "guard_refusal"),
               share_failed = if (n) nf / n else NA_real_, share_if_pending_fail = if (n) (nf + pend) / n else NA_real_,
               stop = (n > 0 && nf / n > share) || any(z$class == "guard_refusal"), stringsAsFactors = FALSE)
  }
  if (is.null(group)) group <- rep("all rows", nrow(cls))
  stopifnot(length(group) == nrow(cls))
  per <- do.call(rbind, lapply(sort(unique(group)), function(g) one(cls[group == g, , drop = FALSE], g)))
  all <- one(cls, "all"); all$stop <- any(per$stop)
  out <- rbind(all, per); rownames(out) <- NULL
  out
}
# The group label of task rows: kind|method|arm|rate_id (one submitted array group).
kn_run2_group_of <- function(rows) paste(rows$kind, rows$method, rows$arm, rows$rate_id, sep = "|")

# Rerun lists: OOM rows alone at their next tier (one list per tier), and the cancelled rows at their own tier.
kn_run2_rerun_lists <- function(cls) {
  o <- cls[cls$class == "oom", , drop = FALSE]
  a <- if (nrow(o)) do.call(rbind, lapply(split(o, o$next_tier), function(z) data.frame(reason = "oom", tier = z$next_tier[1L], n = nrow(z), tasks = kn_run2_compress(z$task), stringsAsFactors = FALSE))) else NULL
  cc <- cls[cls$class == "cancelled", , drop = FALSE]
  b <- if (nrow(cc)) do.call(rbind, lapply(split(cc, ifelse(is.na(cc$tier), "unknown", cc$tier)), function(z) data.frame(reason = "cancelled", tier = z$tier[1L], n = nrow(z), tasks = kn_run2_compress(z$task), stringsAsFactors = FALSE))) else NULL
  r <- rbind(a, b)
  if (is.null(r)) data.frame(reason = character(0), tier = character(0), n = integer(0), tasks = character(0)) else r
}

# ---- 8. Resources from pilot run records -------------------------------------------------------------------------------
# rec: one row per completed pilot row with the group keys, seconds, peak_memory_mb, status. full: the whole task table.
# Per group: the starting tier = the smallest tier holding 2 x the largest peak [C2] (at least 4G); the time limit =
# 12:00:00 (stage-1 rule 4.1: a limit costs nothing, a task killed early is lost) unless policy "scaled" (3 x the longest,
# rounded up to the hour, at most 12 h); the CPU-hours of the group's rows in the full table = rows x mean seconds.
# A group of the full table without a pilot row gets verdict "no_pilot" (nothing is estimated without a timing).
kn_run2_resources <- function(rec, full, by = c("kind", "method", "arm", "rate_id"), policy = c("max", "scaled")) {
  policy <- match.arg(policy)
  key <- function(x) do.call(paste, c(x[by], sep = "|"))
  fk <- key(full); rk <- if (nrow(rec)) key(rec) else character(0)
  groups <- unique(fk)
  out <- lapply(groups, function(g) {
    r <- rec[rk == g, , drop = FALSE]
    tasks <- full$task[fk == g]
    base <- full[match(g, fk), by, drop = FALSE]
    if (!nrow(r)) return(cbind(base, data.frame(group = g, n_rows = length(tasks), tasks = kn_run2_compress(tasks), n_pilot = 0L, n_pilot_error = NA_integer_,
                                                 max_peak_mb = NA_real_, median_s = NA_real_, mean_s = NA_real_, max_s = NA_real_, mem = NA_character_,
                                                 time = NA_character_, cpu_hours = NA_real_, verdict = "no_pilot", stringsAsFactors = FALSE)))
    pk <- suppressWarnings(max(r$peak_memory_mb, na.rm = TRUE)); s <- r$seconds
    mem <- kn_run2_tier_of_gb(max(4, 2 * pk / 1024))
    need <- 3 * max(s, na.rm = TRUE)
    tm <- if (policy == "max") KR2$time_max else kn_run2_hms(min(43200, max(3600, ceiling(need / 3600) * 3600)))
    verdict <- if (need > 43200) "over_12h" else "ok"
    cbind(base, data.frame(group = g, n_rows = length(tasks), tasks = kn_run2_compress(tasks), n_pilot = nrow(r), n_pilot_error = sum(r$status == "error"),
                           max_peak_mb = pk, median_s = stats::median(s, na.rm = TRUE), mean_s = mean(s, na.rm = TRUE), max_s = max(s, na.rm = TRUE),
                           mem = mem, time = tm, cpu_hours = length(tasks) * mean(s, na.rm = TRUE) / 3600, verdict = verdict, stringsAsFactors = FALSE))
  })
  do.call(rbind, out)
}

# ---- 8b. Code hashes ------------------------------------------------------------------------------------------------
# runner: the files of the runner and the guards; method: the plug-in's code files and the plug-in file itself;
# library: the plug-in's library_hash() or, by default, sha256 of DESCRIPTION and R/<pkg>.rdb of each of its packages.
# combined = sha256 of the three. Code files are not data: they are hashed directly.
kn_run2_runner_files <- function(study) file.path(study, "R", c("kn_run2_lib.R", "kn_run2_task.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
kn_run2_code_hashes <- function(plugin, plugins_file, study) {
  h <- function(files) {
    files <- unique(files)
    if (!all(file.exists(files))) stop("code file(s) missing: ", paste(files[!file.exists(files)], collapse = ", "), call. = FALSE)
    kn_run2_sha_text(vapply(files, function(f) digest::digest(file = f, algo = "sha256"), ""))
  }
  runner <- h(kn_run2_runner_files(study))
  method <- h(c(kn_run2_abs(plugins_file, study), kn_run2_abs(plugin$code_files, study)))
  lib <- if (is.function(plugin$library_hash)) as.character(plugin$library_hash()) else {
    if (!length(plugin$packages)) "none" else kn_run2_sha_text(unlist(lapply(plugin$packages, function(p) {
      d <- system.file("DESCRIPTION", package = p)
      if (!nzchar(d)) stop("package not installed: ", p, call. = FALSE)
      f <- c(d, system.file("R", paste0(p, ".rdb"), package = p)); f <- f[nzchar(f)]
      paste0(p, ":", vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""))
    })))
  }
  list(runner = runner, method = method, library = lib, combined = kn_run2_sha_text(c(runner, method, lib)))
}

# ---- 9. Guard helpers --------------------------------------------------------------------------------------------------
# Every reader above calls kn_run2_assert_guard() first. kn_run2_guard_setup() is the last setup step of a runner
# (rule 1): it starts the split guard on the task table and returns its development rows.

kn_run2_assert_guard <- function() {
  if (!exists("kn_split_guard_active", mode = "function") || !isTRUE(kn_split_guard_active()))
    stop("kn_run2: the split guard is not active (source R/kn_split_guard.R and call kn_split_guard_start() last in the setup)", call. = FALSE)
  invisible(TRUE)
}
kn_run2_guard_setup <- function(table_file) {
  tab <- kn_split_guard_start(table_file)
  kn_run2_assert_guard()
  tab
}
# sha256 of a file, after the split guard has checked its path (digest(file =) is a compiled reader the guard does not see).
kn_run2_sha256 <- function(path) {
  kn_run2_assert_guard()
  kn_assert_dev_path(path)
  digest::digest(file = path, algo = "sha256")
}
