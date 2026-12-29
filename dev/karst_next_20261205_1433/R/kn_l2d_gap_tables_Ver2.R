# kn_l2d_gap_tables_Ver2.R -- Ver2 of R/kn_l2d_gap_tables.R (which stays). Differs: make refuses when PLAN_L2d_GAP.md differs from KL2G$plan_sha256 (audit S5); state prints and writes the failed share of each
# new member (S1) and says that its rerun list may hold rows that still run (S4); pilot-check verifies every record it reads (M1) and counts absent records as absent (R4); the code list of this step holds
# R/kn_e2_lib.R (R6).
#
# The table builder and the table-level checks of plan L2d-GAP. It reads the three stored unit tables (own landscapes, coupled, ten new base seeds), their unit records and,
# for the checks, the stored K, T, N forecast records and the counts. It runs no forecast and computes no score.
#   Rscript R/kn_l2d_gap_tables_Ver2.R make --out DIR                       the task tables of the four members and the remake rows, the units table, the pilot list (DIR must not hold them yet)
#   Rscript R/kn_l2d_gap_tables_Ver2.R check-inputs --tables DIR --out FILE the conditions of the fatal defects, on every planned data set (no engine run)
#   Rscript R/kn_l2d_gap_tables_Ver2.R state --tables DIR --root ROOT       the planned forecast rows without a completed record
#   Rscript R/kn_l2d_gap_tables_Ver2.R pilot-check --tables DIR --root ROOT --out FILE
# Environment: KN_SUPERSEDE refused. check-inputs needs the pinned library on R_LIBS (it compares the engine build of the stored records). Exit codes as R/kn_l2d_gap_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R",
            "kn_l2d_gap_check_lib.R")) source(file.path(KN_STUDY, "R", f))
args <- commandArgs(trailingOnly = TRUE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
mode <- if (length(args)) args[[1L]] else ""
if (!(mode %in% c("make", "check-inputs", "state", "pilot-check"))) stop("usage: kn_l2d_gap_tables_Ver2.R make|check-inputs|state|pilot-check ...", call. = FALSE)
if (mode == "check-inputs") suppressPackageStartupMessages(loadNamespace("alfakR"))
kl2g_guard(KN_STUDY)                                  # calls kn_split_guard_start() last
invisible(kn_split_guard_start())                # the split guard again, by name (idempotent): the last setup step, as the static check reads it

code_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("tables"))
S <- KL2G$src

# ---- the stored unit records of one of the three unit tables ----------------------------------------------------------------------

unit_rows <- function(which) {
  lab <- S[[c(own = "a4own", cpl = "a4cpl", new = "a4new")[[which]]]]
  tabs <- file.path(KN_STUDY, lab, "tables")
  tf <- file.path(tabs, S$units_table[[which]]); mf <- file.path(tabs, S$units_manifest[[which]])
  m <- kl2g_read_plain(mf)
  k <- which(m$role == "output" & basename(m$file) == basename(tf))
  if (length(k) != 1L || !identical(kn_run2_sha256(tf), m$sha256[k])) kl2g_defect(paste("the units table differs from its manifest:", tf))
  u <- kl2g_read_table(tf)
  if (which == "own") { u$level <- NA_character_; u$event <- "yes"; u$seeds <- "old"; u$twin <- "no" }
  u$main_set <- kl2g_main_set(u, which)
  u <- u[!is.na(u$main_set), , drop = FALSE]
  u$which <- which; u$unit_label <- lab; u$table_sha <- m$sha256[k]
  u
}

# What the stored unit record of one data set says (oracle arm): the K, T and N records it scored and its own checks. No score is read out of it here.
stored_facts <- function(row) {
  f <- file.path(KN_STUDY, row$unit_label, paste0("a4_units_", S$units_tag), row$rate_id, paste0(row$row_id, ".rds")); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) kl2g_missing(paste("stored unit record missing:", f))
  run <- kn_run2_read_record(rf)
  sha <- kn_run2_sha256(f)
  if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(sha, kn_run2_record_value(run, "result_sha256"))) kl2g_defect(paste("stored unit record not completed or changed:", basename(f)))
  r <- readRDS(f)
  if (!identical(as.character(r$dataset_id), as.character(row$dataset_id))) kl2g_defect("a stored unit record holds another data set")
  a <- Filter(function(z) identical(as.character(z$arm), KL2G$arm), r$records)
  if (length(a) != 1L) kl2g_defect(paste(basename(f), "has no single oracle arm record"))
  m <- a[[1L]]$members; ck <- a[[1L]]$checks
  one <- function(x) { v <- unique(as.character(x)); if (length(v) != 1L) kl2g_defect(paste(basename(f), "names two records for one member")); v }
  mm <- function(n) m[m$member == n, , drop = FALSE]
  k <- mm("K0"); ksrc <- one(k$source_member)
  slot <- if (identical(ksrc, "K0")) "K0" else "U0r"
  ss <- function(n) { v <- mm(n)$start_share; if (all(is.na(v))) NA_real_ else unique(v[!is.na(v)])[1L] }
  inp <- function(key) if (key %in% names(r$inputs)) r$inputs[[key]] else NA_character_
  cd <- function(n) { c0 <- ck[ck$member == n, , drop = FALSE]; if (nrow(c0) != 1L) kl2g_defect("no single check row"); c0 }
  data.frame(unit_sha = sha, k_source = ksrc,
             k_done = cd("K0")$done %in% TRUE, k_has_forecast = any(k$status == "ok"), k_usable = cd("K0")$usable %in% TRUE, k_status = paste(unique(k$status), collapse = "; "),
             t_done = cd("T")$done %in% TRUE, t_usable = cd("T")$usable %in% TRUE, n_done = cd("N")$done %in% TRUE, n_usable = cd("N")$usable %in% TRUE,
             t_start_share = ss("T"), n_start_share = ss("N"),
             k_id = if (is.na(ksrc)) NA_character_ else one(k$forecast_id), t_id = one(mm("T")$forecast_id), n_id = one(mm("N")$forecast_id),
             k_sha = inp(paste0("record:", slot, ":", KL2G$arm)), t_sha = inp(paste0("record:T:", KL2G$arm)), n_sha = inp(paste0("record:N:", KL2G$arm)),
             stringsAsFactors = FALSE)
}

# The roots of the stored records of one data set (the units step of each study read them there; R/kn_l2d_a4_units_own_Ver2.R, R/kn_l2d_a4c_units_Ver2.R kl2c_where).
roots_of <- function(which, k_source) {
  if (which == "own") return(data.frame(k_root = if (identical(k_source, "K0")) S$run2 else S$s4, t_root = S$run2, n_root = S$run2, data_root = S$own_data, target_root = S$run2, stringsAsFactors = FALSE))
  if (which == "cpl") return(data.frame(k_root = S$stagec, t_root = S$stagec, n_root = S$a4cpl, data_root = S$stagec, target_root = S$stagec, stringsAsFactors = FALSE))
  data.frame(k_root = S$a4new, t_root = S$a4new, n_root = S$a4new, data_root = S$a4new, target_root = S$a4new, stringsAsFactors = FALSE)
}

count_print <- function(x, title, by) {
  cat("##", title, "\n")
  if (!nrow(x)) { cat("(none)\n"); return(invisible()) }
  t <- as.data.frame(table(lapply(x[by], function(v) ifelse(is.na(v), "-", as.character(v)))), stringsAsFactors = FALSE)
  t <- t[t$Freq > 0, , drop = FALSE]
  print(t[do.call(order, t[by]), ], row.names = FALSE)
}

make <- function(out) {
  kl2gc_check_plan(KN_STUDY)
  cat(sprintf("plan sha256 %s: %s is the plan of this code\n", KL2G$plan_sha256, KL2GC$plan_file))
  if (!dir.exists(out)) dir.create(out, recursive = TRUE)
  man <- file.path(out, "l2d_gap_manifest.tsv")
  if (file.exists(man) || length(list.files(out, pattern = "^tasks_l2d_gap"))) kl2g_defect("refused: the tables exist already in this folder (never overwritten)")
  u <- do.call(rbind, lapply(c("own", "cpl", "new"), function(w) { z <- unit_rows(w); z[, c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split",
    "cutoff_day", "n_tp", "beta_own", "group", "level", "event", "seeds", "main_set", "which", "unit_label", "row_id", "table_sha")] }))
  if (anyDuplicated(u$dataset_id)) kl2g_defect("a data set is in two unit tables")
  cat(sprintf("data sets of the six main sets in the three unit tables: %d\n", nrow(u)))
  count_print(u, "all data sets of the main sets", "main_set")
  fx <- do.call(rbind, lapply(seq_len(nrow(u)), function(i) stored_facts(u[i, ])))
  u <- cbind(u, fx)
  u$planned <- u$k_done & u$k_has_forecast
  cat("## K (default KARST) in the stored unit records\n")
  print(table(main_set = u$main_set, state = ifelse(u$planned, "has forecast", ifelse(u$k_done, "completed, no forecast", "not completed"))))
  if (any(!u$planned & u$k_done)) count_print(u[!u$planned & u$k_done, ], "completed without a forecast: status", c("main_set", "k_status"))
  cat(sprintf("planned data sets (K has a completed forecast): %d; with a completed record only: %d\n", sum(u$planned), sum(u$k_done)))
  p <- u[u$planned, , drop = FALSE]
  cat(sprintf("unusable stored records among the planned (K, T, N): %d, %d, %d\n", sum(!p$k_usable), sum(!p$t_usable), sum(!p$n_usable)))
  cat(sprintf("planned without a completed T or N record: %d, %d\n", sum(!p$t_done), sum(!p$n_done)))
  cat(sprintf("stored T start_share not 1 (NA excluded): %d; N: %d; NA: %d, %d\n", sum(abs(p$t_start_share - 1) > 1e-12, na.rm = TRUE), sum(abs(p$n_start_share - 1) > 1e-12, na.rm = TRUE),
              sum(is.na(p$t_start_share)), sum(is.na(p$n_start_share))))
  if (anyNA(p$k_sha) || anyNA(p$t_sha[p$t_done]) || anyNA(p$n_sha[p$n_done])) kl2g_defect("a stored unit record holds no sha256 of a completed record it scored")
  rt <- do.call(rbind, lapply(seq_len(nrow(p)), function(i) roots_of(p$which[i], p$k_source[i])))
  p <- cbind(p, rt)
  p$unit_root <- p$unit_label; p$unit_row_id <- p$row_id
  p <- p[order(match(p$main_set, KL2G$sets), p$dataset_id, method = "radix"), , drop = FALSE]; rownames(p) <- NULL
  for (by in list(c("main_set", "rate_id"), c("main_set", "group"), c("main_set", "level", "event"), c("main_set", "seeds"), c("main_set", "generator")))
    count_print(p, paste("planned data sets by", paste(by, collapse = " x ")), by)

  cols <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "beta_own", "main_set", "level", "event", "seeds", "group",
            "k_root", "k_id", "k_sha", "t_root", "t_id", "t_sha", "n_root", "n_id", "n_sha", "data_root", "target_root", "unit_root", "unit_row_id", "unit_sha")
  task_table <- function(z, member) {
    cbind(data.frame(task = seq_len(nrow(z)), row_id = kl2g_row_id(z$dataset_id, member), kind = "forecast", purpose = KL2G$purpose_fc, member = member, arm = KL2G$arm, stringsAsFactors = FALSE), z[, cols])
  }
  files <- character(0)
  write <- function(x, name) { f <- file.path(out, name); kn_run2_write_tsv(x, f); files <<- c(files, f) }
  for (m in KL2G$members) write(task_table(p, m), sprintf("tasks_l2d_gap_fc_%s.tsv", m))
  pil <- kl2g_pilot(p[, c("dataset_id", "main_set")])
  write(data.frame(dataset_id = pil$dataset_id, main_set = pil$main_set, hash = pil$hash, remake = ifelse(pil$remake, "yes", "no"), split = "development", stringsAsFactors = FALSE), "l2d_gap_pilot.tsv")
  writel <- function(x, name) { f <- file.path(out, name); writeLines(x, f); files <<- c(files, f) }
  for (m in KL2G$members) writel(kn_run2_compress(which(p$dataset_id %in% pil$dataset_id)), sprintf("pilot_tasks_%s.txt", m))
  rem <- p[match(pil$dataset_id[pil$remake], p$dataset_id), , drop = FALSE]
  nodes <- character(0)
  for (i in seq_along(KL2G$remake)) {
    member <- names(KL2G$remake)[i]; role <- KL2G$remake[[i]]
    z <- task_table(rem, member)
    write(z, sprintf("tasks_l2d_gap_fc_%s.tsv", member))
    for (j in seq_len(nrow(rem))) {
      spec <- switch(role, K = list(rem$k_root[j], "karst", rem$k_id[j]), T = list(rem$t_root[j], "ref_true_landscape", rem$t_id[j]), N = list(rem$n_root[j], "ref_neutral", rem$n_id[j]))
      rf <- paste0(kn_run2_out_file(file.path(KN_STUDY, spec[[1L]]), list(kind = "forecast", method = spec[[2L]], rate_id = rem$rate_id[j], row_id = spec[[3L]])), ".run.tsv")
      nodes <- c(nodes, kn_run2_record_value(kn_run2_read_record(rf), "node"))
    }
  }
  writel(sort(unique(nodes), method = "radix"), "l2d_gap_remake_nodes.txt")
  un <- data.frame(task = seq_len(nrow(p)), row_id = kl2g_units_row_id(p$dataset_id), kind = "units", purpose = KL2G$purpose_units, stringsAsFactors = FALSE)
  un <- cbind(un, p[, cols])
  write(un, "tasks_l2d_gap_units.tsv")
  inputs <- unique(p[, c("unit_label", "table_sha")])
  tn <- basename(files)[grepl("^tasks_", basename(files))]                       # the row count of every task table (the submitter reads it here: no line count of a task table)
  nr <- ifelse(tn %in% sprintf("tasks_l2d_gap_fc_%s.tsv", names(KL2G$remake)), nrow(rem), nrow(p))
  m <- rbind(data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),
             data.frame(role = "input", file = file.path(inputs$unit_label, "tables"), sha256 = inputs$table_sha, stringsAsFactors = FALSE),
             data.frame(role = c("tasks", "code_hash"), file = c(as.character(nrow(p)), code_hash), sha256 = "NA", stringsAsFactors = FALSE),
             data.frame(role = "rows", file = tn, sha256 = as.character(nr), stringsAsFactors = FALSE))
  rownames(m) <- NULL
  kn_run2_write_tsv(m, man)
  cat(sprintf("written: %d task rows per member, %d pilot data sets, %d remake data sets, %d remake nodes; manifest %s\n", nrow(p), nrow(pil), nrow(rem), length(unique(nodes)), man))
  invisible(p)
}

# The manifest of a tables folder must hold the sha256 of every file that is read from it.
read_tables_file <- function(dir, name, plain = FALSE) {
  m <- kl2g_read_plain(file.path(dir, "l2d_gap_manifest.tsv"))
  k <- which(m$role == "output" & m$file == name)
  f <- file.path(dir, name)
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kl2g_defect(paste(name, "differs from the manifest of the tables"))
  if (plain) f else kl2g_read_table(f)
}

check_inputs <- function(dir, out) {
  if (file.exists(out)) kl2g_defect(paste("refused:", out, "exists"))
  u <- read_tables_file(dir, "tasks_l2d_gap_units.tsv")
  build <- kn_e2_build_id("alfakR")
  one <- function(i) {
    row <- as.list(u[i, ]); d <- row$dataset_id
    r <- data.frame(dataset_id = d, main_set = row$main_set, split = "development", problem = "", stringsAsFactors = FALSE)
    src <- tryCatch(kl2g_read_sources(row, c("K", "T", "N"), KN_STUDY), error = function(e) e)
    if (inherits(src, "error")) { if (!inherits(src, "kn_run2_fail")) stop(src); r$problem <- conditionMessage(src); return(r) }
    ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, d)
    bad <- character(0)
    for (n in names(src)) if (!identical(src[[n]]$data_sha, ds$sha)) bad <- c(bad, paste("data set of", n, "differs"))
    for (n in names(src)) { e <- src[[n]]$rec$engine; if (!is.null(e) && (!identical(e$build$build_id, build) || !identical(e$test_override, FALSE))) bad <- c(bad, paste("engine of", n)) }
    K <- src$K$rec; T <- src$T$rec; N <- src$N$rec
    seeds <- kn_run2_seed(kn_run2_fc_seed_keys(d))
    chk <- tryCatch({ kl2g_check_sources(K, T, N, row$beta_own, seeds, d); "" }, error = function(e) conditionMessage(e))
    if (nzchar(chk)) bad <- c(bad, chk)
    parent <- kl2g_parent(ds$counts)
    off <- if (is.null(K$map)) character(0) else setdiff(names(parent), K$map$k)
    # the start of Tstart, Tmap, Nmap without an engine run: the parent on K's map, on the karyotypes of each source map
    start_bad <- 0L
    if (!is.null(K$map) && !is.null(K$x0)) {
      start <- parent[names(parent) %in% K$map$k]
      for (mp in list(T$map, if (is.null(T$map)) NULL else kl2g_restrict(T$map, K$map$k), if (is.null(N$map)) NULL else kl2g_restrict(N$map, K$map$k))) {
        if (is.null(mp)) next
        x0 <- kn_e2_on(start, as.character(mp$k)); x0 <- if (sum(x0) > 0) x0 / sum(x0) else NULL
        if (inherits(tryCatch(kl2g_check_start(x0, K$x0, d), error = function(e) e), "error")) start_bad <- start_bad + 1L
      }
    }
    if (start_bad) bad <- c(bad, "start differs from K's x0")
    if (!is.null(K$map)) if (length(setdiff(names(parent)[names(parent) %in% K$map$k], c(T$map$k, character(0))))) bad <- c(bad, "a parent karyotype of K's map is not on T's map")
    cbind(r[, c("dataset_id", "main_set", "split")], problem = paste(bad, collapse = " | "),
          k_map = !is.null(K$map), t_map = !is.null(T$map), n_map = !is.null(N$map), k_status = paste(unique(K$status), collapse = "; "), n_status = paste(unique(N$status), collapse = "; "),
          n_k_map = if (is.null(K$map)) NA_integer_ else nrow(K$map), n_t_map = if (is.null(T$map)) NA_integer_ else nrow(T$map),
          n_k_not_in_t = if (is.null(K$map) || is.null(T$map)) NA_integer_ else length(setdiff(K$map$k, T$map$k)),
          n_parent = length(parent), n_parent_off_k = length(off), share_parent_off_k = if (length(off)) sum(parent[off]) / sum(parent) else 0,
          beta_k_identical_t = identical(K$beta_forecast, T$beta_forecast), beta_k_identical_n = identical(K$beta_forecast, N$beta_forecast),
          node_k = src$K$node, node_t = src$T$node, node_n = src$N$node, stringsAsFactors = FALSE)
  }
  rows <- lapply(seq_len(nrow(u)), one)
  cn <- unique(unlist(lapply(rows, names)))
  x <- do.call(rbind, lapply(rows, function(r) { for (n in setdiff(cn, names(r))) r[[n]] <- NA; r[, cn] }))
  kn_run2_write_tsv(x, out)
  cat(sprintf("check-inputs: %d data sets; with a problem: %d\n", nrow(x), sum(nzchar(x$problem))))
  if (any(nzchar(x$problem))) { cat("## problems (text with ids removed)\n"); print(table(set = x$main_set[nzchar(x$problem)], problem = sub("^[^:]*: ", "", x$problem[nzchar(x$problem)]))) }
  cat("## per set: data sets, K maps missing, N maps missing, K with a parent cell off its map (data sets), K karyotypes not in T (sum), K beta bits differ from T, from N\n")
  for (s in KL2G$sets) {
    z <- x[x$main_set == s, , drop = FALSE]
    cat(sprintf("%s: %d, %d, %d, %d, %s, %d, %d\n", s, nrow(z), sum(!z$k_map %in% TRUE), sum(!z$n_map %in% TRUE), sum(z$n_parent_off_k > 0, na.rm = TRUE), format(sum(z$n_k_not_in_t, na.rm = TRUE)),
                sum(!z$beta_k_identical_t %in% TRUE), sum(!z$beta_k_identical_n %in% TRUE)))
  }
  cat(sprintf("data sets with every parent karyotype on K's map: %d\n", sum(x$n_parent_off_k == 0, na.rm = TRUE)))
  cat(sprintf("node names of the stored records: %d distinct\n", length(unique(c(x$node_k, x$node_t, x$node_n)))))
  invisible(x)
}

fc_file <- function(root, member, rate_id, row_id) kn_run2_out_file(root, list(kind = "forecast", method = member, rate_id = rate_id, row_id = row_id))

state <- function(dir, root) {
  out <- list(); fx <- list()
  for (m in c(KL2G$members, names(KL2G$remake))) {
    t <- read_tables_file(dir, sprintf("tasks_l2d_gap_fc_%s.tsv", m))
    st <- vapply(seq_len(nrow(t)), function(i) kn_run2_row_state(fc_file(root, m, t$rate_id[i], t$row_id[i])), "")
    if (m %in% KL2G$members) fx[[m]] <- data.frame(member = m, main_set = t$main_set, failed = !(st %in% c("ok", "partial")), stringsAsFactors = FALSE)
    cat(sprintf("%s: %d planned; %s\n", m, nrow(t), paste(sprintf("%s %d", names(table(st)), as.integer(table(st))), collapse = ", ")))
    k <- !(st %in% c("ok", "partial", "error"))
    if (any(k)) out[[m]] <- data.frame(member = m, task = t$task[k], dataset_id = t$dataset_id[k], rate_id = t$rate_id[k], state = st[k], split = "development", stringsAsFactors = FALSE)
  }
  if (length(out)) {
    d <- file.path(root, "state"); dir.create(d, showWarnings = FALSE, recursive = TRUE)
    f <- file.path(d, paste0("missing_", format(Sys.time(), "%Y%m%dT%H%M%S"), ".tsv"))
    kn_run2_write_tsv(do.call(rbind, out), f)
    cat("rows without a completed record written to", f, "\n")
    cat("This rerun list holds rows that may still run (waiting, running, or requeued by Slurm after NODE_FAIL): look at the queue before using it; never submit a row that has a job.\n")
  }
  failures <- kl2gc_failures(do.call(rbind, fx))
  kl2gc_print_failures(failures)
  d <- file.path(root, "state"); dir.create(d, showWarnings = FALSE, recursive = TRUE)
  f <- file.path(d, paste0("failed_", format(Sys.time(), "%Y%m%dT%H%M%S"), ".tsv"))
  kn_run2_write_tsv(failures, f)
  cat("failed shares written to", f, "(a row without a record yet counts as failed)\n")
}

pilot_check <- function(dir, root, out) {
  if (file.exists(out)) kl2g_defect(paste("refused:", out, "exists"))
  pil <- kl2g_read_table(read_tables_file(dir, "l2d_gap_pilot.tsv", plain = TRUE))
  res <- list()
  fc_hash <- kl2gc_fc_hash(KN_STUDY)
  for (m in c(KL2G$members, names(KL2G$remake))) {
    t <- read_tables_file(dir, sprintf("tasks_l2d_gap_fc_%s.tsv", m))
    t <- t[t$dataset_id %in% pil$dataset_id, , drop = FALSE]
    for (i in seq_len(nrow(t))) {
      row <- as.list(t[i, ])
      f <- fc_file(root, m, row$rate_id, row$row_id)
      r <- data.frame(member = m, dataset_id = row$dataset_id, main_set = row$main_set, split = "development", state = kn_run2_row_state(f), message = "", remake_ok = NA, kfill_equals_k = NA,
                      seconds = NA_real_, node = NA_character_, stringsAsFactors = FALSE)
      if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) {
        run <- kn_run2_read_record(paste0(f, ".run.tsv"))
        if (!identical(kn_run2_sha256(f), kn_run2_record_value(run, "result_sha256"))) kl2g_defect(paste("the record differs from its run record:", basename(f)))
        x <- readRDS(f)
        K <- kl2g_read_record(row$k_root, KN_STUDY, "karst", row$rate_id, row$k_id, row$dataset_id, row$k_sha)$rec
        kl2gc_verify_new(x, row, m, K$engine$build$build_id, fc_hash, basename(f))
        r$message <- x$message; r$seconds <- x$seconds; r$node <- x$node
        if (m %in% names(KL2G$remake)) { z <- x$extra$remake; r$remake_ok <- if (is.null(z)) NA else all(unlist(z)) }
        if (m == "Kfill" && isTRUE(x$extra$n_parent_off_k == 0)) r$kfill_equals_k <- identical(x$replicates, K$replicates) && identical(x$q, K$q) && identical(x$x0, K$x0)
      }
      res[[length(res) + 1L]] <- r
    }
  }
  x <- do.call(rbind, res)
  kn_run2_write_tsv(x, out)
  cat("## pilot records by member and state\n"); print(table(member = x$member, state = x$state))
  done <- x$state %in% c("ok", "partial", "error")
  cat("## messages of completed records; a row without one is listed by its state (absent, started)\n")
  print(table(member = x$member, message = ifelse(!done, paste0("(", x$state, ")"), ifelse(nzchar(x$message), x$message, "-"))))
  cat(sprintf("rows: %d; completed %d; absent %d; other %d\n", nrow(x), sum(done), sum(x$state == "absent"), sum(!done & x$state != "absent")))
  cat(sprintf("remake rows identical to the stored replicates and q: %d of %d checked; different: %d\n", sum(x$remake_ok %in% TRUE), sum(!is.na(x$remake_ok)), sum(x$remake_ok %in% FALSE)))
  cat(sprintf("Kfill equal to K where every parent karyotype is on K's map: %d of %d\n", sum(x$kfill_equals_k %in% TRUE), sum(!is.na(x$kfill_equals_k))))
  cat("## CPU-hours per forecast (seconds of the records)\n")
  for (m in unique(x$member)) { s <- x$seconds[x$member == m & is.finite(x$seconds)]; if (length(s)) cat(sprintf("%s: n %d, mean %.3f, max %.3f\n", m, length(s), mean(s) / 3600, max(s) / 3600)) }
}

r <- tryCatch({
  if (mode == "make") make(kl2g_abs(opt("--out"), KN_STUDY)) else
  if (mode == "check-inputs") check_inputs(kl2g_abs(opt("--tables"), KN_STUDY), kl2g_abs(opt("--out"), KN_STUDY)) else
  if (mode == "state") state(kl2g_abs(opt("--tables"), KN_STUDY), kl2g_abs(opt("--root"), KN_STUDY)) else
    pilot_check(kl2g_abs(opt("--tables"), KN_STUDY), kl2g_abs(opt("--root"), KN_STUDY), kl2g_abs(opt("--out"), KN_STUDY))
}, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_l2d_gap_tables_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
