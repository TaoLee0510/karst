# kn_ua_s2a_units_Ver2.R -- Ver2 after the audit of step 2A.3 (log/UA_2A.3_audit_B.md: M2, S1, S5). The unit step of line UA, stage 2A-1 (design/D_UA_STAGE2A_r3.md 6): one record per data set with, per arm, engine and day, the log score, the Fig. 2d distances, W1, the
# per-major error, the start share and the lost mass, and K_h in both versions per arm. A new file of step 2A.2 part B. Scores are measured by ka4u_units_of() of the audited units library; the
# stored K0, N and T must equal the stored unit record (1e-12). The step prints row ids and counts by set, arm and status, never a value.
#
#   Rscript R/kn_ua_s2a_units_Ver2.R TABLE TASK          TABLE = tasks_ua_s2a_units.tsv of ROOT/tables
#   Rscript R/kn_ua_s2a_units_Ver2.R --code-hash
# Environment: KN_UA_S2A_OUT = <study>/results_hpc/ua/ua_s2a_<date> (the only write root), KN_UA_S2A_TAG (u followed by digits), KN_SUPERSEDE refused. Not part of the timing batch.
# Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

# The mean over the majors with starting cells of |forecast share - true share| (spec 6). `q`: the forecast (named shares; a major that is not named has share 0); true share = count / all cells.
kub_major_error <- function(majors, q, truth_on_U, truth_cells) {
  if (!length(majors) || is.null(q)) return(NA_real_)
  mean(abs(kn_e2_on(q, majors) - kn_e2_on(truth_on_U, majors) / truth_cells))
}
# The majors of a bundle that hold starting cells.
kub_majors <- function(bundle) if (is.null(bundle$nodes)) character(0) else bundle$nodes$k[bundle$nodes$major & bundle$nodes$on_p0]

# The readings 1, 2, 4 and 5 of spec part 4, from the bundle and the neutral map only. On the nodes of the map (R_d), weighted by the starting cells: the mean value at both levels over f0 of the
# neutral map; the share of nodes and of starting cells with a value of 0 or less at mean_g0; the share of starting cells above 1 per day at both levels. NA where there is no node, map or cell.
kub_levels <- function(bundle, nmap) {
  out <- data.frame(ratio_g0 = NA_real_, ratio_m = NA_real_, node_le0_g0 = NA_real_, cell_le0_g0 = NA_real_, cell_gt1_g0 = NA_real_, cell_gt1_m = NA_real_)
  if (is.null(bundle$nodes)) return(out)
  n <- bundle$nodes[bundle$nodes$on_rd, , drop = FALSE]
  if (!nrow(n)) return(out)
  out$node_le0_g0 <- mean(n$mean_g0 <= 0)
  p <- n$cells_p0
  if (!(sum(p) > 0)) return(out)
  share <- function(x) sum(p[x]) / sum(p)
  out$cell_le0_g0 <- share(n$mean_g0 <= 0); out$cell_gt1_g0 <- share(n$mean_g0 > 1); out$cell_gt1_m <- share(n$mean_model > 1)
  if (!is.null(nmap)) {
    f0 <- kus_f0(nmap)
    out$ratio_g0 <- sum(p * n$mean_g0) / sum(p) / f0; out$ratio_m <- sum(p * n$mean_model) / sum(p) / f0
  }
  out
}

# The first five runs of a 20-run record as a record of its own (V2: q5 of spec 5.4).
kub_first5 <- function(rec, horizons = KR2$horizons) {
  if (is.null(rec$replicates)) return(rec)
  if (length(rec$replicates) != 20L) kua2_defect("a 20-run record does not hold 20 runs")
  hz <- as.character(horizons)
  reps <- rec$replicates[1:5]
  q <- stats::setNames(vector("list", length(hz)), hz)
  for (h in hz) q[h] <- list(kn_e2_replicate_mean(lapply(reps, function(r) r[[h]])))
  rec$replicates <- reps; rec$q <- q
  rec$status <- vapply(hz, function(h) if (is.null(q[[h]])) sprintf("no positive population at %s (every replicate extinct)", h) else "ok", "")
  rec
}

# The rows (one per day) of one record. `scored`, `target`, `no_target` as ka4u_units_of() takes them. A record that fails fm_check_run() is not measured: fm_ok FALSE, no value.
kub_rows <- function(rec, target, scored, no_target, majors) {
  hz <- KE4$horizons
  blank <- function(status, fm_ok) {
    u <- ka4u_units_blank(unname(scored), status)
    data.frame(horizon = u$horizon, scored = u$scored, status = u$status, log_score = NA_real_, d_base = NA_real_, pred0 = NA_real_, w1 = NA_real_, per_major = NA_real_,
               start_share = NA_real_, lost = NA_real_, fm_ok = fm_ok, stringsAsFactors = FALSE)
  }
  if (is.null(rec)) return(blank("missing", NA))
  r2 <- rec; r2$variant <- "none"
  if (!is.null(target) && nzchar(ke4_run_defect(r2, target$U))) return(blank("record fails fm_check_run", FALSE))
  u <- ka4u_units_of(r2, target, scored, no_target)
  out <- data.frame(horizon = u$horizon, scored = u$scored, status = u$status, log_score = u$log_score, d_base = u$base, pred0 = u$pred0, w1 = u$wasserstein_pred,
                    per_major = NA_real_, start_share = as.numeric(rec$start_share %||% NA_real_), lost = NA_real_, fm_ok = TRUE, stringsAsFactors = FALSE)
  for (i in seq_along(hz)) {
    h <- as.character(hz[i])
    if (!is.null(rec$extra$lost) && h %in% names(rec$extra$lost)) out$lost[i] <- unname(rec$extra$lost[h])
    if (identical(out$status[i], "ok") && !is.null(target)) {
      th <- target$horizons[[h]]
      out$per_major[i] <- kub_major_error(majors, rec$q[[h]], th$truth_on_U, th$truth_cells)
    }
  }
  out
}

# K_h of one arm (spec 6): its map with the map values and with max(value, 0); for F1 arms also on the nodes of K0m's map (R_d) and on the added nodes apart. NULL without a map or a target.
kub_kh <- function(arm, map, rd, target, scored) {
  if (is.null(map) || is.null(target)) return(NULL)
  f <- stats::setNames(as.numeric(target$ref_set$fitness), as.character(target$ref_set$karyotype))
  parts <- list(all = map)
  if (startsWith(arm, "F1")) { on <- as.character(map$k) %in% rd; parts$common <- map[on, , drop = FALSE]; parts$added <- map[!on, , drop = FALSE] }
  clamp <- function(m) { m$mean <- pmax(m$mean, 0); m }
  hz <- names(scored)[scored %in% TRUE]
  do.call(rbind, lapply(hz, function(h) {
    x <- target$horizons[[h]]
    do.call(rbind, lapply(c("map", "clamp"), function(v) do.call(rbind, lapply(names(parts), function(n) {
      m <- if (v == "clamp") clamp(parts[[n]]) else parts[[n]]
      z <- kus_kh_map(m, x$truth_on_U, x$truth_cells, f, as.numeric(h))
      data.frame(arm = arm, horizon = as.numeric(h), version = v, nodes = n, n_S = z$n_S, C = z$C, Kh = z$Kh, Kh_eq = z$Kh_eq, n_nofinite = z$n_nofinite, stringsAsFactors = FALSE)
    }))))
  }))
}

# The same map (karyotypes, order and values; values to 1e-10), for an arm that has a record on both engines.
kub_same_map <- function(a, b) {
  if (is.null(a) || is.null(b)) return(is.null(a) && is.null(b))
  identical(as.character(a$k), as.character(b$k)) && all(abs(a$mean - b$mean) <= 1e-10)
}

# A record of this label that another step made: unchanged since its run record, of its place and of the running code. NULL when absent.
kub_read_new <- function(f, row, arm, engine, fc_hash, want_sources) {
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NULL)
  x <- kua2_read_done(f)
  r <- x$rec
  if (!identical(r$format, KUA2$format_fc) || !identical(as.character(r$dataset_id), as.character(row$dataset_id)) || !identical(r$ua_arm, arm) || !identical(r$ua_engine, engine))
    kua2_defect(paste("a forecast record is not the one of its place:", basename(f)))
  if (!identical(r$code_hash, fc_hash)) kua2_defect(paste("a forecast record was made with another code version:", basename(f)))
  for (s in names(want_sources)) if (!identical(as.character(r$sources$sha256[r$sources$role == s]), as.character(want_sources[[s]])))
    kua2_defect(sprintf("a forecast record was made from another %s than the one in force: %s", s, basename(f)))
  x
}
# A record of the gap experiment (Kfill) or of stage 1 (Ng0): unchanged since its run record, of its data set, made from the table's records, at the data set's rate, seeds and settings.
kub_read_old <- function(f, row, member, want_sources, k_build) {
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NULL)
  x <- kua2_read_done(f)
  r <- x$rec
  if (!identical(as.character(r$dataset_id), as.character(row$dataset_id)) || !identical(as.character(r$member), member)) kua2_defect(paste("a stored record is not the one of its place:", basename(f)))
  for (s in names(want_sources)) if (!identical(as.character(r$sources$sha256[r$sources$role == s]), as.character(want_sources[[s]])))
    kua2_defect(sprintf("a stored record was made from another %s record than the table names: %s", s, basename(f)))
  if (!is.null(r$engine)) {
    bad <- ka4u_abs_b(r, as.character(row$dataset_id), row$beta_own)
    if (!is.null(k_build) && !identical(r$engine$build$build_id, k_build)) bad <- c(bad, "engine build")
    if (length(bad)) kua2_defect(sprintf("%s is of another rate, seed, engine setting or build: %s", basename(f), paste(bad, collapse = ", ")))
  }
  x
}

# One data set. `ctx`: study, root, tag, gap_root, s1_root, manifest_sha, code_hash, fc_hash, fit_hash. Returns the unit record.
kub_unit_record <- function(row, ctx) {
  study <- ctx$study; root <- ctx$root; d <- row$dataset_id
  su <- kus_stored_unit(study, row$unit_root, row$rate_id, row$unit_row_id, row$unit_sha)
  stm <- su$arm$members
  tg <- kus_read_target(study, row$target_root, row$rate_id, d)
  th <- if (is.null(tg$target)) NULL else ke4_target_horizons(tg$target)
  if (!is.null(th)) fm_check_target(th$target)
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored

  B <- kua2_read_done(kua2_bundle_file(root, row$rate_id, d))
  bundle <- B$rec
  if (!identical(bundle$format, KUA2$format_bundle) || !identical(as.character(bundle$dataset_id), as.character(d))) kua2_defect("the bundle is not the one of this data set")
  if (!identical(bundle$code_hash, ctx$fit_hash)) kua2_defect("the bundle was made with another code version")
  if (!identical(as.character(bundle$sources$sha256[bundle$sources$role == "K0"]), as.character(row$k_sha))) kua2_defect("the bundle was made from another K0 record than the table names")
  majors <- kub_majors(bundle)
  rd <- if (is.null(bundle$nodes)) character(0) else bundle$nodes$k[bundle$nodes$on_rd]

  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, d, row$k_sha)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, d)
  if (!identical(K$data_sha, ds$sha)) kua2_defect("the data set is not the one that the K0 record was made from")
  k_build <- K$rec$engine$build$build_id
  t_done <- row$t_done == "yes"
  M <- kub_members(row$pilot_set, t_done, row$timing == "yes")
  inputs <- c(stored_units = row$unit_sha, target = tg$sha, bundle = B$sha)
  members <- list(); state <- list(); maps <- list(); worst <- numeric(0); det_lib <- character(0); recs <- list()
  add <- function(arm, engine, rows, completed, run_status, message, n_map_out = NA_integer_) {
    key <- paste(arm, engine, sep = "@")
    members[[key]] <<- cbind(data.frame(member = key, arm = arm, engine = engine, stringsAsFactors = FALSE), rows)
    state[[key]] <<- data.frame(arm = arm, engine = engine, completed = completed, run_status = run_status, message = message, n_map_out = n_map_out, stringsAsFactors = FALSE)
  }
  for (i in seq_len(nrow(M))) {
    arm <- M$arm[i]; engine <- M$engine[i]; source <- M$source[i]; key <- paste(arm, engine, sep = "@")
    f <- kub_member_file(arm, engine, source, row, root, ctx$gap_root, ctx$s1_root, study)
    x <- switch(source,
      stored = {
        id <- c(K0 = row$k_id, N = row$n_id, T = row$t_id)[[arm]]; sha <- c(K0 = row$k_sha, N = row$n_sha, T = row$t_sha)[[arm]]
        spec <- switch(arm, K0 = list(row$k_root, "karst"), N = list(row$n_root, "ref_neutral"), T = list(row$t_root, "ref_true_landscape"))
        z <- kl2g_read_record(spec[[1L]], study, spec[[2L]], row$rate_id, id, d, sha)
        if (!identical(z$data_sha, ds$sha)) kua2_defect(sprintf("the data set is not the one that the %s record was made from", arm))
        z
      },
      new = kub_read_new(f, row, arm, engine, ctx$fc_hash, c(bundle = B$sha, K0 = row$k_sha, if (arm == "T") c(T = row$t_sha) else if (arm %in% KUA2$reference_arms) c(N = row$n_sha))),
      gap = kub_read_old(f, row, "Kfill", c(K = row$k_sha), k_build),
      s1 = kub_read_old(f, row, "Ng0", c(K = row$k_sha, N = row$n_sha), k_build))
    if (is.null(x)) { add(arm, engine, kub_rows(NULL, th$target, scored, tg$no_target, majors), FALSE, NA_character_, ""); next }
    rec <- x$rec; inputs[[key]] <- x$sha
    if (source == "gap" && !is.null(rec$map) && length(setdiff(names(bundle$parent), rd)) && !isTRUE(kl2g_fill(kua2_rd_map(bundle, "mean_g0"), bundle$parent) > 0)) {
      # spec 3: a constant that is not above 0 is a recorded outcome; the gap experiment ran it
      rec[c("map", "engine", "replicates", "q")] <- list(NULL)
      rec$status[] <- KUA2$not_positive; rec$run_status <- "error"; rec$message <- KUA2$not_positive
    }
    recs[[key]] <- rec
    if (source == "new" && engine == "det" && !is.null(rec$engine)) det_lib <- unique(c(det_lib, rec$engine$build$det_lib_sha256))
    if (source == "new" && engine != "det" && !is.null(rec$engine) && !is.null(k_build) && !identical(rec$engine$build$build_id, k_build)) kua2_defect(paste("check (d): another engine build in", basename(f)))
    rows <- kub_rows(rec, th$target, scored, tg$no_target, majors)
    if (source == "stored") {
      stored <- stm[stm$member == c(K0 = "K0", N = "N", T = "T")[[arm]], , drop = FALSE]
      u <- ka4u_units_of(within(rec, variant <- "none"), th$target, scored, tg$no_target)
      worst[[arm]] <- kus_compare_stored(u, stored, paste(d, arm))
    }
    # spec 5.2 of stage 1: a map node outside the target's U is counted; forecast mass there is what makes a unit not measured
    n_out <- if (is.null(rec$map) || is.null(th$target)) NA_integer_ else sum(!(as.character(rec$map$k) %in% as.character(th$target$U)))
    add(arm, engine, rows, TRUE, rec$run_status %||% NA_character_, rec$message %||% "", n_out)
    if (engine != "abm20") {
      if (!is.null(maps[[arm]]) && !is.null(rec$map) && !kub_same_map(maps[[arm]], rec$map)) kua2_defect(sprintf("%s: arm %s has another map on the two engines", d, arm))
      if (!is.null(rec$map)) maps[[arm]] <- rec$map
    }
  }
  # a level that is not above 0 is the same outcome on both engines
  for (arm in unique(M$arm)) {
    a <- recs[[paste0(arm, "@abm5")]]; b <- recs[[paste0(arm, "@det")]]
    if (!is.null(a) && !is.null(b) && identical(a$message, KUA2$not_positive) != identical(b$message, KUA2$not_positive))
      kua2_defect(sprintf("%s: arm %s is recorded as '%s' on one engine only", d, arm, KUA2$not_positive))
  }
  # the 20 runs: the first five are the stored K0 (K0) or the 5-run record (K0m), bit for bit; they enter as the engine abm20first5
  if (row$timing == "yes") for (arm in KUB$v2_maps) {
    x20 <- recs[[paste0(arm, "@abm20")]]
    if (is.null(x20)) next
    five <- if (arm == "K0") K$rec$replicates else recs[["K0m@abm5"]]$replicates
    if (!is.null(five) && !identical(x20$replicates[seq_along(five)], five)) kua2_defect(sprintf("%s: the first five of the 20 runs of %s are not the 5-run record", d, arm))
    add(arm, "abm20first5", kub_rows(kub_first5(x20), th$target, scored, tg$no_target, majors), TRUE, x20$run_status, x20$message)
  }
  members <- do.call(rbind, members); rownames(members) <- NULL
  state <- do.call(rbind, state); rownames(state) <- NULL
  kh <- do.call(rbind, lapply(names(maps), function(a) kub_kh(a, maps[[a]], rd, th$target, scored)))
  tv <- if ("truth_valid" %in% names(stm)) { k0 <- stm[stm$member == "K0", ]; stats::setNames(as.logical(k0$truth_valid), as.character(k0$horizon)) } else NULL
  list(format = KUB$format_units, dataset_id = d, rate_id = row$rate_id, ua_group = row$ua_group, pilot_set = row$pilot_set, timing = row$timing,
       main_set = if (is.na(row$main_set)) row$group else row$main_set, group = row$group, level = row$level, event = row$event, seeds = row$seeds, generator = row$generator,
       base_seed = row$base_seed, condition_id = row$condition_id, design_id = row$design_id, members = members, state = state, truth_valid = tv, kh = kh,
       n_major = length(majors), levels = kub_levels(bundle, recs[["N@abm5"]]$map), k_build = k_build %||% NA_character_, det_lib = det_lib, max_diff_stored = worst, inputs = inputs, manifest_sha = ctx$manifest_sha, code_hash = ctx$code_hash)
}

# The context of the unit step of a label.
kub_units_ctx <- function(study, root, tag) {
  m <- kub_manifest(root)
  list(study = study, root = root, tag = tag, gap_root = kub_man_value(m, "gap_root"), s1_root = kub_man_value(m, "s1_root"),
       manifest_sha = kn_run2_sha256(file.path(root, "tables", KUB$manifest)), code_hash = kub_code_hash(study, "units"), fc_hash = kub_fc_hash(study), fit_hash = kub_fit_hash(study))
}

kub_units_task <- function(study, root, tag, table_file, task_no) {
  if (!grepl("^u[0-9]+$", tag)) kua2_defect("KN_UA_S2A_TAG must be u followed by digits")
  table_file <- kl2g_abs(table_file, study)
  if (!identical(table_file, file.path(root, "tables", "tasks_ua_s2a_units.tsv"))) kua2_defect("refused: the units table must be the one of this label folder")
  ctx <- kub_units_ctx(study, root, tag)
  tab <- kl2g_read_table(table_file)
  rows <- tab[tab$task == task_no, , drop = FALSE]
  if (!nrow(rows)) kua2_defect(sprintf("task %d has no development row in the units table", task_no))
  counts <- list()
  for (i in seq_len(nrow(rows))) {
    row <- as.list(rows[i, ])
    if (row$kind != "units" || row$purpose != KUB$purpose_units || row$row_id != kub_units_row_id(row$dataset_id)) kua2_defect(paste("not a units row of stage 2A-1:", row$row_id))
    out <- kub_units_file(root, tag, row$rate_id, row$dataset_id)
    kua2_assert_out(out, root)
    t0 <- proc.time()[["elapsed"]]
    rec <- kub_unit_record(row, ctx)
    cmp <- c(code_hash = ctx$code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
             manifest = ctx$manifest_sha, stats::setNames(rec$inputs, paste0("input_sha256:", names(rec$inputs))))
    info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "units", memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                               R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                  data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
    dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
    if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); next }
    kn_run2_atomic_rds(rec, out)
    kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", proc.time()[["elapsed"]] - t0), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()),
                                       result_sha256 = kn_run2_sha256(out)))
    counts[[length(counts) + 1L]] <- data.frame(set = rec$pilot_set, arm = rec$state$arm, engine = rec$state$engine,
                                               status = ifelse(!rec$state$completed, "absent", ifelse(is.na(rec$state$run_status), "no status", rec$state$run_status)), stringsAsFactors = FALSE)
    cat(sprintf("%s: ok\n", row$row_id))
  }
  if (length(counts)) {
    x <- do.call(rbind, counts)
    z <- as.data.frame(table(x$set, x$arm, x$engine, x$status), stringsAsFactors = FALSE); names(z) <- c("set", "arm", "engine", "status", "n")
    cat("## records by set, arm, engine and status\n"); print(z[z$n > 0, ], row.names = FALSE)
  }
  cat(sprintf("task %d: %d data set(s); code hash %s\n", task_no, nrow(rows), ctx$code_hash))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2a_units_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R"))
  kub_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  if (identical(args, "--code-hash")) { cat(kub_code_hash(KN_STUDY, "units"), "\n", sep = ""); quit(status = 0L) }
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_s2a_units_Ver2.R TABLE TASK | --code-hash", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  r <- tryCatch({
    root <- kub_root(KN_STUDY, Sys.getenv("KN_UA_S2A_OUT", ""))
    kub_guard_on(KN_STUDY)
    kub_units_task(KN_STUDY, root, Sys.getenv("KN_UA_S2A_TAG", ""), args[[1L]], as.integer(args[[2L]]))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2a_units_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
