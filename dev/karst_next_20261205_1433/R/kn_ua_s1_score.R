# kn_ua_s1_score.R -- the scorer of line UA, step 1.2s part A: every table of parts 2 to 5 and 7 of design/D_UA_STAGE1_r4.md. A new file. It runs once: it refuses if ROOT/score/forecast exists,
# without the spec gate, without the gap experiment's recomputation gate, without a passed remake check, while a planned record is neither completed nor recorded as an outcome, and above 5% failures
# of Ng0, Nmapg0 or Kedge (unless Tao's decision file is given). Without the pilot gate the level part gets the word `not read` (spec 1.2). It prints counts and paths, no value.
#   Rscript R/kn_ua_s1_score.R --root ROOT --tag uN --gap-gate FILE --gap-tag uM --item2 FILE [--tables DIR] [--gap-root DIR] [--outcomes FILE] [--cells FILE] [--tao-decision FILE] [--pilot-gate FILE]
#     --item2    a table set, median (set: own_pool3, cpl_old15): item 2 of part 6, from part B's scorer (row 6 of gate G1)
#     --outcomes a table dataset_id, member, class (a final class of a task that did not complete) for planned forecasts without a record
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R")) source(file.path(KN_STUDY, "R", f))
kus_check_gap(KN_STUDY, kus_deps("score"), KUS$gap_list, KUS$gap_list_sha256)
# the last lines of the audited score lib rename a function of the units script of Amendment 4, which is not sourced here: an empty stand-in, never used (as R/kn_l2d_gap_score_Ver2.R)
ka4u_code_files <- function(mode = "units") character(0)
for (f in setdiff(kus_deps("score"), c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_l1e_fc_lib.R"))) source(file.path(KN_STUDY, f))
args <- commandArgs(trailingOnly = TRUE)
opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) return(default); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
need <- function(k) { v <- opt(k); if (is.null(v)) stop("missing option ", k, call. = FALSE); v }
code_hash <- kus_hash_files(KN_STUDY, kus_code_files("score"))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
absp <- function(p) kl2g_abs(p, KN_STUDY)
root <- sub("/+$", "", absp(need("--root")))
tag <- need("--tag"); gap_tag <- need("--gap-tag")
if (!grepl("^u[0-9]+$", tag) || !grepl("^u[0-9]+$", gap_tag)) stop("--tag and --gap-tag must be u followed by digits", call. = FALSE)
if (!kus_label_ok(basename(root))) stop("ROOT must be a label folder ua_s1_<date>", call. = FALSE)
tables <- absp(opt("--tables", file.path(root, "tables")))
gap_root <- absp(opt("--gap-root", KUS$gap_root))

# one tsv of the gap experiment's score folder, checked against that folder's manifest
gap_score_file <- function(dir, name) {
  m <- kl2g_read_plain(file.path(dir, "gap_manifest.tsv"))
  f <- file.path(dir, name); k <- which(m$file == name)
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kus_defect(paste(name, "of the gap experiment's score differs from its manifest"))
  kl2g_read_plain(f)
}

main <- function() {
  kus_spec_gate(KN_STUDY)
  gap_gate_sha <- kus_gap_gate(if (is.null(opt("--gap-gate"))) NULL else absp(opt("--gap-gate")))
  out <- file.path(root, "score", "forecast")
  if (file.exists(out) || file.exists(paste0(out, ".partial"))) kus_defect("refused: the scorer runs once; score/forecast (or an unfinished score/forecast.partial) exists in this label")
  ok_file <- file.path(root, "state", "remake_ok.txt")
  if (!file.exists(ok_file) || readLines(ok_file, n = 1L, warn = FALSE) != "PASS") kus_defect("refused: the remake check of N has not passed")
  item2_file <- opt("--item2")
  if (is.null(item2_file) || !file.exists(absp(item2_file))) kus_defect("refused: the item-2 table of part B is missing (--item2 FILE)")
  item2_t <- kl2g_read_plain(absp(item2_file))
  if (!all(c("set", "median") %in% names(item2_t)) || !all(c("own_pool3", "cpl_old15") %in% item2_t$set) || anyDuplicated(item2_t$set)) kus_defect("the item-2 table needs one row per set own_pool3 and cpl_old15, columns set and median")
  item2 <- stats::setNames(as.numeric(item2_t$median), item2_t$set)
  decision_sha <- NULL
  df <- opt("--tao-decision")
  if (!is.null(df)) { df <- absp(df); if (!file.exists(df) || !isTRUE(file.size(df) > 0)) kus_defect("the decision file is missing or empty"); decision_sha <- kn_run2_sha256(df) }

  # ---- the tables and the planned records of this step
  man <- kl2g_read_plain(file.path(tables, "ua_s1_manifest.tsv"))
  plan <- kus_table_file(tables, "tasks_ua_s1_units.tsv")
  fc_plan <- do.call(rbind, lapply(KUS$members, function(m) { t <- kus_table_file(tables, sprintf("tasks_ua_s1_fc_%s.tsv", m)); if (nrow(t)) data.frame(dataset_id = t$dataset_id, member = m, rate_id = t$rate_id, stringsAsFactors = FALSE) }))
  pilot_sha <- man$sha256[man$role == "pilot"]
  if (length(pilot_sha) != 1L) kus_defect("the manifest names no single pilot table")

  outcomes <- data.frame(dataset_id = character(0), member = character(0), class = character(0), stringsAsFactors = FALSE)
  of <- opt("--outcomes")
  if (!is.null(of)) {
    outcomes <- kl2g_read_plain(absp(of))
    if (!all(c("dataset_id", "member", "class") %in% names(outcomes))) kus_defect("the outcomes table needs dataset_id, member, class")
    if (!all(outcomes$class %in% KA4S$classes_final) || !all(outcomes$member %in% KUS$members)) kus_defect("the outcomes table holds a class that is not final, or an unknown member")
    if (any(!(paste(outcomes$dataset_id, outcomes$member) %in% paste(fc_plan$dataset_id, fc_plan$member)))) kus_defect("the outcomes table names a forecast that is not planned")
  }
  units_hash <- kus_hash_files(KN_STUDY, kus_code_files("units"))
  problems <- character(0); recs <- vector("list", nrow(plan))
  for (i in seq_len(nrow(plan))) {
    row <- as.list(plan[i, ])
    x <- kus_read_completed(kus_units_file(root, tag, row$rate_id, row$dataset_id))
    if (is.null(x)) { problems <- c(problems, "unit record missing"); next }
    r <- x$rec
    if (!identical(r$dataset_id, row$dataset_id) || !identical(r$format, KUS$format_units)) kus_defect(paste("not the unit record of its place:", row$dataset_id))
    if (!identical(r$code_hash, units_hash)) problems <- c(problems, "unit record of another code version")
    want <- c(stored_units = row$unit_sha, K = row$k_sha, if (row$n_done == "yes") c(N = row$n_sha), if (row$edge != "none" && row$t_done == "yes") c(T = row$t_sha))
    for (n in names(want)) if (!(n %in% names(r$inputs)) || !identical(unname(as.character(r$inputs[[n]])), as.character(want[[n]]))) problems <- c(problems, paste("unit record of other sources, input:", n))
    for (j in which(r$state$member %in% KUS$members & !r$state$completed)) {
      m <- r$state$member[j]
      f <- kus_fc_file(root, m, row$rate_id, row$dataset_id)
      if (file.exists(paste0(f, ".run.tsv"))) { problems <- c(problems, paste("forecast completed after the unit record:", m)); next }
      if (!any(outcomes$dataset_id == row$dataset_id & outcomes$member == m)) problems <- c(problems, paste("planned record neither completed nor recorded as an outcome:", m))
    }
    for (j in which(r$state$member %in% KUS$members & r$state$completed)) if (any(outcomes$dataset_id == row$dataset_id & outcomes$member == r$state$member[j])) kus_defect("an outcome is recorded for a record that completed")
    recs[[i]] <- r
  }
  if (length(problems)) {
    cat("refused: the scorer does not run.\n"); t <- table(problems); for (n in names(t)) cat(sprintf("  %s: %d\n", n, t[[n]]))
    kus_defect(sprintf("refused: %d problem(s) with the planned records", length(problems)))
  }
  # ---- failures of the new members (8.3), each over its planned data sets
  ids <- vapply(recs, function(r) r$dataset_id, "")
  fx <- do.call(rbind, lapply(seq_len(nrow(fc_plan)), function(i) {
    s <- recs[[match(fc_plan$dataset_id[i], ids)]]$state
    j <- which(s$member == fc_plan$member[i])
    if (length(j) != 1L) kus_defect(paste("a unit record has no single state row of", fc_plan$member[i]))
    data.frame(member = fc_plan$member[i], failed = !(isTRUE(s$completed[j]) && s$run_status[j] %in% c("ok", "partial")), stringsAsFactors = FALSE)
  }))
  failures <- kus_failures(fx)
  cat("## failed forecasts of the planned (no completed record, or no day with status ok)\n"); print(failures, row.names = FALSE)
  over <- failures$member[failures$above_5pct == "yes"]
  if (length(over) && is.null(decision_sha)) kus_defect(sprintf("refused: more than 5%% failures of %s (spec 8.3); a decision of Tao is needed (--tao-decision FILE)", paste(over, collapse = ", ")))

  # ---- the gap experiment's unit records on the old bases (the ten new bases are not read)
  gap <- kus_table_file(file.path(gap_root, "tables"), "tasks_l2d_gap_units.tsv", "l2d_gap_manifest.tsv")
  gap <- gap[gap$seeds == "old", , drop = FALSE]
  gap_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("units"))
  gap_recs <- lapply(seq_len(nrow(gap)), function(i) {
    row <- as.list(gap[i, ])
    x <- kus_read_completed(file.path(gap_root, paste0("units_", gap_tag), row$rate_id, paste0(row$row_id, ".rds")))
    if (is.null(x)) kus_defect(paste("a unit record of the gap experiment is missing:", row$dataset_id))
    if (!identical(x$rec$dataset_id, row$dataset_id) || !identical(x$rec$format, KL2G$format_units)) kus_defect("not the gap experiment's unit record of its place")
    p <- kl2gc_unit_problems(x$rec, row, gap_hash)
    if (length(p)) kus_defect(paste("a unit record of the gap experiment is of another code version or other sources:", row$dataset_id, paste(p, collapse = ", ")))
    x$rec
  })
  cf <- absp(opt("--cells", KL2G$truth_cells))
  if (!identical(kn_run2_sha256(cf), KL2G$truth_cells_sha256)) kus_defect("the cells file is not the one of Amendment 4's scorer (sha256)")
  cells <- kl2g_read_plain(cf)
  W <- kl2g_wide(gap_recs, cells)
  W <- W[W$main_set == "own_pool3" | W$seeds == "old", , drop = FALSE]
  gap_score <- file.path(gap_root, paste0("score_", gap_tag))
  gsp <- gap_score_file(gap_score, "gap_split.tsv"); gcm <- gap_score_file(gap_score, "gap_compare.tsv")

  res <- list(); kh_res <- list()
  # ---- part 4
  p4 <- kus_part4(W)
  res$coupled_old15_split <- p4$split; res$coupled_old15_compare <- p4$compare
  res$coupled_old15_equal_levels <- p4$equal_levels
  res$coupled_old15_units <- p4$units[, c("dataset_id", "base", "level", "horizon", "a", "b", "c", "gap")]
  # ---- part 5.1 on the gap sets, and part 5.2
  subset_of <- function(s) if (s == "own_pool3") W[W$main_set == "own_pool3", , drop = FALSE] else if (s == "cpl_old15") kus_cpl_old15(W) else
    W[W$main_set == sub("_old$", "", s) & W$seeds == "old", , drop = FALSE]
  kh <- kus_kh_wide(Filter(function(r) r$kh_set == "yes", recs))
  if (is.null(kh)) kus_defect("no K_h record")
  design <- list(); bins <- list(); kh_t <- list(); kh_r <- list(); kh_l <- list()
  for (s in kus_gap_sets()) {
    w <- subset_of(s)
    u <- kus_part5_units(w)
    p5 <- kus_part5(u, s, KUS_P5_VALUES); design[[s]] <- p5$design; bins[[s]] <- p5$bins
    cu <- u[, c("dataset_id", "horizon", "base", "design_id"), drop = FALSE]                          # the counted units
    x <- merge(cu, kh, by = c("dataset_id", "horizon"))
    if (nrow(x) != nrow(cu)) kus_defect(sprintf("set %s: %d counted unit(s) have no K_h record", s, nrow(cu) - nrow(x)))
    z <- kus_kh_tables(x, s); kh_t[[s]] <- z$kh; kh_r[[s]] <- z$ratio; kh_l[[s]] <- z$left_out
  }
  # ---- part 2 (pilot sets), g0 / f0, non-viable karyotypes of K's map
  gate <- kus_pilot_gate(KN_STUDY, absp(opt("--pilot-gate", KUS$pilot_gate)), pilot_sha)
  part2 <- list(); g0 <- list(); nonv <- list(); p2units <- list()
  for (s in unname(KUS$pilot_sets)) {
    pr <- Filter(function(r) r$pilot_set == s, recs)
    if (!length(pr)) kus_defect(paste("no unit record of", s))
    pr <- lapply(pr, function(r) { r$main_set <- s; r })
    pu <- kus_parts_units(kus_wide(pr, c("K", "N", "Ng0", "Nmapg0"), cells))
    t2 <- kus_part2(pu, s)
    if (!gate$ok) t2$word[t2$reading == "p2:main"] <- "not read"
    part2[[s]] <- t2
    d <- data.frame(base = vapply(pr, function(r) as.character(r$base_seed), ""), design_id = vapply(pr, function(r) as.character(r$design_id), ""),
                    ratio = vapply(pr, function(r) as.numeric(r$g0) / as.numeric(r$f0), 0), stringsAsFactors = FALSE)
    g0[[s]] <- kus_g0_table(d, s)
    nv <- vapply(pr, function(r) as.numeric(r$n_k_nonviable), 0)
    nonv[[s]] <- data.frame(set = s, n_data_sets = length(nv), n_not_known = sum(is.na(nv)), n_with_non_viable = sum(nv > 0, na.rm = TRUE), total_non_viable = sum(nv, na.rm = TRUE),
                            mean_per_data_set = mean(nv, na.rm = TRUE), stringsAsFactors = FALSE)
    p5 <- kus_part5(pu, s, KUS_P2_VALUES); design[[s]] <- p5$design; bins[[s]] <- p5$bins
    p2units[[s]] <- if (nrow(pu)) pu[, c("main_set", "dataset_id", "base", "design_id", "horizon", KUS_P2_VALUES)] else NULL
  }
  res$part2 <- do.call(rbind, part2); res$part2_g0_over_f0 <- do.call(rbind, g0); res$part2_non_viable <- do.call(rbind, nonv); res$part2_units <- do.call(rbind, p2units)
  res$part5_design <- do.call(rbind, design); res$part5_bins <- do.call(rbind, bins)
  # ---- part 3
  er <- Filter(function(r) r$edge != "none", recs)
  er <- lapply(er, function(r) { r$main_set <- r$edge; r })
  E <- kus_wide(er, c("Kedge", "N", "T"), cells)
  part3 <- list(); e_count <- list()
  for (s in c("edge_own", "edge_cpl")) {
    e <- if (is.null(E)) NULL else E[E$main_set == s, , drop = FALSE]
    if (is.null(e) || !nrow(e)) { e_count[[s]] <- data.frame(set = s, n_data_sets = 0L, n_units_valid_truth = 0L, n_units = 0L, stringsAsFactors = FALSE); next }
    eu <- kus_edge_units(e)
    part3[[s]] <- kus_edge_stat(eu, s)
    e_count[[s]] <- data.frame(set = s, n_data_sets = length(unique(e$dataset_id)), n_units_valid_truth = sum(e$truth_valid), n_units = nrow(eu), stringsAsFactors = FALSE)
  }
  res$part3 <- if (length(part3)) do.call(rbind, part3) else data.frame(set = character(0))
  res$part3_counts <- do.call(rbind, e_count)
  kh_res$kh <- do.call(rbind, kh_t); kh_res$kh_ratio <- do.call(rbind, kh_r); kh_res$kh_left_out <- do.call(rbind, kh_l)
  # ---- part 7
  pick <- function(t, set, cmp = NULL) {
    k <- t$set == set & t$reading == "main"; if (!is.null(cmp)) k <- k & t$comparison == cmp
    if (sum(k) != 1L) kus_defect(paste("no single row of", set, "in a table of the split"))
    t$word[k]
  }
  split_w <- c(own_pool3 = pick(gsp, "own_pool3"), cpl_old15 = pick(p4$split, "cpl_old15"))
  kfill_w <- c(own_pool3 = pick(gcm, "own_pool3", "Kfill-K"), cpl_old15 = pick(p4$compare, "cpl_old15", "Kfill-K"))
  level_w <- c(pilot_own_pool3 = res$part2$word[res$part2$set == "pilot_own_pool3" & res$part2$reading == "p2:main"],
               pilot_cpl_old15 = res$part2$word[res$part2$set == "pilot_cpl_old15" & res$part2$reading == "p2:main"])
  res$part7_rows <- kus_g1_rows(split_w, kfill_w, level_w, item2)
  res$failures <- failures

  tmp <- paste0(out, ".partial")
  dir.create(file.path(tmp, "kh"), recursive = TRUE)
  for (n in names(res)) if (!is.null(res[[n]])) kn_run2_write_tsv(res[[n]], file.path(tmp, paste0("ua_", n, ".tsv")))
  for (n in names(kh_res)) kn_run2_write_tsv(kh_res[[n]], file.path(tmp, "kh", paste0("ua_", n, ".tsv")))
  sheet <- c(sprintf("UA stage 1, forecast part, score, %s", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
             if (!gate$ok) sprintf("THE LEVEL PART HAS THE WORD `not read` IN ALL FOUR PILOT SETS AND ROW 5 DOES NOT HOLD: %s (spec 1.2)", gate$reason),
             if (split_w[["own_pool3"]] != split_w[["cpl_old15"]]) "The split words of own_pool3 and cpl_old15 differ: both are told and Tao decides (spec 4).",
             sprintf("code hash %s", code_hash), sprintf("unit code hash %s", units_hash), sprintf("spec sha256 %s", KUS$spec_sha256), sprintf("gap recomputation gate sha256 %s", gap_gate_sha),
             sprintf("gap code list sha256 %s", KUS$gap_list_sha256), sprintf("pilot table sha256 %s", pilot_sha), sprintf("cells file sha256 %s", KL2G$truth_cells_sha256),
             sprintf("item-2 table sha256 %s", kn_run2_sha256(absp(item2_file))), sprintf("manifest of the tables sha256 %s", kn_run2_sha256(file.path(tables, "ua_s1_manifest.tsv"))),
             if (!is.null(decision_sha)) sprintf("Tao's decision file sha256 %s", decision_sha),
             sprintf("data sets %d; gap experiment data sets on the old bases %d; resamples %d of whole base landscapes, intervals %.0f%%, key UA|boot|<set>|<reading> (part 4: L2G|boot|<set>|<reading>)",
                     nrow(plan), nrow(gap), KUS$n_boot, 100 * KUS$conf),
             "No overall verdict and no count of wins is made.")
  writeLines(sheet, file.path(tmp, "ua_sheet.txt"))
  files <- list.files(tmp, recursive = TRUE)
  kn_run2_write_tsv(data.frame(file = files, sha256 = vapply(file.path(tmp, files), kn_run2_sha256, ""), stringsAsFactors = FALSE), file.path(tmp, "ua_manifest.tsv"))
  if (!file.rename(tmp, out)) kus_defect("could not move the score folder into place")
  cat("score written to", out, "\n")
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); kus_guard_on(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_s1_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
