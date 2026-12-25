# Step 01 (RED, one job): denominators and the frozen input of every origin.
#   Rscript scripts/s01_inventory.R
# Main cohort: native two-point origins (TTR origins.tsv n_timepoints == 2) with an
# eligible main-window target (FD p1_salehi/rows.tsv, window main). Frozen landscape:
# the fitness file the historical forecasts used -- TTR's read order (TTR p1/fits/<id>
# if it exists, else OLD p1/fits/<id>/fitness_K.rds), checked against the TTR S-arm seed
# records (fitness_file, x0_hash). Per origin: ordered E, K rates (mean), N_const, C counts,
# the integer initial vector of align_abm_forecast() (C frequencies placed on ordered E,
# alfakR prepare_abm_initial_population(., 1e5)), target days, rate statistics.
# Panel (FD 1.1.4 snapshot): the 21 chosen origins, FD p1_alfak/{inputs,fits}.
# Future counts are not read. Output RUN_RESULTS/inventory/{frozen/<set>/<id>.rds, origins.rds, targets.rds}
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
rows <- utils::read.delim(file.path(run_code, "inputs", "fd_rows.tsv"), stringsAsFactors = FALSE)
orig <- utils::read.delim(file.path(ttr_results, "p1", "inventory", "origins.tsv"), stringsAsFactors = FALSE)
inp2 <- readRDS(file.path(ttr_results, "p1", "inventory", "inputs_two_point.rds"))
m <- rows[rows$window == "main" & rows$native_two_point, ]
stopifnot(nrow(m) == 159L)
ids <- sort(unique(m$traj_id))
prep <- function(E, x_counts) {
  x0 <- x_counts / sum(x_counts)
  init <- stats::setNames(numeric(length(E)), E); init[names(x0)] <- x0
  ip <- alfakR:::prepare_abm_initial_population(init, 1e5)
  v <- stats::setNames(numeric(length(E)), E); v[names(ip)] <- unlist(ip)
  list(init_list = ip, init_vec = v)
}
one <- function(id, set, fitness_file, x, days, source) {
  fz <- readRDS(fitness_file); E <- fz$E
  xc <- canon_counts(x[, ncol(x)], rownames(x))
  if (!all(names(xc) %in% E)) return(list(status = "start_outside_E"))
  pr <- prep(E, xc)
  K <- fz$mean; N <- fz$N_const
  wC <- xc / sum(xc); KC <- sum(wC * K[match(names(wC), E)])
  np <- K <= 0
  list(status = "ok", set = set, traj_id = id, source = source, E = E, rates_K = K, N_const = N, C_counts = xc,
       init_list = pr$init_list, init_vec = pr$init_vec, days = sort(unique(days)), beta = 5e-5, fitness_file = fitness_file,
       hashes = c(E = obj_hash(E), K = obj_hash(signif(K, 15)), N = obj_hash(signif(N, 15)), C = counts_hash(xc),
                  init = obj_hash(paste(names(pr$init_vec)[pr$init_vec > 0], pr$init_vec[pr$init_vec > 0]))),
       stats = c(nE = length(E), K_min = min(K), K_median = stats::median(K), K_max = max(K), K_nonpositive = sum(np),
                 C_mass_nonpositive = sum(wC[names(wC) %in% E[np]]), max_fdt = max(pmax(K, 0)) * 0.1, N_const = N,
                 K_C_weighted = KC, K_C_minus_N = KC - N, C_cells = sum(xc), init_total = sum(pr$init_vec),
                 init_types = sum(pr$init_vec > 0)))
}
res <- list(); orows <- list()
na_stats <- stats::setNames(rep(NA_real_, 13), c("nE", "K_min", "K_median", "K_max", "K_nonpositive", "C_mass_nonpositive", "max_fdt", "N_const",
  "K_C_weighted", "K_C_minus_N", "C_cells", "init_total", "init_types"))
for (id in ids) {
  o <- orig[orig$traj_id == id, ][1, ]
  fttr <- file.path(ttr_results, "p1", "fits", id, "fitness_K.rds"); fold <- file.path(old_results, "p1", "fits", id, "fitness_K.rds")
  ff <- if (file.exists(fttr)) fttr else if (file.exists(fold)) fold else NA
  # the TTR S-arm seed record of this origin, if any (fitness_file and x0_hash it used)
  sf <- file.path(ttr_results, "p1", "forecasts", "future", "S0.10", id, "seed_01.rds")
  srec <- if (file.exists(sf)) readRDS(sf) else NULL
  days <- m$horizon_days[m$traj_id == id]
  st <- if (is.na(ff)) list(status = "no_frozen_landscape") else one(id, "main", ff, as.matrix(inp2[[id]]$x), days, o$source)
  if (identical(st$status, "ok")) run_save_rds(st, file.path(run_results, "inventory", "frozen", "main", paste0(id, ".rds")))
  orows[[id]] <- data.frame(set = "main", traj_id = id, source = o$source, instance_id = o$instance_id, A_uid = o$A_uid, C_uid = o$C_uid,
    input_hash = o$input_hash, interval_days = o$interval_days, cells_A = o$cells_A, cells_C = o$cells_C,
    eligible_rows = sum(m$traj_id == id), historical_scorable_rows = sum(m$traj_id == id & m$main_pair),
    status_K_old = m$status_K[m$traj_id == id][1], fitness_file = ifelse(is.na(ff), NA, sub("^.*/(p1_p2|two_timepoint)", "\\1", ff)),
    ttr_seed_fitness_file = if (is.null(srec)) NA else sub("^.*/(p1_p2|two_timepoint)", "\\1", srec$fitness_file),
    ttr_x0_hash_match = if (is.null(srec) || !identical(st$status, "ok")) NA else identical(srec$x0_hash, st$hashes[["C"]]),
    frozen_status = st$status, t(if (identical(st$status, "ok")) st$stats else na_stats), stringsAsFactors = FALSE)
}
# panel (FD, karst 1.1.4 snapshot)
pan <- utils::read.delim(file.path(run_code, "inputs", "fd_panel.tsv"), stringsAsFactors = FALSE); pan <- pan[pan$chosen, ]
ps <- utils::read.delim(file.path(run_code, "inputs", "fd_paired_scores.tsv"), stringsAsFactors = FALSE)
for (id in pan$traj_id) {
  fi <- file.path(fd_results, "p1_alfak", "inputs", paste0(id, ".rds")); ff <- file.path(fd_results, "p1_alfak", "fits", id, "fitness_K.rds")
  sk <- file.path(fd_results, "p1_alfak", "fits", id, "status_K.rds")
  days <- ps$days[ps$traj_id == id & ps$window == "main"]
  st <- if (!file.exists(ff)) list(status = if (file.exists(sk)) readRDS(sk)$status else "missing") else
    one(id, "panel", ff, as.matrix(readRDS(fi)$x), days, pan$source[pan$traj_id == id])
  if (identical(st$status, "ok")) run_save_rds(st, file.path(run_results, "inventory", "frozen", "panel", paste0(id, ".rds")))
  orows[[paste0("panel_", id)]] <- data.frame(set = "panel", traj_id = id, source = pan$source[pan$traj_id == id], instance_id = id,
    A_uid = pan$A_uid[pan$traj_id == id], C_uid = pan$C_uid[pan$traj_id == id], input_hash = pan$input_hash[pan$traj_id == id],
    interval_days = pan$interval_days[pan$traj_id == id], cells_A = pan$cells_A[pan$traj_id == id], cells_C = pan$cells_C[pan$traj_id == id],
    eligible_rows = sum(ps$traj_id == id & ps$window == "main"),
    historical_scorable_rows = sum(ps$traj_id == id & ps$window == "main" & is.finite(ps$S_K) & is.finite(ps$S_N) & is.finite(ps$S_A) & is.finite(ps$S_P)),
    status_K_old = NA, fitness_file = if (file.exists(ff)) sub("^.*/forecast_diag", "forecast_diag", ff) else NA,
    ttr_seed_fitness_file = NA, ttr_x0_hash_match = NA, frozen_status = st$status,
    t(if (identical(st$status, "ok")) st$stats else na_stats), stringsAsFactors = FALSE)
}
O <- do.call(rbind, orows); rownames(O) <- NULL
tg <- rbind(data.frame(set = "main", m[, c("traj_id", "source", "target_uid", "horizon_days", "key", "main_pair")], stringsAsFactors = FALSE),
            data.frame(set = "panel", traj_id = ps$traj_id[ps$window == "main"], source = ps$source[ps$window == "main"],
                       target_uid = ps$target_uid[ps$window == "main"], horizon_days = ps$days[ps$window == "main"], key = ps$key[ps$window == "main"],
                       main_pair = with(ps[ps$window == "main", ], is.finite(S_K) & is.finite(S_N) & is.finite(S_A) & is.finite(S_P))))
run_save_rds(O, file.path(run_results, "inventory", "origins.rds")); run_save_rds(tg, file.path(run_results, "inventory", "targets.rds"))
cat("main origins", sum(O$set == "main"), " frozen ok", sum(O$set == "main" & O$frozen_status == "ok"),
    " panel", sum(O$set == "panel"), " panel frozen ok", sum(O$set == "panel" & O$frozen_status == "ok"), "\n")
print(table(O$set, O$frozen_status))
