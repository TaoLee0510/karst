# kn_ua_2a2_test_lib.R -- helpers of the tests of line UA, step 2A.9 part A: the hand example of D_UA_STAGE2A2_r4.md part 10 (table made by main without any code of the stage), and a made-up study
# folder with the stored records of 2A-1 and records at the default rate. A new file. No real record is read. The counter, the made-up counts, the made-up study folder and the record writer are
# those of R/tests/kn_ua_s2a_test_lib.R (sha256 1a619702a5aa78c7c9aedb45c95c61afab8d75735ece670f6958236f61eb79a0), sourced unchanged; the caller sets KT_STUDY and KT_CODE first.

stopifnot(identical(digest::digest(file = file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"), algo = "sha256"), "1a619702a5aa78c7c9aedb45c95c61afab8d75735ece670f6958236f61eb79a0"))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))

# ---- the hand example ----------------------------------------------------------------------------------------------------------------------

KT22_HAND_SHA <- "c0ca449aef446df71c468fa1b562f111a7569a193526f255d9a0b696d5d3b5ef"
kt22_hand_table <- function() {
  f <- file.path(KT_STUDY, "R", "tests", "ua_2a2_hand_example.tsv")
  if (!identical(digest::digest(file = f, algo = "sha256"), KT22_HAND_SHA)) stop("the hand example's table differs from its sha256")
  x <- utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character")
  x$value <- as.numeric(x$value)
  x
}

# The nodes of the table (two chromosomes). E is off KARST's map and left out by the fit. G (no training cell, shell 1) enters the shrinkage only. `with_g`: add it.
KT22_KEYS <- c(A = "2.2", B = "3.2", C = "2.1", D = "3.3", E = "4.2", G = "5.5")
kt22_hand_bundle <- function(with_g = FALSE) {
  n <- data.frame(name = c("A", "B", "C", "D", "E"), cells_t2 = c(50, 30, 20, 0, 25), cells_t1 = c(40, 10, 30, 0, 20), mean_model = c(1.00, 1.20, 0.70, 1.40, 0.90),
                  v = c(0.82, 0.80, 0.78, 0.80, 0.76), shell = c(0, 1, 1, 1, 2), sd_model = c(0.03, sqrt(0.01449375), 0.25, 0.05, 0.15), on_rd = c(TRUE, TRUE, TRUE, TRUE, FALSE),
                  stringsAsFactors = FALSE)
  if (with_g) n <- rbind(n, data.frame(name = "G", cells_t2 = 0, cells_t1 = 0, mean_model = 0.60, v = 0.80, shell = 1, sd_model = sqrt(0.00309375), on_rd = TRUE, stringsAsFactors = FALSE))
  n$k <- unname(KT22_KEYS[n$name])
  n$cells_p0 <- n$cells_t2; n$on_p0 <- n$cells_p0 > 0; n$floor_hit <- FALSE; n$dropped <- n$name == "E"
  n$mean_g0 <- n$mean_model - 0.5
  list(nodes = n, parent = stats::setNames(n$cells_p0[n$on_p0], n$k[n$on_p0]), F = 0.80, birth_rate = 1, L = 0.3)
}
# Two draws: all signs plus, all signs minus, in the units of the draws file (value - F / v).
kt22_hand_draws <- function(bundle) {
  n <- bundle$nodes
  pm <- function(d) { m <- cbind(n$mean_model + d, n$mean_model - d) - bundle$F / n$v; dimnames(m) <- list(n$k, NULL); m }
  list(nodes = n$k, model = pm(c(A = 0.03, B = 0.12, C = 0.25, D = 0.05, E = 0.15, G = 0.1)[n$name]), cal = pm(c(A = 0.06, B = 0.30, C = 0.40, D = 0.20, E = 0.35, G = 0.1)[n$name]))
}
kt22_truth <- function() stats::setNames(c(0.20, 0.60, 0.05, 0.05, 0.10), unname(KT22_KEYS[c("A", "B", "C", "D", "E")]))
# The table's rows of one branch, arm ("X", "X-z", ...) and quantity, in the order of `items` (NA if a row is absent).
kt22_rows <- function(tab, branch, arm, quantity, items) {
  z <- tab[tab$branch == as.character(branch) & tab$arm == arm & tab$quantity == quantity, ]
  z$value[match(items, z$item)]
}

# ---- a made-up study with stored records of both rates -----------------------------------------------------------------------------------------

KT22_TRUE_BETA <- 5e-4
# One data set: the data record; at the true rate (5e-4) the fit record, K0, N and T; at the default rate (5e-5) the fit record (the fit object kept only for a coupled data set), K0 and N.
# Needs R/kn_e2_fit.R etc. sourced. Returns list(true: the columns of a true-rate row of the 2A-1 tables, default: the columns of a default-rate row).
kt22_dataset <- function(fs, id, pop, counts, coupled) {
  kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))      # the made-up design tables: the guard is on before a record is written
  data_root <- "data"; rate <- "r1"; gen <- "made_up"
  df <- file.path(fs, data_root, "datasets", gen, paste0(id, ".rds"))
  data_sha <- kt_store(df, list(dataset_id = id, counts = counts))
  parent <- kl2g_parent(counts)
  keys <- kn_run2_fc_seed_keys(id); seeds <- kn_run2_seed(keys)
  one <- function(arm, beta, keep_fit) {
    seed_key <- paste0("fit|", id, "|karst|default")
    seed <- kn_run2_seed(seed_key)
    res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = beta), list())
    fit_id <- paste0(id, "__fit__karst__", arm, "__default")
    fit_rec <- list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res$minobs, map = res$map, extra = res$extra, state = if (keep_fit) res$state else NULL)
    fit_sha <- kt_store(file.path(fs, "stored", "fits", "karst", rate, paste0(fit_id, ".rds")), fit_rec)
    ids <- data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)
    store_fc <- function(method, map, extra = list()) {
      e <- kn_e2_engine(map, parent, beta, KR2$horizons, seeds, keys, extra = extra)
      rec <- c(list(dataset_id = id, method = method, beta_fit = beta, beta_forecast = beta, fit_ids = ids, seeds = seeds, seed_keys = keys), e)
      row_id <- paste0(id, "__fc__", method, "__", arm, "__none")
      list(id = row_id, sha = kt_store(file.path(fs, "stored", "forecasts", method, rate, paste0(row_id, ".rds")), rec, list(`cmp:input_sha256:dataset` = data_sha)))
    }
    K <- store_fc("karst", res$map[, c("k", "mean")])
    u <- unique(c(res$map$k, names(parent)))
    N <- store_fc("ref_neutral", data.frame(k = u, mean = 0.837, stringsAsFactors = FALSE), list(f0 = 0.837))
    T <- store_fc("ref_true_landscape", data.frame(k = u, mean = 0.31 + 0.9 * ((seq_along(u) * 0.6180339) %% 1), stringsAsFactors = FALSE), list(f0 = 0.837))
    list(fit_id = fit_id, fit_sha = fit_sha, K = K, N = N, T = T)
  }
  t <- one("oracle", KT22_TRUE_BETA, coupled)
  d <- one("default", 5e-5, coupled)
  base <- list(dataset_id = id, population_id = pop, base_seed = "bs1", condition_id = "c1", set = "made_up", rate_id = rate, generator = gen, design_id = "d1", split = "development", cutoff_day = 11,
               ua_group = if (coupled) "stageC_old" else "pool3", beta_own = KT22_TRUE_BETA, data_root = data_root)
  cols <- function(z) c(base, list(k_root = "stored", k_id = z$K$id, k_sha = z$K$sha, fit_root = "stored", fit_id = z$fit_id, fit_sha = z$fit_sha,
                                   n_root = "stored", n_id = z$N$id, n_sha = z$N$sha, t_root = "stored", t_id = z$T$id, t_sha = z$T$sha))
  list(true = cols(t), default = cols(d))
}

# One forecast row of stage 2A-2; `...`: further columns (bundle_sha, draws_sha, o_sha).
kt22_fc_row <- function(cols, task, arm, engine, fit = "true", ...) {
  x <- c(list(task = task, row_id = kua22_fc_row_id(cols$dataset_id, arm, engine, fit), kind = "forecast", ua_arm = arm, ua_engine = engine, ua_fit = fit), cols,
         list(bundle_sha = NA_character_, draws_sha = NA_character_, o_sha = NA_character_))
  given <- list(...)
  x[names(given)] <- given
  x
}
