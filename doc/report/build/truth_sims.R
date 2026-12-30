# The two simulated ground truths: the ALFA-K paper's agent-based simulations
# (data/paper_sims, copied by build/fetch_paper_sims.sh) and KARST's own
# benchmark simulations (benchmark/sparse_two_timepoint, held-out split, from
# own_dir), for the page that compares them item by item.
# - What the methods see, with the same statistics on both sides
#   (stt_count_profile of the own benchmark): the paper's two-time-point inputs
#   (first and last time point of the windows of 2, 4 and 8 passages before day
#   120, as benchmark/paper/R/abm.R builds them) and the own benchmark's core
#   datasets.
# - Properties of the paper's simulations read from the files: chromosomes,
#   centroids, copy numbers, recorded time points, cells per time point.
# - The own benchmark's settings, from its configuration (config.R).
# - The assessment of the rule for clones with fitness <= 0
#   (doc/notes/nonpositive_fitness.md), on the round of Part 3A: results in
#   doc/notes/nonpositive_fitness/round_<own round>/.
# Sourced by build/extract_data.R in an environment of its own (uses its `here`,
# `repo`, `own_dir`, `fact`, `f2`, `pct`, `minus`; reports only through `fact`).

tsenv <- new.env()
for (p in c("benchmark/sparse_two_timepoint/profile.R", "benchmark/sparse_two_timepoint/config.R",
            "benchmark/paper/R/abm.R")) sys.source(file.path(repo, p), envir = tsenv)
sims_dir <- file.path(here, "data", "paper_sims")
# the f <= 0 check of the round of Part 3A (doc/notes/nonpositive_fitness/round_<own round>)
notes_dir <- file.path(repo, "doc", "notes", "nonpositive_fitness", paste0("round_", own_round))
if (!dir.exists(file.path(sims_dir, "ABM")) || !dir.exists(file.path(sims_dir, "ABM_varyMisseg")))
  stop("missing ", sims_dir, ": run build/fetch_paper_sims.sh")
for (f in c("prevalence.rds", "rescore.rds", "paired_experiment.rds"))
  if (!file.exists(file.path(notes_dir, f)))
    stop("missing ", file.path(notes_dir, f), ": run the f <= 0 check on round ", own_round, " (doc/notes/nonpositive_fitness.md)")

kmat <- function(labels) do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.integer))
qfmt <- function(v, fmt) {
  q <- stats::quantile(v, c(0.25, 0.5, 0.75), na.rm = TRUE, names = FALSE)
  sprintf("%s (%s–%s)", fmt(q[2]), fmt(q[1]), fmt(q[3]))
}
i0 <- function(v) format(round(v), big.mark = ",", trim = TRUE)
p2 <- function(v) sprintf("%.2f", v)
d1 <- function(v) sprintf("%.1f", v)

# ---------------------------------------------------------------- the paper's simulations
read_set <- function(set) {
  files <- sort(list.files(file.path(sims_dir, set), pattern = "\\.Rds$", full.names = TRUE))
  lapply(files, function(f) {
    s <- readRDS(f)
    x <- as.matrix(s$abm_output$x)
    k <- kmat(rownames(x))
    tt <- as.numeric(colnames(x))
    info <- tsenv$abm_sim_info(sub("\\.Rds$", "", basename(f)))
    profiles <- do.call(rbind, lapply(c(2L, 4L, 8L), function(w) {
      inp <- tsenv$abm_input(s, list(window = w, ends = TRUE))
      tw <- as.numeric(colnames(inp$x))
      data.frame(window = w, days = diff(tw), t(tsenv$stt_count_profile(inp$x)))
    }))
    list(info = info, n_chr = ncol(k), min_cn = min(k), max_cn = max(k), n_times = length(tt),
         spacing = stats::median(diff(tt)), t_last = max(tt), cells = unique(colSums(x)),
         n_cent = nrow(s$true_landscape), cent_range = range(s$true_landscape),
         n_cent_dim = ncol(s$true_landscape), profiles = cbind(info[c("sim_id", "w", "pmis")], profiles))
  })
}
abm <- read_set("ABM")
mis <- read_set("ABM_varyMisseg")
both <- c(abm, mis)
num <- function(lst, f) vapply(lst, f, numeric(1))

if (any(num(both, function(s) s$n_chr) != 22) || any(num(both, function(s) s$n_cent_dim) != 22))
  stop("a paper simulation does not have 22 chromosomes")
fact("tp_paper_nchr", 22)
ncent <- unique(num(both, function(s) s$n_cent))
if (length(ncent) != 1) stop("the paper's simulations differ in their number of centroids")
fact("tp_paper_ncent", ncent)
cr <- range(unlist(lapply(both, `[[`, "cent_range")))
fact("tp_paper_cent_range", minus(sprintf("%d to %d", cr[1], cr[2])))
cells <- unique(unlist(lapply(both, `[[`, "cells")))
if (length(cells) != 1) stop("the paper's simulations differ in their cells per time point")
fact("tp_paper_cells", i0(cells))
fact("tp_paper_lambdas", paste(sort(unique(num(abm, function(s) s$info$w))), collapse = ", "))
fact("tp_paper_n_abm", length(abm))
fact("tp_paper_n_mis", length(mis))
mis_w <- unique(num(mis, function(s) s$info$w))
if (length(mis_w) != 1) stop("the missegregation simulations differ in wavelength")
fact("tp_mis_lambda", mis_w)
sci <- function(v) {
  e <- floor(log10(v)); m <- v / 10^e
  sprintf("%s×10<sup>%s</sup>", format(signif(m, 2)), minus(as.character(e)))
}
rates <- sort(unique(num(mis, function(s) s$info$pmis)))
fact("tp_mis_rates", paste(vapply(rates, sci, ""), collapse = ", "))
fact("tp_mis_per_rate", length(mis) / length(rates))
fact("tp_paper_zero_sims", sum(num(both, function(s) s$min_cn) == 0))
fact("tp_paper_n_all", length(both))
fact("tp_paper_maxcn_abm", max(num(abm, function(s) s$max_cn)))
fact("tp_paper_maxcn_mis", max(num(mis, function(s) s$max_cn)))
nt <- num(abm, function(s) s$n_times)
fact("tp_paper_ntimes", sprintf("%d–%d", min(nt), max(nt)))
sp <- num(abm, function(s) s$spacing)
fact("tp_paper_spacing_med", d1(stats::median(sp)))
fact("tp_paper_spacing_range", sprintf("%s–%s", d1(min(sp)), d1(max(sp))))
tl <- num(abm, function(s) s$t_last)
fact("tp_paper_tlast", sprintf("%d–%d", floor(min(tl)), ceiling(max(tl))))

# ---------------------------------------------------------------- the own benchmark's settings
cfg <- tsenv$stt_config()
core <- cfg$scenarios[cfg$scenarios$role == "core", ]
fact("tp_own_lambdas", paste(sort(unique(cfg$landscapes$wavelength)), collapse = ", "))
fact("tp_own_dev", sum(cfg$landscapes$split == "dev"))
fact("tp_own_nchr", cfg$n_chr)
fact("tp_own_nwaves", cfg$n_waves)
fact("tp_own_cn", sprintf("%d–%d", cfg$abm$min_cn, cfg$abm$max_cn))
fact("tp_own_t0", i0(cfg$t0))
fact("tp_own_record", cfg$abm$record_days)
fact("tp_own_end", i0(cfg$abm$end_day))
fact("tp_own_core_days", sprintf("%d–%s", min(core$interval), i0(max(core$interval))))
st <- cfg$scenarios$interval[cfg$scenarios$role == "stress" & grepl("^short", cfg$scenarios$scenario)]
fact("tp_own_short_days", paste(sort(st), collapse = " and "))
dep <- c(core$depth_t0, core$depth_t1)
fact("tp_own_core_cells", sprintf("%s–%s", i0(min(dep)), i0(max(dep))))
fact("tp_own_bottleneck", max(core$bottleneck))

# ---------------------------------------------------------------- what the methods see (C6)
prof_paper <- function(lst, w) do.call(rbind, lapply(lst, function(s) s$profiles[s$profiles$window == w, ]))
idx <- utils::read.csv(file.path(own_dir, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
idx <- idx[idx$scoreboard & idx$role == "core", ]
# the held-out landscapes that this round scored (from its data, not from the configuration)
lan <- unique(idx[c("landscape_id", "wavelength_class")])
per <- table(lan$wavelength_class)
if (length(unique(per)) != 1) stop("the round's wavelength classes differ in their number of landscapes")
fact("tp_own_per_lambda", as.integer(per[[1]]))
fact("tp_own_heldout", nrow(lan))
ds_own <- lapply(idx$dataset_id, function(id) readRDS(file.path(own_dir, "datasets", paste0(id, ".rds"))))
idx$days <- vapply(ds_own, function(d) d$interval, numeric(1))
own_cn <- range(unlist(lapply(ds_own, function(d) range(kmat(rownames(d$counts))))))
fact("tp_own_obs_cn", sprintf("%d–%d", own_cn[1], own_cn[2]))
fact("tp_own_core_n", nrow(idx))
cols <- list(p2 = prof_paper(abm, 2), p4 = prof_paper(abm, 4), p8 = prof_paper(abm, 8), m4 = prof_paper(mis, 4),
             own = idx)
for (nm in names(cols)) {
  d <- cols[[nm]]
  fact(sprintf("tp_%s_n", nm), nrow(d))
  fact(sprintf("tp_%s_days", nm), if (nm == "own") sprintf("%d–%s", min(core$interval), i0(max(core$interval))) else qfmt(d$days, d1))
  fact(sprintf("tp_%s_cells", nm), if (nm == "own") sprintf("%s–%s", i0(min(dep)), i0(max(dep))) else i0(cells))
  fact(sprintf("tp_%s_kary", nm), qfmt(d$n_karyotypes, i0))
  fact(sprintf("tp_%s_shared", nm), qfmt(d$shared_fraction, p2))
  fact(sprintf("tp_%s_tv", nm), qfmt(d$total_variation, p2))
  fact(sprintf("tp_%s_top", nm), qfmt(d$top_fraction, p2))
  fact(sprintf("tp_%s_single", nm), qfmt(d$singleton_fraction, p2))
}

# ---------------------------------------------------------------- clones with fitness <= 0
rs <- readRDS(file.path(notes_dir, "rescore.rds"))
ks <- rs[rs$method == "karst_sparse_joint_balance", ]
cnt <- aggregate(cbind(nonpos, n_nodes) ~ wavelength_class + stratum, ks[ks$convention == "clip", ], sum)
share <- function(w, s) { r <- cnt[cnt$wavelength_class == w & cnt$stratum == s, ]; r$nonpos / r$n_nodes }
fact("nf_d1_02", pct(share("w0.2", "d1"))); fact("nf_d2_02", pct(share("w0.2", "d2")))
other <- cnt[cnt$wavelength_class != "w0.2", ]
fact("nf_other_max", sprintf("%.2f%%", 100 * max(other$nonpos / other$n_nodes)))
cell <- aggregate(rs[c("rmse", "rmse_zero", "spearman")], rs[c("method", "convention", "wavelength_class", "landscape_id", "stratum")],
                  mean, na.rm = TRUE)
pool <- aggregate(cell[c("rmse", "rmse_zero", "spearman")], cell[c("method", "convention", "wavelength_class", "stratum")],
                  mean, na.rm = TRUE)
pool$ratio <- pool$rmse / pool$rmse_zero
rat <- function(m, conv, s, w = "w0.2") pool$ratio[pool$method == m & pool$convention == conv & pool$stratum == s & pool$wavelength_class == w]
for (s in c("d1", "d2")) for (conv in c("clip", "death", "exclude"))
  fact(sprintf("nf_ks_%s_%s", s, conv), p2(rat("karst_sparse_joint_balance", conv, s)))
# the largest relative change of KARST's error ratio between the readings, one and two steps
ks_change <- vapply(c("d1", "d2"), function(s) {
  v <- vapply(c("clip", "death", "exclude"), function(cv) rat("karst_sparse_joint_balance", cv, s), numeric(1))
  max(abs(v / v[["clip"]] - 1))
}, numeric(1))
fact("nf_ks_change_max", pct(max(ks_change)))
akm <- c("alfak_minobs5", "alfak_minobs10", "alfak_minobs20")
for (s in c("d1", "d2")) for (conv in c("clip", "death", "exclude")) {
  v <- vapply(akm, function(m) rat(m, conv, s), numeric(1))
  fact(sprintf("nf_ak_%s_%s", s, conv), sprintf("%.1f–%.1f", min(v), max(v)))
}
wide <- reshape(pool[c("method", "convention", "wavelength_class", "stratum", "ratio", "spearman")],
                idvar = c("method", "wavelength_class", "stratum"), timevar = "convention", direction = "wide")
o <- wide[wide$wavelength_class != "w0.2", ]
fact("nf_other_change", sprintf("%.3f", max(abs(c(o$ratio.death - o$ratio.clip, o$ratio.exclude - o$ratio.clip,
                                                  o$spearman.death - o$spearman.clip, o$spearman.exclude - o$spearman.clip)),
                                            na.rm = TRUE)))
w2 <- wide[wide$wavelength_class == "w0.2", ]
fact("nf_spearman_change", sprintf("%.3f", max(abs(c(w2$spearman.death - w2$spearman.clip, w2$spearman.exclude - w2$spearman.clip)),
                                             na.rm = TRUE)))

px <- readRDS(file.path(notes_dir, "paired_experiment.rds"))
pid <- do.call(rbind, lapply(px, `[[`, "id"))
pds <- do.call(rbind, lapply(px, function(o) cbind(o$id, o$ds)))
ppop <- do.call(rbind, lapply(px, function(o) cbind(o$id, o$pop)))
fact("nf_runs", nrow(pid))
fact("nf_died_02", i0(stats::median(pid$died_total[pid$wavelength == 0.2])))
fact("nf_died_04_max", max(pid$died_total[pid$wavelength == 0.4]))
fact("nf_died_04_runs", sprintf("%d of %d", sum(pid$died_total[pid$wavelength == 0.4] > 0), sum(pid$wavelength == 0.4)))
# the datasets under the two rules: at wavelength >= 0.4 the page says every core
# dataset is identical; at 0.2 a dataset is identical, a redraw of the same population
# (the true population at t1 moved by a total variation of 0.5 or less) or one whose
# population took another course
core <- !grepl("^turned", pds$scenario)
core_hi <- pds[pds$wavelength >= 0.4 & core, ]
if (!all(core_hi$counts_identical)) stop("core datasets differ between the rules at wavelength >= 0.4: update the page text")
fact("nf_ident_core_hi", sprintf("%s of %s", i0(sum(core_hi$counts_identical)), i0(nrow(core_hi))))
turned_hi <- pds[pds$wavelength >= 0.4 & !core, ]
fact("nf_ident_turned_hi", sprintf("%s of %s", i0(sum(turned_hi$counts_identical)), i0(nrow(turned_hi))))
core02 <- pds[pds$wavelength == 0.2 & core, ]
redraw <- !core02$counts_identical & core02$tv_truth_t1 <= 0.5
moved <- !core02$counts_identical & core02$tv_truth_t1 > 0.5
fact("nf_ident_02", sprintf("%s of %s", i0(sum(core02$counts_identical)), i0(nrow(core02))))
fact("nf_redraw_02", i0(sum(redraw)))
fact("nf_cells_med", i0(stats::median(core02$cells_differing[redraw])))
fact("nf_cells_max", i0(max(core02$cells_differing[redraw])))
fact("nf_redraw_tv_max", sprintf("%.2f", max(core02$tv_truth_t1[redraw])))
fact("nf_moved_02", i0(sum(moved)))
fact("nf_moved_traj_02", nrow(unique(core02[moved, c("landscape_id", "patient")])))
fact("nf_tv_02", sci(signif(stats::median(ppop$tv_rules[ppop$wavelength == 0.2]), 1)))
