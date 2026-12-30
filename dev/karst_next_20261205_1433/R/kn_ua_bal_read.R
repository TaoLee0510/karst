# kn_ua_bal_read.R -- line UA: the small reading of wrong signs with balance_level = "free" (design/D_UA_BAL.md 46ac6dc3). By the main session, 2026-12-29. No rule is attached.
# The definitions are the frozen ones of module M2 (R/kn_ua_m2_*_Ver4.R), sourced by hash; new here: the fourth fit (B), its predict() call, the tables.
#
#   Rscript R/kn_ua_bal_read.R list                 the 338 data sets joined to the map tables of module M2: writes bal_rows.tsv (task, 10 data sets per task, own first)
#   Rscript R/kn_ua_bal_read.R read TASK            counts of one task: parts/task_<n>.rds
#   Rscript R/kn_ua_bal_read.R table                checks K1 to K4, the tables of part 4
#   R_LIBS: the karst library of the default fits (own lib_d2_base, coupled lib_l2d_form3), then lib_alfak_dev_f93b2d2. The screen gets states and counts of checks only.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(loadNamespace("matrixStats"))
source(file.path(KN_STUDY, "R", "kn_ua_m2_lib_Ver4.R"))
kum_load(KN_STUDY)
KB <- list(label = "ua_bal_20261229", spec = "design/D_UA_BAL.md", spec_sha256 = "46ac6dc3a7ab7ee03d904e94660161a0b8007edeac0d8491268b9bd25947613e",
           m2 = "results_hpc/ua/ua_s3m2_20261229", b = "results_hpc/ua/ua_s2a2_20261226", n = 338L, per_task = 10L, fits = c("D", "B", "N", "T"),
           pins = c(`R/kn_ua_m2_run_Ver4.R` = "77a3057b0c7b3ed1791ea5126b9677a8dfea19e7bb9e34a3d0cd00b6588f26b9", `R/kn_ua_m2_score_Ver4.R` = "8378fa6e7b7473294bd6f598dc54bbe9dc3b96ab3458899d4f703aeb2b78937b"))
stopifnot(identical(kum_sha(file.path(KN_STUDY, KB$spec)), KB$spec_sha256))
for (f in names(KB$pins)) { if (!identical(kum_sha(file.path(KN_STUDY, f)), KB$pins[[f]])) kum_stop(paste("refused: a sourced file differs from its pin:", f)); sys.source(file.path(KN_STUDY, f), globalenv()) }
args <- commandArgs(trailingOnly = TRUE)
mode <- args[[1L]]
if (mode == "read") kax_pkg_load()
kub22_guard_on(KN_STUDY)
kn_split_guard_start()
root <- file.path(KN_STUDY, "results_hpc", "ua", KB$label)
write_new <- function(x, f) { if (file.exists(f)) kum_stop(paste("refused: the file exists:", basename(f))); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }

# ---- one data set -----------------------------------------------------------------------------------------------------------------------------------
kbal_one <- function(study, row, cells, pkg, g3_build) {
  d <- row$dataset_id
  interval <- kus_interval_of(row$design_id)
  cpl <- row$pop == "cpl"
  meta <- data.frame(dataset_id = d, pop = row$pop, set = row$set, base = as.character(row$base_seed), rate_id = row$rate_id, truth = "ok", st_D = NA_character_, st_B = NA_character_, st_N = NA_character_,
                     st_T = NA_character_, four = FALSE, same_object = NA, b_domain = NA, stringsAsFactors = FALSE)
  out <- function(counts = NULL, changes = NULL) list(meta = meta, counts = counts, changes = changes)
  f0 <- function(a) kn_run2_out_file(kl2g_abs(row$fit_root, study), list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = row[[paste0("fit_", a)]]))
  f3 <- kn_run2_out_file(file.path(study, KUM$g3_roots[[row$pop]]), list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = paste0(d, "__fit__karst__default__", KUM$form)))
  v0 <- if (cpl) KAX$cpl_variant else "default"
  fits <- list(D = kum_map_fit(f0("default"), d, "default", v0), N = kum_map_fit(f3, d, "default", KUM$form, need_fit = TRUE), T = kum_map_fit(f0("oracle"), d, "oracle", v0))
  for (k in names(fits)) meta[[paste0("st_", k)]] <- fits[[k]]$status
  # B: the stored fit object with balance_level = "free", tied to its bundle record
  s2a2 <- file.path(study, KB$b)
  bun <- kus_read_completed(kua22_bundle_file(NA_character_, s2a2, "balance_free", row$rate_id, d))
  bf <- kua22_fit_file(s2a2, "balance_free", row$rate_id, d)
  if (is.null(bun) || !file.exists(bf)) { meta$st_B <- "missing"; return(out()) }
  if (!identical(as.character(bun$rec$dataset_id), d) || !identical(bun$rec$ua_fit, "balance_free") || !all(bun$rec$checks$pass %in% TRUE)) kum_stop(paste(d, ": the bundle of the free balance is not in order"))
  if (!identical(kn_run2_sha256(bf), as.character(bun$rec$fit_sha256))) kum_stop(paste(d, ": the free-balance fit differs from its bundle record"))
  B <- readRDS(bf); meta$st_B <- "ok"

  tr <- kus_read_completed(file.path(kl2g_abs(row$truth_root, study), "truths", "truth", row$rate_id, paste0(d, "__truth.rds")))
  if (is.null(tr) || !identical(as.character(tr$rec$dataset_id), d)) kum_stop(paste(d, ": no truth object of this data set"))
  if (!identical(as.character(tr$rec$status), "ok") || is.null(tr$rec$truth)) { meta$truth <- "error"; return(out()) }
  truth <- tr$rec$truth
  valid <- truth$truth_valid %in% TRUE
  if (!cpl) valid <- kd4_join_truth_cells(data.frame(condition_id = row$condition_id, design_id = row$design_id, generator = row$generator, rate_level = row$rate_id, truth_valid = valid, stringsAsFactors = FALSE), cells)$truth_valid
  if (!isTRUE(valid)) { meta$truth <- "invalid"; return(out()) }
  if (!all(vapply(fits, function(z) z$status == "ok", NA))) return(out())

  ds <- kl2g_read_counts(row$data_root, study, row$generator, d)
  if (!identical(kn_run2_record_value(bun$run, "cmp:input_sha256:dataset"), ds$sha)) kum_stop(paste(d, ": the free-balance fit was made from another data set"))
  kax_check_nodes(truth$nodes, ds$counts, d)
  th <- attr(kax_edges(truth, d), "theta")
  if (!("multiplier" %in% names(truth$nodes))) truth$nodes$multiplier <- rep(NA_real_, nrow(truth$nodes))
  dom <- list()
  for (k in names(fits)) {
    r <- fits[[k]]$rec
    if (!identical(fits[[k]]$data_sha, ds$sha)) kum_stop(paste(d, k, ": the data set is not the one of the fit"))
    if (!identical(as.character(r$extra$build$build_id), if (k == "N") g3_build else pkg$build_id)) kum_stop(paste(d, k, ": another karst build than the library of its form"))
    dom[[k]] <- kax_domain(ds$counts, r$domain, pkg$domain, interval, paste(d, k), if (is.null(r$state)) NULL else r$state$fit$dropped)
  }
  if (!setequal(dom$D$domain, dom$T$domain) || !setequal(dom$D$majors, dom$T$majors)) kum_stop(paste(d, ": the two rates have another domain"))
  # K3: the domain of B is that of D
  meta$b_domain <- setequal(as.character(B$summary$karyotype), dom$D$domain)
  if (!meta$b_domain) kum_stop(paste(d, ": the free-balance fit has another domain"))
  keys <- as.character(fits$D$rec$prediction$karyotype)
  pv <- function(fit) { p <- stats::predict(fit, keys); if (!identical(as.character(p$karyotype), keys)) kum_stop(paste(d, ": predict() returns other labels")); v <- stats::setNames(as.numeric(p$relative_fitness), keys); v[!is.finite(v)] <- NA_real_; v }
  # K2: the same call on the stored default fit object gives the stored values bit for bit
  obj <- fits$D$rec$state$fit
  if (is.null(obj)) { g <- kua22_fit_file(s2a2, "default", row$rate_id, d); if (file.exists(g)) obj <- readRDS(g) }
  if (!is.null(obj)) { meta$same_object <- identical(pv(obj), l2d_pred_vec(fits$D$rec)); if (!meta$same_object) kum_stop(paste(d, ": predict() does not give the stored values of the default fit")) }
  Fv <- list(D = l2d_pred_vec(fits$D$rec), B = pv(B), N = l2d_pred_vec(fits$N$rec), T = l2d_pred_vec(fits$T$rec))
  bt <- vapply(fits, function(z) as.numeric(z$rec$beta_given), 0)
  if (!isTRUE(bt[["D"]] == bt[["N"]]) || !isTRUE(abs(bt[["D"]] - KR2$beta_default) <= 1e-12)) kum_stop(paste(d, ": D and N were not fitted at the default rate"))
  beta <- c(D = bt[["D"]], B = bt[["D"]], N = bt[["N"]], T = bt[["T"]])
  meta$four <- TRUE
  X <- lapply(stats::setNames(KB$fits, KB$fits), function(k) kax_units(truth$nodes, dom$T$domain, dom$T$majors, Fv, Fv[[k]], beta[[k]], th, interval))
  counts <- do.call(rbind, lapply(KB$fits, function(k) { z <- kum_counts(X[[k]]); z <- z[z$nodes == "study" & z$cell == "onesided", ]; data.frame(dataset_id = d, fit = k, n_den = z$n_low_den, n_low = z$n_low, n_high = z$n_high,
                                                                                                                                            n_sign_den = z$n_sign_den, n_sign = z$n_sign, stringsAsFactors = FALSE) }))
  ch <- cbind(data.frame(dataset_id = d, stringsAsFactors = FALSE), kum_changes(X$D, X$B))
  out(counts, ch)
}

# ---- the tables -------------------------------------------------------------------------------------------------------------------------------------
KB$faults <- list(S = list(num = "n_sign", den = "n_sign_den"), W = list(num = c("n_low", "n_high"), den = "n_den"), low = list(num = "n_low", den = "n_den"), high = list(num = "n_high", den = "n_den"))
kbal_groups <- function(M) {
  g <- list()
  for (s in KUM$sets) { g[[length(g) + 1L]] <- list(set = s, by = "all", level = "all", ids = M$dataset_id[M$set == s])
    if (s == "own_pool3") for (r in sort(unique(M$rate_id[M$set == s]))) g[[length(g) + 1L]] <- list(set = s, by = "true_rate", level = r, ids = M$dataset_id[M$set == s & M$rate_id == r]) }
  g
}
kbal_table <- function(M, C) {
  C$base <- M$base[match(C$dataset_id, M$dataset_id)]
  do.call(rbind, lapply(kbal_groups(M), function(g) do.call(rbind, lapply(names(KB$faults), function(k) {
    f <- KB$faults[[k]]; x <- C[C$dataset_id %in% g$ids, ]
    v <- lapply(stats::setNames(KB$fits, KB$fits), function(q) { y <- x[x$fit == q, ]; kax_pooled(data.frame(base = y$base, den = y[[f$den]], num = rowSums(y[, f$num, drop = FALSE]))) })
    for (q in KB$fits) if (!identical(v[[q]][c("base", "den", "n_ds")], v$D[c("base", "den", "n_ds")])) kum_stop("the four fits do not have the same pairs by base")
    s <- kum_diff_stats(v$D$base, v$B$value - v$D$value, paste("UA|BAL|map", g$set, sep = "|"), 0.95)
    mean0 <- function(z) if (length(z)) mean(z) else NA_real_
    few <- s$n_bases < KUM_MIN_BASES
    data.frame(set = g$set, by = g$by, level = g$level, fault = k, n_bases = s$n_bases, n_data_sets = sum(v$D$n_ds), n_pairs = sum(v$D$den), share_D = mean0(v$D$value), share_B = mean0(v$B$value),
               share_N = mean0(v$N$value), share_T = mean0(v$T$value), diff_mean = s$diff_mean, lo = s$lo, hi = s$hi, diff_median = s$diff_median, note = if (few) "too few landscapes" else "", stringsAsFactors = FALSE)
  }))))
}
kbal_changes <- function(M, C, G) do.call(rbind, lapply(kbal_groups(M), function(g) do.call(rbind, lapply(c("S", "W"), function(k) {
  f <- KB$faults[[k]]; x <- C[C$dataset_id %in% g$ids, ]; n <- vapply(KB$fits, function(q) sum(x[x$fit == q, f$num]), 0); h <- G[G$dataset_id %in% g$ids & G$fault == k, ]
  if (sum(h$n_default) != n[["D"]] || sum(h$n_new_form) != n[["B"]] || sum(h$n_elig) != sum(x[x$fit == "D", f$den])) kum_stop("the counts and the changes disagree")
  data.frame(set = g$set, by = g$by, level = g$level, fault = k, n_pairs = sum(h$n_elig), n_D = n[["D"]], n_B = n[["B"]], n_N = n[["N"]], n_T = n[["T"]], n_repaired = sum(h$n_repaired), n_new = sum(h$n_new), stringsAsFactors = FALSE)
}))))

# ---- modes ------------------------------------------------------------------------------------------------------------------------------------------
if (mode == "list") {
  ids <- unlist(lapply(1:2, function(i) kl2g_read_table(file.path(KN_STUDY, KB$b, "tables", sprintf("tasks_ua_s2a2_bundle_balance_free_lib%d.tsv", i)))$dataset_id))
  R <- do.call(rbind, lapply(c("own", "cpl"), function(p) kl2g_read_table(file.path(KN_STUDY, KB$m2, "tables", sprintf("tasks_ua_m2_map_%s.tsv", p)))))
  if (length(ids) != KB$n || anyDuplicated(ids) || !all(table(R$dataset_id[R$dataset_id %in% ids]) == 1L) || !all(ids %in% R$dataset_id)) kum_stop("K1: the 338 data sets are not each once in the map tables")
  R <- R[R$dataset_id %in% ids, ]
  n_own <- sum(R$pop == "own"); R$task <- c(ceiling(seq_len(n_own) / KB$per_task), ceiling(n_own / KB$per_task) + ceiling(seq_len(nrow(R) - n_own) / KB$per_task))
  dir.create(file.path(root, "parts"), recursive = TRUE, showWarnings = FALSE)
  write_new(R, file.path(root, "bal_rows.tsv"))
  cat("K1 holds:", nrow(R), "data sets; by set:", paste(names(table(R$set)), table(R$set), collapse = ", "), "; tasks own 1 to", max(R$task[R$pop == "own"]), ", coupled to", max(R$task), "\n")
} else if (mode == "read") {
  task <- as.integer(args[[2L]]); f <- file.path(root, "parts", sprintf("task_%d.rds", task))
  R <- kl2g_read_table(file.path(root, "bal_rows.tsv")); R <- R[R$task == task, ]
  if (!nrow(R) || length(unique(R$pop)) != 1L) kum_stop("no rows of one population for this task")
  if (file.exists(f)) kum_stop("refused: the part exists")
  cells <- NULL
  if (R$pop[1L] == "own") { cf <- file.path(KN_STUDY, KAX$cells); if (!identical(kn_run2_sha256(cf), KAX$cells_sha256)) kum_stop("truth_cells.tsv differs from its pin"); cells <- kl2g_read_plain(cf) }
  pkg <- kax_pkg(); g3 <- kua2_build_id_at(file.path(KN_STUDY, KUM$g3_lib), "karst")
  p <- lapply(seq_len(nrow(R)), function(i) kbal_one(KN_STUDY, as.list(R[i, ]), cells, pkg, g3))
  kn_run2_atomic_rds(list(task = task, code = kum_sha(file.path(KN_STUDY, "R", "kn_ua_bal_read.R")), meta = do.call(rbind, lapply(p, `[[`, "meta")), counts = do.call(rbind, lapply(p, `[[`, "counts")),
                          changes = do.call(rbind, lapply(p, `[[`, "changes"))), f)
  cat("task", task, ":", nrow(R), "data sets, with all four fits", sum(vapply(p, function(z) z$meta$four, NA)), "\n")
} else if (mode == "table") {
  R <- kl2g_read_table(file.path(root, "bal_rows.tsv"))
  P <- lapply(sort(unique(R$task)), function(i) readRDS(file.path(root, "parts", sprintf("task_%d.rds", i))))
  code <- unique(vapply(P, `[[`, "", "code")); if (!identical(code, kum_sha(file.path(KN_STUDY, "R", "kn_ua_bal_read.R")))) kum_stop("the parts were made by other code")
  M <- do.call(rbind, lapply(P, `[[`, "meta")); C <- do.call(rbind, lapply(P, `[[`, "counts")); G <- do.call(rbind, lapply(P, `[[`, "changes"))
  if (!setequal(M$dataset_id, R$dataset_id) || anyDuplicated(M$dataset_id) || nrow(M) != KB$n) kum_stop("the parts do not hold the 338 data sets once")
  cat("K2: predict() on the stored default object, bit for bit:", sum(M$same_object %in% TRUE), "data sets; no object stored:", sum(is.na(M$same_object) & M$four), "\n")
  cat("K3: hash, data set, rate and domain of the free-balance fits:", sum(M$b_domain %in% TRUE), "in order\n")
  cat("states:\n"); print(as.data.frame(table(set = M$set, truth = M$truth, D = M$st_D, B = M$st_B, N = M$st_N, T = M$st_T, four = M$four), stringsAsFactors = FALSE) |> subset(Freq > 0), row.names = FALSE)
  # K4 against the map records of module M2
  S <- do.call(rbind, lapply(c("own", "cpl"), function(p) do.call(rbind, lapply(Sys.glob(file.path(KN_STUDY, KB$m2, "map_units_u1", p, "task_*.rds")), function(f) { z <- readRDS(f)$counts; z[z$dataset_id %in% M$dataset_id & z$rule == "four" & z$nodes == "study" & z$cell == "onesided", ] }))))
  S$fit <- ifelse(S$form == "U0" & S$arm == "default", "D", ifelse(S$form == "U3" & S$arm == "default", "N", ifelse(S$form == "U0", "T", NA))); S <- S[!is.na(S$fit), ]
  A <- C[C$fit != "B", ]; j <- match(paste(A$dataset_id, A$fit), paste(S$dataset_id, S$fit))
  same <- !is.na(j) & A$n_den == S$n_low_den[j] & A$n_low == S$n_low[j] & A$n_high == S$n_high[j] & A$n_sign_den == S$n_sign_den[j] & A$n_sign == S$n_sign[j]
  cat("K4: rows compared with module M2:", nrow(A), "; equal:", sum(same), "; only here:", sum(is.na(j)), "; only there:", sum(!(paste(S$dataset_id, S$fit) %in% paste(A$dataset_id, A$fit))), "; pairs here and there:",
      sum(A$n_den[A$fit == "D"]), sum(S$n_low_den[S$fit == "D"]), "\n")
  if (!all(same)) { cat("data sets that differ:\n"); print(unique(A$dataset_id[!same])) }
  C <- cbind(M[match(C$dataset_id, M$dataset_id), c("set", "base", "rate_id")], C); C <- C[, c("dataset_id", "set", "base", "rate_id", "fit", "n_den", "n_low", "n_high", "n_sign_den", "n_sign")]
  V <- M[M$four, ]
  dg <- options(digits = 17)
  write_new(kbal_table(V, C), file.path(root, "bal_table.tsv")); write_new(kbal_changes(V, C, G), file.path(root, "bal_changes.tsv")); write_new(C, file.path(root, "bal_counts.tsv"))
  write_new(cbind(M, n_pairs = C$n_den[match(paste(M$dataset_id, "D"), paste(C$dataset_id, C$fit))]), file.path(root, "bal_status.tsv"))
  options(dg)
  for (f in c("bal_table.tsv", "bal_changes.tsv", "bal_counts.tsv", "bal_status.tsv")) cat(kum_sha(file.path(root, f)), f, "\n")
} else stop("usage: kn_ua_bal_read.R list | read TASK | table", call. = FALSE)
