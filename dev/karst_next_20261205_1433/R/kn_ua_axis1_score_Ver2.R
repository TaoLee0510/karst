# kn_ua_axis1_score_Ver2.R -- second version (findings S1, S2, S4, S5, S6 of log/UA_1.3s_audit_B.md; R/kn_ua_axis1_score.R stays as it is): the scorer of line UA, step 1.2s part B: the tables of the six items of the landscape error, their intervals and the rule of item 2 (design/D_UA_STAGE1_r4.md part 6, 1.3).
# It runs once: it refuses if ROOT/score/axis1 exists, without the spec gate, without the gap experiment's recomputation gate, while a planned task record is missing or from other code, and, before
# anything is written to the score folder, if the check of 6.3 does not come out (6.3: "a difference is explained before anything is read"; the explanation is a file that the caller names).
# It prints counts, checks and paths. It runs BEFORE part A's scorer, which takes ROOT/score/axis1/ua_item2_for_g1.tsv as --item2.
#   Rscript R/kn_ua_axis1_score_Ver2.R --root ROOT --tag uN --gap-gate FILE --gap-tag uM [--gap-root DIR] [--missing-ok FILE] [--check-explained FILE]
# ROOT is <study>/results_hpc/ua/ua_s1_<date> and equals KN_UA_S1_OUT when that is set; the tables are ROOT/tables. The gap experiment's gate must name the sha256 of the gap_manifest.tsv of its score.
# A fit that is missing or a truth object with an error stops the run unless --missing-ok names a file that gives the reason.
#   Rscript R/kn_ua_axis1_score_Ver2.R --code-hash
# Exit codes: guard refusal 5, out of memory 4, input missing 3, else 1.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R", "kn_ua_s1_add_lib.R", "kn_ua_axis1_lib.R")) source(file.path(KN_STUDY, "R", f))
kax_check_files(KN_STUDY, "score")
# the last lines of the audited score lib rename a function of the units script of Amendment 4, which is not sourced here: an empty stand-in, never used (as R/kn_l2d_gap_score_Ver2.R)
ka4u_code_files <- function(mode = "units") character(0)
for (f in setdiff(kax_deps("score"), c("R/kn_boot_guard.R", "R/kn_guard.R"))) source(file.path(KN_STUDY, f))

args <- commandArgs(trailingOnly = TRUE)
opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) return(default); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
need <- function(k) { v <- opt(k); if (is.null(v)) stop("missing option ", k, call. = FALSE); v }
code_hash <- kus_hash_files(KN_STUDY, c("R/kn_ua_s1_add_lib.R", sub("^R/kn_ua_axis1_score.R$", "R/kn_ua_axis1_score_Ver2.R", kax_code_files("score"))))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
absp <- function(p) kl2g_abs(p, KN_STUDY)
root <- sub("/+$", "", absp(need("--root")))
tag <- need("--tag"); gap_tag <- need("--gap-tag")
if (!grepl("^u[0-9]+$", tag) || !grepl("^u[0-9]+$", gap_tag)) stop("--tag and --gap-tag must be u followed by digits", call. = FALSE)
if (!kus_is_label_root(KN_STUDY, root)) stop("ROOT must be the label folder <study>/results_hpc/ua/ua_s1_<date>", call. = FALSE)
env_root <- sub("/+$", "", Sys.getenv("KN_UA_S1_OUT", ""))
if (nzchar(env_root) && !identical(env_root, root)) stop("--root is not the label folder of KN_UA_S1_OUT", call. = FALSE)
if ("--tables" %in% args) stop("--tables is not an option: the tables are ROOT/tables", call. = FALSE)
tables <- file.path(root, "tables")
gap_root <- absp(opt("--gap-root", KUS$gap_root))
TABLES <- c(own = "tasks_ua_axis1_own.tsv", cpl = "tasks_ua_axis1_cpl.tsv")
ROW_COLS <- c("set", "item", "cell", "nodes", "arm", "rates", "quantity", "role", "n_datasets", "n_units", "n_bases", "median", "mean", "lo", "hi", "interval")

main <- function() {
  kus_spec_gate(KN_STUDY)
  tie <- kus_gap_tie(if (is.null(opt("--gap-gate"))) NULL else absp(opt("--gap-gate")), gap_root, gap_tag)
  gap_gate_sha <- tie$gate_sha
  out <- file.path(root, "score", "axis1")
  if (file.exists(out) || file.exists(paste0(out, ".partial"))) kus_defect("refused: the scorer runs once; score/axis1 (or an unfinished score/axis1.partial) exists in this label")

  # ---- the tables and the planned task records
  man <- kl2g_read_plain(file.path(tables, "ua_axis1_manifest.tsv"))
  profile_hash <- kus_hash_files(KN_STUDY, sub("^R/kn_ua_axis1_profile.R$", "R/kn_ua_axis1_profile_Ver2.R", kax_code_files("profile")))
  if (!identical(man$sha256[man$role == "code_hash"], profile_hash)) kus_defect("refused: the tables were made by other code")
  recs <- list(); problems <- character(0)
  for (pop in names(TABLES)) {
    f <- file.path(tables, TABLES[[pop]])
    k <- which(man$role == "output" & man$file == TABLES[[pop]])
    if (length(k) != 1L || !identical(kn_run2_sha256(f), man$sha256[k])) kus_defect(paste(TABLES[[pop]], "differs from the manifest of the tables"))
    t <- kl2g_read_table(f)
    if (nrow(t) != as.integer(man$sha256[man$role == "rows" & man$file == TABLES[[pop]]])) kus_defect(paste("refused: the table holds another number of development rows than its manifest:", TABLES[[pop]]))
    for (i in sort(unique(t$task))) {
      x <- kus_read_completed(file.path(root, "axis1", tag, pop, paste0("task_", i, ".rds")))
      if (is.null(x)) { problems <- c(problems, sprintf("%s task %d", pop, i)); next }
      r <- x$rec
      if (!identical(r$format, KAX$format) || !identical(r$pop, pop) || r$task != i) kus_defect(sprintf("the record of %s task %d is of another task or format", pop, i))
      if (!identical(r$code_hash, profile_hash)) kus_defect(sprintf("refused: the record of %s task %d was made by other code", pop, i))
      if (!identical(r$table_sha256, man$sha256[k]) || !identical(r$datasets, t$dataset_id[t$task == i])) kus_defect(sprintf("refused: the record of %s task %d does not hold the data sets of its task", pop, i))
      if (!identical(r$item3_unit_arms, KAX$item3_unit_arms)) kus_defect("refused: a record was made with another unit rule of item 3")
      r$record_sha256 <- x$sha
      recs[[length(recs) + 1L]] <- r
    }
  }
  if (length(problems)) kl2g_missing(sprintf("refused: %d planned task record(s) missing (first: %s)", length(problems), problems[1L]))
  bind <- function(k) { l <- Filter(Negate(is.null), lapply(recs, function(r) r[[k]])); if (!length(l)) return(NULL); x <- do.call(rbind, l); rownames(x) <- NULL; x }
  meta <- bind("meta")
  it <- stats::setNames(lapply(paste0("item", 1:6), bind), paste0("item", 1:6))
  if (anyDuplicated(paste(meta$dataset_id, meta$arm))) kus_defect("a data set is in two records")

  # ---- the counts by set, arm and status, before anything else is read: a fit that is not reached must not pass in silence
  st <- stats::aggregate(list(n = rep(1L, nrow(meta))), meta[c("set", "arm", "status")], sum)
  for (i in seq_len(nrow(st))) cat(sprintf("data sets: set %s, arm %s, status %s: %d\n", st$set[i], st$arm[i], st$status[i], st$n[i]))
  missing_sha <- NULL
  if (any(meta$status %in% c("fit_missing", "truth_error"))) {
    mf <- opt("--missing-ok")
    if (is.null(mf)) kus_defect(sprintf("refused: %d data set arm(s) with fit_missing or truth_error (--missing-ok FILE names the reason)", sum(meta$status %in% c("fit_missing", "truth_error"))))
    mf <- absp(mf)
    if (!file.exists(mf) || !isTRUE(file.size(mf) > 0)) kus_defect("the file of --missing-ok is missing or empty")
    missing_sha <- kn_run2_sha256(mf)
  }

  # ---- the check of 6.3, before anything else is made
  s1 <- it$item3
  s1 <- if (is.null(s1)) data.frame(dataset_id = character(0), frame = character(0), nodes = character(0), cell = character(0), n_low_den = integer(0), n_low = integer(0)) else s1[s1$frame == "stage1", , drop = FALSE]
  j <- match(s1$dataset_id, meta$dataset_id[meta$arm == "oracle"])
  mo <- meta[meta$arm == "oracle", , drop = FALSE]
  if (anyNA(j) || !all(mo$set[j] == "own_pool3") || !all(mo$rate_id[j] %in% KAX$lit)) kus_defect("a row of the check of 6.3 is not of the frame of stage 1")
  s1$base <- mo$base[j]
  check <- kax_check63(s1)
  for (i in seq_len(nrow(check))) cat(sprintf("check 6.3 %s: found %s, expected %s, equal %s\n", check$item[i], format(check$found[i], digits = 6), format(check$expected[i]), check$equal[i]))
  explained_sha <- NULL
  if (any(check$equal != "yes")) {
    ef <- opt("--check-explained")
    if (is.null(ef)) {
      stamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
      sf <- file.path(root, "state", sprintf("ua_axis1_check_6p3_%s.tsv", stamp))
      kn_run2_write_tsv(check, sf)
      # beside the four totals: what each data set and each base of the frame of stage 1 gives, to set against stage 1's tables
      fr <- mo[mo$set == "own_pool3" & mo$rate_id %in% KAX$lit, , drop = FALSE]
      y <- s1[s1$nodes == "study" & s1$cell %in% c("event", "onesided"), , drop = FALSE]
      den <- function(cell) { z <- y[y$cell == cell, , drop = FALSE]; v <- z$n_low_den[match(fr$dataset_id, z$dataset_id)]; v[is.na(v)] <- 0L; as.integer(v) }
      pd <- data.frame(dataset_id = fr$dataset_id, base = fr$base, n_major = fr$n_major, n_low_den_event = den("event"), n_low_den_onesided = den("onesided"), split = "development", stringsAsFactors = FALSE)
      kn_run2_write_tsv(pd, file.path(root, "state", sprintf("ua_axis1_check_6p3_datasets_%s.tsv", stamp)))
      pb <- do.call(rbind, lapply(c("event", "onesided"), function(cell) {
        v <- pd[[paste0("n_low_den_", cell)]]
        ids <- sort(unique(pd$base), method = "radix")
        units <- vapply(ids, function(b) sum(v[pd$base == b]), 0); n_ds <- vapply(ids, function(b) sum(v[pd$base == b] > 0), 0L)
        data.frame(cell = cell, base = ids, units = unname(units), data_sets = unname(n_ds), has_value = ifelse(units >= KAX$min_units_base & n_ds >= KAX$min_ds_base, "yes", "no"), stringsAsFactors = FALSE)
      }))
      kn_run2_write_tsv(pb, file.path(root, "state", sprintf("ua_axis1_check_6p3_bases_%s.tsv", stamp)))
      kus_defect(paste("refused: the check of 6.3 does not come out; a difference is explained before anything is read (--check-explained FILE). Written:", sf))
    }
    ef <- absp(ef)
    if (!file.exists(ef) || !isTRUE(file.size(ef) > 0)) kus_defect("the explanation file of the check of 6.3 is missing or empty")
    explained_sha <- kn_run2_sha256(ef)
  }

  # ---- the tables of the six items
  ok <- meta[meta$status == "ok", , drop = FALSE]
  if (any(ok$set != "cpl_old15" & ok$multiplier_present %in% FALSE)) kus_defect("an own truth object lacks the field multiplier")
  no_mult <- any(ok$set == "cpl_old15" & ok$multiplier_present %in% FALSE)
  res <- kax_tables(meta, it, if (no_mult) setdiff(KAX$sets, "cpl_old15") else KAX$sets)
  names_out <- c(paste0("item", 1:6), "item6_beside")
  empty <- as.data.frame(stats::setNames(rep(list(character(0)), length(ROW_COLS)), ROW_COLS))
  for (n in names_out) if (is.null(res[[n]])) res[[n]] <- empty
  rule <- kax_item2_rule(res$item2)

  num17 <- function(x) ifelse(is.na(x), "NA", sprintf("%.17g", x))
  for_g1 <- data.frame(set = rule$set, median = num17(rule$median), stringsAsFactors = FALSE)
  cnt <- function(x, by) { a <- stats::aggregate(list(n = rep(1L, nrow(x))), x[by], sum); a$group <- apply(as.matrix(a[by]), 1L, paste, collapse = ":"); a[, c("group", "n")] }
  counts <- cbind(what = "data set by arm: set:arm:rate:status", cnt(meta, c("set", "arm", "rate_id", "status")))
  i2 <- it$item2
  if (!is.null(i2)) {
    i2$set <- meta$set[match(i2$dataset_id, meta$dataset_id)]
    counts <- rbind(counts, cbind(what = "item 2: set:arm:status", cnt(i2, c("set", "arm", "status"))))
    a <- stats::aggregate(list(n = i2$n_no_rate), list(set = i2$set, arm = i2$arm), function(v) sum(v, na.rm = TRUE))
    counts <- rbind(counts, data.frame(what = "item 2: dropped starting karyotypes without a true rate: set:arm", group = paste(a$set, a$arm, sep = ":"), n = a$n, stringsAsFactors = FALSE))
  }
  if (!is.null(i2)) {
    for (w in list(list("item 2: data sets with exactly one dropped, off-map karyotype with a true rate (SD 0 by construction): set:arm", i2$n_kar %in% 1L),
                   list("item 2: data sets with at least one dropped, off-map karyotype with a true rate: set:arm", !is.na(i2$n_kar) & i2$n_kar >= 1L))) {
      a <- stats::aggregate(list(n = as.integer(w[[2L]])), list(set = i2$set, arm = i2$arm), sum)
      counts <- rbind(counts, data.frame(what = w[[1L]], group = paste(a$set, a$arm, sep = ":"), n = a$n, stringsAsFactors = FALSE))
    }
  }
  inputs <- bind("inputs")
  counts <- rbind(counts, data.frame(what = c("domain checks passed", "stored input records read"), group = "all", n = c(sum(vapply(recs, function(r) r$domain_checked, 0L)), if (is.null(inputs)) 0L else nrow(inputs)), stringsAsFactors = FALSE))

  tmp <- paste0(out, ".partial")
  dir.create(tmp, recursive = TRUE)
  files <- c(sprintf("ua_%s.tsv", names_out), "ua_item2_rule.tsv", "ua_item2_for_g1.tsv", "ua_counts.tsv", "ua_check_6p3.tsv", "ua_records.tsv", "ua_sheet.txt")
  for (n in names_out) kn_run2_write_tsv(res[[n]], file.path(tmp, sprintf("ua_%s.tsv", n)))
  kn_run2_write_tsv(rule, file.path(tmp, "ua_item2_rule.tsv"))
  kn_run2_write_tsv(for_g1, file.path(tmp, "ua_item2_for_g1.tsv"))
  kn_run2_write_tsv(counts, file.path(tmp, "ua_counts.tsv"))
  kn_run2_write_tsv(check, file.path(tmp, "ua_check_6p3.tsv"))
  kn_run2_write_tsv(data.frame(pop = vapply(recs, function(r) r$pop, ""), task = vapply(recs, function(r) as.integer(r$task), 0L), sha256 = vapply(recs, function(r) r$record_sha256, ""), build_id = vapply(recs, function(r) r$build_id, ""), stringsAsFactors = FALSE),
                    file.path(tmp, "ua_records.tsv"))
  sheet <- c(sprintf("UA stage 1, the six items of the landscape error, score, %s", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
             sprintf("spec sha256 %s", KUS$spec_sha256), sprintf("gap recomputation gate sha256 %s", gap_gate_sha), tie$line,
             if (!is.null(missing_sha)) sprintf("fits missing or truth errors accepted (--missing-ok), file sha256 %s", missing_sha),
             "items 4 and 5: n_datasets counts all data sets of the reading, not only those with an edge in the class; no number of edges is given.",
             sprintf("code hash (score) %s", code_hash), sprintf("code hash (profile records) %s", profile_hash),
             sprintf("manifest of the tables sha256 %s", kn_run2_sha256(file.path(tables, "ua_axis1_manifest.tsv"))),
             sprintf("unit rule of item 3: finite prediction in %s", if (KAX$item3_unit_arms == "both") "both arms" else "the arm that is read"),
             sprintf("check of 6.3: %s", if (all(check$equal == "yes")) "comes out" else paste("DIFFERS; explanation file sha256", explained_sha)),
             if (no_mult) "coupled truth objects lack the field multiplier: item 3 is read on own landscapes only" else "coupled truth objects hold the field multiplier",
             "rule of item 2 (median over bases, true-rate arm; at least 0.10):",
             sprintf("  %s: %s (median %s, mean %s, bases %d)", rule$set, rule$at_least_line, format(rule$median, digits = 6), format(rule$mean, digits = 6), rule$n_bases))
  writeLines(sheet, file.path(tmp, "ua_sheet.txt"))
  kn_run2_write_tsv(data.frame(file = files, sha256 = vapply(file.path(tmp, files), kn_run2_sha256, ""), stringsAsFactors = FALSE), file.path(tmp, "ua_manifest.tsv"))
  if (!file.rename(tmp, out)) kus_defect("could not rename the score folder")
  cat(sprintf("scored: %d task records, %d data sets; written %s\n", length(recs), length(unique(meta$dataset_id)), out))
  cat(sprintf("item-2 table for part A: %s\n", file.path(out, "ua_item2_for_g1.tsv")))
  invisible(0L)
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); kus_guard_on(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_axis1_score_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
