# Design of the simulation sets U0-U4 of round review_2026_12 (PLAN.md,
# section 6; sim/README.md). Writes, once and before any fit, the tables every
# later step reads:
#
#   data/sim/design/family_targets.tsv  founder fitness and one-step spread of
#                                       GRF at wavelength 0.8 (families A, E, D, N
#                                       are scaled to them)
#   data/sim/design/landscapes.tsv      one row per landscape: set, family, level,
#                                       split (explore / sealed), seeds
#   data/sim/design/landscapes/<id>.rds the landscape itself
#   data/sim/design/trajectories.tsv    one row per simulator x landscape x rate
#                                       condition: what to simulate and record
#   data/sim/design/designs.tsv         one row per sampling design: time points,
#                                       cells, bottleneck, forecast days
#   data/sim/design/datasets.tsv        one row per dataset (trajectory x design)
#
#   Rscript sim/design/10_design.R [--force]
#
# Refuses to overwrite existing tables unless --force is given, and never
# after any fit exists (fits/ not empty).
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
out <- file.path(home, "data", "sim", "design")
# benchmark_rc: the guards look at this script's own outputs and at the
# simulation fits (fits/U0 ... fits/U4) only; the real-data fits of WP2/WP3
# (fits/salehi, fits/curtis) do not freeze the simulation design.
own <- file.path(out, c("family_targets.tsv", "landscapes.tsv", "designs.tsv", "trajectories.tsv", "datasets.tsv",
                        "record_days.txt", "landscapes"))
if (any(file.exists(own)) && !("--force" %in% args))
  stop("The design exists; use --force to rewrite it.", call. = FALSE)
if (length(list.files(file.path(home, "fits", paste0("U", 0:4)), recursive = TRUE)))
  stop("Simulation fits exist: the design is frozen.", call. = FALSE)
dir.create(file.path(out, "landscapes"), recursive = TRUE, showWarnings = FALSE)
rv_load_simulators()
tsv <- function(x, name) utils::write.table(x, file.path(out, name), sep = "\t", quote = FALSE, row.names = FALSE)
days_str <- function(x) paste(x, collapse = ";")

# --- targets ---------------------------------------------------------------
targets <- rv_family_targets(n = 200L, wavelength = 0.8, seed = 20261201L)
tsv(targets, "family_targets.tsv")

# --- landscapes --------------------------------------------------------------
# Seeds: landscape seed 910000 + global index; trajectory (ABM) seed
# 920000 + 10 * global index + rate condition. Both simulators use the same
# seed numbers (their random number generators differ).
lrows <- list()
add_land <- function(set, family, level, n, split) {
  for (i in seq_len(n)) lrows[[length(lrows) + 1L]] <<- data.frame(
    set = set, family = family, level = as.character(level), split = split, stringsAsFactors = FALSE)
}
for (w in c(0.2, 0.4, 0.8, 1.6)) add_land("U0", "G", w, 25L, "explore")
for (fl in list(c("A", "3"), c("A", "8"), c("E", "10"), c("E", "40"), c("D", "weak"), c("D", "strong"))) {
  add_land("U2", fl[1], fl[2], 15L, "explore")
}
for (fl in list(c("A", "3"), c("A", "8"), c("E", "10"), c("E", "40"), c("D", "weak"), c("D", "strong"))) {
  add_land("U2", fl[1], fl[2], 15L, "sealed")
}
add_land("U4", "N", "flat", 15L, "explore")
land <- do.call(rbind, lrows)
land$index <- seq_len(nrow(land))
land$landscape_seed <- 910000L + land$index
level_tag <- function(f, l) if (f == "G") paste0("w", sub(".", "p", l, fixed = TRUE)) else l
land$landscape_id <- sprintf("%s-%s__L%03d", land$family, mapply(level_tag, land$family, land$level),
                             stats::ave(land$index, land$set, land$family, land$level, land$split, FUN = seq_along) +
                               ifelse(land$split == "sealed", 500L, 0L))
for (i in seq_len(nrow(land))) {
  x <- rv_landscape_new(land$family[i], land$level[i], land$landscape_seed[i], targets)
  x$landscape_id <- land$landscape_id[i]
  land$founder_fitness[i] <- rv_fitness(x, matrix(rep(2L, 22), nrow = 1L))
  land$one_step_sd[i] <- rv_one_step_sd(x)
  saveRDS(x, file.path(out, "landscapes", paste0(land$landscape_id[i], ".rds")))
}
tsv(land, "landscapes.tsv")

# --- designs -----------------------------------------------------------------
drows <- list()
add_design <- function(set, design, days, cells, source = "day", bottleneck = 0L, forecast = integer(0),
                       paper_window = NA, paper_ends = NA) {
  drows[[length(drows) + 1L]] <<- data.frame(
    set = set, design = design, source = source, days = days_str(days), n_timepoints = length(days),
    first_day = if (length(days)) min(days) else NA, last_day = if (length(days)) max(days) else NA,
    cells = days_str(cells), bottleneck = bottleneck, forecast_days = days_str(forecast),
    paper_window = paper_window, paper_ends = paper_ends, stringsAsFactors = FALSE)
}
# U0, the paper's design: the last 2, 4 or 8 passages before day 120, all of
# them or the first and the last; 1,000 cells per passage record; forecasts
# against the later passage records (days filled per trajectory).
for (d in list(c(2, 1), c(4, 1), c(8, 1), c(4, 0), c(8, 0))) {
  add_design("U0", sprintf("P-w%d_%s", d[1], if (d[2] == 1) "ends" else "all"), integer(0), 1000L,
             source = "passage", paper_window = d[1], paper_ends = d[2] == 1)
}
# U0, the own benchmark's eight core designs from day 1,440
own <- data.frame(name = c("very_sparse_50_50_180d", "sparse_200_200_180d", "sparse_200_200_360d",
                           "typical_500_700_360d", "unbalanced_100_3000_360d", "unbalanced_3000_100_360d",
                           "long_500_700_1080d", "bottleneck_500_700_360d"),
                  c0 = c(50, 200, 200, 500, 100, 3000, 500, 500), c1 = c(50, 200, 200, 700, 3000, 100, 700, 700),
                  interval = c(180, 180, 360, 360, 360, 360, 1080, 360), bottleneck = c(0, 0, 0, 0, 0, 0, 0, 200))
for (i in seq_len(nrow(own))) {
  t1 <- 1440 + own$interval[i]
  fc <- t1 + c(60, 180, 360)
  add_design("U0", paste0("O-", own$name[i]), c(1440, t1), c(own$c0[i], own$c1[i]),
             bottleneck = own$bottleneck[i], forecast = fc[fc <= 2520])
}
# U1: sampling design against dynamics, six start days x twelve variants
for (s in c(60, 120, 240, 480, 960, 1440)) {
  v <- list(
    N2 = list(s + c(0, 126), 1000), N4 = list(s + 42 * 0:3, 1000), N8 = list(s + 18 * 0:7, 1000),
    S2 = list(s + c(0, 18), 1000), S4 = list(s + 18 * 0:3, 1000),
    P4short = list(s + 6 * 0:3, 1000), P4long = list(s + 60 * 0:3, 1000),
    C2 = list(s + c(0, 126), 200), C4 = list(s + 42 * 0:3, 200), C8 = list(s + 18 * 0:7, 200),
    T4 = list(s + 42 * 0:3, 500), T8 = list(s + 18 * 0:7, 250))
  for (nm in names(v)) {
    days <- v[[nm]][[1]]
    add_design("U1", sprintf("D-s%04d-%s", s, nm), days, rep(v[[nm]][[2]], length(days)),
               forecast = max(days) + c(12, 42, 84, 180))
  }
}
# U2-U4: six core designs
for (st in c("U2", "U3", "U4")) {
  for (s in c(60, 1440)) {
    add_design(st, sprintf("C-s%04d-n2g42", s), s + c(0, 42), c(1000, 1000), forecast = s + 42 + c(42, 126))
    add_design(st, sprintf("C-s%04d-n8g6", s), s + 6 * 0:7, rep(1000, 8), forecast = s + 42 + c(42, 126))
    add_design(st, sprintf("C-s%04d-n2g336", s), s + c(0, 336), c(1000, 1000), forecast = s + 336 + c(42, 126))
  }
}
designs <- do.call(rbind, drows)
tsv(designs, "designs.tsv")

# --- trajectories ---------------------------------------------------------------
# Rate conditions of U3 (on U0's wavelength-0.8 landscapes L001-L015):
#   r1 uniform 5e-5 (= U0's trajectories), r2 uniform 2e-4,
#   r3 proportional to chromosome length, mean 5e-5, r4 the same, mean 2e-4.
len <- rv_chromosome_length_mb()
rate_conditions <- data.frame(rate_condition = c("r1", "r2", "r3", "r4"), beta = c(5e-5, 2e-4, 5e-5, 2e-4),
                              per_chromosome = c(FALSE, FALSE, TRUE, TRUE))
all_days <- sort(unique(c(seq(30, 2520, by = 30),
                          unlist(lapply(strsplit(designs$days[nzchar(designs$days)], ";"), as.numeric)),
                          unlist(lapply(strsplit(designs$forecast_days[nzchar(designs$forecast_days)], ";"), as.numeric)))))
all_days <- all_days[all_days > 0 & all_days <= 2520]
trows <- list()
for (sim in c("abm_alfak", "abm_karst")) {
  for (i in seq_len(nrow(land))) {
    conds <- if (land$set[i] == "U0" && land$level[i] == "0.8" &&
                 as.integer(sub(".*__L", "", land$landscape_id[i])) <= 15L) rate_conditions$rate_condition else "r1"
    for (rc in conds) {
      r <- rate_conditions[rate_conditions$rate_condition == rc, ]
      trows[[length(trows) + 1L]] <- data.frame(
        simulator = sim, landscape_id = land$landscape_id[i], set = land$set[i], rate_condition = rc,
        beta = r$beta, beta_chr = if (r$per_chromosome) days_str(signif(r$beta * len / mean(len), 6)) else "",
        abm_seed = 920000L + 10L * land$index[i] + match(rc, rate_conditions$rate_condition),
        end_day = 2520, passages_until = 300, record_days = "grid30+designs", stringsAsFactors = FALSE)
    }
  }
}
traj <- do.call(rbind, trows)
traj$trajectory_id <- sprintf("%s__%s__%s", traj$simulator, traj$landscape_id, traj$rate_condition)
tsv(traj, "trajectories.tsv")
writeLines(as.character(all_days), file.path(out, "record_days.txt"))

# --- datasets ---------------------------------------------------------------
lnum <- function(id) as.integer(sub(".*__L", "", id))
u1_land <- land$landscape_id[land$set == "U0" & land$level %in% c("0.4", "0.8", "1.6") & lnum(land$landscape_id) <= 10L]
u3_land <- land$landscape_id[land$set == "U0" & land$level == "0.8" & lnum(land$landscape_id) <= 15L]
srows <- list()
for (j in seq_len(nrow(traj))) {
  t <- traj[j, ]
  sets <- character(0)
  if (t$set == "U0" && t$rate_condition == "r1") sets <- "U0"
  if (t$landscape_id %in% u1_land && t$rate_condition == "r1") sets <- c(sets, "U1")
  if (t$landscape_id %in% u3_land) sets <- c(sets, "U3")
  if (t$set %in% c("U2", "U4")) sets <- c(sets, t$set)
  for (st in sets) {
    d <- designs[designs$set == st, ]
    srows[[length(srows) + 1L]] <- data.frame(trajectory_id = t$trajectory_id, simulator = t$simulator,
                                              landscape_id = t$landscape_id, rate_condition = t$rate_condition,
                                              set = st, design = d$design, stringsAsFactors = FALSE)
  }
}
ds <- do.call(rbind, srows)
ds$dataset_id <- sprintf("%s__%s__%s__%s__%s", ds$simulator, ds$set, ds$landscape_id, ds$rate_condition, ds$design)
ds$pair_id <- sub("^[^_]+_[^_]+__", "", ds$dataset_id)
ds$dataset_seed <- 930000L + match(ds$pair_id, unique(ds$pair_id))
ds$split <- land$split[match(ds$landscape_id, land$landscape_id)]
tsv(ds, "datasets.tsv")
cat(sprintf("landscapes %d, trajectories %d, designs %d, datasets %d (%s)\n", nrow(land), nrow(traj),
            nrow(designs), nrow(ds), paste(names(table(ds$set)), table(ds$set), collapse = ", ")))
print(targets)
