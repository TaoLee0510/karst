e <- read.delim("favoured_edges.tsv", stringsAsFactors = FALSE)
d <- read.delim("datasets.tsv", stringsAsFactors = FALSE)
cat("edge cols:", names(e), "\n"); cat("dataset cols:", names(d), "\n")
e <- merge(e, d[, intersect(names(d), c("dataset_id","landscape_id","timing","arm","role","timepoint_label","depth_label","visibility_c1","interval","wavelength_class"))], by = "dataset_id")
e <- e[e$role == "driver" & e$arm %in% c("A1","A2","A3") & e$favoured & e$driver_index == 1, ]
prim <- e[(e$depth_label == "main" & e$timepoint_label %in% c("T15","T50","T85") & e$visibility_c1 == "visible") | (e$depth_label == "sparse" & e$timepoint_label == "T50"), ]
rec <- function(dp, dr) { ok <- is.finite(dp) & is.finite(dr); if (sum(ok) < 5) return(NA_real_); sum(dp[ok]*dr[ok])/sum(dr[ok]^2) }
per <- do.call(rbind, lapply(split(prim, prim$dataset_id), function(x) data.frame(
  dataset_id = x$dataset_id[1], landscape_id = x$landscape_id[1], timing = x$timing[1], arm = x$arm[1], depth = x$depth_label[1],
  n = nrow(x), n_obs = sum(x$both_observed),
  ceil_driver_only = rec(x$dr_driver, x$dr),
  m1_def = rec(x$dp_karst_default, x$dr), m1_known = rec(x$dp_karst_known, x$dr),
  drv_def = rec(x$dp_karst_default, x$dr_driver), drv_known = rec(x$dp_karst_known, x$dr_driver), drv_alfak = rec(x$dp_alfak, x$dr_driver),
  bg_def = rec(x$dp_karst_default - 0, x$dr_background), 
  sd_bg = sd(x$dr_background), mean_drv = mean(x$dr_driver),
  stringsAsFactors = FALSE)))
agg <- function(v) { l <- tapply(v, list(per$landscape_id, paste(per$timing, per$arm, per$depth)), mean, na.rm = TRUE); round(apply(l, 2, median, na.rm = TRUE), 2) }
out <- sapply(c("n","n_obs","ceil_driver_only","m1_def","m1_known","drv_def","drv_known","drv_alfak","sd_bg","mean_drv"), function(k) agg(per[[k]]))
options(width = 200); print(out)
write.table(per, "../../diag1_per_dataset.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
