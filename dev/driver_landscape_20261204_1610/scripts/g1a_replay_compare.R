# G1a F2: compare the HPC replays with their Mac references (runs on the Mac, one R process).
#   Rscript scripts/g1a_replay_compare.R controls        the two controls only
#   Rscript scripts/g1a_replay_compare.R pre  [sacct.psv]   step 3: replay before the arrays
#   Rscript scripts/g1a_replay_compare.R post            step 6: replay of 2% against the production fits
# The controls always run first; if either misbehaves the script stops (it is wrong, fix it before reading any
# result). Replays are read from results/step1/hpc_replay/<pre|post>/<NAME>/results/step1/fits/<fit_type>/.
# Output: results/step1/hpc_replay/compare_<mode>.tsv (one row per fit), plus a text report on stdout.
#
# Bands (G1a section 5). Delta = largest |fitness difference| over the scored karyotypes; the same karyotypes must be
# non-finite on both sides. s = 1 for KARST, max(1, max|fitness| of the Mac reference) for alfak.
#   A  discrete fields equal and Delta <= 1e-6 s
#   B  discrete equal, Delta <= 1e-3 s, and on driver data sets |dM1_all|, |dM1_obs|, |dM1_unobs| <= 0.002;
#      on controls Spearman over the scored karyotypes >= 0.9999. A convergence code that flips is allowed in B.
#   C  anything else
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
args <- commandArgs(TRUE)
mode <- if (length(args)) args[[1L]] else "controls"
stopifnot(mode %in% c("controls", "pre", "post"))
sacct_file <- if (length(args) >= 2L) args[[2L]] else NA_character_

bench <- normalizePath(file.path(study, "..", "..", "benchmark", "benchmark_rc"))
source(file.path(bench, "Code", "common", "repro.R"))
own <- file.path(bench, "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(own, f))
for (f in c("dl_landscape.R", "dl_score.R", "dl_edges.R", "dl_karst_fit.R", "dl_task.R")) source(file.path(study, "R", f))
dl_source_benchmark()
`%||%` <- function(a, b) if (is.null(a)) b else a

EXPECTED_CODE_HASH <- "55970575436be5bad16de357c204e2c340b523660edaa501a626ddd17448baf5"
EXPECTED_IMAGE <- "efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9"
root <- file.path(study, "results", "step1")
out_dir <- file.path(root, "hpc_replay"); dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
manifest <- utils::read.delim(file.path(root, "manifest.tsv"), stringsAsFactors = FALSE)
get_dataset <- function(id) readRDS(file.path(study, manifest$file[match(id, manifest$dataset_id)]))

# ---- Fit records -----------------------------------------------------------------
# A fit file holds the runner's result (status, detail, prediction, seconds, extract, ...), or W1.1's gate files
# (`$wrapper`), or the pilot's stt_run_method result. All have status, detail, prediction, seconds.
read_fit <- function(path) { x <- readRDS(path); if (!is.null(x$wrapper)) x$wrapper else x }
frequent_of <- function(detail) { m <- regmatches(detail, regexpr("frequent=[0-9]+", detail)); if (length(m)) m else NA_character_ }

discrete_karst <- function(h, r) {
  ex_h <- h$extract; ex_r <- r$extract
  c(status = identical(h$status, r$status),
    karyotype = identical(h$prediction$karyotype, r$prediction$karyotype),
    shell = identical(h$prediction$shell, r$prediction$shell),
    n_states = identical(ex_h$n_states, ex_r$n_states), n_major = identical(ex_h$n_major, ex_r$n_major),
    state_karyotypes = identical(ex_h$states$karyotype, ex_r$states$karyotype),
    dropped = identical(ex_h$dropped, ex_r$dropped), history = identical(ex_h$history, ex_r$history))
}
discrete_alfak <- function(h, r) {
  c(status = identical(h$status, r$status), frequent = identical(frequent_of(h$detail), frequent_of(r$detail)),
    karyotype = identical(h$prediction$karyotype, r$prediction$karyotype),
    finite_sd = identical(is.finite(h$prediction$fitness_sd), is.finite(r$prediction$fitness_sd)),
    forecast_karyotypes = if (!is.null(h$prediction_forecast) && !is.null(r$prediction_forecast))
      identical(h$prediction_forecast$karyotype, r$prediction_forecast$karyotype) else TRUE)
}
max_diff <- function(a, b) {
  if (is.null(a) || is.null(b)) return(NA_real_)
  if (!identical(is.finite(a), is.finite(b))) return(Inf)
  ok <- is.finite(a)
  if (!any(ok)) 0 else max(abs(a[ok] - b[ok]))
}

# One comparison. `dataset` is the step-1 data set. Returns a one-row data frame.
compare_fit <- function(h, r, dataset, fit_type, label_h, label_r) {
  alfak <- identical(fit_type, "alfak")
  disc <- if (alfak) discrete_alfak(h, r) else discrete_karst(h, r)
  scale <- if (alfak) max(1, max(abs(r$prediction$fitness), na.rm = TRUE)) else 1
  delta <- max_diff(h$prediction$fitness, r$prediction$fitness)
  delta_f <- if (alfak) max_diff(h$prediction_forecast$fitness, r$prediction_forecast$fitness) else NA_real_
  # M1 on the data set's edges, for the HPC and the reference fit
  edges <- dl_edge_table(dataset, list(hpc = h$prediction, ref = r$prediction))
  m_h <- dl_m1(edges, "hpc"); m_r <- dl_m1(edges, "ref")
  dm1 <- stats::setNames(m_h$value - m_r$value, m_h$version)
  # an M1 that is NA on one side only is a difference
  na_flip <- is.na(m_h$value) != is.na(m_r$value)
  dm1[na_flip] <- Inf
  is_driver <- identical(dataset$role, "driver")
  sp <- if (!is_driver) suppressWarnings(stats::cor(h$prediction$fitness, r$prediction$fitness, method = "spearman", use = "complete.obs")) else NA_real_
  m1_ok <- if (is_driver) all(is.na(dm1) | abs(dm1) <= 0.002) else isTRUE(sp >= 0.9999)
  codes <- c(h = h$extract$convergence %||% NA_integer_, r = r$extract$convergence %||% NA_integer_)
  disc_ok <- all(disc)
  band <- if (disc_ok && is.finite(delta) && delta <= 1e-6 * scale && (is.na(delta_f) || delta_f <= 1e-6 * scale)) "A"
          else if (disc_ok && is.finite(delta) && delta <= 1e-3 * scale && (is.na(delta_f) || delta_f <= 1e-3 * scale) && m1_ok) "B"
          else "C"
  data.frame(dataset_id = dataset$dataset_id, fit_type = fit_type, hpc = label_h, reference = label_r,
             discrete_ok = disc_ok, discrete_failed = paste(names(disc)[!disc], collapse = ","),
             max_abs_diff = delta, max_abs_diff_forecast = delta_f, scale = scale,
             dM1_all = unname(dm1["all"]), dM1_obs = unname(dm1["obs"]), dM1_unobs = unname(dm1["unobs"]), spearman = sp,
             code_hpc = codes[["h"]], code_ref = codes[["r"]], seconds_hpc = h$seconds, seconds_ref = r$seconds, band = band,
             stringsAsFactors = FALSE)
}

# ---- Controls ---------------------------------------------------------------------
run_controls <- function() {
  cat("== Controls ==\n")
  pos <- list()
  for (spec in list(list("karst_default", "results/step1/dryrun/results/step1/fits/karst_default/drv_L12_a_A0_d1440_d1620_main.rds"),
                    list("karst_default", "checks/out/w11/base_unset/drv_L10_a_A3_T50_main.rds"),
                    list("karst_known", "results/step1/dryrun/results/step1/fits/karst_known/drv_L12_a_A1_T15_main.rds"),
                    list("alfak", "results/step1/dryrun/results/step1/fits/alfak/drv_L12_a_A0_d1440_d1620_main.rds"),
                    list("alfak", "results/pilot/fits/drv_L10_a_A3_T50_main__alfak_minobs20.rds"))) {
    f <- file.path(study, spec[[2L]]); x <- read_fit(f)
    id <- if (!is.null(x$dataset_id)) x$dataset_id else sub("(__.*)?\\.rds$", "", basename(f))
    pos[[length(pos) + 1L]] <- compare_fit(x, x, get_dataset(id), spec[[1L]], "mac", "mac")
  }
  pos <- do.call(rbind, pos); pos$control <- "positive"
  cat("positive control (a Mac reference against itself): bands", paste(pos$band, collapse = ","), "; max |diff|", max(pos$max_abs_diff), "\n")
  id <- "drv_L10_a_A3_T50_main"
  known <- read_fit(file.path(study, "checks/out/w11/known_set", paste0(id, ".rds")))
  base <- read_fit(file.path(study, "checks/out/w11/base_unset", paste0(id, ".rds")))
  neg <- compare_fit(known, base, get_dataset(id), "karst_known", "mac driver known (w11)", "mac default (w11)")
  neg$control <- "negative"
  cat(sprintf("negative control (driver known against default, %s): band %s; max |diff| %.4g; dM1 all/obs/unobs %.3f/%.3f/%.3f; discrete failed: %s\n",
              id, neg$band, neg$max_abs_diff, neg$dM1_all, neg$dM1_obs, neg$dM1_unobs, neg$discrete_failed))
  tab <- rbind(pos, neg)
  utils::write.table(tab, file.path(out_dir, "controls.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  ok <- all(pos$band == "A") && all(pos$max_abs_diff == 0) && identical(neg$band, "C")
  # provenance checker against a Mac sidecar: code hash and key must pass, image and library must fail (Mac)
  prov <- check_provenance(file.path(study, "results/step1/dryrun/results/step1/fits/karst_default/drv_L12_a_A0_d1440_d1620_main.prov.rds"),
                           "karst_default", get_dataset("drv_L12_a_A0_d1440_d1620_main"))
  cat("provenance checker on a Mac sidecar (everything passes except the image hash, which a Mac run does not have):\n"); print(prov)
  ok <- ok && prov$ok[prov$check == "code hash"] && prov$ok[prov$check == "task key"] && prov$ok[prov$check == "task seed"] &&
    !prov$ok[prov$check == "image sha256"] && prov$ok[prov$check == "library"]
  local_hash <- dl_task_code_hash(study, bench)$hash
  cat("code hash computed here:", local_hash, if (identical(local_hash, EXPECTED_CODE_HASH)) "(equals G1a's)" else "(NOT G1a's)", "\n")
  ok <- ok && identical(local_hash, EXPECTED_CODE_HASH)
  cat("controls:", if (ok) "PASS" else "FAIL", "\n")
  if (!ok) stop("A control misbehaves: the comparison script is wrong. Fix it before reading any result.", call. = FALSE)
  invisible(tab)
}

# ---- Provenance of an HPC sidecar -----------------------------------------------------
check_provenance <- function(prov_file, fit_type, dataset) {
  p <- readRDS(prov_file)
  rows <- list()
  add <- function(check, ok, detail) rows[[length(rows) + 1L]] <<- data.frame(check = check, ok = isTRUE(ok), detail = as.character(detail)[1L], stringsAsFactors = FALSE)
  add("code hash", identical(p$code$hash, EXPECTED_CODE_HASH), p$code$hash)
  add("image sha256", identical(p$image_sha256, EXPECTED_IMAGE), p$image_sha256)
  want_lib <- c(karst_default = "lib_base", karst_known = "lib_known", alfak = "image")[[fit_type]]
  lib_ok <- if (want_lib == "image") identical(p$library, "image") else identical(basename(p$library), want_lib)
  add("library", lib_ok, p$library)
  if (fit_type != "alfak") {
    kp <- p$loaded$packages$path[p$loaded$packages$package == "karst"]
    add("karst loaded from the library", length(kp) == 1L && !is.na(kp) && startsWith(kp, p$library), kp)
  }
  add("threads 1/1/1", all(p$task_info$threads == "1"), paste(p$task_info$threads, collapse = "/"))
  key <- if (fit_type == "alfak") sprintf("own_fit|%s|alfak|20|5e-05|NULL", dataset$dataset_id) else
    dl_karst_task_key(dataset, dl_karst_method(if (fit_type == "karst_known") dl_driver_chromosomes(dataset) else NULL))
  add("task key", identical(p$task_info$task_key, key), p$task_info$task_key)
  add("task seed", identical(as.integer(p$task_info$task_seed), rc_seed_of(paste("benchmark_rc", key, sep = "|"))), p$task_info$task_seed)
  if (fit_type == "alfak") {
    a <- p$alfak
    ok <- !is.null(a) && ((identical(a$how, "DESCRIPTION") && startsWith(a$sha, "f93b2d2")) ||
                            (identical(a$how, "image sha256") && identical(a$sha, EXPECTED_IMAGE)))
    add("alfak commit", ok, paste(a$how, a$sha))
  }
  tmb <- p$loaded$packages
  add("package versions recorded", TRUE, paste(paste(tmb$package, tmb$version), collapse = "; "))
  do.call(rbind, rows)
}

# ---- Reference of a replayed fit (pre mode) -------------------------------------------
reference_for <- function(fit_type, id) {
  cand <- switch(fit_type,
    karst_default = c(file.path("checks/out/w11/base_unset", paste0(id, ".rds")), file.path("results/step1/dryrun/results/step1/fits/karst_default", paste0(id, ".rds"))),
    karst_known = c(file.path("checks/out/w11/known_set", paste0(id, ".rds")), file.path("results/step1/dryrun/results/step1/fits/karst_known", paste0(id, ".rds"))),
    alfak = c(file.path("results/pilot/fits", paste0(id, "__alfak_minobs20.rds")), file.path("results/step1/dryrun/results/step1/fits/alfak", paste0(id, ".rds"))))
  cand <- file.path(study, cand); cand <- cand[file.exists(cand)]
  if (length(cand)) cand[[1L]] else NA_character_
}

fit_files <- function(dir) {
  f <- list.files(dir, pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)
  f[!grepl("\\.prov\\.rds$", f)]
}
fit_type_of <- function(path) basename(dirname(path))

# ---- Main -----------------------------------------------------------------------------
run_controls()
if (mode == "controls") quit(status = 0)

rep_root <- file.path(out_dir, mode)
dirs <- list.dirs(rep_root, recursive = FALSE)
if (!length(dirs)) stop("No replay folders under ", rep_root, call. = FALSE)
rows <- list(); prov_rows <- list(); fail <- character()
for (d in dirs) for (f in fit_files(d)) {
  ft <- fit_type_of(f); id <- sub("\\.rds$", "", basename(f)); name <- paste(mode, basename(d), sep = "/")
  dataset <- get_dataset(id)
  h <- readRDS(f)
  if (mode == "pre") {
    if (grepl("^i1_", basename(d))) next   # the I1 pair is checked below
    ref <- reference_for(ft, id)
    if (is.na(ref)) { fail <- c(fail, paste("no Mac reference for", id, ft)); next }
    r <- read_fit(ref); label_r <- sub(paste0(study, "/"), "", ref, fixed = TRUE)
  } else {
    prod <- file.path(root, "fits", ft, paste0(id, ".rds"))
    if (!file.exists(prod)) { fail <- c(fail, paste("no production fit", prod)); next }
    r <- readRDS(prod); label_r <- sub(paste0(study, "/"), "", prod, fixed = TRUE)
  }
  row <- compare_fit(h, r, dataset, ft, name, label_r)
  if (mode == "post") {
    # strict comparison of the replay with the production fit (same platform): rc_compare, abs 1e-10 or rel 1e-8
    strip <- function(x) { if (!is.null(x$extract)) x$extract$fit_seconds <- NULL
      x[c("status", "detail", "prediction", "prediction_forecast", "extract")] }
    diff <- rc_compare(strip(h), strip(r))
    row$rc_compare_differences <- nrow(diff)
    row$identical <- identical(strip(h), strip(r))
    ph <- readRDS(paste0(sub("\\.rds$", "", f), ".prov.rds")); pr <- readRDS(file.path(root, "fits", ft, paste0(id, ".prov.rds")))
    row$cpu_hpc <- ph$task_info$cpu %||% NA_character_; row$cpu_prod <- pr$task_info$cpu %||% NA_character_
    row$same_cpu <- identical(row$cpu_hpc, row$cpu_prod)
  }
  rows[[length(rows) + 1L]] <- row
  pv <- check_provenance(paste0(sub("\\.rds$", "", f), ".prov.rds"), ft, dataset); pv$dataset_id <- id; pv$fit_type <- ft
  prov_rows[[length(prov_rows) + 1L]] <- pv
}
res <- do.call(rbind, rows)
prov <- do.call(rbind, prov_rows)
if (mode == "pre") {
  res$speed_ratio <- ifelse(res$fit_type != "alfak" & res$seconds_ref >= 5, res$seconds_hpc / res$seconds_ref, NA_real_)
  res$convergence_flip <- res$code_hpc != res$code_ref
}
utils::write.table(res, file.path(out_dir, sprintf("compare_%s.tsv", mode)), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(prov, file.path(out_dir, sprintf("provenance_%s.tsv", mode)), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("\n== %s: %d fits compared ==\n", mode, nrow(res)))
print(table(res$fit_type, res$band))
cat("\nProvenance failures:", sum(!prov$ok), "of", nrow(prov), "\n")
if (any(!prov$ok)) print(prov[!prov$ok, ])
vers <- unique(prov$detail[prov$check == "package versions recorded"]); cat("Package versions on the HPC:", vers, "\n")
cat("Mac: TMB 1.9.19, Matrix 1.7-3, RcppEigen 0.3.4.0.2\n")
if (length(fail)) { cat("Missing:\n"); cat(paste0("  ", fail), sep = "\n") }

if (mode == "pre") {
  # I1 pair (plan section 6): rows 131 and 1048 run with lib_base and with lib_known with the option unset
  cat("\n== I1 pair ==\n")
  i1 <- list()
  for (id in c("drv_L10_a_A3_T50_main", "drv_L01_b_A3_T50_main")) {
    fb <- file.path(rep_root, "i1_base", "results/step1/fits/karst_default", paste0(id, ".rds"))
    fk <- file.path(rep_root, "i1_known_unset", "results/step1/fits/karst_default", paste0(id, ".rds"))
    if (!file.exists(fb) || !file.exists(fk)) { cat(id, ": files missing\n"); i1[[id]] <- FALSE; next }
    b <- readRDS(fb); k <- readRDS(fk)
    strip <- function(x) { x$extract$fit_seconds <- NULL; x[c("status", "detail", "prediction", "extract")] }
    d <- rc_compare(strip(b), strip(k))
    ok <- nrow(d) == 0L && is.null(b$extract$driver_chromosomes) && is.null(k$extract$driver_chromosomes) && identical(b$task, k$task)
    cat(sprintf("%s: rc_compare differences %d; identical() %s; driver_chromosomes NULL on both: %s; same task: %s; code %s -> %s\n", id, nrow(d),
                identical(strip(b), strip(k)), is.null(b$extract$driver_chromosomes) && is.null(k$extract$driver_chromosomes), identical(b$task, k$task),
                b$extract$convergence, k$extract$convergence))
    if (nrow(d)) print(d)
    i1[[id]] <- ok
  }
  cat("I1 pair:", if (all(unlist(i1)) && length(i1) == 2L) "PASS" else "FAIL (stop)", "\n")
  # three-driver smoke test, row 502
  cat("\n== Smoke test (three-driver driver known fit) ==\n")
  id <- "drv_L01_a_A5_T50_main"
  fs <- file.path(rep_root, "known", "results/step1/fits/karst_known", paste0(id, ".rds"))
  if (!file.exists(fs)) { cat("file missing\n") } else {
    s <- readRDS(fs); ds <- get_dataset(id)
    co <- s$extract$coefficients; g3 <- co[co$group == 3L, ]
    want <- c(paste0("dosage_chr", c(2, 11, 17)), paste0("curvature_chr", c(2, 11, 17)))
    edges <- dl_edge_table(ds, list(hpc = s$prediction))
    fav <- edges[edges$favoured, ]
    checks <- c(status_ok = identical(s$status, "ok"),
                drivers = identical(as.integer(s$extract$driver_chromosomes), c(2L, 11L, 17L)),
                six_group3 = identical(sort(g3$name), sort(want)),
                interaction_scale_1 = isTRUE(all.equal(unname(s$extract$scales[["interaction"]]), 1)),
                key_suffix = grepl("driver_chromosomes = c(2L, 11L, 17L))", s$task$task_key, fixed = TRUE),
                finite_both_ends = nrow(fav) > 0 && all(is.finite(fav$dp_hpc)))
    print(checks); cat("smoke test:", if (all(checks)) "PASS" else "FAIL (stop)", sprintf("(%d favoured-step edges)\n", nrow(fav)))
  }
  # speed
  sp <- res$speed_ratio[is.finite(res$speed_ratio)]
  r1 <- res$speed_ratio[grepl("^pre/", res$hpc) & res$dataset_id %in% c("drv_L12_a_A0_d1440_d1620_main", "drv_L12_a_A1_T15_main") & is.finite(res$speed_ratio)]
  cat(sprintf("\n== Speed ==\nKARST fits with Mac seconds >= 5: %d; median HPC/Mac ratio %.2f; range %.2f to %.2f; row 1 ratios: %s\n",
              length(sp), if (length(sp)) stats::median(sp) else NA, if (length(sp)) min(sp) else NA, if (length(sp)) max(sp) else NA,
              paste(round(r1, 2), collapse = ", ")))
  # memory
  cat("\n== Memory ==\n")
  if (is.na(sacct_file) || !file.exists(sacct_file)) cat("no sacct file given (sacct -j J2,J3,J4 --format=JobID,State,Elapsed,MaxRSS,ReqMem -P > file): not checked\n") else {
    sa <- utils::read.delim(sacct_file, sep = "|", stringsAsFactors = FALSE)
    to_gb <- function(x) vapply(x, function(v) { if (is.na(v) || !nzchar(v)) return(NA_real_)
      n <- as.numeric(sub("[A-Za-z]+n?c?$", "", v)); u <- toupper(sub("^[0-9.]+", "", sub("[nc]$", "", v)))
      n * c(K = 1 / 1024^2, M = 1 / 1024, G = 1, T = 1024)[[substr(u, 1, 1)]] }, numeric(1))
    sa$job <- sub("\\..*$", "", sa$JobID); sa$rss <- to_gb(sa$MaxRSS); sa$req <- to_gb(sa$ReqMem)
    for (j in unique(sa$job)) { x <- sa[sa$job == j, ]; req <- max(x$req, na.rm = TRUE); rss <- suppressWarnings(max(x$rss, na.rm = TRUE))
      cat(sprintf("job %s: MaxRSS %.2f GB; request %.0f GB; limit (half of the request) %.1f GB: %s; state %s\n", j, rss, req, req / 2,
                  if (is.finite(rss) && rss <= req / 2) "ok" else "OVER", x$State[1L])) }
  }
}
if (mode == "post") {
  bad <- res[res$rc_compare_differences > 0, ]
  cat(sprintf("\nReplay against production: identical() %d of %d; rc_compare differences in %d fits.\n", sum(res$identical), nrow(res), nrow(bad)))
  if (nrow(bad)) { cat("Fits that differ (same CPU model: not deterministic, report to Tao; different CPU: apply the bands):\n"); print(bad[c("dataset_id", "fit_type", "band", "same_cpu", "max_abs_diff")]) }
}
cat("\nBand C fits:", sum(res$band == "C"), "\n")
