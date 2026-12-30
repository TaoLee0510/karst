# kn_ua_bal_second_Ver3.R (Ver2: K3 also read the bundle's source row of the default fit, and bal_changes had the two directions, which the design gives to bal_table only) (Ver1 stopped at K1: the map tables hold all data sets of module M2; they are now cut to the frame) -- line UA, small reading D_UA_BAL: the independent second program (agent UA_B.2, brief briefs/UA_B.2.md).
# Written from design/D_UA_BAL.md, design/D_UA_M2_RUN_r4.md part 3 as carried by R/kn_ua_m2_second_Ver4.R, and the brief. R/kn_ua_bal_read.R was not opened.
# Sources R/kn_ua_m2_second_Ver4.R (frozen; not edited) for the record readers, the package majors, the pairs and the comparison helpers.
#
#   Rscript R/kn_ua_bal_second_Ver3.R read    --pop own|cpl --chunk K --of N   (R_LIBS = karst library of the population, then alfak-dev)
#   Rscript R/kn_ua_bal_second_Ver3.R tables
#   Rscript R/kn_ua_bal_second_Ver3.R compare
# Run from the study folder. Output only under results_hpc/ua/ua_bal_20261229/second/. No result value is printed.

UB <- list(label = "ua_bal_20261229", m2 = "ua_s3m2_20261229", s2a2 = "ua_s2a2_20261226", m2_sha = "8335f8c9ebedcca67145710376fddbd640f7d1382a4dd6f7626615250e629113",
           fits = c(D = "U0_default", B = "B", N = "U3_default", T = "U0_oracle"), faults = c("S", "W", "low", "high"),
           sets = c("own_pool3", "cpl_old15", "bg-G", "bg-MG"), n_frame = 338L)

ub_out <- function(study) file.path(study, "results_hpc", "ua", UB$label, "second")

# the frame: development rows of the two bundle tables of the option, through the guard
ub_frame <- function(study) um_bind(lapply(1:2, function(j)
  kl2g_read_table(file.path(study, "results_hpc", "ua", UB$s2a2, "tables", sprintf("tasks_ua_s2a2_bundle_balance_free_lib%d.tsv", j)))))

ub_one <- function(study, row, cells, pkg, frame) {
  id <- row$dataset_id
  fr <- frame[frame$dataset_id == id, , drop = FALSE]
  if (nrow(fr) != 1L) um_stop("not one row of the frame: ", id)
  if (fr$rate_id != row$rate_id) um_stop("another rate in the frame: ", id)
  files <- um_fit_files(study, row)[c("U0_oracle", "U0_default", "U3_default")]
  read <- lapply(files, um_completed)
  recs <- lapply(read, function(z) z$rec)
  for (n in names(recs)) if (!is.null(recs[[n]]$dataset_id) && !identical(as.character(recs[[n]]$dataset_id), id)) um_stop("a fit record holds another data set")
  state <- c(T = um_fit_state(recs$U0_oracle, "U0"), D = um_fit_state(recs$U0_default, "U0"), N = um_fit_state(recs$U3_default, "U3"))
  truth <- um_truth_of(study, row)
  valid <- !is.null(truth) && isTRUE(truth$truth_valid)
  if (valid && row$pop == "own") valid <- !um_cell_invalid(row, cells)
  tstat <- if (is.null(truth)) "truth_error" else if (!valid) "truth_invalid" else "ok"
  # K3: the fit with the option, against its bundle record
  f <- file.path(study, "results_hpc", "ua", UB$s2a2, "fits_default", "balance_free", row$rate_id, paste0(id, "__ua__fit.rds"))
  g <- file.path(study, "results_hpc", "ua", UB$s2a2, "maps_default", "balance_free", row$rate_id, paste0(id, "__ua__bundle.rds"))
  sB <- "missing"; fit <- NULL; k3 <- NA; k2 <- NA; kn_diff <- NA_integer_; vB <- NULL
  if (file.exists(f)) {
    fit <- readRDS(f); sha <- kn_run2_sha256(f)
    bun <- um_completed(g)$rec
    k3 <- !is.null(bun) && identical(as.character(bun$dataset_id), id) && identical(as.character(bun$fit_sha256), sha)
    sB <- "ok"
  }
  if (state[["D"]] == "ok" && !is.null(fit)) {
    pd <- recs$U0_default$prediction
    ky <- as.character(pd$karyotype)
    p <- stats::predict(fit, ky)
    vB <- stats::setNames(as.numeric(p$relative_fitness), as.character(p$karyotype))
    vB[!is.finite(vB)] <- NA_real_
    if (!is.null(truth)) kn_diff <- length(setdiff(as.character(truth$nodes$karyotype), ky)) + length(setdiff(ky, as.character(truth$nodes$karyotype)))
    obj <- l2d_get(l2d_get(recs$U0_default, "state"), "fit")
    if (!is.null(obj)) {
      q <- stats::predict(obj, ky)
      k2 <- identical(as.character(q$karyotype), ky) && identical(as.numeric(q$relative_fitness), as.numeric(pd$fitness))
    }
    dB <- as.character(fit$summary$karyotype); dD <- as.character(unlist(recs$U0_default$domain))
    k3 <- isTRUE(k3) && setequal(dB, dD)
  }
  status <- data.frame(dataset_id = id, set = row$set, pop = row$pop, base = as.character(row$base_seed), rate_id = row$rate_id, truth = tstat,
                       D = state[["D"]], B = sB, N = state[["N"]], T = state[["T"]], n_pairs = 0L, k2 = k2, k3 = k3, nodes_differ = kn_diff,
                       stringsAsFactors = FALSE)
  res <- list(status = status, counts = NULL, changes = NULL)
  if (!(tstat == "ok" && all(state == "ok") && sB == "ok" && !is.null(vB))) return(res)
  mj <- um_majors_one(study, row, pkg)
  if (is.null(mj)) um_stop("no majors: ", id)
  preds <- list(D = l2d_pred_vec(recs$U0_default), B = vB, N = l2d_pred_vec(recs$U3_default), T = l2d_pred_vec(recs$U0_oracle))
  theta <- as.numeric(truth$summary$theta)
  if (length(theta) != 1L || !is.finite(theta)) um_stop("the truth object has no threshold: ", id)
  dom <- as.character(unlist(recs$U0_default$domain))
  sk <- um_skeleton(truth, dom, preds, mj$n_major)
  if (!nrow(sk$units)) { res$counts <- ub_zero(status, "counts"); res$changes <- ub_zero(status, "changes"); return(res) }
  S <- lapply(preds, function(v) um_sides(sk$units, v, theta))
  res$status$n_pairs <- as.integer(um_count(S$D, "onesided", theta)[["n_low_den"]])
  res$counts <- um_bind(lapply(names(S), function(n) cbind(status[, c("dataset_id", "set", "base", "rate_id")], fit = n,
    as.data.frame(t(um_count(S[[n]], "onesided", theta)))[c("n_low_den", "n_low", "n_high", "n_sign_den", "n_sign")])))
  names(res$counts)[names(res$counts) == "n_low_den"] <- "n_den"
  s <- lapply(S, function(x) x[um_in_cell(x, "onesided") & is.finite(x$p) & is.finite(x$t), , drop = FALSE])
  if (!all(vapply(s, function(x) identical(paste(x$major, x$chrom), paste(s$D$major, s$D$chrom)), NA))) um_stop("the fits have other pairs: ", id)
  res$changes <- um_bind(lapply(UB$faults, function(ft) {
    el <- if (ft == "S") abs(s$D$t) >= theta else rep(TRUE, nrow(s$D))
    bad <- lapply(s, function(x) switch(ft, S = x$p * x$t < 0, W = abs(x$p - x$t) >= theta, low = x$p - x$t <= -theta, high = x$p - x$t >= theta)[el])
    data.frame(dataset_id = id, fault = ft, n_pairs = sum(el), n_D = sum(bad$D), n_B = sum(bad$B), n_N = sum(bad$N), n_T = sum(bad$T),
               n_repaired = sum(bad$D & !bad$B), n_new = sum(!bad$D & bad$B), stringsAsFactors = FALSE)
  }))
  res
}
ub_zero <- function(status, what) if (what == "counts") cbind(status[rep(1L, 4L), c("dataset_id", "set", "base", "rate_id")], fit = names(UB$fits),
    n_den = 0L, n_low = 0L, n_high = 0L, n_sign_den = 0L, n_sign = 0L, row.names = NULL) else
  data.frame(dataset_id = status$dataset_id, fault = UB$faults, n_pairs = 0L, n_D = 0L, n_B = 0L, n_N = 0L, n_T = 0L, n_repaired = 0L, n_new = 0L, stringsAsFactors = FALSE)

ub_read <- function(study, pop, chunk, of, pkg) {
  out <- file.path(ub_out(study), "parts", sprintf("chunk_%d_of_%d_%s.rds", chunk, of, pop))
  if (file.exists(out)) { cat("part exists, kept\n"); return(invisible()) }
  tab <- um_map_table(um_root(study, UB$m2))
  if (anyDuplicated(tab$dataset_id)) um_stop("the map tables give a data set twice")
  frame <- ub_frame(study)
  if (nrow(frame) != UB$n_frame || anyDuplicated(frame$dataset_id) || !all(frame$dataset_id %in% tab$dataset_id)) um_stop("K1: the frame is not once in the map tables")
  tab <- tab[tab$dataset_id %in% frame$dataset_id, , drop = FALSE]
  mine <- um_chunk_rows(tab, chunk, of); mine <- mine[mine$pop == pop, , drop = FALSE]
  cells <- kl2g_read_plain(file.path(study, UM$cells_map))
  res <- lapply(seq_len(nrow(mine)), function(i) ub_one(study, mine[i, , drop = FALSE], cells, pkg, frame))
  um_save(lapply(stats::setNames(nm = c("status", "counts", "changes")), function(n) um_bind(lapply(res, `[[`, n))), out)
  cat(sprintf("chunk %d of %d, %s: %d data sets\n", chunk, of, pop, nrow(mine)))
}

# one row of bal_table; d: one row per data set: base, den, D, B, N, T (numerators)
ub_reading <- function(d, set) {
  out <- data.frame(n_bases = 0L, n_data_sets = 0L, n_pairs = 0L, share_D = NA_real_, share_B = NA_real_, share_N = NA_real_, share_T = NA_real_,
                    diff_mean = NA_real_, lo = NA_real_, hi = NA_real_, diff_median = NA_real_, note = NA_character_, stringsAsFactors = FALSE)
  d <- d[d$den > 0, , drop = FALSE]
  if (nrow(d)) {
    ids <- um_radix(d$base); f <- factor(d$base, levels = ids)
    sm <- function(v) as.vector(tapply(v, f, sum))
    den <- sm(d$den); nds <- as.vector(table(f)); keep <- den >= UM$min_pairs & nds >= UM$min_ds
    if (any(keep)) {
      sh <- lapply(stats::setNames(nm = names(UB$fits)), function(a) (sm(d[[a]]) / den)[keep])
      bases <- ids[keep]; diff <- sh$B - sh$D
      out$n_bases <- length(bases); out$n_data_sets <- sum(nds[keep]); out$n_pairs <- as.integer(sum(den[keep]))
      for (a in names(sh)) out[[paste0("share_", a)]] <- mean(sh[[a]])
      out$diff_mean <- mean(diff); out$diff_median <- stats::median(diff)
      if (length(bases) >= UM$min_base) {
        idx <- fm_boot_indices(bases, paste0("UA|BAL|map|", set), 10000L)$idx
        q <- um_q(rowMeans(matrix(diff[idx], nrow = nrow(idx))), 0.95); out$lo <- q[1L]; out$hi <- q[2L]
      }
    }
  }
  if (out$n_bases < UM$min_base) out$note <- "too few landscapes"
  out
}

ub_tables <- function(study) {
  out <- ub_out(study)
  fs <- list.files(file.path(out, "parts"), pattern = "\\.rds$", full.names = TRUE)
  of <- unique(sub(".*_of_([0-9]+)_.*", "\\1", basename(fs)))
  if (length(of) != 1L || length(fs) != 2L * as.integer(of)) um_stop("the parts are not complete")
  P <- lapply(fs, readRDS)
  A <- lapply(stats::setNames(nm = c("status", "counts", "changes")), function(n) um_bind(lapply(P, `[[`, n)))
  st <- A$status[order(A$status$dataset_id, method = "radix"), ]
  if (nrow(st) != UB$n_frame || anyDuplicated(st$dataset_id)) um_stop("K1: the parts do not hold the frame once")
  co <- A$counts[order(A$counts$dataset_id, match(A$counts$fit, names(UB$fits)), method = "radix"), ]
  ch <- A$changes
  j <- match(ch$dataset_id, st$dataset_id)
  ch$set <- st$set[j]; ch$base <- st$base[j]; ch$rate_id <- st$rate_id[j]
  tab <- list(); chg <- list()
  for (set in UB$sets) {
    groups <- list(list(by = "all", level = "all"))
    if (set == "own_pool3") groups <- c(groups, lapply(um_radix(st$rate_id[st$set == set]), function(l) list(by = "true_rate", level = l)))
    for (g in groups) for (ft in UB$faults) {
      x <- ch[ch$set == set & ch$fault == ft & (g$by == "all" | ch$rate_id == g$level), , drop = FALSE]
      key <- data.frame(set = set, by = g$by, level = g$level, fault = ft, stringsAsFactors = FALSE)
      d <- data.frame(base = x$base, den = x$n_pairs, D = x$n_D, B = x$n_B, N = x$n_N, T = x$n_T, stringsAsFactors = FALSE)
      tab[[length(tab) + 1L]] <- cbind(key, ub_reading(d, set))
      cols <- c("n_pairs", "n_D", "n_B", "n_N", "n_T", "n_repaired", "n_new")
      if (ft %in% c("S", "W")) chg[[length(chg) + 1L]] <- cbind(key, as.data.frame(as.list(colSums(x[, cols, drop = FALSE]))))
    }
  }
  um_write(um_bind(tab), file.path(out, "bal_table.tsv"))
  um_write(um_bind(chg), file.path(out, "bal_changes.tsv"))
  um_write(co, file.path(out, "bal_counts.tsv"))
  um_write(st, file.path(out, "bal_status.tsv"))
  cat(sprintf("data sets %d; read in all four fits %d; pairs %d; K2 compared %d, failed %d; K3 failed %d; data sets whose prediction and truth karyotypes differ %d\n",
              nrow(st), sum(st$dataset_id %in% co$dataset_id), sum(st$n_pairs), sum(!is.na(st$k2)), sum(st$k2 %in% FALSE), sum(st$k3 %in% FALSE),
              sum(st$nodes_differ > 0L, na.rm = TRUE)))
}

UB_KEYS <- list(bal_table = c("set", "by", "level", "fault"), bal_changes = c("set", "by", "level", "fault"), bal_counts = c("dataset_id", "fit"))
ub_compare <- function(study) {
  out <- ub_out(study); main <- dirname(out)
  detail <- list()
  res <- um_bind(lapply(names(UB_KEYS), function(n) {
    a <- um_tsv(file.path(out, paste0(n, ".tsv"))); b <- kl2g_read_plain(file.path(main, paste0(n, ".tsv")))
    k <- function(d) do.call(paste, c(lapply(UB_KEYS[[n]], function(z) trimws(d[[z]])), sep = "|"))
    miss_key <- setdiff(UB_KEYS[[n]], names(b))
    if (length(miss_key)) um_stop("main's ", n, " has no column ", paste(miss_key, collapse = ","), "; columns: ", paste(names(b), collapse = ","))
    ka <- k(a); kb <- k(b)
    i <- which(ka %in% kb); j <- match(ka[i], kb)
    bad <- rep(FALSE, length(i)); largest <- 0
    for (cn in setdiff(names(a), UB_KEYS[[n]])) {
      if (!cn %in% names(b)) { detail[[length(detail) + 1L]] <<- data.frame(table = n, what = "column only here", key = cn); next }
      x <- a[[cn]][i]; y <- b[[cn]][j]; x[x %in% c("", "NA")] <- NA; y[y %in% c("", "NA")] <- NA
      num <- all(is.na(x) | !is.na(um_num_of(x))) && all(is.na(y) | !is.na(um_num_of(y)))
      if (num) {
        x <- um_num_of(x); y <- um_num_of(y)
        d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, abs(x - y)))
        tol <- if (cn %in% c("lo", "hi")) 1e-9 else if (grepl("^share_|^diff_", cn)) 1e-12 else 0
        if (length(d)) largest <- max(largest, d)
        w <- d > tol
      } else w <- !((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & x == y))
      if (any(w)) detail[[length(detail) + 1L]] <<- data.frame(table = n, what = paste("differs:", cn), key = ka[i][w])
      bad <- bad | w
    }
    for (cn in setdiff(names(b), names(a))) detail[[length(detail) + 1L]] <<- data.frame(table = n, what = "column only there", key = cn)
    if (any(!ka %in% kb)) detail[[length(detail) + 1L]] <<- data.frame(table = n, what = "row only here", key = ka[!ka %in% kb])
    if (any(!kb %in% ka)) detail[[length(detail) + 1L]] <<- data.frame(table = n, what = "row only there", key = kb[!kb %in% ka])
    data.frame(table = n, rows_here = nrow(a), rows_there = nrow(b), compared = length(i),
               different = sum(bad) + sum(!ka %in% kb) + sum(!kb %in% ka) + sum(duplicated(ka)) + sum(duplicated(kb)), largest_difference = largest, stringsAsFactors = FALSE)
  }))
  um_write(res, file.path(out, "compare.tsv"))
  if (length(detail)) um_write(um_bind(detail), file.path(out, "compare_detail.tsv"))
  # counts only; the largest difference stays in the file
  print(res[, setdiff(names(res), "largest_difference")], row.names = FALSE)
  s <- kl2g_read_plain(file.path(main, "bal_status.tsv"))
  cat("columns of main's bal_status:", paste(names(s), collapse = ","), "\n")
  mine <- um_tsv(file.path(out, "bal_status.tsv"))
  if (all(c("dataset_id", "n_pairs") %in% names(s))) {
    m <- match(mine$dataset_id, s$dataset_id)
    cat(sprintf("status: data sets here %d, there %d; pair counts differ in %d\n", nrow(mine), nrow(s),
                sum(is.na(m)) + sum(um_num_of(mine$n_pairs[!is.na(m)]) != um_num_of(s$n_pairs[m[!is.na(m)]]), na.rm = TRUE)))
  }
  cat(if (sum(res$different) == 0) "AGREES\n" else "DIFFERS\n")
}

ub_main <- function(args) {
  what <- args[1L]; opt <- list(pop = NA_character_, chunk = "1", of = "1"); i <- 2L
  while (i < length(args)) { n <- sub("^--", "", args[i]); if (!n %in% names(opt)) stop("unknown option"); opt[[n]] <- args[i + 1L]; i <- i + 2L }
  if (!isTRUE(what %in% c("read", "tables", "compare"))) stop("usage: read|tables|compare")
  study <- normalizePath(getwd())
  prog <- file.path(study, "R", "kn_ua_m2_second_Ver4.R")
  if (!identical(digest::digest(file = prog, algo = "sha256"), UB$m2_sha)) stop("the sourced program is not the frozen one")
  source(prog)
  if (what == "read") um_pkg_load()      # before the guard starts
  um_setup(study)
  kn_split_guard_start()                 # already installed by um_setup; idempotent
  if (what == "read") ub_read(study, opt$pop, as.integer(opt$chunk), as.integer(opt$of), um_pkg()) else if (what == "tables") ub_tables(study) else ub_compare(study)
  invisible(TRUE)
}
if (sys.nframe() == 0L) ub_main(commandArgs(trailingOnly = TRUE))
