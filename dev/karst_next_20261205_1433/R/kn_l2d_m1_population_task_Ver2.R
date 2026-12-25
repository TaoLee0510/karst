# kn_l2d_m1_population_task_Ver2.R (fix round L2D_M1.7_fix; the old file is unchanged: the rvsim library is recorded by its folder name, not its path) -- one true population per task, stage M1 of line L2d (step M1.6; design/D2d_RATE_M1_r2.md, sha256
# efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 3.5 D2 to D5, 3.6 T-2, 4.1, 4.3, 6 gate 5). New file after R/kn_population_task.R.
#
#   Rscript R/kn_l2d_m1_population_task_Ver2.R TABLE ROW
#
#   TABLE  l2d_m1_populations.tsv (R/kn_l2d_m1_tables_Ver2.R), relative to the study folder (or an absolute path). ROW = its `task` number.
#          It reads, from the folder of TABLE: l2d_m1_record_days.tsv (through kn_split_guard_start), and record_days.tsv / record_days_pilot.tsv if they exist.
#   Output  <root>/<generator>/<population_id>.rds (+ .run.tsv, completed with the result). root = KN_L2D_M1_POPULATIONS, else <KN_OUT>/<table stem>.
#
# What differs from R/kn_population_task.R, and nothing else:
#  * A row WITH a rule (column rule_id): the simulator is called with beta = <mean rate> and beta_chr = kn_l2d_beta_chr(<mean rate>, w), w = the 22 weights of
#    the rule from the frozen table by rule id (kn_l2d_rate_weights); under `wuni` it passes 22 equal rates (note D2). The row's fields rate_w, beta_chr and the
#    two table hashes are checked against what the frozen table gives (D4: beta = kt_beta(rate id); beta_chr = beta * w; mean(beta_chr) = beta within 1e-14
#    relative, T-2: the column beta is the mean, because the truth object reads it).
#  * A row WITHOUT a rule (rule_id empty or the column missing): the old path, only for the gate of note section 6 (gate 5). Id and seed from kt_population_id and
#    kt_pop_seed; the simulator is called as R/kn_population_task.R calls it, without beta_chr. Draw for draw the same.
#  * The statistics per record day are the old task's, in functions (kn_l2d_m1_population_stats); the test compares them with the old script's own lines.
#  * The record of the population file holds the new fields of note 4.3: rule_id, rate_rule, rate_rule_r, rate_w (as used), beta_chr (as given to the
#    simulator), weights_sha256, lengths_sha256.
# Setup order (rule 1): R/kn_task_common.R (guard, simulators, guard again); the sources; kn_split_guard_start(<task table>) LAST.
# The weights are never computed here: kn_l2d_rate_weights() of R/kn_l2d_rate_plugins_Ver2.R (hashed when that file is sourced); the rates only by kn_l2d_beta_chr().

# As a library (KN_STUDY set, tables file not yet sourced) it sources the tables file; as a script the setup below does.
if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_m1_population_id", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_m1_tables_Ver2.R"))

# ---- the row ------------------------------------------------------------------------------------------------------------------------------
kn_l2d_m1_has_rule <- function(t) "rule_id" %in% names(t) && !is.na(t$rule_id) && nzchar(as.character(t$rule_id))

# Checks a task row and returns what the call needs: list(old_path, beta, w, beta_chr). Stops on any difference (D4).
kn_l2d_m1_pop_row <- function(t) {
  if (!identical(t$split, "development")) stop("the row is not a development row", call. = FALSE)
  if (!(t$generator %in% KT$generators)) stop("unknown generator ", t$generator, call. = FALSE)
  if (!kn_l2d_m1_has_rule(t)) {   # the old path (gate 5): id and seed as the old task computes them
    stopifnot(identical(t$population_id, kt_population_id(t$generator, t$landscape_id, t$rate_id)),
              identical(as.integer(t$pop_seed), kt_pop_seed(t$base_seed, t$generator, t$rate_id)),
              isTRUE(all.equal(t$beta, kt_beta(t$rate_id))))
    return(list(old_path = TRUE, beta = t$beta, w = NULL, beta_chr = NULL))
  }
  rule <- as.character(t$rule_id)
  w <- kn_l2d_rate_weights(rule)                                                   # W2: only from the frozen table, by rule id
  beta <- kt_beta(t$rate_id)
  if (!isTRUE(abs(t$beta - beta) <= 1e-12 * beta)) stop("D4: the row's beta is not the value of its rate id", call. = FALSE)
  beta_chr <- kn_l2d_beta_chr(beta, w)                                             # W3: the one place of the 22 rates
  if (!isTRUE(abs(mean(beta_chr) - beta) <= 1e-14 * beta)) stop("D4: the mean of the 22 rates is not beta", call. = FALSE)
  if (!kn_l2d_m1_same(kn_l2d_m1_unjoin(t$rate_w), w)) stop("D4: the row's weights are not the frozen table's weights of its rule", call. = FALSE)
  if (!kn_l2d_m1_same(kn_l2d_m1_unjoin(t$beta_chr), beta_chr)) stop("D4: the row's beta_chr is not beta * w of its rule", call. = FALSE)
  if (!identical(t$weights_sha256, KL2DR$tables$weights_sha256) || !identical(t$lengths_sha256, KL2DR$tables$lengths_sha256))
    stop("D4: the row's table hashes are not the frozen tables'", call. = FALSE)
  if (!identical(t$population_id, kn_l2d_m1_population_id(t$generator, t$landscape_id, t$rate_id, rule))) stop("the population id is not of the form of note 4.1", call. = FALSE)
  if (!identical(as.integer(t$pop_seed), kn_l2d_m1_pop_seed(t$base_seed, t$generator, t$rate_id, rule))) stop("the population seed is not the seed of its key (note 4.1)", call. = FALSE)
  if (!identical(t$landscape_id, kt_landscape_id(t$condition_id, t$base_seed))) stop("the landscape id is not that of its condition and base seed", call. = FALSE)
  list(old_path = FALSE, beta = beta, w = w, beta_chr = beta_chr)
}

# ---- the simulator call (D2, D3) --------------------------------------------------------------------------------------------------------------
# With a rule: beta = the mean, beta_chr = the 22 rates (D2). Without: exactly the call of R/kn_population_task.R (D3).
kn_l2d_m1_run_population <- function(t, chk, landscape, founder, days, end_day) {
  if (chk$old_path)
    rv_sim_run(t$generator, landscape, founder, beta = t$beta, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = end_day)
  else
    rv_sim_run(t$generator, landscape, founder, beta = chk$beta, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = end_day, beta_chr = chk$beta_chr)
}

# ---- the statistics per record day: R/kn_population_task.R lines 93 to 136, in a function (same code) ---------------------------------------------------
# t: the row; landscape; founder; run: the simulator's return value. Returns list(timeline, first_invalid, digests, f0_rate).
kn_l2d_m1_population_stats <- function(t, landscape, founder, run) {
  style <- rv_grf_style(t$generator)
  fit_of <- function(labels) if (!length(labels)) numeric(0) else rv_fitness(landscape, labels, style)
  rate_of <- function(f) {
    b <- if (t$generator == "abm_alfak") 1 - t$beta else 1
    ifelse(f > 0, log(1 + KT$dt * f * b) / KT$dt, 0)
  }
  f0 <- fit_of(names(founder))
  r0 <- rate_of(f0)
  labels_cn <- function(l) rv_parse_karyotypes(l)
  is_mix <- landscape$family %in% c("M") || (identical(landscape$family, "V") && identical(landscape$background$family, "M"))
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
  if (length(args) != 2L) stop("usage: kn_l2d_m1_population_task_Ver2.R TABLE ROW", call. = FALSE)
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                        # (1) kn_guard, simulators, kn_guard again
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources: guard, tables, the rate plug-in file (weights, hashes)
  source(file.path(KN_STUDY, "R", "kn_l2d_m1_tables_Ver2.R"))
  table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
  table_file <- if (grepl("^/", table_rel)) table_rel else file.path(KN_STUDY, table_rel)
  if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
  tab_dir <- dirname(table_file)
  code_sha <- c(tables = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_m1_tables_Ver2.R"), algo = "sha256"),
                rate_plugins = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_rate_plugins_Ver2.R"), algo = "sha256"))
  tasks <- kn_split_guard_start(table_file)                                                  # (3) kn_split_guard_start(): LAST setup step
  if (is.na(row_n) || !(row_n %in% tasks$task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
  t <- tasks[tasks$task == row_n, , drop = FALSE]
  chk <- kn_l2d_m1_pop_row(t)
  stem <- paste0(kt_dry_prefix(tab_dir), sub("[.]tsv$", "", basename(table_file)))
  root <- Sys.getenv("KN_L2D_M1_POPULATIONS", file.path(KN_OUT, stem))
  out <- file.path(root, t$generator, paste0(t$population_id, ".rds"))
  conditions <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
  crow <- conditions[conditions$condition_id == t$condition_id, ]
  if (nrow(crow) != 1L) stop("unknown condition ", t$condition_id, call. = FALSE)
  # record days: the plain stored tables, and l2d_m1_record_days.tsv (it has a split column: only through the guard)
  rd_plain <- file.path(tab_dir, c("record_days.tsv", "record_days_pilot.tsv")); rd_plain <- rd_plain[file.exists(rd_plain)]
  rd <- lapply(rd_plain, function(f) utils::read.delim(f, stringsAsFactors = FALSE)[, c("days_id", "record_days")])
  rd_m1 <- file.path(tab_dir, "l2d_m1_record_days.tsv")
  if (file.exists(rd_m1)) rd <- c(rd, list(kn_split_guard_start(rd_m1)[, c("days_id", "record_days")]))
  rd <- do.call(rbind, rd)
  rrow <- rd[rd$days_id == t$days_id, , drop = FALSE]
  if (nrow(rrow) != 1L) stop("no record days for ", t$days_id, call. = FALSE)
  days <- as.numeric(strsplit(rrow$record_days, ";", fixed = TRUE)[[1L]])
  if (max(days) < t$end_day) stop("record days end before END", call. = FALSE)
  end_day <- max(days)    # simulate to the last record day (the new rows: E; the stored rows of gate 5: their own end day)

  extra <- list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                condition_md5 = digest::digest(paste(unlist(crow), collapse = "|"), algo = "md5", serialize = FALSE),
                t0 = t$t0, end_day = end_day, n_record_days = length(days),
                record_days_md5 = digest::digest(rrow$record_days, algo = "md5", serialize = FALSE),
                old_path = chk$old_path, tables_sha256 = code_sha[["tables"]], rate_plugins_sha256 = code_sha[["rate_plugins"]],
                weights_sha256 = KL2DR$tables$weights_sha256, lengths_sha256 = KL2DR$tables$lengths_sha256,
                beta_chr_md5 = if (chk$old_path) "none" else digest::digest(chk$beta_chr, algo = "md5"))
  info <- kn_run_info(t$population_id, t$pop_seed, script = file.path(KN_STUDY, "R", "kn_l2d_m1_population_task_Ver2.R"), inputs = character(0), extra = extra)
  info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
  if (kn_run_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$population_id)); quit(status = 0L) }

  startup_seconds <- proc.time()[["elapsed"]]
  started <- startup_seconds
  landscape <- kn_build_landscape(crow, t$base_seed, conditions)
  linfo <- kn_landscape_info(landscape)
  founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))
  run <- kn_l2d_m1_run_population(t, chk, landscape, founder, days, end_day)
  seconds <- proc.time()[["elapsed"]] - started
  st <- kn_l2d_m1_population_stats(t, landscape, founder, run)
  res <- list(row = t, landscape = landscape, landscape_info = linfo, snapshots = run$snapshots, timeline = st$timeline,
              first_invalid_day = st$first_invalid, passages = run$passages, missing_days = run$missing_days, digests = st$digests,
              record_days = days, settings = run$settings, seconds = seconds, startup_seconds = startup_seconds, peak_memory_mb = kn_peak_memory_mb(),
              code_hash = kn_code_hash(file.path(KN_STUDY, "R", "kn_l2d_m1_population_task_Ver2.R")), rvsim_lib = basename(Sys.getenv("RVSIM_LIB")),
              age_timing = data.frame(end_day = end_day, seconds = seconds, snapshots_identical = NA),
              cond_sealed_only = isTRUE(as.logical(crow$sealed_only)),
              # note 4.3: the population file's new fields (NA / NULL on the old path)
              rule_id = if (chk$old_path) NA_character_ else as.character(t$rule_id), rate_rule = if (chk$old_path) NA_character_ else as.character(t$rate_rule),
              rate_rule_r = if (chk$old_path) NA_real_ else as.numeric(t$rate_rule_r), rate_w = chk$w, beta_chr = chk$beta_chr,
              weights_sha256 = if (chk$old_path) NA_character_ else KL2DR$tables$weights_sha256,
              lengths_sha256 = if (chk$old_path) NA_character_ else KL2DR$tables$lengths_sha256)
  kn_atomic_rds(res, out)
  kn_run_complete(out)
  cat(sprintf("%s: %.0f s, %.0f MB, %d snapshots, %d thinnings, %d extinct days, first invalid day %s%s\n", t$population_id, seconds,
              res$peak_memory_mb, length(run$snapshots), nrow(run$passages), length(run$missing_days), format(st$first_invalid),
              if (chk$old_path) " (old path, no rule)" else ""))
}
