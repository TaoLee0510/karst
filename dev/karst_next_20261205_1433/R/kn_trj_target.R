# kn_trj_target.R -- the trajectory target record of line TRJ (PLAN_TRJ step 2.3; design/DT_TRJ.md revision 1, sha256 058ab639..., sections 5.1 to 5.3).
# E1 10.1 (package E's target record, kn_e2_target_record of R/kn_e2_forecast.R) extended to the trajectory days of a case:
#   case A  (row TRJ-A on dsA):      h = 26, 52, ..., 156 after tp2   (tp3 .. tp8)
#   case BC (row TRJ-BC on dsB):     h = 26, 52, 78, 104 after tp4     (tp5 .. tp8), shared by cases B and C (T1)
#   item R  (row TRJ-A-repro on dsA): h = 11, 26, 70 after tp2        (package E's own horizons; R1 c)
# For every scored day it holds target (i), the 640-cell draw rebuilt from the stored true population with the writer's seed keys (r1, O1 (c));
# target (ii), the 220-cell column of ds8 (or the rebuilt 220 cells where ds8 has no counts); target (iii), the true population with truth_out_hist.
#
# This file reads no file. ktrj_target_record() gets the data sets and the population through the runner's ctx (ctx$dataset_full, ctx$read_population,
# ctx$trj_dataset: the guarded readers of R/kn_trj_task.R). It is called by the true-landscape plug-in of R/kn_trj_fc_plugins.R after package E's
# own run (N 4.4): package E's record (`e2_target`, entries only at the days package E scores, F6) gives the header, and each of its entries is compared
# with the TRJ entry of the same day (N 5.3 cross-check). A failed check is a defect (kn_e2_defect: the runner exits 1, nothing is recorded as an outcome).
# Needs, sourced by the caller: R/kn_run2_lib.R, R/kn_e2_lib.R, R/kn_e2_forecast.R, R/kn_measures.R, R/kn_forecast_measures.R, R/kn_trj_lib.R, and the
# writer's kn_set_seed (landscape/code/sim/landscape/kn_landscape.R, loaded with the simulators by kn_e2_load_sim) for ktrj_regen_draw.

KTRJG <- list(
  version = "TRJ target record Ver1 (design/DT_TRJ.md revision 1, 058ab639)",
  e1_fields = c("draw", "truth_on_U", "truth_out_cells", "truth_out_karyotypes", "S_size", "truth_cells"),    # N 5.3: compared with package E's entry
  variants = c(`TRJ-A` = "A", `TRJ-BC` = "BC", `TRJ-A-repro` = "A"),
  parent_tp = c(A = 2L, BC = 4L)
)

# The horizons of a target-writing row (N 2.2): case A's, case B's (shared by C), or package E's for item R.
ktrj_target_horizons <- function(variant) switch(variant, `TRJ-A` = KTRJ$cases$A$horizons, `TRJ-BC` = KTRJ$cases$B$horizons, `TRJ-A-repro` = KTRJ$repro_horizons, NULL)

# The days of the record: h, the tp of the day (NA for a day that is not a tp day: item R's 11 and 70), the day. The cutoff is the parent's day.
ktrj_target_days <- function(horizons, cutoff, T0) {
  day <- cutoff + horizons
  data.frame(h = horizons, tp = match(day, ktrj_tp_days(T0)), day = day, stringsAsFactors = FALSE)
}

# The fields of E1 10.1, computed exactly as package E's kn_e2_target_record computes them (the stored snapshot's order and type; the draw in place of
# package E's stored draw), so that the cross-check with package E's entry and item R1 c can use identical().
ktrj_e1_fields <- function(snapshot, U, draw) {
  T_h <- if (is.null(snapshot)) numeric(0) else snapshot[snapshot > 0]
  on <- T_h[names(T_h) %in% U]
  list(truth_on_U = on, truth_out_cells = sum(T_h) - sum(on), truth_out_karyotypes = sum(!(names(T_h) %in% U)),
       S_size = length(union(U, c(names(T_h), names(draw)))), truth_cells = sum(T_h))
}

# A stored copy of the 640-cell and 220-cell draw of a day in a data set (its target's d3 and d2), where the target day has status ok; else NULL.
ktrj_stored_target <- function(ds, day) {
  if (is.null(ds)) return(NULL)
  key <- ktrj_day_key(day); tg <- ds$targets[[key]]
  if (is.null(tg) || is.null(tg$d3)) return(NULL)
  st <- ds$status
  if (!is.null(st)) { i <- match(key, ktrj_day_key(st$day)); if (!is.na(i) && !identical(as.character(st$status[i]), "ok")) return(NULL) }
  list(draw640 = tg$d3, draw220 = tg$d2, dataset_id = ds$dataset_id)
}

.ktrj_same_day <- function(a, b) (is.na(a) && is.na(b)) || (!is.na(a) && !is.na(b) && a == b)
.ktrj_fi <- function(x) if (length(x) == 1L) as.numeric(x) else NA_real_

# The trajectory target record (N 5.3). `e2_target`: package E's record as kn_e2_target_record made it in the same run (header and entries); `input`: the
# runner's forecast input (row, horizons, parent, ...); `ctx`: the runner's guarded readers. `set_seed`, `order_fn`: as ktrj_regen_draw (the writer's own
# by default; tests pass others to show that a wrong one is caught).
ktrj_target_record <- function(e2_target, input, ctx, set_seed = NULL, order_fn = function(n) order(n)) {
  row <- input$row; variant <- as.character(row$variant)
  if (!(variant %in% names(KTRJG$variants))) kn_e2_defect(paste("no trajectory target record is written by variant", variant))
  case <- KTRJG$variants[[variant]]
  hz <- ktrj_target_horizons(variant)
  if (!identical(as.numeric(input$horizons), as.numeric(hz))) kn_e2_defect(sprintf("the target record of %s needs the horizons %s, the run has %s", variant, paste(hz, collapse = ","), paste(input$horizons, collapse = ",")))
  if (!is.list(e2_target) || is.null(e2_target$U) || !identical(e2_target$dataset_id, row$dataset_id)) kn_e2_defect("package E's target record of this run is missing or names another data set")
  base_id <- if (case == "A") row$ds_t2 else row$ds_s4
  if (!identical(as.character(row$dataset_id), as.character(base_id))) kn_e2_defect(sprintf("the row's data set %s is not the base data set of case %s (%s)", row$dataset_id, case, base_id))
  full <- ctx$dataset_full(); pop <- ctx$read_population()
  if (!identical(full$dataset_id, row$dataset_id) || !identical(as.character(pop$row$population_id), as.character(row$population_id))) kn_e2_defect("the data set or the population holds another id")
  E8 <- ctx$trj_dataset(row$ds_s8)                                       # target (ii); part a of R5 repeated
  dsB <- if (case == "A") ctx$trj_dataset(row$ds_s4) else full           # case A: the stored copy of tp5 lies in dsB
  T0 <- full$days[1L]
  if (!is.null(full$t0) && !identical(as.numeric(full$t0), as.numeric(T0))) kn_e2_defect("the data set's t0 is not its first day")
  tpd <- ktrj_tp_days(T0)
  if (!identical(as.numeric(E8$days), as.numeric(tpd))) kn_e2_defect("the days of ds8 are not T0 + 26 (k - 1), k = 1..8")
  cutoff <- full$cutoff_day
  if (!isTRUE(cutoff == tpd[KTRJG$parent_tp[[case]]])) kn_e2_defect(sprintf("the cutoff day %s is not tp%d of the population", format(cutoff), KTRJG$parent_tp[[case]]))
  if (!identical(input$parent, e2_target$parent)) kn_e2_defect("the parent of the run is not package E's record's parent")
  fi <- .ktrj_fi(pop$first_invalid_day)
  for (d in list(full, E8, dsB)) if (!.ktrj_same_day(.ktrj_fi(d$first_invalid_day), fi))
    kn_e2_defect(sprintf("first_invalid_day of %s differs from the population's", d$dataset_id))
  scored_fit <- isTRUE(full$scored_fit)
  U <- e2_target$U
  traj <- ktrj_target_days(hz, cutoff, T0)
  traj$scored <- NA; traj$day_status <- NA_character_; traj$reason <- NA_character_; traj$r5a <- NA; traj$draw_stored_identical <- NA
  entries <- list()
  for (i in seq_len(nrow(traj))) {
    day <- traj$day[i]; key <- ktrj_day_key(day); tp <- traj$tp[i]
    snap <- pop$snapshots[[key]]
    has <- !is.null(snap) && length(snap) > 0L && isTRUE(sum(snap) > 0)
    st <- ktrj_day_scored(day, fi, scored_fit, has)
    traj$scored[i] <- st$scored; traj$day_status[i] <- st$day_status; traj$reason[i] <- st$reason
    flag <- full$scored_forecast
    if (!is.null(flag) && key %in% names(flag) && !identical(isTRUE(unname(flag[[key]])), st$scored))     # R2 e at the days the writer flagged
      kn_e2_defect(sprintf("day %s: the scored flag of N 5.3 (%s) differs from the data set's scored_forecast", key, st$scored))
    rb <- ktrj_regen_draw(snap, row$population_id, day, set_seed, order_fn)
    if (!is.na(tp) && !is.null(E8$counts)) {                                # part a of R5, repeated for the trajectory day
      col <- ktrj_col_counts(E8$counts, tp)
      traj$r5a[i] <- if (rb$status == "ok") ktrj_same_counts(rb$draw220, col) else length(col) == 0L
      if (!traj$r5a[i]) kn_e2_defect(sprintf("day %s (tp%d): the rebuilt 220-cell draw differs from column %d of ds8 (R5 a)", key, tp, tp))
    }
    stored <- Filter(Negate(is.null), list(ktrj_stored_target(full, day), if (case == "A") ktrj_stored_target(dsB, day)))
    if (length(stored)) {
      if (rb$status != "ok") kn_e2_defect(sprintf("day %s: a stored draw exists but the stored true population has no cells", key))
      for (s in stored) if (!(ktrj_same_counts(rb$draw640, s$draw640) && ktrj_same_counts(rb$draw220, s$draw220)))
        kn_e2_defect(sprintf("day %s: the rebuilt draw differs from the stored d3/d2 of %s (R5 b)", key, s$dataset_id))
      traj$draw_stored_identical[i] <- TRUE
    }
    if (!st$scored) next
    if (rb$status != "ok") kn_e2_defect(sprintf("day %s is scored but has no rebuilt draw", key))
    if (!is.na(tp) && !is.null(E8$counts)) { d220 <- ktrj_col_counts(E8$counts, tp); src220 <- "stored" } else { d220 <- ktrj_norm_counts(rb$draw220); src220 <- "rebuilt" }
    ent <- ktrj_target_entry(snap, U, rb$draw640, d220)
    e1 <- ktrj_e1_fields(snap, U, rb$draw640)
    if (!isTRUE(as.integer(e1$S_size) == as.integer(ent$S_size))) kn_e2_defect(sprintf("day %s: S_size of E1 differs from |U, T_h, draw, draw220| (the 220 cells are not nested)", key))
    entries[[as.character(traj$h[i])]] <- c(list(target_day = day, tp = tp, scored_forecast = TRUE, draw = rb$draw640, draw_source = "rebuilt",
                                                 draw_stored_identical = traj$draw_stored_identical[i], draw220 = d220, draw220_source = src220),
                                            e1, ent[c("truth_out_sumsq", "truth_out_hist", "truth_centroid", "draw_in_truth")])
  }
  # the trajectory of the two standard cases is the one of R/kn_trj_lib.R (one rule, N 5.3)
  if (variant %in% c("TRJ-A", "TRJ-BC")) {
    has_cells <- vapply(traj$day, function(d) { s <- pop$snapshots[[ktrj_day_key(d)]]; !is.null(s) && length(s) > 0L && isTRUE(sum(s) > 0) }, NA)
    ref <- ktrj_trajectory(if (case == "A") "A" else "B", T0, fi, scored_fit, stats::setNames(has_cells, ktrj_day_key(traj$day)))
    if (!identical(ref$scored, traj$scored) || !identical(ref$day_status, traj$day_status) || !identical(as.integer(ref$tp), as.integer(traj$tp)))
      kn_e2_defect("the trajectory differs from ktrj_trajectory of R/kn_trj_lib.R")
  }
  # cross-check (N 5.3): every entry of package E's record is identical to the TRJ entry of that day
  for (h in names(e2_target$horizons)) {
    mine <- entries[[h]]; eh <- e2_target$horizons[[h]]
    if (is.null(mine)) kn_e2_defect(sprintf("package E scores h = %s, the trajectory record does not", h))
    bad <- c("target_day", KTRJG$e1_fields)[!vapply(c("target_day", KTRJG$e1_fields), function(f) identical(mine[[f]], eh[[f]]), NA)]
    if (length(bad)) kn_e2_defect(sprintf("h = %s: the trajectory entry differs from package E's in %s", h, paste(bad, collapse = ", ")))
  }
  rec <- e2_target
  rec$horizons <- entries
  rec$unscored_horizons <- as.character(traj$h[!traj$scored])
  rec <- c(rec, list(trj_case = case, trj_variant = variant, trj_datasets = c(A = as.character(row$ds_t2), B = as.character(row$ds_s4), `8` = as.character(row$ds_s8)),
                     first_invalid_day = fi, T0 = T0, trajectory = traj, e2_entries_checked = names(e2_target$horizons),
                     draw_rule = list(keys = c(full = "obs|<population_id>|<day>|640", sub = "obs_sub|<population_id>|<day>|220"), collation = Sys.getlocale("LC_COLLATE"),
                                      note = "640 cells rebuilt from the stored snapshot by ktrj_regen_draw (the writer's draw_full, draw_depth; N 5.2)"),
                     trj_note_sha256 = KTRJ$note_sha256, trj_target_version = KTRJG$version,
                     trj_record_note = "written by the true-landscape reference row of line TRJ (N 5); header and entry fields of E1 10.1 as package E's code makes them"))
  tryCatch(ktrj_check_target(rec), ktrj_defect = function(e) kn_e2_defect(paste("target record check:", conditionMessage(e))))
  rec
}
