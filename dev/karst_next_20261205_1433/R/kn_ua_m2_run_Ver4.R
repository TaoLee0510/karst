# Ver4 of R/kn_ua_m2_run_Ver3.R (sha256 997639bd02d5e47c0049e883655fe1ed88445a43b657480c0c1e6177a99ecebc): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_run_Ver4.R -- line UA, module M2: the driver of one row of a task table: a fit bundle, a forecast, a unit record of the forecast, or a unit record of the map. A new file of UA_M2.3D.
#
#   Rscript R/kn_ua_m2_run_Ver4.R TABLE TASK [TAG]      TABLE: a table of ROOT/tables; ROOT = the folder of TABLE's tables folder; TAG (u followed by digits) for unit rows.
#   R_LIBS: alfakR of the frozen code and, for bundles and map rows, the karst library the manifest names for the table.
# Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.
#
# Forecasts and forecast unit records are made by the frozen tasks through kua2b_run_row(). The bundle task and the map task are here.

# ---- the fit bundle (the steps of kua2_fit_task() and kua22_fit_task(); form "G3": the stored U3 record in the place of the default fit) ------------

# The checks of a bundle: those of 2A-1; with the U3 fit, check (a) compares the names of the map only (no map of the form is stored as the reference).
kum_bundle <- function(form, fit, kmap, counts, beta, aa, sub_seed, seed_arg, dataset_id, api) {
  if (form == "U0") return(kua2_bundle(fit, kmap, counts, beta, aa, sub_seed, seed_arg, dataset_id, api))
  # the lines of kua22_bundle() for a setting without a stored map
  seen <- new.env()
  api2 <- api
  api2$as_alfak <- function(...) { out <- api$as_alfak(...); seen$k <- as.character(out$landscape$k); out }
  kmap <- data.frame(k = as.character(kmap$k), mean = NA_real_, stringsAsFactors = FALSE)
  b <- kua2_bundle(fit, kmap, counts, beta, aa, sub_seed, seed_arg, dataset_id, api2)
  ck <- b$bundle$checks
  i <- ck$check == "a_map_bit_for_bit"
  ck$check[i] <- "a_map_names"
  ck$pass[i] <- identical(seen$k, as.character(kmap$k))
  ck$value[i] <- sprintf("%d names of %d", sum(as.character(kmap$k) %in% seen$k), length(kmap$k))
  b$bundle$checks <- ck
  b
}

# The bundle of a U3 fit gives the record's own map: the mean values on the nodes of the map, by name (1e-9). No value is printed.
kum_check_g3_map <- function(nodes, map) {
  if (is.null(map)) kua2_defect("the U3 fit record holds no map")
  n <- nodes[nodes$on_rd %in% TRUE, , drop = FALSE]
  j <- match(as.character(n$k), as.character(map$k))
  a <- as.numeric(n$mean_g0); b <- as.numeric(map$mean)[j]
  same <- (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) <= 1e-9)
  if (nrow(n) != nrow(map) || anyNA(j) || !all(same)) kua2_defect("the mean values of the bundle are not those of the U3 fit record's own map")
  invisible(TRUE)
}

kum_fit_task <- function(study, root, table_file, task_no) {
  table_file <- kl2g_abs(table_file, study)
  kua2_need(c(`task table` = table_file))
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$kind, "bundle")) kua2_defect(paste("not a bundle row:", row$row_id))
  d <- row$dataset_id; setting <- row$ua_fit; form <- row$form
  if (!(length(setting) == 1L && setting %in% c("true", "default"))) kua2_defect("the row's ua_fit is not true or default")
  if (!(length(form) == 1L && form %in% c("G3", "U0"))) kua2_defect("the row's form is not G3 or U0")
  true_rate <- setting == "true"
  if (!identical(row$row_id, if (true_rate) paste0(d, "__ua__bundle") else kua22_bundle_row_id(d, "default"))) kua2_defect(paste("the row id is not the row's own:", row$row_id))
  if (!(row$ua_group %in% c("pool3", "stageC_old", "bg-G", "bg-MG"))) kua2_defect(paste("unknown data group:", row$ua_group))
  own <- row$ua_group != "stageC_old"
  out <- if (true_rate) kua2_bundle_file(root, row$rate_id, d) else kua22_bundle_file(NA_character_, root, "default", row$rate_id, d)
  kua2_assert_out(out, root)

  data_f <- kua2_data_file(study, row$data_root, row$generator, d)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  fit_f <- kua2_record_file(study, row$fit_root, "fit", "karst", row$rate_id, row$fit_id)
  files <- c(`data set` = data_f, `K0 forecast record` = k_f, `default fit record` = fit_f)
  if (form == "G3") files <- c(files, `U3 fit record` = file.path(study, row$g_file))
  kua2_need(kua2_with_run(files))

  K <- kl2g_read_record(row$k_root, study, "karst", row$rate_id, row$k_id, d, row$k_sha)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, d)
  if (!identical(K$data_sha, ds$sha)) kua2_defect("the data set is not the one that the K0 record was made from")
  rate <- if (true_rate) row$beta_own else KR2$beta_default
  kl2g_check_sources(K$rec, NULL, NULL, rate, kn_run2_seed(kn_run2_fc_seed_keys(d)), row$row_id)
  if (!true_rate && !isTRUE(abs(K$rec$beta_fit - rate) <= KUA2$tol_beta * rate)) kua2_defect("the K0 record was not fitted at the default rate")
  ids <- K$rec$fit_ids
  if (!is.data.frame(ids) || nrow(ids) != 1L || !identical(as.character(ids$fit_id), as.character(row$fit_id)) || !identical(as.character(ids$sha256), as.character(row$fit_sha)))
    kua2_defect("the K0 record was made from another fit than the table names")
  FR <- kua2_read_fit(study, row$fit_root, row$rate_id, row$fit_id, d, row$fit_sha)
  G <- NULL
  if (form == "G3") {
    G <- kua2_read_done(file.path(study, row$g_file))
    if (!identical(G$sha, row$g_sha)) kua2_defect("the U3 fit record differs from the one of the table step")
    if (!identical(as.character(G$rec$dataset_id), as.character(d)) || !identical(as.character(G$rec$method), "karst") || !identical(as.character(G$rec$variant), KUM$form) ||
        !identical(as.character(G$rec$arm), if (true_rate) "oracle" else "default")) kua2_defect("the U3 fit record is not the one of its place")
    if (!is.null(G$rec$state$fit) && !identical(as.character(G$rec$state$fit$trend$form), "U3")) kua2_defect("the fit object is not of the form U3")
    if (!identical(kn_run2_record_value(G$run, "cmp:input_sha256:dataset"), ds$sha)) kua2_defect("the U3 fit was made from another data set")
  }
  fr <- if (form == "G3") G$rec else FR$rec

  code_hash <- kum_run_hash(study)
  build_karst <- kn_e2_build_id("karst"); build_alfak <- kn_e2_build_id("alfakR")
  inputs <- c(dataset = ds$sha, K0 = K$sha, fit = FR$sha, if (!is.null(G)) c(g3 = G$sha))
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           library_karst = build_karst, engine_build = build_alfak, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "bundle", ua_fit = setting, form = form, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  meta <- list(row = row[setdiff(names(row), "task")], form = form,
               sources = data.frame(role = c("K0", "fit", if (!is.null(G)) "g3"), row_id = c(row$k_id, row$fit_id, if (!is.null(G)) basename(row$g_file)),
                                    sha256 = c(K$sha, FR$sha, if (!is.null(G)) G$sha), stringsAsFactors = FALSE))
  finish <- function(rec, status, message) {
    secs <- proc.time()[["elapsed"]] - t0
    rec <- c(rec, if (!true_rate) list(ua_fit = "default", ua_rate = "default"), list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash,
                                                                                     truth_read = FALSE))
    kn_run2_atomic_rds(rec, out)
    kn_run2_complete(out, kn_run2_info(status = status, message = message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
    cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, status, secs, if (nzchar(message)) paste0(" (", message, ")") else ""))
    invisible(0L)
  }
  outcome <- function(msg) finish(c(list(format = if (true_rate) KUA2$format_bundle else KUA22$format_bundle, dataset_id = d, nodes = NULL, outcome = msg, parent = kl2g_parent(ds$counts)), meta), "ok", msg)

  if (is.null(K$rec$map)) return(outcome(paste0("K0 record has no map: ", paste(unique(K$rec$status), collapse = "; "))))
  # a U3 fit without a fit object, or a failed one (the default fit is ok here), is a recorded outcome: a failure of G3 (spec part 1)
  if (form == "G3") {
    if (!identical(l2d_rec_status(fr), "ok")) return(outcome("the U3 fit failed"))
    if (is.null(fr$state$fit)) return(outcome("the U3 fit record holds no fit object"))
  }

  d_ok <- if (is.null(K$rec$engine)) NA else identical(K$rec$engine$build$build_id, build_alfak)
  c_ok <- !is.null(fr$extra$build$build_id) && identical(fr$extra$build$build_id, build_karst)
  if (isFALSE(d_ok)) kua2_defect("check (d) fails: the engine build of the stored K0 record is not that of the alfakR library on R_LIBS")
  if (!c_ok) kua2_defect("check (c) fails: the karst library on R_LIBS is not the build of the stored fit record")

  if (!identical(as.integer(fr$seed), as.integer(kn_run2_seed(fr$seed_key)))) kua2_defect("the stored fit record's seed is not that of its seed key")
  if (!identical(as.integer(fr$extra$as_alfak_seed), as.integer(kn_e2_subseed(fr$seed_key, "as_alfak")))) kua2_defect("the stored as_alfak sub-seed is not that of its seed key")
  if (!isTRUE(abs(fr$beta_given - rate) <= KUA2$tol_beta * fr$beta_given)) kua2_defect("the fit record's beta is not the rate of the bundle")
  refit <- function() {
    for (x in c("nboot", "n0", "nb")) if (!isTRUE(fr$extra[[x]] == KE2[[c(nboot = "nboot_karst", n0 = "n0", nb = "nb")[[x]]]])) kua2_defect(paste("the stored fit record was made with another", x))
    kn_e2_run_karst(list(train = list(counts = ds$counts), seed = fr$seed, seed_key = fr$seed_key, beta = fr$beta_given), list())$state$fit
  }
  if (form == "G3") { model <- fr$state$fit; source <- "stored" }
  else if (true_rate && own) { model <- refit(); source <- "refit" }                        # as kua2_fit_task()
  else if (!is.null(fr$state$fit)) { model <- fr$state$fit; source <- "stored" }
  else if (!true_rate) { model <- refit(); source <- "refit" }                              # as kua22_fit_task()
  else kua2_defect("the stored fit record of a coupled data set holds no fit object")
  times <- as.numeric(colnames(ds$counts))
  aa <- list(minobs = fr$minobs, nboot = fr$extra$nboot, n0 = fr$extra$n0, nb = fr$extra$nb, first_time = times[1L])
  b <- kum_bundle(form, model, K$rec$map, ds$counts, K$rec$beta_forecast, aa, fr$extra$as_alfak_seed, isTRUE(fr$extra$as_alfak_seed_arg), d, kua2_api())
  if (form == "G3") kum_check_g3_map(b$bundle$nodes, fr$map)
  checks <- rbind(b$bundle$checks, data.frame(check = c("c_library_build", "d_engine_build"), value = c(build_karst, build_alfak), pass = c(c_ok, d_ok), stringsAsFactors = FALSE))
  bad <- checks$check[checks$pass %in% FALSE]
  if (length(bad)) kua2_defect(paste0("a check of the bundle fails: ", paste(bad, collapse = ", "), " (", paste(checks$value[checks$check %in% bad], collapse = "; "), ")"))
  b$bundle$checks <- checks
  if (!true_rate) b$bundle$format <- KUA22$format_bundle

  extra <- list(fit_source = source)
  f <- if (true_rate) kua2_draws_file(root, row$rate_id, d) else kua22_draws_file(NA_character_, root, "default", row$rate_id, d)
  kua2_assert_out(f, root); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kn_run2_atomic_rds(b$draws, f)
  extra$draws_sha256 <- kn_run2_sha256(f)
  if (length(b$bundle$floor_hits)) message(sprintf("floor 0.05 of v acts on %d node(s)", length(b$bundle$floor_hits)))
  finish(c(b$bundle, meta, extra, list(outcome = "", builds = list(karst = build_karst, alfakR = build_alfak))), "ok", "")
}

# ---- the unit record of the map (spec part 3 and check C3, C4) ---------------------------------------------------------------------------------------

kum_map_hash <- function(study) kua2_hash_files(study, c("R/kn_ua_m2_lib_Ver4.R", "R/kn_ua_m2_run_Ver4.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_axis1_pkg.R", "R/kn_l2d_lib_Ver3.R", "R/kn_measures.R",
                                                         "R/kn_d4_table_lib.R", "R/kn_ua_s1_io.R", "R/kn_l2d_gap_lib.R"))
kum_map_file <- function(root, tag, pop, task) file.path(root, paste0("map_units_", tag), pop, paste0("task_", task, ".rds"))

# One fit record of a data set. `need_fit`: a U3 record must hold its fit object to count.
kum_map_fit <- function(f, d, arm, variant, need_fit = FALSE) {
  x <- kus_read_completed(f)
  if (is.null(x)) return(list(status = "missing"))
  r <- x$rec
  if (!identical(as.character(r$dataset_id), d) || !identical(as.character(r$method), "karst") || !identical(as.character(r$arm), arm) || !identical(as.character(r$variant), variant))
    kum_stop(paste("the fit record holds another fit:", basename(f)))
  status <- if (!identical(l2d_rec_status(r), "ok")) "fit_error" else if (!l2d_has_prediction(r)) "no_prediction" else if (need_fit && is.null(r$state$fit)) "no_fit" else "ok"
  list(status = status, rec = r, sha = x$sha, data_sha = kn_run2_record_value(x$run, "cmp:input_sha256:dataset"))
}

# The counts of item 3 of stage 1 (kax_item3) with the "wrongly high" count beside: the same function on the steps with the sign turned.
kum_counts <- function(x) {
  a <- kax_item3(x)
  if (is.null(x)) a$n_high <- 0L else { y <- x; y$V$p_unf <- -y$V$p_unf; y$V$t_unf <- -y$V$t_unf; a$n_high <- kax_item3(y)$n_low }
  a
}

# Per side of the units: who is eligible and who shows the fault (the definitions of kax_item3, node set "study").
kum_sides <- function(x) {
  U <- x$U; V <- x$V; th <- U$theta
  err <- V$p_unf - V$t_unf
  low <- is.finite(err) & is.finite(th)
  sg <- is.finite(V$p_unf) & is.finite(V$t_unf) & is.finite(th) & abs(V$t_unf) >= th
  one <- V$in_m4 %in% TRUE
  list(E = list(elig = one & U$marked_side %in% "informed" & low, fault = low & err <= -th),
       S = list(elig = one & sg %in% TRUE, fault = (V$p_unf * V$t_unf < 0)),
       W = list(elig = one & low, fault = low & abs(err) >= th))
}
# Pairs that change from the default trend (x0) to the new form (x1), by fault.
kum_changes <- function(x0, x1) {
  if (is.null(x0)) return(data.frame(fault = c("E", "S", "W"), n_elig = 0L, n_default = 0L, n_new_form = 0L, n_repaired = 0L, n_new = 0L, stringsAsFactors = FALSE))
  if (!identical(x0$U$major, x1$U$major) || !identical(x0$U$chrom, x1$U$chrom)) kum_stop("the units of the two forms differ")
  a <- kum_sides(x0); b <- kum_sides(x1)
  do.call(rbind, lapply(c("E", "S", "W"), function(k) {
    e <- a[[k]]$elig
    if (!identical(e, b[[k]]$elig)) kum_stop(paste("the eligible sides of the two forms differ:", k))
    f0 <- a[[k]]$fault[e] %in% TRUE; f1 <- b[[k]]$fault[e] %in% TRUE
    data.frame(fault = k, n_elig = sum(e), n_default = sum(f0), n_new_form = sum(f1), n_repaired = sum(f0 & !f1), n_new = sum(!f0 & f1), stringsAsFactors = FALSE)
  }))
}

# Spec C7. The counts of one arm (rule "four", node set "study", rows `z`) against the pairs that change of the same arm (rows `ch`): the faults of each form, made from the same units in two ways.
kum_agree_changes <- function(z, ch, what) {
  n <- function(fo, cell, col) as.integer(z[[col]][z$form == fo & z$cell == cell])
  want <- function(fo) c(n(fo, "event", "n_low"), n(fo, "onesided", "n_sign"), n(fo, "onesided", "n_low") + n(fo, "onesided", "n_high"))
  if (!identical(want("U0"), as.integer(ch$n_default)) || !identical(want("U3"), as.integer(ch$n_new_form))) kum_stop(paste(what, ": the counts and the changes of a form or rate disagree"))
  invisible(TRUE)
}
# The counts of the table (rule "four") against the records themselves: a record says its form (`variant`) and its rate (`arm`), and its counts, made here from that record alone, must be those
# that stand under this form and rate. `units_of`: record -> units.
kum_agree_records <- function(counts, recs, units_of, what) {
  z <- counts[counts$rule == "four", , drop = FALSE]
  cols <- c("n_low_den", "n_low", "n_high", "n_sign_den", "n_sign")
  for (r in recs) {
    form <- if (identical(as.character(r$variant), KUM$form)) "U3" else "U0"
    mine <- kum_counts(units_of(r))
    y <- z[z$form == form & z$arm == as.character(r$arm), , drop = FALSE]
    y <- y[match(paste(mine$nodes, mine$cell), paste(y$nodes, y$cell)), cols, drop = FALSE]
    if (!identical(unname(lapply(y, as.integer)), unname(lapply(mine[cols], as.integer))))
      kum_stop(paste(what, form, r$arm, ": the counts in the table are not those of the record of this form and rate"))
  }
  invisible(TRUE)
}

# One data set. `pkg`: kax_pkg() (the package of the default fits); `g3_build`: the build id of the library of the U3 fits.
kum_map_one <- function(study, row, cells, pkg, g3_build) {
  d <- row$dataset_id
  if (row$kind != "map" || row$row_id != paste0(d, "__ua__map")) kum_stop(paste("not a map row:", row$row_id))
  interval <- kus_interval_of(row$design_id)
  arms <- c("oracle", "default")
  forms <- c("U0", "U3")
  cpl <- row$pop == "cpl"
  inputs <- list()
  used <- function(what, sha) inputs[[length(inputs) + 1L]] <<- data.frame(dataset_id = d, what = what, sha256 = sha, stringsAsFactors = FALSE)
  meta <- data.frame(dataset_id = d, pop = row$pop, set = row$set, base = as.character(row$base_seed), rate_id = row$rate_id, condition_id = row$condition_id, design_id = row$design_id,
                     generator = row$generator, interval = interval, group = row$group, level = row$level, event = row$event, status = "ok", st_u0_oracle = NA_character_,
                     st_u0_default = NA_character_, st_u3_oracle = NA_character_, st_u3_default = NA_character_, four = FALSE, stringsAsFactors = FALSE)
  # the fit records and their health (before any truth object is read: a failed fit does not depend on it)
  fits <- list(); health <- list()
  g3_root <- file.path(study, KUM$g3_roots[[row$pop]])
  for (a in arms) {
    f0 <- kn_run2_out_file(kl2g_abs(row$fit_root, study), list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = row[[paste0("fit_", a)]]))
    f3 <- kn_run2_out_file(g3_root, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = paste0(d, "__fit__karst__", a, "__", KUM$form)))
    fits[[paste("U0", a)]] <- kum_map_fit(f0, d, a, if (cpl) KAX$cpl_variant else "default")
    fits[[paste("U3", a)]] <- kum_map_fit(f3, d, a, KUM$form, need_fit = TRUE)
    for (fo in forms) {
      z <- fits[[paste(fo, a)]]; r <- z$rec
      num <- function(v) if (length(v) == 1L) as.numeric(v) else NA_real_
      secs <- num(r$seconds)
      post <- num(r$extra$l2d$seconds_post); chk <- num(r$extra$l2d$seconds_checks)
      health[[length(health) + 1L]] <- data.frame(dataset_id = d, set = row$set, base = as.character(row$base_seed), arm = a, form = fo, status = z$status, convergence = num(r$convergence),
                                                  seconds = secs, t_fit = secs - (if (is.finite(post)) post else 0) - (if (is.finite(chk)) chk else 0), stringsAsFactors = FALSE)
      meta[[paste0("st_", tolower(fo), "_", a)]] <- z$status
      if (!is.null(z$sha)) used(paste0("fit_", fo, "_", a), z$sha)
    }
  }
  health <- do.call(rbind, health)
  out <- function() list(meta = meta, health = health, inputs = do.call(rbind, inputs))

  tf <- file.path(kl2g_abs(row$truth_root, study), "truths", "truth", row$rate_id, paste0(d, "__truth.rds"))
  tr <- kus_read_completed(tf)
  if (is.null(tr)) kl2g_missing(paste("the truth object is missing or not completed:", tf))
  if (!identical(as.character(tr$rec$dataset_id), d)) kum_stop(paste("the truth object holds another data set:", basename(tf)))
  used("truth", tr$sha)
  if (!identical(as.character(tr$rec$status), "ok") || is.null(tr$rec$truth)) { meta$status <- "truth_error"; return(out()) }
  truth <- tr$rec$truth
  valid <- truth$truth_valid %in% TRUE
  if (!cpl) valid <- kd4_join_truth_cells(data.frame(condition_id = row$condition_id, design_id = row$design_id, generator = row$generator, rate_level = row$rate_id, truth_valid = valid,
                                                     stringsAsFactors = FALSE), cells)$truth_valid
  if (!isTRUE(valid)) { meta$status <- "truth_invalid"; return(out()) }

  ok <- names(fits)[vapply(fits, function(z) z$status == "ok", NA)]
  if (!length(ok)) return(out())
  ds <- kl2g_read_counts(row$data_root, study, row$generator, d)
  used("dataset", ds$sha)
  times <- suppressWarnings(as.numeric(colnames(ds$counts)))
  if (length(times) != 2L || anyNA(times) || !isTRUE(all.equal(diff(times), interval))) kum_stop(paste(d, ": the data set's time points are not the two of its design"))
  kax_check_nodes(truth$nodes, ds$counts, d)
  edges <- kax_edges(truth, d)
  truth2 <- truth
  if (!("multiplier" %in% names(truth2$nodes))) truth2$nodes$multiplier <- rep(NA_real_, nrow(truth2$nodes))
  dom <- list(); Fv <- list(); beta <- list()
  for (k in ok) {
    r <- fits[[k]]$rec
    want <- if (startsWith(k, "U0")) pkg$build_id else g3_build
    if (!identical(fits[[k]]$data_sha, ds$sha)) kum_stop(paste(d, k, ": the data set is not the one that the fit was made from"))
    if (!identical(as.character(r$extra$build$build_id), want)) kum_stop(paste(d, k, ": the fit record is of another karst build than the library of its form"))
    dom[[k]] <- kax_domain(ds$counts, r$domain, pkg$domain, interval, paste(d, k), if (is.null(r$state)) NULL else r$state$fit$dropped)
    Fv[[k]] <- l2d_pred_vec(r); beta[[k]] <- as.numeric(r$beta_given)
  }
  th <- attr(edges, "theta")
  units <- function(k, preds, Fvk) kax_units(truth2$nodes, dom[[k]]$domain, dom[[k]]$majors, preds, Fvk, beta[[k]], th, interval)
  # stage-1 rule (check C3): the default trend, a unit needs a finite value in the arm that is read only
  counts <- list()
  add_counts <- function(a, rule, fo, x) counts[[length(counts) + 1L]] <<- cbind(data.frame(dataset_id = d, arm = a, rule = rule, form = fo, stringsAsFactors = FALSE), kum_counts(x))
  multiplier <- "multiplier" %in% names(truth$nodes)
  for (a in arms) { k <- paste("U0", a); if (k %in% ok) add_counts(a, "stage1", "U0", units(k, list(read = Fv[[k]]), Fv[[k]])) }
  # four-set rule: a unit needs a finite value of both forms at both rates
  changes <- list()
  if (length(ok) == 4L) {
    meta$four <- TRUE
    k4 <- c("U0 oracle", "U0 default", "U3 oracle", "U3 default")
    if (!setequal(dom[["U0 oracle"]]$domain, dom[["U0 default"]]$domain) || !setequal(dom[["U0 oracle"]]$majors, dom[["U0 default"]]$majors))
      kum_stop(paste(d, ": the two arms have another domain or other majors"))
    for (a in arms) if (!identical(beta[[paste("U0", a)]], beta[[paste("U3", a)]])) kum_stop(paste(d, a, ": the two forms were not fitted at one rate"))
    preds <- stats::setNames(Fv[k4], k4)
    X <- list()
    for (k in k4) { base <- "U0 oracle"; X[[k]] <- kax_units(truth2$nodes, dom[[base]]$domain, dom[[base]]$majors, preds, Fv[[k]], beta[[k]], th, interval) }
    for (a in arms) {
      for (fo in forms) add_counts(a, "four", fo, X[[paste(fo, a)]])
      changes[[length(changes) + 1L]] <- cbind(data.frame(dataset_id = d, arm = a, stringsAsFactors = FALSE), kum_changes(X[[paste("U0", a)]], X[[paste("U3", a)]]))
      z <- do.call(rbind, counts); ch <- do.call(rbind, changes)
      kum_agree_changes(z[z$arm == a & z$rule == "four" & z$nodes == "study", , drop = FALSE], ch[ch$arm == a, , drop = FALSE], paste(d, a))
    }
    kum_agree_records(do.call(rbind, counts), lapply(unname(fits), function(z) z$rec),
                      function(r) kax_units(truth2$nodes, dom[["U0 oracle"]]$domain, dom[["U0 oracle"]]$majors, preds, l2d_pred_vec(r), as.numeric(r$beta_given), th, interval), d)
  }
  # package D's measures of every ok fit (guardrails, check C4)
  dscores <- lapply(ok, function(k) {
    fo <- substr(k, 1L, 2L); a <- substring(k, 4L)
    r <- fits[[k]]$rec
    m <- km_fit_measures(truth2, r$prediction, edges)
    cbind(data.frame(dataset_id = d, base_id = as.character(truth$base_id), base = as.character(row$base_seed), set = row$set, arm = a, form = fo, fit_id = as.character(r$fit_id), status = "ok",
                     truth_valid = TRUE, group = row$group, rate_id = row$rate_id, interval = interval, stringsAsFactors = FALSE), m[, setdiff(names(m), "dataset_id"), drop = FALSE])
  })
  c(out(), list(counts = do.call(rbind, counts), changes = if (length(changes)) do.call(rbind, changes) else NULL, dscores = do.call(rbind, dscores), multiplier = multiplier))
}

kum_map_stack <- function(parts) {
  bind <- function(n) { l <- Filter(Negate(is.null), lapply(parts, function(p) p[[n]])); if (!length(l)) return(NULL); x <- do.call(rbind, l); rownames(x) <- NULL; x }
  list(meta = bind("meta"), health = bind("health"), counts = bind("counts"), changes = bind("changes"), dscores = bind("dscores"), inputs = bind("inputs"))
}

# One task of a map table: about 50 data sets. `pkg`: kax_pkg().
kum_map_task <- function(study, root, tag, table_file, task_no, pkg) {
  if (!grepl("^u[0-9]+$", tag)) kum_stop("the tag of a map row must be u followed by digits")
  pop <- sub("^tasks_ua_m2_map_(own|cpl)\\.tsv$", "\\1", basename(table_file))
  tab <- kl2g_read_table(table_file)
  rows <- tab[tab$task == task_no, , drop = FALSE]
  if (!nrow(rows)) kum_stop(sprintf("task %d has no development row in %s", task_no, basename(table_file)))
  if (!all(rows$pop == pop)) kum_stop("a row of the table is of another population")
  cells <- NULL
  if (pop == "own") {
    f <- file.path(study, KAX$cells)
    if (!identical(kn_run2_sha256(f), KAX$cells_sha256)) kum_stop("truth_cells.tsv differs from its pinned sha256")
    cells <- kl2g_read_plain(f)
  }
  g3_build <- kua2_build_id_at(file.path(study, KUM$g3_lib), "karst")
  if (is.na(g3_build) || !nzchar(g3_build)) kum_stop("the library of the U3 fits is not found")
  out <- kum_map_file(root, tag, pop, task_no)
  kua2_assert_out(out, root)
  code_hash <- kum_map_hash(study)
  man_sha <- kn_run2_sha256(kub22_manifest_file(root, "main"))
  rows_md5 <- digest::digest(paste(apply(as.matrix(rows[setdiff(names(rows), "task")]), 1L, paste, collapse = "|"), collapse = "\n"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, rows_md5 = rows_md5, build_id = pkg$build_id, g3_build_id = g3_build, manifest = man_sha)
  info <- rbind(kn_run2_info(row_id = paste0("map_", pop, "_", task_no), task = task_no, table = basename(table_file), kind = "map", memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): task %d\n", task_no)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  parts <- lapply(seq_len(nrow(rows)), function(i) kum_map_one(study, as.list(rows[i, ]), cells, pkg, g3_build))
  rec <- c(list(format = "ua_m2_map_v1", pop = pop, task = task_no, datasets = rows$dataset_id), kum_map_stack(parts),
           list(table_sha = kn_run2_sha256(table_file), manifest_sha = man_sha, code_hash = code_hash, build_id = pkg$build_id, g3_build_id = g3_build))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", proc.time()[["elapsed"]] - t0), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()),
                                     result_sha256 = kn_run2_sha256(out)))
  st <- table(rec$meta$status)
  cat(sprintf("map task %d (%s): %d data sets; %s; with all four fits: %d; code hash %s\n", task_no, pop, nrow(rows), paste(names(st), as.vector(st), sep = "=", collapse = " "),
              sum(rec$meta$four), code_hash))
  invisible(0L)
}

# ---- one row ----------------------------------------------------------------------------------------------------------------------------------

# The bundle rows of kua2b_run_row() go to the task of this module.
kum_run_replace <- function() {
  g <- globalenv()
  assign("kua2_fit_task", kum_fit_task, g)
  assign("kua22_fit_task", kum_fit_task, g)
  invisible(TRUE)
}

kum_is_map_table <- function(table_file) grepl("^tasks_ua_m2_map_(own|cpl)\\.tsv$", basename(table_file))

kum_run_row <- function(study, table_file, task_no, tag = NULL, det_dir = file.path(study, "build", "ua_det"), land_cells = NULL, rules = km_rules, pkg = NULL) {
  table_file <- kl2g_abs(table_file, study)
  if (!kum_is_map_table(table_file)) return(kua2b_run_row(study, table_file, task_no, tag, det_dir, land_cells, rules))
  root <- kua2b_root(study, dirname(dirname(table_file)))
  run <- kum_start(study, root)
  if (!identical(table_file, file.path(root, "tables", basename(table_file)))) kum_stop("refused: the table must be one of the tables of its label")
  A <- kum_allowed(root)
  if (!identical(A$mode, run)) kum_stop("refused: the tables of this label were made in another mode")
  man <- kub22_manifest(root, "main")
  if (!(basename(table_file) %in% man$file[man$role == "output"])) kum_stop("refused: the table is not in the manifest of its label")
  if (is.null(tag)) kum_stop("a map row needs a tag u followed by digits")
  if (is.null(pkg)) { kax_pkg_load(); pkg <- kax_pkg() }
  kum_map_task(study, root, tag, table_file, task_no, pkg)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_m2_run_Ver4.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
  kum_load(KN_STUDY)
  kum_run_replace()
  args <- commandArgs(trailingOnly = TRUE)
  if (!(length(args) %in% 2:3) || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_m2_run_Ver4.R TABLE TASK [TAG]", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP"))) stop("KN_E2_TEST_ENGINE_POP is set: a run uses the full engine size", call. = FALSE)
  if (kum_is_map_table(args[[1L]])) kax_pkg_load() else for (p in c("karst", "alfakR", "transport")) if (requireNamespace(p, quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace(p)))
  r <- tryCatch({
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    pkg <- if (kum_is_map_table(args[[1L]])) kax_pkg() else NULL
    kum_run_row(KN_STUDY, args[[1L]], as.integer(args[[2L]]), if (length(args) == 3L) args[[3L]], pkg = pkg)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_m2_run: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
