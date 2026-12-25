# L2D_C.F11 library 2: unit table in wide form, cell computation.
source("R/kn_l2d_cpl_fc_recompute_1.R")
KR$members <- c(default = "default", U2 = "F-L2d-U2", U3 = "F-L2d-U3", U4a = "F-L2d-U4a", U4b = "F-L2d-U4b", NC = "NC", T = "T")
KR$forms <- c("U2", "U3", "U4a", "U4b")
KR$measures <- c("log_score", "wasserstein_pred", "angle", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein")
KR$sets_free <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
KR$sets_chr <- paste0(KR$sets_free, "_chr")
KR$sets_all <- c(KR$sets_free, KR$sets_chr, "hng")
KR$axis <- c(str = -0.593, m0p50 = -0.537, m0p25 = -0.314, p0p00 = -0.152, p0p25 = 0.054)
KR$axis_hng <- -0.396
KR$own_event <- c(m0p50 = -0.650, m0p25 = -0.079, p0p00 = -0.098, p0p25 = -0.018)

read_units <- function() rd_tsv(gzfile(file.path(KR$IN, "l2d_cpl_fc_units.tsv.gz")), colClasses = c(dataset_id = "character", base_id = "character"))
# one row per (dataset, horizon); columns ok_<m>, <measure>_<m>, plus start_share_<m>, coverage_<m>, pred0_<m>, base_<m>, ratio_<m>
make_wide <- function(u) {
  k <- paste(u$dataset_id, u$horizon, sep = "@")
  meta <- u[!duplicated(k), c("dataset_id", "base_id", "group", "set", "level", "event", "generator", "design_id", "stage", "horizon", "truth_valid", "truth_out_share")]
  rownames(meta) <- paste(meta$dataset_id, meta$horizon, sep = "@")
  extra <- c("start_share", "coverage", "pred0", "base", "ratio")
  for (m in names(KR$members)) {
    s <- u[u$member == KR$members[m], ]
    i <- match(rownames(meta), paste(s$dataset_id, s$horizon, sep = "@"))
    stopifnot(!anyNA(i))
    meta[[paste0("st_", m)]] <- s$status[i]
    meta[[paste0("ok_", m)]] <- s$status[i] == "ok"
    for (x in c(KR$measures, extra)) meta[[paste0(x, "_", m)]] <- s[[x]][i]
    meta[[paste0("fid_", m)]] <- s$forecast_id[i]
  }
  rownames(meta) <- NULL
  meta
}
