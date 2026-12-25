# 从仓库根目录运行。只读 extend 汇总，向标准输出写 CSV。
x <- readRDS("dev/results/realdata/extend/evaluation.rds")$rows
x <- subset(x, group == "confirm" & list == "ext" & F %in% c(1, 16))
k <- subset(x, method == "karst")
n <- subset(x, method == "neutral_karst")
key <- function(v) paste(v$id, v$uid, v$F, sep = "|")
stopifnot(!anyDuplicated(key(k)), !anyDuplicated(key(n)), setequal(key(k), key(n)))
n <- n[match(key(k), key(n)), ]
scores <- c("ll_E", "ll_E_orig_part", "ll_E_new_part")
d <- k[, scores] - n[, scores]
stopifnot(all(is.finite(as.matrix(d))),
          max(abs(d$ll_E - d$ll_E_orig_part - d$ll_E_new_part)) < 1e-10)
rows <- lapply(split(seq_len(nrow(k)), k$F), function(i) {
  delta <- colMeans(d[i, , drop = FALSE])
  data.frame(F = k$F[i[1]], trajectories = length(unique(k$id[i])),
             paired_passages = length(i), delta_total = unname(delta[1]),
             delta_original = unname(delta[2]), delta_added = unname(delta[3]),
             original_fraction_of_gap = unname(delta[2] / delta[1]))
})
utils::write.csv(do.call(rbind, rows), stdout(), row.names = FALSE)
