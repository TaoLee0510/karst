# s5a_adapt.R -- adapter of step S5a: the stored development data sets of the driver study (TB-D, 612) and of the
# "beyond the prior" study (TB-O, 168) turned into the inputs of start/kn_start_s5.R (modes method and score).
#
#   Rscript start/s5a/s5a_adapt.R [--out results/s5a/adapted] [--ids id1,id2,...]
#
# Reads (and nothing else):
#   dev/beyond_prior_20261205_0433/results/step3/dev/tasks.tsv      the development task table: which 780 data sets, their files and SHA-256
#   dev/driver_landscape_20261204_1610/results/step1/datasets/<id>.rds   TB-D development data sets (612; ids drv_L01..drv_L15, never drv2_*)
#   dev/beyond_prior_20261205_0433/results/step1/frame/tbo/<id>.rds      TB-O development data sets (168; ids dev_L*_P01_*)
# Writes under --out (default results/s5a/adapted). No column of datasets.tsv may be named scenario, cap or beta_hi (the scoring keys, KST_CFG): the TB-O scenario is `tbo_scenario`.
#   datasets.tsv                one row per data set (the columns of design/tables/datasets.tsv the runner uses, plus study columns)
#   data/<generator>/<id>.rds   list(counts = two-column integer matrix, labels as row names): the ONLY thing the method sees
#   drec.tsv                    one row per data set: no passage log is stored in either study, so d_rec is NA ("divisions recorded" not evaluable)
#   truth/truth_<id>.tsv        the karyotypes of U (no cell at the first time point, at least one at the second): label, x0 (true share on the day of
#                               the first time point, 0 if absent), rate_true (r = ln(1 + 0.1 max(f, 0)) / 0.1 per day from the stored landscape)
#   truth/meta_<id>.tsv         every data set, also one with no karyotype in U: scored (TRUE/FALSE), reason, mean true rate at t0 and t1 (truth, T7
#                               beside), div_design NA
#   adapt_checks.tsv            per data set: SHA-256 check, depth check, rate check against the stored nodes$truth_rate
#
# The method never sees a truth: data/<generator>/<id>.rds holds the counts only. Truth goes to truth/ only.
# Every data set has beta = 5e-5 and steps of 0.1 day (both simulators); the divisions-unknown constant is the runner's default (log/S5a.md 1.3).

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(this), "..", ".."))
dev <- normalizePath(file.path(study, ".."))
BP <- file.path(dev, "beyond_prior_20261205_0433"); DL <- file.path(dev, "driver_landscape_20261204_1610")
TASKS <- file.path(BP, "results", "step3", "dev", "tasks.tsv")
TBD_DIR <- file.path(DL, "results", "step1", "datasets"); TBO_DIR <- file.path(BP, "results", "step1", "frame", "tbo")
Sys.setenv(KN_STUDY = study, KN_EXTRA_ALLOWED = paste(TASKS, TBD_DIR, TBO_DIR, sep = ":"))
source(file.path(study, "R", "kn_boot_guard.R"))                                  # the strict guard: only the study and the three roots above

a <- commandArgs(TRUE)
get <- function(f, d = NULL) { i <- match(f, a); if (is.na(i)) d else a[i + 1L] }
out <- get("--out", file.path(study, "results", "s5a", "adapted"))
ids_want <- get("--ids"); if (!is.null(ids_want)) ids_want <- strsplit(ids_want, ",", fixed = TRUE)[[1L]]

## ---- the frame: the 780 development data sets of the task table ----------------------------------------------
tk <- utils::read.delim(TASKS, stringsAsFactors = FALSE)
fr <- unique(tk[tk$set %in% c("TB-D", "TB-O"), c("set", "dataset_id", "dataset_file", "sha256", "source")])
stopifnot(!anyDuplicated(fr$dataset_id), sum(fr$set == "TB-D") == 612L, sum(fr$set == "TB-O") == 168L)
stopifnot(all(grepl("^drv_L[0-9]{2}_", fr$dataset_id[fr$set == "TB-D"])), !any(grepl("^drv2_", fr$dataset_id)))           # never TB-D2
stopifnot(all(grepl("^dev_L[0-9]{2}_P01_", fr$dataset_id[fr$set == "TB-O"])))                                               # TB-O development only
fr$path <- ifelse(fr$set == "TB-D", file.path(TBD_DIR, basename(fr$dataset_file)), file.path(TBO_DIR, basename(fr$dataset_file)))
stopifnot(all(basename(fr$path) == paste0(fr$dataset_id, ".rds")))
if (!is.null(ids_want)) fr <- fr[fr$dataset_id %in% ids_want, , drop = FALSE]
fr <- fr[order(fr$set, fr$dataset_id, method = "radix"), , drop = FALSE]

## ---- truth helpers (the generators' own rules; log/S5a.md 1.2) --------------------------------------------------
parse_k <- function(labels) { m <- do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.integer)); if (is.null(dim(m))) m <- matrix(m, nrow = 1L); m }
grf_fitness <- function(K, centroids, wavelength) {                                 # src/abm_driver.cpp grf_fitness; stt_grf_fitness
  cen <- matrix(as.numeric(centroids), nrow = nrow(centroids))
  d2 <- outer(rowSums(K^2), rowSums(cen^2), "+") - 2 * K %*% t(cen)
  rowSums(sin(sqrt(pmax(d2, 0)) / wavelength)) / (pi * sqrt(nrow(cen)))
}
driver_mult <- function(K, driver) {                                                 # R/dl_landscape.R dl_driver_multiplier
  if (is.null(driver) || identical(driver$shape, "none") || !length(driver$chr)) return(rep(1, nrow(K)))
  h <- numeric(nrow(K))
  for (i in seq_along(driver$chr)) {
    u <- driver$dir[[i]] * (K[, driver$chr[[i]]] - driver$ref[[i]])
    h <- h + switch(driver$shape, step = as.numeric(u >= 1), linear = as.numeric(u), stop("unknown driver shape"))
  }
  exp(log(driver$m) * h)
}
true_rate <- function(labels, tr) {
  if (!length(labels)) return(numeric(0))
  K <- parse_k(labels); f <- grf_fitness(K, tr$centroids, tr$wavelength) * driver_mult(K, tr$driver)
  log1p(pmax(f, 0) * tr$abm_delta_t) / tr$abm_delta_t                                # stt_effective_growth_rate
}
sha256 <- function(f) digest::digest(file = f, algo = "sha256")
int_class <- function(T) as.character(cut(T, c(0, 7, 14, 30, 60, 90, 200, Inf), labels = c("<=7", "8-14", "15-30", "31-60", "61-90", "91-200", ">200")))

## ---- one data set ----------------------------------------------------------------------------------------------
dir.create(file.path(out, "truth"), recursive = TRUE, showWarnings = FALSE)
rows <- list(); drec <- list(); chk <- list()
for (i in seq_len(nrow(fr))) {
  f <- fr$path[i]; id <- fr$dataset_id[i]; is_d <- fr$set[i] == "TB-D"
  sh_ok <- identical(sha256(f), fr$sha256[i])
  x <- readRDS(f)
  stopifnot(identical(x$dataset_id, id))
  cn <- x$counts; storage.mode(cn) <- "integer"
  gen <- if (is_d) "TB-D" else "TB-O"
  tr <- x$truth; if (is.null(tr$driver)) tr$driver <- x$driver
  # strata
  role <- x$role
  set <- if (is_d) (if (role == "driver") "M-D" else "TBD-control") else paste0("TBO-", x$scenario_role)
  block <- if (is_d) paste0("TBD_", x$timing, "_", x$arm) else paste0("TBO_", x$scenario)
  depth <- paste0(x$depth_t0, "/", x$depth_t1)
  # validity of the truth: two columns, depths as stated, shares present and summing to 1
  reason <- character(0)
  if (!is.matrix(cn) || ncol(cn) != 2L) reason <- c(reason, "counts not two columns")
  if (length(reason) == 0L && (sum(cn[, 1L]) != x$depth_t0 || sum(cn[, 2L]) != x$depth_t1)) reason <- c(reason, "depth differs from the stated depth")
  if (is.null(tr$frequency_t0) || is.null(tr$frequency_t1) || abs(sum(tr$frequency_t0) - 1) > 1e-9 || abs(sum(tr$frequency_t1) - 1) > 1e-9) reason <- c(reason, "true shares missing or not summing to 1")
  if (!isTRUE(all.equal(tr$abm_delta_t, 0.1))) reason <- c(reason, "step length not 0.1 day")
  if (!isTRUE(all.equal(x$beta, 5e-5))) reason <- c(reason, "beta not 5e-5")
  if (!sh_ok) reason <- c(reason, "SHA-256 differs from the task table")
  scored <- !length(reason)
  # the counts, alone, for the method
  gdir <- file.path(out, "data", gen); dir.create(gdir, recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(counts = cn), file.path(gdir, paste0(id, ".rds")))
  # truth of the karyotypes of U
  inU <- which(cn[, 1L] == 0L & cn[, 2L] >= 1L); labs <- rownames(cn)[inU]
  x0 <- unname(tr$frequency_t0[labs]); x0[is.na(x0)] <- 0
  rt <- true_rate(labs, tr)
  if (length(labs)) utils::write.table(data.frame(dataset_id = id, label = labs, x0 = x0, rate_true = rt, stringsAsFactors = FALSE),
                                       file.path(out, "truth", paste0("truth_", id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  mr <- function(fq) sum(fq * true_rate(names(fq), tr))
  meta <- data.frame(dataset_id = id, mean_rate_t0 = mr(tr$frequency_t0), mean_rate_t1 = mr(tr$frequency_t1), div_design = NA_real_,
                     scored = scored, first_invalid_day = NA_real_, reason = if (scored) "" else paste(reason, collapse = "; "), stringsAsFactors = FALSE)
  utils::write.table(meta, file.path(out, "truth", paste0("meta_", id, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  # rate check against the stored nodes$truth_rate (TB-D) / the benchmark rule (TB-O nodes carry truth_rate from stt_true_growth_rate)
  nd <- x$nodes; rc <- NA_real_
  if (!is.null(nd) && "truth_rate" %in% names(nd) && nrow(nd)) rc <- max(abs(true_rate(nd$karyotype, tr) - nd$truth_rate))
  chk[[i]] <- data.frame(dataset_id = id, study = gen, sha_ok = sh_ok, n_rows = nrow(cn), n_U = length(inU), n_U_true_absent = sum(x0 == 0),
                         max_abs_rate_diff_nodes = rc, scored = scored, reason = meta$reason, stringsAsFactors = FALSE)
  rows[[i]] <- data.frame(dataset_task = i, dataset_id = id, population_id = id, generator = gen, set = set, split = "development",
                          base_seed = x$landscape_id, rate_id = "b5e5", beta = x$beta, t0 = x$t0_day, n_tp = 2L, interval_days = x$interval,
                          interval_class = int_class(x$interval), depth = depth, depth_t0 = x$depth_t0, depth_t1 = x$depth_t1,
                          condition_id = block, block_id = block, study = gen, role = role,
                          timing = if (is_d) x$timing else NA_character_, arm = if (is_d) x$arm else NA_character_,
                          driver_m = if (is_d) x$driver$m else 1, timepoint_label = if (is_d) x$timepoint_label else NA_character_,
                          tbo_scenario = if (is_d) NA_character_ else x$scenario, scenario_role = if (is_d) NA_character_ else x$scenario_role,
                          bottleneck = if (is_d) 0 else x$bottleneck, shift = if (is_d) 0 else (if (is.null(x$shift) || is.na(x$shift)) 0 else x$shift),
                          wavelength_class = x$wavelength_class, train_days = paste(x$t0_day, x$t0_day + x$interval, sep = ";"), stringsAsFactors = FALSE)
  drec[[i]] <- data.frame(population_id = id, generator = gen, t0 = x$t0_day, t1 = x$t0_day + x$interval, cells_t0 = NA_real_, cells_t1 = NA_real_,
                          n_passages = NA_integer_, d_rec = NA_real_, lambda_real = NA_real_, rbar_real = NA_real_, max_rate_ovl = NA_real_,
                          max_rate_pp = NA_real_, max_rate_seg = NA_real_, status = "no_passage_log", stringsAsFactors = FALSE)
  rm(x); if (i %% 100L == 0L) cat(sprintf("%d of %d\n", i, nrow(fr)))
}
wr <- function(d, f) utils::write.table(d, f, sep = "\t", quote = FALSE, row.names = FALSE)
wr(do.call(rbind, rows), file.path(out, "datasets.tsv")); wr(do.call(rbind, drec), file.path(out, "drec.tsv")); wr(do.call(rbind, chk), file.path(out, "adapt_checks.tsv"))
cat(sprintf("adapted %d data sets into %s\n", nrow(fr), out))
