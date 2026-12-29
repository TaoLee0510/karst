# kn_ua_axis1_profile_Ver2.R -- second version (findings S2, S3, S4 and remark R1 of log/UA_1.3s_audit_B.md; R/kn_ua_axis1_profile.R stays as it is): the reading step of line UA, step 1.2s part B: task tables, and per task of about 100 data sets the per-data-set parts of the six items of the landscape error
# (design/D_UA_STAGE1_r4.md part 6, 8.1, 8.3). It reads stored records only (data sets, truth objects with their node tables, default KARST fit records) through the split guard, and it
# prints counts, checks and exit codes only: never a value of an item (8.1 point 3).
#   Rscript R/kn_ua_axis1_profile_Ver2.R tables          writes <root>/tables/tasks_ua_axis1_{own,cpl}.tsv and ua_axis1_manifest.tsv
#   Rscript R/kn_ua_axis1_profile_Ver2.R TABLE TASK     writes <root>/axis1/<tag>/<own|cpl>/task_<TASK>.rds
#   Rscript R/kn_ua_axis1_profile_Ver2.R --code-hash
# Environment: KN_UA_S1_OUT (the label folder <study>/results_hpc/ua/.../ua_s1_<date>, the only write root), KN_UA_S1_TAG (a task: u followed by digits), KN_SUPERSEDE refused. R_LIBS holds the karst library
# of the table's fits (own: lib_d2_base, coupled: lib_l2d_form3). Exit codes: guard refusal 5, out of memory 4, input missing 3, else 1.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R", "kn_ua_axis1_lib.R")) source(file.path(KN_STUDY, "R", f))
kax_check_files(KN_STUDY, "profile")
for (f in setdiff(kax_deps("profile"), c("R/kn_boot_guard.R", "R/kn_guard.R"))) source(file.path(KN_STUDY, f))
source(file.path(KN_STUDY, "R", "kn_ua_axis1_pkg.R"))

args <- commandArgs(trailingOnly = TRUE)
code_hash <- kus_hash_files(KN_STUDY, sub("^R/kn_ua_axis1_profile.R$", "R/kn_ua_axis1_profile_Ver2.R", kax_code_files("profile")))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
mode <- if (identical(args, "tables")) "tables" else if (length(args) == 2L) "task" else stop("usage: kn_ua_axis1_profile_Ver2.R tables | TABLE TASK | --code-hash", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
root <- sub("/+$", "", Sys.getenv("KN_UA_S1_OUT", ""))
if (!nzchar(root) || !startsWith(root, file.path(KN_STUDY, "results_hpc", "ua", "")) || !kus_label_ok(basename(root)))
  stop("KN_UA_S1_OUT must lie below <study>/results_hpc/ua/ and end in a label ua_s1_<date>", call. = FALSE)
MAN <- "ua_axis1_manifest.tsv"
TABLES <- c(own = "tasks_ua_axis1_own.tsv", cpl = "tasks_ua_axis1_cpl.tsv")

# A file of a tables folder whose manifest names it by basename (the earlier manifests hold a path), checked against its sha256, read through the guard.
kax_table_file <- function(dir, name, man_name) {
  m <- kl2g_read_plain(file.path(dir, man_name))
  k <- which(m$role == "output" & basename(m$file) == name)
  f <- file.path(dir, name)
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kus_defect(paste(name, "differs from the manifest", man_name))
  list(tab = kl2g_read_table(f), sha = m$sha256[k])
}

# ---- tables -----------------------------------------------------------------------------------------------------------------------------------

# One row per data set from fit rows (one row per data set and arm).
kax_datasets <- function(x, pop, set, fit_root, data_root) {
  ids <- unique(x$dataset_id)
  one <- x[match(ids, x$dataset_id), c("dataset_id", "rate_id", "base_seed", "condition_id", "design_id", "generator", "split"), drop = FALSE]
  fit <- function(arm) { y <- x[x$arm == arm, , drop = FALSE]; if (anyDuplicated(y$dataset_id)) kus_defect(paste("a data set has two fit rows in the arm", arm)); y$row_id[match(ids, y$dataset_id)] }
  r <- data.frame(row_id = paste0(ids, "__axis1"), kind = "axis1", purpose = KAX$purpose, one, pop = pop, set = set[match(ids, x$dataset_id)],
                  fit_oracle = fit("oracle"), fit_default = fit("default"), fit_both = fit("both"), fit_root = fit_root, truth_root = fit_root, data_root = data_root, stringsAsFactors = FALSE)
  both <- r$rate_id == "r1"
  if (any(both & (is.na(r$fit_both) | !is.na(r$fit_oracle) | !is.na(r$fit_default)))) kus_defect("an r1 data set does not have the one fit row of arm both")
  if (any(!both & (is.na(r$fit_oracle) | is.na(r$fit_default) | !is.na(r$fit_both)))) kus_defect("a data set does not have one fit row in each arm")
  r <- r[order(match(r$set, KAX$sets), r$dataset_id, method = "radix"), , drop = FALSE]
  r <- cbind(task = as.integer(ceiling(seq_len(nrow(r)) / KAX$chunk)), r)
  rownames(r) <- NULL
  r
}

make_tables <- function() {
  out <- file.path(root, "tables")
  # part A's table step writes into the same folder: only part B's own files refuse, so that the order of the two table jobs does not matter
  if (any(file.exists(file.path(out, c(MAN, unname(TABLES)))))) kus_defect("refused: the tables of part B exist in this label (a label is never overwritten)")
  cells <- file.path(KN_STUDY, KAX$cells)
  if (!file.exists(cells)) kl2g_missing(paste("the truth cells file is missing:", cells))
  if (!identical(kn_run2_sha256(cells), KAX$cells_sha256)) kus_defect("truth_cells.tsv differs from its pinned sha256")

  own <- kax_table_file(file.path(KN_STUDY, KAX$own_tables), KAX$own_table, KAX$table_manifest)
  o <- own$tab
  o <- o[o$method == "karst" & o$variant == "default" & o$n_tp == 2L, , drop = FALSE]
  o$set <- kax_set_of_own(o$condition_id, o$rate_id)
  o <- o[!is.na(o$set), , drop = FALSE]
  if (!nrow(o)) kus_defect("no own fit row")
  own_rows <- kax_datasets(o, "own", o$set, KAX$run2_root, KAX$own_data)

  u <- kus_unit_rows("cpl", KN_STUDY)
  old <- sort(unique(u$base_seed[!is.na(u$main_set) & u$seeds %in% "old"]))
  if (length(old) != KAX$n_cpl_bases) kus_defect(sprintf("the old coupled base seeds are %d, not %d", length(old), KAX$n_cpl_bases))
  cdir <- file.path(KN_STUDY, KL2G$src$stagec, "tables")
  ct <- lapply(KAX$cpl_tables, function(n) kax_table_file(cdir, n, KAX$table_manifest))
  cc <- intersect(names(ct[[1L]]$tab), names(ct[[2L]]$tab))
  x <- rbind(ct[[1L]]$tab[, cc], ct[[2L]]$tab[, cc])
  x <- x[x$method == "karst" & x$variant == KAX$cpl_variant & x$n_tp == 2L, , drop = FALSE]
  x$set <- kax_set_of_cpl(x$condition_id)
  x <- x[!is.na(x$set) & x$base_seed %in% old, , drop = FALSE]
  if (!nrow(x)) kus_defect("no coupled fit row")
  if (any(x$rate_id != "lit2")) kus_defect("a coupled row has another rate than lit2")
  if (length(unique(x$base_seed)) != KAX$n_cpl_bases) kus_defect(sprintf("the coupled rows hold %d old base seeds, not %d", length(unique(x$base_seed)), KAX$n_cpl_bases))
  cpl_rows <- kax_datasets(x, "cpl", x$set, KL2G$src$stagec, KL2G$src$stagec)

  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  part <- function(n) file.path(out, paste0(n, ".partial"))
  unlink(part(c(MAN, unname(TABLES))))
  rows <- list(own = own_rows, cpl = cpl_rows)
  for (p in names(rows)) kn_run2_write_tsv(rows[[p]], part(TABLES[[p]]))
  input <- c(truth_cells = KAX$cells_sha256, own_table = own$sha, cpl_first = ct[[1L]]$sha, cpl_main = ct[[2L]]$sha)
  mf <- rbind(data.frame(role = "output", file = unname(TABLES), sha256 = vapply(part(TABLES), kn_run2_sha256, ""), stringsAsFactors = FALSE),
              data.frame(role = "rows", file = unname(TABLES), sha256 = as.character(vapply(rows[names(TABLES)], nrow, 0L)), stringsAsFactors = FALSE),
              data.frame(role = "tasks", file = unname(TABLES), sha256 = as.character(vapply(rows[names(TABLES)], function(r) max(r$task), 0L)), stringsAsFactors = FALSE),   # column sha256: the number of tasks (read by hpc/ua_s1_axis1_submit.sh, which never opens a table)
              data.frame(role = "input", file = names(input), sha256 = unname(input), stringsAsFactors = FALSE),
              data.frame(role = "code_hash", file = "profile", sha256 = code_hash, stringsAsFactors = FALSE))
  kn_run2_write_tsv(mf, part(MAN))
  for (n in c(unname(TABLES), MAN)) if (!file.rename(part(n), file.path(out, n))) kus_defect(paste("could not rename into the tables folder:", n))     # the manifest last

  for (p in names(rows)) cat(sprintf("table %s: %d data sets, %d tasks\n", p, nrow(rows[[p]]), max(rows[[p]]$task)))
  for (s in KAX$sets) {
    y <- if (s == "cpl_old15") rows$cpl else rows$own[rows$own$set == s, , drop = FALSE]
    spec <- if (s == "cpl_old15") KAX$n_cpl_bases else unname(KAX$spec_bases[s])
    cat(sprintf("set %s: %d data sets, %d base seeds (spec: %d); by rate %s\n", s, nrow(y), length(unique(y$base_seed)), spec, paste(names(table(y$rate_id)), as.vector(table(y$rate_id)), sep = "=", collapse = " ")))
  }
  for (s in setdiff(KAX$sets, "cpl_old15")) {
    y <- rows$own[rows$own$set == s & rows$own$rate_id %in% KAX$lit, , drop = FALSE]
    cat(sprintf("set %s, lit1 to lit3 without r1: %d data sets, %d base seeds (spec: %d)\n", s, nrow(y), length(unique(y$base_seed)), unname(KAX$spec_bases[s])))
  }
  cat(sprintf("code hash %s\n", code_hash))
  invisible(0L)
}

# ---- one task ---------------------------------------------------------------------------------------------------------------------------------

# The default fit record of one data set and arm, checked. NULL record: no completed record.
read_fit <- function(row, arm) {
  id <- row[[paste0("fit_", arm)]]
  f <- kn_run2_out_file(kl2g_abs(row$fit_root, KN_STUDY), list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = id))
  x <- kus_read_completed(f)
  if (is.null(x)) return(list(status = "fit_missing"))
  r <- x$rec
  variant <- if (row$pop == "cpl") KAX$cpl_variant else "default"
  if (!identical(as.character(r$dataset_id), row$dataset_id) || !identical(as.character(r$method), "karst") || !identical(as.character(r$arm), arm) || !identical(as.character(r$variant), variant))
    kus_defect(paste("the fit record holds another fit:", basename(f)))
  status <- if (!identical(l2d_rec_status(r), "ok")) "fit_error" else if (!l2d_has_prediction(r)) "no_prediction" else "ok"
  list(status = status, rec = r, sha = x$sha, data_sha = kn_run2_record_value(x$run, "cmp:input_sha256:dataset"))
}

one <- function(row, cells, pkg, state) {
  d <- row$dataset_id
  if (row$kind != "axis1" || row$purpose != KAX$purpose || row$row_id != paste0(d, "__axis1")) kus_defect(paste("not a row of the landscape-error step:", row$row_id))
  interval <- kus_interval_of(row$design_id)
  arms <- if (row$rate_id == "r1") "both" else c("oracle", "default")
  meta <- function(status, multiplier = NA) data.frame(dataset_id = d, set = row$set, base = as.character(row$base_seed), rate_id = row$rate_id, design_id = row$design_id, interval = interval,
                                                       arm = arms, status = status, multiplier_present = multiplier, n_major = NA_integer_, n_domain = NA_integer_, stringsAsFactors = FALSE)
  tf <- file.path(kl2g_abs(row$truth_root, KN_STUDY), "truths", "truth", row$rate_id, paste0(d, "__truth.rds"))
  tr <- kus_read_completed(tf)
  if (is.null(tr)) kl2g_missing(paste("the truth object is missing or not completed:", tf))
  if (!identical(as.character(tr$rec$dataset_id), d)) kus_defect(paste("the truth object holds another data set:", basename(tf)))
  state$inputs[[length(state$inputs) + 1L]] <- data.frame(dataset_id = d, what = "truth", sha256 = tr$sha, stringsAsFactors = FALSE)
  if (!identical(as.character(tr$rec$status), "ok") || is.null(tr$rec$truth)) return(list(meta = meta("truth_error")))
  truth <- tr$rec$truth
  multiplier <- "multiplier" %in% names(truth$nodes)
  valid <- truth$truth_valid %in% TRUE
  if (row$pop == "own") {
    j <- kd4_join_truth_cells(data.frame(condition_id = row$condition_id, design_id = row$design_id, generator = row$generator, rate_level = row$rate_id, truth_valid = valid, stringsAsFactors = FALSE), cells)
    valid <- j$truth_valid
  }
  if (!valid) return(list(meta = meta("truth_invalid", multiplier)))

  fits <- lapply(stats::setNames(arms, arms), function(a) read_fit(row, a))
  m <- meta(vapply(fits, function(z) z$status, ""), multiplier)
  for (a in arms) if (!is.null(fits[[a]]$sha)) state$inputs[[length(state$inputs) + 1L]] <- data.frame(dataset_id = d, what = paste0("fit_", a), sha256 = fits[[a]]$sha, stringsAsFactors = FALSE)
  okarms <- arms[m$status == "ok"]
  if (!length(okarms)) return(list(meta = m))

  ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, d)
  state$inputs[[length(state$inputs) + 1L]] <- data.frame(dataset_id = d, what = "dataset", sha256 = ds$sha, stringsAsFactors = FALSE)
  times <- suppressWarnings(as.numeric(colnames(ds$counts)))
  if (length(times) != 2L || anyNA(times) || !isTRUE(all.equal(diff(times), interval))) kus_defect(paste(d, ": the data set's time points are not the two of its design"))
  kax_check_nodes(truth$nodes, ds$counts, d)
  edges <- kax_edges(truth, d)
  doms <- list()
  for (a in okarms) {
    r <- fits[[a]]$rec
    if (!identical(fits[[a]]$data_sha, ds$sha)) kus_defect(paste(d, ": the data set is not the one that the fit was made from"))
    if (!identical(as.character(r$extra$build$build_id), pkg$build_id)) kus_defect(paste(d, ": the karst library of R_LIBS is not the build of the stored fit (arm", a, ")"))
    doms[[a]] <- kax_domain(ds$counts, r$domain, pkg$domain, interval, paste(d, a), if (is.null(r$state)) NULL else r$state$fit$dropped)
    # RECORD_SPEC 4: the record's domain lists the majors first
    if (!setequal(utils::head(as.character(unlist(r$domain)), length(doms[[a]]$majors)), doms[[a]]$majors)) kus_defect(paste(d, a, ": the first labels of the record's domain are not the majors"))
    m$n_major[m$arm == a] <- length(doms[[a]]$majors); m$n_domain[m$arm == a] <- length(doms[[a]]$domain)
    state$domain_checked <- state$domain_checked + 1L
  }
  items <- lapply(stats::setNames(okarms, okarms), function(a) {
    preds <- if (KAX$item3_unit_arms == "both") lapply(fits[okarms], function(z) l2d_pred_vec(z$rec)) else NULL
    kax_arm_items(truth, fits[[a]]$rec, doms[[a]], ds$counts, interval, edges, preds, paste(d, a))
  })
  stage1 <- NULL
  if (row$set == "own_pool3" && row$rate_id %in% KAX$lit && all(c("oracle", "default") %in% okarms))
    stage1 <- kax_item3_stage1(truth, fits$oracle$rec, fits$default$rec, doms$oracle, interval, edges)
  list(meta = m, items = items, stage1 = stage1)
}

# The long item tables of the data sets of one task.
kax_stack <- function(parts) {
  bind <- function(l) if (!length(l)) NULL else { x <- do.call(rbind, l); rownames(x) <- NULL; x }
  out <- list()
  for (k in paste0("item", 1:6)) {
    l <- list()
    for (p in parts) for (a in names(p$items)) {
      t <- p$items[[a]][[k]]
      if (is.null(t)) next
      id <- data.frame(dataset_id = p$meta$dataset_id[1L], arm = a, stringsAsFactors = FALSE)
      t <- if (k == "item3") cbind(id[rep(1L, nrow(t)), ], frame = "arm", t) else cbind(id[rep(1L, nrow(t)), ], t)
      l[[length(l) + 1L]] <- t
    }
    if (k == "item3") for (p in parts) if (!is.null(p$stage1))
      l[[length(l) + 1L]] <- cbind(data.frame(dataset_id = p$meta$dataset_id[1L], arm = "oracle", stringsAsFactors = FALSE)[rep(1L, nrow(p$stage1)), ], frame = "stage1", p$stage1)
    out[k] <- list(bind(l))
  }
  out$meta <- bind(lapply(parts, function(p) p$meta))
  out
}

run_task <- function(table_file, task_no, pkg) {
  pop <- names(TABLES)[match(basename(table_file), TABLES)]
  if (is.na(pop)) kus_defect(paste("not a task table of the landscape-error step:", basename(table_file)))
  tf <- kax_table_file(dirname(table_file), basename(table_file), MAN)
  rows <- tf$tab[tf$tab$task == task_no, , drop = FALSE]
  if (!nrow(rows)) kus_defect(sprintf("task %d has no development row in %s", task_no, basename(table_file)))
  if (!all(rows$pop == pop)) kus_defect("a row of the table is of another population")
  cells <- NULL
  if (pop == "own") {
    f <- file.path(KN_STUDY, KAX$cells)
    if (!identical(kn_run2_sha256(f), KAX$cells_sha256)) kus_defect("truth_cells.tsv differs from its pinned sha256")
    cells <- kl2g_read_plain(f)
  }
  out <- file.path(root, "axis1", tag, pop, paste0("task_", task_no, ".rds"))
  rows_md5 <- digest::digest(paste(apply(as.matrix(rows[setdiff(names(rows), "task")]), 1L, paste, collapse = "|"), collapse = "\n"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, rows_md5 = rows_md5, build_id = pkg$build_id)
  info <- rbind(kn_run2_info(row_id = paste0("axis1_", pop, "_", task_no), task = task_no, table = basename(table_file), kind = "axis1", purpose = KAX$purpose, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): task %d\n", task_no)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  state <- new.env(); state$inputs <- list(); state$domain_checked <- 0L
  parts <- lapply(seq_len(nrow(rows)), function(i) one(as.list(rows[i, ]), cells, pkg, state))
  rec <- c(list(format = KAX$format, pop = pop, task = task_no, datasets = rows$dataset_id), kax_stack(parts),
           list(inputs = do.call(rbind, state$inputs), domain_checked = state$domain_checked, table_sha256 = tf$sha, build_id = pkg$build_id, code_hash = code_hash, item3_unit_arms = KAX$item3_unit_arms))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", proc.time()[["elapsed"]] - t0), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  st <- table(rec$meta$status)
  cat(sprintf("task %d (%s): %d data sets; data set by arm: %s; domain checks passed %d; code hash %s\n", task_no, pop, nrow(rows), paste(names(st), as.vector(st), sep = "=", collapse = " "),
              state$domain_checked, code_hash))
  invisible(0L)
}

if (mode == "task") {
  task_no <- suppressWarnings(as.integer(args[[2L]]))
  if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
  tag <- Sys.getenv("KN_UA_S1_TAG", "")
  if (!grepl("^u[0-9]+$", tag)) stop("KN_UA_S1_TAG must be u followed by digits", call. = FALSE)
  table_file <- kl2g_abs(args[[1L]], KN_STUDY)
  kax_pkg_load()
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); kus_guard_on(); if (mode == "tables") make_tables() else run_task(table_file, task_no, kax_pkg()) }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_axis1_profile_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
