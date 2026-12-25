# Task tables of the main arrays (local; from the locked inventory and the OLD
# fit statuses). Writes tasks/*.tsv.
#   Rscript scripts/s04_make_tasks.R
inv <- "p1/inventory"
tr <- utils::read.delim(file.path(inv, "origins.tsv"), stringsAsFactors = FALSE)
mp <- utils::read.delim(file.path(inv, "multitime_paths.tsv"), stringsAsFactors = FALSE)
old <- utils::read.delim("../p1_p2_20261121_2328/p1/fit_summary.tsv", stringsAsFactors = FALSE)
ok_old <- old$id[old$status_K == "ok"]
stopifnot(length(ok_old) == 137L, all(ok_old %in% tr$traj_id[tr$has_descendants]))
w <- function(d, f) { utils::write.table(d, file.path("tasks", f), sep = "\t", quote = FALSE, row.names = FALSE); cat(f, nrow(d), "\n") }
grid <- function(ids, arm, methods) {
  g <- expand.grid(seed = 1:10, method = methods, traj_id = ids, stringsAsFactors = FALSE)
  data.frame(traj_id = g$traj_id, arm = arm, method = g$method, seed = g$seed, stringsAsFactors = FALSE)
}
w(grid(sort(ok_old), "future", c("S0.10", "S0.25", "S0.50")), "s04_future_S.tsv")
prim <- sort(mp$traj_id[mp$queue == "primary"]); supp <- sort(mp$traj_id[mp$queue == "supplementary"])
stopifnot(length(prim) == 107L, length(supp) == 98L, !any(supp %in% old$id))
w(data.frame(id = supp), "s03_fit_supp.tsv")
w(grid(prim, "interp", c("K", "N")), "s04_interp_KN_primary.tsv")
w(grid(supp, "interp", c("K", "N")), "s04_interp_KN_supp.tsv")
fm <- expand.grid(series = c("anchored", "pairwise", "state_space"), traj_id = prim, stringsAsFactors = FALSE)
w(data.frame(traj_id = fm$traj_id, series = fm$series), "s08_fit_multi.tsv")
g <- do.call(rbind, lapply(c("anchored", "pairwise", "state_space"), function(s) grid(prim, paste0("multi_", s), "K")))
w(g, "s08_forecast_multi.tsv")
