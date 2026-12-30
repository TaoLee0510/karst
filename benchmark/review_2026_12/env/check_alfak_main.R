# Check of the alfak-main build (PLAN.md, WP0 step 2): refits of inputs the
# ALFA-K paper fitted, with the paper's own calls, compared with the paper's
# published fits.
#
#   Rscript env/check_alfak_main.R tasks OUT_DIR       write the task table (60 tasks)
#   Rscript env/check_alfak_main.R fit INPUT_ID REP OUT_DIR   one refit (ALFAK=main)
#   Rscript env/check_alfak_main.R compare OUT_DIR     the verdict
#
# Inputs: 20 ABM simulations (5 per wavelength; window of 4 passages before
# day 120, all 4 time points, minobs 10) and 10 Salehi trajectories (minobs
# 10). Calls as the paper's scripts (ALFA-K repository):
#   ABM, S02_fit_alfak_abm_sims.R: alfak(yi, passage_times = the window's
#     column times, minobs, n0 = 2e5, nb = 2e7, pm = 5e-5), nboot default (45);
#   Salehi, 02_run_alfak.R: alfak(yi, passage_times = min:max of the column
#     names, minobs, nboot = 100, n0 = 1e5, nb = 1e7, pm = 5e-5).
# alfak's bootstrap is unseeded, so each input is refitted twice; the
# distance between the two refits is the tolerance.
#
# Rule (fixed before any refit): per input, d_pub = RMSE of landscape `mean`
# between the published fit and refit 1 over the karyotypes both list, and
# d_rep = the same between refit 1 and refit 2. PASS when (a) every refit
# lists exactly the published frequent karyotypes (fq) and (b) the median
# over inputs of d_pub / d_rep is at most 1.5. Otherwise stop and report.
args <- commandArgs(trailingOnly = TRUE)
mode <- args[[1L]]
rc_data <- Sys.getenv("RC_DATA")
paper_raw <- file.path(rc_data, "paper", "raw", "ABM")
paper_ref <- file.path(rc_data, "reference", "paper", "processed")
salehi_in <- file.path(rc_data, "paper", "processed", "salehi", "alfak_inputs")

if (mode == "tasks") {
  out <- args[[2L]]
  abm <- unlist(lapply(c("0p2", "0p4", "0p8", "1p6"), function(w) sprintf("w_%s_m_5e-05_rep_%02d", w, c(3, 17, 31, 52, 88))))
  sal_all <- sub("\\.Rds$", "", list.files(salehi_in))
  have <- sal_all[file.exists(file.path(paper_ref, "salehi", "alfak_outputs", sal_all, "minobs_10", "landscape.Rds"))]
  set.seed(20261201)
  sal <- sort(sample(have, 10L))
  ids <- c(paste0("abm:", abm), paste0("salehi:", sal))
  grid <- expand.grid(input = ids, rep = 1:2, stringsAsFactors = FALSE)
  tasks <- data.frame(mode = "fit", input = grid$input, rep = grid$rep, out = out)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(tasks, file.path(out, "tasks.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(nrow(tasks), "tasks\n")
} else if (mode == "fit") {
  input <- args[[2L]]; rep <- args[[3L]]; out <- args[[4L]]
  stopifnot(Sys.getenv("ALFAK") == "main")
  suppressPackageStartupMessages(library(alfakR))
  kind <- sub(":.*", "", input); id <- sub("^[^:]*:", "", input)
  dir <- file.path(out, "fits", id, paste0("rep", rep))
  if (file.exists(file.path(dir, "landscape.Rds"))) quit(status = 0L)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  start <- proc.time()[["elapsed"]]
  if (kind == "abm") {
    yi <- readRDS(file.path(paper_raw, paste0(id, ".Rds")))$abm_output
    all <- as.numeric(colnames(yi$x))
    pass <- utils::tail(all[all < 120], 4)
    yi$x <- yi$x[, all %in% pass]
    alfak(yi, outdir = dir, passage_times = pass, minobs = 10, n0 = 2e5, nb = 2e7, pm = 5e-05)
  } else {
    yi <- readRDS(file.path(salehi_in, paste0(id, ".Rds")))
    pass <- min(as.numeric(colnames(yi$x))):max(as.numeric(colnames(yi$x)))
    alfak(yi, dir, pass, minobs = 10, nboot = 100, n0 = 1e5, nb = 1e7, pm = 5e-5)
  }
  saveRDS(list(seconds = proc.time()[["elapsed"]] - start, package = find.package("alfakR"),
               version = as.character(utils::packageVersion("alfakR"))), file.path(dir, "run.Rds"))
} else if (mode == "compare") {
  out <- args[[2L]]
  tasks <- utils::read.delim(file.path(out, "tasks.tsv"), stringsAsFactors = FALSE)
  rmse <- function(a, b) {
    k <- intersect(as.character(a$k), as.character(b$k))
    sqrt(mean((a$mean[match(k, a$k)] - b$mean[match(k, b$k)])^2))
  }
  rows <- lapply(unique(tasks$input), function(input) {
    kind <- sub(":.*", "", input); id <- sub("^[^:]*:", "", input)
    pub_file <- if (kind == "abm") file.path(paper_ref, "ABM", id, "minobs_10_ntp_4", "landscape.Rds") else
      file.path(paper_ref, "salehi", "alfak_outputs", id, "minobs_10", "landscape.Rds")
    f <- file.path(out, "fits", id, c("rep1", "rep2"), "landscape.Rds")
    if (!all(file.exists(c(pub_file, f)))) return(data.frame(input = input, status = "missing"))
    pub <- readRDS(pub_file); r1 <- readRDS(f[1]); r2 <- readRDS(f[2])
    fq_same <- identical(sort(as.character(pub$k[pub$fq])), sort(as.character(r1$k[r1$fq]))) &&
      identical(sort(as.character(r1$k[r1$fq])), sort(as.character(r2$k[r2$fq])))
    data.frame(input = input, status = "ok", fq_same = fq_same, n_k_pub = nrow(pub), n_k_refit = nrow(r1),
               d_pub = rmse(pub, r1), d_rep = rmse(r1, r2), ratio = rmse(pub, r1) / rmse(r1, r2),
               seconds = readRDS(file.path(dirname(f[1]), "run.Rds"))$seconds)
  })
  res <- do.call(rbind, lapply(rows, function(x) { x[setdiff(c("fq_same", "n_k_pub", "n_k_refit", "d_pub", "d_rep", "ratio", "seconds"), names(x))] <- NA; x }))
  utils::write.table(res, file.path(out, "compare.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  ok <- all(res$status == "ok") && all(res$fq_same) && stats::median(res$ratio) <= 1.5
  cat(sprintf("inputs %d, fq identical %d, median d_pub/d_rep %.3f -> %s\n", nrow(res), sum(res$fq_same %in% TRUE),
              stats::median(res$ratio, na.rm = TRUE), if (ok) "PASS" else "FAIL"))
  print(res)
}
