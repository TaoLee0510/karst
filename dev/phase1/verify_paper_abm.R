#!/usr/bin/env Rscript
# Check of the paper-ABM harness (dev/R/paper_abm.R): the harness's scores of
# METHOD (lib karst_base, no extra arguments) against the karst fits of a paper
# benchmark round (default results_2c60af1; read only), for the same input,
# design and minobs.
#   Rscript dev/phase1/verify_paper_abm.R METHOD [ROUND_RESULTS]
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "paper_abm.R"))
a <- commandArgs(TRUE)
method <- a[[1]]
round <- if (length(a) >= 2) a[[2]] else
  file.path(Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst"), "benchmark", "paper", "results_2c60af1")
x <- dev_paper_collect(method)
x <- x[x$status == "ok", ]
cols <- c("r", "rho", "R", "rnn", "rd2", "Rxv", "nfq")
ref <- do.call(rbind, lapply(seq_len(nrow(x)), function(i) {
  p <- file.path(round, "fits", x$source[i], x$dataset[i], x$design[i], "karst", paste0("minobs_", x$minobs[i]),
                 "score.Rds")
  if (!file.exists(p)) return(data.frame(found = FALSE, t(stats::setNames(rep(NA_real_, length(cols)), cols))))
  s <- readRDS(p)$summary
  data.frame(found = TRUE, s[cols])
}))
names(ref)[-1] <- paste0(cols, "_round")
m <- cbind(x[c("source", "dataset", "design", "minobs", cols)], ref)
m <- m[m$found, ]
diffs <- vapply(cols, function(c) max(abs(m[[c]] - m[[paste0(c, "_round")]]), na.rm = TRUE), numeric(1))
cat(sprintf("Compared %d rows (%d inputs x design) with %s\n", nrow(m),
            nrow(unique(m[c("source", "dataset", "design")])), round))
print(signif(diffs, 3))
print(utils::head(m[c("source", "dataset", "design", "minobs", "r", "r_round", "Rxv", "Rxv_round")], 12), digits = 6)
dev_save_rds(list(rows = m, max_abs_diff = diffs),
             file.path(dev_results, "phase1", "paper_abm", sprintf("verify_%s.rds", method)))
