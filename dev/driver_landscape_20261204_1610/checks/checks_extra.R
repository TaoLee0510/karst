# Extra unit checks X1-X5 (beyond C0-C7): seeds and keys, driver selection,
# favoured partners and scored nodes, time points, ids and sampling. Each uses
# small cases with answers worked out by hand.

# A population of `n` cells for each karyotype given as copy-number changes
# of a base karyotype (the diploid founder by default): each entry is
# list(n = cells, changes = list(list(chromosome, copy number), ...)).
toy_population <- function(entries, base = rep(2L, 22L)) {
  labels <- vapply(entries, function(e) {
    k <- base
    for (change in e$changes) k[change[[1L]]] <- change[[2L]]
    paste(k, collapse = ".")
  }, character(1))
  stats::setNames(vapply(entries, function(e) e$n, numeric(1)), labels)
}

# ---- X1 --------------------------------------------------------------------

# dl_seed() against an independent SHA-256 (the shell's shasum and python's
# int()), and the seed keys against the brief's table.
x1_seeds <- function() {
  keys <- c("drv|drv_L01|founder", "drv|drv_L03|a|restart", "drv_L02_a_A3_T50_main|nodes")
  independent <- vapply(keys, function(k) {
    # printf '%s' writes no trailing newline, which the hashed text must not have.
    hash <- system(sprintf("printf '%%s' %s | shasum -a 256", shQuote(paste0("driver_landscape|", k))), intern = TRUE)
    as.integer(system2("python3", c("-I", "-c", shQuote(sprintf("print(int('%s'[:8], 16) %% 2147483647)", substr(hash, 1, 8)))), stdout = TRUE))
  }, integer(1))
  seed_ok <- identical(unname(independent), vapply(keys, dl_seed, integer(1), USE.NAMES = FALSE))
  expected_keys <- c(
    dl_key_founder("drv_L03") == "drv|drv_L03|founder",
    dl_key_restart("drv_L03") == "drv|drv_L03|a|restart",
    dl_key_t0sample("drv_L03", "a", 1440, "main") == "drv|drv_L03|a|t0sample|main",
    dl_key_t0sample("drv_L03", "b", 37, "sparse") == "drv|drv_L03|b|t0sample|d37|sparse",
    dl_key_t1sample("drv_L03", "a", 1440, 1468, "main") == "drv|drv_L03|a|t1sample|d1440|d1468|main",
    dl_key_nodes("drv_L03_a_A3_T50_main") == "drv_L03_a_A3_T50_main|nodes")
  no_path <- !any(grepl("/", c(dl_key_founder("drv_L03"), dl_key_restart("drv_L03"), dl_key_nodes("x")), fixed = TRUE))
  draw1 <- dl_driver_draw("drv_L05"); draw2 <- dl_driver_draw("drv_L05")
  draw_ok <- identical(draw1, draw2) && identical(sort(draw1$order), 1:22) && all(draw1$dir %in% c(-1L, 1L)) &&
    !identical(draw1$order, dl_driver_draw("drv_L06")$order)
  centroids_ok <- identical(dl_centroids(dl_landscape_row("drv_L02")), dl_centroids(dl_landscape_row("drv_L02"))) &&
    all(dim(dl_centroids(dl_landscape_row("drv_L02"))) == c(10L, 22L))
  check_result(seed_ok && all(expected_keys) && no_path && draw_ok && centroids_ok,
    sprintf("dl_seed equals shasum + python for %d keys: %s (seeds %s)", length(keys), seed_ok, paste(independent, collapse = ", ")),
    sprintf("keys equal the brief's table (6 patterns): %s", paste(expected_keys, collapse = " ")),
    sprintf("no '/' in a key: %s; driver draw repeatable, a permutation of 1:22, differs between landscapes: %s; centroids 10 x 22 and repeatable: %s",
            no_path, draw_ok, centroids_ok))
}

# ---- X2 --------------------------------------------------------------------

x2_selection <- function() {
  # dl_reference: weighted mode, tie to the lower copy number.
  tie <- toy_population(list(list(n = 50, changes = list()), list(n = 50, changes = list(list(1L, 3L)))))
  weighted <- toy_population(list(list(n = 10, changes = list()), list(n = 30, changes = list(list(1L, 3L))),
                                  list(n = 25, changes = list(list(1L, 4L)))))
  ref_ok <- dl_reference(tie)[1L] == 2L && dl_reference(weighted)[1L] == 3L && dl_reference(tie)[2L] == 2L
  # Selection. Chromosomes 1..6 in this order; directions are drawn as given.
  draw <- list(order = c(1L, 2L, 3L, 4L, 5L, 6L, 7:22), dir = c(1L, -1L, -1L, 1L, 1L, -1L, rep(1L, 16L)))
  # Base karyotype with chr1 = 8 and chr2 = 1, which is also the reference:
  # chr1 dir +1 would favour copy number 9 (invalid) -> flipped to -1;
  # chr2 dir -1 would favour 0 (invalid) -> flipped to +1.
  base <- rep(2L, 22L); base[1] <- 8L; base[2] <- 1L
  ref <- base
  population <- toy_population(base = base, list(
    list(n = 40, changes = list()),                         # reference state everywhere
    list(n = 30, changes = list(list(3L, 1L))),             # chr3 dir -1: favoured state is copy number 1 (fraction 0.30)
    list(n = 25, changes = list(list(3L, 3L))),             # chr3 dir +1 (flipped): copy number 3 (fraction 0.25)
    list(n = 5, changes = list(list(4L, 3L)))))             # chr4 dir +1: fraction 0.05 -> valid
  a <- dl_select_drivers(draw, ref, "a", population)
  b <- dl_select_drivers(draw, ref, "b")
  # a: chr1 flipped to -1 (ref 8), chr2 flipped to +1 (ref 1); chr3 both directions >= 0.10 -> skipped;
  #    chr4 dir +1 fraction 0.05 -> valid. chosen = 1, 2, 4.
  a_ok <- identical(a$chr, c(1L, 2L, 4L)) && identical(a$dir, c(-1L, 1L, 1L)) && identical(a$ref, c(8L, 1L, 2L)) &&
    identical(a$skipped$chromosome, 3L)
  # b: no fraction test; chr3 is valid (dir -1, favoured cn 1), so chosen = 1, 2, 3.
  b_ok <- identical(b$chr, c(1L, 2L, 3L)) && identical(b$dir, c(-1L, 1L, -1L)) && nrow(b$skipped) == 0L
  check_result(ref_ok && a_ok && b_ok,
    sprintf("dl_reference: tie 50/50 between 2 and 3 gives the lower (2); weighted mode 3: %s", ref_ok),
    sprintf("timing a, hand case: chosen chr %s dir %s ref %s (expected 1,2,4 / -1,1,1 / 8,1,2); skipped chr %s: %s",
            paste(a$chr, collapse = ","), paste(a$dir, collapse = ","), paste(a$ref, collapse = ","),
            paste(a$skipped$chromosome, collapse = ","), a_ok),
    sprintf("   reason recorded: %s", paste(a$skipped$reason, collapse = " | ")),
    sprintf("timing b, hand case: chosen chr %s dir %s (expected 1,2,3 / -1,1,-1): %s", paste(b$chr, collapse = ","),
            paste(b$dir, collapse = ","), b_ok))
}

# ---- X3 --------------------------------------------------------------------

x3_partners_nodes <- function() {
  lab <- function(chr1) vapply(chr1, function(v) paste(c(v, rep(2L, 21L)), collapse = "."), character(1))
  gain <- dl_favoured_partners(lab(1:4), chr = 1L, dir = 1L, ref = 2L)       # u = -1, 0, 1, 2
  loss <- dl_favoured_partners(lab(1:4), chr = 1L, dir = -1L, ref = 2L)      # u = 1, 0, -1, -2
  edge <- dl_favoured_partners(lab(7:8), chr = 1L, dir = 1L, ref = 7L)       # u = 0 -> 8 ; u = 1 -> 7
  top <- dl_favoured_partners(lab(8L), chr = 1L, dir = 1L, ref = 8L)         # u = 0 -> 9, dropped
  hand_ok <- identical(gain$from, c(lab(2L), lab(3L))) && identical(gain$to, c(lab(3L), lab(2L))) &&
    identical(loss$from, c(lab(1L), lab(2L))) && identical(loss$to, c(lab(2L), lab(1L))) &&
    identical(edge$to, c(lab(8L), lab(7L))) && nrow(top) == 0L
  # Nodes of a small real data set (timing b, 20 days, one driver).
  cfg_s <- cfg; cfg_s$trace_days_b <- 20
  landscape <- dl_landscape_row("drv_L07"); centroids <- dl_centroids(landscape)
  drivers <- drivers_timing_b(landscape$landscape_id)
  arm <- dl_arms()[4L, ]                                                        # A3
  sets <- dl_arm_datasets(landscape, "b", arm, drivers, list(population = dl_founder(cfg), day = 0),
                          fake_timepoints(20, c(5, 10, 15, 20)), cfg_s, centroids,
                          check_thresholds = FALSE)
  ds <- sets[[1L]]
  nodes <- ds$nodes
  observed <- nodes$karyotype[nodes$distance == 0L]
  partners <- dl_favoured_partners(observed, ds$driver$chr, ds$driver$dir, ds$driver$ref)
  bench <- stt_scoring_nodes(ds$counts, 1L, 8L, 2000L, 2000L, seed = dl_seed(dl_key_nodes(ds$dataset_id)))
  extra <- nodes[!nodes$benchmark_set, ]
  # With small caps most distance-1 partners are left out of the benchmark set and must be appended.
  small <- dl_nodes(ds, scoring = list(min_cn = 1L, max_cn = 8L, d1_cap = 20L, d2_cap = 20L))
  appended <- small[!small$benchmark_set, ]
  appended_ok <- nrow(appended) > 0 && all(appended$distance == 1L) && all(appended$favoured_partner) &&
    all(appended$count_t0 == 0 & appended$count_t1 == 0) && all(partners$to %in% small$karyotype) &&
    !anyDuplicated(small$karyotype) && sum(small$benchmark_set) < sum(nodes$benchmark_set)
  checks <- c(appended_rows_with_small_caps = appended_ok,
    benchmark_rows_equal = identical(nodes$karyotype[nodes$benchmark_set], bench$karyotype) &&
      identical(nodes$distance[nodes$benchmark_set], bench$distance),
    extra_are_unscored_distance1 = all(extra$distance == 1L) && all(extra$count_t0 == 0 & extra$count_t1 == 0),
    extra_are_partners = all(extra$karyotype %in% partners$to) && all(extra$favoured_partner),
    all_partners_present = all(partners$to %in% nodes$karyotype),
    flag_marks_both_ends = identical(nodes$favoured_partner, nodes$karyotype %in% c(partners$from, partners$to)),
    no_duplicates = !anyDuplicated(nodes$karyotype),
    truth_rate_matches = isTRUE(all.equal(nodes$truth_rate, dl_true_rate(nodes$karyotype, centroids, landscape$wavelength, ds$driver))),
    control_uses_c1_c3 = length(sets[[ds$control_id]]$driver$chr) == 3L && sets[[ds$control_id]]$driver$shape == "none")
  check_result(hand_ok && all(checks),
    sprintf("partners by hand (gain: u 0->k+1, u 1->k-1, other none; loss; range 1-8): %s", hand_ok),
    sprintf("data set %s: %d scored nodes, %d benchmark set, %d partners added, %d flagged favoured_partner",
            ds$dataset_id, nrow(nodes), sum(nodes$benchmark_set), nrow(extra), sum(nodes$favoured_partner)),
    sprintf("with caps of 20: %d benchmark-set rows, %d partners appended (benchmark_set FALSE, distance 1)", sum(small$benchmark_set), nrow(appended)),
    paste(names(checks), checks, sep = ": "))
}

# ---- X4 --------------------------------------------------------------------

# A synthetic trace with `fav` as the fav_1 values on consecutive days from `from`.
synthetic_trace <- function(fav, from = 0) {
  data.frame(day = from + seq_along(fav) - 1, fav_1 = fav)
}

x4_timepoints <- function() {
  # (1) timing a, fav_1 = (5 + day - 1440) / 100: T15 1450, T50 1485, T85 1520, Tfin 1530.
  a <- dl_timepoints(synthetic_trace((5 + 0:100) / 100, 1440), "a", cfg)
  a_ok <- !a$no_sweep && a$first == 1440 && identical(unname(a$days), c(1450, 1485, 1520, 1530)) &&
    identical(unname(a$forecast), c(1460, 1530, 1600, 1620))
  # (2) timing b: first = day with fav_1 >= 0.01.
  b <- dl_timepoints(synthetic_trace(c(0, 0.005, 0.02, 0.2, 0.6, 0.9, 0.95, 1)), "b", cfg)
  b_ok <- b$first == 2 && identical(unname(b$days), c(3, 4, 5, 6)) && identical(unname(b$forecast), c(4, 6, 8, 10))
  # (3) a jump: all thresholds on one day are moved one day apart.
  j <- dl_timepoints(synthetic_trace(c(0, 0.011, 0.9, 0.9)), "b", cfg)
  j_ok <- j$first == 1 && identical(unname(j$days), c(2, 3, 4, 5))
  jump <- dl_timepoints(synthetic_trace(c(rep(0.011, 3), rep(0.9, 5))), "b", cfg)     # T15 = T50 = T85 = 3, Tfin raw 5
  jump_ok <- jump$first == 0 && identical(unname(jump$days), c(3, 4, 5, 6))
  # (4) no sweep, (5) T85 missing, (6) first day of (b) never reached.
  none <- dl_timepoints(synthetic_trace(c(0.02, 0.2, 0.4, 0.45)), "b", cfg)
  miss <- dl_timepoints(synthetic_trace(c(0.02, 0.2, 0.4, 0.6, 0.7)), "b", cfg)
  never <- dl_timepoints(synthetic_trace(rep(0.001, 5)), "b", cfg)
  flags_ok <- none$no_sweep && is.null(none$days) && !miss$no_sweep && miss$t85_missing && is.na(miss$days[["T85"]]) &&
    miss$days[["Tfin"]] > miss$days[["T50"]] && never$no_sweep
  check_result(a_ok && b_ok && j_ok && jump_ok && flags_ok,
    sprintf("(1) timing a linear rise: first 1440, T15/T50/T85/Tfin = %s, forecast %s: %s", paste(a$days, collapse = "/"), paste(a$forecast, collapse = "/"), a_ok),
    sprintf("(2) timing b: first %s, days %s, forecast %s: %s", b$first, paste(b$days, collapse = "/"), paste(b$forecast, collapse = "/"), b_ok),
    sprintf("(3) jump on one day, days moved one apart: %s (%s); %s (%s)", paste(j$days, collapse = "/"), j_ok, paste(jump$days, collapse = "/"), jump_ok),
    sprintf("(4)-(6) no sweep -> no_sweep and no days; T85 missing -> NA, flagged, Tfin after T50; first never reached -> no_sweep: %s", flags_ok))
}

# ---- X5 --------------------------------------------------------------------

x5_ids_sampling <- function() {
  drv <- dl_dataset_ids("drv_L03", "a", "A3", "T50", 1440, 1468, "main")
  ctl <- dl_dataset_ids("drv_L03", "a", "A0", NA, 1440, 1468, "main")
  ids_ok <- identical(drv$dataset_id, "drv_L03_a_A3_T50_main") && identical(drv$control_id, "drv_L03_a_A0_d1440_d1468_main") &&
    identical(ctl$dataset_id, "drv_L03_a_A0_d1440_d1468_main") && identical(ctl$control_id, ctl$dataset_id)
  # Sampling does not depend on the order of the population.
  population <- c("2.2" = 500, "3.2" = 300, "2.3" = 150, "1.2" = 50)
  shuffled <- population[c(3, 1, 4, 2)]
  order_ok <- identical(dl_sample(population, 200, "k"), dl_sample(shuffled, 200, "k")) &&
    !identical(dl_sample(population, 200, "k"), dl_sample(population, 200, "k2")) && sum(dl_sample(population, 200, "k")) == 200
  # Count matrix: union of karyotypes, decreasing row sums, integer, columns "0" and the interval.
  s0 <- c("2.2" = 5, "3.2" = 0, "2.3" = 1); s1 <- c("2.2" = 1, "3.2" = 4, "1.2" = 0, "4.4" = 1)
  m <- dl_count_matrix(s0, s1, 28)
  m_ok <- identical(rownames(m), c("2.2", "3.2", "2.3", "4.4")) && identical(colnames(m), c("0", "28")) &&
    is.integer(m) && identical(unname(m[, 1]), c(5L, 0L, 1L, 0L)) && identical(unname(m[, 2]), c(1L, 4L, 0L, 1L))
  vis_ok <- identical(dl_visibility(c(0.049, 0.05, 0.95, 0.951)), c("not_yet", "visible", "visible", "finished"))
  check_result(ids_ok && order_ok && m_ok && vis_ok,
    sprintf("ids (driver, control, shared control): %s [%s; %s]", ids_ok, drv$dataset_id, drv$control_id),
    sprintf("dl_sample identical for a reordered population, differs by key, sums to depth: %s", order_ok),
    sprintf("count matrix: rows = union of observed, ordered by row sum, integer, columns 0 and the interval: %s", m_ok),
    sprintf("visibility classes at 4.9%%, 5%%, 95%%, 95.1%%: %s", vis_ok))
}

# ---- X6 (audit F1: platform guards, threshold assertion) --------------------

# Expect an error whose message matches `pattern`.
fails_with <- function(expr, pattern) {
  message <- tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))
  !is.na(message) && grepl(pattern, message)
}

x6_guards <- function() {
  cfg_s <- cfg; cfg_s$trace_days_b <- 60
  landscape <- dl_landscape_row("drv_L07"); centroids <- dl_centroids(landscape)
  # Background: SHA-256 and fingerprint, saved with the population.
  bg <- dl_background(landscape, cfg_s, file.path(out_dir, "tmp"), t0_day = 60)
  saved <- readRDS(bg$path)
  shuffled <- bg$population[sample.int(length(bg$population))]
  hash_ok <- grepl("^[0-9a-f]{64}$", saved$sha256) && identical(saved$sha256, dl_population_hash(shuffled)) &&
    identical(saved$population, bg$population)
  fp <- dl_fingerprint()
  fp_ok <- all(c("os", "r_platform", "r_version", "rcpp_version", "cpp") %in% names(fp)) &&
    all(nzchar(unlist(fp))) && grepl("libc\\+\\+|libstdc\\+\\+", fp$cpp) && identical(saved$fingerprint, fp)
  # Real days from a real trace (timing b, A3 = step x2).
  arm <- dl_arms()[4L, ]
  drivers <- dl_drivers(landscape$landscape_id, "b")
  start <- list(population = dl_founder(cfg), day = 0)
  trace <- dl_trace_arm(landscape, "b", arm, drivers, start, cfg_s, centroids)
  tp <- dl_timepoints(trace, "b", cfg_s)
  trace_fp_ok <- identical(attr(trace, "fingerprint"), fp)
  sets <- dl_arm_datasets(landscape, "b", arm, drivers, start, tp, cfg_s, centroids)   # guard on
  ds <- sets[[1L]]
  fields_ok <- identical(ds$fingerprint, fp) && identical(ds$background_sha256, dl_population_hash(dl_founder(cfg))) &&
    all(vapply(sets, function(d) identical(d$fingerprint, fp), logical(1)))
  # The guard stops when days do not belong to the arm: another arm's days, or T50 moved earlier.
  other_arm <- fails_with(dl_arm_datasets(landscape, "b", dl_arms()[2L, ], drivers, start, tp, cfg_s, centroids), "below")
  earlier <- tp; earlier$days[["T50"]] <- earlier$days[["T50"]] - 8
  earlier$forecast <- earlier$first + 2 * (earlier$days - earlier$first)
  earlier_fails <- fails_with(dl_arm_datasets(landscape, "b", arm, drivers, start, earlier, cfg_s, centroids), "below")
  check_result(hash_ok && fp_ok && trace_fp_ok && fields_ok && other_arm && earlier_fails,
    sprintf("background SHA-256 (64 hex, independent of listing order, saved with the population): %s", hash_ok),
    sprintf("fingerprint (%s): present in the saved background, trace attribute and %d data sets: %s", fp$cpp,
            length(sets), fp_ok && trace_fp_ok && fields_ok),
    sprintf("real days (A3, drv_L07, timing b: first %s, T15/T50/T85/Tfin %s): guard passes and %d data sets made", tp$first,
            paste(tp$days, collapse = "/"), length(sets)),
    sprintf("guard stops with an error for the days of another arm (A1 on A3's days): %s; for T50 moved 8 days earlier: %s",
            other_arm, earlier_fails))
}

# ---- X7 (audit F2-F5 and notes) --------------------------------------------

x7_fixes <- function() {
  # F2: the trace must start on the day the run starts.
  a_trace <- synthetic_trace((5 + 0:100) / 100, 1440); b_trace <- synthetic_trace(c(0, 0.02, 0.2, 0.6, 0.9))
  f2 <- fails_with(dl_timepoints(synthetic_trace((5 + 0:100) / 100, 0), "a", cfg), "must start on day 1440") &&
    fails_with(dl_timepoints(synthetic_trace(c(0, 0.02, 0.2, 0.6, 0.9), 5), "b", cfg), "must start on day 0") &&
    !dl_timepoints(a_trace, "a", cfg)$no_sweep && !dl_timepoints(b_trace, "b", cfg)$no_sweep
  # F4: raw and moved days.
  j <- dl_timepoints(synthetic_trace(c(0, 0.011, 0.9, 0.9)), "b", cfg)
  jump <- dl_timepoints(synthetic_trace(c(rep(0.011, 3), rep(0.9, 5))), "b", cfg)
  plain <- dl_timepoints(a_trace, "a", cfg)
  f4_tp <- identical(unname(j$raw), c(2, 2, 2, 3)) && identical(unname(j$moved), c(0, 1, 2, 2)) &&
    identical(unname(jump$raw), c(3, 3, 3, 6)) && identical(unname(jump$moved), c(0, 1, 2, 0)) &&
    all(plain$moved == 0)
  # F3: dl_drivers.
  landscape <- dl_landscape_row("drv_L13"); centroids <- dl_centroids(landscape); id <- landscape$landscape_id
  cfg_s <- cfg; cfg_s$t0_day_a <- 60; cfg_s$trace_days_b <- 40
  bg <- dl_background(landscape, cfg_s, NULL, t0_day = 60)
  by_hand_a <- dl_select_drivers(dl_driver_draw(id), dl_reference(bg$population), "a", bg$population)
  f3 <- identical(dl_drivers(id, "a", bg$population, cfg_s), by_hand_a) &&
    identical(dl_drivers(id, "b"), dl_select_drivers(dl_driver_draw(id), rep(2L, 22L), "b")) &&
    all(dl_drivers(id, "b")$ref == 2L) &&
    fails_with(dl_drivers(id, "a"), "needs the day-1440") && fails_with(dl_drivers(id, "b", bg$population), "takes no background") &&
    fails_with(dl_drivers(id, "c"), "must be")
  # F4 fields, F5 fields and the control cache, on made-up days (timing b, A2 and A3).
  drivers <- dl_drivers(id, "b"); start <- list(population = dl_founder(cfg), day = 0)
  tp <- fake_timepoints(20, c(5, 10, 15, 20)); tp$raw <- tp$days - c(0, 1, 0, 2); tp$moved <- tp$days - tp$raw
  arms <- dl_arms()[c(3L, 4L), ]
  make <- function(arm, cache = NULL, tp_use = tp)
    dl_arm_datasets(landscape, "b", arm, drivers, start, tp_use, cfg_s, centroids, cache = cache, check_thresholds = FALSE)
  cache <- dl_new_cache()
  cached <- lapply(seq_len(2L), function(i) make(arms[i, ], cache))
  runs_after_two_arms <- cache$runs
  plain_sets <- lapply(seq_len(2L), function(i) make(arms[i, ]))
  later <- tp; later$days[["Tfin"]] <- later$days[["Tfin"]] + 3     # a new day: one more control run
  later$forecast <- later$first + 2 * (later$days - later$first)
  cached_later <- make(arms[2L, ], cache, later); plain_later <- make(arms[2L, ], NULL, later)
  cache_ok <- runs_after_two_arms == 1L && identical(cached, plain_sets) && cache$runs == 2L && identical(cached_later, plain_later)
  sets <- cached[[2L]]; drv_sets <- Filter(function(d) d$role == "driver", sets); ctl_sets <- Filter(function(d) d$role == "control", sets)
  moved_ok <- identical(vapply(drv_sets[1:4], function(d) d$t1_day_was_moved, logical(1), USE.NAMES = FALSE), c(FALSE, TRUE, FALSE, TRUE)) &&
    identical(vapply(drv_sets[1:4], function(d) d$t1_day_moved_by, numeric(1), USE.NAMES = FALSE), c(0, 1, 0, 2)) &&
    identical(vapply(drv_sets[1:4], function(d) d$t1_day_unmoved, numeric(1), USE.NAMES = FALSE), unname(tp$raw)) &&
    all(vapply(ctl_sets, function(d) is.na(d$t1_day_was_moved), logical(1)))
  f5_fields <- all(vapply(sets, function(d) identical(d$seed, dl_seed(d$dataset_id)) && identical(d$truth$rate_source, "nodes$truth_rate"), logical(1)))
  # F5: for a driver data set nodes$truth_rate differs from the background-only rate exactly on favoured nodes (with positive background).
  ds <- drv_sets[[1L]]; nodes <- ds$nodes
  background_rate <- stt_effective_growth_rate(stt_grf_fitness(nodes$karyotype, ds$truth$centroids, ds$truth$wavelength), 0.1)
  favoured <- dl_favoured(nodes$karyotype, ds$driver)[, 1L]
  differs <- abs(nodes$truth_rate - background_rate) > 1e-12
  f5_rate <- all(differs[!favoured] == FALSE) && all(differs[favoured & background_rate > 0]) && any(differs)
  check_result(f2 && f4_tp && f3 && cache_ok && moved_ok && f5_fields && f5_rate,
    sprintf("F2 dl_timepoints stops when the trace does not start on day 1440 (a) or 0 (b), and passes when it does: %s", f2),
    sprintf("F4 raw and moved days: jump case raw %s used %s moved %s; Tfin pushed: raw %s used %s moved %s; no move in a plain trace: %s",
            paste(j$raw, collapse = "/"), paste(j$days, collapse = "/"), paste(j$moved, collapse = "/"),
            paste(jump$raw, collapse = "/"), paste(jump$days, collapse = "/"), paste(jump$moved, collapse = "/"), f4_tp),
    sprintf("F4 data-set fields t1_day_unmoved, t1_day_moved_by, t1_day_was_moved correct for 4 driver data sets, NA for controls: %s", moved_ok),
    sprintf("F3 dl_drivers equals the hand-made selection in both timings, reference 2 in b, errors for wrong inputs: %s", f3),
    sprintf("F5 seed = dl_seed(dataset_id) and truth$rate_source in all %d data sets: %s", length(sets), f5_fields),
    sprintf("F5 nodes$truth_rate differs from the background-only rate exactly on favoured nodes (%d of %d nodes differ): %s",
            sum(differs), length(differs), f5_rate),
    sprintf("control cache: one control run for two arms (runs = %d), a new day makes one more run (runs = %d), data sets identical to the uncached ones: %s",
            runs_after_two_arms, cache$runs, cache_ok))
}
