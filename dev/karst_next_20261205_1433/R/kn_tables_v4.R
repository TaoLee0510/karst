# kn_tables_v4.R -- design/DESIGN.md version 4.1 as functions (package C5b-V4, part 2).
#
# Added to R/kn_tables_lib.R, not written into it: that file is an input of the literature-rate pilot's manifest
# (design/tables/rate_pilot/manifest.tsv), and a change would break the manifest of a finished pilot. Source it after kn_tables_lib.R
# (R/kn_task_common.R does). Pure R plus the digest package; no simulator.
#
#   kt_rate_draw()           the literature level of every base seed (DESIGN 4.2); reproduces design/seed_check/out_v4/rate_draw.tsv
#   kt_populations_v4()      the population task table (DESIGN 1, 4.3, 5): main population at the base seed's level, r1 control on the 23 conditions
#   kt_active_set_v4_*()     the active first-time-point days {30, 60}, written once with its source; a guard for the scripts that wrote the old file
#   kt_dry_prefix()          "dry_" for design/tables/dry, "dry_v4_" for design/tables/dry_v4, "" for the production tables

KT4 <- list(
  lit_ids = paste0("lit", 1:4),
  control_id = "r1",
  active = c(30L, 60L),
  active_step = "rate pilot A_lit; Tao 2026-12-06",     # the label of the active set (DESIGN 8.1)
  active_file = "t0_active_set_v4.tsv"                    # the file design/tables/t0_active_set.tsv stays what the rate pilot's manifest hashed
)

# ---- DESIGN 4.2: the draw of the literature level ----------------------------------------------------------------------
# perm(key, n): RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kn_seed(key)); sample.int(n).
kt_perm <- function(key, n) {
  suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
  set.seed(kn_seed(key))
  sample.int(n)
}
# the two lacking levels of a block: c(development half, sealed half); a sealed-only block uses the second only
kt_rate_lacking <- function(block_id) kt_perm(sprintf("rate|%s|lack", block_id), 4L)[1:2]
# the 15 level numbers of one half of a block, in slot order (groups 1-3: a permutation of the four levels; group 4: three of them)
kt_rate_half <- function(block_id, half) {
  lack <- kt_rate_lacking(block_id)[match(half, c("development", "sealed"))]
  rest <- setdiff(1:4, lack)                          # increasing
  c(unlist(lapply(1:3, function(g) kt_perm(sprintf("rate|%s|%s|%d", block_id, half, g), 4L))),
    rest[kt_perm(sprintf("rate|%s|%s|4", block_id, half), 3L)])
}
# bs: base seeds with block_id, split, slot (and base_seed). Returns the rate id ("lit1".."lit4") of every row.
kt_rate_draw <- function(bs) {
  out <- rep(NA_character_, nrow(bs))
  for (b in unique(bs$block_id)) for (h in unique(bs$split[bs$block_id == b])) {
    i <- which(bs$block_id == b & bs$split == h); i <- i[order(bs$slot[i])]
    stopifnot(identical(as.integer(bs$slot[i]), if (h == "development") 1:15 else 16:30))
    out[i] <- KT4$lit_ids[kt_rate_half(b, h)]
  }
  out
}

# ---- DESIGN 1, 4.3, 5: the populations ------------------------------------------------------------------------------------
# ls_rows: one row per landscape (condition x base seed) with landscape_id, condition_id, set, block_id, slot, replicate, split, base_seed, t0, alfak, rate_id
# (the base seed's level). cond: conditions with index and extra_rates (the 23 with the r1 control). end_of: base seed -> END day (the record days' last day).
# Every landscape has a main population at its level for ABM-Karst, and for ABM-alfak on its five slots of a half; a landscape of a condition with
# extra_rates also has the r1 control of the same generators. Order: condition, base seed, generator, main before control.
kt_populations_v4 <- function(ls_rows, cond, end_day) {
  rows <- lapply(seq_len(nrow(ls_rows)), function(i) {
    l <- ls_rows[i, ]
    ctl <- isTRUE(cond$extra_rates[match(l$condition_id, cond$condition_id)])
    g <- c("abm_karst", if (l$alfak) "abm_alfak")
    x <- expand.grid(role = c("main", if (ctl) "control"), generator = g, stringsAsFactors = FALSE)
    x$rate_id <- ifelse(x$role == "main", l$rate_id, KT4$control_id)
    x$landscape_id <- l$landscape_id
    x
  })
  p <- do.call(rbind, rows)
  p <- merge(p, ls_rows[, c("landscape_id", "condition_id", "set", "block_id", "slot", "replicate", "split", "base_seed", "t0")], by = "landscape_id", sort = FALSE)
  p$population_id <- kt_population_id(p$generator, p$landscape_id, p$rate_id)
  p$beta <- kt_beta(p$rate_id)
  p$pop_seed <- kt_pop_seed(p$base_seed, p$generator, p$rate_id)
  p$days_id <- paste0("S", p$base_seed)
  p$end_day <- end_day[match(p$days_id, names(end_day))]
  p$index <- cond$index[match(p$condition_id, cond$condition_id)]
  p <- p[order(p$index, p$base_seed, match(p$generator, KT$generators), p$role != "main"), ]
  p$task <- seq_len(nrow(p))
  p[, c("task", "population_id", "generator", "landscape_id", "condition_id", "set", "block_id", "slot", "replicate", "split", "base_seed",
        "rate_id", "beta", "pop_seed", "t0", "end_day", "days_id")]
}

# ---- DESIGN 8.1: the active set ---------------------------------------------------------------------------------------------
kt_active_set_v4_file <- function(tab) file.path(tab, KT4$active_file)
# Reads the file and stops unless it is the one fixed by Tao (days and label): a changed file is never read as the active set.
kt_active_set_v4_read <- function(tab) {
  f <- kt_active_set_v4_file(tab)
  if (!file.exists(f)) stop("the active set ", f, " is missing", call. = FALSE)
  x <- utils::read.delim(f, stringsAsFactors = FALSE)
  if (!identical(sort(as.integer(x$day)), sort(KT4$active)) || !all(x$step == KT4$active_step))
    stop(f, " is not the active set of DESIGN 8.1 (days ", paste(KT4$active, collapse = " "), ", step \"", KT4$active_step, "\")", call. = FALSE)
  as.integer(x$day)
}
# The two scripts of the first pilot (R/kn_pilot_report.R --rule and R/kn_span_precheck.R) write design/tables/t0_active_set.tsv, a rate-pilot input. Once the
# active set of version 4.1 exists they stop before writing, unless KN_ALLOW_OLD_ACTIVE_SET=1 is set on purpose.
kt_guard_old_active_set <- function(tab) {
  if (file.exists(kt_active_set_v4_file(tab)) && !identical(Sys.getenv("KN_ALLOW_OLD_ACTIVE_SET"), "1"))
    stop("refused: ", KT4$active_file, " exists (DESIGN 8.1, version 4.1: active days 30 and 60, ", KT4$active_step, "). This script writes design/tables/t0_active_set.tsv, ",
         "an input of the rate pilot's manifest, and would not change the active set. Set KN_ALLOW_OLD_ACTIVE_SET=1 only on purpose.", call. = FALSE)
  invisible(TRUE)
}

# ---- local dry runs ---------------------------------------------------------------------------------------------------------
# Results folders of a dry table: design/tables/dry -> dry_<name>, design/tables/dry_v4 -> dry_v4_<name>; production tables: <name>.
kt_dry_prefix <- function(tab_dir) { b <- basename(tab_dir); if (startsWith(b, "dry")) paste0(b, "_") else "" }
