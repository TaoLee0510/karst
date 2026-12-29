# kn_l2d_gap_recompute.R -- plan L2d-GAP, step 3.2: independent re-computation of the score from the unit records, written from the rules
# (PLAN_L2d_GAP.md section 3; briefs/L2D_GAP_1.1.md; PLAN_L2d_AMENDMENT_4_r4.md 2.1, 2.6; briefs/L2D_GAP_3.2_Ver2.md), not from the scorer.
# Ver2 of R/kn_l2d_gap_recompute.R (which stays). Differs: the count of left-out resamples is given exactly where the share intervals are given (rule of the
# L2d main session, before any real number): at least 6 bases and a gap interval above 0; empty elsewhere.
# Own arithmetic; taken over on purpose: the resample indices (fm_boot_indices), R's default quantile, the guarded readers.
#
#   Rscript R/kn_l2d_gap_recompute_Ver2.R run --label DIR --tag uN --out OUT [--cells FILE] [--layer yes|no]
#   Rscript R/kn_l2d_gap_recompute_Ver2.R compare --mine OUT --theirs DIR [--names FILE]
#
# `run` writes long tables to OUT and prints only row counts and the counts of the layer check (no result of a comparison of methods).
# `compare` prints only, per table: rows compared, largest absolute difference, words that differ, rows on one side only.

local({
  if (!exists("KN_STUDY", envir = globalenv()) || !exists("fm_boot_indices", envir = globalenv())) {
    if (!nzchar(Sys.getenv("KN_STUDY"))) {
      this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
      Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    }
    s <- Sys.getenv("KN_STUDY")
    sys.source(file.path(s, "R", "kn_boot_guard.R"), envir = globalenv())
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R"))
      sys.source(file.path(s, "R", f), envir = globalenv())
  }
})

GR <- list(
  members = c("K", "T", "N", "Tstart", "Tmap", "Nmap", "Kfill"), new = c("Tstart", "Tmap", "Nmap", "Kfill"), days = c(11, 26, 70),
  measure = c(`11` = "forecast_h1", `26` = "forecast_h2", `70` = "forecast_h3"), invalid_label = "truth-invalid at this design",
  min_base = 6L, n_boot = 10000L, conf = 0.95, eps = 0.01, margin = 0.10, fail_share = 0.05, n_layer = 10L,
  cmp = list(`Kfill-K` = c("Kfill", "K"), `K-Nmap` = c("K", "Nmap"), `Kfill-N` = c("Kfill", "N"), `N-Nmap` = c("N", "Nmap"), `Tmap-Nmap` = c("Tmap", "Nmap")),
  form = c(`Kfill-K` = "Kfill", `K-Nmap` = "Nmap"))      # the comparisons that carry question C's words, with the member that can lack

gr_stop <- function(...) stop(paste0(...), call. = FALSE)

# ---- readings -----------------------------------------------------------------------------------------------------------------

# Names of the readings of a set and, for each, the units (rows of `u`) it holds.
gr_readings <- function(set, u) {
  r <- list(main = rep(TRUE, nrow(u)))
  for (d in GR$days) r[[paste0("day", d)]] <- u$horizon == d
  for (s in c("abm_karst", "abm_alfak")) r[[paste0("sim_", s)]] <- u$generator == s
  if (set == "own_pool3") {
    for (x in c("lit1", "lit2", "lit3")) r[[x]] <- u$rate_id == x
    for (x in c("iso", "chr", "ctx")) r[[x]] <- u$group == x
  } else {
    r$event_free <- u$event == "no"; r$event_with <- u$event == "yes"
    r$old15 <- u$seeds == "old"; r$new10 <- u$seeds == "new"
  }
  r
}

# ---- resampling and words ----------------------------------------------------------------------------------------------------

gr_quant <- function(x) { a <- (1 - GR$conf) / 2; if (!length(x)) c(NA_real_, NA_real_) else stats::quantile(x, c(a, 1 - a), names = FALSE) }
# n_boot x n matrix of the resampled per-base values
gr_res <- function(v, idx) matrix(v[idx], nrow = nrow(idx))
gr_row_medians <- function(M) {
  n <- ncol(M); v <- t(M)
  s <- matrix(v[order(col(v), v, method = "radix")], nrow = n)
  if (n %% 2L) s[(n + 1L) %/% 2L, ] else (s[n %/% 2L, ] + s[n %/% 2L + 1L, ]) / 2
}

gr_word_set <- function(n_base, gap_lo, ab_lo, ab_hi) {
  if (n_base < GR$min_base) return("not read")
  if (!isTRUE(gap_lo > 0)) return("no gap to divide")
  if (isTRUE(ab_lo > 0.5)) "mainly reach" else if (isTRUE(ab_hi < 0.5)) "mainly values" else "both, not separated"
}
# question C (Amendment 4, 2.1); `fail` comes before `not read`
gr_word_c <- function(fail, n_base, D, Dlo, Dhi, G, Glo) {
  if (isTRUE(fail)) return("fail")
  if (n_base < GR$min_base) return("not read")
  m <- GR$margin * G
  if (Glo > 0 && D > m && Dlo > 0) return("better")
  if (Glo > 0 && D < -m && Dhi < 0) return("worse")
  if (Glo > 0 && Dlo >= -m && Dhi <= m) return("no difference")
  if (Dlo > 0) return("ahead, size open")
  if (Dhi < 0) return("behind, size open")
  "not decided"
}
gr_word_place <- function(n_base, lo, hi) if (n_base < GR$min_base) "not read" else if (lo > 0) "above" else if (hi < 0) "below" else "not shown to differ"

# Own drawing code for the second look: another seed, another generator, another way to draw positions.
gr_own_draw <- function(n, set, n_boot = GR$n_boot) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv()) else NULL
  kind <- RNGkind()
  on.exit({ do.call(RNGkind, as.list(kind)); if (had) assign(".Random.seed", old, envir = globalenv()) }, add = TRUE)
  RNGkind("L'Ecuyer-CMRG")
  set.seed(strtoi(substr(digest::digest(paste0("L2G|recompute|draw2|", set), algo = "sha256", serialize = FALSE), 1L, 7L), 16L))
  matrix(as.integer(floor(stats::runif(n * n_boot) * n)) + 1L, nrow = n_boot, byrow = TRUE)
}

# ---- one set and reading ------------------------------------------------------------------------------------------------------

# `u`: the units of the reading (one row per data set and day) with columns base, valid, counted and one log score per member.
# `idx_fun(ids)`: the resample positions for the radix-sorted base ids.
gr_reading <- function(u, idx_fun) {
  x <- u[u$counted, , drop = FALSE]
  ids <- sort(unique(x$base), method = "radix"); n <- length(ids)
  f <- factor(x$base, levels = ids)
  per <- function(v) if (n) as.vector(rowsum(v, f, reorder = TRUE)) / tabulate(f, n) else numeric(0)
  a <- per(x$T - x$Tstart); b <- per(x$Tstart - x$Tmap); cc <- per(x$Tmap - x$K); g <- per(x$T - x$K)
  read <- n >= GR$min_base
  idx <- if (read) idx_fun(ids) else NULL
  st <- list(); add <- function(q, value, ci = c(NA_real_, NA_real_)) st[[q]] <<- data.frame(quantity = q, value = value, lo = ci[1L], hi = ci[2L], stringsAsFactors = FALSE)
  mn <- function(v) if (n) mean(v) else NA_real_
  md <- function(v) if (n) stats::median(v) else NA_real_
  add("n_units", nrow(x)); add("n_base", n)
  boot <- if (read) lapply(list(a = a, b = b, c = cc, gap = g), gr_res, idx = idx) else NULL
  means <- if (read) lapply(boot, rowMeans) else NULL
  none <- c(NA_real_, NA_real_)
  gap_ci <- if (read) gr_quant(means$gap) else none
  add("part_a", mn(a), if (read) gr_quant(means$a) else none)
  add("part_b", mn(b), if (read) gr_quant(means$b) else none)
  add("part_c", mn(cc), if (read) gr_quant(means$c) else none)
  add("gap", mn(g), gap_ci)
  add("median_a", md(a), if (read) gr_quant(gr_row_medians(boot$a)) else none)
  add("median_b", md(b), if (read) gr_quant(gr_row_medians(boot$b)) else none)
  add("median_c", md(cc), if (read) gr_quant(gr_row_medians(boot$c)) else none)
  add("median_gap", md(g), if (read) gr_quant(gr_row_medians(boot$gap)) else none)
  G <- mn(g); given <- isTRUE(G > 0); with_ci <- read && given && isTRUE(gap_ci[1L] > 0)
  keep <- if (read) means$gap > 0 else NULL
  num <- list(share_a = a, share_b = b, share_c = cc, share_ab = a + b)
  ab_ci <- none
  for (nm in names(num)) {
    value <- if (given) mn(num[[nm]]) / G else NA_real_
    ci <- if (with_ci) gr_quant(rowMeans(gr_res(num[[nm]], idx))[keep] / means$gap[keep]) else none
    if (nm == "share_ab") ab_ci <- ci
    add(nm, value, ci)
  }
  add("n_resample_gap_nonpos", if (with_ci) sum(!keep) else NA_real_)
  words <- list(set_word = gr_word_set(n, gap_ci[1L], ab_ci[1L], ab_ci[2L]))
  cmp <- list()
  for (nm in names(GR$cmp)) {
    p <- GR$cmp[[nm]]
    d <- per(x[[p[1L]]] - x[[p[2L]]])
    D <- md(d); Gm <- md(g)
    Dci <- if (read) gr_quant(gr_row_medians(gr_res(d, idx))) else none
    Gci <- if (read) gr_quant(gr_row_medians(boot$gap)) else none
    cmp[[nm]] <- data.frame(comparison = nm, quantity = c("D", "Gamma"), value = c(D, Gm), lo = c(Dci[1L], Gci[1L]), hi = c(Dci[2L], Gci[2L]), stringsAsFactors = FALSE)
    if (nm %in% names(GR$form)) {
      base_units <- u$valid & is.finite(u$K)
      lack <- base_units & !is.finite(u[[GR$form[[nm]]]])
      fail <- sum(base_units) > 0 && sum(lack) / sum(base_units) > GR$fail_share
      words[[nm]] <- gr_word_c(fail, n, D, Dci[1L], Dci[2L], Gm, Gci[1L])
    } else if (nm == "Kfill-N") words[[nm]] <- gr_word_place(n, Dci[1L], Dci[2L])
  }
  list(split = do.call(rbind, st), cmp = do.call(rbind, cmp),
       words = data.frame(quantity = names(words), word = unname(unlist(words)), stringsAsFactors = FALSE))
}

# ---- units from the records -----------------------------------------------------------------------------------------------------

gr_invalid_own <- function(cells) {
  z <- cells[cells$rate_set == "main" & cells$label == GR$invalid_label, , drop = FALSE]
  paste(z$condition_id, z$design_id, z$generator, z$measure, sep = "|")
}

# The wide unit table of one unit record: one row per day, one log score per member.
gr_units_of_record <- function(r, invalid) {
  m <- r$members
  w <- data.frame(dataset_id = r$dataset_id, main_set = r$main_set, group = r$group, level = r$level, event = r$event, seeds = r$seeds,
                  generator = r$generator, rate_id = r$rate_id, base = as.character(r$base_seed), horizon = GR$days, stringsAsFactors = FALSE)
  for (mb in GR$members) {
    s <- m[m$member == mb, , drop = FALSE]
    if (nrow(s) != 3L || anyDuplicated(s$horizon) || !all(GR$days %in% s$horizon)) gr_stop("unit record ", r$dataset_id, ": member ", mb, " does not hold the three days")
    w[[mb]] <- as.numeric(s$log_score[match(GR$days, s$horizon)])
  }
  k <- m[m$member == "K", , drop = FALSE]
  w$scored <- as.logical(k$scored[match(GR$days, k$horizon)]) %in% TRUE
  if (r$main_set == "own_pool3") {
    key <- paste(r$condition_id, r$design_id, r$generator, GR$measure[as.character(GR$days)], sep = "|")
    w$valid <- !(key %in% invalid)
  } else {
    if (is.null(r$truth_valid)) gr_stop("unit record ", r$dataset_id, " of a coupled set holds no truth validity")
    w$valid <- as.logical(r$truth_valid[as.character(GR$days)]) %in% TRUE
  }
  fin <- is.finite(as.matrix(w[, GR$members]))
  w$counted <- w$valid & rowSums(fin) == length(GR$members)
  w
}

gr_losses <- function(u) {
  out <- list()
  for (s in unique(u$main_set)) {
    x <- u[u$main_set == s, , drop = FALSE]
    lack <- !is.finite(as.matrix(x[, GR$members]))
    open <- x$valid & x$scored
    first <- apply(lack, 1L, function(z) if (any(z)) GR$members[which(z)[1L]] else "")
    n <- c(planned = nrow(x), truth_invalid = sum(!x$valid), not_scored = sum(x$valid & !x$scored),
           score_lacking = sum(open & rowSums(lack) > 0), counted = sum(x$counted))
    n <- c(n, stats::setNames(vapply(GR$members, function(mb) sum(open & lack[, mb]), 0), paste0("lack:", GR$members)),
           stats::setNames(vapply(GR$members, function(mb) sum(open & first == mb), 0), paste0("first:", GR$members)))
    out[[s]] <- data.frame(set = s, cause = names(n), n = unname(n), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# Failed forecasts per new member over all planned data sets and per set.
gr_failures <- function(records) {
  st <- do.call(rbind, lapply(records, function(r) data.frame(set = r$main_set, r$state, stringsAsFactors = FALSE)))
  st$failed <- !(st$completed %in% TRUE) | !(st$run_status %in% c("ok", "partial"))
  out <- list()
  for (s in c("all", sort(unique(st$set)))) for (mb in GR$new) {
    z <- st[st$member == mb & (s == "all" | st$set == s), , drop = FALSE]
    out[[paste(s, mb)]] <- data.frame(set = s, member = mb, n_planned = nrow(z), n_failed = sum(z$failed), share = sum(z$failed) / nrow(z),
                                      over_5pct = as.integer(sum(z$failed) / nrow(z) > 0.05), stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# All score tables from the wide units.
gr_tables <- function(u) {
  split <- list(); cmp <- list(); words <- list(); draw <- list()
  for (s in intersect(KL2G$sets, unique(u$main_set))) {
    x <- u[u$main_set == s, , drop = FALSE]
    r <- gr_readings(s, x)
    for (rd in names(r)) {
      key <- paste("L2G|boot", s, rd, sep = "|")
      res <- gr_reading(x[r[[rd]], , drop = FALSE], function(ids) fm_boot_indices(ids, key, GR$n_boot)$idx)
      tag <- function(d) data.frame(set = s, reading = rd, d, stringsAsFactors = FALSE)
      split[[key]] <- tag(res$split); cmp[[key]] <- tag(res$cmp); words[[key]] <- tag(res$words)
      if (rd == "main") {
        own <- gr_reading(x[r[[rd]], , drop = FALSE], function(ids) gr_own_draw(length(ids), s))
        draw[[s]] <- data.frame(set = s, quantity = res$words$quantity, word_10000 = res$words$word, word_own_draw = own$words$word,
                                depends_on_draw = as.integer(res$words$word != own$words$word), stringsAsFactors = FALSE)
      }
    }
  }
  bind <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  list(gap_split = bind(split), comparisons = bind(cmp), words = bind(words), second_draw = bind(draw))
}

# ---- the layer below the unit records ---------------------------------------------------------------------------------------------

gr_layer_pick <- function(tab) {
  h <- vapply(tab$dataset_id, function(d) digest::digest(enc2utf8(paste0("L2G|recompute|", d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
  o <- order(tab$main_set, h, method = "radix")
  t2 <- tab[o, , drop = FALSE]
  t2[stats::ave(seq_len(nrow(t2)), t2$main_set, FUN = seq_along) <= GR$n_layer, , drop = FALSE]
}

# Log score per cell: q divided by its sum, mixed with the uniform forecast on the common support.
gr_log_score <- function(truth_on_U, q, S, truth_out, eps = GR$eps) {
  total <- sum(truth_on_U) + truth_out
  if (is.null(q) || !length(q) || !(total > 0) || !(sum(q) > 0) || !is.finite(sum(q)) || S < 1) return(NA_real_)
  p <- unname(q[match(names(truth_on_U), names(q))]) / sum(q); p[is.na(p)] <- 0
  (sum(as.numeric(truth_on_U) * log((1 - eps) * p + eps / S)) + truth_out * log(eps / S)) / total
}

gr_day_score <- function(rec, target, h) {
  h <- as.character(h)
  if (is.null(rec) || is.null(target)) return(NA_real_)
  th <- target$horizons[[h]]
  if (is.null(th) || !isTRUE(th$scored_forecast) || h %in% as.character(target$unscored_horizons)) return(NA_real_)
  if (!identical(unname(rec$status[h]), "ok")) return(NA_real_)
  gr_log_score(th$truth_on_U, rec$q[[h]], th$S_size, th$truth_out_cells)
}

# Largest difference of two named frequency vectors over the union of their names.
gr_freq_diff <- function(a, b) {
  k <- union(names(a), names(b))
  va <- unname(a[match(k, names(a))]); vb <- unname(b[match(k, names(b))]); va[is.na(va)] <- 0; vb[is.na(vb)] <- 0
  if (length(k)) max(abs(va - vb)) else 0
}

# The map and start that the table of brief 1.1 gives a new member. NULL map: no engine run is possible.
gr_expected <- function(member, parent, K, T, N) {
  if (is.null(parent) || !length(parent) || is.null(K$map)) return(list(map = NULL, x0 = NULL))
  kk <- K$map$k
  on <- parent[names(parent) %in% kk]
  if (member == "Kfill") {
    off <- sort(setdiff(names(parent), kk), method = "radix")
    if (length(off) && !length(on)) return(list(map = NULL, x0 = NULL))
    map <- data.frame(k = kk, mean = K$map$mean, stringsAsFactors = FALSE)
    if (length(off)) map <- rbind(map, data.frame(k = off, mean = sum(on * K$map$mean[match(names(on), kk)]) / sum(on), stringsAsFactors = FALSE))
    start <- parent
  } else {
    src <- if (member == "Nmap") N else T
    if (is.null(src$map)) return(list(map = NULL, x0 = NULL))
    sel <- if (member == "Tstart") rep(TRUE, nrow(src$map)) else src$map$k %in% kk
    map <- data.frame(k = src$map$k[sel], mean = src$map$mean[sel], stringsAsFactors = FALSE)
    start <- on
  }
  s <- start[names(start) %in% map$k]
  list(map = map, x0 = if (length(s) && sum(s) > 0) s / sum(s) else NULL)
}

# One new record against the table: map (rows, order, values) and start (the expected one and, for three members, K's stored x0).
gr_check_new <- function(member, rec, parent, K, T, N) {
  e <- gr_expected(member, parent, K, T, N)
  row <- function(map_ok, start_ok, md = NA_real_, sd = NA_real_) data.frame(member = member, map_ok = as.integer(map_ok), start_ok = as.integer(start_ok), map_diff = md, start_diff = sd, stringsAsFactors = FALSE)
  forecast <- any(rec$status == "ok")
  if (!is.null(e$map) && is.null(e$x0) && !forecast) return(row(is.null(rec$x0), is.null(rec$x0)))      # no start cell: a recorded outcome
  if (!is.null(e$map) && is.null(rec$map) && !forecast) return(row(NA, NA))                              # a recorded outcome without a map: not checkable
  if (is.null(e$map) || is.null(rec$map)) {
    ok <- is.null(e$map) && is.null(rec$map) && !forecast
    return(row(ok, ok))
  }
  same <- identical(as.character(rec$map$k), as.character(e$map$k))
  md <- if (same) max(0, abs(rec$map$mean - e$map$mean)) else Inf
  map_ok <- same && isTRUE(md <= 1e-12)
  if (is.null(rec$x0) || is.null(e$x0)) {
    # no engine run: right only when no day is `ok` and either no start cell exists or the engine recorded an outcome
    sd <- NA_real_; start_ok <- is.null(rec$x0) && !forecast
  } else {
    sd <- gr_freq_diff(rec$x0, e$x0)
    if (member != "Kfill") sd <- max(sd, if (is.null(K$x0)) Inf else gr_freq_diff(rec$x0, K$x0))
    start_ok <- isTRUE(sd <= 1e-12)
  }
  row(map_ok, start_ok, md, sd)
}

gr_layer <- function(tab, records, label, study) {
  pick <- gr_layer_pick(tab)
  scores <- list(); maps <- list()
  for (i in seq_len(nrow(pick))) {
    row <- as.list(pick[i, , drop = FALSE]); d <- row$dataset_id
    src <- lapply(kl2g_read_sources(row, c("K", "T", "N"), study), function(z) z$rec)
    new <- list()
    for (mb in GR$new) {
      f <- kn_run2_out_file(label, list(kind = "forecast", method = mb, rate_id = row$rate_id, row_id = kl2g_row_id(d, mb)))
      if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) new[[mb]] <- kl2g_read_record(label, study, mb, row$rate_id, kl2g_row_id(d, mb), d)$rec
    }
    tf <- file.path(kl2g_abs(row$target_root, study), "forecasts", "ref_true_landscape", row$rate_id, paste0(d, "__fc_targets.rds"))
    target <- if (file.exists(tf)) readRDS(tf) else NULL
    counts <- kl2g_read_counts(row$data_root, study, row$generator, d)$counts
    parent <- if (is.null(counts)) NULL else { p <- counts[, ncol(counts)]; names(p) <- rownames(counts); p[p > 0] }
    stored <- records[[d]]$members
    for (mb in GR$members) {
      rec <- if (mb %in% GR$new) new[[mb]] else src[[mb]]
      mine <- vapply(GR$days, function(h) gr_day_score(rec, target, h), 0)
      s <- stored[stored$member == mb, , drop = FALSE]
      theirs <- as.numeric(s$log_score[match(GR$days, s$horizon)])
      both <- !is.na(mine) & !is.na(theirs)
      diff <- ifelse(both, ifelse(mine == theirs, 0, abs(mine - theirs)), NA_real_)
      scores[[paste(d, mb)]] <- data.frame(set = row$main_set, dataset_id = d, member = mb, horizon = GR$days, na_both = as.integer(is.na(mine) & is.na(theirs)),
                                           na_one_side = as.integer(is.na(mine) != is.na(theirs)), diff = diff, stringsAsFactors = FALSE)
    }
    for (mb in names(new)) maps[[paste(d, mb)]] <- data.frame(set = row$main_set, dataset_id = d, gr_check_new(mb, new[[mb]], parent, src$K, src$T, src$N), stringsAsFactors = FALSE)
  }
  bind <- function(l) { x <- do.call(rbind, l); rownames(x) <- NULL; x }
  list(layer_scores = bind(scores), layer_maps = bind(maps), n_datasets = nrow(pick))
}

gr_layer_summary <- function(L) {
  s <- L$layer_scores; m <- L$layer_maps
  n <- c(datasets = L$n_datasets, scores = nrow(s), both_missing = sum(s$na_both), missing_one_side = sum(s$na_one_side),
         max_score_diff = max(0, s$diff, na.rm = TRUE), scores_over_1e9 = sum(s$diff > 1e-9, na.rm = TRUE),
         new_records = if (is.null(m)) 0 else nrow(m), maps_wrong = sum(m$map_ok == 0L, na.rm = TRUE), starts_wrong = sum(m$start_ok == 0L, na.rm = TRUE),
         records_not_checkable = sum(is.na(m$map_ok)))
  data.frame(item = names(n), value = unname(n), stringsAsFactors = FALSE)
}

# ---- files -----------------------------------------------------------------------------------------------------------------------

gr_write <- function(d, f) {
  if (file.exists(f)) gr_stop("output exists, nothing is overwritten: ", basename(f))
  for (cn in names(d)) if (is.double(d[[cn]])) d[[cn]] <- ifelse(is.na(d[[cn]]), NA_character_, sprintf("%.17g", d[[cn]]))
  utils::write.table(d, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
}

gr_run <- function(label, tag, out, cells = NULL, layer = TRUE, study = KN_STUDY) {
  label <- normalizePath(label, mustWork = TRUE)
  if (is.null(cells)) {
    cells <- file.path(study, KL2G$truth_cells)
    if (!identical(kn_run2_sha256(cells), KL2G$truth_cells_sha256)) gr_stop("the cells file is not the one of the plan")
  }
  invalid <- gr_invalid_own(kl2g_read_plain(cells))
  tab <- kl2g_read_table(file.path(label, "tables", "tasks_l2d_gap_units.tsv"))
  if (anyDuplicated(tab$dataset_id)) gr_stop("the units table holds a data set twice")
  udir <- file.path(label, paste0("units_", tag))
  files <- list.files(udir, pattern = "__l2d_gap_units\\.rds$", recursive = TRUE, full.names = TRUE)
  want <- file.path(udir, tab$rate_id, paste0(tab$dataset_id, "__l2d_gap_units.rds"))
  if (!setequal(files, want)) gr_stop(sprintf("unit records and units table differ: %d planned without a record, %d records not planned",
                                              length(setdiff(want, files)), length(setdiff(files, want))))
  records <- lapply(seq_along(want), function(i) {
    f <- want[i]
    if (!file.exists(paste0(f, ".run.tsv"))) gr_stop("a unit record has no completed run record: ", basename(f))
    if (!identical(kn_run2_sha256(f), kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) gr_stop("a unit record differs from its run record: ", basename(f))
    r <- readRDS(f)
    if (!identical(as.character(r$dataset_id), tab$dataset_id[i]) || !identical(as.character(r$main_set), tab$main_set[i])) gr_stop("a unit record is not its table row: ", basename(f))
    r
  })
  names(records) <- tab$dataset_id
  u <- do.call(rbind, lapply(records, gr_units_of_record, invalid = invalid)); rownames(u) <- NULL
  res <- c(gr_tables(u), list(losses = gr_losses(u), failures = gr_failures(records)))
  if (layer) {
    L <- gr_layer(tab, records, label, study)
    res <- c(res, list(layer_scores = L$layer_scores, layer_maps = L$layer_maps, layer_summary = gr_layer_summary(L)))
  }
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  for (nm in names(res)) if (!is.null(res[[nm]])) gr_write(res[[nm]], file.path(out, paste0(nm, ".tsv")))
  cat(sprintf("data sets %d; tables written:\n", nrow(tab)))
  for (nm in names(res)) cat(sprintf("  %s: %d rows\n", nm, if (is.null(res[[nm]])) 0L else nrow(res[[nm]])))
  if (layer) { cat("layer check:\n"); z <- res$layer_summary; for (i in seq_len(nrow(z))) cat(sprintf("  %s: %s\n", z$item[i], format(z$value[i], digits = 6))) }
  invisible(res)
}

# ---- comparison with the scorer's tables --------------------------------------------------------------------------------------------

# The name table (tab separated). One row per compared column:
#   table       my table (file <table>.tsv); also the group of the printed line
#   mine_filter `col=value;col=value` on my table, or empty
#   mine_keys   comma-separated key columns of mine
#   mine_col    my column
#   type        number | word
#   their_file  the scorer's file in --theirs
#   their_filter, their_keys (same order as mine_keys), their_col
# Rows with table = `@word` or `@key` translate the scorer's words (their_col -> mine_col) or key values (their_col -> mine_col; their_keys names my key).
gr_read_tsv <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = c("NA", ""))
gr_filter <- function(d, f) {
  if (is.na(f) || !nzchar(f)) return(d)
  for (p in strsplit(f, ";", fixed = TRUE)[[1L]]) {
    i <- regexpr("=", p, fixed = TRUE); cn <- substr(p, 1L, i - 1L)
    if (!cn %in% names(d)) gr_stop("no column ", cn)
    d <- d[!is.na(d[[cn]]) & d[[cn]] == substr(p, i + 1L, nchar(p)), , drop = FALSE]
  }
  d
}
gr_compare <- function(mine, theirs, names_file) {
  nt <- utils::read.delim(names_file, stringsAsFactors = FALSE, quote = "", comment.char = "#", colClasses = "character", na.strings = "NA")
  words <- nt[nt$table == "@word", , drop = FALSE]; keymap <- nt[nt$table == "@key", , drop = FALSE]
  nt <- nt[!nt$table %in% c("@word", "@key"), , drop = FALSE]
  if (!nrow(nt)) gr_stop("the name table holds no column to compare")
  acc <- list()
  for (i in seq_len(nrow(nt))) {
    z <- nt[i, ]
    mk <- strsplit(z$mine_keys, ",", fixed = TRUE)[[1L]]; tk <- strsplit(z$their_keys, ",", fixed = TRUE)[[1L]]
    a <- gr_filter(gr_read_tsv(file.path(mine, paste0(z$table, ".tsv"))), z$mine_filter)
    b <- gr_filter(gr_read_tsv(file.path(theirs, z$their_file)), z$their_filter)
    if (!all(c(mk, z$mine_col) %in% names(a)) || !all(c(tk, z$their_col) %in% names(b)) || length(mk) != length(tk)) gr_stop("name table row ", i, ": a column is missing")
    for (j in seq_along(mk)) {
      m <- keymap[keymap$their_keys == mk[j], , drop = FALSE]
      if (nrow(m)) { h <- match(b[[tk[j]]], m$their_col); b[[tk[j]]][!is.na(h)] <- m$mine_col[h[!is.na(h)]] }
    }
    ka <- do.call(paste, c(a[mk], sep = "\r")); kb <- do.call(paste, c(b[tk], sep = "\r"))
    if (anyDuplicated(ka) || anyDuplicated(kb)) gr_stop("name table row ", i, ": the keys do not name one row")
    h <- match(ka, kb); both <- !is.na(h)
    va <- a[[z$mine_col]][both]; vb <- b[[z$their_col]][h[both]]
    largest <- 0; differ <- 0L
    if (z$type == "number") {
      x <- suppressWarnings(as.numeric(va)); y <- suppressWarnings(as.numeric(vb))
      d <- ifelse(is.na(x) & is.na(y), 0, ifelse(is.na(x) | is.na(y), Inf, ifelse(x == y, 0, abs(x - y))))
      largest <- max(0, d)
    } else {
      if (nrow(words)) { w <- match(vb, words$their_col); vb[!is.na(w)] <- words$mine_col[w[!is.na(w)]] }
      differ <- sum(!((is.na(va) & is.na(vb)) | (!is.na(va) & !is.na(vb) & va == vb)))
    }
    old <- acc[[z$table]]
    if (is.null(old)) old <- list(n = 0L, largest = 0, differ = 0L, mine_only = character(0), theirs_only = character(0))
    old$n <- old$n + sum(both); old$largest <- max(old$largest, largest); old$differ <- old$differ + differ
    rows_of <- function(k) if (length(k)) paste(z$mine_filter, k, sep = "\r") else character(0)      # a row is counted once, however many of its columns are compared
    old$mine_only <- union(old$mine_only, rows_of(ka[!both])); old$theirs_only <- union(old$theirs_only, rows_of(kb[!(kb %in% ka)]))
    acc[[z$table]] <- old
  }
  out <- data.frame(table = names(acc), compared = vapply(acc, function(z) z$n, 0L), largest_abs_diff = vapply(acc, function(z) z$largest, 0),
                    words_differ = vapply(acc, function(z) z$differ, 0L), only_mine = vapply(acc, function(z) length(z$mine_only), 0L),
                    only_theirs = vapply(acc, function(z) length(z$theirs_only), 0L), stringsAsFactors = FALSE, row.names = NULL)
  for (i in seq_len(nrow(out))) cat(sprintf("%s: values compared %d; largest absolute difference %.3g; words differing %d; rows only mine %d; rows only theirs %d\n",
                                            out$table[i], out$compared[i], out$largest_abs_diff[i], out$words_differ[i], out$only_mine[i], out$only_theirs[i]))
  invisible(out)
}

# ---- script ----------------------------------------------------------------------------------------------------------------------

gr_main <- function(argv) {
  usage <- "usage: run --label DIR --tag uN --out OUT [--cells FILE] [--layer yes|no] | compare --mine OUT --theirs DIR [--names FILE]"
  if (!length(argv) || length(argv) %% 2L != 1L) gr_stop(usage)
  o <- stats::setNames(argv[seq(3L, length.out = (length(argv) - 1L) / 2L, by = 2L)], sub("^--", "", argv[seq(2L, length.out = (length(argv) - 1L) / 2L, by = 2L)]))
  o <- as.list(o)
  kl2g_guard(KN_STUDY); kn_split_guard_start()
  if (argv[[1L]] == "run") {
    if (is.null(o$label) || is.null(o$tag) || is.null(o$out) || !grepl("^u[0-9]+$", o$tag)) gr_stop(usage)
    gr_run(o$label, o$tag, o$out, cells = o$cells, layer = !identical(o$layer, "no"))
  } else if (argv[[1L]] == "compare") {
    if (is.null(o$mine) || is.null(o$theirs)) gr_stop(usage)
    gr_compare(o$mine, o$theirs, if (is.null(o$names)) file.path(KN_STUDY, "R", "kn_l2d_gap_recompute_names.tsv") else o$names)
  } else gr_stop(usage)
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_gap_recompute_Ver2.R"))
  gr_main(commandArgs(trailingOnly = TRUE))
