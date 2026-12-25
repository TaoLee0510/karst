# kn_l2d_a4c_checks.R -- the fit side of stage 2 of amendment 4 (line L2d): check 1 (the check fits against the stored ones) and the classification of a fit table.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.6, 2.10, 3.13, 5.
# Originals: the comparison of a KARST pair (kn_l2d_carry_rows, kn_l2d_identity_rows, kn_l2d_close, kn_l2d_absent_fields, kn_l2d_fit_files) is R/kn_l2d_a4o_checks_Ver2.R, sourced UNCHANGED
# (sha256 eb23fbf2...); kn_a4c_mode_classify is kn_l2d_mode_classify of that file, changed: every row is written with its class (N1 reads it), the last exit code stops at failed_crash with exit 1 (N2),
# and `no map` is counted per member. The alfak field list is new (amendment 2.10). Full hashes: log/L2D_A4_2.1a.md.
#
#   Rscript R/kn_l2d_a4c_checks.R nodes    --l2d-root DIR --s3-root DIR --run2-root DIR                        node names of the check fits (input of hpc/l2d_form_nodekinds.sh)
#   Rscript R/kn_l2d_a4c_checks.R checkfit --l2d-root DIR --s3-root DIR --run2-root DIR --node-kinds FILE      check 1     (R_LIBS = lib_l2d_form3: it opens the fit records)
#   Rscript R/kn_l2d_a4c_checks.R classify --l2d-root DIR --tasks TABLE --states FILE --jobs FILE              the classification of one fit table   (R_LIBS = lib_l2d_form3)
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. No mode runs a fit. Nothing is overwritten.

# For a file or test that sources this one (it has set KN_STUDY): the definitions needed here. Run as a script, this block is skipped and the script
# block at the end sources everything in the order of rule 1 (kn_boot_guard first; kn_run2_lib.R before any file that needs it when it is sourced).
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4c_checks.R")) {
  if (!exists("kn_a4c_stop", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_tasks.R"))
  if (!exists("kn_l2d_carry_rows", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4o_checks_Ver2.R"))
}

# The write root of the rows of a fit or forecast table: the check tables write under <label>/check/.
kn_a4c_write_root <- function(root, kind) if (kind == "check") file.path(root, "check") else root
kn_a4c_stamp <- function() format(Sys.time(), "%Y%m%dT%H%M%S")
kn_a4c_opt <- function(argv, k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL
# A table of the node kinds file (columns node, kind): node -> kind, NA when unknown.
kn_a4c_kind_of <- function(file) {
  k <- kn_a4c_read_plain(file)
  kn_a4c_chk(all(c("node", "kind") %in% names(k)), "the node-kinds file lacks the columns node and kind")
  function(n) { v <- k$kind[match(n, k$node)]; if (length(v) != 1L || is.na(v) || identical(v, "unknown")) NA_character_ else v }
}
# The check fit tables of the label (all three must be there, with the counts of the settings).
kn_a4c_check_fit_rows <- function(root) {
  do.call(rbind, lapply(names(KL2A4C$fit_counts$check), function(m) {
    t <- kn_a4c_read_split(file.path(root, "tables", kn_a4c_fit_table_name("check", m)))
    kn_a4c_count(sprintf("rows of the check %s fit table", m), nrow(t), KL2A4C$fit_counts$check[[m]])
    t$member <- m
    t
  }))
}
# The new and the stored record of check fit row `p`.
kn_a4c_check_pair <- function(p, root, s3root, run2) {
  stored <- if (p$method == "karst") s3root else run2
  list(new = kn_l2d_fit_files(kn_a4c_write_root(root, "check"), p$rate_id, p$row_id, p$method), old = kn_l2d_fit_files(stored, p$rate_id, p$row_id, p$method))
}
# Check 1, one alfak pair (amendment 2.10): seed, seed_key, extra$krig_seed, extra$build$build_id, minobs, status identical; map, prediction by the node rule.
kn_a4c_alfak_rows <- function(new, old, kind_new, kind_old) {
  fields <- list(seed = function(r) r$seed, seed_key = function(r) r$seed_key, krig_seed = function(r) r$extra$krig_seed, build_id = function(r) r$extra$build$build_id,
                 minobs = function(r) r$minobs, status = function(r) r$status, map = function(r) r$map, prediction = function(r) r$prediction)
  if (!identical(new$status, "ok") || !identical(old$status, "ok")) fields <- c(fields, list(message = function(r) r$message))
  rows <- do.call(rbind, lapply(names(fields), function(nm) data.frame(field = nm, identical = identical(fields[[nm]](new), fields[[nm]](old)), stringsAsFactors = FALSE)))
  need <- c("seed", "seed_key", "status")
  if (identical(new$status, "ok")) need <- c(need, "build_id", "krig_seed", "minobs", "map", "prediction")
  absent <- need[vapply(need, function(nm) is.null(fields[[nm]](new)) || is.null(fields[[nm]](old)), NA)]
  if (length(absent)) rows <- rbind(rows, data.frame(field = paste("absent:", absent), identical = FALSE, stringsAsFactors = FALSE))
  known <- !is.na(kind_new) && !is.na(kind_old); same <- known && identical(kind_new, kind_old)
  rows$pass <- rows$identical
  for (nm in c("map", "prediction")) {
    i <- which(rows$field == nm)
    if (!rows$identical[i] && known && !same) rows$pass[i] <- kn_l2d_close(fields[[nm]](new), fields[[nm]](old), KL2DC$node_tol)
  }
  rows$new_kind <- kind_new; rows$old_kind <- kind_old
  rows
}
kn_a4c_mode_nodes <- function(root, s3root, run2) {
  tab <- kn_a4c_check_fit_rows(root)
  x <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) {
    pr <- kn_a4c_check_pair(tab[i, ], root, s3root, run2)
    data.frame(row_id = tab$row_id[i], side = c("new", "stored"), node = c(pr$new$node, pr$old$node), stringsAsFactors = FALSE)
  }))
  miss <- sum(is.na(x$node))
  out <- file.path(root, "tables", if (miss) sprintf("l2d_a4c_check_fit_nodes_incomplete__%s.tsv", kn_a4c_stamp()) else "l2d_a4c_check_fit_nodes.tsv")
  kn_a4c_chk(!file.exists(out), paste("the node list exists already:", out))
  kn_run2_write_tsv(x[!is.na(x$node), , drop = FALSE], out)
  kn_a4c_say("check fit nodes: %d row(s), %d record(s) expected, %d found, written %s", nrow(tab), 2L * nrow(tab), sum(!is.na(x$node)), basename(out))
  if (miss) 1L else 0L
}
kn_a4c_mode_checkfit <- function(root, s3root, run2, kinds_file) {
  kind_of <- kn_a4c_kind_of(kinds_file)
  tab <- kn_a4c_check_fit_rows(root)
  res <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    pr <- kn_a4c_check_pair(p, root, s3root, run2)
    bad <- c(if (!isTRUE(pr$new$completed)) "new record missing", if (!isTRUE(pr$old$completed)) "stored record missing",
             if (isTRUE(pr$new$completed) && !isTRUE(pr$new$sha_ok)) "new record differs from its run record", if (isTRUE(pr$old$completed) && !isTRUE(pr$old$sha_ok)) "stored record differs from its run record")
    if (length(bad)) return(list(compared = FALSE, ok_both = FALSE, rows = data.frame(field = bad, identical = FALSE, pass = FALSE, new_kind = NA_character_, old_kind = NA_character_, stringsAsFactors = FALSE)))
    new <- kn_l2d_read_rds(pr$new$file); old <- kn_l2d_read_rds(pr$old$file)
    kn <- kind_of(pr$new$node); ko <- kind_of(pr$old$node)
    rows <- if (p$method == "karst") kn_l2d_carry_rows(new, old, p$variant, kn, ko)[, c("field", "identical", "pass", "new_kind", "old_kind")] else kn_a4c_alfak_rows(new, old, kn, ko)[, c("field", "identical", "pass", "new_kind", "old_kind")]
    list(compared = TRUE, ok_both = identical(new$status, "ok") && identical(old$status, "ok"), rows = rows)
  })
  x <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) cbind(tab[rep(i, nrow(res[[i]]$rows)), c("row_id", "dataset_id", "arm", "method", "variant", "member")], res[[i]]$rows)))
  compared <- vapply(res, function(r) r$compared, NA)
  pass <- compared & vapply(res, function(r) nrow(r$rows) > 0L && all(r$rows$pass %in% TRUE), NA)
  ok_both <- vapply(res, function(r) r$ok_both, NA)
  cnt <- do.call(rbind, lapply(names(KL2A4C$fit_counts$check), function(m) do.call(rbind, lapply(sort(unique(tab$arm), method = "radix"), function(a) {
    i <- tab$member == m & tab$arm == a
    data.frame(member = m, arm = a, n_expected = sum(i), n_compared = sum(compared[i]), n_pass = sum(pass[i]), n_ok_both = sum(ok_both[i]), stringsAsFactors = FALSE)
  }))))
  cnt <- cnt[cnt$n_expected > 0L, , drop = FALSE]
  # a member x arm with no pair of status ok on both sides compared no map: that is not a pass
  no_fit <- cnt$n_ok_both == 0L
  ok <- nrow(tab) > 0L && all(compared) && all(pass) && !any(no_fit)
  stem <- function(s) file.path(root, "tables", if (ok) paste0(s, ".tsv") else sprintf("%s_failed__%s.tsv", s, kn_a4c_stamp()))
  kn_a4c_chk(!file.exists(file.path(root, "tables", "l2d_a4c_check_fits.tsv")), "tables/l2d_a4c_check_fits.tsv exists: the check of this label has passed once")
  kn_run2_write_tsv(x, stem("l2d_a4c_check_fits")); kn_run2_write_tsv(cnt, stem("l2d_a4c_check_fits_counts"))
  for (i in seq_len(nrow(cnt))) kn_a4c_say("check 1, %s, arm %s: %d expected, %d compared, %d pass", cnt$member[i], cnt$arm[i], cnt$n_expected[i], cnt$n_compared[i], cnt$n_pass[i])
  if (any(no_fit)) kn_a4c_say("STOP S-A4-2: check 1 compared no map for: %s", paste(cnt$member[no_fit], cnt$arm[no_fit], collapse = ", "))
  if (!ok) kn_a4c_say("STOP S-A4-2: check 1 fails for %d of %d check fit(s); failing fields: %s", sum(!pass), nrow(tab), paste(unique(x$field[!(x$pass %in% TRUE)]), collapse = ", "))
  if (ok) 0L else 1L
}
# The last exit code of every task of the table, by the same merge as kn_run2_classify.
kn_a4c_last_exit <- function(tab, sacct, jobs) {
  if (!nrow(sacct) || !nrow(jobs)) return(rep(NA_integer_, nrow(tab)))
  j <- merge(sacct, jobs, by = "job"); j$task <- j$index + j$offset
  j <- j[order(j$order, j$job), , drop = FALSE]
  last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
  suppressWarnings(as.integer(sub(":.*", "", last$exit[match(tab$task, last$task)])))
}
kn_a4c_final <- c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal")
kn_a4c_mode_classify <- function(root, tasks, states, jobsf) {
  tag <- sub("[.]tsv$", "", basename(tasks))
  m <- regmatches(tag, regexec("^tasks_l2d_a4c_fit_(check|timing|main)_(u1|alfak_dev|alfak_main)$", tag))[[1L]]
  kn_a4c_chk(length(m) == 3L, "classify takes a fit table of this stage")
  tab <- kn_a4c_read_split(tasks)
  kn_a4c_count(sprintf("rows of %s", tag), nrow(tab), KL2A4C$fit_counts[[m[2L]]][[m[3L]]])
  kn_run2_assert_guard()
  sacct <- kn_run2_read_sacct(readLines(states, warn = FALSE))
  jobs <- utils::read.delim(jobsf, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  wroot <- kn_a4c_write_root(root, m[2L])
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(wroot, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  cls <- data.frame(class = ifelse(state %in% c("ok", "error"), state, NA_character_), final = FALSE, tier = NA_character_, next_tier = NA_character_, stringsAsFactors = FALSE)
  todo <- is.na(cls$class)
  if (any(todo)) {
    r <- kn_run2_classify(tab[todo, , drop = FALSE], state[todo], sacct, jobs, rep(FALSE, sum(todo)))
    cls$class[todo] <- r$class; cls$final[todo] <- r$final; cls$tier[todo] <- r$tier; cls$next_tier[todo] <- r$next_tier
  }
  last <- kn_a4c_last_exit(tab, sacct, jobs)
  outside <- rep(NA_integer_, nrow(tab)); has_map <- rep(FALSE, nrow(tab)); no_value <- rep(FALSE, nrow(tab)); no_map <- rep(FALSE, nrow(tab))
  for (i in which(state == "ok")) {
    rec <- kn_l2d_read_rds(files[i]); n <- kn_l2d_get(rec, "extra", "map_outside_Rd")
    if (!is.null(n)) outside[i] <- as.integer(n)
    has_map[i] <- !is.null(rec$map); no_map[i] <- !has_map[i]; no_value[i] <- has_map[i] && (is.null(n) || is.na(n))
  }
  member <- m[3L]
  rows <- data.frame(table = tag, task = tab$task, row_id = tab$row_id, dataset_id = tab$dataset_id, arm = tab$arm, method = tab$method, variant = tab$variant, file_state = state, cls,
                     no_map = no_map, last_exit_code = ifelse(state %in% c("ok", "error"), NA_integer_, last), stringsAsFactors = FALSE)
  stamp <- kn_a4c_stamp()
  kn_run2_write_tsv(rows, file.path(wroot, "failed", sprintf("%s__%s__fit_rows.tsv", tag, stamp)))
  sh <- do.call(rbind, lapply(sort(unique(tab$arm), method = "radix"), function(a) {
    i <- tab$arm == a
    data.frame(table = tag, member = member, arm = a, n_planned = sum(i), n_ok = sum(cls$class[i] == "ok"), n_recorded_outcome = sum(cls$class[i] == "error"), n_no_map = sum(no_map[i]),
               n_final_failed = sum(cls$class[i] %in% kn_a4c_final), n_pending = sum(!(cls$class[i] %in% c("ok", "error", kn_a4c_final))), stringsAsFactors = FALSE)
  }))
  final_share <- sum(cls$class %in% kn_a4c_final) / nrow(tab)
  n_guard <- sum(cls$class == "guard_refusal"); n_out <- sum(outside > 0L, na.rm = TRUE); n_noval <- sum(no_value)
  n_exit1 <- sum(cls$class == "failed_crash" & last %in% 1L)
  sh$member_final_share <- final_share
  kn_run2_write_tsv(sh, file.path(root, "tables", sprintf("l2d_a4c_fit_shares__%s__%s.tsv", tag, stamp)))
  for (i in seq_len(nrow(sh))) kn_a4c_say("%s arm %s: %d planned, %d ok, %d recorded outcomes, %d without a map, %d final failures, %d pending", tag, sh$arm[i], sh$n_planned[i], sh$n_ok[i], sh$n_recorded_outcome[i], sh$n_no_map[i], sh$n_final_failed[i], sh$n_pending[i])
  kn_a4c_say("%s: member %s, %d row(s), final failures %.4f; map_outside_Rd read on %d of %d fits with a map", tag, member, nrow(tab), final_share, sum(has_map & !no_value), sum(has_map))
  if (sum(sh$n_pending)) kn_a4c_say("PENDING: %d row(s) are oom, cancelled, active or not submitted: the classification is not final", sum(sh$n_pending))
  bad <- final_share > KL2A4C$fail_share || n_guard > 0L || n_out > 0L || n_noval > 0L || n_exit1 > 0L
  if (bad) kn_a4c_say("STOP S-A4-6: final failures %.4f (bound %.2f), guard refusals %d, maps outside R_d %d, maps without map_outside_Rd %d, failed_crash with exit code 1: %d", final_share, KL2A4C$fail_share, n_guard, n_out, n_noval, n_exit1)
  if (bad || sum(sh$n_pending)) 1L else 0L
}
kn_a4c_checks_main <- function(argv) {
  kn_a4c_refuse(argv)
  mode <- if (length(argv)) argv[[1L]] else ""
  if (!(mode %in% c("nodes", "checkfit", "classify"))) stop("usage: kn_l2d_a4c_checks.R nodes|checkfit|classify --l2d-root DIR ...", call. = FALSE)
  root <- kn_a4c_opt(argv, "--l2d-root")
  if (is.null(root)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_a4c_label_of_root(root)
  kn_run2_assert_guard()
  kn_a4c_say("L2d a4 cpl checks %s, label %s", mode, label)
  if (mode == "classify") {
    a <- lapply(c("--tasks", "--states", "--jobs"), function(k) kn_a4c_opt(argv, k))
    if (any(vapply(a, is.null, NA))) stop("classify needs --tasks, --states and --jobs", call. = FALSE)
    return(kn_a4c_mode_classify(root, a[[1L]], a[[2L]], a[[3L]]))
  }
  s3root <- kn_a4c_named_root(kn_a4c_opt(argv, "--s3-root"), KL2A4C$s3_label, "--s3-root")
  run2 <- kn_a4c_named_root(kn_a4c_opt(argv, "--run2-root"), "run2", "--run2-root")
  if (mode == "nodes") return(kn_a4c_mode_nodes(root, s3root, run2))
  kf <- kn_a4c_opt(argv, "--node-kinds")
  if (is.null(kf)) stop("checkfit needs --node-kinds (hpc/l2d_form_nodekinds.sh on the file of mode nodes)", call. = FALSE)
  kn_a4c_mode_checkfit(root, s3root, run2, kf)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_checks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_a4c_tasks.R", "kn_l2d_a4o_checks_Ver2.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_split_guard_start()                                                             # LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4c_checks_main(argv))
  }
})
