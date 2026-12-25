# kn_l2d_pilot_size.R -- the sizing of the stratum `avg` of the pilot of stage 3 of line L2d (design/D2d_PLUGIN_r2.md, sha256
# 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, section 6; PLAN_L2d_AMENDMENT_1_r2 section 3.2).
#
#   Rscript R/kn_l2d_pilot_size.R --s1-dir DIR --out DIR [--reps 200]
# Reads stage 1's l2d_datasets.tsv and l2d_units.tsv.gz (development half, through the guard) of the groups iso, chr, ctx at lit1 to lit3 and
# writes l2d_s3_size.tsv (one row per proxy, n and subsample), l2d_s3_size_rule.tsv (the ten median half-widths, w_u(all), the chosen n or the stop)
# and l2d_s3_size_base.tsv (frame data sets per base). For SIZING ONLY, never for selection: it uses stored U0 fits only and chooses a number.
#
# The two proxies (note 6.1), one value per base b in a subsample s, the median over bases, a 95% interval from 10,000 resamples of whole bases:
#   P_u  RMS(err_A1) / RMS(err_A0) over the uninformed sides of the one-sided units with a level, oracle arm
#   P_i  R_b(s) / R_b(all), R_b(S) = RMS(e_default) / RMS(e_oracle) over the informed sides of the data sets of b in S, the arms paired by unit and side,
#        e = (fitted step - kernel term) - true step
# A base has a value with at least 20 sides from at least 3 data sets and a positive denominator (the base rule of 7.3); P_i also needs R_b(all) > 0.
# n = 4, 6, 8, 12, 16 data sets per base, 200 seeded subsamples each, with the keys l2d|s3|size|n<n>|r<rep>|<base>|<dataset> (not the selection's).
# Rule (fixed): n = the smallest of the five with w_u(n) <= 0.04 and w_i(n) <= 0.015; no n up to 16 meets both: stop S-3, before any new fit.
# S-3 cannot fire by the proxies' construction (note 6.3, items 1 to 4): see kn_l2d_size_rule().
# Setup order of rule 1 (PLAN_Ver5 5): kn_guard first, packages and sources, kn_split_guard_start() last.

KSZ <- list(
  version = "L2d pilot sizing Ver1 (design/D2d_PLUGIN_r2.md 6f988ffe)",
  n_values = c(4L, 6L, 8L, 12L, 16L), reps = 200L, limit_u = 0.04, limit_i = 0.015, fall_ratio = 0.8, fifth_bases = 8L,
  min_sides = 20L, min_datasets = 3L, min_bases = 5L, n_boot = 10000L, rates = c("lit1", "lit2", "lit3"), groups = c("iso", "chr", "ctx"),
  unit_cols = c("dataset_id", "split", "base_id", "group", "rate_id", "arm", "major", "chrom", "class_p", "gain_obs", "loss_obs", "p_gain", "p_loss",
                "off_gain", "off_loss", "t_gain", "t_loss", "err_A0", "err_A1")
)

# ---- per data set sums (the proxies need nothing else) ----------------------------------------------------------------------------------------
# `units`: stage 1's unit rows of the frame data sets (both arms). Returns one row per data set with: n_u (one-sided units with a level), s_u0, s_u1
# (sums of err_A0^2, err_A1^2 over them, oracle arm), n_i (informed sides present in both arms) and s_def, s_orc (sums of e^2 of the default and the
# oracle arm), where e = p - off - t at the side.
kn_l2d_size_sums <- function(units) {
  units$dataset_id <- as.character(units$dataset_id); units$base_id <- as.character(units$base_id)
  lg <- function(x) x %in% c(TRUE, "TRUE")
  sums_by <- function(id, cols) {              # per data set sums of the columns of `cols` (a named list of numeric vectors)
    if (!length(id)) return(NULL)
    m <- rowsum(do.call(cbind, cols), id, reorder = FALSE)
    data.frame(dataset_id = rownames(m), m, row.names = NULL, stringsAsFactors = FALSE)
  }
  o <- units[units$arm == "oracle", , drop = FALSE]
  u <- o[o$class_p %in% c("gain_only", "loss_only") & is.finite(o$err_A0) & is.finite(o$err_A1), , drop = FALSE]
  pu <- sums_by(u$dataset_id, list(n_u = rep(1, nrow(u)), s_u0 = u$err_A0^2, s_u1 = u$err_A1^2))
  # informed sides: the gain side where it is observed, the loss side where it is observed; the arms paired by (data set, major, chrom, side)
  side <- function(d) {
    g <- lg(d$gain_obs); l <- lg(d$loss_obs)
    rbind(if (any(g)) data.frame(dataset_id = d$dataset_id[g], key = paste(d$dataset_id[g], d$major[g], d$chrom[g], "gain"), e = d$p_gain[g] - d$off_gain[g] - d$t_gain[g], stringsAsFactors = FALSE),
          if (any(l)) data.frame(dataset_id = d$dataset_id[l], key = paste(d$dataset_id[l], d$major[l], d$chrom[l], "loss"), e = d$p_loss[l] - d$off_loss[l] - d$t_loss[l], stringsAsFactors = FALSE))
  }
  so <- side(o); sd <- side(units[units$arm == "default", , drop = FALSE])
  pi_ <- NULL
  if (!is.null(so) && !is.null(sd)) {
    m <- match(so$key, sd$key); keep <- !is.na(m) & is.finite(so$e) & is.finite(sd$e[m])
    if (any(keep)) pi_ <- sums_by(so$dataset_id[keep], list(n_i = rep(1, sum(keep)), s_orc = so$e[keep]^2, s_def = sd$e[m[keep]]^2))
  }
  out <- unique(units[, c("dataset_id", "base_id")])
  for (nm in c("n_u", "s_u0", "s_u1")) out[[nm]] <- if (is.null(pu)) 0 else pu[[nm]][match(out$dataset_id, pu$dataset_id)]
  for (nm in c("n_i", "s_orc", "s_def")) out[[nm]] <- if (is.null(pi_)) 0 else pi_[[nm]][match(out$dataset_id, pi_$dataset_id)]
  for (nm in c("n_u", "s_u0", "s_u1", "n_i", "s_orc", "s_def")) out[[nm]][is.na(out[[nm]])] <- 0
  out <- out[order(out$dataset_id, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# ---- the proxies for a set of data sets ------------------------------------------------------------------------------------------------------
# `sums`: kn_l2d_size_sums() of the selected data sets (rows). Returns, per base with a value, the proxy value. `full_R`: named R_b(all) by base (P_i).
kn_l2d_proxy_bases <- function(sums, proxy, full_R = NULL) {
  by <- split(sums, sums$base_id)
  vals <- lapply(names(by), function(b) {
    d <- by[[b]]
    if (proxy == "Pu") {
      n <- sum(d$n_u); nds <- sum(d$n_u > 0); den <- sum(d$s_u0)
      if (n < KSZ$min_sides || nds < KSZ$min_datasets || !(den > 0)) return(NULL)
      sqrt(sum(d$s_u1) / den)
    } else {
      n <- sum(d$n_i); nds <- sum(d$n_i > 0); den <- sum(d$s_orc)
      R_all <- if (is.null(full_R)) NA_real_ else full_R[b]
      if (n < KSZ$min_sides || nds < KSZ$min_datasets || !(den > 0) || !is.finite(R_all) || !(R_all > 0)) return(NULL)
      sqrt(sum(d$s_def) / den) / R_all
    }
  })
  names(vals) <- names(by)
  v <- unlist(vals)
  if (is.null(v)) data.frame(base_id = character(0), value = numeric(0), stringsAsFactors = FALSE) else data.frame(base_id = names(v), value = as.numeric(v), stringsAsFactors = FALSE)
}
# R_b(all) of every base from the sums of all frame data sets (NA where the base has no value by the base rule).
kn_l2d_full_R <- function(sums) {
  by <- split(sums, sums$base_id)
  vapply(by, function(d) {
    n <- sum(d$n_i); nds <- sum(d$n_i > 0); den <- sum(d$s_orc)
    if (n < KSZ$min_sides || nds < KSZ$min_datasets || !(den > 0)) NA_real_ else sqrt(sum(d$s_def) / den)
  }, 0)
}
# The cell statistic of a proxy: median over bases, 95% interval from 10,000 resamples of whole bases (km_boot_median; with exactly five bases the
# interval is the smallest and the largest value, as stage 1); fewer than five bases: no interval.
kn_l2d_proxy_cell <- function(base_values, key) {
  nb <- nrow(base_values)
  out <- c(n_base = nb, median = NA_real_, lo = NA_real_, hi = NA_real_, half_width = NA_real_)
  if (nb >= KSZ$min_bases) {
    b <- km_boot_median(base_values$base_id, base_values$value, key, n_boot = KSZ$n_boot)
    lo <- b[["ci_low"]]; hi <- b[["ci_high"]]
    if (nb == KSZ$min_bases) { lo <- min(base_values$value); hi <- max(base_values$value) }
    out[c("median", "lo", "hi")] <- c(b[["median"]], lo, hi); out[["half_width"]] <- (hi - lo) / 2
  }
  out
}

# ---- the subsamples (6.3) -----------------------------------------------------------------------------------------------------------------------
# The first n data sets per base by the key l2d|s3|size|n<n>|r<rep>|<base>|<dataset> (all if the base has fewer). At n = 4 a fifth data set is also taken
# for 8 bases: the first 8 bases that have a fifth, in the order of the key l2d|s3|size|n4|r<rep>|base5|<base>, so that the subsample has the core's shape.
kn_l2d_subsample <- function(datasets, n, rep) {
  bases <- sort(unique(datasets$base_id), method = "radix")
  take <- lapply(bases, function(b) {
    ds <- datasets$dataset_id[datasets$base_id == b]
    ds[order(kn_l2d_digest(sprintf("l2d|s3|size|n%d|r%d|%s|%s", n, rep, b, ds)), method = "radix")]
  }); names(take) <- bases
  chosen <- lapply(take, function(ds) utils::head(ds, n))
  if (n == KSZ$n_values[[1L]]) {
    has5 <- bases[vapply(take, function(ds) length(ds) >= 5L, NA)]
    ord <- has5[order(kn_l2d_digest(sprintf("l2d|s3|size|n4|r%d|base5|%s", rep, has5)), method = "radix")]
    for (b in utils::head(ord, KSZ$fifth_bases)) chosen[[b]] <- take[[b]][seq_len(5L)]
  }
  unlist(chosen, use.names = FALSE)
}

# ---- the rule (6.3) ------------------------------------------------------------------------------------------------------------------------------
# `w`: data.frame(proxy, n, w) with the median half-width of each proxy at each n; `w_u_all`: the half-width of P_u on all frame data sets;
# `per_base`: the number of frame data sets of each base. Returns list(chosen_n, stop (NA, "S-3" or "defect"), message, table).
kn_l2d_size_rule <- function(w, w_u_all, per_base) {
  wn <- function(p, n) w$w[w$proxy == p & w$n == n]
  tab <- do.call(rbind, lapply(KSZ$n_values, function(n) data.frame(n = n, w_u = wn("Pu", n), w_i = wn("Pi", n),
                                                                     meets = isTRUE(wn("Pu", n) <= KSZ$limit_u) && isTRUE(wn("Pi", n) <= KSZ$limit_i), stringsAsFactors = FALSE)))
  n_lo <- KSZ$n_values[[1L]]; n_hi <- KSZ$n_values[[length(KSZ$n_values)]]
  if (!any(is.finite(c(tab$w_u, tab$w_i)))) {
    return(list(chosen_n = NA_integer_, stop = "defect", table = tab, message = "no half-width could be computed at any n: no base landscape has a value by the base rule (20 sides from 3 data sets). The sizing cannot run on this table; the main session looks at the input (a defect stop, not S-3)"))
  }
  falls <- function(p) { a <- wn(p, n_hi); b <- wn(p, n_lo); is.finite(a) && is.finite(b) && !(a > KSZ$fall_ratio * b) }
  big_bases <- stats::median(per_base) > n_hi
  if (big_bases && !falls("Pi")) {
    return(list(chosen_n = NA_integer_, stop = "defect", table = tab,
                message = sprintf("the half-width of P_i does not fall with n (w(16) %.4g against w(4) %.4g) although bases hold more than 16 data sets: the sizing code is at fault (note 6.3, item 2), not S-3", wn("Pi", n_hi), wn("Pi", n_lo))))
  }
  if (any(tab$meets)) return(list(chosen_n = min(tab$n[tab$meets]), stop = NA_character_, table = tab, message = sprintf("n = %d data sets per base", min(tab$n[tab$meets]))))
  if (is.finite(w_u_all) && w_u_all > KSZ$limit_u) {
    return(list(chosen_n = NA_integer_, stop = "S-3", table = tab,
                message = sprintf("stop S-3: the half-width of P_u on all frame data sets is %.4g, above the limit %.2g. The spread is between bases; a larger size cannot narrow it (note 6.3, item 3). Tao chooses: run at the cap knowing that `none` is unlikely, a larger size, or no pilot", w_u_all, KSZ$limit_u)))
  }
  list(chosen_n = NA_integer_, stop = "S-3", table = tab,
       message = sprintf("stop S-3: no n up to %d meets both limits (w_u <= %.2g, w_i <= %.3g); the sampling noise at %d data sets per base is above a limit (note 6.3, item 4). Tao chooses: run at the cap knowing that `none` is unlikely, a larger size, or no pilot", n_hi, KSZ$limit_u, KSZ$limit_i, n_hi))
}

# ---- the run ---------------------------------------------------------------------------------------------------------------------------------------
kn_l2d_size_run <- function(units, reps = KSZ$reps, progress = NULL) {
  sums <- kn_l2d_size_sums(units)
  full_R <- kn_l2d_full_R(sums)
  datasets <- sums[, c("dataset_id", "base_id")]
  rows <- list()
  for (n in KSZ$n_values) for (r in seq_len(reps)) {
    keep <- kn_l2d_subsample(datasets, n, r)
    s <- sums[sums$dataset_id %in% keep, , drop = FALSE]
    for (proxy in c("Pu", "Pi")) {
      bv <- kn_l2d_proxy_bases(s, proxy, full_R)
      cell <- kn_l2d_proxy_cell(bv, sprintf("l2d|s3|size|boot|%s|n%d|r%d", proxy, n, r))
      rows[[length(rows) + 1L]] <- data.frame(proxy = proxy, n = n, rep = r, n_base = cell[["n_base"]], n_datasets = length(keep), median = cell[["median"]], lo = cell[["lo"]], hi = cell[["hi"]],
                                              half_width = cell[["half_width"]], stringsAsFactors = FALSE)
    }
    if (!is.null(progress) && r == reps) progress(n)
  }
  tab <- do.call(rbind, rows)
  w <- stats::aggregate(half_width ~ proxy + n, tab, function(v) if (any(is.finite(v))) stats::median(v[is.finite(v)]) else NA_real_, na.action = stats::na.pass); names(w)[3L] <- "w"
  all_cell <- kn_l2d_proxy_cell(kn_l2d_proxy_bases(sums, "Pu", full_R), "l2d|s3|size|boot|Pu|all")
  per_base <- as.integer(table(datasets$base_id))
  list(table = tab, w = w, w_u_all = all_cell[["half_width"]], all_cell = all_cell, per_base = per_base, rule = kn_l2d_size_rule(w, all_cell[["half_width"]], per_base),
       base_counts = data.frame(base_id = names(table(datasets$base_id)), n_datasets = as.integer(table(datasets$base_id)), stringsAsFactors = FALSE))
}

kn_l2d_size_main <- function(argv) {
  opt <- function(k, d = NULL) if (k %in% argv) argv[match(k, argv) + 1L] else d
  s1 <- opt("--s1-dir"); out <- opt("--out"); if (is.null(s1) || is.null(out)) stop("--s1-dir and --out are required", call. = FALSE)
  reps <- as.integer(opt("--reps", KSZ$reps))
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  kn_run2_assert_guard()
  rd <- function(g, nm, keep) {
    f <- file.path(s1, g, nm); if (!file.exists(f)) return(NULL)
    hd <- l2d_header(f); cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[intersect(keep, hd)] <- NA_character_; cc[intersect(keep, intersect(hd, KL2D$text_cols))] <- "character"
    l2d_read_dev_tsv(f, cc)
  }
  ds <- do.call(rbind, lapply(KSZ$groups, function(g) rd(g, "l2d_datasets.tsv", c("dataset_id", "split", "base_id", "group", "rate_id", "kept"))))
  ds <- ds[ds$kept %in% c(TRUE, "TRUE") & ds$rate_id %in% KSZ$rates, , drop = FALSE]
  units <- do.call(rbind, lapply(KSZ$groups, function(g) rd(g, "l2d_units.tsv.gz", KSZ$unit_cols)))
  units <- units[units$dataset_id %in% ds$dataset_id & units$rate_id %in% KSZ$rates, , drop = FALSE]
  say("frame: %d kept data sets, %d unit rows, %d base landscapes", nrow(ds), nrow(units), length(unique(ds$base_id)))
  res <- kn_l2d_size_run(units, reps, progress = function(n) say("  n = %d done", n))
  l2d_write_tsv(res$table, file.path(out, "l2d_s3_size.tsv"))
  rule <- res$rule
  rt <- rbind(data.frame(what = c(paste0("w_u_n", rule$table$n), paste0("w_i_n", rule$table$n), "w_u_all", "frame_datasets_per_base_median", "frame_datasets_per_base_min", "frame_datasets_per_base_max"),
                         value = c(rule$table$w_u, rule$table$w_i, res$w_u_all, stats::median(res$per_base), min(res$per_base), max(res$per_base)), stringsAsFactors = FALSE),
              data.frame(what = c("limit_u", "limit_i", "chosen_n", "stop"), value = c(KSZ$limit_u, KSZ$limit_i, rule$chosen_n, if (is.na(rule$stop)) 0 else if (rule$stop == "S-3") 1 else 2), stringsAsFactors = FALSE))
  l2d_write_tsv(rt, file.path(out, "l2d_s3_size_rule.tsv"))
  l2d_write_tsv(res$base_counts, file.path(out, "l2d_s3_size_base.tsv"))
  print(rule$table); say("%s", rule$message)
  invisible(if (is.na(rule$stop)) 0L else 1L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_pilot_size.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_pilot_select.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_size_main(commandArgs(trailingOnly = TRUE)))
  }
})
