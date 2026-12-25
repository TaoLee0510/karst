# kn_l2d_a4n_refcheck.R -- check 3 of part b of step 3.1 (line L2d, Amendment 4): every T of the new label and its target record, FC 6's C1, C3 and C4. One failed reference: stop S-A4-2.
# A new file. Copied blocks (design/D2d_COUPLING_FC_r4.md 6, 7):
#   R/kn_l2d_cpl_fc_refcheck_Ver3.R  sha256 c4bb0f7cf568b15ddfd77526c225a446b5b3b18bf6468661c980a4a21b965550
#       kl2f_rc_c1, kl2f_rc_c3, kl2f_rc_c4 unchanged; the reading loop and the next-reading files changed (`L2D-A4n change`)
#   R/kn_l2d_cpl_fc_lib_Ver3.R       sha256 46138f1ff62a13894d215282ec2b79f61a58234a2f7d1fd9f31008bfe8440c6d
#       kl2f_node_bound, kl2f_kind_of, kl2f_rel, kl2f_nodes_missing, kl2f_nodes_missing_report, kl2f_target_file unchanged
# Left out against stage C: C2 (the reference implementation; the simulators are those of stage C), --slot, --part, --c2-per-cell. Added: --collect (the verdict over the readings).
# L2D-A4n fix1 (audit M1, M2): Ver2 of R/kn_l2d_a4n_refcheck.R (which stays). A data set without cells on a training day passes C4 only when T is its recorded outcome, is listed by the tables job, and a population without a
# usable data set is a recorded row, not a stop. --collect counts the reruns of the node rule over every reading of the chain in force, and a reading of that chain that ended with STOP makes it FAIL.   # L2D-A4n fix1
#
#   Rscript R/kn_l2d_a4n_refcheck_Ver2.R --l2d-root DIR [--node-kinds FILE]                                      reading 1: all data sets   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_refcheck_Ver2.R --l2d-root DIR --tag kinds  --rows-file F --node-kinds FILE             reading 2: the rows with a difference   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_refcheck_Ver2.R --l2d-root DIR --eval-only  --rows-file F                               on a node of the stored side's kind (KN_CPL_CODE, RVSIM_LIB: the patched libraries)   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_refcheck_Ver2.R --l2d-root DIR --tag second --rows-file F --node-kinds FILE             reading 3   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_refcheck_Ver2.R --l2d-root DIR --collect                                                the verdict (always last; exit 0 = the references pass)   # L2D-A4n fix1
# Exit: 0 no stop (a reading) or pass (--collect); 1 stop; 10 node kinds needed. Nothing is overwritten.
KL2A4N_RC <- list(exit_nodekinds = 10L, node_rerun_pct = 2L, n_populations = 100L)     # L2D-A4n change
# sourced (tests): the libraries are loaded here; run as a script, the block at the end loads them after the strict guard
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4n_refcheck_Ver2.R")) {   # L2D-A4n fix1
  if (!exists("kn_a4n_frame", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_fc_lib.R"))
  if (!exists("kl2f_info", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_fc_checks_Ver2.R"))
  if (!exists("kn_a4n_unusable_ids", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_unusable.R"))   # L2D-A4n fix1
  KL2F$exit_nodekinds <- KL2A4N_RC$exit_nodekinds; KL2F$node_rerun_pct <- KL2A4N_RC$node_rerun_pct
}

# ---- copied unchanged --------------------------------------------------------------------------------------------------------------
kl2f_rc_c1 <- function(ref_set, nodes) {
  both <- intersect(as.character(ref_set$karyotype), as.character(nodes$karyotype))
  a <- ref_set[match(both, ref_set$karyotype), , drop = FALSE]; b <- nodes[match(both, nodes$karyotype), , drop = FALSE]
  fa <- ifelse(a$viable %in% TRUE, a$fitness, NA_real_); fb <- as.numeric(b$fitness)
  list(same = length(both) > 0L && identical(fa, fb), size = if (length(both)) suppressWarnings(max(abs(fa - fb), na.rm = TRUE)) else NA_real_, n = length(both))
}
kl2f_rc_c3 <- function(target, ds, pop) {
  dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
  bad <- character(0)
  want_h <- as.character(KE4$horizons[vapply(KE4$horizons, function(h) isTRUE(unname(ds$scored_forecast[dkey(ds$cutoff_day + h)])), NA)])
  if (!identical(names(target$horizons), want_h)) bad <- c(bad, "horizons kept")
  last <- ds$counts[, ncol(ds$counts)]; last <- last[last > 0]
  if (!identical(target$parent, last)) bad <- c(bad, "parent")
  for (h in names(target$horizons)) {
    th <- target$horizons[[h]]; key <- dkey(ds$cutoff_day + as.numeric(h))
    if (!isTRUE(th$target_day == ds$cutoff_day + as.numeric(h))) bad <- c(bad, paste0("day ", h))
    tg <- ds$targets[[key]]; Y <- if (is.null(tg)) NULL else tg[[length(tg)]]; Y <- Y[Y > 0]
    if (!identical(th$draw, Y)) bad <- c(bad, paste0("draw ", h))
    snap <- pop$snapshots[[key]]; snap <- snap[snap > 0]
    if (!isTRUE(abs(sum(th$truth_on_U) + th$truth_out_cells - sum(snap)) < 1e-6) || !isTRUE(th$truth_cells == sum(snap))) bad <- c(bad, paste0("cells on and off the support ", h))
  }
  bad
}
kl2f_rc_c4 <- function(t_info, target_exists) {
  bad <- character(0)
  if (!kl1f_done(t_info)) return("T is not a completed record")
  if (!target_exists) bad <- c(bad, "no target record")
  if (any(grepl("^engine error caught and recorded", unname(t_info$rec$status)))) bad <- c(bad, "a recorded engine error")
  bad
}
kl2f_node_bound <- function(n_t) (KL2F$node_rerun_pct * as.integer(n_t)) %/% 100L
kl2f_kind_of <- function(kinds, n) {
  if (is.null(kinds) || is.null(n) || is.na(n)) return(NA_character_)
  k <- kinds$kind[kinds$node == n]
  if (!length(k) || is.na(k[1L]) || !nzchar(k[1L]) || identical(k[1L], "unknown")) NA_character_ else k[1L]
}
kl2f_rel <- function(study, p) { p <- as.character(p); pre <- paste0(sub("/+$", "", study), "/"); ifelse(!is.na(p) & startsWith(p, pre), substring(p, nchar(pre) + 1L), p) }
kl2f_nodes_missing <- function(kinds, n) { n <- unique(as.character(n[!is.na(n) & nzchar(as.character(n))])); if (is.null(kinds)) n else setdiff(n, as.character(kinds$node)) }
kl2f_nodes_missing_report <- function(missing, file, kinds_file, study, what) {
  missing <- sort(unique(missing), method = "radix"); writeLines(missing, file)
  cat(sprintf("NODE KINDS NEEDED: %d node(s) of %s are not in the kinds file %s: %s. Written to %s. Next command (login node, seconds, asks Slurm only): bash hpc/l2d_form_nodekinds.sh %s | tail -n +2 >> %s   -- then run this reading again (nothing of it was written)\n",
              length(missing), what, kl2f_rel(study, kinds_file), paste(missing, collapse = ", "), kl2f_rel(study, file), kl2f_rel(study, file), kl2f_rel(study, kinds_file)))
  KL2F$exit_nodekinds
}
kl2f_target_file <- function(run2_root, rate_id, dataset_id) file.path(run2_root, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))

kl2f_abs <- function(f, study) if (is.null(f)) NULL else if (grepl("^/", f)) f else file.path(study, f)
kn_a4n_rc_args <- function(a) {   # L2D-A4n change
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(l2d = opt("--l2d-root"), kinds = opt("--node-kinds"), tag = opt("--tag", ""), rows = opt("--rows-file"), eval_only = "--eval-only" %in% a, collect = "--collect" %in% a)
}
# marked copy of kl2f_rc_next_files
kl2f_rc_next_files <- function(x, out, stem, study) {
  w <- function(v, f) { if (length(v)) writeLines(v, f); length(v) }
  ck <- x[x$item == "C1" & grepl("^KINDS", x$verdict), , drop = FALSE]; co <- x[x$item == "C1" & grepl("^OPEN", x$verdict), , drop = FALSE]
  n1 <- w(ck$dataset_id, file.path(out, paste0(stem, "_rows_kinds.txt")))
  w(co$dataset_id, file.path(out, paste0(stem, "_rows_open.txt")))
  w(sort(unique(c(ck$node_new, ck$node_old, co$node_new, co$node_old)[!is.na(c(ck$node_new, ck$node_old, co$node_new, co$node_old))]), method = "radix"), file.path(out, paste0(stem, "_nodes.txt")))
  if (nrow(co)) {
    idx <- list()
    for (k in sort(unique(co$kind_old), method = "radix")) {
      f <- file.path(out, sprintf("%s_second_%s.txt", stem, gsub("[^A-Za-z0-9]+", "_", k))); ids <- co$dataset_id[co$kind_old == k]
      writeLines(ids, f); idx[[length(idx) + 1L]] <- data.frame(kind = k, rows_file = kl2f_rel(study, f), n = length(ids), stringsAsFactors = FALSE)
    }
    kn_run2_write_tsv(do.call(rbind, idx), file.path(out, paste0(stem, "_second_index.tsv")))
  }
  c(kinds = n1, open = nrow(co))
}
kn_a4n_rc_units <- function(root) {   # L2D-A4n change: the data sets are those of the units source table of the label
  u <- kn_a4c_read_split(file.path(root, "tables", KL2A4N$units_source))
  kn_a4c_count("data sets of the reference check", nrow(u), KL2A4N$n_datasets)
  kn_a4c_chk(!anyDuplicated(u$dataset_id), "a data set is in the table twice")
  u[order(u$dataset_id, method = "radix"), , drop = FALSE]
}
# Every reading and every verdict is repeatable under the same label, one folder per attempt: <root>/tables/l2d_a4n_refcheck/<read|kinds|second|collect>/<stamp>/ (finished.txt or verdict.txt written
# last), evaluations below <root>/fc_check/c1_eval/<stamp>/. The newest attempt counts.
# the newest stored evaluation of a data set ("" when there is none)
kn_a4n_rc_eval_file <- function(root, d) {
  f <- file.path(kn_a4n_attempts(file.path(root, "fc_check", "c1_eval")), paste0(d, "__eval.rds")); f <- f[file.exists(f)]
  if (length(f)) f[[length(f)]] else ""
}
# the reading of one population: C4, C3 and C1 (marked copy of the loop of kl2f_rc_main; C2 left out)
kn_a4n_rc_read <- function(root, A, study) {   # L2D-A4n change
  units <- kn_a4n_rc_units(root); all_u <- units
  if (!is.null(A$rows)) {
    ids <- trimws(readLines(kl2f_abs(A$rows, study), warn = FALSE)); ids <- ids[nzchar(ids)]
    if (!length(ids) || !all(ids %in% units$dataset_id)) stop(sprintf("--rows-file names %d data set(s) that are not rows of the units table (or none)", sum(!(ids %in% units$dataset_id))), call. = FALSE)
    units <- units[units$dataset_id %in% ids, , drop = FALSE]
  }
  if (A$eval_only) {
    att <- kn_a4n_attempt_dir(file.path(root, "fc_check", "c1_eval"))
    for (i in seq_len(nrow(units))) {
      d <- units$dataset_id[i]; rate <- units$rate_id[i]; kn_run2_assert_guard()
      ef <- file.path(att, paste0(d, "__eval.rds"))
      pop <- readRDS(file.path(root, "populations", units$generator[i], paste0(units$population_id[i], ".rds"))); target <- readRDS(kl2f_target_file(root, rate, d))
      style <- rv_grf_style(units$generator[i]); K <- kn_run2_stt_parse_karyotypes(target$U); storage.mode(K) <- "integer"
      rs <- data.frame(karyotype = target$U, fitness = as.numeric(rv_landscape_parts(pop$landscape, K, style)$fitness), viable = kn_run2_viable(K, pop$landscape, units$generator[i]), stringsAsFactors = FALSE)
      kn_run2_atomic_rds(list(dataset_id = d, node = Sys.info()[["nodename"]], ref_set = rs), ef)
    }
    writeLines(Sys.info()[["nodename"]], file.path(att, paste0("node_", gsub("[^A-Za-z0-9._-]", "_", Sys.info()[["nodename"]]), ".txt")))
    cat(sprintf("evaluated %d data set(s) on node %s\n", nrow(units), Sys.info()[["nodename"]])); return(0L)
  }
  stem <- sprintf("l2d_a4n_refcheck_read%s", if (nzchar(A$tag)) paste0("_", A$tag) else "")
  out <- kn_a4n_attempt_dir(file.path(root, "tables", "l2d_a4n_refcheck", if (nzchar(A$tag)) A$tag else "read"))
  f_out <- file.path(out, paste0(stem, ".tsv"))
  done <- function(word, status) { kn_a4n_write_lines(word, file.path(out, "finished.txt")); cat(sprintf("reading written in %s\n", out)); status }
  kinds <- if (!is.null(A$kinds)) kn_a4c_read_plain(kl2f_abs(A$kinds, study)) else NULL
  if (!is.null(kinds) && !all(c("node", "kind") %in% names(kinds))) stop("the node-kinds file lacks the columns node and kind", call. = FALSE)
  rows <- list(); miss <- character(0)
  dead_ids <- kn_a4n_unusable_ids(root)                                                    # L2D-A4n fix1
  add <- function(item, d, pass, verdict, differ = "", node_new = NA_character_, node_old = NA_character_, size = NA_real_, usable = TRUE, kind_new = NA_character_, kind_old = NA_character_)
    rows[[length(rows) + 1L]] <<- data.frame(item = item, dataset_id = d, pass = pass, verdict = verdict, differ = paste(differ, collapse = ","), node_new = node_new, node_old = node_old, kind_new = kind_new, kind_old = kind_old, size = size, usable = usable, stringsAsFactors = FALSE)
  for (p in unique(units$population_id)) {
    u <- units[units$population_id == p, , drop = FALSE]
    pop_file <- file.path(root, "populations", u$generator[1L], paste0(p, ".rds")); kn_run2_assert_guard()
    pop <- if (file.exists(pop_file)) readRDS(pop_file) else NULL
    for (i in seq_len(nrow(u))) {
      d <- u$dataset_id[i]; rate <- u$rate_id[i]
      ds_file <- file.path(root, "datasets", u$generator[i], paste0(d, ".rds")); kn_run2_assert_guard()
      ds <- if (file.exists(ds_file)) readRDS(ds_file) else NULL
      if (is.null(ds)) { add("C4", d, FALSE, "STOP: the data set file is missing", usable = NA); next }
      if (is.null(ds$counts)) {   # L2D-A4n fix1 (begin; M1): T is run for every data set and records the outcome; no target record is written
        ti <- kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
        bad <- c(if (!kl1f_done(ti)) "T is not a completed record" else if (!identical(unique(as.character(unname(ti$rec$status))), KL2A4C$n_unusable)) "T is not the recorded outcome of a data set without cells",
                 if (file.exists(kl2f_target_file(root, rate, d))) "a target record exists", if (!(d %in% dead_ids)) "not in the list of the tables job")
        add("C4", d, !length(bad), if (!length(bad)) "not usable: a training day has no cells (T is its recorded outcome, no target record)" else "STOP: a data set without cells does not fit", bad, usable = FALSE); next
      }                                             # L2D-A4n fix1 (end)
      if (d %in% dead_ids) { add("C4", d, FALSE, "STOP: listed as without cells on a training day, but the data set has counts", usable = NA); next }   # L2D-A4n fix1
      tinfo <- kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
      tfile <- kl2f_target_file(root, rate, d)
      c4 <- kl2f_rc_c4(tinfo, file.exists(tfile)); add("C4", d, !length(c4), if (!length(c4)) "ok" else "STOP: reference not usable", c4)
      if (length(c4) || is.null(pop)) { if (is.null(pop)) add("C3", d, FALSE, "STOP: the population file is missing"); next }
      target <- readRDS(tfile)
      c3 <- kl2f_rc_c3(target, ds, pop); add("C3", d, !length(c3), if (!length(c3)) "ok" else "STOP: the target record differs", c3)
      tf <- file.path(root, "truths", u$generator[i], paste0(d, "__truth.rds")); kn_run2_assert_guard()
      if (!file.exists(tf)) { add("C1", d, FALSE, "STOP: the truth object is missing"); next }
      rec <- readRDS(tf); tr <- rec$truth
      if (is.null(tr) || !identical(as.character(rec$status), "ok") || is.null(tr$nodes)) { add("C1", d, FALSE, "STOP: the truth record holds no usable truth object"); next }
      nodes <- tr$nodes
      c1 <- kl2f_rc_c1(target$ref_set, nodes)
      nn <- tinfo$node; no <- kn_run2_record_value(kn_run2_read_record(paste0(tf, ".run.tsv")), "node")
      if (!c1$same && !is.null(kinds)) { m_ <- kl2f_nodes_missing(kinds, c(nn, no)); if (length(m_)) { miss <- union(miss, m_); next } }
      kn_ <- kl2f_kind_of(kinds, nn); ko <- kl2f_kind_of(kinds, no)
      v1 <- if (c1$same) "ok" else if (is.null(kinds)) "KINDS: a difference; the kinds of the two nodes are needed (hpc/l2d_form_nodekinds.sh on the node names of the _nodes.txt file)" else if (is.na(kn_) || is.na(ko)) "STOP: the kind of a node cannot be found (a node that Slurm no longer knows is `unknown`)"
            else if (identical(kn_, ko)) "STOP: the same kind of node and a difference" else "OPEN: evaluate again on the stored side's kind (--eval-only)"
      pass1 <- c1$same
      ef <- kn_a4n_rc_eval_file(root, d)
      if (!c1$same && grepl("^OPEN", v1) && file.exists(ef)) {
        e <- readRDS(ef); c1b <- kl2f_rc_c1(e$ref_set, nodes)
        m_ <- kl2f_nodes_missing(kinds, e$node); if (length(m_)) { miss <- union(miss, m_); next }
        ke_ <- kl2f_kind_of(kinds, e$node)
        if (is.na(ke_)) v1 <- "STOP: the kind of the evaluation's node cannot be found (it is `unknown`: Slurm no longer knows the node)"
        else if (!identical(ke_, ko)) v1 <- sprintf("STOP: the evaluation ran on a node of kind %s, not of the stored side's kind %s", ke_, ko)
        else if (c1b$same) { pass1 <- TRUE; v1 <- sprintf("ok after the evaluation on a node of the stored side's kind; the size of the first difference: %g", c1$size) }
        else v1 <- "STOP: different on a node of the stored side's kind too"
      }
      add("C1", d, pass1, v1, if (!c1$same) sprintf("%d karyotypes, largest difference %g", c1$n, c1$size), nn, no, c1$size, kind_new = kn_, kind_old = ko)
    }
    if (is.null(A$rows)) {
      ds_all <- Filter(Negate(is.null), lapply(u$dataset_id, function(d) { kn_run2_assert_guard(); f <- file.path(root, "datasets", u$generator[1L], paste0(d, ".rds")); if (file.exists(f)) readRDS(f) else NULL }))
      n_of <- length(ds_all); ds_all <- Filter(function(x) !is.null(x$counts), ds_all)                                                    # L2D-A4n fix1
      if (n_of > 0L && !length(ds_all) && all(u$dataset_id %in% dead_ids)) { add("C3", paste0("population:", p), TRUE, "no usable data set of this population: no draw to compare (recorded outcome)", usable = FALSE); next }   # L2D-A4n fix1
      days <- unique(unlist(lapply(ds_all, function(x) names(x$targets))))
      same_depth <- all(vapply(days, function(k) { y <- lapply(ds_all, function(x) { z <- x$targets[[k]]; if (is.null(z)) NULL else z[[length(z)]] }); y <- Filter(Negate(is.null), y); length(y) < 2L || all(vapply(y[-1L], identical, NA, y[[1L]])) }, NA))
      days_n <- length(days)                                                             # L2D-A4n change: a population whose draws cannot be compared is not a pass
      add("C3", paste0("population:", p), same_depth && days_n > 0L, if (same_depth && days_n > 0L) "ok" else if (!days_n) "STOP: no draw to compare" else "STOP: the draw of a day differs between depths", if (!same_depth) "draw at three depths")
    }
  }
  if (length(miss)) return(kl2f_nodes_missing_report(miss, file.path(out, paste0(stem, "_nodes_missing.txt")), kl2f_abs(A$kinds, study), study, sprintf("the C1 readings of %s", stem)))
  x <- do.call(rbind, rows)
  kn_a4c_chk(!is.null(x) && nrow(x) > 0L, "the reading compared nothing")
  kn_run2_write_tsv(x, f_out)
  s <- stats::aggregate(list(n = rep(1L, nrow(x)), n_pass = as.integer(x$pass)), list(item = x$item), sum)
  kn_run2_write_tsv(s, file.path(out, paste0(stem, "_summary.tsv")))
  for (i in seq_len(nrow(s))) cat(sprintf("%s: %d row(s), %d pass\n", s$item[i], s$n[i], s$n_pass[i]))
  nx <- kl2f_rc_next_files(x, out, stem, study)
  bound <- kl2f_node_bound(nrow(all_u))
  cat(sprintf("node rule: %d C1 row(s) need the kinds of their nodes, %d need the evaluation on the stored side's kind (bound: floor(%d%% of %d T) = %d)\n", nx[["kinds"]], nx[["open"]], KL2F$node_rerun_pct, nrow(all_u), bound))
  stops <- !x$pass & !grepl("^(KINDS|OPEN)", x$verdict)
  if (any(stops)) { cat(sprintf("STOP S-A4-2: %d reference check row(s) not passed: %s\n", sum(stops), paste(unique(x$verdict[stops]), collapse = " | "))); return(done("STOP", 1L)) }
  if (nx[["open"]] > bound) { cat("STOP S-A4-2: more reruns than the bound of the node rule\n"); return(done("STOP", 1L)) }
  cat(if (any(!x$pass)) "rows go on to the next reading; then --collect\n" else "no stop in this reading; the verdict is --collect's\n")
  done("READ", 0L)
}
# The verdict: every data set of the label has its latest C4, C1 and C3 rows passed; every population has its draw row; nothing is left open.
kn_a4n_rc_collect <- function(root) {   # L2D-A4n change
  base <- file.path(root, "tables", "l2d_a4n_refcheck")
  att <- kn_a4n_attempt_dir(file.path(base, "collect"))
  final <- file.path(att, "l2d_a4n_refcheck.tsv")
  units <- kn_a4n_rc_units(root)
  # the newest attempt of each reading counts. A follow-up reading counts only when it was started after the reading before it; a newest attempt that did not finish is a stop, not a fall-back.
  newest <- function(kind, after) {
    a <- kn_a4n_attempts(file.path(base, kind)); a <- a[basename(a) > after]
    if (!length(a)) return(NULL)
    d <- a[[length(a)]]; stem <- sprintf("l2d_a4n_refcheck_read%s", if (kind == "read") "" else paste0("_", kind))
    f <- file.path(d, paste0(stem, ".tsv"))
    kn_a4c_chk(file.exists(file.path(d, "finished.txt")) && file.exists(f), sprintf("the newest attempt of the %s reading did not finish: %s (run that reading again)", kind, d))
    t <- kn_a4c_read_plain(f); t$pass <- t$pass %in% c("TRUE", TRUE); t$reading <- if (kind == "read") "first" else kind
    list(tab = t, stamp = basename(d))
  }
  first <- newest("read", "")
  kn_a4c_chk(!is.null(first), "reading 1 of the reference check is missing")
  kinds <- newest("kinds", first$stamp)
  second <- newest("second", if (is.null(kinds)) first$stamp else kinds$stamp)
  r <- rbind(first$tab, kinds$tab, second$tab)
  # L2D-A4n fix1 (begin; M2): every reading attempt of the chain in force (reading 1 and all kinds and second attempts started after it), not only the newest of each
  chain <- list()
  for (kind in c("read", "kinds", "second")) {
    a <- kn_a4n_attempts(file.path(base, kind)); a <- a[if (kind == "read") basename(a) == first$stamp else basename(a) > first$stamp]
    for (d in a) {
      stem <- sprintf("l2d_a4n_refcheck_read%s", if (kind == "read") "" else paste0("_", kind))
      f <- file.path(d, paste0(stem, ".tsv")); w <- file.path(d, "finished.txt")
      chain[[length(chain) + 1L]] <- list(at = d, word = if (file.exists(w)) paste(readLines(w, warn = FALSE), collapse = " ") else NA_character_, tab = if (file.exists(f)) kn_a4c_read_plain(f) else NULL)
    }
  }
  words <- vapply(chain, function(z) z$word, "")
  # STOP in finished.txt: that reading found a row that did not pass and waits for no other reading, or more rows open than the bound allows. A later, smaller reading must not hide it.
  stopped <- vapply(chain[words %in% "STOP"], function(z) z$at, ""); odd <- vapply(chain[!(words %in% c("READ", "STOP", NA))], function(z) z$at, "")
  reruns <- unique(unlist(lapply(chain, function(z) if (is.null(z$tab)) NULL else z$tab$dataset_id[z$tab$item == "C1" & grepl("^(OPEN|ok after the evaluation)", z$tab$verdict)])))
  cat(sprintf("reading attempts of the chain in force: %d (finished with READ %d, with STOP %d, not finished %d)\n", length(chain), sum(words %in% "READ"), length(stopped), sum(is.na(words))))
  # L2D-A4n fix1 (end)
  key <- paste(r$item, r$dataset_id)
  last <- r[!duplicated(key, fromLast = TRUE), , drop = FALSE]
  c4 <- last[last$item == "C4", , drop = FALSE]
  usable <- c4$dataset_id[c4$usable %in% c("TRUE", TRUE)]
  c1 <- last[last$item == "C1", , drop = FALSE]
  c3 <- last[last$item == "C3" & !startsWith(last$dataset_id, "population:"), , drop = FALSE]
  c3p <- last[last$item == "C3" & startsWith(last$dataset_id, "population:"), , drop = FALSE]
  n_open <- length(reruns)                                                                 # L2D-A4n fix1: distinct data sets, open or passed only by an evaluation, in any reading of the chain
  dead_ids <- intersect(kn_a4n_unusable_ids(root), units$dataset_id)                      # L2D-A4n fix1 (begin; M1)
  not_usable <- c4$dataset_id[c4$usable %in% c("FALSE", FALSE)]
  pop_dead <- sort(unique(units$population_id)[vapply(unique(units$population_id), function(p) all(units$dataset_id[units$population_id == p] %in% dead_ids), NA)])
  c3p_none <- sort(sub("^population:", "", c3p$dataset_id[c3p$usable %in% c("FALSE", FALSE)]))   # L2D-A4n fix1 (end)
  want_pop <- if (kn_a4c_small()) length(unique(units$population_id)) else KL2A4N_RC$n_populations
  why <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) why <<- c(why, msg)
  add(setequal(c4$dataset_id, units$dataset_id), sprintf("C4 has %d data set(s), %d expected", nrow(c4), nrow(units)))
  add(length(usable) > 0L, "no usable data set")
  add(setequal(not_usable, dead_ids), sprintf("%d data set(s) not usable in C4, %d listed as without cells on a training day", length(not_usable), length(dead_ids)))   # L2D-A4n fix1
  add(identical(as.character(c3p_none), as.character(pop_dead)), sprintf("%d population row(s) without a draw, %d population(s) without a usable data set", length(c3p_none), length(pop_dead)))   # L2D-A4n fix1
  add(!length(stopped), sprintf("%d reading(s) of the chain in force ended with STOP (%s): start the chain again with reading 1", length(stopped), paste(basename(stopped), collapse = ", ")))   # L2D-A4n fix1
  add(!length(odd), "a finished.txt holds another word than READ or STOP")   # L2D-A4n fix1
  add(setequal(c1$dataset_id, usable), sprintf("C1 has %d data set(s), %d usable expected", nrow(c1), length(usable)))
  add(setequal(c3$dataset_id, usable), sprintf("C3 has %d data set(s), %d usable expected", nrow(c3), length(usable)))
  add(nrow(c3p) == want_pop, sprintf("C3 has %d population row(s), %d expected", nrow(c3p), want_pop))
  add(all(last$pass), sprintf("%d row(s) not passed in their latest reading: %s", sum(!last$pass), paste(unique(last$verdict[!last$pass]), collapse = " | ")))
  add(n_open <= kl2f_node_bound(nrow(units)), sprintf("%d reruns, the bound of the node rule is %d", n_open, kl2f_node_bound(nrow(units))))
  cat(sprintf("reference check: data sets %d expected, %d read; usable %d (not usable: %d); compared C1 %d, C3 %d, C4 %d, population draws %d; reruns of the node rule %d\n",
              nrow(units), nrow(c4), length(usable), nrow(c4) - length(usable), nrow(c1), nrow(c3), nrow(c4), nrow(c3p), n_open))
  cat(sprintf("data sets without cells on a training day: %d expected, %d read as not usable; populations without a usable data set: %d expected, %d read\n", length(dead_ids), length(not_usable), length(pop_dead), length(c3p_none)))   # L2D-A4n fix1
  if (length(why)) { kn_run2_write_tsv(last, file.path(att, "l2d_a4n_refcheck_failed.tsv")); kn_a4n_write_lines("FAIL", file.path(att, "verdict.txt")); cat(sprintf("STOP S-A4-2: %s (%s)\n", paste(why, collapse = "; "), att)); return(1L) }
  kn_run2_write_tsv(last, final)
  kn_a4n_write_lines("PASS", file.path(att, "verdict.txt"))
  cat(sprintf("PASS: every T and its target record pass C1, C3 and C4 (%s)\n", att))
  0L
}
kn_a4n_rc_main <- function(argv) {   # L2D-A4n change
  kn_a4c_refuse(argv)
  study <- Sys.getenv("KN_STUDY"); A <- kn_a4n_rc_args(argv)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  root <- sub("/+$", "", kl2f_abs(A$l2d, study)); kn_a4c_label_of_root(root)
  if (!(A$tag %in% c("", "kinds", "second"))) stop("--tag is kinds or second", call. = FALSE)
  if (nzchar(A$tag) && (is.null(A$rows) || is.null(A$kinds))) stop("--tag needs --rows-file and --node-kinds", call. = FALSE)
  if (A$eval_only && (is.null(A$rows) || nzchar(A$tag))) stop("--eval-only evaluates only the rows named by --rows-file (and takes no --tag)", call. = FALSE)
  if (!nzchar(A$tag) && !A$eval_only && !is.null(A$rows)) stop("--rows-file goes with --tag or --eval-only", call. = FALSE)
  if (A$collect && (A$eval_only || nzchar(A$tag))) stop("--collect takes no other reading option", call. = FALSE)
  kn_run2_assert_guard()
  if (A$collect) kn_a4n_rc_collect(root) else kn_a4n_rc_read(root, A, study)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4n_refcheck_Ver2.R")) {   # L2D-A4n fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    argv <- commandArgs(trailingOnly = TRUE)
    if ("--eval-only" %in% argv) {                                                    # the patched landscape code and its library, only for the evaluation
      code <- Sys.getenv("KN_CPL_CODE", file.path(Sys.getenv("KN_STUDY"), "lib_l2d_cpl_code"))
      if (!file.exists(file.path(code, "BUILD.tsv")) || basename(normalizePath(code)) != "lib_l2d_cpl_code") stop("the patched landscape code lib_l2d_cpl_code (with BUILD.tsv) is missing: ", code, call. = FALSE)
      if (basename(Sys.getenv("RVSIM_LIB")) != "lib_l2d_cpl_rvsim") stop("RVSIM_LIB must be the patched library lib_l2d_cpl_rvsim, not ", Sys.getenv("RVSIM_LIB"), call. = FALSE)
      code <- normalizePath(code); Sys.setenv(ROUND_HOME = code)
      source(file.path(code, "sim", "sim_api.R")); source(file.path(code, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
      if (!exists("rv_cpl_parts_cpp", mode = "function")) stop("the loaded simulators are not the patched ones (no rv_cpl_parts_cpp)", call. = FALSE)
    }
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4n_fc_lib.R", "kn_l2d_a4c_fc_checks_Ver2.R", "kn_l2d_a4n_unusable.R"))   # L2D-A4n fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))   # L2D-A4n fix1
    KL2F$exit_nodekinds <<- KL2A4N_RC$exit_nodekinds; KL2F$node_rerun_pct <<- KL2A4N_RC$node_rerun_pct
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kn_a4n_rc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4n_refcheck_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-A4n fix1
      quit(status = code)
    }
    quit(status = st)
  }
})
