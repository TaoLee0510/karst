# Ver2 of R/kn_ua_lib.R (sha256 2d4c84796e3f8e2dbd6d55d05a700faee4a1c0e48a24549acd7838211e2700f4): bg-G bases expected 11 (was 9); deciding and information rows in the counts; new ua_inventory_bases.tsv (kua_bases_table); background rule copied from R/kn_l2d_cpl_lib.R (sha256 2b605456c5e880f21f211f250ba8f2149b74ccb94608a02614972b48554690e4).
# kn_ua_lib.R -- line UA, steps 0.2 and 0.3 (brief UA_0.2): shared constants, guarded readers, identity of records, and the pure functions of the inventory and of the split. A new file.
# Sourcing runs nothing. The guarded readers need, sourced by the caller: R/kn_boot_guard.R (first), library(digest), R/kn_split_guard.R, R/kn_run2_lib.R; kua_guard() is the LAST setup step.
# No score is read out, computed or printed: of a unit record only identity, status and start-share columns are taken by name.
# MARKED COPIES (each function says `copied from`). Originals:
#   R/kn_l2d_gap_io.R                 sha256 b7bd9b5a5781f545f6daa86ed3ddfbf1031f8c1fa88f4881558454d6c999ffa2
#   R/kn_l2d_gap_tables.R             sha256 1728338cccd2cacc57d05c0b24b2d51f8bffe773dae2c1bcdf79f1249a1543ac
#   R/kn_l2d_gap_lib.R                sha256 64ba3dd3a9ebc86272eaaca6c19b0c89acb5e495998e48de390d62d65bdb9b43
#   R/kn_l2d_a4_units_lib_Ver2.R      sha256 00ae54eaead747564153e9cc62a3d58221acd25f467db861d928d85047937b62
# None of them is sourced.

KUA <- list(
  version = "UA s0 Ver2",
  label = "ua_s0_20261225",
  # copied from KL2G$src (R/kn_l2d_gap_lib.R): where the stored records lie, relative to the study folder; read only
  src = list(
    run2 = "results/run2", own_data = "results",
    s4 = "results_hpc/l2d/l2d_s4_20261219", stagec = "results_hpc/l2d/l2d_cpl_20261220",
    a4own = "results_hpc/l2d/l2d_a4own_20261223", a4cpl = "results_hpc/l2d/l2d_a4cpl_20261223", a4new = "results_hpc/l2d/l2d_a4new_20261224",
    units_tag = "u1"),
  units_table = c(own = "tasks_l2d_a4o_units.tsv", cpl = "tasks_l2d_a4c_units.tsv", new = "tasks_l2d_a4n_units.tsv"),
  units_manifest = c(own = "tasks_l2d_a4o_units_manifest.tsv", cpl = "tasks_l2d_a4c_units_manifest.tsv", new = "tasks_l2d_a4n_units_manifest.tsv"),
  unit_of = c(own = "a4own", cpl = "a4cpl", new = "a4new"),
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  own_groups = c("iso", "chr", "ctx"), own_rates = c("lit1", "lit2", "lit3"),
  groups = c("pool3", "bg-G", "bg-MG", "stageC_old", "twin", "stageC_new"),
  design_re = "^T2-i([1-3])-d([1-3])$",
  interval_days = c(`1` = 11, `2` = 26, `3` = 70),
  alfak_generator = "abm_alfak",
  forms = c("U1", "U2", "U3", "U4a", "U4b"),
  opened_per_cell = 40L,
  split_key = "UA|split|", pilot_key = "UA|pilot|",
  inventory_files = c("ua_inventory_cells.tsv", "ua_inventory_counts.tsv", "ua_missing_rows.tsv", "ua_level_ratio.tsv", "ua_fit_objects.tsv",
                      "ua_inventory_datasets.tsv", "ua_inventory_ol1d.tsv", "ua_inventory_bases.tsv", "ua_inventory_manifest.tsv"),
  split_files = c("ua_split_bases.tsv", "ua_pilot_360.tsv", "ua_cross_pilot.tsv", "ua_cross_heldout.tsv", "ua_tables_manifest.tsv")
)

# The totals the plan counts on (brief, table of part 1). `item` names are those of kua_found().
KUA_EXPECTED <- c(own_all = 2828, pool3 = 1502, own_r1 = 1080, own_no_event = 606, stageC_old = 1800, twin = 180, stageC_new = 900,
                  main_sets = 4202, no_fitted_map = 693, map_no_start_cell = 179, k0_forecast_any_day = 3308,
                  bases_pool3 = 23, bases_pool3_lit1 = 8, bases_pool3_lit2 = 7, bases_pool3_lit3 = 8, bases_stageC_old = 15, bases_stageC_old_alfak = 5,
                  bases_stageC_new = 10, bases_bg_G = 11, bases_bg_MG = 12, series_datasets = 0)
# Information rows of the counts: bases with a K0 forecast on at least one day, true-rate arm. They never decide the exit code. NA: no expected value.
KUA_INFO <- c(info_bases_pool3_k0_day = NA, info_bases_bg_G_k0_day = 9, info_bases_bg_MG_k0_day = NA, info_bases_stageC_old_k0_day = NA, info_bases_stageC_new_k0_day = NA)
KUA_INFO_GROUPS <- c("pool3", "bg-G", "bg-MG", "stageC_old", "stageC_new")
# Base strata of the split: pilot and held-out numbers (brief, part 2).
KUA_STRATA <- data.frame(
  group = c("pool3", "pool3", "pool3", "stageC_old", "stageC_old", "bg-G", "bg-MG", "stageC_new"),
  stratum = c("lit1", "lit2", "lit3", "alfak", "other", "all", "all", "all"),
  n_pilot = c(3L, 2L, 3L, 2L, 4L, 6L, 6L, 0L),
  n_heldout = c(5L, 5L, 5L, 3L, 6L, 3L, 6L, NA), stringsAsFactors = FALSE)
KUA_SLOTS <- c(pool3 = 15L, stageC_old = 30L, `bg-G` = 5L, `bg-MG` = 5L)

kua_defect <- function(msg) stop(structure(class = c("kua_defect", "error", "condition"), list(message = msg, call = NULL)))
kua_exit_code <- function(e) if (inherits(e, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) 5L else 1L
kua_sha_text <- function(x) vapply(x, function(z) digest::digest(enc2utf8(z), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)

# ---- guard and guarded readers ----------------------------------------------------------------------------------------------------

# copied from kl2g_guard (R/kn_l2d_gap_io.R)
kua_guard <- function(study) {
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()
  if (!isTRUE(kn_split_guard_active())) kua_defect("the split guard is not active after the setup")
  invisible(TRUE)
}
kua_abs <- function(p, study) if (grepl("^/", p)) p else file.path(study, p)

# copied from kl2g_read_table (R/kn_l2d_gap_io.R): a table with a `split` column: the development rows only, text, numbers converted
kua_read_table <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- kn_dev_rows(x)
  for (cn in intersect(c("task", "n_tp"), names(x))) x[[cn]] <- as.integer(x[[cn]])
  for (cn in intersect(c("beta_own", "cutoff_day"), names(x))) x[[cn]] <- as.numeric(x[[cn]])
  x
}
# copied from kl2g_read_plain (R/kn_l2d_gap_io.R): a table without a `split` column
kua_read_plain <- function(f) {
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) kua_defect(sprintf("%s has a `split` column: it must be read through the guard", basename(f)))
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}
kua_read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }

# copied from unit_rows (R/kn_l2d_gap_tables.R); changed: all rows are kept (no main-set cut). `which`: own, cpl or new.
kua_unit_rows <- function(which, study) {
  lab <- KUA$src[[KUA$unit_of[[which]]]]
  tabs <- file.path(study, lab, "tables")
  tf <- file.path(tabs, KUA$units_table[[which]]); mf <- file.path(tabs, KUA$units_manifest[[which]])
  m <- kua_read_plain(mf)
  k <- which(m$role == "output" & basename(m$file) == basename(tf))
  if (length(k) != 1L || !identical(kn_run2_sha256(tf), m$sha256[k])) kua_defect(paste("the units table differs from its manifest:", tf))
  u <- kua_read_table(tf)
  if (which == "own") { u$level <- rep(NA_character_, nrow(u)); u$event <- ifelse(u$group %in% KUA$own_groups, "yes", "no"); u$seeds <- rep("old", nrow(u)); u$twin <- rep("no", nrow(u)) }
  u$which <- rep(which, nrow(u)); u$unit_label <- rep(lab, nrow(u)); u$table_sha <- rep(m$sha256[k], nrow(u))
  keep <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "beta_own",
            "group", "level", "event", "seeds", "twin", "arms", "row_id", "which", "unit_label", "table_sha")
  u[, keep]
}

# The data group of a row (the brief's groups; r1 own rows are `own_r1`, never drawn).
kua_data_group <- function(u) {
  own <- u$which == "own"
  ifelse(own & !(u$rate_id %in% KUA$own_rates), "own_r1",
    ifelse(own & u$group %in% KUA$own_groups, "pool3",
      ifelse(own & u$group %in% c("bg-G", "bg-MG"), u$group,
        ifelse(!own & u$twin == "yes", "twin",
          ifelse(!own & u$level %in% KUA$levels, ifelse(u$which == "new", "stageC_new", "stageC_old"), "other")))))
}
kua_main_set <- function(g) g %in% c("pool3", "stageC_old", "stageC_new")

# ---- identity of a stored record (copied from ka4u_places, ka4u_fc_id, ka4u_fit_of, R/kn_l2d_a4_units_lib_Ver2.R) ------------------

kua_arm_key <- function(arm, rate_id, method) if (arm == "both") "both" else kn_run2_arm_key(arm, rate_id, method)
kua_place <- function(member, arm, rate_id, slot_replacement = FALSE) {
  if (member == "K0") return(list(method = "karst", variant = if (slot_replacement) "F-L2d-U0" else "none", arm = kua_arm_key(arm, rate_id, "karst")))
  if (member == "N") return(list(method = "ref_neutral", variant = "none", arm = kua_arm_key(arm, rate_id, "ref_neutral")))
  if (member == "T") return(list(method = "ref_true_landscape", variant = "none", arm = "both"))
  kua_defect(paste("unknown member", member))
}
kua_fc_id <- function(d, p) kn_run2_fc_id(d, p$method, p$arm, p$variant)

# The root folder (relative to the study) of a stored forecast record. `which`: own, cpl (old), new.
kua_fc_root <- function(which, member, arm, replacement) {
  s <- KUA$src
  if (which == "own") return(if (member == "K0" && replacement) s$s4 else s$run2)
  if (which == "new") return(s$a4new)
  if (member == "T") return(s$stagec)
  if (member == "N") return(s$a4cpl)
  if (arm == "oracle") s$stagec else s$a4cpl
}
# The default KARST fit of a data set and arm: list(root, id). Own: package E's fit; coupled: the fit L2d-U0.
kua_default_fit <- function(which, d, arm, rate_id) {
  s <- KUA$src
  root <- if (which == "own") s$run2 else if (which == "new") s$a4new else if (arm == "oracle") s$stagec else s$a4cpl
  variant <- if (which == "own") "default" else "L2d-U0"
  list(root = root, id = kn_run2_fit_id(d, "karst", kua_arm_key(arm, rate_id, "karst"), variant), form = if (which == "own") "default" else "U0")
}
# Sources of the decoupled forms by `which`.
kua_form_roots <- function(which) switch(which, own = c(KUA$src$s4, KUA$src$a4own), cpl = c(KUA$src$stagec, KUA$src$a4cpl), new = KUA$src$a4new)
kua_truth_root <- function(which) switch(which, own = KUA$src$run2, cpl = KUA$src$stagec, new = KUA$src$a4new)
kua_data_root <- function(which) switch(which, own = KUA$src$own_data, cpl = KUA$src$stagec, new = KUA$src$a4new)
kua_truth_files <- function(study, which, rate_id, d) {
  dir <- file.path(study, kua_truth_root(which), "truths", "truth", rate_id)
  c(truth = file.path(dir, paste0(d, "__truth.rds")), nodes = file.path(dir, paste0(d, "__nodes.tsv")))
}
# copied from kl2g_parent (R/kn_l2d_gap_lib.R)
kua_parent <- function(counts) if (is.null(counts)) NULL else { x <- counts[, ncol(counts)]; x[x > 0] }
# The level ratio of one data set: cell-weighted mean of the map over the parent's cells that are on it, divided by f0. NA when it cannot be made.
kua_level_ratio <- function(map, parent, f0) {
  if (is.null(map) || is.null(parent) || !is.numeric(f0) || length(f0) != 1L || !is.finite(f0) || f0 <= 0) return(NA_real_)
  on <- parent[names(parent) %in% map$k]
  if (!length(on) || !(sum(on) > 0)) return(NA_real_)
  (sum(on * map$mean[match(names(on), map$k)]) / sum(on)) / f0
}

# The unit record of one data set, only identity, status and start-share columns: list(sha, inputs, arms = list(<arm> = members data frame)). Scores are dropped at once.
# Path and check: stored_facts of R/kn_l2d_gap_tables.R (copied and changed).
kua_unit_record <- function(study, row) {
  kn_run2_assert_guard()
  f <- file.path(study, row$unit_label, paste0("a4_units_", KUA$src$units_tag), row$rate_id, paste0(row$row_id, ".rds")); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) return(list(problem = "unit record missing"))
  run <- kn_run2_read_record(rf)
  sha <- kn_run2_sha256(f)
  if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(sha, kn_run2_record_value(run, "result_sha256"))) return(list(problem = "unit record not completed or changed"))
  r <- readRDS(f)
  if (!identical(as.character(r$dataset_id), as.character(row$dataset_id))) kua_defect("a stored unit record holds another data set")
  keep <- c("member", "source_member", "horizon", "status", "start_share")
  arms <- lapply(r$records, function(z) z$members[z$members$member %in% c("K0", "N", "T"), keep, drop = FALSE])
  names(arms) <- vapply(r$records, function(z) as.character(z$arm), "")
  list(problem = "", sha = sha, inputs = r$inputs, arms = arms)
}

# The state of a stored record from its files. `done`: file + completed run record with a status + file sha equal to the recorded one.
kua_record_state <- function(f, unit_sha = NA_character_) {
  kn_run2_assert_guard()
  out <- function(reason, sha = NA_character_) list(done = !nzchar(reason), reason = reason, sha = sha, file = f)
  if (!file.exists(f)) return(out("no file"))
  rf <- paste0(f, ".run.tsv")
  if (!file.exists(rf)) return(out("no completed run record"))
  run <- kn_run2_read_record(rf)
  if (is.na(kn_run2_record_value(run, "status"))) return(out("run record has no status"))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) return(out("file differs from its run record", sha))
  if (!is.na(unit_sha) && !identical(sha, unit_sha)) return(out("file differs from the sha256 in the unit record", sha))
  c(out("", sha), list(status = kn_run2_record_value(run, "status")))
}

# ---- inventory tables (pure) ------------------------------------------------------------------------------------------------------
# `d`: one row per data set (the columns of ua_inventory_datasets.tsv).

kua_found <- function(d) {
  own <- d$which == "own"; main <- kua_main_set(d$ua_group)
  nb <- function(k) length(unique(d$base_seed[k]))
  alfak_base <- unique(d$base_seed[d$ua_group == "stageC_old" & d$generator == KUA$alfak_generator])
  cls <- d$class_true
  c(own_all = sum(own), pool3 = sum(d$ua_group == "pool3"), own_r1 = sum(d$ua_group == "own_r1"), own_no_event = sum(own & d$event == "no"),
    stageC_old = sum(d$ua_group == "stageC_old"), twin = sum(d$ua_group == "twin"), stageC_new = sum(d$ua_group == "stageC_new"),
    main_sets = sum(main), no_fitted_map = sum(main & cls %in% "i"), map_no_start_cell = sum(main & cls %in% "ii"), k0_forecast_any_day = sum(main & d$oracle_K0_unit_day %in% TRUE),
    bases_pool3 = nb(d$ua_group == "pool3"), bases_pool3_lit1 = nb(d$ua_group == "pool3" & d$rate_id == "lit1"), bases_pool3_lit2 = nb(d$ua_group == "pool3" & d$rate_id == "lit2"),
    bases_pool3_lit3 = nb(d$ua_group == "pool3" & d$rate_id == "lit3"), bases_stageC_old = nb(d$ua_group == "stageC_old"), bases_stageC_old_alfak = length(alfak_base),
    bases_stageC_new = nb(d$ua_group == "stageC_new"),
    bases_bg_G = nb(d$ua_group == "bg-G"), bases_bg_MG = nb(d$ua_group == "bg-MG"),
    series_datasets = sum(!grepl(KUA$design_re, d$design_id) | d$n_tp %in% NA | d$n_tp != 2L))
}
kua_counts_table <- function(d, expected = KUA_EXPECTED) {
  f <- kua_found(d)
  if (!setequal(names(f), names(expected))) kua_defect("the items of the counts are not the expected ones")
  dec <- data.frame(item = names(expected), expected = as.integer(expected), found = as.integer(f[names(expected)]),
                    equal = ifelse(as.integer(f[names(expected)]) == as.integer(expected), "yes", "no"), decides = "yes", stringsAsFactors = FALSE)
  got <- vapply(KUA_INFO_GROUPS, function(g) length(unique(d$base_seed[d$ua_group == g & d$oracle_K0_unit_day %in% TRUE])), 0L, USE.NAMES = FALSE)
  want <- as.integer(KUA_INFO)
  rbind(dec, data.frame(item = names(KUA_INFO), expected = want, found = got, equal = ifelse(is.na(want), "-", ifelse(got == want, "yes", "no")), decides = "no", stringsAsFactors = FALSE))
}
# Only the deciding rows count.
kua_counts_ok <- function(t, expected = KUA_EXPECTED) {
  if (!is.data.frame(t) || !("decides" %in% names(t))) return(FALSE)
  x <- t[t$decides %in% "yes", , drop = FALSE]
  setequal(x$item, names(expected)) && !anyDuplicated(x$item) && all(x$equal == "yes")
}

# copied from l2d_background (R/kn_l2d_cpl_lib.R): the background of an own landscape, "G" or "MG", from the condition id; NA for coupled landscapes
kua_background <- function(condition_id) {
  c <- as.character(condition_id); out <- rep(NA_character_, length(c))
  out[grepl("^MD-G0p8-(chr|ctx|iso)-(x1p3|x2)$", c) | c == "G-w0p8"] <- "G"
  out[grepl("^MD-J3P4g-(chr|ctx|iso)-(x1p3|x2)$", c) | c == "MG-J3-P4-g"] <- "MG"
  out
}
# One row per base seed and data group: what the split will be decided on. `n_data_groups_of_base_seed`: in how many of the five data groups this base seed has rows.
kua_bases_table <- function(d) {
  groups <- KUA_INFO_GROUPS
  d <- d[d$ua_group %in% groups, , drop = FALSE]
  e <- kua_eligible(d)
  join <- function(x) { x <- sort(unique(x[!is.na(x)]), method = "radix"); if (length(x)) paste(x, collapse = ";") else NA_character_ }
  seeds <- as.character(d$base_seed)
  key <- paste(seeds, match(d$ua_group, groups), sep = "\r")
  rows <- lapply(sort(unique(key), method = "radix"), function(k) {
    s <- d[key == k, , drop = FALSE]
    el <- e[e$dataset_id %in% s$dataset_id, , drop = FALSE]
    base <- as.character(s$base_seed[1L]); g <- s$ua_group[1L]
    own <- !(g %in% c("stageC_old", "stageC_new"))
    data.frame(base_seed = base, ua_group = g, background = if (own) join(kua_background(s$condition_id)) else NA_character_, rate = join(s$rate_id), simulators = join(s$generator),
               landscape_groups = join(s$group), n_landscape_groups = length(unique(s$group)), planned_datasets = nrow(s), eligible_datasets = nrow(el),
               eligible_i1 = sum(el$a == 1L), eligible_i2 = sum(el$a == 2L), eligible_i3 = sum(el$a == 3L),
               n_data_groups_of_base_seed = length(unique(d$ua_group[seeds == base])), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out
}

kua_cells <- function(d) {
  keys <- c("ua_group", "group", "base_seed", "rate_id", "level", "event", "generator", "design_id")
  z <- d; for (k in keys) z[[k]] <- ifelse(is.na(z[[k]]), "-", as.character(z[[k]]))
  id <- do.call(paste, c(z[keys], sep = "\r"))
  u <- sort(unique(id), method = "radix")
  rows <- lapply(u, function(key) {
    s <- z[id == key, , drop = FALSE]
    r <- s[1L, keys, drop = FALSE]; r$datasets <- nrow(s)
    r$with_truth_and_nodes <- sum(s$has_truth %in% TRUE & s$has_nodes %in% TRUE)
    for (a in c("oracle", "default")) {
      for (m in c("K0", "N", "T")) r[[paste0(a, "_", m, "_completed")]] <- sum(s[[paste0(a, "_", m, "_done")]] %in% TRUE)
      r[[paste0(a, "_K0_forecast_any_day")]] <- sum(s[[paste0(a, "_K0_day")]] %in% TRUE)
      for (m in c("K0", "N", "T")) r[[paste0(a, "_", m, "_five_runs")]] <- sum(s[[paste0(a, "_", m, "_runs")]] %in% 5L)
      v <- s[[paste0(a, "_K0_start_share")]]; v <- v[is.finite(v)]
      r[[paste0(a, "_K0_start_share_min")]] <- if (length(v)) min(v) else NA_real_
      r[[paste0(a, "_K0_start_share_median")]] <- if (length(v)) stats::median(v) else NA_real_
      r[[paste0(a, "_K0_start_share_max")]] <- if (length(v)) max(v) else NA_real_
    }
    r
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out
}

kua_level_table <- function(d) {
  s <- d[is.finite(d$level_ratio), , drop = FALSE]
  cols <- c("ua_group", "rate_id", "design_id", "datasets", "bases", "median_over_bases", "min_base", "max_base", "ratio_i1_over_i3_same_depth")
  if (!nrow(s)) return(stats::setNames(data.frame(matrix(character(0), 0L, length(cols))), cols))
  id <- paste(s$ua_group, s$rate_id, s$design_id, sep = "\r")
  rows <- lapply(sort(unique(id), method = "radix"), function(k) {
    z <- s[id == k, , drop = FALSE]
    b <- tapply(z$level_ratio, z$base_seed, stats::median)
    data.frame(ua_group = z$ua_group[1L], rate_id = z$rate_id[1L], design_id = z$design_id[1L], datasets = nrow(z), bases = length(b),
               median_over_bases = stats::median(b), min_base = min(b), max_base = max(b), ratio_i1_over_i3_same_depth = NA_real_, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  for (i in which(grepl("^T2-i1-", out$design_id))) {
    j <- which(out$ua_group == out$ua_group[i] & out$rate_id == out$rate_id[i] & out$design_id == sub("^T2-i1-", "T2-i3-", out$design_id[i]))
    if (length(j) == 1L) out$ratio_i1_over_i3_same_depth[i] <- out$median_over_bases[i] / out$median_over_bases[j]
  }
  out
}

# ---- the split (pure) ------------------------------------------------------------------------------------------------------------

# Rows that the split may see: development, not a twin in a drawn group, no data set twice.
kua_split_input <- function(d) {
  if (!is.data.frame(d) || !("split" %in% names(d))) kua_defect("the data-set table has no `split` column")
  if (!all(d$split %in% "development")) kua_defect("a sealed (not development) row in the data-set table")
  if (anyDuplicated(d$dataset_id)) kua_defect("a data set is in the table twice")
  if (any(d$ua_group %in% c("pool3", "bg-G", "bg-MG", "stageC_old", "stageC_new") & (d$twin %in% "yes" | d$level %in% "hng"))) kua_defect("a twin row in a drawn group")
  d <- kn_dev_rows(d)
  d[order(d$dataset_id, method = "radix"), , drop = FALSE]
}

# Bases with stratum, hash and half. `strata` as KUA_STRATA.
kua_split_bases <- function(d, strata = KUA_STRATA) {
  d <- kua_split_input(d)
  d <- d[d$ua_group %in% strata$group, , drop = FALSE]
  key <- paste(d$ua_group, d$base_seed, sep = "\r")
  rows <- lapply(sort(unique(key), method = "radix"), function(k) {
    s <- d[key == k, , drop = FALSE]
    g <- s$ua_group[1L]
    rates <- sort(unique(s$rate_id), method = "radix")
    stratum <- if (g == "pool3") {
      if (length(rates) != 1L) kua_defect(paste("a pool3 base has more than one rate:", s$base_seed[1L]))
      rates
    } else if (g == "stageC_old") { if (any(s$generator == KUA$alfak_generator)) "alfak" else "other" } else "all"
    lv <- sort(unique(s$level[!is.na(s$level)]), method = "radix")
    data.frame(group = g, stratum = stratum, base_seed = as.character(s$base_seed[1L]), rate_or_level_set = if (length(lv)) paste(lv, collapse = ";") else paste(rates, collapse = ";"),
               simulators = paste(sort(unique(s$generator), method = "radix"), collapse = ";"), stringsAsFactors = FALSE)
  })
  b <- do.call(rbind, rows)
  b$hash <- kua_sha_text(paste0(KUA$split_key, b$group, "|", b$stratum, "|", b$base_seed))
  b$ua_half <- NA_character_
  for (i in seq_len(nrow(strata))) {
    g <- strata$group[i]; st <- strata$stratum[i]
    k <- which(b$group == g & b$stratum == st)
    want <- if (is.na(strata$n_heldout[i])) NA_integer_ else strata$n_pilot[i] + strata$n_heldout[i]
    if (!is.na(want) && length(k) != want) kua_defect(sprintf("stratum %s / %s holds %d bases, not %d", g, st, length(k), want))
    if (g == "stageC_new") { b$ua_half[k] <- "reserved_stack"; next }
    k <- k[order(b$hash[k], method = "radix")]
    b$ua_half[k] <- ifelse(seq_along(k) <= strata$n_pilot[i], "pilot", "heldout")
  }
  if (anyNA(b$ua_half)) kua_defect("a base is in no stratum")
  b <- b[order(match(b$group, unique(strata$group)), match(b$stratum, strata$stratum), b$hash, method = "radix"), , drop = FALSE]
  # a base_seed that is pilot in one group and held out in another: recorded
  pil <- b$base_seed[b$ua_half == "pilot"]; held <- b$base_seed[b$ua_half == "heldout"]
  b$seed_in_both_halves_across_groups <- ifelse(b$base_seed %in% intersect(pil, held), "yes", "no")
  rownames(b) <- NULL
  b
}

kua_design_parts <- function(x) {
  m <- regmatches(x, regexec(KUA$design_re, x))
  data.frame(a = vapply(m, function(z) if (length(z) == 3L) as.integer(z[2L]) else NA_integer_, 1L),
             b = vapply(m, function(z) if (length(z) == 3L) as.integer(z[3L]) else NA_integer_, 1L))
}
# The wanted slots of one pilot base. `p`: the base's place among the pilot bases of its group (0-based).
kua_slots <- function(group, p, sims) {
  if (group == "pool3") {
    g <- expand.grid(j = 0:4, a = 0:2); g <- g[order(g$a, g$j), ]
    idx <- 5L * g$a + g$j
    return(data.frame(interval = g$a + 1L, depth = (p + g$a + g$j + g$j %/% 3L) %% 3L + 1L, lgroup = KUA$own_groups[(p + idx) %% 3L + 1L], level = NA_character_, event = NA_character_,
                      generator = NA_character_, stringsAsFactors = FALSE))
  }
  if (group == "stageC_old") {
    g <- expand.grid(a = 0:2, e = 0:1, l = 0:4); g <- g[order(g$l, g$e, g$a), ]
    two <- length(sims) == 2L
    return(data.frame(interval = g$a + 1L, depth = (p + g$l + g$e + g$a) %% 3L + 1L, lgroup = NA_character_, level = KUA$levels[g$l + 1L], event = c("no", "yes")[g$e + 1L],
                      generator = if (two) sims[(g$l + g$e + g$a + p) %% 2L + 1L] else sims[1L], stringsAsFactors = FALSE))
  }
  iv <- c(1L, 2L, 3L, p %% 3L + 1L, (p + 1L) %% 3L + 1L)
  # the two extra slots take the depth after the one of the first slot of their interval, so that they do not ask for the same cell
  data.frame(interval = iv, depth = c((p + 0:2) %% 3L, (p + iv[4:5]) %% 3L) + 1L, lgroup = NA_character_, level = NA_character_, event = NA_character_, generator = NA_character_, stringsAsFactors = FALSE)
}
# The data sets a pilot may draw: the nine two-time-point designs, rates lit1 to lit3 (coupled: lit2), a completed K0 record at the true rate with a forecast on at least one day.
kua_eligible <- function(d) {
  dp <- kua_design_parts(d$design_id)
  d$a <- dp$a; d$b <- dp$b
  rate_ok <- ifelse(d$ua_group %in% c("stageC_old", "stageC_new"), d$rate_id == "lit2", d$rate_id %in% KUA$own_rates)
  d[!is.na(d$a) & rate_ok & d$oracle_K0_done %in% TRUE & d$oracle_K0_unit_day %in% TRUE, , drop = FALSE]
}

# The candidates of one slot after its fallbacks: list(row index in `s` or NA, fallback text).
kua_fill_slot <- function(s, taken, sl, group, sims) {
  depths <- ((sl$depth - 1L + 0:2) %% 3L) + 1L
  gr <- if (group == "pool3") KUA$own_groups[((match(sl$lgroup, KUA$own_groups) - 1L + 0:2) %% 3L) + 1L] else NA_character_
  gen <- if (group == "stageC_old" && length(sims) == 2L) c(sl$generator, setdiff(sims, sl$generator)) else sl$generator
  for (ig in seq_along(gen)) for (io in seq_along(gr)) for (idp in seq_along(depths)) {
    k <- s$a == sl$interval & s$b == depths[idp] & !(s$dataset_id %in% taken)
    if (!is.na(gr[io])) k <- k & s$group == gr[io]
    if (!is.na(sl$level)) k <- k & s$level == sl$level & s$event == sl$event
    if (!is.na(gen[ig])) k <- k & s$generator == gen[ig]
    if (any(k)) {
      i <- which(k)
      h <- kua_sha_text(paste0(KUA$pilot_key, s$dataset_id[i]))
      fb <- c(if (ig > 1L) "simulator", if (io > 1L) paste0("group+", io - 1L), if (idp > 1L) paste0("depth+", idp - 1L))
      return(list(i = i[order(h, method = "radix")][1L], fallback = if (length(fb)) paste(fb, collapse = ";") else "none"))
    }
  }
  list(i = NA_integer_, fallback = "empty")
}

kua_pilot <- function(d, bases) {
  d <- kua_split_input(d)
  e <- kua_eligible(d)
  taken <- character(0); out <- list(); n <- 0L
  for (g in names(KUA_SLOTS)) {
    pb <- bases[bases$group == g & bases$ua_half == "pilot", , drop = FALSE]
    for (p in seq_len(nrow(pb))) {
      base <- pb$base_seed[p]
      s <- e[e$ua_group == g & as.character(e$base_seed) == base, , drop = FALSE]
      sims <- strsplit(pb$simulators[p], ";", fixed = TRUE)[[1L]]
      sl <- kua_slots(g, p - 1L, sims)
      if (nrow(sl) != KUA_SLOTS[[g]]) kua_defect("wrong number of slots")
      for (j in seq_len(nrow(sl))) {
        r <- kua_fill_slot(s, taken, sl[j, ], g, sims)
        x <- if (is.na(r$i)) NULL else s[r$i, ]
        if (!is.null(x)) taken <- c(taken, x$dataset_id)
        n <- n + 1L
        v <- function(cn) if (is.null(x)) NA else x[[cn]]
        out[[n]] <- data.frame(slot = n, ua_group = g, base_seed = base, slot_in_base = j, wanted_interval = sl$interval[j], wanted_depth = sl$depth[j], wanted_lgroup = sl$lgroup[j],
          wanted_level = sl$level[j], wanted_event = sl$event[j], wanted_generator = sl$generator[j], dataset_id = as.character(v("dataset_id")), population_id = as.character(v("population_id")),
          condition_id = as.character(v("condition_id")), set = as.character(v("set")), rate_id = as.character(v("rate_id")), lgroup = as.character(v("group")), level = as.character(v("level")),
          event = as.character(v("event")), generator = as.character(v("generator")), design_id = as.character(v("design_id")), beta_own = as.numeric(v("beta_own")),
          ua_half = "pilot", fallback = r$fallback, k0_default_has_forecast = if (is.null(x)) NA_character_ else if (x$default_K0_unit_day %in% TRUE) "yes" else "no",
          split = "development", stringsAsFactors = FALSE)
      }
    }
  }
  p <- do.call(rbind, out)
  p <- kn_dev_rows(p)
  got <- p$dataset_id[!is.na(p$dataset_id)]
  if (anyDuplicated(got)) kua_defect("a data set was drawn twice")
  if (nrow(p) != sum(KUA_SLOTS * vapply(names(KUA_SLOTS), function(g) sum(bases$group == g & bases$ua_half == "pilot"), 0L))) kua_defect("the slot count is wrong")
  p
}

# Counts by group x margin, of the frame of the half's bases (two-time-point data sets, rates lit1-3) and, for the pilot, of the drawn sets. `miss`: empty in this half, not empty in the group.
kua_cross <- function(d, bases, half, pilot = NULL) {
  d <- kua_split_input(d)
  dp <- kua_design_parts(d$design_id)
  d <- d[!is.na(dp$a) & d$rate_id %in% KUA$own_rates, , drop = FALSE]
  margins <- c(rate = "rate_id", lgroup = "group", level = "level", event = "event", simulator = "generator", design = "design_id")
  val <- function(x) ifelse(is.na(x), "-", as.character(x))
  out <- list()
  for (g in unique(bases$group)) {
    all_s <- d[d$ua_group == g, , drop = FALSE]
    bs <- bases$base_seed[bases$group == g & bases$ua_half == half]
    if (g == "stageC_new") next
    h <- all_s[as.character(all_s$base_seed) %in% bs, , drop = FALSE]
    pg <- if (is.null(pilot)) NULL else pilot[pilot$ua_group == g & !is.na(pilot$dataset_id), , drop = FALSE]
    pmap <- c(rate = "rate_id", lgroup = "lgroup", level = "level", event = "event", simulator = "generator", design = "design_id")
    for (m in names(margins)) for (v in sort(unique(val(all_s[[margins[[m]]]])), method = "radix")) {
      n_h <- sum(val(h[[margins[[m]]]]) == v)
      out[[length(out) + 1L]] <- data.frame(group = g, margin = m, value = v, datasets_in_group = sum(val(all_s[[margins[[m]]]]) == v), datasets_in_half = n_h,
        drawn = if (is.null(pg)) NA_integer_ else sum(val(pg[[pmap[[m]]]]) == v), miss = if (n_h == 0L) "yes" else "no", stringsAsFactors = FALSE)
    }
  }
  x <- do.call(rbind, out); rownames(x) <- NULL
  x
}
