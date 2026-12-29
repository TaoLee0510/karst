# kn_ua_s2a_test_lib.R -- helpers of the tests of line UA, step 2A.2 part A: the counter, made-up data with irregular values, hand values worked out apart from the code under test, and a
# made-up study folder under tempdir() with stored records of the form the earlier studies wrote. A new file. No real record is read.
# Needs: KT_STUDY (the study folder) and KT_CODE (the folder whose own files are tested; a mutation run points it at a changed copy) set by the caller.

KT <- new.env()
KT$n <- 0L
KT$fail <- character(0)

kt_ok <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) { cat("  error in ", name, ": ", conditionMessage(e), "\n", sep = ""); FALSE })
  KT$n <- KT$n + 1L
  if (!r) KT$fail <- c(KT$fail, name)
  cat(if (r) "PASS " else "FAIL ", name, "\n", sep = "")
  invisible(r)
}
# `expr` must stop; the message must match `pattern`, the condition must be of `class`.
kt_stops <- function(name, expr, pattern = NULL, class = NULL) {
  e <- tryCatch({ expr; NULL }, error = function(e) e)
  ok <- !is.null(e) && (is.null(pattern) || grepl(pattern, conditionMessage(e))) && (is.null(class) || inherits(e, class))
  if (!ok) cat("  ", name, ": ", if (is.null(e)) "no error" else conditionMessage(e), "\n", sep = "")
  kt_ok(name, ok)
}
# A block that stops counts as one failure and the next block runs.
kt_block <- function(label, expr) {
  cat("-- ", label, "\n", sep = "")
  tryCatch(expr, error = function(e) kt_ok(paste("block", label, "stopped:", conditionMessage(e)), FALSE))
  invisible()
}
kt_done <- function() {
  cat(sprintf("\n%d tests, %d passed, %d failed\n", KT$n, KT$n - length(KT$fail), length(KT$fail)))
  for (f in KT$fail) cat("  FAILED:", f, "\n")
  length(KT$fail)
}
kt_close <- function(a, b, tol) length(a) == length(b) && all(is.finite(a) == is.finite(b)) && all(abs(a - b) <= tol)

# ---- hand values, written apart from the code under test ------------------------------------------------------------------------------------

# Chance that a daughter has `to` copies of a chromosome of which the parent has `m`: every copy errs with chance beta, then +1 or -1 with equal chance. Sum over the number of gains (g)
# and losses (l) with g - l = to - m, multinomial over the m copies.
kt_step_chance <- function(m, to, beta) {
  total <- 0
  for (g in 0:m) {
    l <- g - (to - m)
    if (l < 0 || g + l > m) next
    total <- total + factorial(m) / (factorial(g) * factorial(l) * factorial(m - g - l)) * (beta / 2)^(g + l) * (1 - beta)^(m - g - l)
  }
  total
}
kt_copies <- function(k) as.integer(strsplit(k, ".", fixed = TRUE)[[1L]])
kt_q <- function(parent, child, beta) {
  a <- kt_copies(parent); b <- kt_copies(child); p <- 1
  for (i in seq_along(a)) p <- p * kt_step_chance(a[i], b[i], beta)
  p
}

# ---- a made-up bundle (no fit) --------------------------------------------------------------------------------------------------------------

# Nodes of three chromosomes: R_d first, then starting karyotypes off R_d. D = the dropped ones off R_d: "4.1.2", "1.4.4", "5.2.1".
kt_bundle <- function() {
  k <- c("2.2.2", "3.2.2", "2.1.2", "2.2.3", "3.3.2", "4.2.2", "1.4.4", "2.4.1", "4.1.2", "5.2.1")
  on_rd <- c(rep(TRUE, 6L), rep(FALSE, 4L))
  dropped <- c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, TRUE, TRUE)
  cells <- c(613, 0, 227, 41, 3, 17, 7, 29, 2, 11)
  self <- c(0.991, 0.987, 0.9933, 0.9901, 0.971, 0.962, 0.944, 0.975, 0.958, 0.52)
  v <- pmax(2 * self - 1, 0.05)
  nodes <- data.frame(k = k, self = self, v = v,
                      mean_g0 = c(0.713, 0.592, 0.641, 0.337, -0.219, 0.118, 0.803, 0.455, 0.912, 0.077),
                      mean_model = c(1.313, 1.177, 1.249, 0.931, 0.404, 0.683, 1.386, 1.052, 1.541, 0.629),
                      on_rd = on_rd, on_p0 = cells > 0, dropped = dropped, floor_hit = (2 * self - 1) < 0.05, cells_p0 = cells, stringsAsFactors = FALSE)
  parent <- stats::setNames(cells[cells > 0], k[cells > 0])
  list(nodes = nodes, parent = parent, trend = list(coefficients = c(0.21, 0.137, -0.246, 0.083, -0.052, -0.017, -0.069, -0.31), centre = c(2.17, 1.83, 2.41)),
       observed_level = c(log_birth = -0.463, sd = 0.21))
}
# The offsets of F1c by hand: a loop over the karyotypes of D and the chromosomes.
kt_hand_offsets <- function(bundle, D) {
  co <- bundle$trend$coefficients; x <- bundle$trend$centre
  b1 <- co[2:4]; b2 <- co[5:7]
  eta <- vapply(D, function(k) { z <- kt_copies(k); s <- 0; for (c in 1:3) s <- s + b1[c] * (z[c] - x[c]) + b2[c] * (z[c] - x[c]) * (z[c] - x[c]); s }, 0)
  w <- bundle$nodes$cells_p0[match(D, bundle$nodes$k)]
  o <- eta - sum(w * eta) / sum(w)
  n <- bundle$nodes[match(D, bundle$nodes$k), ]
  lv <- bundle$observed_level[["log_birth"]]
  birth_c <- exp(lv + o); birth_b <- exp(lv)
  list(o = o, w = w, delta = (2 * n$self - 1) * (birth_c - birth_b) / n$v)
}

# ---- made-up counts of two time points (days 0 and 11), four chromosomes ---------------------------------------------------------------------

kt_counts <- function(rows) {
  m <- do.call(rbind, rows)
  storage.mode(m) <- "double"
  colnames(m) <- c("0", "11")
  m
}
# With starting cells off R_d: "6.2.2.2", "2.2.6.2", "2.4.4.2" are three or more steps from every frequent karyotype (dropped, off R_d); "5.2.2.2" is dropped but on R_d.
kt_counts_off <- function() kt_counts(list(`2.2.2.2` = c(611, 402), `3.2.2.2` = c(233, 318), `2.1.2.2` = c(87, 61), `2.2.3.2` = c(49, 133), `2.2.2.3` = c(31, 17),
                                          `3.2.2.3` = c(13, 29), `5.2.2.2` = c(3, 5), `6.2.2.2` = c(2, 4), `2.2.6.2` = c(4, 2), `2.4.4.2` = c(2, 1), `4.2.2.2` = c(6, 3)))
# Every starting karyotype within two steps of a frequent one (P0 lies in R_d).
kt_counts_in <- function() kt_counts(list(`2.2.2.2` = c(523, 341), `3.2.2.2` = c(197, 403), `2.3.2.2` = c(113, 57), `2.2.1.2` = c(41, 88), `3.3.2.2` = c(12, 23), `2.2.2.4` = c(3, 4)))

# ---- a made-up study folder -----------------------------------------------------------------------------------------------------------------

kt_code_path <- function(f) if (file.exists(file.path(KT_CODE, f))) file.path(KT_CODE, f) else file.path(KT_STUDY, f)

# `files`: what the code hashes and the scripts read. Returns the folder (below tempdir()).
kt_fake_study <- function(files, fs = file.path(normalizePath(tempdir()), "kt_study")) {
  unlink(fs, recursive = TRUE)
  for (f in unique(files)) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(kt_code_path(f), file.path(fs, f))) }
  for (d in c("design/tables", "isolation", "results_hpc/ua/ua_s2a_20261225", "stored", "data", "build")) dir.create(file.path(fs, d), recursive = TRUE, showWarnings = FALSE)
  w <- function(x, f) utils::write.table(x, file.path(fs, f), sep = "\t", quote = FALSE, row.names = FALSE)
  w(data.frame(population_id = c("popA", "popB", "popS"), split = c("development", "development", "sealed")), "design/tables/populations.tsv")
  w(data.frame(dataset_id = c("kt_own", "kt_cpl", "kt_sealed"), population_id = c("popA", "popB", "popS"), split = c("development", "development", "sealed")), "design/tables/datasets.tsv")
  w(data.frame(bias_dataset_id = "kt_bias", split = "sealed"), "design/tables/datasets_bias.tsv")
  w(data.frame(landscape_id = "land1", split = "sealed"), "design/tables/landscapes.tsv")
  writeLines(c("root\tkind", "/nowhere/kt_sealed_root\tmade_up"), file.path(fs, "isolation/SEALED.tsv"))
  fs
}

# The split guard over the made-up study's design tables, before a stored record is written or read.
kt_guard <- function(fs) {
  Sys.setenv(KN_STUDY = fs)
  source(file.path(KT_STUDY, "R", "kn_split_guard.R"))
  kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
}

# A stored record with its run record, as the earlier studies wrote them. Returns the sha256 of the record.
kt_store <- function(f, rec, items = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(rec, f)
  sha <- digest::digest(file = f, algo = "sha256")
  info <- do.call(kn_run2_info, c(list(status = "ok", result_sha256 = sha), items))
  utils::write.table(info, paste0(f, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  sha
}

# One made-up data set with its stored records: the default fit, K0 on the ABM, N and T. `coupled`: the fit record keeps the fit object. Returns the columns of the two task tables.
kt_dataset <- function(fs, id, pop, counts, coupled, beta = 5e-5) {
  seed_key <- paste0("fit|", id, "|karst|default")
  seed <- kn_run2_seed(seed_key)
  res <- kn_e2_run_karst(list(train = list(counts = counts), seed = seed, seed_key = seed_key, beta = beta), list())
  data_root <- "data"; rate <- "r1"; gen <- "made_up"
  df <- file.path(fs, data_root, "datasets", gen, paste0(id, ".rds"))
  data_sha <- kt_store(df, list(dataset_id = id, counts = counts))
  fit_rec <- list(dataset_id = id, seed = seed, seed_key = seed_key, beta_given = beta, minobs = res$minobs, map = res$map, extra = res$extra, state = if (coupled) res$state else NULL)
  fit_id <- paste0(id, "__fit__karst__default__none")
  fit_sha <- kt_store(file.path(fs, "stored", "fits", "karst", rate, paste0(fit_id, ".rds")), fit_rec)

  parent <- kl2g_parent(counts)
  keys <- kn_run2_fc_seed_keys(id); seeds <- kn_run2_seed(keys)
  ids <- data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)
  store_fc <- function(method, row_id, map, extra = list()) {
    e <- kn_e2_engine(map, parent, beta, KR2$horizons, seeds, keys, extra = extra)
    rec <- c(list(dataset_id = id, method = method, beta_fit = beta, beta_forecast = beta, fit_ids = ids, seeds = seeds, seed_keys = keys), e)
    kt_store(file.path(fs, "stored", "forecasts", method, rate, paste0(row_id, ".rds")), rec, list(`cmp:input_sha256:dataset` = data_sha))
  }
  k_id <- paste0(id, "__fc__karst__default__none")
  k_sha <- store_fc("karst", k_id, res$map[, c("k", "mean")])
  u <- unique(c(res$map$k, names(parent)))
  n_id <- paste0(id, "__fc__ref_neutral__default__none"); t_id <- paste0(id, "__fc__ref_true_landscape__both__none")
  n_sha <- store_fc("ref_neutral", n_id, data.frame(k = u, mean = 0.837, stringsAsFactors = FALSE), list(f0 = 0.837))
  t_sha <- store_fc("ref_true_landscape", t_id, data.frame(k = u, mean = 0.31 + 0.9 * ((seq_along(u) * 0.6180339) %% 1), stringsAsFactors = FALSE), list(f0 = 0.837))
  list(dataset_id = id, population_id = pop, base_seed = "bs1", condition_id = "c1", set = "made_up", rate_id = rate, generator = gen, design_id = "d1", split = "development", cutoff_day = 11,
       ua_group = if (coupled) "stageC_old" else "pool3", beta_own = beta, data_root = data_root, k_root = "stored", k_id = k_id, k_sha = k_sha, fit_root = "stored", fit_id = fit_id, fit_sha = fit_sha,
       n_root = "stored", n_id = n_id, n_sha = n_sha, t_root = "stored", t_id = t_id, t_sha = t_sha)
}

# A stored record changed by `change`, with a run record that matches it; `use` gets the new sha256. The record is put back afterwards.
kt_altered <- function(f, change, use) {
  keep <- list(readBin(f, "raw", file.size(f)), readLines(paste0(f, ".run.tsv")))
  on.exit({ writeBin(keep[[1L]], f); writeLines(keep[[2L]], paste0(f, ".run.tsv")) })
  items <- utils::read.delim(paste0(f, ".run.tsv"), stringsAsFactors = FALSE, colClasses = "character")
  saveRDS(change(readRDS(f)), f)
  sha <- digest::digest(file = f, algo = "sha256")
  items$value[items$item == "result_sha256"] <- sha
  utils::write.table(items, paste0(f, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  use(sha)
}

kt_table <- function(fs, name, rows) {
  f <- file.path(fs, name)
  utils::write.table(do.call(rbind, lapply(rows, function(r) as.data.frame(r, stringsAsFactors = FALSE))), f, sep = "\t", quote = FALSE, row.names = FALSE)
  f
}
# The forecast rows of one data set.
kt_fc_row <- function(ds, task, arm, engine) c(list(task = task, row_id = kua2_fc_row_id(ds$dataset_id, arm, engine), kind = "forecast", ua_arm = arm, ua_engine = engine), ds)
