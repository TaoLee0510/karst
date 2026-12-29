# kn_ua_2a2_units_Ver2.R -- from R/kn_ua_2a2_units.R (sha256 78b31b66d34a6647c61fb6a64372e29e59ac116e832ef2999ab4c24d2048b934), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: the message of a failed
# distance call stays in the record, column d_error of `members` (S1); at the default rate a data set whose bundle of a fit is absent is read without it, so that the scoring can list the absent
# bundles (S2; a forecast record of that fit that is there all the same stops); the library sourced is R/kn_ua_2a2_b_lib_Ver2.R.
# kn_ua_2a2_units -- the unit step of line UA, stage 2A-2 (design/D_UA_STAGE2A2_r4.md 2.4, 9, 10.3, 10.5): one record per data set and task, every arm with one program: per arm, engine and day the
# log score, the per-major error, the start share, the lost mass and the six distances with a seeded Wasserstein call; K_h per arm; F-a per data set; in the default-rate mode also the map accuracy.
# A new file of step 2A.9 part B, after R/kn_ua_s2a_units_Ver2.R (named in results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt; not sourced). The step prints row ids and counts, never a value.
#
#   Rscript R/kn_ua_2a2_units_Ver2.R TABLE TASK          TABLE = tasks_ua_s2a2_units[_<mode>].tsv of ROOT/tables
# Environment: KN_UA_S2A2_OUT = <study>/results_hpc/ua/ua_s2a2_<date> (the only write root), KN_UA_S2A2_TAG (u followed by digits), KN_SUPERSEDE refused. Stage 2A-1 is read only.
# Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

# The mean over the majors with starting cells of |forecast share - true share| (as 2A-1).
kub22_major_error <- function(majors, q, truth_on_U, truth_cells) {
  if (!length(majors) || is.null(q)) return(NA_real_)
  mean(abs(kn_e2_on(q, majors) - kn_e2_on(truth_on_U, majors) / truth_cells))
}

KUB22_DIST <- c("d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score")

# The rows (one per day) of one record. `scored`, `target`, `no_target` as ka4u_units_of() takes them; `key_arm`, `engine`: the words of the seed keys of the distances. A record that fails
# fm_check_run is not measured. The log score is that of ka4u_units_of(); its own distance calls are replaced by NA (they are made here, seeded).
kub22_rows <- function(rec, target, scored, no_target, majors, dataset_id, key_arm, engine) {
  hz <- KE4$horizons
  frame <- function(u, fm_ok, ls) {
    out <- data.frame(horizon = u$horizon, scored = u$scored, status = u$status, log_score = ls, per_major = NA_real_, start_share = NA_real_, lost = NA_real_, n_live = NA_integer_,
                      n_draw = NA_integer_, fm_ok = fm_ok, stringsAsFactors = FALSE)
    for (q in KUB22_DIST) out[[q]] <- NA_real_
    out$d_error <- NA_character_
    out
  }
  blank <- function(status, fm_ok) frame(ka4u_units_blank(unname(scored), status), fm_ok, NA_real_)
  if (is.null(rec)) return(blank("missing", NA))
  r2 <- rec; r2$variant <- "none"
  if (!is.null(target) && nzchar(ke4_run_defect(r2, target$U))) return(blank("record fails fm_check_run", FALSE))
  u <- ka4u_units_of(r2, target, scored, no_target, w1 = function(...) NA_real_)
  out <- frame(u, TRUE, u$log_score)
  out$start_share <- as.numeric(if (is.null(rec$start_share)) NA_real_ else rec$start_share)
  draws <- !is.null(rec$extra$draws)
  if (draws) out$n_draw <- as.integer(rec$extra$draws$n)
  for (i in seq_along(hz)) {
    h <- as.character(hz[i])
    if (!is.null(rec$extra$lost) && h %in% names(rec$extra$lost)) out$lost[i] <- unname(rec$extra$lost[h])
    if (draws) out$n_live[i] <- if (!is.null(rec$extra$n_live)) as.integer(unname(rec$extra$n_live[h])) else
      as.integer(sum(vapply(rec$replicates, function(r) !is.null(r[[h]]) && sum(r[[h]]) > 0, NA)))
    if (!identical(out$status[i], "ok") || is.null(target)) next
    th <- target$horizons[[h]]
    q <- rec$q[[h]]
    out$per_major[i] <- kub22_major_error(majors, q, th$truth_on_U, th$truth_cells)
    d <- tryCatch(kua22_distances(dataset_id, hz[i], key_arm, engine, target$parent, rec$x0, q, th$draw), error = function(e) {
      if (grepl(KR2$resource_error, conditionMessage(e), ignore.case = TRUE) || inherits(e, "kn_run2_fail")) stop(e)
      out$d_error[i] <<- kn_run2_clean(conditionMessage(e))
      NULL })
    if (!is.null(d)) for (j in seq_along(KUB22_DIST)) out[[KUB22_DIST[j]]][i] <- unname(d[j])
  }
  out
}

# K_h of one arm (r3 6; spec 3.4): its map with the map values and with max(value, 0); for draws the effective rates of the record in their place. Arms of F1 maps (every node of the bundle) also on
# the nodes of R_d and on the added nodes apart. NULL without a map or a target.
kub22_kh <- function(arm, base, map, effective, rd, target, scored) {
  if (is.null(map) || is.null(target)) return(NULL)
  f <- stats::setNames(as.numeric(target$ref_set$fitness), as.character(target$ref_set$karyotype))
  hz <- names(scored)[scored %in% TRUE]
  do.call(rbind, lapply(hz, function(h) {
    x <- target$horizons[[h]]
    do.call(rbind, lapply(c("map", "clamp"), function(v) {
      m <- map
      if (!is.null(effective)) m$mean <- effective[[paste0(if (v == "map") "eff" else "acted", h)]][match(as.character(m$k), effective$k)]
      else if (v == "clamp") m$mean <- pmax(m$mean, 0)
      parts <- list(all = m)
      if (startsWith(base, "F1")) { on <- as.character(m$k) %in% rd; parts$common <- m[on, , drop = FALSE]; parts$added <- m[!on, , drop = FALSE] }
      do.call(rbind, lapply(names(parts), function(n) {
        z <- kus_kh_map(parts[[n]], x$truth_on_U, x$truth_cells, f, as.numeric(h))
        data.frame(arm = arm, horizon = as.numeric(h), version = v, nodes = n, n_S = z$n_S, C = z$C, Kh = z$Kh, Kh_eq = z$Kh_eq, n_nofinite = z$n_nofinite, stringsAsFactors = FALSE)
      }))
    }))
  }))
}

# ---- F-a: error of the map (spec 2.4) ----------------------------------------------------------------------------------------------------------

# `truth_nodes`: the node table of the truth object. Per branch the table is cut to benchmark nodes on the branch's map with a finite rate FIRST; the weights of km_reference_weights are formed on the
# cut table and km_whole_landscape() is called with it. Returns one row per branch, arm (X, X-z, the settings), node set (all; on branch 2 also added) and distance. A distance with fewer than
# rules$min_nodes nodes has no value. A data set where X-z equals the all-zero prediction stops the task.
kub22_fa <- function(bundle, truth_nodes, rules = km_rules) {
  if (is.null(bundle$nodes)) return(NULL)
  out <- list()
  for (branch in 1:2) {
    base <- names(KUA22$branch_of)[KUA22$branch_of == branch]
    idx <- kua22_branch_idx(bundle, branch)
    keys <- as.character(bundle$nodes$k[idx])
    cut <- truth_nodes[truth_nodes$in_benchmark & truth_nodes$karyotype %in% keys & is.finite(truth_nodes$rate), , drop = FALSE]
    added <- !(cut$karyotype %in% as.character(bundle$nodes$k[bundle$nodes$on_rd]))
    w <- if (nrow(cut) && any(cut$distance == 0L)) km_reference_weights(cut) else NULL
    settings <- c("", "-z", paste0("-z.", KUB22$settings))
    for (s in settings) {
      arm <- paste0(base, s)
      f <- if (s == "") bundle$nodes$mean_model[idx] else {
        sh <- kua22_shrink_bundle(bundle, idx, kua22_arm(arm)$shrink)
        if (is.null(sh)) NULL else sh$value
      }
      row <- function(set, distance, n, rmse) out[[length(out) + 1L]] <<- data.frame(branch = branch, arm = arm, nodes = set, distance = distance, n_nodes = as.integer(n), rmse = rmse, stringsAsFactors = FALSE)
      if (is.null(f) || is.null(w)) { for (d in rules$distances) row("all", d, 0L, NA_real_); next }
      r <- bundle$nodes$v[idx] * f - bundle$F
      wl <- km_whole_landscape(cut, data.frame(karyotype = keys, fitness = r, sd = NA_real_, stringsAsFactors = FALSE), rules)
      p <- r[match(cut$karyotype, keys)]
      pred <- p - sum((w * p)[w > 0])
      if (s == "-z" && all(abs(pred) <= 1e-12)) kua2_defect("F-a: X-z equals the all-zero prediction (spec 2.4): stop")
      err <- pred - (cut$rate - sum(w * cut$rate))
      for (i in seq_along(rules$distances)) {
        d <- rules$distances[i]
        row("all", d, wl$n_nodes[i], wl$rmse[i])
        k <- cut$distance == d
        mine <- if (sum(k) >= rules$min_nodes) sqrt(mean(err[k]^2)) else NA_real_
        if (!isTRUE(all.equal(mine, wl$rmse[i], tolerance = 1e-12))) kua2_defect("F-a: the centred errors do not give the error of km_whole_landscape")
        if (branch == 2L) { a <- k & added; row("added", d, sum(a), if (sum(a) >= rules$min_nodes) sqrt(mean(err[a]^2)) else NA_real_) }
      }
    }
  }
  kub22_bind(out)
}
# The valid truth of a landscape reading (D_UA_STAGE1_r4.md part 6): own = the flag of the truth object joined with the labelled cells; coupled = the flag of the truth object.
kub22_land_valid <- function(truth, row, cells) {
  v <- truth$truth_valid %in% TRUE
  if (identical(row$coupled, "yes")) return(v)
  if (is.null(cells)) kua2_defect("the labelled cells are needed for the valid truth of an own landscape")
  j <- kd4_join_truth_cells(data.frame(condition_id = row$condition_id, design_id = row$design_id, generator = row$generator, rate_level = row$rate_id, truth_valid = v, stringsAsFactors = FALSE), cells)
  j$truth_valid
}
# The readings of the map accuracy (spec 9): error by distance, R-large, R-small, by the functions of R/kn_measures.R, on the fit's own predictions on the nodes of its map (R_d).
kub22_map_acc <- function(bundle, truth, fit) {
  if (is.null(bundle$nodes)) return(NULL)
  n <- bundle$nodes[bundle$nodes$on_rd, , drop = FALSE]
  m <- km_fit_measures(truth, data.frame(karyotype = as.character(n$k), fitness = n$r, sd = NA_real_, stringsAsFactors = FALSE))
  cols <- grep("^(rmse_d[0-2]|r_small|r_large_[A-Za-z0-9]+)$", names(m), value = TRUE)
  cols <- cols[!grepl("^r_large_dom", cols)]
  data.frame(fit = fit, quantity = cols, value = unlist(m[1L, cols], use.names = FALSE), stringsAsFactors = FALSE)
}

# ---- one data set ------------------------------------------------------------------------------------------------------------------------------

# The record of a member: list(rec, sha) or NULL (a new record that is not there). Stored records must be the files of the table step.
kub22_member_record <- function(m, row, ctx, bundle_sha) {
  study <- ctx$study; d <- row$dataset_id; rate <- row$rate_id
  arm <- m$arm; engine <- m$engine; fit <- m$fit
  used <- kub22_reused_of(ctx$reuse, d, paste(arm, engine, m$source, sep = "@"))
  if (m$source == "earlier") {
    cols <- if (fit == "true") c(K0 = "k", N = "n", T = "t")[[arm]] else c(K0 = "def_k", N = "def_n", T = "def_t")[[arm]]
    method <- c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[arm]]
    x <- kl2g_read_record(row[[paste0(cols, "_root")]], study, method, rate, row[[paste0(cols, "_id")]], d, row[[paste0(cols, "_sha")]])
    return(list(rec = x$rec, sha = x$sha))
  }
  if (m$source == "s2a") {
    f <- kua2_fc_file(ctx$in_root, arm, engine, rate, d)
    x <- kua2_read_done(f)
    if (!identical(x$sha, used)) kua2_defect(paste("a record of 2A-1 differs from the one of the table step:", basename(f)))
    if (!identical(as.character(x$rec$dataset_id), as.character(d)) || !identical(x$rec$ua_arm, arm) || !identical(x$rec$ua_engine, engine)) kua2_defect(paste("a record of 2A-1 is not the one of its place:", basename(f)))
    return(x)
  }
  if (m$source != "new") kua2_defect(paste("unknown source of a member:", m$source))
  f <- kua22_fc_file(ctx$root, arm, engine, rate, d, fit)
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NULL)
  x <- kua2_read_done(f)
  r <- x$rec
  if (!identical(r$format, KUA22$format_fc) || !identical(as.character(r$dataset_id), as.character(d)) || !identical(r$ua_arm, arm) || !identical(r$ua_engine, engine) || !identical(r$ua_fit, fit))
    kua2_defect(paste("a forecast record is not the one of its place:", basename(f)))
  if (!identical(r$code_hash, ctx$fc_hash)) kua2_defect(paste("a forecast record was made with another code version:", basename(f)))
  if (is.null(bundle_sha[[fit]])) kua2_defect(paste("a forecast record exists without the bundle of its fit:", basename(f)))
  want <- c(bundle = bundle_sha[[fit]], K0 = as.character(if (fit == "true") row$k_sha else row$def_k_sha))
  for (s in names(want)) if (!identical(as.character(r$sources$sha256[r$sources$role == s]), want[[s]]))
    kua2_defect(sprintf("a forecast record was made from another %s than the one in force: %s", s, basename(f)))
  x
}
kub22_reused_of <- function(reuse, d, role) { s <- reuse$sha256[reuse$dataset_id == d & reuse$role == role]; if (length(s) == 1L) s else NA_character_ }

kub22_unit_record <- function(row, ctx) {
  study <- ctx$study; d <- row$dataset_id; rate <- row$rate_id; mode <- row$unit_mode
  inputs <- character(0)
  used <- function(role, f) {
    want <- kub22_reused_of(ctx$reuse, d, role)
    if (is.na(want)) kua2_defect(sprintf("the table step names no %s file of %s", role, d))
    if (!file.exists(f) || !identical(kn_run2_sha256(f), want)) kua2_defect(sprintf("the %s file of %s differs from the one of the table step", role, d))
    inputs[[role]] <<- want
    f
  }
  s1 <- ctx$reuse$file[ctx$reuse$dataset_id == d & ctx$reuse$role == "unit_2a1"]
  U <- readRDS(used("unit_2a1", file.path(study, s1)))
  tg <- kus_read_target(study, row$target_root, rate, d)
  if (!is.null(tg$target)) inputs[["target"]] <- kub22_reused_of(ctx$reuse, d, "target")
  if (!is.null(tg$target) && !identical(tg$sha, unname(inputs[["target"]]))) kua2_defect(paste("the target record differs from the one of the table step:", d))
  th <- if (is.null(tg$target)) NULL else ke4_target_horizons(tg$target)
  if (!is.null(th)) fm_check_target(th$target)
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored

  M <- kub22_members(row$members)
  # the bundle of every fit that a member was made with
  bundles <- list(); bundle_sha <- list()
  read_bundle <- function(fit) {
    if (fit == "true") {
      f <- used("bundle", kua2_bundle_file(ctx$in_root, rate, d))
      B <- readRDS(f); sha <- unname(inputs[["bundle"]])
      if (!identical(B$format, KUA2$format_bundle)) kua2_defect("the bundle is not one of 2A-1")
      K <- row$k_sha
    } else {
      f <- kua22_bundle_file(ctx$in_root, ctx$root, fit, rate, d)
      if (mode == "default" && !(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(invisible())      # listed as absent by the scoring (S2)
      x <- kua2_read_done(f); B <- x$rec; sha <- x$sha
      if (!identical(B$format, KUA22$format_bundle) || !identical(B$ua_fit, fit)) kua2_defect("the bundle is not the one of its fit")
      if (!identical(B$code_hash, ctx$fit_hash)) kua2_defect("the bundle was made with another code version")
      inputs[[paste0("bundle+", fit)]] <<- sha
      K <- row$def_k_sha
    }
    if (!identical(as.character(B$dataset_id), as.character(d))) kua2_defect("the bundle is not the one of this data set")
    if (!identical(as.character(B$sources$sha256[B$sources$role == "K0"]), as.character(K))) kua2_defect("the bundle was made from another K0 record than the table names")
    bundles[[fit]] <<- B; bundle_sha[[fit]] <<- sha
  }
  for (fit in unique(c(if (mode == "default") "default" else "true", M$fit))) read_bundle(fit)
  bundle <- bundles[[if (mode == "default") "default" else "true"]]
  nodes <- bundle$nodes
  majors <- if (is.null(nodes)) character(0) else nodes$k[nodes$major & nodes$on_p0]
  rd <- if (is.null(nodes)) character(0) else nodes$k[nodes$on_rd]

  members <- list(); state <- list(); maps <- list(); eff <- list(); base_of <- list(); det_lib <- character(0)
  for (i in seq_len(nrow(M))) {
    m <- as.list(M[i, ])
    name <- kub22_arm_name(m$arm, m$fit); key <- paste(name, m$engine, sep = "@")
    x <- kub22_member_record(m, row, ctx, bundle_sha)
    rows <- kub22_rows(x$rec, th$target, scored, tg$no_target, majors, d, m$arm, m$engine)
    members[[key]] <- cbind(data.frame(member = key, arm = name, engine = m$engine, fit = m$fit, stringsAsFactors = FALSE), rows)
    rec <- x$rec
    n_out <- if (is.null(rec$map) || is.null(th$target)) NA_integer_ else sum(!(as.character(rec$map$k) %in% as.character(th$target$U)))
    state[[key]] <- data.frame(arm = name, engine = m$engine, fit = m$fit, source = m$source, completed = !is.null(x),
                               run_status = if (is.null(rec$run_status)) NA_character_ else rec$run_status, message = if (is.null(rec$message)) "" else rec$message,
                               n_map_out = n_out, share_le0 = if (is.null(rec$extra$draws$share_le0)) NA_real_ else rec$extra$draws$share_le0, stringsAsFactors = FALSE)
    if (is.null(x)) next
    inputs[[key]] <- x$sha
    if (m$engine == "det" && !is.null(rec$engine)) det_lib <- unique(c(det_lib, rec$engine$build$det_lib_sha256))
    if (!is.null(rec$map) && m$engine %in% c("abm5", "det")) {
      if (!is.null(maps[[name]]) && !(identical(as.character(maps[[name]]$k), as.character(rec$map$k)) && all(abs(maps[[name]]$mean - rec$map$mean) <= 1e-10)))
        kua2_defect(sprintf("%s: arm %s has another map on the two engines", d, name))
    }
    if (!is.null(rec$map) && is.null(maps[[name]])) { maps[[name]] <- rec$map; base_of[[name]] <- if (m$arm %in% KUB22$refs) m$arm else if (m$arm %in% kua22_arms$arm) kua22_arm(m$arm)$base else m$arm }
    if (!is.null(rec$extra$effective)) eff[[name]] <- rec$extra$effective
  }
  members <- kub22_bind(members); state <- kub22_bind(state)
  kh <- do.call(rbind, lapply(names(maps), function(a) kub22_kh(a, base_of[[a]], maps[[a]], eff[[a]], rd, th$target, scored)))

  # F-a (main) and the map accuracy (default), from the truth object
  fa <- NULL; map_acc <- NULL; land_valid <- NA
  if (mode %in% c("main", "default")) {
    tf <- file.path(kl2g_abs(row$truth_root, study), "truths", "truth", rate, paste0(d, "__truth.rds"))
    tr <- kus_read_completed(tf)
    if (is.null(tr)) kl2g_missing(paste("the truth object is missing or not completed:", tf))
    if (!identical(tr$sha, kub22_reused_of(ctx$reuse, d, "truth"))) kua2_defect(paste("the truth object differs from the one of the table step:", d))
    if (!identical(as.character(tr$rec$dataset_id), as.character(d))) kua2_defect("the truth object holds another data set")
    inputs[["truth"]] <- tr$sha
    land_valid <- FALSE
    if (identical(as.character(tr$rec$status), "ok") && !is.null(tr$rec$truth)) {
      truth <- tr$rec$truth
      land_valid <- isTRUE(kub22_land_valid(truth, row, ctx$land_cells))
      if (land_valid && mode == "main") fa <- kub22_fa(bundle, truth$nodes, ctx$rules)
      if (land_valid && mode == "default") for (fit in names(KUA22$fit_args)) {
        f <- kua22_bundle_file(ctx$in_root, ctx$root, fit, rate, d)
        if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) next
        x <- kua2_read_done(f)
        if (!identical(x$rec$code_hash, ctx$fit_hash) || !identical(x$rec$ua_fit, fit)) kua2_defect("a bundle at the default rate is not of its fit and code")
        inputs[[paste0("bundle+", fit)]] <- x$sha
        map_acc <- rbind(map_acc, kub22_map_acc(x$rec, truth, fit))
      }
    }
  }
  list(format = KUB22$format_units, unit_mode = mode, dataset_id = d, rate_id = rate, ua_group = row$ua_group, pilot_set = row$pilot_set, timing = row$timing, coupled = row$coupled,
       draws50 = row$draws50, main_set = row$main_set, group = row$group, generator = row$generator, base_seed = row$base_seed, condition_id = row$condition_id, design_id = row$design_id,
       t_done = row$t_done, members = members, state = state, truth_valid = U$truth_valid, land_valid = land_valid, kh = kh, fa = fa, map_acc = map_acc, n_major = length(majors),
       det_lib = det_lib, inputs = inputs, manifest_sha = ctx$manifest_sha, code_hash = ctx$code_hash)
}

# ---- the task -----------------------------------------------------------------------------------------------------------------------------------

kub22_mode_of_table <- function(name) {
  for (m in KUB22$modes) if (identical(name, kub22_units_table(m))) return(m)
  kua2_defect(paste("not a units table:", name))
}
kub22_units_ctx <- function(study, root, tag, mode, land_cells = NULL, rules = km_rules) {
  m <- kub22_manifest(root, mode)
  reuse <- kl2g_read_plain(file.path(root, "tables", "ua_s2a2_reuse.tsv"))
  list(study = study, root = root, in_root = kub22_in(study), tag = tag, reuse = reuse, land_cells = land_cells, rules = rules, manifest = m,
       manifest_sha = kn_run2_sha256(kub22_manifest_file(root, mode)), code_hash = kub22_code_hash(study, "units"), fc_hash = kub22_fc_hash(study), fit_hash = kub22_fit_hash(study))
}
# The labelled cells of the own landscapes, checked (read before the path guard forbids nothing: the file lies in the study).
kub22_land_cells <- function(study) {
  f <- file.path(study, KUB22$land_cells)
  if (!file.exists(f)) kua2_missing(paste("the labelled cells are missing:", KUB22$land_cells))
  if (!identical(kn_run2_sha256(f), KUB22$land_cells_sha256)) kua2_defect("the file of the labelled cells differs from the pinned sha256")
  kl2g_read_plain(f)
}

kub22_units_task <- function(study, root, tag, table_file, task_no, land_cells = NULL, rules = km_rules) {
  if (!grepl("^u[0-9]+$", tag)) kua2_defect("KN_UA_S2A2_TAG must be u followed by digits")
  table_file <- kl2g_abs(table_file, study)
  if (!identical(dirname(table_file), file.path(root, "tables"))) kua2_defect("refused: the units table must be one of this label folder")
  mode <- kub22_mode_of_table(basename(table_file))
  ctx <- kub22_units_ctx(study, root, tag, mode, land_cells, rules)
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of the units table", task_no))
  row <- as.list(row)
  if (row$kind != "units" || row$purpose != KUB22$purpose_units || row$unit_mode != mode || row$row_id != kub22_units_row_id(row$dataset_id)) kua2_defect(paste("not a units row of stage 2A-2:", row$row_id))
  out <- kub22_units_file(root, tag, row$rate_id, row$dataset_id, mode)
  kua2_assert_out(out, root)
  t0 <- proc.time()[["elapsed"]]
  rec <- kub22_unit_record(row, ctx)
  cmp <- c(code_hash = ctx$code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           manifest = ctx$manifest_sha, stats::setNames(rec$inputs, paste0("input_sha256:", names(rec$inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "units", memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]],
                             R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", proc.time()[["elapsed"]] - t0), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()),
                                     result_sha256 = kn_run2_sha256(out)))
  st <- rec$state
  st$status <- ifelse(!st$completed, "absent", ifelse(is.na(st$run_status), "no status", st$run_status))
  cat("## records by engine and status\n"); print(table(st$engine, st$status))
  short <- rec$members[!is.na(rec$members$n_live) & rec$members$n_live < rec$members$n_draw, ]
  cat(sprintf("forecasts from draws with a draw without a population on a day: %d\n", nrow(short)))
  if (nrow(short)) print(short[, c("member", "horizon", "n_live", "n_draw")], row.names = FALSE)
  cat(sprintf("%s: ok; code hash %s\n", row$row_id, ctx$code_hash))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_units_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"))
  kub22_load(KN_STUDY, "units")
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_2a2_units_Ver2.R TABLE TASK", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  for (p in c("transport")) if (requireNamespace(p, quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace(p)))
  r <- tryCatch({
    root <- kub22_root(KN_STUDY, Sys.getenv("KN_UA_S2A2_OUT", ""))
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()                                   # the split guard is on before the first record is read
    kub22_units_task(KN_STUDY, root, Sys.getenv("KN_UA_S2A2_TAG", ""), args[[1L]], as.integer(args[[2L]]), land_cells = kub22_land_cells(KN_STUDY))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_units_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
