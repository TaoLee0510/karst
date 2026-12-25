# P2 real-data description (P2-d): the SA609 trajectories of the P1 inventory
# (first and last time point). Descriptive only; no verdict uses it.
#   Rscript scripts/p2_sa609.R
# Per end, with all input cells of that end as denominator: cells, distinct
# karyotypes, share of cells inside the model domain and median distance of
# the outside cells to the nearest major (karst's domain rule, recomputed from
# the counts with sparse_joint_domain() / sparse_joint_domain_coverage(), so
# also for inputs whose fit failed), karyotypes seen at both ends and the
# share of cells on them, and ploidy groups (mean copy number over the 22
# chromosomes: < 2.5, 2.5-3.5, >= 3.5). Inputs carry no clone annotation, so no
# clone matching. Output RUN_RESULTS/p2/sa609/{trajectories,summary}.tsv
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
tr <- utils::read.delim(file.path(run_results, "p1", "inventory", "trajectories.tsv"), stringsAsFactors = FALSE)
tr <- tr[tr$source == "SA609", ]
out_dir <- file.path(run_results, "p2", "sa609"); dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
fit_root <- file.path(run_results, "p1", "fits")
ploidy_group <- function(lab) { cn <- karst:::parse_karyotypes(lab); m <- rowMeans(cn)
  ifelse(m < 2.5, "lt2.5", ifelse(m < 3.5, "2.5to3.5", "ge3.5")) }
rows <- lapply(seq_len(nrow(tr)), function(i) {
  id <- tr$id[i]
  yi <- salehi_input(id, ends = TRUE, paths)
  x <- as.matrix(yi$x); storage.mode(x) <- "double"; rownames(x) <- canon(rownames(x)); x <- rowsum(x, rownames(x))
  x <- x[rowSums(x) > 0, , drop = FALSE]
  cn <- karst:::parse_karyotypes(rownames(x))
  cov <- tryCatch({
    dom <- karst:::sparse_joint_domain(x, 0.01, 3, 5000, 0L, as.integer(max(cn) + 1L))
    karst:::sparse_joint_domain_coverage(x, dom, 0.01, 3)
  }, error = function(e) e)
  st <- tryCatch(readRDS(file.path(fit_root, id, "status.rds"))$status, error = function(e) "missing")
  shared <- x[, 1] > 0 & x[, 2] > 0
  pg <- ploidy_group(rownames(x))
  end <- function(j) {
    v <- x[, j]
    c(cells = sum(v), karyotypes = sum(v > 0),
      in_domain = if (inherits(cov, "error")) NA else cov$fraction[j],
      median_distance_outside = if (inherits(cov, "error")) NA else cov$median_distance_outside[j],
      shared_cell_share = sum(v[shared]) / sum(v),
      ploidy_lt2.5 = sum(v[pg == "lt2.5"]) / sum(v), ploidy_2.5to3.5 = sum(v[pg == "2.5to3.5"]) / sum(v),
      ploidy_ge3.5 = sum(v[pg == "ge3.5"]) / sum(v))
  }
  e0 <- end(1); e1 <- end(2)
  data.frame(id = id, datasetname = tr$datasetname[i], interval_days = tr$interval_days[i], fit_status = st,
             coverage_note = if (inherits(cov, "error")) conditionMessage(cov) else "",
             shared_karyotypes = sum(shared), t(setNames(e0, paste0("first_", names(e0)))),
             t(setNames(e1, paste0("last_", names(e1)))), stringsAsFactors = FALSE)
})
d <- do.call(rbind, rows)
utils::write.table(d, file.path(out_dir, "trajectories.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
num <- setdiff(names(d)[vapply(d, is.numeric, logical(1))], "interval_days")
summ <- do.call(rbind, lapply(c(list(all = d), split(d, d$datasetname)), function(g) {
  data.frame(group = if (length(unique(g$datasetname)) > 1) "all" else g$datasetname[1], n_trajectories = nrow(g),
             n_fit_ok = sum(g$fit_status == "ok"), n_no_shared = sum(g$shared_karyotypes == 0),
             do.call(cbind, lapply(num, function(v) { q <- stats::quantile(g[[v]], c(0, 0.5, 1), na.rm = TRUE)
               stats::setNames(data.frame(t(q)), paste0(v, c("_min", "_median", "_max"))) })))
}))
utils::write.table(summ, file.path(out_dir, "summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(summ[, c("group", "n_trajectories", "n_fit_ok", "n_no_shared", "first_in_domain_median", "last_in_domain_median",
               "first_shared_cell_share_median", "last_shared_cell_share_median")])
