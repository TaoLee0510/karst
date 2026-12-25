# Step 08B task table for S (local, after s06_score.R): each interpolation
# trajectory gets the S of its own source's fold (p1/scores/folds.tsv), seeds
# 1-10, primary and supplementary queues. s = 0 (N) and s = 1 (K) need no new
# forecast (S(0) = N, S(1) = K by assignment); only interior s are listed.
#   Rscript scripts/s04_make_interp_S.R
# Writes tasks/s04_interp_S.tsv
source("scripts/score_lib.R")
folds <- utils::read.delim("p1/scores/folds.tsv", stringsAsFactors = FALSE)
mp <- utils::read.delim("p1/inventory/multitime_paths.tsv", stringsAsFactors = FALSE)
mp <- mp[mp$queue %in% c("primary", "supplementary"), ]
mp$s <- folds$s[match(mp$source, folds$source)]
stopifnot(!anyNA(mp$s))
mp <- mp[mp$s > 0 & mp$s < 1, ]
mp <- mp[order(mp$queue != "primary", mp$traj_id), ]
g <- do.call(rbind, lapply(seq_len(nrow(mp)), function(i)
  data.frame(traj_id = mp$traj_id[i], arm = "interp", method = s_tag(mp$s[i]), seed = 1:10, stringsAsFactors = FALSE)))
if (is.null(g)) g <- data.frame(traj_id = character(0), arm = character(0), method = character(0), seed = integer(0))
utils::write.table(g, "tasks/s04_interp_S.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("s04_interp_S.tsv", nrow(g), "tasks;", nrow(mp), "trajectories;",
    paste(names(table(g$method)), table(g$method), sep = "=", collapse = " "), "\n")
