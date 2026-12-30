# generate.R -- the two views of a data set (plan 1.4, 2.5, 13.1): the blind record is all a method may see, the truth record is for references and scores only.
# Counts, seeds, benchmark karyotypes and true values come from the functions that made the stored records (files of OLD, by hash), so old and new results can be compared bit for bit.

UA_ACC_GEN_OLD <- c("R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_measures.R", "R/kn_e2_lib.R")
UA_ACC_BETA_DEFAULT <- 5e-5
ua_acc_blind_id <- function(id) vapply(id, function(x) substr(ua_acc_sha256_text(paste0("acc131|blind|", x)), 1L, 16L), "", USE.NAMES = FALSE)
ua_acc_blind_file <- function(run, blind) file.path(run, "blind", paste0(blind, ".rds"))
ua_acc_truth_file <- function(run, blind) file.path(run, "truth", paste0(blind, ".rds"))
ua_acc_data_file <- function(row, what) file.path(Sys.getenv("OLD"), row$root, what, row$generator, paste0(if (what == "datasets") row$dataset_id else row$population_id, ".rds"))
ua_acc_sim_kind <- function(root) if (root == "results") "own" else if (root == "results_hpc/l2d/l2d_cpl_20261220") "coupled" else ua_acc_stop("an unknown data root", "guard")

# One data set of the frozen list, checked against the hash of the list. Returns the stored object.
ua_acc_read_dataset <- function(row) {
  f <- ua_acc_data_file(row, "datasets"); ua_acc_assert_read(f); if (!file.exists(f)) ua_acc_stop("a data set file is missing", "missing_input")
  if (!identical(ua_acc_sha256(f), row$file_sha256)) ua_acc_stop("a data set file differs from the hash in the frozen list")
  d <- readRDS(f); if (!identical(d$dataset_id, row$dataset_id)) ua_acc_stop("a file holds another data set"); d
}
# Benchmark karyotypes: all observed, up to 2,000 one step and 2,000 two steps away, drawn as the stored records did. The totals over all training times stand in for the two columns of the old function; the draw depends on the names only.
ua_acc_benchmark <- function(counts, dataset_id) {
  n <- kn_run2_stt_scoring_nodes(cbind(rowSums(counts), 0), KR2T$cn_lo, KR2T$cn_hi, KR2T$d_cap, KR2T$d_cap, seed = km_seed(paste0("nodes|", dataset_id)))
  data.frame(karyotype = n$karyotype, distance = as.integer(n$distance), count = n$count_t0, stringsAsFactors = FALSE)
}
ua_acc_seeds <- function(id) {
  k <- function(m) kn_run2_fit_seed_key(id, m, "default")
  s <- c(karst = kn_run2_seed(k("karst")), `karst|as_alfak` = kn_e2_subseed(k("karst"), "as_alfak"), `alfak-dev` = kn_run2_seed(k("alfak-dev")), `alfak-dev|krig` = kn_e2_subseed(k("alfak-dev"), "krig"),
         `alfak-main` = kn_run2_seed(k("alfak-main")), `alfak-main|krig` = kn_e2_subseed(k("alfak-main"), "krig"))
  names(s) <- c("karst", "karst|as_alfak", "alfak-dev", "alfak-dev|krig", "alfak-main", "alfak-main|krig")
  list(fit = s, forecast = unname(kn_run2_seed(kn_run2_fc_seed_keys(id))))
}
# The blind record: counts by days from the first sample, the two supplied rates, seeds as numbers, and the names of the benchmark karyotypes in sorted order. No id, landscape type, generator, rate name, split, truth or target.
# Domain and frequent karyotypes of the unmodified model are a function of the counts; they are made here once, so the labels exist even where a fit fails.
ua_acc_blind_record <- function(d, beta_own) {
  y <- d$counts; if (is.null(y) || ncol(y) < 2L || any(colSums(y) <= 0)) ua_acc_stop("a frozen data set has no usable counts")
  if (!identical(as.numeric(colnames(y)), as.numeric(d$days_rel))) ua_acc_stop("the columns of the counts are not the days of the design")
  top <- max(as.integer(unlist(strsplit(rownames(y), ".", fixed = TRUE)))); g <- karst:::sparse_joint_domain(y, 0.01, 3, 5000, 1L, top + 1L)
  list(format = "acc131_blind_1", counts = y, beta = c(D = UA_ACC_BETA_DEFAULT, O = beta_own), seeds = ua_acc_seeds(d$dataset_id), nodes = sort(ua_acc_benchmark(y, d$dataset_id)$karyotype, method = "radix"),
       domain = g$labels, major = g$labels[seq_len(g$n_major)])
}
# The truth record. nodes: the benchmark with the true division rate (NA: not viable). reference: the karyotypes a forecast may hold (start, its neighbours, R_d) with their true rates. horizons: the whole population and the 640-cell draw.
ua_acc_truth_record <- function(d, p, row) {
  gen <- row$generator; y <- d$counts; land <- p$landscape; style <- rv_grf_style(gen)
  if (!identical(as.character(p$row$population_id), row$population_id) || !identical(as.character(p$row$split), "development")) ua_acc_stop("the population is not the one of the list")
  value <- function(k) { K <- kn_run2_stt_parse_karyotypes(k); storage.mode(K) <- "integer"; q <- rv_landscape_parts(land, K, style); v <- kn_run2_viable(K, land, gen)
    data.frame(karyotype = k, fitness = ifelse(v, as.numeric(q$fitness), NA_real_), raw = as.numeric(q$fitness), viable = v, multiplier = as.numeric(q$multiplier), dominant = as.integer(q$dominant), stringsAsFactors = FALSE) }
  n <- ua_acc_benchmark(y, row$dataset_id); v <- value(n$karyotype); n <- cbind(n, v[c("fitness", "multiplier", "dominant")])
  for (j in seq_len(ncol(y))) { n[[paste0("count_t", j)]] <- 0; i <- match(rownames(y), n$karyotype); n[[paste0("count_t", j)]][i[!is.na(i)]] <- y[!is.na(i), j] }
  P <- y[, ncol(y)]; P <- P[P > 0]; U <- kn_e2_support(P, y, row$dataset_id)$U; r <- value(U); ok <- is.finite(r$raw) & r$viable; x <- kn_e2_on(P, U[ok]); f0 <- if (sum(x) > 0) sum(x * r$raw[ok]) / sum(x) else NA_real_
  key <- function(t) format(t, scientific = FALSE, trim = TRUE); cut <- d$cutoff_day; pos <- function(z) if (is.null(z)) stats::setNames(numeric(0), character(0)) else z[z > 0]
  if (cut - d$t0 != max(d$days_rel)) ua_acc_stop("the cutoff is not the last training day")
  h <- lapply(c(11, 26, 70), function(a) { k <- key(cut + a); g <- d$targets[[k]]; w <- pos(g[[length(g)]]); s <- isTRUE(unname(d$scored_forecast[k])); if (s && sum(w) != 640) ua_acc_stop("a scored target day has no 640-cell draw")
    list(day = cut + a, scored = s, population = pos(p$snapshots[[k]]), draw = w) }); names(h) <- c("11", "26", "70")
  if (any(vapply(h, function(z) z$scored && !length(z$population), NA))) ua_acc_stop("a scored target day has no population")
  list(format = "acc131_truth_1", dataset_id = row$dataset_id, family_id = row$family_id, condition_id = row$condition_id, generator = gen, rate_id = row$rate_id, design_id = row$design_id, beta_own = as.numeric(p$row$beta),
       cutoff_day = cut, start = P, nodes = n, reference = data.frame(karyotype = U, fitness = r$raw, viable = r$viable, stringsAsFactors = FALSE), f0 = f0, population_cutoff = pos(p$snapshots[[key(cut)]]), horizons = h, first_invalid_day = d$first_invalid_day)
}
