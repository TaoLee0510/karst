# The fit configurations of step 1 (PLAN_Ver4 section 6, the variant table) and the arguments
# each one passes to karst::fit_sparse_joint(). One place defines the names, so that a rename
# by W1.1 is one edit here (the final names come from STUDY/log/W1.1.md).
#
# A configuration = a base (A0 or A1) + zero or more variants.
#   A0   KARST default as the benchmark calls it: initial_state = "balance"
#   A1   A0 + driver_chromosomes = the data set's driver chromosome ("driver known", driver data sets)
# The oracles need the truth of the data set:
#   B2   history = the first time point's day since the founder (timing b and its controls)
#   B7   initial_prior_override from the true frequencies at the first time point (G0 condition C7)
#   D1   birth_rate = the true cell-weighted mean rate of the majors
#   C1   driver_step = the data set's driver (chromosome, reference, direction)
# E1 is prediction only (no fit): it needs no task; it is applied to the stored A0/A1 fits.
#
# The arguments of the variants that need a patch (B4, B7, B8, C1, C2, E3, F1) are W1.1's
# names (briefs/W1.1.md); the others are arguments that karst db9893c already has.

# ---- W1.1's argument names (one place) --------------------------------------

bp_driver_step_arg <- function(driver) {
  # W1.1: "A list (chromosome, reference copy number, direction)". Element names as in W1.1's
  # brief; the main session forwards any change.
  list(chromosome = as.integer(driver$chr[[1L]]), reference = as.integer(driver$ref[[1L]]),
       direction = as.integer(driver$dir[[1L]]))
}

# E2 (larger domain) was dropped by Tao at 2026-12-05 13:59: no E2 variant, no `domain` argument in any task.

# ---- Oracle arguments from the truth -----------------------------------------

# Majors as karst's sparse_joint_major() picks them: at least `major_frequency` of the cells at any
# time point and at least `major_count` cells over all time points.
bp_majors <- function(counts, major_frequency = 0.01, major_count = 3) {
  share <- sweep(counts, 2L, colSums(counts), "/")
  rowSums(counts) >= major_count & apply(share, 1L, max) >= major_frequency
}

# D1: the true cell-weighted mean rate of the majors. Rate = nodes$truth_rate (background x driver,
# the effective growth rate the counts follow); weight = count at the first + count at the second
# time point (as C5 weights the recovery). Stops if there is no major with a rate.
bp_true_major_rate <- function(dataset) {
  counts <- dataset$counts
  major <- bp_majors(counts)
  total <- rowSums(counts)
  rate <- dataset$nodes$truth_rate[match(rownames(counts), dataset$nodes$karyotype)]
  use <- major & is.finite(rate)
  if (!any(use)) stop("Data set ", dataset$dataset_id, " has no major with a true rate.", call. = FALSE)
  sum(rate[use] * total[use]) / sum(total[use])
}

# B7: the data frame (karyotype, mean, sd) of the true initial abundances. A state present in the
# true population at the first time point gets mean log(true frequency x depth at the first time
# point) and sd 0.1; a state absent from it is not listed (it keeps its default prior).
# The depth is the first column's total in the data set's counts.
bp_b7_frame <- function(dataset) {
  frequency <- dataset$truth$frequency_t0
  if (is.null(frequency) || !length(frequency)) stop("Data set ", dataset$dataset_id, " has no true frequencies at the first time point.", call. = FALSE)
  frequency <- frequency[frequency > 0]
  depth <- sum(dataset$counts[, 1L])
  out <- data.frame(karyotype = names(frequency), mean = log(as.numeric(frequency) * depth), sd = 0.1, stringsAsFactors = FALSE)
  out <- out[order(out$karyotype, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# B7b (Tao, 2026-12-05 15:04, option ii of W1.4a A1): the full initial-state oracle. The frame is B7's (every state present in the true population at the
# first time point, mean log(true frequency x cells sampled at t0), sd 0.1) plus EVERY DOMAIN STATE ABSENT from that population, at mean
# log(0.5 x cells sampled at t0 / N_t0), sd 1 (N_t0 = the true population size in cells at the first time point).
#  * N_t0: the driver study's simulator output: the daily trace `cells` of the data set's own run (results/step0/trace/<landscape>_<timing>_<arm>.rds, absolute
#    day = t0_day; a control uses its A0 run). It is read where the task table is built (the HPC does not have the traces) and stored in the task row
#    (`oracle_param`). It is checked against the data set: frequency_t0 x N_t0 must be whole numbers (a population of integer counts).
#  * The domain: exactly as the A0/A1 fit builds it: karst's sparse_joint_domain(counts, 0.01, 3, 5000, 1, 8, NULL) with fit_sparse_joint()'s defaults and
#    the benchmark call's min_cn 1, max_cn 8; the same function of the library in use (lib_bp) at table time and at run time (the frame's hash is checked).
bp_true_population_size <- function(dataset, drv = bp_drv_dir()) {
  f <- file.path(drv, "results", "step0", "trace", sprintf("%s_%s_%s.rds", dataset$landscape_id, dataset$timing, dataset$arm))
  if (!file.exists(f)) stop("No simulator trace for ", dataset$dataset_id, ": ", f, call. = FALSE)
  tr <- readRDS(f)
  n <- tr$cells[tr$day == dataset$t0_day]
  if (length(n) != 1L || !is.finite(n)) stop("The trace has no single population size on day ", dataset$t0_day, " for ", dataset$dataset_id, call. = FALSE)
  x <- dataset$truth$frequency_t0 * n
  if (any(abs(x - round(x)) > 1e-6 * pmax(1, x))) stop("frequency_t0 x N_t0 is not whole numbers for ", dataset$dataset_id, " (N_t0 ", n, ")", call. = FALSE)
  as.numeric(n)
}
bp_b7b_domain <- function(dataset) {
  counts <- dataset$counts; storage.mode(counts) <- "integer"
  utils::getFromNamespace("sparse_joint_domain", "karst")(counts, 0.01, 3, 5000, 1L, 8L, NULL)$labels
}
# The sd of the absent domain states is ONE parameter (Tao's decision on the conditioning issue may change it): bp_b7b_sd_absent(), default 1, or the
# environment variable BP_B7B_SD when the oracle frames are written (scripts/bp_make_tasks.R). The frames are written on the Mac and read unchanged by the runner.
bp_b7b_sd_absent <- function() { v <- Sys.getenv("BP_B7B_SD", ""); if (nzchar(v)) as.numeric(v) else 1 }
bp_b7b_frame <- function(dataset, n_t0, sd_absent = bp_b7b_sd_absent()) {
  present <- bp_b7_frame(dataset)
  depth <- sum(dataset$counts[, 1L])
  absent <- setdiff(bp_b7b_domain(dataset), names(dataset$truth$frequency_t0)[dataset$truth$frequency_t0 > 0])
  out <- rbind(present, data.frame(karyotype = absent, mean = rep(log(0.5 * depth / n_t0), length(absent)), sd = rep(sd_absent, length(absent)), stringsAsFactors = FALSE))
  attr(out, "recipe") <- NULL
  out <- out[order(out$karyotype, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# ---- The variants ---------------------------------------------------------------

# Each variant: place, the sets it runs on, a condition on the data set, its arguments (a list, or
# a function of the data set) and an oracle marker ("" or "b7": the runner builds the frame).
#   sets    "tbd" (TB-D and its controls), "tbo" (TB-O development)
#   needs   "driver" (driver data sets only), "timing_b" (timing b and its controls)
bp_variant_defs <- function() {
  v <- function(id, place, args = list(), sets = c("tbd", "tbo"), needs = NULL, oracle = "", note = "") {
    list(id = id, place = place, args = args, sets = sets, needs = needs, oracle = oracle, note = note)
  }
  level <- function(k) list(initial_state = "free", initial_frequency = c(mean = log(10^-k), sd = 3))
  defs <- list(
    v("B1", "P1", function(ds) list(history = ds$interval), note = "history = interval"),
    v("B2", "P1", function(ds) list(history = ds$t0_day), sets = "tbd", needs = "timing_b",
      note = "true age at the first time point: days since the founder x birth_rate 1, in the unit of dt (days)"),
    v("B3", "P1", list(initial_state = "free"), note = "free initial state"),
    v("B4b", "P1", list(initial_centring = "none"), note = "no later-frequency centring, balance"),
    v("B4f", "P1", list(initial_state = "free", initial_centring = "none"), note = "no later-frequency centring, free"),
    v("B5_4", "P1", level(4), note = "never-seen level 1e-4 (free)"),
    v("B5_5", "P1", level(5), note = "never-seen level 1e-5 (free; equals B3 numerically)"),
    v("B5_6", "P1", level(6), note = "never-seen level 1e-6 (free)"),
    v("B5_7", "P1", level(7), note = "never-seen level 1e-7 (free)"),
    v("B6", "P1", list(balance_sd = 3), note = "balance SD 3"),
    v("B7", "P1", list(), sets = "tbd", oracle = "b7", note = "true initial abundances (oracle)"),
    v("B7b", "P1", list(), sets = "tbd", oracle = "b7b", note = "full initial-state oracle: B7 plus every absent domain state at log(0.5 x cells at t0 / N_t0), sd 1"),
    v("B8", "P1", list(history_combine = "average"), note = "history averaged over the candidates"),
    v("C1", "P4", function(ds) list(driver_step = bp_driver_step_arg(ds$driver)), sets = "tbd", needs = "driver",
      note = "step covariate for the driver chromosome (oracle)"),
    v("C2", "P4", list(chromosome_effect = "gain_loss"), note = "gain and loss slopes about the modal copy number"),
    v("D1", "P5", function(ds) list(birth_rate = bp_true_major_rate(ds)), sets = "tbd", note = "birth_rate = true weighted mean rate of the majors (oracle)"),
    v("D2", "P5", list(birth_rate_log_sd = 1), note = "birth_rate_log_sd 1"),
    v("E3", "P3", list(domain_observed = "residual"), note = "observed karyotypes outside the domain in the likelihood (reconstruction)"),
    v("F1", "P2", list(major_residual_scale = "separate"), note = "separate residual scale for the majors")
  )
  names(defs) <- vapply(defs, function(d) d$id, "")
  defs
}

# H1-H3 (descriptive; on A0 only): one argument at two values each.
bp_h_defs <- function() {
  h <- function(id, args, note) list(id = id, place = "H", args = args, sets = c("tbd", "tbo"), needs = NULL, oracle = "", note = note)
  defs <- list(
    h("H1a", list(shell_power = 0.5), "shell_power 0.5"), h("H1b", list(shell_power = 1.2), "shell_power 1.2"),
    h("H2a", list(shell_sd = 0.25), "shell_sd 0.25"), h("H2b", list(shell_sd = 1), "shell_sd 1"),
    h("H3a", list(initial_frequency = c(mean = log(1e-5), sd = 1)), "initial_frequency sd 1"),
    h("H3b", list(initial_frequency = c(mean = log(1e-5), sd = 5)), "initial_frequency sd 5"))
  names(defs) <- vapply(defs, function(d) d$id, "")
  defs
}

# On TB-O development only the variants that need no driver and no truth (brief W1.2).
bp_tbo_variants <- function() c("B1", "B3", "B4b", "B4f", "B5_4", "B5_5", "B5_6", "B5_7", "B6", "B8", "C2", "D2", "E3", "F1")

# X1-X3: A1 plus oracles (E1 is prediction only and not in the fit).
bp_x_defs <- function() list(X1 = c("B7b"), X2 = c("B7b", "C1"), X3 = c("B7b", "C1", "D1"))   # B7b in place of B7 since 2026-12-05 15:04

# ---- Configurations -----------------------------------------------------------

# All configurations: config_id, base, variants (comma-separated), kind.
#   A0, A1          the baselines
#   <V>.A0, <V>.A1  variant V on A0 or A1 (crossed; H only on A0)
#   X1-X3           A1 + oracles
bp_configs <- function() {
  vd <- bp_variant_defs(); hd <- bp_h_defs()
  rows <- list(data.frame(config_id = c("A0", "A1"), base = c("A0", "A1"), variants = "", kind = "base", stringsAsFactors = FALSE))
  for (b in c("A0", "A1")) {
    rows[[length(rows) + 1L]] <- data.frame(config_id = paste0(names(vd), ".", b), base = b, variants = names(vd), kind = "variant", stringsAsFactors = FALSE)
  }
  rows[[length(rows) + 1L]] <- data.frame(config_id = paste0(names(hd), ".A0"), base = "A0", variants = names(hd), kind = "H", stringsAsFactors = FALSE)
  x <- bp_x_defs()
  rows[[length(rows) + 1L]] <- data.frame(config_id = names(x), base = "A1", variants = vapply(x, paste, "", collapse = ","), kind = "X", stringsAsFactors = FALSE)
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  # The plan's labels (W1.3's requirement R8): variant = the plan's id, level = B4's setting, B5's level, H's value;
  # base_out = the chromosome prior of a crossed run (empty for A0, A1 and X1-X3).
  v <- sub("\\.A[01]$", "", out$config_id)
  out$variant <- v; out$level <- ""
  out$variant[grepl("^B4", v)] <- "B4"; out$level[v == "B4b"] <- "balance"; out$level[v == "B4f"] <- "free"
  out$variant[grepl("^B5_", v)] <- "B5"; out$level[grepl("^B5_", v)] <- paste0("1e-", sub("^B5_", "", v[grepl("^B5_", v)]))
  hv <- c(H1a = "0.5", H1b = "1.2", H2a = "0.25", H2b = "1", H3a = "1", H3b = "5")
  out$variant[v %in% names(hv)] <- substr(v[v %in% names(hv)], 1L, 2L); out$level[v %in% names(hv)] <- hv[v[v %in% names(hv)]]
  out$base_out <- ifelse(out$kind %in% c("variant", "H"), out$base, "")
  out
}

# Which configurations run on a data set. `meta` has role ("driver"/"control"), timing, set
# ("tbd", "tbo", "g1").
bp_config_applies <- function(cfg, set, role, timing) {
  vd <- c(bp_variant_defs(), bp_h_defs())
  driver <- identical(role, "driver")
  if (set == "g1") {
    return(cfg$config_id == "A0" | (cfg$config_id == "A1" & driver))
  }
  ids <- strsplit(cfg$variants, ",", fixed = TRUE)
  ok <- vapply(seq_len(nrow(cfg)), function(i) {
    base <- cfg$base[[i]]
    if (base == "A1" && !driver) return(FALSE)
    if (set == "tbo") {
      if (base != "A0") return(FALSE)
      if (cfg$kind[[i]] == "X") return(FALSE)
      if (cfg$kind[[i]] == "variant") return(all(ids[[i]] %in% bp_tbo_variants()))
      return(TRUE)   # A0 and H
    }
    for (id in ids[[i]]) {
      if (!nzchar(id)) next
      d <- vd[[id]]
      if (!(set %in% d$sets)) return(FALSE)
      if ("driver" %in% d$needs && !driver) return(FALSE)
      if ("timing_b" %in% d$needs && !identical(timing, "b")) return(FALSE)
    }
    TRUE
  }, logical(1))
  ok
}

# The arguments of one configuration on one data set: a list(args, oracle). `dataset` is the full
# data set (truth and nodes are read for the oracles). Conflicting arguments stop.
bp_config_args <- function(config_id, dataset, cfg = bp_configs()) {
  row <- cfg[cfg$config_id == config_id, , drop = FALSE]
  if (nrow(row) != 1L) stop("Unknown configuration: ", config_id, call. = FALSE)
  vd <- c(bp_variant_defs(), bp_h_defs())
  args <- list(initial_state = "balance")
  if (row$base == "A1") {
    if (!identical(dataset$role, "driver") || identical(dataset$driver$shape, "none") || !length(dataset$driver$chr)) {
      stop("Data set ", dataset$dataset_id, " has no driver: no \"driver known\" configuration.", call. = FALSE)
    }
    args$driver_chromosomes <- sort(as.integer(dataset$driver$chr))
  }
  oracle <- character()
  for (id in strsplit(row$variants, ",", fixed = TRUE)[[1L]]) {
    if (!nzchar(id)) next
    d <- vd[[id]]
    add <- if (is.function(d$args)) d$args(dataset) else d$args
    for (nm in names(add)) {
      if (nm %in% names(args) && !identical(nm, "initial_state")) stop("Configuration ", config_id, ": argument ", nm, " set twice.", call. = FALSE)
      args[[nm]] <- add[[nm]]
    }
    if (nzchar(d$oracle)) oracle <- c(oracle, d$oracle)
  }
  param <- if ("b7b" %in% oracle) bp_true_population_size(dataset) else NA_real_
  list(args = args, oracle = paste(sort(unique(oracle)), collapse = ","), oracle_param = param)
}

# The array (task table) a task belongs to.
bp_array_of <- function(set, config_id, kind) {
  if (set == "tbo") return("tbo")
  if (set == "g1") return("g1")
  if (kind == "variant" && grepl("^B7b\\.A[01]$", config_id)) return("tbd_B7b")   # B7b has its own array (G1a fix G11): a later change of its frame touches only tbd_B7b and tbd_X
  switch(kind, base = "tbd_base", variant = if (grepl("\\.A1$", config_id)) "tbd_var_A1" else "tbd_var_A0",
         H = "tbd_H", X = "tbd_X", stop("bad kind"))
}

bp_arrays <- function() c("tbd_base", "tbd_var_A0", "tbd_var_A1", "tbd_B7b", "tbd_X", "tbd_H", "tbo", "g1")
