# kn_ua_s1_tables_Ver2.R -- task tables and manifest of line UA, step 1.2s part A, second version (finding S3 of log/UA_1.3s_audit_A.md: --out and --root only in a label folder of line UA;
# R/kn_ua_s1_tables.R stays as it is) (design/D_UA_STAGE1_r4.md 2, 3, 8.1). It runs no forecast, reads no truth object and computes no score.
#   Rscript R/kn_ua_s1_tables_Ver2.R make --out DIR --pilot FILE --pilot-sha256 SHA [--gap-tables DIR]
#       Ng0, Nmapg0 (every filled slot of the pilot table), Kedge (the data sets of part 3), Nre (12 remakes of N), the units table (tasks of about 100 data sets) and the manifest.
#       --gap-tables: the task tables of the gap experiment (default <gap root>/tables); the data sets found here must be its planned ones on the old bases, with the same stored records.
#   Rscript R/kn_ua_s1_tables_Ver2.R state --tables DIR --root ROOT           planned forecast rows without a completed record, and the failed shares
#   Rscript R/kn_ua_s1_tables_Ver2.R remake-check --tables DIR --root ROOT    every remake must equal the stored N bit for bit; only then ROOT/state/remake_ok.txt is written
# Environment: KN_SUPERSEDE refused. Exit codes as R/kn_l2d_gap_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R")) source(file.path(KN_STUDY, "R", f))
kus_check_gap(KN_STUDY, kus_deps("tables"), KUS$gap_list, KUS$gap_list_sha256)
for (f in setdiff(kus_deps("tables"), c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_l1e_fc_lib.R"))) source(file.path(KN_STUDY, f))
args <- commandArgs(trailingOnly = TRUE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) { if (is.null(default)) stop("missing option ", k, call. = FALSE); return(default) }; if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
mode <- if (length(args)) args[[1L]] else ""
if (!(mode %in% c("make", "state", "remake-check"))) stop("usage: kn_ua_s1_tables_Ver2.R make|state|remake-check ...", call. = FALSE)
kl2g_guard(KN_STUDY)
kn_split_guard_start()
kus_guard_on()

code_hash <- kus_hash_files(KN_STUDY, c("R/kn_ua_s1_tables_Ver2.R", setdiff(kus_code_files("tables"), "R/kn_ua_s1_tables.R")))
absp <- function(p) kl2g_abs(p, KN_STUDY)
# Where this script may write (finding S3): <study>/results_hpc/ua/ua_s1_<date>, and its folder tables.
label_dir <- function(p, leaf = NULL) {
  p <- sub("/+$", "", p)
  r <- if (is.null(leaf)) p else dirname(p)
  ok <- kus_label_ok(basename(r)) && identical(p, do.call(file.path, as.list(c(KN_STUDY, "results_hpc", "ua", basename(r), leaf))))
  if (!ok) kus_defect(sprintf("refused: %s is not <study>/results_hpc/ua/ua_s1_<date>%s", p, if (is.null(leaf)) "" else paste0("/", leaf)))
  p
}

UNIT_COLS <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "beta_own", "main_set", "level", "event", "seeds", "group",
               "pilot_set", "edge", "kh", "k_root", "k_id", "k_sha", "t_root", "t_id", "t_sha", "t_done", "n_root", "n_id", "n_sha", "n_done", "data_root", "target_root", "unit_root", "unit_row_id", "unit_sha")

make <- function(out, pilot_file, pilot_sha, gap_tables) {
  if (!dir.exists(out)) dir.create(out, recursive = TRUE)
  man <- file.path(out, "ua_s1_manifest.tsv")
  if (file.exists(man) || length(list.files(out, pattern = "^tasks_ua_s1"))) kus_defect("refused: the tables exist already in this folder (never overwritten)")
  if (!file.exists(pilot_file)) kl2g_missing(paste("the pilot table is missing:", pilot_file))
  if (!identical(kn_run2_sha256(pilot_file), pilot_sha)) kus_defect("refused: the pilot table differs from the sha256 given")
  pil <- kl2g_read_table(pilot_file)
  miss <- setdiff(c("slot", "ua_group", "dataset_id", "rate_id", "design_id", "beta_own", "split"), names(pil))
  if (length(miss)) kus_defect(paste("the pilot table lacks:", paste(miss, collapse = ", ")))
  cat(sprintf("pilot table: %d development rows, %d filled\n", nrow(pil), sum(!is.na(pil$dataset_id))))
  pil <- pil[!is.na(pil$dataset_id), , drop = FALSE]
  if (anyDuplicated(pil$dataset_id)) kus_defect("a data set fills two slots of the pilot table")
  if (!all(pil$ua_group %in% names(KUS$pilot_sets))) kus_defect("the pilot table holds an unknown ua_group")
  pil$pilot_set <- unname(KUS$pilot_sets[pil$ua_group])

  u <- do.call(rbind, lapply(c("own", "cpl"), function(w) { z <- kus_unit_rows(w, KN_STUDY); z[, c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split",
    "cutoff_day", "n_tp", "beta_own", "group", "level", "event", "seeds", "main_set", "which", "unit_label", "row_id", "table_sha")] }))
  if (anyDuplicated(u$dataset_id)) kus_defect("a data set is in two unit tables")
  miss <- setdiff(pil$dataset_id, u$dataset_id)
  if (length(miss)) kus_defect(sprintf("%d pilot data set(s) are in no stored unit table (first: %s)", length(miss), miss[1L]))
  u <- u[(!is.na(u$main_set) & u$seeds == "old") | u$dataset_id %in% pil$dataset_id, , drop = FALSE]
  cat(sprintf("data sets read: %d (main sets on the old bases, and the pilot's)\n", nrow(u)))
  fx <- do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_stored_facts(u[i, ], KN_STUDY)))
  u <- cbind(u, fx)
  rt <- do.call(rbind, lapply(seq_len(nrow(u)), function(i) kus_roots_of(u$which[i], u$k_source[i])))
  u <- cbind(u, rt)
  u$unit_root <- u$unit_label; u$unit_row_id <- u$row_id

  # the data sets of K_h and part 5: the gap experiment's planned ones on the old bases
  kh <- !is.na(u$main_set) & u$seeds == "old" & u$k_done & u$k_has_forecast
  gap <- kus_table_file(gap_tables, "tasks_l2d_gap_units.tsv", "l2d_gap_manifest.tsv")
  gap <- gap[gap$seeds == "old", , drop = FALSE]
  if (!setequal(gap$dataset_id, u$dataset_id[kh])) kus_defect(sprintf("the data sets found (%d) are not the planned ones of the gap experiment on the old bases (%d)", sum(kh), nrow(gap)))
  j <- match(gap$dataset_id, u$dataset_id)
  for (cn in c("k_root", "k_id", "k_sha", "t_root", "t_id", "t_sha", "n_root", "n_id", "n_sha", "data_root", "target_root", "unit_root", "unit_row_id", "unit_sha"))
    if (!identical(as.character(gap[[cn]]), as.character(u[[cn]][j]))) kus_defect(paste("the gap experiment's table names another stored record, column", cn))
  cat(sprintf("data sets of the gap experiment on the old bases (checked against its table): %d\n", sum(kh)))

  # part 3: a fitted map with no starting cell on it
  cand <- which(!is.na(u$main_set) & u$seeds == "old" & u$k_done & !u$k_has_forecast)
  edge <- rep("none", nrow(u)); other <- character(0)
  for (i in cand) {
    row <- as.list(u[i, ])
    K <- kl2g_read_record(row$k_root, KN_STUDY, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)$rec
    ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, row$dataset_id)
    parent <- kl2g_parent(ds$counts)
    if (!is.null(K$map) && length(parent) && kl2g_share_on(parent, K$map$k) == 0) edge[i] <- if (row$main_set == "own_pool3") "edge_own" else "edge_cpl" else other <- c(other, row$k_status)
  }
  cat(sprintf("main-set data sets on the old bases without a default forecast: %d; with a fitted map and no starting cell on it: %d (own %d, coupled %d)\n",
              length(cand), sum(edge != "none"), sum(edge == "edge_own"), sum(edge == "edge_cpl")))
  if (length(other)) { cat("## the others, by K's status (not in part 3)\n"); print(table(other)) }

  # the pilot's data sets
  j <- match(pil$dataset_id, u$dataset_id)
  bad <- character(0)
  group_ok <- ifelse(pil$ua_group == "pool3", u$main_set[j] %in% "own_pool3", ifelse(pil$ua_group == "stageC_old", startsWith(ifelse(is.na(u$main_set[j]), "", u$main_set[j]), "cpl_") & u$seeds[j] == "old",
                                                                                 u$group[j] %in% pil$ua_group & u$group[j] == pil$ua_group))
  if (any(!group_ok)) bad <- c(bad, sprintf("%d with a group that is not the slot's", sum(!group_ok)))
  if (any(as.character(u$rate_id[j]) != as.character(pil$rate_id) | u$design_id[j] != pil$design_id)) bad <- c(bad, "rate or design differs from the unit table")
  if (any(abs(u$beta_own[j] - pil$beta_own) > 1e-12 * pil$beta_own)) bad <- c(bad, "beta_own differs from the unit table")
  if (any(!(u$k_done[j] & u$k_has_forecast[j]))) bad <- c(bad, sprintf("%d without a default forecast", sum(!(u$k_done[j] & u$k_has_forecast[j]))))
  if (any(!u$n_done[j])) bad <- c(bad, sprintf("%d without a completed neutral forecast", sum(!u$n_done[j])))
  if (length(bad)) kus_defect(paste("the pilot table does not fit the stored records:", paste(bad, collapse = "; ")))
  u$pilot_set <- "none"; u$pilot_set[j] <- pil$pilot_set
  u$edge <- edge
  u$kh <- ifelse(kh, "yes", "no")
  u$t_done <- ifelse(u$t_done, "yes", "no"); u$n_done <- ifelse(u$n_done, "yes", "no")
  need <- u[u$kh == "yes" | u$pilot_set != "none" | u$edge != "none", , drop = FALSE]
  need <- need[order(need$dataset_id, method = "radix"), , drop = FALSE]; rownames(need) <- NULL
  if (anyNA(need$k_sha)) kus_defect("a stored unit record holds no sha256 of the default forecast it scored")
  cat("## pilot: filled slots by set\n"); print(table(factor(need$pilot_set[need$pilot_set != "none"], unname(KUS$pilot_sets))))

  files <- character(0)
  write <- function(x, name) { f <- file.path(out, name); kn_run2_write_tsv(x, f); files <<- c(files, f) }
  writel <- function(x, name) { f <- file.path(out, name); writeLines(x, f); files <<- c(files, f) }
  task_table <- function(z, member) {
    cbind(data.frame(task = seq_len(nrow(z)), row_id = kus_row_id(z$dataset_id, member), kind = "forecast", purpose = KUS$purpose_fc, member = member, arm = KL2G$arm, stringsAsFactors = FALSE), z[, UNIT_COLS])
  }
  pp <- need[need$pilot_set != "none", , drop = FALSE]
  pp <- pp[order(match(pp$pilot_set, KUS$pilot_sets), pp$dataset_id, method = "radix"), , drop = FALSE]
  ee <- need[need$edge != "none", , drop = FALSE]
  rem <- kus_remake_pick(pp)
  write(task_table(pp, "Ng0"), "tasks_ua_s1_fc_Ng0.tsv")
  write(task_table(pp, "Nmapg0"), "tasks_ua_s1_fc_Nmapg0.tsv")
  write(task_table(ee, "Kedge"), "tasks_ua_s1_fc_Kedge.tsv")
  write(task_table(rem, KUS$remake), "tasks_ua_s1_fc_Nre.tsv")
  nodes <- vapply(seq_len(nrow(rem)), function(i) {
    f <- kn_run2_out_file(absp(rem$n_root[i]), list(kind = "forecast", method = "ref_neutral", rate_id = rem$rate_id[i], row_id = rem$n_id[i]))
    kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "node")
  }, "")
  writel(sort(unique(nodes), method = "radix"), "ua_s1_remake_nodes.txt")
  n_chunk <- ceiling(nrow(need) / KUS$chunk)
  un <- cbind(data.frame(task = (seq_len(nrow(need)) - 1L) %/% KUS$chunk + 1L, row_id = kus_units_row_id(need$dataset_id), kind = "units", purpose = KUS$purpose_units, stringsAsFactors = FALSE), need[, UNIT_COLS])
  write(un, "tasks_ua_s1_units.tsv")

  rows <- c(tasks_ua_s1_fc_Ng0.tsv = nrow(pp), tasks_ua_s1_fc_Nmapg0.tsv = nrow(pp), tasks_ua_s1_fc_Kedge.tsv = nrow(ee), tasks_ua_s1_fc_Nre.tsv = nrow(rem), tasks_ua_s1_units.tsv = n_chunk)
  inputs <- unique(u[, c("unit_label", "table_sha")])
  m <- rbind(data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),
             data.frame(role = "rows", file = names(rows), sha256 = as.character(rows), stringsAsFactors = FALSE),
             data.frame(role = "input", file = file.path(inputs$unit_label, "tables"), sha256 = inputs$table_sha, stringsAsFactors = FALSE),
             data.frame(role = c("pilot", "gap_units_table", "n_edge", "code_hash"), file = c(pilot_file, file.path(gap_tables, "tasks_l2d_gap_units.tsv"), as.character(nrow(ee)), code_hash),
                        sha256 = c(pilot_sha, kn_run2_sha256(file.path(gap_tables, "tasks_l2d_gap_units.tsv")), "NA", "NA"), stringsAsFactors = FALSE))
  rownames(m) <- NULL
  kn_run2_write_tsv(m, man)
  cat(sprintf("written: Ng0 %d, Nmapg0 %d, Kedge %d, remakes %d; units %d data sets in %d task(s); manifest %s\n", nrow(pp), nrow(pp), nrow(ee), nrow(rem), nrow(need), n_chunk, man))
  invisible(TRUE)
}

state <- function(dir, root) {
  x <- list(); miss <- list()
  for (m in c(KUS$members, KUS$remake)) {
    t <- kus_table_file(dir, sprintf("tasks_ua_s1_fc_%s.tsv", m))
    if (!nrow(t)) { cat(sprintf("%s: 0 planned\n", m)); next }
    f <- vapply(seq_len(nrow(t)), function(i) kus_fc_file(root, m, t$rate_id[i], t$dataset_id[i]), "")
    st <- vapply(f, kn_run2_row_state, "")
    cat(sprintf("%s: %d planned; %s\n", m, nrow(t), paste(sprintf("%s %d", names(table(st)), as.integer(table(st))), collapse = ", ")))
    ok <- st %in% c("ok", "partial")
    if (m %in% KUS$members) x[[m]] <- data.frame(member = m, failed = !ok, stringsAsFactors = FALSE)
    k <- !(st %in% c("ok", "partial", "error"))
    if (any(k)) miss[[m]] <- data.frame(member = m, task = t$task[k], dataset_id = t$dataset_id[k], rate_id = t$rate_id[k], state = st[k], split = "development", stringsAsFactors = FALSE)
  }
  d <- file.path(root, "state"); dir.create(d, showWarnings = FALSE, recursive = TRUE)
  stamp <- format(Sys.time(), "%Y%m%dT%H%M%S")
  if (length(miss)) {
    f <- file.path(d, paste0("missing_", stamp, ".tsv")); kn_run2_write_tsv(do.call(rbind, miss), f)
    cat("rows without a completed record written to", f, "(they may still run: look at the queue before a rerun)\n")
  }
  if (length(x)) {
    fx <- kus_failures(do.call(rbind, x), names(x))
    kn_run2_write_tsv(fx, file.path(d, paste0("failed_", stamp, ".tsv")))
    cat("## failures (no completed record, or no day with status ok); a row without a record yet counts as failed\n"); print(fx, row.names = FALSE)
  }
  invisible(TRUE)
}

remake_check <- function(dir, root) {
  ok_file <- file.path(root, "state", "remake_ok.txt")
  if (file.exists(ok_file)) kus_defect("refused: the remake check has passed already")
  t <- kus_table_file(dir, "tasks_ua_s1_fc_Nre.tsv")
  fc_hash <- kus_hash_files(KN_STUDY, kus_code_files("fc"))
  res <- do.call(rbind, lapply(seq_len(nrow(t)), function(i) {
    row <- as.list(t[i, ])
    x <- kus_read_completed(kus_fc_file(root, KUS$remake, row$rate_id, row$dataset_id))
    r <- data.frame(dataset_id = row$dataset_id, pilot_set = row$pilot_set, completed = !is.null(x), identical = NA, split = "development", stringsAsFactors = FALSE)
    if (!is.null(x)) {
      bad <- kus_new_problems(x$rec, row, KUS$remake, NULL, fc_hash)
      z <- x$rec$extra$remake
      r$identical <- !length(bad) && !is.null(z) && length(z) == 4L && all(unlist(z))
    }
    r
  }))
  n_want <- KUS$n_remake_per_set * length(KUS$pilot_sets)
  cat(sprintf("remakes of N: %d planned, %d completed, %d identical to the stored record\n", nrow(res), sum(res$completed), sum(res$identical %in% TRUE)))
  if (nrow(res) != n_want || !all(res$identical %in% TRUE)) kus_defect("STOP (spec 8.3): a stored N does not come out again, or a remake is missing")
  dir.create(dirname(ok_file), showWarnings = FALSE, recursive = TRUE)
  writeLines(c("PASS", paste("manifest", kn_run2_sha256(file.path(dir, "ua_s1_manifest.tsv"))), paste("remakes", nrow(res))), ok_file)
  cat("written:", ok_file, "\n")
}

r <- tryCatch({
  if (mode == "make") make(label_dir(absp(opt("--out")), "tables"), absp(opt("--pilot")), opt("--pilot-sha256"), absp(opt("--gap-tables", file.path(KUS$gap_root, "tables")))) else
  if (mode == "state") state(absp(opt("--tables")), label_dir(absp(opt("--root")))) else remake_check(absp(opt("--tables")), label_dir(absp(opt("--root"))))
}, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_s1_tables_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
