# kn_ua_p3_score_Ver2.R -- Ver2 (fix round UA_P3F: a failed `full` node counts as infinitely far off; reports n_zero, quad25 and rebuild_seconds). Line UA, pre-diagnostic P3 (design/D_UA_P3_r2.md part 3): reads the value records of the 12 data sets and their node tables, scores, applies the rule with its two exceptions.
# A new file. It runs once: it refuses when its folder or summary exists, without the pilot gate file, and when a record is missing.
#
#   Rscript R/kn_ua_p3_score_Ver2.R --root ROOT            ROOT = <study>/results_hpc/ua/ua_p3_<date>
#   Writes ROOT/score/{p3_datasets,p3_groups,p3_nodes,p3_reading,p3_sources}.tsv and copies the first, second and fourth to results_local/ua/p3/<label>/. Needs no package of R_LIBS.

KUP3_VALUES <- c("mode", "normal", "curv", "quad")

# One data set. `rec`: its value record; `nodes`: the node table of its truth object. Returns list(row, groups, nodes).
kup3_score_one <- function(rec, nodes, full_sd_ref = KUP3$full_sd_ref) {
  id <- rec$dataset_id
  b <- nodes[nodes$in_benchmark %in% TRUE & is.finite(nodes$rate), , drop = FALSE]
  if (!nrow(b)) kup3_defect(paste(id, ": the node table has no benchmark node with a finite rate"))
  w <- km_reference_weights(b)
  ref <- b$karyotype[w > 0]
  mv <- rec$mode_all$mode[match(ref, rec$mode_all$karyotype)]
  if (any(!is.finite(mv))) kup3_defect(paste(id, ": a reference karyotype has no value at the mode"))
  shift <- sum(w[w > 0] * mv)                          # computed once, from the mode values, used for every kind of value
  truth_shift <- sum(w * b$rate)
  n <- rec$nodes
  s <- n[n$karyotype %in% b$karyotype, , drop = FALSE]
  if (!nrow(s)) kup3_defect(paste(id, ": no scored node"))
  truth_rel <- b$rate[match(s$karyotype, b$karyotype)] - truth_shift
  cells <- s$y0 + s$y1
  values <- data.frame(mode = s$mode, normal = s$normal, curv = s$curv, quad = s$quad)
  sds <- data.frame(mode = s$sd_model, normal = s$sd_normal, curv = s$sd_curv, quad = s$sd_quad)
  sds_cal <- data.frame(mode = s$sd_cal, normal = sqrt(s$sd_normal^2 + s$sd_extra^2), curv = sqrt(s$sd_curv^2 + s$sd_extra^2), quad = sqrt(s$sd_quad^2 + s$sd_extra^2))
  keep <- list(all = rep(TRUE, nrow(s)), cells0 = cells == 0, cells12 = cells > 0)
  groups <- list()
  for (v in KUP3_VALUES) {
    err <- (values[[v]] - shift) - truth_rel
    for (g in names(keep)) {
      k <- keep[[g]]
      groups[[length(groups) + 1L]] <- data.frame(dataset_id = id, value = v, group = g, n = sum(k),
                                                  se = if (any(k)) mean(err[k]^2) else NA_real_,
                                                  coverage = if (any(k)) mean(abs(err[k]) <= KUP3$z * sds[[v]][k]) else NA_real_,
                                                  coverage_cal = if (any(k)) mean(abs(err[k]) <= KUP3$z * sds_cal[[v]][k]) else NA_real_, stringsAsFactors = FALSE)
    }
  }
  groups <- do.call(rbind, groups)
  at <- function(v, col) groups[[col]][groups$value == v & groups$group == "all"]

  # full - quad on the selected sparse nodes (no truth is needed)
  fu <- n[n$full_sel %in% TRUE, , drop = FALSE]
  base <- switch(full_sd_ref, mode = fu$sd_model, quad = fu$sd_quad, kup3_defect(paste("unknown reading of the sd of full - quad:", full_sd_ref)))
  d_full <- abs(fu$full - fu$quad) / base
  full_failed <- sum(!is.finite(d_full)); d_full[!is.finite(d_full)] <- Inf     # a node where `full` fails counts as infinitely far off
  full_med <- stats::median(d_full)
  # quad against the 25-point rule at the same nodes: reported, no rule
  big <- function(x) if (any(is.finite(x))) max(x[is.finite(x)]) else NA_real_
  d25 <- abs(fu$quad - fu$quad25) / fu$sd_model
  s25 <- abs(fu$sd_quad / fu$sd_quad25 - 1)

  move <- abs(s$quad - s$mode) / s$sd_model
  row <- data.frame(dataset_id = id, rate_id = rec$rate_id, n_sparse = nrow(n), n_scored = nrow(s), n_cells0 = sum(cells == 0), n_cells12 = sum(cells > 0),
                    se_mode = at("mode", "se"), se_normal = at("normal", "se"), se_curv = at("curv", "se"), se_quad = at("quad", "se"),
                    se_change_pct = 100 * (at("quad", "se") / at("mode", "se") - 1),
                    cov_mode = at("mode", "coverage"), cov_normal = at("normal", "coverage"), cov_curv = at("curv", "coverage"), cov_quad = at("quad", "coverage"),
                    cov_cal_mode = at("mode", "coverage_cal"), cov_cal_quad = at("quad", "coverage_cal"),
                    time_fit = rec$fit_seconds, time_quad = rec$quad_seconds, time_ratio = rec$quad_seconds / rec$fit_seconds,
                    full_n = nrow(fu), full_failed = full_failed, full_med_sd = full_med,
                    quad25_max_sd = big(d25), quad25_sd_max_rel = big(s25), n_zero = sum(n$n_zero), rebuild_seconds = rec$rebuild_seconds,
                    unstable_sparse = mean(n$unstable), unstable_scored = mean(s$unstable),
                    move_median_sd = stats::median(move), move_q90_sd = unname(stats::quantile(move, 0.9)),
                    n_eval = rec$n_eval[["total"]], sec_per_eval = rec$sec_per_eval, fit_source = rec$fit_source, stringsAsFactors = FALSE)
  nodes_out <- data.frame(dataset_id = id, s[, c("karyotype", "y0", "y1", "mode", "sd_model", "sd_cal", "normal", "sd_normal", "curv", "sd_curv", "quad", "sd_quad", "quad7", "sd_quad7", "quad25", "sd_quad25", "n_zero", "unstable")],
                          shift = shift, truth = truth_rel, stringsAsFactors = FALSE)
  list(row = row, groups = groups, nodes = nodes_out)
}

# The rule of part 3 on the 12 data sets. A tie counts as not met.
kup3_decide <- function(d, time_alone_beats_shortcut = KUP3$time_alone_beats_shortcut) {
  if (nrow(d) != KUP3$n_sets) kup3_defect(sprintf("the rule needs %d data sets, not %d", KUP3$n_sets, nrow(d)))
  tol <- 1e-12
  se_better <- (d$se_mode - d$se_quad) > tol * pmax(d$se_mode, d$se_quad)
  cov_better <- (abs(d$cov_mode - 0.95) - abs(d$cov_quad - 0.95)) > tol
  time_ok <- d$time_quad <= KUP3$time_ratio * d$time_fit
  se_better[is.na(se_better)] <- FALSE; cov_better[is.na(cov_better)] <- FALSE; time_ok[is.na(time_ok)] <- FALSE
  r1 <- sum(se_better) >= KUP3$sets_needed
  r2 <- sum(cov_better) >= KUP3$sets_needed
  r3 <- all(time_ok)
  n_full <- sum(d$full_med_sd > KUP3$full_line, na.rm = TRUE)
  shortcut <- n_full >= KUP3$full_sets
  time_only <- r1 && r2 && !r3
  reading <- if (r1 && r2 && r3) "M5 may be proposed at G2B" else
             if (time_only && (time_alone_beats_shortcut || !shortcut)) "M5 closes; time alone closed it" else
             if (shortcut) "not decided by this shortcut" else "M5 closes"
  list(rule1_sets = sum(se_better), rule1_met = r1, rule1_sign_p = stats::pbinom(sum(se_better) - 1L, nrow(d), 0.5, lower.tail = FALSE),
       rule2_sets = sum(cov_better), rule2_met = r2, rule3_sets = sum(time_ok), rule3_met = r3, full_sets_above = n_full, shortcut_condition = shortcut, only_rule3_failed = time_only,
       reading = reading)
}

kup3_score <- function(study, root) {
  kup3_spec_gate(study)
  out <- file.path(root, "score")
  summary_dir <- file.path(study, "results_local", "ua", "p3", basename(root))
  kua2_assert_out(out, root)
  if (file.exists(out) || file.exists(summary_dir)) kup3_defect("refused: the scoring of this label exists already (it runs once)")
  man <- kl2g_read_plain(file.path(root, "tables", KUP3$manifest))
  psha <- man$sha256[man$role == "pilot"]
  if (length(psha) != 1L) kup3_defect("the manifest names no pilot table")
  kup3_pilot_gate(study, psha)
  kup3_manifest_check(root, KUP3$manifest, KUP3$list_file)
  kup3_manifest_check(root, KUP3$count_manifest, KUP3$counts_file)
  sets <- kl2g_read_table(file.path(root, "tables", KUP3$list_file))
  if (nrow(sets) != KUP3$n_sets || anyDuplicated(sets$dataset_id)) kup3_defect(sprintf("the list does not hold %d data sets", KUP3$n_sets))
  counts <- kl2g_read_plain(file.path(root, "tables", KUP3$counts_file))
  missing_rec <- Filter(function(i) { f <- kup3_values_file(root, sets$rate_id[i], sets$dataset_id[i]); !(file.exists(f) && file.exists(paste0(f, ".run.tsv"))) }, seq_len(nrow(sets)))
  if (length(missing_rec)) kup3_missing(paste("the value records are not complete; missing:", paste(sets$dataset_id[unlist(missing_rec)], collapse = ", ")))
  res <- list(); src <- list()
  for (i in seq_len(nrow(sets))) {
    id <- sets$dataset_id[i]; rate <- sets$rate_id[i]
    V <- kus_read_completed(kup3_values_file(root, rate, id))
    if (!identical(V$rec$format, KUP3$format) || !identical(as.character(V$rec$dataset_id), id)) kup3_defect(paste("a value record holds another data set or format:", id))
    tf <- file.path(kl2g_abs(KL2G$src$run2, study), "truths", "truth", rate, paste0(id, "__truth.rds"))
    tr <- kus_read_completed(tf)
    if (is.null(tr)) kup3_missing(paste("the truth object is missing or not completed:", tf))
    if (!identical(as.character(tr$rec$dataset_id), id) || !identical(as.character(tr$rec$status), "ok")) kup3_defect(paste("the truth object is not usable:", id))
    z <- kup3_score_one(V$rec, tr$rec$truth$nodes)
    want <- as.integer(counts$n_scored[counts$dataset_id == id])
    if (length(want) != 1L || z$row$n_scored != want) kup3_defect(sprintf("%s: %d scored nodes, the count step found %s", id, z$row$n_scored, paste(want, collapse = ",")))
    res[[i]] <- z
    src[[i]] <- data.frame(dataset_id = id, values_sha256 = V$sha, truth_sha256 = tr$sha, stringsAsFactors = FALSE)
  }
  bind <- function(x) { y <- do.call(rbind, x); rownames(y) <- NULL; y }
  d <- bind(lapply(res, function(z) z$row))
  d$base_seed <- sets$base_seed[match(d$dataset_id, sets$dataset_id)]
  dec <- kup3_decide(d)
  reading <- data.frame(item = c("n_sets", "n_bases", names(dec)), value = c(nrow(d), length(unique(d$base_seed)), vapply(dec, function(x) format(x, digits = 6), "")), stringsAsFactors = FALSE)
  part <- paste0(out, ".partial")
  unlink(part, recursive = TRUE)
  dir.create(part, recursive = TRUE, showWarnings = FALSE)
  w <- function(x, n) kn_run2_write_tsv(x, file.path(part, n))
  w(d, "p3_datasets.tsv"); w(bind(lapply(res, function(z) z$groups)), "p3_groups.tsv"); w(bind(lapply(res, function(z) z$nodes)), "p3_nodes.tsv")
  w(reading, "p3_reading.tsv"); w(bind(src), "p3_sources.tsv")
  if (!file.rename(part, out)) kup3_defect("could not rename the score folder")
  dir.create(summary_dir, recursive = TRUE, showWarnings = FALSE)
  for (n in c("p3_datasets.tsv", "p3_groups.tsv", "p3_reading.tsv")) if (!file.copy(file.path(out, n), file.path(summary_dir, n))) kup3_defect(paste("could not copy the summary:", n))
  cat(sprintf("P3 scored: %d data sets, %d base seeds\n", nrow(d), length(unique(d$base_seed))))
  for (i in seq_len(nrow(reading))) cat(sprintf("  %s: %s\n", reading$item[i], reading$value[i]))
  invisible(list(d = d, decision = dec))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_p3_score_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_p3_pick_Ver2.R"))
  kup3_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  usage <- "usage: kn_ua_p3_score_Ver2.R --root ROOT"
  if (length(args) != 2L || args[[1L]] != "--root") stop(usage, call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  r <- tryCatch({
    root <- kup3_root(KN_STUDY, args[[2L]])
    kua2_guard_on(KN_STUDY)
    kn_split_guard_start()                        # the split guard (kua2_guard_on has started it already; named here for R/kn_split_guard_check.R)
    kup3_score(KN_STUDY, root)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- kup3_exit_code(r)
    message("kn_ua_p3_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
