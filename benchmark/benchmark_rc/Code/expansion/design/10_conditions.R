# Part E, step E3: the design tables of the expansion (PLAN_E.md section 3,
# E3). Written once, before any population is simulated; append-only with
# respect to the review round (new ids, new seed ranges, no existing table or
# file is touched).
#
#   Rscript expansion/design/10_conditions.R [--force]      (cwd ROUND_HOME)
#
# Writes BENCH_HOME/Results/expansion/design/ (outside the review round's
# data/sim/design, whose own design step refuses a non-empty folder), staged
# in a temporary folder and renamed into place only after every check passed;
# --force (only while no expansion population exists) replaces the whole
# folder, including landscape objects built from an earlier design:
#   conditions.tsv       the 49 conditions per generator (Experiment A 45, B 4)
#   bases.tsv            one row per base landscape: family, level, replicate,
#                        split (explore 1-15 / sealed 501-515), seeds (570)
#   landscapes.tsv       one row per base landscape x strength (1,470)
#   trajectories.tsv     one row per generator x landscape (2,940)
#   record_days.txt      the record days of every trajectory (E4)
#   design_meta.tsv      counts, seed ranges, rule texts (+ design_meta.tsv.prov.tsv)
# The landscape objects are built by the next step (20_landscapes.R), from
# these rows, with the E1 constructors.
#
# Seeds (append-only; the review round uses 910001-945xxx and offsets of up
# to +134,000 on its dataset seeds, i.e. below 1,100,000; families' GRF
# targets use 20261201 + i):
#   base landscapes: 3,000,000 + 10 x base index (offsets +1 ... +9 are the
#     constructors' internal streams)
#   ABM: 3,500,000 + 10 x base index, the same for both generators (their
#     random number generators differ) and for the four strengths of a base
#     of A, E, D, P, T, so strengths are compared on common random numbers
#   observation sampling (E5): identity-keyed (rc_seed_of of trajectory, day and depth)
#
# Native GRF (Tao, 2026-12-03): drawn independently per wavelength exactly as
# U0 (rv_landscape_new("G", w, seed), founder fitness > 0.4 at that
# wavelength), so each wavelength has its own 30 bases. Shared centroids were
# dropped: with the same centroids the four wavelengths give unrelated
# landscapes (one-step-effect correlation ~0), and passing the founder rule at
# all four selects about 1 in 18,500 of the draws that pass at 0.8.
#
# Split: all strengths, generators, schedules and cutoffs of a base landscape
# are on the side of its base (replicates 1-15 explore, 501-515 sealed).
# The review round's U2 sealed landscapes (L501-L515) are untouched and not
# used here (DECISIONS.md 2026-12-03 13:11: sealed split intact).
args <- commandArgs(trailingOnly = TRUE)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
home <- P$home
final <- P$design
if (length(list.files(file.path(P$populations, c("abm_alfak", "abm_karst")), pattern = "[.]rds$", recursive = TRUE)))
  stop("Expansion populations exist: the design is frozen.", call. = FALSE)
if (dir.exists(final) && length(list.files(final)) && !("--force" %in% args))
  stop("The expansion design exists; use --force to rewrite it.", call. = FALSE)
out <- paste0(final, ".staging", Sys.getpid())
unlink(out, recursive = TRUE)
dir.create(out, recursive = TRUE)
tsv <- function(x, name) ex_write_tsv(x, file.path(out, name))
tag <- function(x) gsub(".", "p", as.character(x), fixed = TRUE)

N_EXPLORE <- 15L
N_SEALED <- 15L
WAVELENGTHS <- c("0.2", "0.4", "0.8", "1.6")
replicates <- c(seq_len(N_EXPLORE), 500L + seq_len(N_SEALED))
split_of <- function(r) ifelse(r > 500L, "sealed", "explore")

# --- conditions ---------------------------------------------------------------
# Experiment A: 4 native GRF + 5 families x 2 levels x 4 strengths + 1 flat = 45
# Experiment B: discrete multistate NK (1 or 4 neighbours) and limiting-subunit
# dosage saturation (disjoint or shared sources) = 4, no reference wavelength
fam_levels <- list(A = c("3", "8"), E = c("10", "40"), D = c("weak", "strong"),
                   P = c("near", "far"), T = c("4", "12"))
crow <- function(experiment, family, level, strength, wavelength, reference, constructor, id)
  data.frame(condition_id = id, experiment = experiment, family = family, level = level, strength = strength,
             wavelength = wavelength, reference_grf_wavelength = reference, constructor = constructor,
             n_explore = N_EXPLORE, n_sealed = N_SEALED, stringsAsFactors = FALSE)
cond <- list()
for (w in WAVELENGTHS) cond[[length(cond) + 1L]] <-
  crow("A", "G", w, w, w, "", "rv_landscape_new(\"G\", wavelength, seed)", paste0("G-w", tag(w)))
for (f in names(fam_levels)) for (l in fam_levels[[f]]) for (w in WAVELENGTHS) cond[[length(cond) + 1L]] <-
  crow("A", f, l, w, "", w, "rv_landscape_at_strength(family, level, seed, targets_4w, wavelength)",
       sprintf("%s-%s-r%s", f, l, tag(w)))
cond[[length(cond) + 1L]] <- crow("A", "N", "flat", "", "", "", "rv_landscape_new(\"N\", \"flat\", seed, targets_0.8)", "N-flat")
for (fl in list(c("K", "k1"), c("K", "k4"), c("S", "disjoint"), c("S", "shared"))) cond[[length(cond) + 1L]] <-
  crow("B", fl[1], fl[2], "", "", "", sprintf("rv_landscape_new(\"%s\", level, seed, params = %s)", fl[1],
       if (fl[1] == "K") "params/nk.tsv" else "params/subunit.tsv"), paste0(fl[1], "-", fl[2]))
cond <- do.call(rbind, cond)
stopifnot(sum(cond$experiment == "A") == 45L, sum(cond$experiment == "B") == 4L, !anyDuplicated(cond$condition_id))

# --- base landscapes ----------------------------------------------------------
# One base per family x level x replicate (GRF: level = wavelength, one base
# per wavelength and replicate; A, E, D, P, T: one base for the four
# strengths). Order fixes the base index and the seeds.
groups <- rbind(data.frame(family = "G", level = WAVELENGTHS),
                do.call(rbind, lapply(names(fam_levels), function(f) data.frame(family = f, level = fam_levels[[f]]))),
                data.frame(family = "N", level = "flat"),
                data.frame(family = c("K", "K", "S", "S"), level = c("k1", "k4", "disjoint", "shared")))
bases <- do.call(rbind, lapply(seq_len(nrow(groups)), function(g)
  data.frame(family = groups$family[g], level = groups$level[g], replicate = replicates,
             split = split_of(replicates), stringsAsFactors = FALSE)))
bases$base_index <- seq_len(nrow(bases))
bases$base_id <- ifelse(bases$family == "G", sprintf("G-w%s__B%03d", tag(bases$level), bases$replicate),
                        sprintf("%s-%s__B%03d", bases$family, bases$level, bases$replicate))
bases$base_seed <- 3000000L + 10L * bases$base_index
bases$abm_seed <- 3500000L + 10L * bases$base_index

# --- landscapes (base x strength) ---------------------------------------------
lrows <- list()
for (i in seq_len(nrow(cond))) {
  cd <- cond[i, ]
  b <- bases[bases$family == cd$family & bases$level == cd$level, ]
  lrows[[i]] <- data.frame(landscape_id = paste0(cd$condition_id, "__B", sprintf("%03d", b$replicate)),
                           condition_id = cd$condition_id, experiment = cd$experiment, base_id = b$base_id,
                           family = cd$family, level = cd$level, strength = cd$strength,
                           wavelength = cd$wavelength, reference_grf_wavelength = cd$reference_grf_wavelength,
                           replicate = b$replicate, split = b$split, landscape_seed = b$base_seed,
                           abm_seed = b$abm_seed, stringsAsFactors = FALSE)
}
land <- do.call(rbind, lrows)

# --- record days (E4) ---------------------------------------------------------
# the six core designs of U2-U4 (start days 60 and 1,440) and their forecast
# days; every 20 days to day 200; days 820-1,000 every 20 days; every 100
# days to day 1,000; days 1,020-1,200 every 20 days, 1,300 and 1,400. The
# day-120 bridge (paper design) uses passage records,
# kept to day 300 as in U0.
core <- unlist(lapply(c(60, 1440), function(s) c(
  s + c(0, 42), s + 6 * 0:7, s + c(0, 336), s + 42 + c(42, 126), s + 336 + c(42, 126))))
# follow-up after the old and long series (both end at day 1,000): every 20 days to
# day 1,200, then 1,300 and 1,400, so their forecasts have targets 20-400 days ahead, as
# the young series has (stage-1 audit of E5-E8, 2026-12-03; plan section 5: confirm
# enough follow-up after late cutoffs)
record_days <- sort(unique(c(core, seq(20, 200, by = 20), seq(820, 1000, by = 20), seq(100, 1000, by = 100),
                             seq(1020, 1200, by = 20), 1300, 1400)))
end_day <- max(record_days)
writeLines(as.character(record_days), file.path(out, "record_days.txt"))

# --- trajectories (generator x landscape) -------------------------------------
traj <- do.call(rbind, lapply(c("abm_alfak", "abm_karst"), function(sim)
  data.frame(simulator = sim, landscape_id = land$landscape_id, condition_id = land$condition_id,
             base_id = land$base_id, set = paste0("E", land$experiment), split = land$split,
             rate_condition = "r1", beta = 5e-5, beta_chr = "", abm_seed = land$abm_seed,
             end_day = end_day, passages_until = 300, record_days = "expansion", stringsAsFactors = FALSE)))
traj$trajectory_id <- sprintf("%s__%s__%s", traj$simulator, traj$landscape_id, traj$rate_condition)

# --- checks ---------------------------------------------------------------------
stopifnot(
  nrow(bases) == 19L * length(replicates),                       # 19 base groups x 30 = 570
  nrow(land) == (4L * 30L) + (40L * 30L) + 30L + (4L * 30L),     # 1,470
  nrow(traj) == 2L * nrow(land),                                  # 2,940
  !anyDuplicated(bases$base_id), !anyDuplicated(land$landscape_id), !anyDuplicated(traj$trajectory_id),
  !anyDuplicated(bases$base_seed), !anyDuplicated(bases$abm_seed),
  all(bases$base_seed >= 3000000L & bases$base_seed < 3500000L), all(bases$abm_seed >= 3500000L & bases$abm_seed < 4000000L),
  # internal streams seed+0..+9 of one base never reach another base's seed
  all(diff(sort(bases$base_seed)) >= 10L),
  # a GRF landscape is its base (one wavelength per base)
  all(land$landscape_id[land$family == "G"] == land$base_id[land$family == "G"]),
  # one side of the split per base
  all(tapply(land$split, land$base_id, function(s) length(unique(s))) == 1L),
  all(table(land$condition_id, land$split)[, "explore"] == N_EXPLORE),
  all(table(land$condition_id, land$split)[, "sealed"] == N_SEALED),
  length(unique(land$condition_id)) == 49L, grepl("__B[0-9]{3}$", land$landscape_id))
# no id or seed of the review round's design: by construction (its seeds are
# below 1,100,000, sim/design/10_design.R and 11_design_low_rate.R), and
# checked against its tables when they exist (recorded in design_meta.tsv)
review <- file.path(home, "data", "sim", "design")
review_checked <- character(0)
for (f in c(file.path(review, "landscapes.tsv"), file.path(review, "low_rate", "landscapes.tsv"))) {
  if (!file.exists(f)) next
  review_checked <- c(review_checked, sub(paste0(home, "/"), "", f, fixed = TRUE))
  old <- utils::read.delim(f, stringsAsFactors = FALSE)
  stopifnot(!any(land$landscape_id %in% old$landscape_id), !any(bases$base_seed %in% old$landscape_seed))
}
for (f in c(file.path(review, "trajectories.tsv"), file.path(review, "low_rate", "trajectories.tsv"))) {
  if (!file.exists(f)) next
  review_checked <- c(review_checked, sub(paste0(home, "/"), "", f, fixed = TRUE))
  old <- utils::read.delim(f, stringsAsFactors = FALSE, colClasses = c(beta_chr = "character"))
  stopifnot(!any(traj$trajectory_id %in% old$trajectory_id), !any(traj$abm_seed %in% old$abm_seed))
}

tsv(cond, "conditions.tsv")
tsv(bases, "bases.tsv")
tsv(land, "landscapes.tsv")
tsv(traj, "trajectories.tsv")
meta <- data.frame(
  item = c("conditions", "conditions_A", "conditions_B", "base_landscapes", "landscapes", "trajectories",
           "record_days", "end_day", "seed_base_landscapes", "seed_abm", "seed_observations", "grf_rule", "split_rule",
           "review_tables_checked"),
  value = c(nrow(cond), sum(cond$experiment == "A"), sum(cond$experiment == "B"), nrow(bases), nrow(land), nrow(traj),
            length(record_days), end_day, "3000000 + 10 x base_index", "3500000 + 10 x base_index",
            "identity-keyed: rc_seed_of(expansion_obs|trajectory|day|depth) (schedules/20_observations.R)",
            "independent draw per wavelength as U0 (founder fitness > 0.4 at that wavelength); Tao 2026-12-03",
            "replicates 1-15 explore, 501-515 sealed; a base's strengths, generators, schedules and cutoffs share its side",
            if (length(review_checked)) paste(review_checked, collapse = "; ") else
              "none (review design not generated yet; seed ranges disjoint by construction)"),
  stringsAsFactors = FALSE)
tsv(meta, "design_meta.tsv")
ex_prov(file.path(out, "design_meta.tsv"))
# everything checked: replace the design folder (an earlier one only with --force)
if (dir.exists(final)) unlink(final, recursive = TRUE)
if (!file.rename(out, final)) stop("could not move ", out, " to ", final, call. = FALSE)
cat(sprintf("conditions %d (A %d, B %d), bases %d, landscapes %d, trajectories %d; record days %d to day %d\n",
            nrow(cond), sum(cond$experiment == "A"), sum(cond$experiment == "B"), nrow(bases), nrow(land), nrow(traj),
            length(record_days), end_day))
