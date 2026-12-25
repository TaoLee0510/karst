# kn_l2d_cpl_population_task.R -- one true population per task, stage C of line L2d (step C.4; design/D2d_COUPLING_r2.md 916a25e4..., sections 4.5, 15.3, 15.5).
# Marked copy of R/kn_l2d_m1_population_task_Ver2.R (sha256 030635859e96f789fdfd5f0cfbed28455820de94253ccaddb320d7fed8975ffd); the original is unchanged. It differs from it ONLY where a
# line or a block carries the marker `[L2D_C.4]`:
#   * no rate rule: rate lit2 (4.9e-4), the simulator is called as R/kn_population_task.R calls it (beta, no beta_chr); the id is <generator>__<landscape id>__lit2 and the seed the key
#     pop|<base seed>|<generator>|lit2, which holds no condition and so is shared by the levels of a base seed (4.5);
#   * the landscape is built from its row of l2d_cpl_landscapes.tsv (kn_l2d_cpl_landscape_from_row: hexadecimal phi, tau and c_B, no solve), with the study's driver layer for a
#     condition with the event; its table's sha256 and its event text must equal the row's;
#   * the patched library and code (R/kn_l2d_cpl_task_common.R), the tables of stage C;
#   * the statistics per record day read the dominant component through the parts of the family-C landscape (the background mixture's), as the family's truth objects do.
#
#   Rscript R/kn_l2d_cpl_population_task.R TABLE ROW
#
#   TABLE  l2d_cpl_populations.tsv (R/kn_l2d_cpl_tables.R), relative to the study folder (or absolute). ROW = its `task` number. Read from the folder of TABLE, through the guard:
#          l2d_cpl_landscapes.tsv and l2d_cpl_record_days.tsv (both carry a `split` column).
#   Output  <root>/<generator>/<population_id>.rds (+ .run.tsv); root = KN_L2D_CPL_POPULATIONS, else <KN_OUT>/<table stem>.
# Setup order (rule 1): R/kn_l2d_cpl_task_common.R (guard, simulators, guard again); the sources; kn_split_guard_start(<task table>) LAST.

if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_cpl_population_id", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_tables.R"))

# ---- the row ------------------------------------------------------------------------------------------------------------------------------
# Checks a task row against what the code computes and returns what the call needs: list(beta). Stops on any difference.
kn_l2d_cpl_pop_row <- function(t) {
  if (!identical(t$split, "development")) stop("the row is not a development row", call. = FALSE)
  if (!(t$generator %in% KT$generators)) stop("unknown generator ", t$generator, call. = FALSE)
  if (!identical(as.character(t$rate_id), KL2DC$rate_id)) stop("stage C runs the rate ", KL2DC$rate_id, " only", call. = FALSE)
  beta <- kt_beta(t$rate_id)
  if (!isTRUE(abs(t$beta - beta) <= 1e-12 * beta)) stop("the row's beta is not the value of its rate id", call. = FALSE)
  if (!identical(t$landscape_id, kn_cpl_landscape_id(t$condition_id, t$base_seed))) stop("the landscape id is not that of its condition and base seed", call. = FALSE)
  if (!identical(t$group, kn_l2d_cpl_group(t$condition_id))) stop("the row's group is not G1's (15.6)", call. = FALSE)
  if (!identical(t$population_id, kn_l2d_cpl_population_id(t$generator, t$landscape_id))) stop("the population id is not of the form <generator>__<landscape id>__lit2", call. = FALSE)
  if (!identical(as.integer(t$pop_seed), kn_l2d_cpl_pop_seed(t$base_seed, t$generator))) stop("the population seed is not the seed of its key (pop|S|generator|lit2)", call. = FALSE)
  if (!identical(as.integer(t$end_day), as.integer(kn_l2d_cpl_end_day(t$t0)))) stop("the end day is not the first multiple of 30 at or after T0 + 140", call. = FALSE)
  list(beta = beta)
}

# ---- the simulator call ---------------------------------------------------------------------------------------------------------------------
# The call of R/kn_population_task.R: beta, no beta_chr (no rate rule in stage C).
kn_l2d_cpl_run_population <- function(t, chk, landscape, founder, days, end_day)
  rv_sim_run(t$generator, landscape, founder, beta = chk$beta, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = end_day)

# ---- the statistics per record day: R/kn_l2d_m1_population_task_Ver2.R kn_l2d_m1_population_stats, in a function (same code) ------------------------------
# [L2D_C.4] is_mix also holds for a family-C landscape and for a driver layer on one: rv_landscape_parts() gives the inner mixture's dominant component there (patch P6).
kn_l2d_cpl_population_stats <- function(t, landscape, founder, run) {
  style <- rv_grf_style(t$generator)
  fit_of <- function(labels) if (!length(labels)) numeric(0) else rv_fitness(landscape, labels, style)
  rate_of <- function(f) {
    b <- if (t$generator == "abm_alfak") 1 - t$beta else 1
    ifelse(f > 0, log(1 + KT$dt * f * b) / KT$dt, 0)
  }
  f0 <- fit_of(names(founder))
  r0 <- rate_of(f0)
  labels_cn <- function(l) rv_parse_karyotypes(l)
  is_mix <- landscape$family %in% c("M", "C") || (identical(landscape$family, "V") && landscape$background$family %in% c("M", "C"))     # [L2D_C.4] "C" added
  snaps <- run$snapshots
  day_names <- names(snaps)
  timeline <- do.call(rbind, lapply(seq_along(snaps), function(i) {
    pop <- snaps[[i]]; day <- as.numeric(day_names[i])
    if (!length(pop) || sum(pop) <= 0) return(data.frame(day = day, cells = 0, clones = 0, dominant_share = NA_real_, founder_share = NA_real_, mean_fitness = NA_real_,
                                                         mean_rate = NA_real_, speed_ratio = NA_real_, n_ge1pct = NA_integer_,
                                                         steps_largest = NA_real_, steps_mean = NA_real_, share_f_le0 = NA_real_, dominant_components = NA_character_,
                                                         passages_so_far = sum(run$passages$day <= day)))
    lab <- names(pop); p <- pop / sum(pop)
    f <- fit_of(lab); r <- rate_of(f)
    big <- lab[p >= 0.01]
    cn <- labels_cn(lab)
    steps <- rowSums(abs(cn - 2L))
    top <- which.max(p)
    dom <- NA_character_
    if (is_mix && length(big)) {
      pr <- rv_landscape_parts(landscape, big, style)
      sh <- tapply(p[match(big, lab)], pr$dominant, sum)
      dom <- paste(sprintf("%s:%.3f", names(sh), sh), collapse = ";")
    }
    data.frame(day = day, cells = sum(pop), clones = length(pop), dominant_share = max(p),
               founder_share = if (names(founder) %in% lab) p[match(names(founder), lab)] else 0,
               mean_fitness = sum(p * f), mean_rate = sum(p * r), speed_ratio = sum(p * r) / r0,
               n_ge1pct = length(big), steps_largest = steps[top], steps_mean = sum(p * steps),
               share_f_le0 = sum(p[f <= 0]), dominant_components = dom,
               passages_so_far = sum(run$passages$day <= day), stringsAsFactors = FALSE)
  }))
  rownames(timeline) <- NULL
  vcols <- kn_validity_columns(snaps, fit_of)
  stopifnot(nrow(vcols) == nrow(timeline))
  timeline <- cbind(timeline, vcols)
  first_invalid <- kn_first_invalid_day(timeline)
  digest_of <- function(pop) if (!length(pop)) "empty" else { o <- order(names(pop)); digest::digest(paste(names(pop)[o], format(unname(pop)[o], scientific = FALSE, trim = TRUE), collapse = "\n"), algo = "md5", serialize = FALSE) }
  list(timeline = timeline, first_invalid = first_invalid,
       digests = data.frame(day = as.numeric(day_names), md5 = vapply(snaps, digest_of, ""), stringsAsFactors = FALSE))
}

# ---- the script ----------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) stop("usage: kn_l2d_cpl_population_task.R TABLE ROW", call. = FALSE)
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_task_common.R"))                # (1) [L2D_C.4] kn_guard, patched code and library, simulators, kn_guard again
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources: guard, tables, the constructor's functions
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_tables.R"))
  table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
  table_file <- if (grepl("^/", table_rel)) table_rel else file.path(KN_STUDY, table_rel)
  if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
  tab_dir <- dirname(table_file)
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", "")                                         # [L2D_C.4] tests point the guard's lookup at synthetic design tables; empty = the study's own
  tasks <- kn_split_guard_start(table_file, tables_dir = if (nzchar(design_tabs)) design_tabs else NULL)   # (3) kn_split_guard_start(): LAST setup step
  if (is.na(row_n) || !(row_n %in% tasks$task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
  t <- tasks[tasks$task == row_n, , drop = FALSE]
  chk <- kn_l2d_cpl_pop_row(t)
  stem <- paste0(kt_dry_prefix(tab_dir), sub("[.]tsv$", "", basename(table_file)))
  root <- Sys.getenv("KN_L2D_CPL_POPULATIONS", file.path(KN_OUT, stem))
  out <- file.path(root, t$generator, paste0(t$population_id, ".rds"))
  lands <- kn_split_guard_start(file.path(tab_dir, KL2DC$files[["landscapes"]]), tables_dir = if (nzchar(design_tabs)) design_tabs else NULL)
  lrow <- lands[lands$landscape_id == t$landscape_id, , drop = FALSE]
  if (nrow(lrow) != 1L) stop("the landscape ", t$landscape_id, " is not exactly one row of the landscape table", call. = FALSE)
  for (nm in c("condition_id", "base_seed", "t0", "cpl_level_id", "group")) if (!identical(as.character(lrow[[nm]]), as.character(t[[nm]]))) stop("the landscape row and the population row differ in ", nm, call. = FALSE)
  rdt <- kn_split_guard_start(file.path(tab_dir, KL2DC$files[["record_days"]]), tables_dir = if (nzchar(design_tabs)) design_tabs else NULL)
  rrow <- rdt[rdt$days_id == t$days_id, , drop = FALSE]
  if (nrow(rrow) != 1L) stop("no record days for ", t$days_id, call. = FALSE)
  days <- as.numeric(strsplit(rrow$record_days, ";", fixed = TRUE)[[1L]])
  if (max(days) < t$end_day) stop("record days end before END", call. = FALSE)
  end_day <- max(days)    # simulate to the last record day (E)

  code_sha <- c(tables = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_cpl_tables.R"), algo = "sha256"),
                constructor = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"), algo = "sha256"))
  extra <- list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                landscape_row_md5 = digest::digest(paste(unlist(lrow), collapse = "|"), algo = "md5", serialize = FALSE),
                t0 = t$t0, end_day = end_day, n_record_days = length(days),
                record_days_md5 = digest::digest(rrow$record_days, algo = "md5", serialize = FALSE),
                table_sha256 = lrow$table_sha256, cpl_level_id = t$cpl_level_id, cpl_event = t$cpl_event,
                tables_sha256 = code_sha[["tables"]], constructor_sha256 = code_sha[["constructor"]])
  info <- kn_run_info(t$population_id, t$pop_seed, script = file.path(KN_STUDY, "R", "kn_l2d_cpl_population_task.R"), inputs = character(0), extra = extra)
  info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
  if (kn_run_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$population_id)); quit(status = 0L) }

  startup_seconds <- proc.time()[["elapsed"]]
  started <- startup_seconds
  landscape <- kn_l2d_cpl_landscape_from_row(lrow)                                           # [L2D_C.4] from the stored row, not from conditions.tsv
  linfo <- kn_l2d_cpl_landscape_info(landscape)
  founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))
  run <- kn_l2d_cpl_run_population(t, chk, landscape, founder, days, end_day)
  seconds <- proc.time()[["elapsed"]] - started
  st <- kn_l2d_cpl_population_stats(t, landscape, founder, run)
  res <- list(row = t, landscape = landscape, landscape_info = linfo, snapshots = run$snapshots, timeline = st$timeline,
              first_invalid_day = st$first_invalid, passages = run$passages, missing_days = run$missing_days, digests = st$digests,
              record_days = days, settings = run$settings, seconds = seconds, startup_seconds = startup_seconds, peak_memory_mb = kn_peak_memory_mb(),
              code_hash = kn_code_hash(file.path(KN_STUDY, "R", "kn_l2d_cpl_population_task.R")), rvsim_lib = basename(Sys.getenv("RVSIM_LIB")),
              age_timing = data.frame(end_day = end_day, seconds = seconds, snapshots_identical = NA),
              cond_sealed_only = FALSE,
              # [L2D_C.4] stage C's fields (note 15.3): the level, the family, the event, the table's hash, the group
              group = t$group, cpl_family = t$cpl_family, cpl_level_id = t$cpl_level_id, cpl_level = t$cpl_level, cpl_event = t$cpl_event,
              table_sha256 = lrow$table_sha256, purpose = KL2DC$purposes[["pop"]])
  kn_atomic_rds(res, out)
  kn_run_complete(out)
  cat(sprintf("%s: %.0f s, %.0f MB, %d snapshots, %d thinnings, %d extinct days, first invalid day %s\n", t$population_id, seconds,
              res$peak_memory_mb, length(run$snapshots), nrow(run$passages), length(run$missing_days), format(st$first_invalid)))
}
