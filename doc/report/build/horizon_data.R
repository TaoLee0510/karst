# Forecasts against later passages (validation/sparse_joint/salehi_horizon, results
# of the round). The paper benchmark's Salehi fits are forecast to every later
# descendant passage (up to four levels of parent links), grouped by days ahead of
# the parent: up to 15 (one PDX passage), 16-30, 31-60, over 60; the score is the
# log-likelihood per cell of each later passage under the forecast minus that under
# "no change"; intervals by bootstrap over the six lineage types. Sourced by build/extract_data.R (local = TRUE: uses its `hz_dir`, `fact`,
# `f2`, `fz`, `pct`, `minus`).

rd <- function(...) utils::read.csv(file.path(hz_dir, ...), stringsAsFactors = FALSE, check.names = FALSE)
ci_s <- function(v, lo, hi) minus(sprintf("%s (%s to %s)", fz(v), fz(lo), fz(hi)))
hkey <- c("<=15" = "d15", "16-30" = "d30", "31-60" = "d60", ">60" = "d61", all = "all")
pick_d <- function(tab, subset, comparison, cluster = "lineage type") {
  r <- tab[tab$subset == subset & tab$cluster == cluster & tab$comparison == comparison, ]
  if (nrow(r) != 1L) stop("expected one row for ", subset, " / ", cluster, " / ", comparison)
  r
}
pick_a <- function(tab, horizon, comparison) {
  r <- tab[tab$horizon == horizon & tab$comparison == comparison, ]
  if (nrow(r) != 1L) stop("expected one row for ", horizon, " / ", comparison)
  r
}
d_fact <- function(key, r) fact(key, ci_s(r$difference, r$low, r$high))
lin_fact <- function(key, r) fact(key, ci_s(r$difference, r$low_lineage, r$high_lineage))

# 2 time points: KARST, KARST without the balance prior ("free"), alfak
g3 <- rd("report/gain_three_arms.csv")
g3_key <- c(karst = "ks", alfak = "ak", "karst free" = "free")
if (!all(g3$method %in% names(g3_key))) stop("unexpected arms in gain_three_arms.csv")
for (i in seq_len(nrow(g3))) {
  k <- sprintf("%s_%s", hkey[[g3$subset[i]]], g3_key[[g3$method[i]]])
  fact(paste0("hz_g_", k), ci_s(g3$gain[i], g3$low[i], g3$high[i]))
  fact(paste0("hz_gv_", k), minus(fz(g3$gain[i])))
  fact(paste0("hz_closer_", k), pct(g3$closer_than_parent[i]))
}
for (h in unique(g3$subset)) fact(sprintf("hz_n_%s", hkey[[h]]), g3$rows[g3$subset == h][1])
pb <- rd("report/paired_by_horizon.csv")
for (h in names(hkey)) {
  r <- pick_d(pb, h, "karst - alfak")
  d_fact(sprintf("hz_d_%s", hkey[[h]]), r); fact(sprintf("hz_share_%s", hkey[[h]]), pct(r$share_a_better))
}
fact("hz_rows", pick_d(pb, "all", "karst - alfak")$rows)
hz_rows <- readRDS(file.path(hz_dir, "report/rows.Rds"))$three
fact("hz_traj", length(unique(hz_rows$id)))
pi_ <- rd("report/paired_by_input.csv")
d_fact("hz_d_one", pick_d(pi_, "one interval", "karst - alfak")); d_fact("hz_d_more", pick_d(pi_, "more intervals", "karst - alfak"))
pm <- rd("report/paired_by_minobs.csv")
for (m in c("5", "10", "20")) fact(sprintf("hz_d_m%s", m), minus(fz(pick_d(pm, m, "karst - alfak")$difference)))
pt <- rd("report/paired_by_treatment.csv")
for (s in c("changed", "unchanged")) fact(sprintf("hz_d_%s", s), minus(fz(pick_d(pt, s, "karst - alfak")$difference)))
pf_ <- rd("report/paired_free.csv")
fr <- pick_d(pf_, "all", "karst free - karst")
d_fact("hz_free_d", fr); fact("hz_free_worse", pct(1 - fr$share_a_better))

# all time points: anchored (default), pairwise, state space, alfak
ga <- rd("report_all/gain_all.csv")
ga_key <- c("all:anchored" = "anch", "all:pairwise" = "pw", "all:state_space" = "ss", "all:alfak" = "ak")
if (!all(ga$arm %in% names(ga_key))) stop("unexpected arms in gain_all.csv")
for (i in seq_len(nrow(ga))) {
  k <- sprintf("%s_%s", hkey[[ga$horizon[i]]], ga_key[[ga$arm[i]]])
  fact(paste0("hza_g_", k), ci_s(ga$gain[i], ga$low[i], ga$high[i])); fact(paste0("hza_gv_", k), minus(fz(ga$gain[i])))
}
for (h in unique(ga$horizon)) fact(sprintf("hza_n_%s", hkey[[h]]), ga$rows[ga$horizon == h][1])
fact("hza_traj", ga$trajectories[ga$horizon == "all"][1])
pa <- rd("report_all/paired_all.csv")
for (k in names(ga_key)[1:3]) {
  r <- pick_a(pa, "all", paste(k, "- all:alfak"))
  lin_fact(sprintf("hza_d_%s", ga_key[[k]]), r); fact(sprintf("hza_share_%s", ga_key[[k]]), pct(r$share_first_better))
}
lin_fact("hza_ss_vs_anch", pick_a(pa, "all", "all:state_space - all:anchored"))
lin_fact("hza_pw_vs_anch", pick_a(pa, "all", "all:pairwise - all:anchored"))
paf <- rd("report_all/paired_all_free.csv")
lin_fact("hza_free_vs_anch", pick_a(paf, "all", "all:free - all:anchored"))
pve <- rd("report_all/paired_all_vs_ends.csv")
for (k in c(anch = "all:anchored - ends:anchored", ak = "all:alfak - ends:alfak")) {
  key <- names(which(c(anch = "all:anchored - ends:anchored", ak = "all:alfak - ends:alfak") == k))
  r <- pick_a(pve, "all", k)
  lin_fact(sprintf("hza_ve_%s", key), r); fact(sprintf("hza_ve_share_%s", key), pct(r$share_first_better))
  fact(sprintf("hza_vev_%s", key), minus(fz(r$difference)))
}
fact("hza_ve_rows", pick_a(pve, "all", "all:anchored - ends:anchored")$rows)
# the same comparison by days ahead, and each design's gain on the common support
for (h in setdiff(names(hkey), "all")) {
  r <- pick_a(pve, h, "all:anchored - ends:anchored")
  lin_fact(sprintf("hza_ve_%s_anch", hkey[[h]]), r); fact(sprintf("hza_ve_share_%s_anch", hkey[[h]]), pct(r$share_first_better))
}
gve <- rd("report_all/gain_all_vs_ends.csv")
for (a in c("all:anchored", "ends:anchored", "all:alfak", "ends:alfak")) {
  r <- gve[gve$horizon == "all" & gve$arm == a, ]
  if (nrow(r) != 1L) stop("expected one row for ", a, " in gain_all_vs_ends.csv")
  fact(sprintf("hza_veg_%s", sub(":", "_", a)), minus(fz(r$gain)))
}

# chart tables: gains by horizon, and the replicates (each lineage type's mean)
hz_gain <- rbind(
  data.frame(panel = "2 time points", arm = unname(g3_key[g3$method]), horizon = g3$subset, gain = g3$gain,
             low = g3$low, high = g3$high, rows = g3$rows),
  data.frame(panel = "all time points", arm = unname(ga_key[ga$arm]), horizon = ga$horizon, gain = ga$gain,
             low = ga$low, high = ga$high, rows = ga$rows))
hz_gain <- hz_gain[hz_gain$horizon != "all", ]
hz_gain[c("gain", "low", "high")] <- round(hz_gain[c("gain", "low", "high")], 4)
hz_rows_all <- readRDS(file.path(hz_dir, "report_all/rows.Rds"))$all
by_type <- function(d, cols, panel) do.call(rbind, lapply(names(cols), function(cn) {
  if (is.null(d[[cn]])) stop("column ", cn, " missing in the horizon rows")
  a <- stats::aggregate(d[[cn]], list(horizon = d$horizon, type = d$type), function(v) c(m = mean(v), n = length(v)))
  data.frame(panel = panel, arm = cols[[cn]], horizon = a$horizon, type = a$type, gain = round(a$x[, "m"], 4),
             n = a$x[, "n"])
}))
hz_types <- rbind(
  by_type(hz_rows, c("gain|karst" = "ks", "gain|alfak" = "ak", "gain|karst free" = "free"), "2 time points"),
  by_type(hz_rows_all, c("gain|all:anchored" = "anch", "gain|all:pairwise" = "pw", "gain|all:state_space" = "ss",
                         "gain|all:alfak" = "ak"), "all time points"))
