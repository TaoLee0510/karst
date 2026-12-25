# kn_l2d_a4c_fc_checks.R -- the forecast side of the checks of stage 2 of amendment 4 (line L2d): check 2 (check forecasts), check 3 (N against the stored T record), check 4 (per forecast), the probe,
# the classification of a forecast table and the timing summary.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.6, 2.10, 3.13, 3.19, 5; design/D2d_COUPLING_FC_r4.md 6.
# Originals. R/kn_l2d_a4o_fc_checks_Ver2.R (sha256 ba3cbdcc...) is sourced UNCHANGED for kl2f_info, kl2f_fit_info, kl2f_classify, kl2f_engine_share, kl2f_perfc_row (with kl2f_one_sided) and
# kl2f_read_sacct. kn_a4c_fc_compare_one follows kl2f_compare_one of that file (the fields include fit_ids; N's f0 and map means within 1e-12); kn_a4c_probe_row follows kl2f_probe_row (the outside
# rule is asked for U3 and U4 only); the N check, the scopes and the timing summary are new. Full hashes: log/L2D_A4_2.1a.md.
#
# L2D-A4c fix1: second version (fix round L2D_A4_2.1a_fix): M2, S1 to S6, the class names the scorer reads, remarks 3 and 6.
# L2D-A4c fix1 (begin)
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R nodes    --l2d-root DIR --run2-root DIR                                       node names of the check forecasts
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R checkfc  --l2d-root DIR --run2-root DIR --node-kinds FILE                     check 2, and check 3 of the check rows of N
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R probe    --l2d-root DIR --stagec-root DIR --states FILE --jobs FILE           the probe                                  (R_LIBS = lib_l2d_form3)
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R perfc    --l2d-root DIR --stagec-root DIR --scope timing|all                  checks 3 and 4 on the new forecasts        (R_LIBS = lib_l2d_form3)
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R classify --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--stagec-root DIR] [--run2-root DIR]
#   Rscript R/kn_l2d_a4c_fc_checks_Ver2.R timing   --l2d-root DIR                                                       the timing summary (no score); [--sacct FILE --jobs FILE]
# L2D-A4c fix1 (end)
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. No mode runs a fit or an engine. Nothing is overwritten.

# For a file or test that sources this one (it has set KN_STUDY): the definitions needed here. Run as a script, this block is skipped and the script
# block at the end sources everything in the order of rule 1 (kn_boot_guard first; kn_run2_lib.R before any file that needs it when it is sourced).
# L2D-A4c fix1 (begin)
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4c_fc_checks_Ver2.R")) {
  if (!exists("kn_a4c_stop", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_tasks.R"))
  if (!exists("kn_a4c_fc_rows", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_fc_lib.R"))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_settings_Ver2.R"))
  if (!exists("kl2f_perfc_row", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4o_fc_checks_Ver2.R"))
  if (!exists("kn_a4c_mode_classify", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_checks_Ver2.R"))
}
# L2D-A4c fix1 (end)
.kn_a4c_scopes <- list(timing = c("timing_u1", "timing_alfak_dev", "timing_alfak_main", "timing_neutral"),
                       all = c("timing_u1", "timing_alfak_dev", "timing_alfak_main", "timing_neutral", "main_forms", "main_alfak_dev", "main_alfak_main", "main_neutral"))
# L2D-A4c fix1 (begin)
# remark 3: the (kind, member) of a table's asserted count follows from its name; a rerun table has none
kn_a4c_count_of <- function(name) if (startsWith(name, "rerun_")) NULL else c(sub("_.*", "", name), sub("^[^_]*_", "", name))
# L2D-A4c fix1 (end)
# A forecast table of the label, with the count of the settings.
kn_a4c_fc_table <- function(root, name) {
  t <- kn_a4c_read_split(file.path(root, "tables", KL2F$tables[[name]]))
# L2D-A4c fix1 (begin)
  w <- kn_a4c_count_of(name)
  if (!is.null(w)) kn_a4c_count(sprintf("rows of the %s forecast table", name), nrow(t), KL2A4C$fc_counts[[w[1L]]][[w[2L]]])
# L2D-A4c fix1 (end)
  t$table_name <- name
  t
}
# ---- the newest classification of each table: which ids it names as final failures ---------------------------------------------
# L2D-A4c fix1 (begin)
kn_a4c_final_ids <- function(dir, suffix, pick = function(t) t$row_id[t$class %in% kn_a4c_final]) {
  kn_run2_assert_guard()
  fs <- list.files(dir, pattern = paste0("__[0-9]{8}T[0-9]{6}__", suffix, "[.]tsv$"))
  if (!length(fs)) return(character(0))
  tag <- sub(paste0("__[0-9]{8}T[0-9]{6}__", suffix, "[.]tsv$"), "", fs)
  unlist(lapply(unique(tag), function(g) pick(kn_a4c_read_plain(file.path(dir, sort(fs[tag == g], method = "radix")[sum(tag == g)])))))
}
# The fit ids that are final failures of the new label's fits (N1): a forecast of one of them is an outcome, a forecast of a pending fit stays pending.
kn_a4c_fit_final <- function(root) kn_a4c_final_ids(file.path(root, "failed"), "fit_rows")
# The forecast ids that the newest classification of their table holds as "the fit is a final failure" (column fit_final).
kn_a4c_fc_fit_final <- function(root) kn_a4c_final_ids(file.path(root, "failed"), "fc_rows", function(t) {
  kn_a4c_chk("fit_final" %in% names(t), "a forecast rows file has no column fit_final: it was written by another version of the classification")
  t$row_id[t$fit_final %in% "TRUE"]
})
# L2D-A4c fix1 (end)
# ---- check 2 ------------------------------------------------------------------------------------------------------------------
kn_a4c_near <- function(a, b) is.numeric(a) && is.numeric(b) && length(a) == length(b) && identical(is.na(a), is.na(b)) && all(abs(a - b) <= 1e-12 * pmax(1, abs(b)), na.rm = TRUE)
# The fields that differ between a new check record and the stored one. alfak: the eleven fields of item R (S4 9.3), fit_ids included. N: the same, with the Q5 bound for extra$f0 and map$mean.
kn_a4c_fc_differ <- function(new, old, method) {
  d <- kl1f_item_r(new$rec, old$rec)$differ
  if (method != "ref_neutral") return(d)
  d <- setdiff(d, "map")
  a <- new$rec$map; b <- old$rec$map
  if (is.null(a) || is.null(b)) { if (!identical(a, b)) d <- c(d, "map") } else if (!identical(as.character(a$k), as.character(b$k)) || !kn_a4c_near(a$mean, b$mean)) d <- c(d, "map")
  fa <- new$rec$extra$f0; fb <- old$rec$extra$f0
  if (is.null(fa) || is.null(fb) || !kn_a4c_near(fa, fb)) d <- c(d, "f0")
  d
}
kn_a4c_fc_compare_one <- function(new, old, rerun, method, kind_of) {
  r <- function(outcome, differ = "", new_kind = NA_character_, old_kind = NA_character_) list(outcome = outcome, differ = differ, new_kind = new_kind, old_kind = old_kind)
  if (!kl1f_done(old)) return(r("no_stored_record"))
  if (!kl1f_done(new)) return(r("new_record_missing"))
  d <- kn_a4c_fc_differ(new, old, method)
  if (!length(d)) return(r("equal"))
  kn <- kind_of(new$node); ko <- kind_of(old$node); d1 <- paste(d, collapse = ",")
  if (is.na(kn) || is.na(ko)) return(r("differ_unknown_kind", d1, kn, ko))
  if (identical(kn, ko)) return(r("differ_same_kind", d1, kn, ko))
  if (!kl1f_done(rerun) || !identical(kind_of(rerun$node), ko)) return(r("rerun_pending", d1, kn, ko))
  d2 <- kn_a4c_fc_differ(rerun, old, method)
  if (!length(d2)) r("equal_after_rerun", d1, kn, ko) else r("rerun_differs", paste(d2, collapse = ","), kn, ko)
}
kn_a4c_check_fc_rows <- function(root) do.call(rbind, lapply(.kn_a4c_check_tables, function(n) kn_a4c_fc_table(root, n)))
kn_a4c_check_infos <- function(p, root, run2) {
  stored <- kl2f_info(run2, p$method, p$rate_id, p$row_id)
  new <- kl2f_info(kn_a4c_fc_write_root(root, "check"), p$method, p$rate_id, p$row_id)
  rerun <- kl2f_info(kn_a4c_fc_write_root(root, "check_rerun"), p$method, p$rate_id, p$row_id)
  kn_a4c_chk(!identical(kl1f_norm(new$file), kl1f_norm(stored$file)), "the new and the stored record are one file: nothing would be compared")
  list(new = new, stored = stored, rerun = rerun)
}
kn_a4c_fc_nodes <- function(root, run2) {
  tab <- kn_a4c_check_fc_rows(root)
  x <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) {
    z <- kn_a4c_check_infos(tab[i, ], root, run2)
    data.frame(row_id = tab$row_id[i], side = names(z), node = vapply(z, function(v) v$node, ""), done = vapply(z, kl1f_done, NA), stringsAsFactors = FALSE)
  }))
  miss <- sum(!x$done & x$side != "rerun")
  x <- x[!is.na(x$node), c("row_id", "side", "node"), drop = FALSE]
  again <- dir.exists(file.path(kn_a4c_fc_write_root(root, "check_rerun"), "forecasts"))
  name <- paste0("l2d_a4c_check_fc_nodes", if (again) "_after_rerun", if (miss) paste0("_incomplete__", kn_a4c_stamp()), ".tsv")
  kn_a4c_chk(!file.exists(file.path(root, "tables", name)), paste("the node list exists already:", name))
  kn_run2_write_tsv(x, file.path(root, "tables", name))
  kn_a4c_say("nodes: %d row(s), records expected %d (new and stored), found %d, one more run %d; written %s", nrow(tab), 2L * nrow(tab), sum(x$side %in% c("new", "stored")), sum(x$side == "rerun"), name)
  if (miss) 1L else 0L
}
# ---- check 3 ------------------------------------------------------------------------------------------------------------------
# One N record against the stored T record of its data set (and T's forecast record: engine, seeds, start, data set). Returns the reasons why not; character(0) when it holds.
# L2D-A4c fix1 (begin)
# S5: an N without a forecast is an outcome only when the stored T record of the same data set holds the same recorded outcome (the data set is unusable: T's status; the start mean fitness is
# not positive: f0 of T's target record). The return then has the attribute `outcome`. A lost or missing T record gives its own reason and the attribute `t_missing`: it is not a failed N.
kn_a4c_n_reasons <- function(p, info, t_info, target) {
  if (!kl1f_done(info)) return("the N record is missing or not completed")
  x <- info$rec; why <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) why <<- c(why, msg)
  lost <- function(msg) structure(c(why, msg), t_missing = TRUE)
  st <- unname(x$status)
  add(!any(grepl("^engine error", st)), "an engine error is recorded")
  if (is.null(x$map) || is.null(x$engine)) {
    s <- unique(as.character(st))
    if (!kl1f_done(t_info)) return(lost("the stored T record is missing"))
    if (identical(s, KL2A4C$n_start_fitness) && is.null(target)) return(lost("the stored T record is missing (no target record)"))
    holds <- (identical(s, KL2A4C$n_unusable) && identical(unique(as.character(unname(t_info$rec$status))), s)) || (identical(s, KL2A4C$n_start_fitness) && identical(target$f0, s))
    if (holds && !is.na(info$parent_sha) && identical(info$parent_sha, t_info$parent_sha) && !length(why)) return(structure(character(0), outcome = s))
    return(c(why, "N has no map or no engine (a failed N)"))
  }
  if (is.null(target)) return(lost("the stored T record is missing"))
  if (!kl1f_done(t_info)) return(lost("the forecast record of T is missing"))
# L2D-A4c fix1 (end)
  rs <- target$ref_set; ok <- is.finite(rs$fitness) & rs$viable %in% TRUE
  add(identical(as.character(x$map$k), as.character(rs$karyotype[ok])), "the reference set differs from the target record's")
  f0 <- x$extra$f0
  P <- target$parent; w <- unname(P[rs$karyotype[ok]]); w[is.na(w)] <- 0
  add(is.numeric(target$f0) && kn_a4c_near(f0, target$f0), "f0 differs from the target record's")
  add(sum(w) > 0 && kn_a4c_near(f0, sum(w * rs$fitness[ok]) / sum(w)), "f0 is not the parent's mean of the target record's fitness")
  add(kn_a4c_near(x$map$mean, rep(f0, nrow(x$map))), "the map's values are not f0")
  hz <- as.character(KR2$horizons)
  add(identical(as.character(names(x$status)), hz) && setequal(c(names(target$horizons), target$unscored_horizons), hz), "the horizons differ from the target record's")
  add(identical(x$x0, t_info$rec$x0), "the start differs from T's")
  add(!is.na(info$parent_sha) && identical(info$parent_sha, t_info$parent_sha), "the data set (parent) differs from T's")
  br <- kl2f_beta_row(p$arm, p$beta_own)
  add(isTRUE(abs(x$beta_forecast - br) <= 1e-12 * br), "the forecast rate is not the arm's")
  add(isTRUE(abs(target$beta_own - p$beta_own) <= 1e-12 * p$beta_own), "the own rate differs from the target record's")
  add(isTRUE(abs(x$extra$beta_own - p$beta_own) <= 1e-12 * p$beta_own), "the N record's own rate differs from the row's")
  add(identical(x$engine$abm_seeds, t_info$rec$engine$abm_seeds) && identical(x$engine$settings, t_info$rec$engine$settings) && identical(x$engine$build$build_id, t_info$rec$engine$build$build_id), "the engine (seeds, settings, build) differs from T's")
  why
}
# The stored T record and T's forecast record of a data set, below stage C's folder (the new rows) or run2 (the check rows).
kn_a4c_t_records <- function(troot, rate_id, dataset_id) {
  kn_run2_assert_guard()
  f <- file.path(troot, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))
  list(info = kl2f_info(troot, "ref_true_landscape", rate_id, kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none")), target = if (file.exists(f)) readRDS(f) else NULL)
}
kn_a4c_fc_checkfc <- function(root, run2, kinds_file) {
  done_file <- file.path(root, "tables", "l2d_a4c_check_fc.tsv")
  kn_a4c_chk(!file.exists(done_file), "tables/l2d_a4c_check_fc.tsv exists: check 2 of this label has passed once")
  kind_of <- kn_a4c_kind_of(kinds_file)
  tab <- kn_a4c_check_fc_rows(root)
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    z <- kn_a4c_check_infos(p, root, run2)
    v <- kn_a4c_fc_compare_one(z$new, z$stored, z$rerun, p$method, kind_of)
    n3 <- ""
    if (p$method == "ref_neutral") { tr <- kn_a4c_t_records(run2, p$rate_id, p$dataset_id); n3 <- paste(kn_a4c_n_reasons(p, z$new, tr$info, tr$target), collapse = "; ") }
    data.frame(row_id = p$row_id, table_name = p$table_name, dataset_id = p$dataset_id, member = kn_a4c_member_of(p), arm = p$arm, outcome = v$outcome, differ = v$differ, n_target = n3,
               new_node = z$new$node, old_node = z$stored$node, new_kind = v$new_kind, old_kind = v$old_kind, has_map = kl1f_done(z$new) && !is.null(z$new$rec$map), stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, rows)
  pass <- x$outcome %in% c("equal", "equal_after_rerun") & !nzchar(x$n_target)
  pending <- x$outcome == "rerun_pending" & !nzchar(x$n_target)
  cnt <- do.call(rbind, lapply(split(seq_len(nrow(x)), paste(x$member, x$arm)), function(i)
    data.frame(member = x$member[i[1L]], arm = x$arm[i[1L]], n_expected = length(i), n_compared = sum(x$outcome[i] %in% c("equal", "equal_after_rerun", "differ_same_kind", "differ_unknown_kind", "rerun_differs", "rerun_pending")),
               n_pass = sum(pass[i]), n_map = sum(x$has_map[i]), stringsAsFactors = FALSE)))
  cnt <- cnt[order(cnt$member, cnt$arm, method = "radix"), ]
  for (i in seq_len(nrow(cnt))) kn_a4c_say("check 2, %s, arm %s: %d expected, %d compared, %d pass", cnt$member[i], cnt$arm[i], cnt$n_expected[i], cnt$n_compared[i], cnt$n_pass[i])
  # a member and arm with no forecast map in the new records compared no forecast: that is not a pass
  no_map <- cnt$n_map == 0L
  ok <- nrow(x) > 0L && all(pass) && !any(no_map)
  wait <- !ok && any(pending) && all(pass | pending)
  if (!wait && any(no_map)) kn_a4c_say("STOP S-A4-2: check 2 compared no forecast map for: %s", paste(cnt$member[no_map], cnt$arm[no_map], collapse = ", "))
  name <- if (ok) "l2d_a4c_check_fc" else sprintf("l2d_a4c_check_fc_%s__%s", if (wait) "pending" else "failed", kn_a4c_stamp())
  kn_run2_write_tsv(x, file.path(root, "tables", paste0(name, ".tsv")))
  kn_run2_write_tsv(cnt, file.path(root, "tables", paste0(sub("check_fc", "check_fc_counts", name), ".tsv")))
  if (wait) {
    rf <- file.path(root, "tables", "l2d_a4c_check_fc_rerun_rows.tsv")
    kn_a4c_chk(!file.exists(rf), "the list of rows for one more run exists: the one more run has been asked once")
    kn_run2_write_tsv(x[pending, c("row_id", "table_name", "old_node", "old_kind")], rf)
    kn_a4c_say("PENDING: %d row(s) differ between two kinds of node: one more run on the stored side's kind (fc_make_tasks rerun; tables/l2d_a4c_check_fc_rerun_rows.tsv names the kind)", sum(pending))
  }
  if (!ok && !wait) kn_a4c_say("STOP S-A4-2: check 2 or check 3 fails for %d check row(s): %s", sum(!pass), paste(unique(paste(x$outcome[!pass], x$differ[!pass], x$n_target[!pass])), collapse = " | "))
  if (ok) 0L else 1L
}
# ---- checks 3 and 4 on the new forecasts --------------------------------------------------------------------------------------
# The record of the default form (F-L2d-U0) of a row's (data set, arm): stage C's stored record in the oracle arm, the new one in the default arm.
kn_a4c_default_of <- function(p, root, stagec) {
  from <- if (p$arm == "oracle") stagec else root
  id <- kn_run2_fc_id(p$dataset_id, "karst", p$arm, "F-L2d-U0")
  list(info = kl2f_info(from, "karst", p$rate_id, id), id = id, from = from)
}
# L2D-A4c fix1 (begin)
# S4: FC 6 (b) of one completed forecast with an engine against the stored T record of its data set: engine seeds, horizons, replicates, settings, parent; the rate is the arm's own from the row
# (T runs at the true rate in both arms). `x`, `t`: the two forecast records.
kn_a4c_id_b_T <- function(x, t, d, beta_row, parent_x, parent_T) {
  if (is.null(x$engine)) return(list(ok = NA, reason = ""))
  if (is.null(t$engine)) return(list(ok = FALSE, reason = "the stored T record has no engine"))
  bad <- character(0)
  if (!isTRUE(length(x$beta_forecast) == 1L && abs(x$beta_forecast - beta_row) <= 1e-12 * beta_row)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(x$engine$settings, t$engine$settings) || !identical(x$engine$settings, KE2$abm) || !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) ||
      !identical(as.integer(t$engine$replicates), KL1F$engine_replicates) || !identical(x$engine$test_override, FALSE) || !identical(t$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  if (!identical(x$engine$abm_seeds, t$engine$abm_seeds) || !identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")
  if (!identical(x$engine$build$build_id, t$engine$build$build_id)) bad <- c(bad, "b4: engine build")
  if (!(identical(parent_x, parent_T) && !is.na(parent_x))) bad <- c(bad, "b5: parent")
  if (!identical(names(x$status), names(t$status)) || !length(names(x$status))) bad <- c(bad, "b6: horizons")
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))
}
# `t_of`: the forecast record of T of a data set (kl2f_info). `fit_fc`: the forecast ids the newest classification holds as a final failure of the fit.
# S2: a fit with a completed record now is never a final failure.
kn_a4c_perfc_one <- function(p, root, stagec, final_fc, final_fit, fit_fc, t_of) {
  info <- kl2f_info(root, p$method, p$rate_id, p$row_id)
  fit_root <- kn_a4c_fit_root(p$fit_from, root, stagec, NA_character_)
  fit <- kl2f_fit_info(fit_root, p$rate_id, p$fit_ids, p$method)
  outside <- NA_integer_; missing_value <- FALSE
  if (identical(fit$status, "ok")) {
    kn_run2_assert_guard(); r <- readRDS(fit$file); n <- r$extra$map_outside_Rd
    if (!is.null(n)) outside <- as.integer(n)
    missing_value <- !is.null(r$map) && is.na(outside)
  }
  self <- p$method == "karst" && p$variant == "F-L2d-U0" && p$arm == "default"
  def <- if (self) NULL else kn_a4c_default_of(p, root, stagec)
  dfit <- function() kl2f_fit_info(stagec, p$rate_id, kn_run2_fit_id(p$dataset_id, "karst", p$arm, "L2d-U0"), "karst")
  o <- kl2f_perfc_row(p, info, fit, if (self) info else def$info, outside, dfit, missing_value)
  o$state <- o$outcome; o$id_bT <- NA; o$t_missing <- FALSE
  if (o$outcome == "no_forecast") o$state <- if (p$row_id %in% final_fc) "no_forecast_final" else
    if (!isTRUE(fit$completed) && p$fit_ids %in% final_fit && p$row_id %in% fit_fc) "fit_final_failure" else "no_forecast_pending"
  else if (self) { o$id_b <- NA; o$id_c <- NA; o$state <- "self_default" }
  else if (o$outcome == "no_default") o$state <- if (def$id %in% final_fc || (!isTRUE(dfit()$completed) && dfit()$id %in% final_fit)) "default_final_failure" else "default_missing"
  if (kl1f_done(info) && !is.null(info$rec$engine)) {                       # S4, whether or not the default has an engine; F-L2d-U0 itself included
    t <- t_of(p$rate_id, p$dataset_id)
    if (!kl1f_done(t)) o$t_missing <- TRUE else {
      bt <- kn_a4c_id_b_T(info$rec, t$rec, p$dataset_id, kl2f_beta_row(p$arm, p$beta_own), info$parent_sha, t$parent_sha)
      o$id_bT <- bt$ok
      if (isFALSE(bt$ok)) o$reason <- paste(c(o$reason[nzchar(o$reason)], paste("against T:", bt$reason)), collapse = "; ")
    }
  }
  o$table_name <- p$table_name
  o
}
# T's forecast record of each data set below `troot`, read once.
kn_a4c_t_of <- function(troot) {
  seen <- new.env(parent = emptyenv())
  function(rate_id, dataset_id) {
    k <- paste(rate_id, dataset_id)
    if (is.null(seen[[k]])) seen[[k]] <- kl2f_info(troot, "ref_true_landscape", rate_id, kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"))
    seen[[k]]
  }
}
# L2D-A4c fix1 (end)
# The stops of check 4. forms: (a), (b) S-A4-2; (c), a karyotype outside R_d, no map_outside_Rd, one unexplained side S-A4-6. alfak: any of them S-A4-6.
kn_a4c_perfc_verdict <- function(x, scope) {
  form <- x$method == "karst"
# L2D-A4c fix1 (begin)
  bad_ab <- x$id_a %in% FALSE | x$id_b %in% FALSE | x$id_bT %in% FALSE
# L2D-A4c fix1 (end)
  bad_c <- x$id_c %in% FALSE | (!is.na(x$map_outside_Rd) & x$map_outside_Rd > 0L) | x$map_outside_Rd_missing %in% TRUE | x$one_sided %in% "unexplained"
  # deferred: the default of a default-arm row is the new F-L2d-U0 forecast, which is a main row
  x$state[x$state == "default_missing" & x$arm == "default" & scope == "timing"] <- "deferred"
  accounted <- x$state %in% c("no_forecast_final", "fit_final_failure", "self_default", "deferred", "default_final_failure")
  short <- x$state %in% c("no_forecast_pending", "default_missing") |
           (x$state == "checked" & is.na(x$id_b) & !(x$one_sided %in% c("no_engine_both", "explained_fit_error", "engine_error", "recorded_outcome"))) |
           (!(x$state %in% c("no_forecast_final", "fit_final_failure", "no_forecast_pending")) & is.na(x$id_a))
  member <- ifelse(x$method == "karst", x$variant, x$method)
  cnt <- do.call(rbind, lapply(split(seq_len(nrow(x)), paste(member, x$arm)), function(i)
# L2D-A4c fix1 (begin)
    data.frame(member = member[i[1L]], arm = x$arm[i[1L]], n_expected = length(i), a_evaluated = sum(!is.na(x$id_a[i])), b_evaluated = sum(!is.na(x$id_b[i])), c_evaluated = sum(!is.na(x$id_c[i])), bT_evaluated = sum(!is.na(x$id_bT[i])),
# L2D-A4c fix1 (end)
               n_self = sum(x$state[i] == "self_default"), n_deferred = sum(x$state[i] == "deferred"), n_final_outcome = sum(x$state[i] %in% c("no_forecast_final", "fit_final_failure", "default_final_failure")),
               n_short = sum(short[i]), stringsAsFactors = FALSE)))
  cnt <- cnt[order(cnt$member, cnt$arm, method = "radix"), ]
  need_b <- cnt$n_expected - cnt$n_self - cnt$n_deferred - cnt$n_final_outcome > 0L
  cnt$empty <- cnt$a_evaluated < 1L | (need_b & (cnt$b_evaluated < 1L | (cnt$member %in% KL2F$fc_variants & cnt$c_evaluated < 1L)))
  list(x = x, counts = cnt, s2 = sum(form & bad_ab), s6 = sum((form & bad_c) | (!form & (bad_ab | bad_c))), short = sum(short), empty = sum(cnt$empty), accounted = sum(accounted))
}
kn_a4c_fc_perfc <- function(root, stagec, scope) {
  kn_a4c_chk(scope %in% names(.kn_a4c_scopes), "--scope must be timing or all")
  names_ <- .kn_a4c_scopes[[scope]]
  tabs <- lapply(names_, function(n) kn_a4c_fc_table(root, n))
  tab <- do.call(rbind, tabs)
  kn_a4c_chk(!anyDuplicated(tab$row_id), "a forecast id is in two tables")
# L2D-A4c fix1 (begin)
  final_fc <- kn_a4c_final_ids(file.path(root, "failed"), "fc_rows"); final_fit <- kn_a4c_fit_final(root); fit_fc <- kn_a4c_fc_fit_final(root); t_of <- kn_a4c_t_of(stagec)
# L2D-A4c fix1 (end)
  # check 4: the forms and alfak
  a <- tab[tab$method != "ref_neutral", , drop = FALSE]
# L2D-A4c fix1 (begin)
  x <- do.call(rbind, lapply(seq_len(nrow(a)), function(i) kn_a4c_perfc_one(a[i, ], root, stagec, final_fc, final_fit, fit_fc, t_of)))
# L2D-A4c fix1 (end)
  vd <- kn_a4c_perfc_verdict(x, scope)
  # check 3: every new N
  nn <- tab[tab$method == "ref_neutral", , drop = FALSE]
  nres <- do.call(rbind, lapply(seq_len(nrow(nn)), function(i) {
    p <- nn[i, ]
    tr <- kn_a4c_t_records(stagec, p$rate_id, p$dataset_id)
    why <- kn_a4c_n_reasons(p, kl2f_info(root, p$method, p$rate_id, p$row_id), tr$info, tr$target)
# L2D-A4c fix1 (begin)
    out <- attr(why, "outcome")
    data.frame(row_id = p$row_id, dataset_id = p$dataset_id, arm = p$arm, pass = !length(why), outcome = if (is.null(out)) NA_character_ else out, t_missing = isTRUE(attr(why, "t_missing")),
               reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)
  }))
  # S4, S5: a lost or missing T record is its own stop; an arm in which no N was compared (all were outcomes) is not a pass
  lost <- sort(unique(c(x$dataset_id[x$t_missing %in% TRUE], nres$dataset_id[nres$t_missing])), method = "radix")
  none <- vapply(sort(unique(nres$arm)), function(ar) !any(nres$pass & is.na(nres$outcome) & nres$arm == ar), NA)
  ok <- nrow(x) > 0L && nrow(nres) > 0L && !vd$s2 && !vd$s6 && !vd$short && !vd$empty && all(nres$pass) && !length(lost) && !any(none)
# L2D-A4c fix1 (end)
  file <- function(stem) file.path(root, "tables", if (ok) sprintf("%s_%s.tsv", stem, scope) else sprintf("%s_%s_failed__%s.tsv", stem, scope, kn_a4c_stamp()))
  kn_a4c_chk(!file.exists(file.path(root, "tables", sprintf("l2d_a4c_fc_perfc_%s.tsv", scope))), "the per-forecast check of this scope has passed once")
  kn_run2_write_tsv(vd$x, file("l2d_a4c_fc_perfc")); kn_run2_write_tsv(vd$counts, file("l2d_a4c_fc_perfc_counts")); kn_run2_write_tsv(nres, file("l2d_a4c_fc_ncheck"))
  cnt <- vd$counts
# L2D-A4c fix1 (begin)
  for (i in seq_len(nrow(cnt))) kn_a4c_say("check 4, %s, arm %s: %d expected; (a) %d, (b) %d, (b) against T %d, (c) %d; default itself %d, deferred %d, outcome of a final failure %d, short %d",
                                           cnt$member[i], cnt$arm[i], cnt$n_expected[i], cnt$a_evaluated[i], cnt$b_evaluated[i], cnt$bT_evaluated[i], cnt$c_evaluated[i], cnt$n_self[i], cnt$n_deferred[i], cnt$n_final_outcome[i], cnt$n_short[i])
  for (ar in sort(unique(nres$arm))) kn_a4c_say("check 3, neutral, arm %s: %d expected, %d compared and equal, %d the recorded outcome of the data set", ar, sum(nres$arm == ar),
                                                sum(nres$pass[nres$arm == ar] & is.na(nres$outcome[nres$arm == ar])), sum(!is.na(nres$outcome[nres$arm == ar])))
  if (any(!is.na(nres$outcome))) { ids <- sort(unique(nres$dataset_id[!is.na(nres$outcome)]), method = "radix")
    kn_a4c_say("check 3: %d neutral forecast(s) of %d data set(s) are the recorded outcome of the data set, as in its T record: %s", sum(!is.na(nres$outcome)), length(ids), paste(ids, collapse = ", ")) }
  if (length(lost)) kn_a4c_say("STOP S-A4-2: the stored T record is missing for %d data set(s) (a lost or missing record; not a failed N and not an outcome): %s", length(lost), paste(lost, collapse = ", "))
  if (any(none)) kn_a4c_say("STOP S-A4-2: check 3 compared no neutral forecast in arm(s): %s", paste(names(none)[none], collapse = ", "))
# L2D-A4c fix1 (end)
  if (vd$s2) kn_a4c_say("STOP S-A4-2: %d form forecast(s) fail check (a) or (b)", vd$s2)
  if (vd$s6) kn_a4c_say("STOP S-A4-6: %d forecast(s) fail check (c), R_d or, for alfak, (a) or (b)", vd$s6)
  if (vd$short) kn_a4c_say("STOP: %d row(s) are not checked and no final failure explains it (pending: run classify on their tables; a missing default)", vd$short)
  if (vd$empty) kn_a4c_say("STOP: nothing was compared for %d member and arm(s)", vd$empty)
# L2D-A4c fix1 (begin)
  failed <- !nres$pass & !nres$t_missing
  if (any(failed)) kn_a4c_say("STOP S-A4-2: %d of %d neutral forecast(s) fail check 3: %s", sum(failed), nrow(nres), paste(utils::head(unique(nres$reason[failed]), 5L), collapse = " | "))
# L2D-A4c fix1 (end)
  if (ok) 0L else 1L
}
# ---- the probe ------------------------------------------------------------------------------------------------------------------
kn_a4c_probe_row <- function(p, info, fit, fit_rec, def, slurm, t_info, self) {
  why <- character(0); chk <- function(ok, msg) { if (!isTRUE(ok)) why <<- c(why, msg); isTRUE(ok) }
  slurm_ok <- !is.null(slurm) && grepl("^COMPLETED", slurm$state) && identical(sub(":.*", "", slurm$exit), "0"); chk(slurm_ok, "the Slurm task did not end COMPLETED with exit 0")
  done <- chk(kl1f_done(info), "the forecast record or its completed run record is missing")
  ida <- if (done) kl1f_id_a(info, fit) else list(ok = FALSE, reason = "no record")
  id_a <- chk(ida$ok, paste("identity (a) against the fit:", ida$reason))
  map_ok <- chk(done && !is.null(info$rec$map) && !is.null(fit_rec$map) && identical(info$rec$map[, c("k", "mean")], fit_rec$map[, c("k", "mean")]), "the forecast record's map[, c(k, mean)] is not identical to the fit record's")
  form <- sub("^L2d-", "", KL2F$fit_variant_of[[p$variant]])
  rule_ok <- if (form %in% c("U3", "U4a", "U4b")) chk(identical(fit_rec$extra$l2d$outside_rule, "continue"), "the fit record's outside rule is not `continue`") else NA
  fi_ok <- chk(done && identical(info$rec$fit_info$levels, fit_rec$extra$l2d$levels) && identical(info$rec$fit_info$outside_rule, fit_rec$extra$l2d$outside_rule), "the forecast record's fit_info is not the fit record's fitted set and outside rule")
  chk(done && !any(grepl("^(fit failed|fit has no map|engine error caught and recorded)", unname(info$rec$status))), "a horizon has a status that begins fit failed, fit has no map or engine error caught and recorded")
  id_b <- NA; id_c <- NA
  if (!self) {
    if (done && kl1f_done(def)) {
      b <- kl2f_id_b(info$rec, def$rec, p$dataset_id, kl2f_beta_row(p$arm, p$beta_own), info$parent_sha, def$parent_sha, t_info$parent_sha, T_done = kl1f_done(t_info))
      cc <- kl1f_id_c(info$rec, def$rec); id_b <- b$ok; id_c <- cc$ok
      chk(isTRUE(id_b), paste("check (b) failed or could not be evaluated:", b$reason)); chk(isTRUE(id_c), paste("check (c) failed or could not be evaluated:", cc$reason))
    } else chk(FALSE, "the default form's record is not a completed record")
  }
  data.frame(row_id = p$row_id, dataset_id = p$dataset_id, variant = p$variant, arm = p$arm, slurm_state = if (is.null(slurm)) NA_character_ else slurm$state, slurm_exit = if (is.null(slurm)) NA_character_ else slurm$exit,
             id_a = id_a, map_identical = map_ok, self_default = self, id_b = id_b, id_c = id_c, fit_info_ok = fi_ok, rule_ok = rule_ok, node = info$node, pass = !length(why), reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)
}
# The last state and exit code of each task of the probe array(s).
kn_a4c_slurm_of <- function(states, jobsf) {
  s <- kl2f_read_sacct(states, jobsf)
  if (!nrow(s$sacct) || !nrow(s$jobs)) return(function(task) NULL)
  j <- merge(s$sacct, s$jobs, by = "job"); j$task <- j$index + j$offset
  j <- j[order(j$order, j$job), , drop = FALSE]
  last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
  function(task) { i <- match(task, last$task); if (is.na(i)) NULL else list(state = last$state[i], exit = last$exit[i]) }
}
kn_a4c_fc_probe <- function(root, stagec, states, jobsf) {
  tab <- kn_a4c_fc_table(root, "probe")
  slurm <- kn_a4c_slurm_of(states, jobsf)
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    info <- kl2f_info(root, p$method, p$rate_id, p$row_id)
    fit <- kl2f_fit_info(kn_a4c_fit_root(p$fit_from, root, stagec, NA_character_), p$rate_id, p$fit_ids, p$method)
    fit_rec <- if (identical(fit$status, "ok")) { kn_run2_assert_guard(); readRDS(fit$file) } else list()
    self <- p$variant == "F-L2d-U0" && p$arm == "default"
    def <- kn_a4c_default_of(p, root, stagec)
    t_info <- kn_a4c_t_records(stagec, p$rate_id, p$dataset_id)$info
    kn_a4c_probe_row(p, info, fit, fit_rec, def$info, slurm(p$task), t_info, self)
  })
  x <- do.call(rbind, rows)
  ok <- nrow(x) > 0L && all(x$pass)
  kn_a4c_chk(!file.exists(file.path(root, "tables", "l2d_a4c_fc_probe.tsv")), "the probe of this label has passed once")
  kn_run2_write_tsv(x, file.path(root, "tables", if (ok) "l2d_a4c_fc_probe.tsv" else sprintf("l2d_a4c_fc_probe_failed__%s.tsv", kn_a4c_stamp())))
  for (v in sort(unique(x$variant))) for (ar in sort(unique(x$arm[x$variant == v]))) { i <- x$variant == v & x$arm == ar; kn_a4c_say("probe, %s, arm %s: %d expected, %d pass", v, ar, sum(i), sum(x$pass[i])) }
  if (!ok) kn_a4c_say("STOP: %d of %d probe row(s) do not pass: %s", sum(!x$pass), nrow(x), paste(utils::head(unique(x$reason[!x$pass]), 5L), collapse = " | "))
  if (ok) 0L else 1L
}
# ---- the classification of one forecast table ---------------------------------------------------------------------------------------
kn_a4c_fc_classify <- function(root, tasks, states, jobsf, stagec, run2) {
  tag <- sub("[.]tsv$", "", basename(tasks))
  name <- names(KL2F$tables)[match(basename(tasks), KL2F$tables)]
  kn_a4c_chk(!is.na(name), "classify takes a forecast table of this stage")
  check <- name %in% .kn_a4c_check_tables || startsWith(name, "rerun_")
  kn_a4c_chk(if (check) !is.null(run2) else !is.null(stagec), if (check) "classify of a check table needs --run2-root" else "classify needs --stagec-root")
  tab <- kn_a4c_read_split(tasks); tab$table_name <- name
# L2D-A4c fix1 (begin)
  w <- kn_a4c_count_of(name)
  if (!is.null(w)) kn_a4c_count(sprintf("rows of the %s forecast table", name), nrow(tab), KL2A4C$fc_counts[[w[1L]]][[w[2L]]])
# L2D-A4c fix1 (end)
  wroot <- kn_a4c_fc_write_root(root, tab$write_sub[1L])
  s <- kl2f_read_sacct(states, jobsf)
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(wroot, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  input_missing <- vapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    if (is.na(p$fit_ids) || !nzchar(p$fit_ids)) return(FALSE)
    fit <- kl2f_fit_info(kn_a4c_fit_root(p$fit_from, root, stagec, run2), p$rate_id, p$fit_ids, p$method)
    !isTRUE(fit$completed)
  }, NA)
# L2D-A4c fix1 (begin)
  # S1: the missing fit is the reason only when the task itself ended with the runner's code for it (3), or no task ran; exit 1 and a guard refusal are classified as elsewhere
  own <- kl2f_classify(tab, state, s$sacct, s$jobs, rep(FALSE, nrow(tab)))
  input_missing <- input_missing & (is.na(own$last_state) | own$last_exit_code %in% KR2$exit_input_missing)
  cls <- kl2f_classify(tab, state, s$sacct, s$jobs, input_missing)
  final_fit <- kn_a4c_fit_final(root)
  # N1, point 12: the class stays `input_missing` (the name the scorer knows); "the fit is a final failure" (an outcome, not a pending row) is a column of its own. S2: input_missing is asked only
  # of a fit without a completed record now
  fit_final <- cls$class %in% "input_missing" & tab$fit_ids %in% final_fit
# L2D-A4c fix1 (end)
  msg <- vapply(seq_len(nrow(tab)), function(i) kn_run2_row_message(files[i]), "")
  def_msg <- vapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    f <- if (check) kn_run2_out_file(run2, p) else kn_run2_out_file(if (p$arm == "oracle") stagec else root, list(kind = "forecast", method = "karst", rate_id = p$rate_id, row_id = kn_run2_fc_id(p$dataset_id, "karst", p$arm, "F-L2d-U0")))
    kn_run2_row_message(f)
  }, "")
  no_map <- no_start <- rep(FALSE, nrow(tab))
  no_map[!is.na(msg)] <- grepl("fit has no map|map empty or not finite", msg[!is.na(msg)]); no_start[!is.na(msg)] <- grepl("no start cell on the map", msg[!is.na(msg)])
  rows <- data.frame(table = tag, task = tab$task, row_id = tab$row_id, dataset_id = tab$dataset_id, arm = tab$arm, method = tab$method, variant = tab$variant, file_state = state, class = cls$class,
# L2D-A4c fix1 (begin)
                     final = cls$final, next_tier = cls$next_tier, tier = cls$tier, last_exit_code = cls$last_exit_code, fit_final = fit_final, stringsAsFactors = FALSE)
  crash <- kn_a4c_crash_stops(cls$class, cls$last_exit_code)
# L2D-A4c fix1 (end)
  stamp <- kn_a4c_stamp()
  kn_run2_write_tsv(rows, file.path(wroot, "failed", sprintf("%s__%s__fc_rows.tsv", tag, stamp)))
  member <- kn_a4c_member_of(tab)
  sh <- do.call(rbind, lapply(sort(unique(member), method = "radix"), function(m) {
    i <- member == m
    completed <- cls$class[i] %in% c("ok", "partial", "error")
    es <- kl2f_engine_share(msg[i], def_msg[i])
# L2D-A4c fix1 (begin)
    data.frame(table = tag, member = m, n_planned = sum(i), n_completed = sum(completed), n_outcome_fit_final = sum(fit_final[i]),
               n_final_failed = sum(cls$class[i] %in% kn_a4c_final), n_pending = sum(!(cls$class[i] %in% c("ok", "partial", "error", kn_a4c_final)) & !fit_final[i]),
               n_guard_refusal = sum(cls$class[i] == "guard_refusal"), n_crash_exit1 = sum(cls$class[i] == "failed_crash" & cls$last_exit_code[i] %in% 1L), n_crash_stop = sum(which(i) %in% crash),
# L2D-A4c fix1 (end)
               n_no_map = sum(no_map[i]), n_no_start = sum(no_start[i]), n_engine_den = es$n_den, n_engine_error = es$n_num, engine_share = es$share,
               n_without_default = sum(completed & is.na(def_msg[i])), final_share = sum(cls$class[i] %in% kn_a4c_final) / sum(i), stringsAsFactors = FALSE)
  }))
  kn_run2_write_tsv(sh, file.path(root, "tables", sprintf("l2d_a4c_fc_shares__%s__%s.tsv", tag, stamp)))
  for (i in seq_len(nrow(sh))) kn_a4c_say("%s %s: %d planned, %d completed, %d final failures (%.4f), %d outcomes of a fit's final failure, %d pending; engine errors %d of %d; no map %d, no start cell %d",
                                          tag, sh$member[i], sh$n_planned[i], sh$n_completed[i], sh$n_final_failed[i], sh$final_share[i], sh$n_outcome_fit_final[i], sh$n_pending[i], sh$n_engine_error[i], sh$n_engine_den[i], sh$n_no_map[i], sh$n_no_start[i])
  pend <- sum(sh$n_pending)
  if (pend) kn_a4c_say("PENDING: %d row(s): the classification is not final", pend)
# L2D-A4c fix1 (begin)
  bad <- sh$final_share > KL2A4C$fail_share | sh$n_guard_refusal > 0L | sh$n_crash_stop > 0L | (!is.na(sh$engine_share) & sh$engine_share > KL2A4C$fail_share) | (sh$n_engine_den == 0L & sh$n_completed > 0L)
  # S3: recorded errors of alfak's forecasts that failed because of the fit, per build, arm and message
  if (any(tab$method %in% KL2A4C$alfak_methods)) {
    i <- which(tab$method %in% KL2A4C$alfak_methods & !is.na(msg) & grepl(KL2A4C$fit_failure_re, msg))
    kn_a4c_error_report(kn_a4c_error_counts(rep(tag, length(i)), tab$method[i], tab$arm[i], unname(msg[i])), file.path(root, "tables", sprintf("l2d_a4c_fc_errors__%s__%s.tsv", tag, stamp)),
                        "recorded errors of alfak forecasts that failed because of the fit")
  }
  kn_a4c_timeout_say(cls$class)
  kn_a4c_crash_say(tab$row_id, cls$last_exit_code, crash)
  if (any(bad)) kn_a4c_say("STOP S-A4-6: %s (final failures or engine errors above %.2f, a guard refusal, a failed_crash that is not a kill by a named signal, or no row on which engine errors can be read)", paste(sh$member[bad], collapse = ", "), KL2A4C$fail_share)
# L2D-A4c fix1 (end)
  if (any(bad) || pend) 1L else 0L
}
# ---- the timing summary (3.19): run records only; no score -------------------------------------------------------------------------
kn_a4c_record_cost <- function(files) {
  one <- function(f, item) if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) {   # a row is done when its record and its completed run record are there
    r <- kn_run2_read_record(paste0(f, ".run.tsv"))
    if (is.na(kn_run2_record_value(r, "status"))) NA_real_ else suppressWarnings(as.numeric(kn_run2_record_value(r, item)))
  } else NA_real_
  kn_run2_assert_guard()
  data.frame(seconds = vapply(files, one, 0, item = "seconds"), mb = vapply(files, one, 0, item = "peak_memory_mb"))
}
# L2D-A4c fix1 (begin)
# S6: the CPU seconds of the timing arrays from the one sacct line. `sacct_file`: lines JobID|State|CPUTimeRAW (-X -n -P). `jobs_file`: job, offset, table of the arrays of the timing tables.
# Every task 1..n of a table must be in it exactly once as COMPLETED; records of failed attempts are counted and printed and do not enter the mean. Returns per table basename the mean CPU
# seconds per task, NA when the table's records are not right.
kn_a4c_sacct_cost <- function(sacct_file, jobs_file, n_of) {
  kn_run2_assert_guard()
  l <- readLines(sacct_file, warn = FALSE); l <- l[nzchar(l)]
  kn_a4c_chk(length(l) > 0L, "the sacct file of the timing arrays is empty")
  p <- strsplit(l, "|", fixed = TRUE)
  kn_a4c_chk(all(lengths(p) == 3L) && all(grepl("^[0-9]+_[0-9]+$", vapply(p, `[`, "", 1L))) && all(grepl("^[0-9]+$", vapply(p, `[`, "", 3L))), "the sacct file is not lines JobID|State|CPUTimeRAW of array tasks")
  a <- data.frame(job = sub("_.*", "", vapply(p, `[`, "", 1L)), index = as.integer(sub(".*_", "", vapply(p, `[`, "", 1L))), state = vapply(p, `[`, "", 2L), cpu = as.numeric(vapply(p, `[`, "", 3L)), stringsAsFactors = FALSE)
  j <- utils::read.delim(jobs_file, header = FALSE, stringsAsFactors = FALSE, quote = "", colClasses = c("character", "integer", "character"), col.names = c("job", "offset", "table"))
  j$table <- basename(j$table)
  kn_a4c_chk(!anyDuplicated(j$job), "a job id is in the jobs file of the timing arrays twice")
  stray <- sum(!(a$job %in% j$job))
  kn_a4c_chk(stray == 0L, sprintf("%d sacct record(s) belong to no array of the jobs file", stray))
  m <- match(a$job, j$job); a$task <- a$index + j$offset[m]; a$table <- j$table[m]
  stats::setNames(vapply(names(n_of), function(tb) {
    n <- n_of[[tb]]; x <- a[a$table == tb, , drop = FALSE]
    done <- x[x$state == "COMPLETED", , drop = FALSE]
    times <- tabulate(done$task[done$task >= 1L & done$task <= n], nbins = n)
    outside <- sum(x$task < 1L | x$task > n)
    if (nrow(x) > nrow(done)) kn_a4c_say("timing sacct, %s: %d record(s) of attempts that did not complete (not in the mean)", tb, nrow(x) - nrow(done))
    if (outside || any(times != 1L)) {
      kn_a4c_say("NO BOUND, %s: of %d task(s), %d are not in the sacct output as completed, %d are in it more than once, %d record(s) are of no task of the table", tb, n, sum(times == 0L), sum(times > 1L), outside)
      return(NA_real_)
    }
    mean(done$cpu)
  }, 0), names(n_of))
}
kn_a4c_fc_timing <- function(root, sacct_file = NULL, jobs_file = NULL) {
# L2D-A4c fix1 (end)
  fit_tab <- function(k, m) { t <- kn_a4c_read_split(file.path(root, "tables", kn_a4c_fit_table_name(k, m))); kn_a4c_count(sprintf("rows of the %s %s fit table", k, m), nrow(t), KL2A4C$fit_counts[[k]][[m]]); t }
  fc_tab <- function(n) kn_a4c_fc_table(root, n)
  timing <- list(u1_fits = fit_tab("timing", "u1"), alfak_dev_fits = fit_tab("timing", "alfak_dev"), alfak_main_fits = fit_tab("timing", "alfak_main"),
                 u1_fc = fc_tab("timing_u1"), alfak_dev_fc = fc_tab("timing_alfak_dev"), alfak_main_fc = fc_tab("timing_alfak_main"), neutral_fc = fc_tab("timing_neutral"))
  main_n <- c(u1_fits = nrow(fit_tab("main", "u1")), alfak_dev_fits = nrow(fit_tab("main", "alfak_dev")), alfak_main_fits = nrow(fit_tab("main", "alfak_main")),
              u1_fc = nrow(fc_tab("main_forms")), alfak_dev_fc = nrow(fc_tab("main_alfak_dev")), alfak_main_fc = nrow(fc_tab("main_alfak_main")), neutral_fc = nrow(fc_tab("main_neutral")))
  res <- lapply(names(timing), function(n) {
    t <- timing[[n]]
    cost <- kn_a4c_record_cost(vapply(seq_len(nrow(t)), function(i) kn_run2_out_file(root, t[i, ]), ""))
    do.call(rbind, lapply(sort(unique(t$arm), method = "radix"), function(a) {
      i <- t$arm == a; s <- cost$seconds[i]; m <- cost$mb[i]; d <- !is.na(s)
      data.frame(member = n, arm = a, n_expected = sum(i), n_done = sum(d), mean_seconds = if (any(d)) mean(s[d]) else NA_real_, max_seconds = if (any(d)) max(s[d]) else NA_real_,
                 max_memory_mb = if (any(!is.na(m))) max(m, na.rm = TRUE) else NA_real_, cpu_hours_per_row = if (any(d)) mean(s[d]) / 3600 else NA_real_, stringsAsFactors = FALSE)
    }))
  })
  x <- do.call(rbind, res)
  per <- vapply(names(timing), function(n) { r <- x[x$member == n & x$n_done > 0L, ]; if (!nrow(r)) NA_real_ else sum(r$mean_seconds * r$n_done) / sum(r$n_done) / 3600 }, 0)
  est <- data.frame(main_table = names(timing), main_rows = unname(main_n[names(timing)]), cpu_hours_per_row = unname(per), main_cpu_hours = unname(per * main_n[names(timing)]), stringsAsFactors = FALSE)
# L2D-A4c fix1 (begin)
  # S6: the bound of each main array comes from the sacct mean of its timing array; both estimates side by side. Without the file there is no bound.
  files_of <- c(u1_fits = kn_a4c_fit_table_name("timing", "u1"), alfak_dev_fits = kn_a4c_fit_table_name("timing", "alfak_dev"), alfak_main_fits = kn_a4c_fit_table_name("timing", "alfak_main"),
                u1_fc = KL2F$tables[["timing_u1"]], alfak_dev_fc = KL2F$tables[["timing_alfak_dev"]], alfak_main_fc = KL2F$tables[["timing_alfak_main"]], neutral_fc = KL2F$tables[["timing_neutral"]])
  sper <- stats::setNames(rep(NA_real_, length(timing)), names(timing))
  if (!is.null(sacct_file) && !is.null(jobs_file)) {
    n_of <- stats::setNames(vapply(names(timing), function(n) nrow(timing[[n]]), 0L), files_of[names(timing)])
    for (n in names(timing)) kn_a4c_chk(identical(sort(as.integer(timing[[n]]$task)), seq_len(nrow(timing[[n]]))), "the task numbers of a timing table are not 1..n")
    sper[] <- unname(kn_a4c_sacct_cost(sacct_file, jobs_file, n_of)[unname(files_of[names(timing)])]) / 3600
  } else kn_a4c_say("NO BOUND: no sacct file of the timing arrays was given (--sacct FILE --jobs FILE)")
  est$sacct_cpu_hours_per_row <- unname(sper); est$sacct_main_cpu_hours <- unname(sper * main_n[names(timing)])
  est$limit_1p5 <- 1.5 * est$sacct_main_cpu_hours
  g <- function(ns, v) sum((v * main_n[names(timing)])[ns] + v[ns] * vapply(ns, function(n) nrow(timing[[n]]), 0L))
  kinds_of <- list("u1_fits", c("alfak_dev_fits", "alfak_main_fits"), "u1_fc", c("alfak_dev_fc", "alfak_main_fc"), "neutral_fc")
  stage <- data.frame(kind = names(KL2A4C$section7), new_cpu_hours = vapply(kinds_of, g, 0, v = per), new_cpu_hours_sacct = vapply(kinds_of, g, 0, v = sper),
                      section7_cpu_hours = unname(KL2A4C$section7), stringsAsFactors = FALSE)
  complete <- all(x$n_done == x$n_expected) && nrow(x) > 0L && all(is.finite(sper))
# L2D-A4c fix1 (end)
  stem <- function(s) file.path(root, "tables", if (complete) paste0(s, ".tsv") else sprintf("%s_incomplete__%s.tsv", s, kn_a4c_stamp()))
  kn_a4c_chk(!file.exists(file.path(root, "tables", "l2d_a4c_timing.tsv")), "the timing summary of this label exists")
  kn_run2_write_tsv(x, stem("l2d_a4c_timing")); kn_run2_write_tsv(est, stem("l2d_a4c_timing_main_estimate")); kn_run2_write_tsv(stage, stem("l2d_a4c_timing_stage"))
  for (i in seq_len(nrow(x))) kn_a4c_say("timing %s, arm %s: %d expected, %d done; seconds mean %.1f, max %.1f; memory max %.0f MB; %.5f CPU-h per row", x$member[i], x$arm[i], x$n_expected[i], x$n_done[i], x$mean_seconds[i], x$max_seconds[i], x$max_memory_mb[i], x$cpu_hours_per_row[i])
  kn_a4c_say("new estimate of each main table (u1_fc: the U1 forecast's price for every form row):")
# L2D-A4c fix1 (begin)
  for (i in seq_len(nrow(est))) kn_a4c_say("  %s: %d rows; from the run records %.1f CPU-h, from sacct %.1f CPU-h; stop bound of the array (1.5 x sacct) %.1f", est$main_table[i], est$main_rows[i], est$main_cpu_hours[i], est$sacct_main_cpu_hours[i], est$limit_1p5[i])
  for (i in seq_len(nrow(stage))) kn_a4c_say("  stage, %s: new %.1f CPU-h from the run records, %.1f from sacct (timing and main rows), section 7 %.0f", stage$kind[i], stage$new_cpu_hours[i], stage$new_cpu_hours_sacct[i], stage$section7_cpu_hours[i])
  total <- sum(stage$new_cpu_hours_sacct)
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
  kn_a4c_say("  stage 2, these five kinds: new %.0f CPU-h; section 7's stage total (with units and checks) %.0f; above 1.5 x it: %s", total, KL2A4C$section7_stage, if (!is.finite(total)) "NOT READ (no sacct time for every timing table)" else if (total > 1.5 * KL2A4C$section7_stage) "YES (stop: nothing more is submitted, Tao is told)" else "no")
# L2D-A4c fix1 (end)
# L2D-A4c fix1 (begin)
  kn_a4c_say("actual use of an array (the runner's one line): sacct -j <array ids of log/L2d_a4/jobs.tsv> -X -n -P --format=CPUTimeRAW | awk '{s+=$1} END {printf \"%%d tasks, %%.1f CPU-h\\n\", NR, s/3600}'")
  if (!complete) kn_a4c_say("INCOMPLETE: %d of %d timing row(s) have no completed run record; main arrays without a bound: %d", sum(x$n_expected - x$n_done), sum(x$n_expected), sum(!is.finite(sper)))
# L2D-A4c fix1 (end)
  if (complete) 0L else 1L
}
kn_a4c_fc_checks_main <- function(argv) {
  kn_a4c_refuse(argv)
  mode <- if (length(argv)) argv[[1L]] else ""
# L2D-A4c fix1 (begin)
  if (!(mode %in% c("nodes", "checkfc", "probe", "perfc", "classify", "timing"))) stop("usage: kn_l2d_a4c_fc_checks_Ver2.R nodes|checkfc|probe|perfc|classify|timing --l2d-root DIR ...", call. = FALSE)
# L2D-A4c fix1 (end)
  opt <- function(k) kn_a4c_opt(argv, k)
  need <- function(k) { v <- opt(k); if (is.null(v)) stop(sprintf("%s needs %s", mode, k), call. = FALSE); v }
  root <- need("--l2d-root"); label <- kn_a4c_label_of_root(root)
  stagec <- function() kn_a4c_named_root(need("--stagec-root"), KL2A4C$data_label, "--stagec-root")
  run2 <- function() kn_a4c_named_root(need("--run2-root"), "run2", "--run2-root")
  kn_run2_assert_guard()
  kn_a4c_say("L2d a4 cpl forecast checks %s, label %s", mode, label)
  switch(mode,
    nodes = kn_a4c_fc_nodes(root, run2()),
    checkfc = kn_a4c_fc_checkfc(root, run2(), need("--node-kinds")),
    probe = kn_a4c_fc_probe(root, stagec(), need("--states"), need("--jobs")),
    perfc = kn_a4c_fc_perfc(root, stagec(), need("--scope")),
    classify = kn_a4c_fc_classify(root, need("--tasks"), need("--states"), need("--jobs"), if (!is.null(opt("--stagec-root"))) stagec(), if (!is.null(opt("--run2-root"))) run2()),
# L2D-A4c fix1 (begin)
    timing = kn_a4c_fc_timing(root, opt("--sacct"), opt("--jobs")))
# L2D-A4c fix1 (end)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
# L2D-A4c fix1 (begin)
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_fc_checks_Ver2.R")) {
# L2D-A4c fix1 (end)
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
# L2D-A4c fix1 (begin)
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4c_tasks.R", "kn_l2d_a4c_fc_lib.R", "kn_l2d_a4c_settings_Ver2.R", "kn_l2d_a4o_fc_checks_Ver2.R", "kn_l2d_a4c_checks_Ver2.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
# L2D-A4c fix1 (end)
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4c_fc_checks_main(argv))
  }
})
