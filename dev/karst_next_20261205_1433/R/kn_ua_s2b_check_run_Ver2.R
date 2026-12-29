# kn_ua_s2b_check_run_Ver2.R -- made from R/kn_ua_s2b_check_run.R (sha256 eaaddede6cd7f9518d4927a46a4f0de05d860f0f3c2bb1d0674f5100ed88e7d3) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: S-6 the checks of the scorer that need no value, and the outcomes file; S-3 expected and found; S-5; M-3 pinned cells; R-4.
# kn_ua_s2b_check_run_Ver2.R -- checks B1 to B4 of stage 2B, after the unit records and before the scoring. Prints states and counts only. A new file. Reads records of 2A-1 and 2A-2 (main runs it).
#
#   Rscript R/kn_ua_s2b_check_run_Ver2.R --root ROOT --tag uN --s2a-root DIR --s2a2-root DIR

kua2b_b_state <- function(n_bad) if (n_bad == 0) "PASS" else "FAIL"

kua2b_check_run <- function(study, root, tag, s2a_root, s2a2_root, expected = KUB2B$counts, n_controls = KUB2B$n_controls) {
  root <- kua2b_root(study, root)
  run <- kua2b_start(study, root)
  # first the checks of the scorer that need no value; a forecast that is absent for good goes into the file that the scorer takes as --outcomes
  G <- kua2b_gather(study, root, tag, collect = TRUE)
  if (G$n_absent) {
    f <- file.path(root, "check_run", paste0("ua_outcomes_", tag, ".tsv"))
    if (!file.exists(f)) { kua2_assert_out(f, root); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kn_run2_write_tsv(G$absent, f) }
    else if (!identical(kl2g_read_plain(f), G$absent)) kua2b_stop("the outcomes file of this tag exists and differs")
    cat(sprintf("%d forecasts are absent; the scorer needs --outcomes %s\n", G$n_absent, f))
  }
  units <- G$units; N <- nrow(units)
  recs <- G$recs[seq_len(N)]; recd <- G$recs[N + seq_len(N)]
  unitsd <- kub22_table(root, kub22_units_table("default"))
  if (!identical(unitsd$dataset_id, units$dataset_id)) kua2b_stop("the two units tables differ in their data sets")
  res <- list()
  say <- function(id, n_bad, text) { res[[id]] <<- n_bad; cat(sprintf("%s: %s (%s)\n", id, kua2b_b_state(n_bad), text)) }
  # B1: the checks of every bundle
  n_b <- 0L; bad <- 0L; nomap <- 0L; n_na <- 0L
  for (i in seq_len(N)) for (fit in c("true", "default")) {
    x <- kua2_read_done(kua22_bundle_file(root, root, fit, units$rate_id[i], units$dataset_id[i]))$rec
    n_b <- n_b + 1L
    if (is.null(x$nodes)) { nomap <- nomap + 1L; next }
    want <- if (fit == "true") c("a_map_bit_for_bit", "b_closed_formula", "c_library_build", "d_engine_build") else setdiff(kua22_checks_of("default"), c("dropped_as_the_fit", "beta_of_fit_is_the_forecast_beta", "draws_share_latent"))
    n_na <- n_na + sum(is.na(x$checks$pass))
    if (!all(want %in% x$checks$check) || any(x$checks$pass %in% FALSE)) bad <- bad + 1L
  }
  say("B1", bad + (N == 0L || n_b != 2L * N), sprintf("%d of %d bundles, %d without a map, %d with a failed or missing check, %d checks without a result (NA)", n_b, 2L * N, nomap, bad, n_na))
  # B2: the pilot control data sets against the stored forecasts of 2A-1 (true rate) and 2A-2 (default rate)
  old <- kl2g_read_table(file.path(s2a2_root, "tables", "tasks_ua_s2a2_units.tsv"))
  ids <- intersect(units$dataset_id, old$dataset_id[old$ua_group %in% c("bg-G", "bg-MG")])
  bad <- 0L; n <- 0L
  for (d in ids) {
    rate <- units$rate_id[match(d, units$dataset_id)]
    for (fit in c("true", "default")) for (arm in KUB2B$C) {
      x <- kua2_read_done(kua22_fc_file(root, arm, "abm5", rate, d, fit))$rec
      y <- kua2_read_done(if (fit == "true") kua2_fc_file(s2a_root, arm, "abm5", rate, d) else kua22_fc_file(s2a2_root, arm, "abm5", rate, d, fit))$rec
      n <- n + 1L
      bad <- bad + !all(vapply(c("map", "x0", "start_share", "replicates", "q", "status"), function(z) identical(x[[z]], y[[z]]), NA))
    }
  }
  say("B2", bad + (n == 0L) + (n != 4L * length(ids)) + (run == "main" && length(ids) != n_controls),
      sprintf("%d pilot control data sets (%d expected), %d of %d forecasts compared, %d differ", length(ids), n_controls, n, 4L * length(ids), bad))
  # B3: log scores against the stored unit records of line L2d; valid units per set; class rows; control halves
  info <- kua2b_info(units)
  members_of <- kua2b_stored_members(study, info)
  worst <- 0; bad <- 0L; n <- 0L; rows <- 0L
  W <- kua2b_frame_of(recs, study)                            # truth validity of the records, or of the pinned cells where a record has none
  valid_new <- list(); valid_old <- list()
  for (i in seq_len(N)) {
    d <- units$dataset_id[i]
    for (fit in c("true", "default")) {
      r <- if (fit == "true") recs[[i]] else recd[[i]]
      st <- members_of(d, fit)
      arms <- if (fit == "true") c("K0", "N", "T") else c("K0", "N")
      for (a in arms) {
        m <- r$members[r$members$member == paste0(kub22_arm_name(a, fit), "@abm5"), ]
        s <- st[st$member == a, ]
        if (nrow(m) != 3L || nrow(s) != 3L) { bad <- bad + 1L; next }
        rows <- rows + 3L
        s <- s[match(m$horizon, as.numeric(s$horizon)), ]
        x <- as.numeric(m$log_score); y <- as.numeric(s$log_score)
        k <- is.finite(x) & is.finite(y)
        n <- n + sum(k)
        if (any(k)) worst <- max(worst, abs(x[k] - y[k]))
        bad <- bad + sum(is.finite(x) != is.finite(y)) + sum(abs(x[k] - y[k]) > 1e-12)
      }
    }
    v <- W[W$dataset_id == d & W$arm == "K0", ]
    s <- members_of(d, "true"); s <- s[s$member == "K0", ]
    tv <- if ("truth_valid" %in% names(s)) s$truth_valid %in% TRUE else v$truth_valid[match(as.numeric(s$horizon), v$horizon)] %in% TRUE
    set <- units$pilot_set[i]
    valid_new[[set]] <- c(valid_new[[set]], sum(v$valid)); valid_old[[set]] <- c(valid_old[[set]], sum(s$scored %in% TRUE & tv))
  }
  for (s in names(valid_new)) { a <- sum(valid_new[[s]]); b <- sum(valid_old[[s]]); bad <- bad + (a != b) + (a == 0L); cat(sprintf("  valid units %s: %d, stored %d\n", s, a, b)) }
  sizes <- vapply(KUB2B$main_sets, function(s) { x <- kua2b_classes(info, s); x <- x[!grepl(":lit", names(x))]; length(unlist(x)) }, 0L)
  halves <- table(factor(paste(units$pilot_set, units$ua_half, sep = ":"), names(expected$halves)))
  if (run == "main") {
    bad <- bad + sum(sizes != expected$eligible[KUB2B$main_sets]) + sum(as.integer(halves) != as.integer(expected$halves))
  }
  cat(sprintf("  class rows add to %s; control halves %s\n", paste(sizes, collapse = ", "), paste(as.integer(halves), collapse = ", ")))
  say("B3", bad + (n == 0L) + (rows != 15L * N), sprintf("%d of %d unit rows found, %d log scores compared, largest difference %s", rows, 15L * N, n, format(worst, digits = 4)))
  # B4: failed forecasts per arm and rate, over all sets
  state <- kub22_bind(lapply(c(recs, recd), function(r) r$state))
  state <- state[state$source == "new", ]
  f <- split(!(state$completed %in% TRUE & state$run_status %in% c("ok", "partial")), paste(state$arm, state$engine))
  groups <- paste(c(KUB2B$C, paste0(KUB2B$C, "+default")), "abm5")
  bad <- 0L; short <- sum(!(groups %in% names(f))) + sum(vapply(groups, function(a) length(f[[a]]) != N, NA))
  for (a in names(f)) { x <- f[[a]]; cat(sprintf("  %s: %d of %d failed (%d expected)\n", a, sum(x), length(x), N)); bad <- bad + (100 * sum(x) > KUB22$max_fail_percent * length(x)) }
  say("B4", bad + short, sprintf("%d arm and rate with more than %d%% failed forecasts; %d of %d groups not of the full size", bad, KUB22$max_fail_percent, short, length(groups)))
  all_ok <- all(unlist(res) == 0)
  cat(if (all_ok) "B1 to B4 pass\n" else "STOP: a check of B1 to B4 fails\n")
  invisible(all_ok)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_check_run_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib_Ver2.R"))
  kua2b_load(KN_STUDY)
  sys.source(file.path(KN_STUDY, "R", "kn_ua_s2b_score_Ver2.R"), globalenv())
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kua2b_check_run(KN_STUDY, opt("--root"), opt("--tag"), kl2g_abs(opt("--s2a-root"), KN_STUDY), kl2g_abs(opt("--s2a2-root"), KN_STUDY))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    message("kn_ua_s2b_check_run: ", conditionMessage(r))
    quit(status = if (!is.null(r$exit)) r$exit else 1L)
  }
  if (!isTRUE(r)) quit(status = 1L)
}
