# kn_ua_s1_recompute.R -- line UA, step 1.6s: the second program of the supplement of stage 1, written from
# design/D_UA_STAGE1_r4.md, briefs/UA_1.6s_formats.md and briefs/UA_1.6s_answers.md, not from the scorers.
# Modes (Rscript R/kn_ua_s1_recompute.R MODE [--key value ...]):
#   agg        parts 2, 3, 4, 5.1, 5.2, 6, 7 and the second draw, from unit and profile records
#   layerfc    log scores, maps, starts and K_h of 40 pilot + 20 edge data sets, from forecast and target records
#   layeritem  items 1, 2, 4, 5, 6 of 100 data sets, from truth, fit and count records
#   compare    joins my long tables with the scorers' tables through a table of names (--names, --scorer)
#   units      unit values of parts 2 and 4 and the counts of the data sets, as long tables (for compare)
# Nothing but counts and differences of checks is printed: no score, no K_h, no share.
# Ver2 (part B of step 1.6s), against the first version:
#   (1) layerfc: Kedge needs only its fill value above 0 (g0 belongs to Ng0 and Nmapg0; an edge data set
#       has no g0), so its records are now checked; a data set without a target record is right when no member
#       has a score; Kh_N is checked as K_h of N's own map (the names file settles that reading).
#   (2) compare: one line set per scorer table (label, my file, filter on my rows); units mode added.
# The computing of agg and layeritem is unchanged.
# Ver3 (main's ruling after part B), against Ver2:
#   (1) the value beside item 6 (2 x beta x interval x f0) is one number per training interval: its resample
#       key has the cell int<d>, without ':cells' or ':nocells' (the rows keep their names in the table);
#   (2) agg also writes fail.tsv: the failures of Ng0, Nmapg0 and Kedge (spec 8.3).
# Readers come from the study's guarded reader files; every number is computed here. Own names start with kur_.

KUR <- list(
  pilot_sets = c("pilot_bg-G", "pilot_bg-MG", "pilot_cpl_old15", "pilot_own_pool3"),
  edge_sets = c("edge_cpl", "edge_own"),
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"),
  days = c(11, 26, 70), intervals = c(11, 26, 70),
  classes = c("far0", "far1", "far2-4", "far5-19", "far20+"),
  n_boot = 10000L, min_base = 6L, line = 0.10,
  cells_sha = "cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d",
  cells_file = "results/qualification/truth_invalid_cells.tsv",
  cells_label = "truth-invalid at this design",
  gap_members = c("K", "T", "N", "Tstart", "Tmap", "Nmap", "Kfill"),
  supp_members = c("K", "N", "Ng0", "Nmapg0", "T", "Kedge"),
  files = c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_e4_lib.R",
            "R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_ua_s1_lib.R", "R/kn_ua_s1_io.R",
            "R/kn_measures.R", "R/kn_forecast_measures.R"))

# ---- setup: the guard first, then the readers, the guard switched on last ---------------------------------
kur_setup <- function(study) {
  Sys.setenv(KN_STUDY = study)
  source(file.path(study, "R/kn_boot_guard.R"), local = FALSE)
  suppressPackageStartupMessages(library(digest))
  for (f in setdiff(KUR$files, c("R/kn_boot_guard.R", "R/kn_guard.R"))) sys.source(file.path(study, f), envir = globalenv())
  kl2g_guard(study)
  kn_split_guard_start()   # the last setup step
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)
  invisible(TRUE)
}

kur_env <- new.env()
kur_env$no_run_file <- 0L
kur_env$no_hash <- 0L
kur_env$scored_differs <- 0L

# A record with a run file that names the result's sha256 is read through kus_read_completed (hash check);
# a record without run file, or with one that names no sha256, is read as it is and counted.
kur_read <- function(f) {
  if (!file.exists(f)) return(NULL)
  if (!file.exists(paste0(f, ".run.tsv"))) kur_env$no_run_file <- kur_env$no_run_file + 1L else {
    if (!is.na(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "result_sha256"))) return(kus_read_completed(f)$rec)
    kur_env$no_hash <- kur_env$no_hash + 1L
  }
  readRDS(f)
}

kur_read_dir <- function(dir, pattern = "\\.rds$") {
  f <- sort(list.files(dir, pattern = pattern, recursive = TRUE, full.names = TRUE), method = "radix")
  if (!length(f)) stop("no record under ", dir, call. = FALSE)
  lapply(f, kur_read)
}

kur_sha <- function(x) vapply(x, function(z) digest::digest(enc2utf8(z), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
kur_interval_of <- function(design_id) {
  i <- as.integer(sub("^T2-i([1-3])-d[1-3]$", "\\1", as.character(design_id)))
  if (anyNA(i)) stop("a design_id is not T2-i<1-3>-d<1-3>", call. = FALSE)
  KUR$intervals[i]
}

# ---- valid truth ------------------------------------------------------------------------------------------
kur_cells_index <- function(cells) {
  m <- c("forecast_h1", "forecast_h2", "forecast_h3")
  cells <- cells[cells$rate_set == "main" & cells$measure %in% m, , drop = FALSE]
  k <- paste(cells$condition_id, cells$design_id, cells$generator, cells$measure, sep = "\r")
  if (anyDuplicated(k)) stop("the cells file gives a cell twice", call. = FALSE)
  stats::setNames(as.character(cells$label), k)
}

# valid truth of one record on the three days (answers, point 4)
kur_valid <- function(rec, cells) {
  mem <- rec$members
  vapply(seq_along(KUR$days), function(j) {
    d <- KUR$days[j]
    tv <- rec$truth_valid
    if (!is.null(tv)) {
      v <- if (!is.null(names(tv))) tv[as.character(d)] else tv[j]
      if (length(v) == 1L && !is.na(v)) return(isTRUE(unname(as.logical(v))))
    }
    sc <- unique(mem$scored[mem$horizon == d])
    sc <- sc[!is.na(sc)]
    if (length(sc) > 1L) kur_env$scored_differs <- kur_env$scored_differs + 1L   # a day is scored if a member says so
    if (!any(as.logical(sc))) return(FALSE)
    k <- paste(rec$condition_id, rec$design_id, rec$generator, paste0("forecast_h", j), sep = "\r")
    if (!k %in% names(cells)) stop("a unit has no row in the cells file: ", rec$dataset_id, " day ", d, call. = FALSE)
    !identical(unname(cells[k]), KUR$cells_label)
  }, logical(1L))
}

# finite log score of a member on a day, else NA
kur_ls <- function(mem, member, day) {
  k <- which(mem$member == member & mem$horizon == day)
  if (length(k) > 1L) stop("two rows of one member and day", call. = FALSE)
  if (!length(k) || !identical(as.character(mem$status[k]), "ok")) return(NA_real_)
  v <- as.numeric(mem$log_score[k])
  if (is.finite(v)) v else NA_real_
}

# one row per data set and day
kur_frame <- function(records, members, cells) {
  one <- function(r) {
    get1 <- function(n, d = NA) if (is.null(r[[n]]) || !length(r[[n]])) d else r[[n]][[1L]]
    out <- data.frame(dataset_id = as.character(r$dataset_id), base = as.character(get1("base_seed")),
                      main_set = as.character(get1("main_set")), level = as.character(get1("level")),
                      event = as.character(get1("event")), seeds = as.character(get1("seeds")),
                      generator = as.character(get1("generator")), rate_id = as.character(get1("rate_id")),
                      design_id = as.character(get1("design_id")), pilot_set = as.character(get1("pilot_set", "none")),
                      edge = as.character(get1("edge", "none")), g0 = as.numeric(get1("g0")), f0 = as.numeric(get1("f0")),
                      n_k_map = as.numeric(get1("n_k_map")), n_k_nonviable = as.numeric(get1("n_k_nonviable")),
                      day = KUR$days, valid = kur_valid(r, cells), stringsAsFactors = FALSE)
    for (m in members) out[[paste0("ls_", m)]] <- vapply(KUR$days, function(d) kur_ls(r$members, m, d), numeric(1L))
    out
  }
  u <- do.call(rbind, lapply(records, one))
  u$interval <- kur_interval_of(u$design_id)
  if (anyDuplicated(paste(u$dataset_id, u$day))) stop("a data set stands twice in the unit records", call. = FALSE)
  u
}
kur_all_finite <- function(u, members) Reduce(`&`, lapply(members, function(m) !is.na(u[[paste0("ls_", m)]])), rep(TRUE, nrow(u)))

# ---- resampling -------------------------------------------------------------------------------------------
kur_draw_main <- function(bases, key) fm_boot_indices(bases, key, KUR$n_boot)$idx
# the other draw: own seed, own code
kur_draw_other <- function(bases, key) {
  n <- length(bases)
  set.seed(strtoi(substr(digest::digest(paste0("UA_recompute_other|", key), algo = "sha256", serialize = FALSE), 1L, 7L), 16L),
           kind = "Mersenne-Twister")
  matrix(1L + as.integer(floor(stats::runif(n * KUR$n_boot) * n)), nrow = KUR$n_boot)
}

kur_q <- function(x) { x <- x[is.finite(x)]; if (!length(x)) c(NA_real_, NA_real_) else unname(stats::quantile(x, c(0.025, 0.975))) }

# means by base of the columns of `x` over its rows; rows of the result in radix order of the base
kur_base_means <- function(x, base) {
  ids <- sort(unique(base), method = "radix")
  m <- do.call(rbind, lapply(ids, function(b) colMeans(x[base == b, , drop = FALSE])))
  rownames(m) <- ids
  m
}
# one column of a matrix of base values, always named by base (also with a single base)
kur_col <- function(m, k) stats::setNames(m[, k], rownames(m))
kur_boot <- function(v, idx, stat) {
  M <- matrix(v[idx], nrow = nrow(idx))
  if (stat == "mean") rowMeans(M) else apply(M, 1L, stats::median)
}

# value and interval of one statistic over the base values `v` (named by base; NA bases left out)
kur_stat <- function(v, key, stat, draw) {
  v <- v[is.finite(v)]
  n <- length(v)
  if (!n) return(list(value = NA_real_, lo = NA_real_, hi = NA_real_, n = 0L, mean = NA_real_))
  v <- v[sort(names(v), method = "radix")]
  value <- if (stat == "mean") mean(v) else stats::median(v)
  ci <- c(NA_real_, NA_real_)
  if (n >= KUR$min_base) ci <- kur_q(kur_boot(unname(v), draw(names(v), key), stat))
  list(value = unname(value), lo = ci[1L], hi = ci[2L], n = n, mean = mean(v))
}

kur_row <- function(set, reading, quantity, value = NA_real_, lo = NA_real_, hi = NA_real_, word = "") {
  data.frame(set = set, reading = reading, quantity = quantity, value = as.numeric(value), lo = as.numeric(lo),
             hi = as.numeric(hi), word = word, stringsAsFactors = FALSE)
}
kur_bind <- function(l) if (length(l)) do.call(rbind, l) else kur_row(character(0), character(0), character(0), numeric(0), numeric(0), numeric(0), character(0))
kur_three <- function(lo, hi, line = 0) {
  if (!is.finite(lo) || !is.finite(hi)) "not read" else if (lo > line) "above" else if (hi < line) "below" else "not shown to differ"
}

# ---- parts of a gap: means over bases, shares ------------------------------------------------------------
# x: matrix of unit values with the parts and the column `gap` last; share columns are parts over gap.
kur_parts <- function(x, base, key, draw, set, reading) {
  bm <- kur_base_means(x, base)
  nb <- nrow(bm)
  nm <- colnames(x)
  idx <- if (nb >= KUR$min_base) draw(rownames(bm), key) else NULL
  boot <- if (!is.null(idx)) sapply(nm, function(k) kur_boot(bm[, k], idx, "mean")) else NULL
  medb <- if (!is.null(idx)) sapply(nm, function(k) kur_boot(bm[, k], idx, "median")) else NULL
  rows <- list()
  for (k in nm) {
    ci <- if (!is.null(idx)) kur_q(boot[, k]) else c(NA, NA)
    cm <- if (!is.null(idx)) kur_q(medb[, k]) else c(NA, NA)
    rows[[length(rows) + 1L]] <- kur_row(set, reading, k, mean(bm[, k]), ci[1L], ci[2L])
    rows[[length(rows) + 1L]] <- kur_row(set, reading, paste0(k, ".median"), stats::median(bm[, k]), cm[1L], cm[2L])
  }
  list(bm = bm, nb = nb, boot = boot, rows = rows,
       gap = mean(bm[, "gap"]), gap_ci = if (!is.null(idx)) kur_q(boot[, "gap"]) else c(NA_real_, NA_real_))
}
# share of part(s) `k` (column of the base means): point where the mean gap is above 0; interval only with
# >= 6 bases and a gap interval above 0, over the resamples with a mean gap above 0
kur_share <- function(p, k) {
  value <- if (p$gap > 0) mean(p$bm[, k]) / p$gap else NA_real_
  ci <- c(NA_real_, NA_real_); left <- NA_integer_
  if (p$nb >= KUR$min_base && isTRUE(p$gap_ci[1L] > 0)) {
    ok <- p$boot[, "gap"] > 0
    left <- sum(!ok)
    ci <- kur_q(p$boot[ok, k] / p$boot[ok, "gap"])
  }
  list(value = value, lo = ci[1L], hi = ci[2L], left = left)
}
kur_counts <- function(set, reading, d) list(
  kur_row(set, reading, "n_units", nrow(d)), kur_row(set, reading, "n_bases", length(unique(d$base))),
  kur_row(set, reading, "n_datasets", length(unique(d$dataset_id))))

# ---- part 2 -----------------------------------------------------------------------------------------------
kur_part2_units <- function(U) {
  d <- U[U$pilot_set %in% KUR$pilot_sets & U$valid & kur_all_finite(U, c("N", "Ng0", "Nmapg0", "K")), , drop = FALSE]
  d$level_p <- d$ls_N - d$ls_Ng0; d$support_p <- d$ls_Ng0 - d$ls_Nmapg0; d$values_p <- d$ls_Nmapg0 - d$ls_K
  d$gap_p <- d$ls_N - d$ls_K
  d
}
kur_part2 <- function(U, draw, gate_ok = TRUE) {
  D <- kur_part2_units(U)
  out <- list()
  readings <- c(list(main = function(d) rep(TRUE, nrow(d))),
                stats::setNames(lapply(KUR$intervals, function(i) { force(i); function(d) d$interval == i }), paste0("int", KUR$intervals)),
                stats::setNames(lapply(KUR$days, function(i) { force(i); function(d) d$day == i }), paste0("day", KUR$days)))
  for (s in KUR$pilot_sets) {
    ds <- D[D$pilot_set == s, , drop = FALSE]
    for (rd in names(readings)) {
      d <- ds[readings[[rd]](ds), , drop = FALSE]
      name <- paste0("p2:", rd)
      out <- c(out, kur_counts(s, name, d))
      main <- rd == "main"
      if (!nrow(d)) { if (main) out <- c(out, list(kur_row(s, name, "level_word", word = "not read"))); next }
      x <- cbind(level = d$level_p, support = d$support_p, values = d$values_p, gap = d$gap_p)
      p <- kur_parts(x, d$base, paste("UA", "boot", s, name, sep = "|"), draw, s, name)
      out <- c(out, p$rows)
      no_gap <- p$nb >= KUR$min_base && !isTRUE(p$gap_ci[1L] > 0)
      for (k in c("level", "support", "values")) {
        sh <- if (no_gap) list(value = NA, lo = NA, hi = NA, left = NA) else kur_share(p, k)
        out <- c(out, list(kur_row(s, name, paste0("share_", k), sh$value, sh$lo, sh$hi)))
        if (k == "level") {
          out <- c(out, list(kur_row(s, name, "n_resamples_left_out", sh$left)))
          if (main) {
            w <- if (!gate_ok || p$nb < KUR$min_base) "not read" else if (no_gap) "no gap to divide" else
              if (sh$lo > KUR$line) "above 10%" else if (sh$hi < KUR$line) "below 10%" else "not separated from 10%"
            out <- c(out, list(kur_row(s, name, "level_word", word = w)))
          }
        }
      }
    }
    # g0 / f0 by training interval; number of karyotypes of K's map that are not viable
    all <- U[U$pilot_set == s & !duplicated(U$dataset_id), , drop = FALSE]
    for (i in KUR$intervals) {
      a <- all[all$interval == i, , drop = FALSE]
      ratio <- a$g0 / a$f0
      a <- a[is.finite(ratio), , drop = FALSE]; ratio <- ratio[is.finite(ratio)]
      if (!nrow(a)) next
      v <- kur_col(kur_base_means(cbind(r = ratio), a$base), "r")
      name <- paste0("p2:int", i)
      st <- kur_stat(v, paste("UA", "boot", s, name, sep = "|"), "median", draw)
      out <- c(out, list(kur_row(s, name, "g0_over_f0", st$value, st$lo, st$hi), kur_row(s, name, "g0_over_f0.mean", st$mean)))
    }
    out <- c(out, list(kur_row(s, "p2:main", "n_k_nonviable_sum", sum(all$n_k_nonviable, na.rm = TRUE)),
                       kur_row(s, "p2:main", "n_k_map_sum", sum(all$n_k_map, na.rm = TRUE))))
  }
  kur_bind(out)
}

# ---- part 3 -----------------------------------------------------------------------------------------------
kur_part3 <- function(U, draw) {
  out <- list()
  E <- U[!is.na(U$edge) & U$edge != "none", , drop = FALSE]
  for (s in KUR$edge_sets) {
    all <- E[if (s == "edge_own") E$main_set == "own_pool3" else startsWith(E$main_set, "cpl"), , drop = FALSE]
    d <- all[all$valid & kur_all_finite(all, c("Kedge", "N", "T")), , drop = FALSE]
    out <- c(out, kur_counts(s, "p3:main", d), list(kur_row(s, "p3:main", "n_datasets_all", length(unique(all$dataset_id)))))
    for (m in c("N", "T")) {
      q <- paste0("Kedge_minus_", m)
      st <- if (nrow(d)) kur_stat(kur_col(kur_base_means(cbind(v = d$ls_Kedge - d[[paste0("ls_", m)]]), d$base), "v"),
                                  paste("UA", "boot", s, "p3:main", sep = "|"), "median", draw) else
                                    list(value = NA, lo = NA, hi = NA, mean = NA)
      out <- c(out, list(kur_row(s, "p3:main", q, st$value, st$lo, st$hi, kur_three(st$lo, st$hi)),
                         kur_row(s, "p3:main", paste0(q, ".mean"), st$mean)))
    }
  }
  kur_bind(out)
}

# ---- part 4: the gap experiment's reading ----------------------------------------------------------------
kur_gap_units <- function(G) {
  G$counted <- G$valid & kur_all_finite(G, KUR$gap_members)
  G$a <- G$ls_T - G$ls_Tstart; G$b <- G$ls_Tstart - G$ls_Tmap; G$c <- G$ls_Tmap - G$ls_K; G$g <- G$ls_T - G$ls_K
  G
}
# word of question C for X - Y (margin 10% of the median gap T - K on the same units)
kur_cword <- function(fail, nb, D, Dlo, Dhi, Gm, Glo) {
  if (fail) return("fail")
  if (nb < KUR$min_base) return("not read")
  m <- 0.10 * Gm
  if (Glo > 0 && D > m && Dlo > 0) return("better")
  if (Glo > 0 && D < -m && Dhi < 0) return("worse")
  if (Glo > 0 && Dlo >= -m && Dhi <= m) return("no difference")
  if (Dlo > 0) return("ahead, size open")
  if (Dhi < 0) return("behind, size open")
  "not decided"
}
# all = the units of the reading (counted or not)
kur_gapread <- function(all, set, reading, draw) {
  key <- paste("L2G", "boot", set, reading, sep = "|")
  d <- all[all$counted, , drop = FALSE]
  out <- kur_counts(set, reading, d)
  base_fail <- all[all$valid & !is.na(all$ls_K), , drop = FALSE]
  failed <- function(f) nrow(base_fail) > 0 && mean(is.na(base_fail[[paste0("ls_", f)]])) > 0.05
  if (!nrow(d)) {
    return(kur_bind(c(out, list(kur_row(set, reading, "split_word", word = "not read"),
                                kur_row(set, reading, "Kfill_minus_K", word = if (failed("Kfill")) "fail" else "not read"),
                                kur_row(set, reading, "K_minus_Nmap", word = if (failed("Nmap")) "fail" else "not read"),
                                kur_row(set, reading, "Kfill_minus_N", word = "not read")))))
  }
  x <- cbind(a = d$a, b = d$b, c = d$c, ab = d$a + d$b, gap = d$g)
  p <- kur_parts(x, d$base, key, draw, set, reading)
  out <- c(out, p$rows)
  left <- NA
  for (k in c("a", "b", "c", "ab")) {
    sh <- kur_share(p, k)
    out <- c(out, list(kur_row(set, reading, paste0("share_", k), sh$value, sh$lo, sh$hi)))
    if (k == "ab") {
      left <- sh$left
      w <- if (p$nb < KUR$min_base) "not read" else if (!isTRUE(p$gap_ci[1L] > 0)) "no gap to divide" else
        if (sh$lo > 0.5) "mainly reach" else if (sh$hi < 0.5) "mainly values" else "both, not separated"
      out <- c(out, list(kur_row(set, reading, "split_word", word = w)))
    }
  }
  out <- c(out, list(kur_row(set, reading, "n_resamples_left_out", left)))
  cmp <- list(Kfill_minus_K = c("Kfill", "K"), K_minus_Nmap = c("K", "Nmap"), Kfill_minus_N = c("Kfill", "N"),
              N_minus_Nmap = c("N", "Nmap"), Tmap_minus_Nmap = c("Tmap", "Nmap"))
  Gs <- kur_stat(kur_col(p$bm, "gap"), key, "median", draw)
  out <- c(out, list(kur_row(set, reading, "Gamma", Gs$value, Gs$lo, Gs$hi)))
  for (q in names(cmp)) {
    v <- d[[paste0("ls_", cmp[[q]][1L])]] - d[[paste0("ls_", cmp[[q]][2L])]]
    st <- kur_stat(kur_col(kur_base_means(cbind(v = v), d$base), "v"), key, "median", draw)
    w <- switch(q,
                Kfill_minus_K = kur_cword(failed("Kfill"), st$n, st$value, st$lo, st$hi, Gs$value, Gs$lo),
                K_minus_Nmap = kur_cword(failed("Nmap"), st$n, st$value, st$lo, st$hi, Gs$value, Gs$lo),
                Kfill_minus_N = kur_three(st$lo, st$hi), "")
    out <- c(out, list(kur_row(set, reading, q, st$value, st$lo, st$hi, w)))
  }
  kur_bind(out)
}
kur_gap_readings <- function() c(
  list(main = function(d) rep(TRUE, nrow(d))),
  stats::setNames(lapply(KUR$days, function(i) { force(i); function(d) d$day == i }), paste0("day", KUR$days)),
  list(event_free = function(d) d$event == "no", event_with = function(d) d$event == "yes",
       sim_abm_karst = function(d) d$generator == "abm_karst", sim_abm_alfak = function(d) d$generator == "abm_alfak"))
kur_cpl_old <- function(G) G[startsWith(G$main_set, "cpl_") & G$seeds == "old", , drop = FALSE]

# equal weight for every level a base has (reading main, shares only)
kur_eqw <- function(d, draw) {
  d <- d[d$counted, , drop = FALSE]
  if (!nrow(d)) return(kur_bind(list()))
  x <- cbind(a = d$a, b = d$b, c = d$c, ab = d$a + d$b, gap = d$g)
  cell <- paste(d$base, d$main_set, sep = "\r")
  lm <- kur_base_means(x, cell)
  bm <- kur_base_means(lm, sub("\r.*$", "", rownames(lm)))
  p <- kur_parts(bm, rownames(bm), "L2G|boot|cpl_old15|main", draw, "cpl_old15", "main")
  out <- lapply(c("a", "b", "c", "ab"), function(k) { sh <- kur_share(p, k); kur_row("cpl_old15", "main", paste0("share_", k, "_eqw"), sh$value, sh$lo, sh$hi) })
  n5 <- sum(vapply(split(d$main_set, d$base), function(z) all(paste0("cpl_", KUR$levels) %in% z), logical(1L)))
  kur_bind(c(out, list(kur_row("cpl_old15", "main", "n_bases_five_levels", n5))))
}
kur_part4 <- function(G, draw) {
  C <- kur_cpl_old(G)
  if (nrow(C) && !all(C$generator %in% c("abm_karst", "abm_alfak"))) stop("unexpected simulator names: ", paste(unique(C$generator), collapse = ", "), call. = FALSE)
  rd <- kur_gap_readings()
  out <- lapply(names(rd), function(n) kur_gapread(C[rd[[n]](C), , drop = FALSE], "cpl_old15", n, draw))
  own <- G[G$main_set == "own_pool3", , drop = FALSE]
  kur_bind(c(out, list(kur_gapread(own, "own_pool3", "main", draw), kur_eqw(C, draw))))
}

# ---- part 5.1 ---------------------------------------------------------------------------------------------
kur_bin <- function(day, interval) { r <- day / interval; ifelse(r < 1, "below1", ifelse(r <= 3, "1to3", "above3")) }
kur_gap_sets <- function(G) {
  C <- kur_cpl_old(G)
  c(list(own_pool3 = G[G$main_set == "own_pool3", , drop = FALSE], cpl_old15 = C),
    stats::setNames(lapply(KUR$levels, function(l) C[C$main_set == paste0("cpl_", l), , drop = FALSE]), paste0("cpl_", KUR$levels, "_old")))
}
kur_table_rows <- function(d, x, set, draw) {
  out <- list()
  if (!nrow(d)) return(out)
  designs <- paste0("T2-i", rep(1:3, each = 3L), "-d", rep(1:3, 3L))
  cuts <- c(lapply(designs, function(k) list(name = paste0("p5:design:", k), use = d$design_id == k)),
            lapply(c("below1", "1to3", "above3"), function(b) list(name = paste0("p5:bin:", b), use = kur_bin(d$day, d$interval) == b)))
  for (cc in cuts) {
    if (!any(cc$use)) next
    bm <- kur_base_means(x[cc$use, , drop = FALSE], d$base[cc$use])
    out <- c(out, kur_counts(set, cc$name, d[cc$use, , drop = FALSE]))
    for (k in colnames(bm)) {
      st <- kur_stat(kur_col(bm, k), paste("UA", "boot", set, cc$name, sep = "|"), "median", draw)
      out <- c(out, list(kur_row(set, cc$name, k, st$value, st$lo, st$hi), kur_row(set, cc$name, paste0(k, ".mean"), st$mean)))
    }
  }
  out
}
kur_part51 <- function(G, U, draw) {
  out <- list()
  sets <- kur_gap_sets(G)
  for (s in names(sets)) {
    d <- sets[[s]][sets[[s]]$counted, , drop = FALSE]
    x <- cbind(a = d$a, b = d$b, c = d$c, TK = d$g, KN = d$ls_K - d$ls_N, KNmap = d$ls_K - d$ls_Nmap,
               KfillK = d$ls_Kfill - d$ls_K, KfillN = d$ls_Kfill - d$ls_N)
    out <- c(out, kur_table_rows(d, x, s, draw))
  }
  D <- kur_part2_units(U)
  for (s in KUR$pilot_sets) {
    d <- D[D$pilot_set == s, , drop = FALSE]
    out <- c(out, kur_table_rows(d, cbind(level = d$level_p, support = d$support_p, values = d$values_p, NK = d$gap_p), s, draw))
  }
  kur_bind(out)
}

# ---- part 5.2: K_h ----------------------------------------------------------------------------------------
kur_kh_frame <- function(records) {
  l <- lapply(records, function(r) if (is.null(r$kh) || !NROW(r$kh)) NULL else
    data.frame(dataset_id = as.character(r$dataset_id), r$kh, stringsAsFactors = FALSE))
  l <- l[!vapply(l, is.null, logical(1L))]
  if (length(l)) do.call(rbind, l) else data.frame(dataset_id = character(0), horizon = numeric(0), map = character(0), n_S = numeric(0), C = numeric(0), Kh = numeric(0), Kh_eq = numeric(0))
}
kur_part52 <- function(G, kh, draw) {
  out <- list()
  sets <- kur_gap_sets(G)
  if (anyDuplicated(paste(kh$dataset_id, kh$horizon, kh$map))) stop("two K_h rows of one unit and map", call. = FALSE)
  key <- paste(kh$dataset_id, kh$horizon, kh$map)
  for (s in names(sets)) {
    d <- sets[[s]][sets[[s]]$counted, , drop = FALSE]
    if (!nrow(d)) next
    get <- function(map, col) as.numeric(kh[[col]])[match(paste(d$dataset_id, d$day, map), key)]
    d$n_S <- get("K", "n_S")
    out <- c(out, list(kur_row(s, "kh:all", "n_units_counted", nrow(d)), kur_row(s, "kh:all", "n_units_without_record", sum(is.na(d$n_S)))))
    d <- d[!is.na(d$n_S), , drop = FALSE]
    get <- function(map, col) as.numeric(kh[[col]])[match(paste(d$dataset_id, d$day, map), key)]
    short <- d$n_S < 2
    vals <- cbind(Kh_K = get("K", "Kh"), Kh_N_on_K = get("K", "Kh_eq"), Kh_fill = get("fill", "Kh"),
                  Kh_N_on_fill = get("fill", "Kh_eq"), Kh_N = get("N", "Kh"))
    cov <- cbind(C_K = get("K", "C"), C_fill = get("fill", "C"), C_N = get("N", "C"))
    cuts <- c(lapply(KUR$days, function(h) list(name = paste0("kh:day", h), use = d$day == h)),
              lapply(c("below1", "1to3", "above3"), function(b) list(name = paste0("kh:bin:", b), use = kur_bin(d$day, d$interval) == b)))
    for (cc in cuts) {
      if (!any(cc$use)) next
      nm <- cc$name
      k <- paste("UA", "boot", s, nm, sep = "|")
      u <- cc$use & !short
      out <- c(out, kur_counts(s, nm, d[cc$use, , drop = FALSE]),
               list(kur_row(s, nm, "n_left_out_S_below_2", sum(cc$use & short))))
      put <- function(q, v) {
        st <- kur_stat(v, k, "median", draw)
        list(kur_row(s, nm, q, st$value, st$lo, st$hi), kur_row(s, nm, paste0(q, ".mean"), st$mean), kur_row(s, nm, paste0(q, ".n_bases"), st$n))
      }
      ids <- function(rows) sort(unique(d$base[rows]), method = "radix")
      per <- function(z, rows, f) stats::setNames(vapply(ids(rows), function(b) f(z[rows & d$base == b]), numeric(1L)), ids(rows))
      if (any(u)) {
        for (q in colnames(vals)) {
          out <- c(out, put(q, per(vals[, q], u, mean)), put(paste0(q, ".basemed"), per(vals[, q], u, stats::median)))
        }
        ratio <- per(vals[, "Kh_K"], u, mean) / per(vals[, "Kh_N_on_K"], u, mean)
        out <- c(out, put("ratio", ratio))
      }
      for (q in colnames(cov)) out <- c(out, put(q, per(cov[, q], cc$use, mean)))
    }
  }
  kur_bind(out)
}

# ---- part 6 -----------------------------------------------------------------------------------------------
kur_profile_tables <- function(records) {
  bind <- function(n) {
    l <- lapply(records, function(r) r[[n]])
    l <- l[vapply(l, function(z) !is.null(z) && NROW(z) > 0, logical(1L))]
    if (length(l)) do.call(rbind, l) else NULL
  }
  stats::setNames(lapply(c("meta", paste0("item", 1:6)), bind), c("meta", paste0("item", 1:6)))
}
# rows of an item table joined with their data set's facts (status ok only)
kur_join <- function(tab, meta) {
  if (is.null(tab)) return(NULL)
  k <- match(paste(tab$dataset_id, tab$arm), paste(meta$dataset_id, meta$arm))
  if (anyNA(k)) stop("an item row has no meta row", call. = FALSE)
  for (n in c("set", "base", "rate_id", "interval", "status")) tab[[paste0(".", n)]] <- meta[[n]][k]
  tab[tab$.status == "ok", , drop = FALSE]
}
kur_rate_groups <- function(set) {
  if (set == "cpl_old15") return(list(list(rates = "lit2", ids = "lit2", arms = c("oracle", "default"))))
  c(list(list(rates = "lit1-3", ids = c("lit1", "lit2", "lit3"), arms = c("oracle", "default"))),
    lapply(c("lit1", "lit2", "lit3"), function(r) list(rates = r, ids = r, arms = c("oracle", "default"))),
    list(list(rates = "r1", ids = "r1", arms = "both")))
}
kur_by_base <- function(v, base) {
  ok <- is.finite(v); v <- v[ok]; base <- as.character(base[ok])
  if (!length(v)) return(stats::setNames(numeric(0), character(0)))
  kur_col(kur_base_means(cbind(v = v), base), "v")
}
kur_emit <- function(set, reading, q, v, draw, key = paste("UA", "boot", set, reading, sep = "|")) {
  st <- kur_stat(v, key, "median", draw)
  list(kur_row(set, reading, q, st$value, st$lo, st$hi), kur_row(set, reading, paste0(q, ".mean"), st$mean), kur_row(set, reading, paste0(q, ".n_bases"), st$n))
}
kur_sum_base <- function(d, cols) {
  ids <- sort(unique(as.character(d$.base)), method = "radix")
  m <- do.call(rbind, lapply(ids, function(b) colSums(data.matrix(d[d$.base == b, cols, drop = FALSE]), na.rm = TRUE)))
  rownames(m) <- ids
  m
}
kur_div <- function(a, b, ok) { v <- ifelse(ok & b > 0, a / b, NA_real_); names(v) <- names(a); v }

kur_item_values <- function(k, cell, d) {
  # returns a named list of base-value vectors (names = base) for one reading
  if (!nrow(d)) return(list())
  if (k == 1L) {
    if (cell == "counted") {
      sn <- ifelse(d$n_cells > 0, d$n_cells_drop / d$n_cells, NA)
      se <- ifelse(d$n_cells > 0 & d$n_cells_drop == 0, 0, ifelse(d$n_cells > 0 & d$sse_cells > 0, d$sse_cells_drop / d$sse_cells, NA))
      rr <- ifelse(d$n_cells_drop > 0 & d$sst_cells_drop > 0, sqrt(d$sse_cells_drop / d$sst_cells_drop), NA)
      return(list(share_nodes = kur_by_base(sn, d$.base), share_sse = kur_by_base(se, d$.base), rmse_ratio = kur_by_base(rr, d$.base)))
    }
    sn <- ifelse(d$n_all > 0, d$n_all_drop / d$n_all, NA)
    se <- ifelse(d$n_all > 0 & d$n_all_drop == 0, 0, ifelse(d$n_all > 0 & d$sse_all > 0, d$sse_all_drop / d$sse_all, NA))
    return(list(share_nodes = kur_by_base(sn, d$.base), share_sse = kur_by_base(se, d$.base)))
  }
  if (k == 2L) {
    v <- ifelse(d$status == "ok", d$value, NA)
    return(list(value = kur_by_base(v, d$.base), share_all = kur_by_base(d$share_all, d$.base), sd70 = kur_by_base(d$sd70, d$.base)))
  }
  if (k == 3L) {
    one <- function(num, den) {
      ids <- sort(unique(as.character(d$.base)), method = "radix")
      v <- vapply(ids, function(b) { z <- d$.base == b
        if (sum(d[[den]][z]) >= 20 && length(unique(d$dataset_id[z & d[[den]] > 0])) >= 3) sum(d[[num]][z]) / sum(d[[den]][z]) else NA_real_ }, numeric(1L))
      stats::setNames(v, ids)
    }
    return(list(low = one("n_low", "n_low_den"), sign = one("n_sign", "n_sign_den")))
  }
  if (k == 4L) {
    s <- kur_sum_base(d, c("n_risen_majors", "n_large", "abs_all", "abs_risen", "sq_all", "sq_risen", "n_r", "pr_r", "rr_r", "n_o", "pr_o", "rr_o"))
    col <- function(n) stats::setNames(s[, n], rownames(s))
    r <- kur_div(col("pr_r"), col("rr_r"), col("n_r") >= 5)
    o <- kur_div(col("pr_o"), col("rr_o"), col("n_o") >= 5)
    return(list(size_share_abs = kur_div(col("abs_risen"), col("abs_all"), col("n_large") >= 5),
                size_share_sq = kur_div(col("sq_risen"), col("sq_all"), col("n_large") >= 5),
                deficit = o - r, r_large_risen = r, r_large_other = o))
  }
  if (k == 5L) {
    cols <- c("n_L", "pr_L", "rr_L", "n_S", "e2_S", "rr_S")
    tot <- kur_sum_base(d, c("n_S", "e2_S"))
    cl <- d[d$class == cell, , drop = FALSE]
    s <- matrix(0, nrow(tot), length(cols), dimnames = list(rownames(tot), cols))
    if (nrow(cl)) { x <- kur_sum_base(cl, cols); s[rownames(x), ] <- x }
    col <- function(n) stats::setNames(s[, n], rownames(s))
    small <- kur_div(col("e2_S"), col("rr_S"), col("n_S") >= 5)
    return(list(r_large = kur_div(col("pr_L"), col("rr_L"), col("n_L") >= 5), r_small = sqrt(small),
                sse_share = kur_div(col("e2_S"), stats::setNames(tot[, "e2_S"], rownames(tot)), tot[, "n_S"] >= 5)))
  }
  stop("no such item")
}

kur_part6 <- function(T6, draw) {
  meta <- T6$meta
  meta$interval <- kur_interval_of(meta$design_id)
  meta$base <- as.character(meta$base)
  if (anyDuplicated(paste(meta$dataset_id, meta$arm))) stop("two meta rows of one data set and arm", call. = FALSE)
  items <- lapply(stats::setNames(1:6, paste0("item", 1:6)), function(k) kur_join(T6[[paste0("item", k)]], meta))
  out <- list(); chk <- list()
  sets <- c("own_pool3", "bg-G", "bg-MG", "cpl_old15")
  for (s in sets) {
    for (rg in kur_rate_groups(s)) for (arm in rg$arms) {
      pick <- function(d) if (is.null(d)) NULL else d[d$.set == s & d$.rate_id %in% rg$ids & d$arm == arm, , drop = FALSE]
      reading <- function(k, cell, nodes) paste(paste0("item", k), cell, nodes, arm, rg$rates, sep = ":")
      run <- function(k, cell, nodes, d) {
        if (is.null(d) || !nrow(d)) return(invisible(NULL))
        nm <- reading(k, cell, nodes)
        v <- kur_item_values(k, cell, d)
        for (q in names(v)) out <<- c(out, kur_emit(s, nm, q, v[[q]], draw))
      }
      m <- meta[meta$set == s & meta$rate_id %in% rg$ids & meta$arm == arm, , drop = FALSE]
      if (nrow(m)) for (st in c("ok", "truth_invalid", "truth_error", "fit_missing", "fit_error", "no_prediction"))
        out <- c(out, list(kur_row(s, paste("status", arm, rg$rates, sep = ":"), st, sum(m$status == st))))
      d1 <- pick(items$item1)
      run(1L, "counted", "bench", d1); run(1L, "allnodes", "bench", d1)
      d2 <- pick(items$item2)
      run(2L, "all", "bench", d2)
      if (!is.null(d2) && nrow(d2)) {
        nm <- reading(2L, "all", "bench")
        out <- c(out, list(kur_row(s, nm, "n_no_off", sum(d2$status == "no_off")), kur_row(s, nm, "n_no_map", sum(d2$status == "no_map")),
                           kur_row(s, nm, "n_one_karyotype", sum(d2$n_kar %in% 1))))
      }
      d3 <- pick(items$item3)
      if (!is.null(d3) && nrow(d3)) {
        for (cell in c("event", "onesided", "event_loose")) for (nodes in c("study", "bench"))
          run(3L, cell, nodes, d3[d3$frame == "arm" & d3$cell == cell & d3$nodes == nodes, , drop = FALSE])
      }
      d4 <- pick(items$item4)
      if (!is.null(d4)) for (nodes in c("study", "bench")) run(4L, "all", nodes, d4[d4$nodes == nodes, , drop = FALSE])
      d5 <- pick(items$item5)
      if (!is.null(d5)) for (nodes in c("study", "bench")) for (cl in KUR$classes) run(5L, cl, nodes, d5[d5$nodes == nodes, , drop = FALSE])
    }
    # item 6: rate x training interval (own), training interval (coupled); r1 beside
    d6 <- items$item6
    rates <- if (s == "cpl_old15") "lit2" else c("lit1", "lit2", "lit3", "r1")
    if (!is.null(d6)) for (r in rates) for (arm in if (r == "r1") "both" else c("oracle", "default")) for (i in KUR$intervals) {
      d <- d6[d6$.set == s & d6$.rate_id == r & d6$arm == arm & d6$.interval == i, , drop = FALSE]
      if (!nrow(d)) next
      for (side in c("cells", "nocells")) {
        nm <- paste("item6", paste0("int", i), side, "bench", arm, r, sep = ":")
        out <- c(out, kur_emit(s, nm, "err", kur_by_base(d[[paste0("med_", side)]], d$.base), draw),
                 kur_emit(s, nm, "bcast", kur_by_base(d$bcast, d$.base), draw,
                          key = paste("UA", "boot", s, paste("item6", paste0("int", i), "bench", arm, r, sep = ":"), sep = "|")))
      }
    }
  }
  # the check of item 3 on the frame of stage 1
  d3 <- items$item3
  if (!is.null(d3)) {
    d <- d3[d3$frame == "stage1" & d3$.set == "own_pool3" & d3$.rate_id %in% c("lit1", "lit2", "lit3") & d3$arm == "oracle", , drop = FALSE]
    for (cell in unique(d$cell)) for (nodes in unique(d$nodes)) {
      z <- d[d$cell == cell & d$nodes == nodes, , drop = FALSE]
      if (!nrow(z)) next
      v <- kur_item_values(3L, cell, z)$low
      have <- names(v)[is.finite(v)]
      chk <- c(chk, list(kur_row("own_pool3", paste("stage1", cell, nodes, sep = ":"), "units", sum(z$n_low_den[z$.base %in% have])),
                         kur_row("own_pool3", paste("stage1", cell, nodes, sep = ":"), "bases", length(have)),
                         kur_row("own_pool3", paste("stage1", cell, nodes, sep = ":"), "median_low", if (length(have)) stats::median(v[have]) else NA)))
    }
  }
  list(p6 = kur_bind(out), check = kur_bind(chk))
}

# ---- part 7 -----------------------------------------------------------------------------------------------
kur_rows7 <- function(split_word, kfill_word, level_words, item2_values) {
  c(row1 = split_word == "mainly reach" && kfill_word == "better",
    row2 = split_word == "mainly reach" && kfill_word %in% c("no difference", "worse", "behind, size open"),
    row3 = split_word == "mainly values", row4 = split_word == "both, not separated",
    row5 = any(level_words == "above 10%"),
    row6 = any(is.finite(item2_values) & item2_values >= KUR$line))
}
kur_part7 <- function(p2, p4, p6) {
  val <- function(t, set, reading, q, col = "word") {
    k <- which(t$set == set & t$reading == reading & t$quantity == q)
    if (length(k)) t[[col]][k[1L]] else if (col == "word") "not read" else NA_real_
  }
  lw <- vapply(c("pilot_own_pool3", "pilot_cpl_old15"), function(s) val(p2, s, "p2:main", "level_word"), "")
  i2 <- c(val(p6, "own_pool3", "item2:all:bench:oracle:lit1-3", "value", "value"),
          val(p6, "cpl_old15", "item2:all:bench:oracle:lit2", "value", "value"))
  out <- list()
  for (s in c("own_pool3", "cpl_old15")) {
    r <- kur_rows7(val(p4, s, "main", "split_word"), val(p4, s, "main", "Kfill_minus_K"), lw, i2)
    out <- c(out, lapply(names(r), function(n) kur_row(s, "p7", n, word = if (r[[n]]) "yes" else "no")))
  }
  kur_bind(out)
}

# ---- output -----------------------------------------------------------------------------------------------
kur_write <- function(x, dir, name) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, paste0(name, ".tsv"))
  if (file.exists(f)) stop("refused: the output exists: ", f, call. = FALSE)
  for (n in names(x)) if (is.double(x[[n]])) x[[n]] <- ifelse(is.na(x[[n]]), "NA", sprintf("%.17g", x[[n]]))
  utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  invisible(f)
}

kur_load_cells <- function(path, sha = KUR$cells_sha) {
  if (!identical(kn_run2_sha256(path), sha)) stop("the cells file differs from its sha256", call. = FALSE)
  kur_cells_index(kl2g_read_plain(path))
}

# every main word once: part 2 level word, part 3 words, part 4 words of reading main
kur_main_words <- function(p2, p3, p4) {
  a <- rbind(p2[p2$quantity == "level_word", ], p3[p3$word != "", ], p4[p4$reading == "main" & p4$word != "", ])
  a[, c("set", "reading", "quantity", "word")]
}

# failures (spec 8.3): over the planned data sets of a member; failed = no completed record or no day with status ok
kur_failures <- function(opt) {
  tabs <- file.path(opt$s1, "tables")
  kur_bind(lapply(c("Ng0", "Nmapg0", "Kedge"), function(m) {
    t <- kus_table_file(tabs, paste0("tasks_ua_s1_fc_", m, ".tsv"))
    t <- t[!duplicated(t$dataset_id), , drop = FALSE]
    failed <- vapply(seq_len(nrow(t)), function(i) {
      got <- kus_read_completed(kus_fc_file(opt$s1, m, t$rate_id[i], t$dataset_id[i]))
      is.null(got) || !any(unlist(got$rec$status) %in% "ok")
    }, logical(1L))
    share <- if (nrow(t)) sum(failed) / nrow(t) else NA_real_
    kur_bind(list(kur_row(m, "failures", "n_planned", nrow(t)), kur_row(m, "failures", "n_failed", sum(failed)),
                  kur_row(m, "failures", "share", share),
                  kur_row(m, "failures", "above_5pct", word = if (isTRUE(share > 0.05)) "yes" else "no")))
  }))
}

kur_agg <- function(opt) {
  cells <- kur_load_cells(opt$cells, opt$cells_sha)
  supp <- kur_read_dir(file.path(opt$s1, "units_u1"))
  gap <- kur_read_dir(file.path(opt$gap, "units_u1"))
  U <- kur_frame(supp, KUR$supp_members, cells)
  G <- kur_gap_units(kur_frame(gap, KUR$gap_members, cells))
  prof <- c(kur_read_dir(file.path(opt$s1, "axis1", "u1", "own"), "^task_[0-9]+\\.rds$"),
            kur_read_dir(file.path(opt$s1, "axis1", "u1", "cpl"), "^task_[0-9]+\\.rds$"))
  gate_ok <- TRUE
  if (!is.null(opt$pilot_gate)) gate_ok <- isTRUE(kus_pilot_gate(Sys.getenv("KN_STUDY"), opt$pilot_gate, opt$pilot_sha)$ok)
  p2 <- kur_part2(U, kur_draw_main, gate_ok)
  p3 <- kur_part3(U, kur_draw_main)
  p4 <- kur_part4(G, kur_draw_main)
  p5 <- kur_part51(G, U, kur_draw_main)
  kh <- kur_part52(G, kur_kh_frame(supp), kur_draw_main)
  p6 <- kur_part6(kur_profile_tables(prof), kur_draw_main)
  p7 <- kur_part7(p2, p4, p6$p6)
  fail <- kur_failures(opt)
  C <- kur_cpl_old(G)
  other4 <- kur_bind(list(kur_gapread(C, "cpl_old15", "main", kur_draw_other),
                          kur_gapread(G[G$main_set == "own_pool3", ], "own_pool3", "main", kur_draw_other)))
  a <- kur_main_words(p2, p3, p4)
  b <- kur_main_words(kur_part2(U, kur_draw_other, gate_ok), kur_part3(U, kur_draw_other), other4)
  ka <- paste(a$set, a$reading, a$quantity); kb <- paste(b$set, b$reading, b$quantity)
  draw <- data.frame(a, other_word = b$word[match(ka, kb)], stringsAsFactors = FALSE)
  draw$depends_on_the_draw <- !(draw$word == draw$other_word) | is.na(draw$other_word)
  for (n in c("p2", "p3", "p4", "p5", "kh", "p7", "draw", "fail")) kur_write(get(n), opt$out, n)
  kur_write(p6$p6, opt$out, "p6"); kur_write(p6$check, opt$out, "p6_check")
  cat(sprintf("agg: records supplement %d, gap %d, profile %d; without run file %d, without hash %d; days with members that differ in `scored` %d\n",
              length(supp), length(gap), length(prof), kur_env$no_run_file, kur_env$no_hash, kur_env$scored_differs))
  cat(sprintf("agg: rows p2 %d p3 %d p4 %d p5 %d kh %d p6 %d p7 %d; main words %d, depend on the draw %d\n",
              nrow(p2), nrow(p3), nrow(p4), nrow(p5), nrow(kh), nrow(p6$p6), nrow(p7), nrow(draw), sum(draw$depends_on_the_draw)))
  invisible(list(p2 = p2, p3 = p3, p4 = p4, p5 = p5, kh = kh, p6 = p6, p7 = p7, draw = draw, fail = fail))
}

# ---- the layer below: forecasts ---------------------------------------------------------------------------
# `n` data sets, the same number from every set as far as it can (round robin over the sets in name order),
# inside a set first by SHA-256 of UA|recompute|<dataset_id>
kur_select <- function(ids, set, n) {
  ids <- as.character(ids); set <- as.character(set)
  l <- lapply(sort(unique(set), method = "radix"), function(s) { z <- unique(ids[set == s]); z[order(kur_sha(paste0("UA|recompute|", z)), method = "radix")] })
  out <- character(0); i <- 1L
  while (length(out) < n && any(lengths(l) >= i)) {
    for (z in l) if (length(z) >= i && length(out) < n) out <- c(out, z[i])
    i <- i + 1L
  }
  out
}
kur_log_score <- function(truth_on_U, q, S_size, truth_out, eps = 0.01) {
  q <- q / sum(q)
  qt <- q[names(truth_on_U)]; qt[is.na(qt)] <- 0
  (sum(truth_on_U * log((1 - eps) * unname(qt) + eps / S_size)) + truth_out * log(eps / S_size)) / (sum(truth_on_U) + truth_out)
}
# K_h and C of a map (named values) on one day
kur_kh <- function(map_values, f, truth_on_U, total, h) {
  w <- truth_on_U / total
  S <- intersect(names(map_values), names(w)[w > 0])
  C <- sum(w[S])
  fin <- S[is.finite(f[S])]
  if (!length(fin)) return(list(Kh = NA_real_, C = unname(C), n_S = 0L))
  wt <- w[fin] / sum(w[fin])
  e <- map_values[fin] - f[fin]
  a <- log(wt) + h * e
  list(Kh = unname(max(a) + log(sum(exp(a - max(a)))) - h * sum(wt * e)), C = unname(C), n_S = length(fin))
}
kur_norm <- function(x) x / sum(x)
kur_cn_radix <- function(x) sort(x, method = "radix")
# the maps and starts of the three new members (spec 1.1 and part 3)
kur_expected <- function(kmap, nmap, parent, cells_total) {
  k_on <- as.character(kmap$k); n_on <- as.character(nmap$k)
  pos <- parent[parent > 0]
  on <- names(pos)[names(pos) %in% k_on]
  g0 <- if (length(on)) sum(pos[on] * kmap$mean[match(on, k_on)]) / sum(pos[on]) else NA_real_
  big <- k_on[k_on %in% names(cells_total)[cells_total >= 10]]
  fill <- if (length(big)) mean(kmap$mean[match(big, k_on)]) else NA_real_
  off <- kur_cn_radix(setdiff(names(pos), k_on))
  nk <- n_on[n_on %in% k_on]
  list(g0 = g0, fill = fill, share = sum(pos[on]) / sum(pos),
       Ng0 = list(k = n_on, mean = rep(g0, length(n_on)), x0 = kur_norm(pos[names(pos) %in% n_on])),
       Nmapg0 = list(k = nk, mean = rep(g0, length(nk)), x0 = kur_norm(pos[names(pos) %in% k_on])),
       Kedge = list(k = c(k_on, off), mean = c(kmap$mean, rep(fill, length(off))), x0 = kur_norm(pos)))
}

kur_check <- function(acc, what, ok = TRUE, diff = NA_real_) {
  acc$rows[[length(acc$rows) + 1L]] <- data.frame(check = what, mismatch = as.integer(!isTRUE(ok)), diff = diff, stringsAsFactors = FALSE)
}
kur_cmpnum <- function(acc, what, a, b, tol = 1e-12) {
  a <- unname(as.numeric(a)); b <- unname(as.numeric(b))
  if (length(a) != length(b) || !identical(is.na(a), is.na(b))) return(kur_check(acc, what, FALSE))
  d <- abs(a - b)[!is.na(a) & a != b]
  d <- if (length(d)) max(d) else 0
  kur_check(acc, what, is.finite(d) && d <= tol, d)
}
kur_summary <- function(rows) {
  x <- do.call(rbind, rows)
  do.call(rbind, lapply(sort(unique(x$check), method = "radix"), function(k) {
    z <- x[x$check == k, ]
    data.frame(check = k, n = nrow(z), max_diff = if (all(is.na(z$diff))) NA_real_ else max(z$diff, na.rm = TRUE), mismatches = sum(z$mismatch), stringsAsFactors = FALSE)
  }))
}

# one data set: `row` the units task row, `rec` its supplement unit record
kur_layer_one <- function(acc, row, rec, study, s1) {
  id <- row$dataset_id
  tg <- kus_read_target(study, row$target_root, row$rate_id, id)$target
  if (is.null(tg)) {
    new <- rec$members[rec$members$member %in% c("Ng0", "Nmapg0", "Kedge"), , drop = FALSE]
    return(kur_check(acc, "no target record gives no score", !any(new$status == "ok")))
  }
  counts <- kl2g_read_counts(row$data_root, study, row$generator, id)$counts
  parent <- tg$parent
  last <- counts[, ncol(counts)]; names(last) <- rownames(counts)
  p1 <- parent[parent > 0]; l1 <- last[last > 0]
  kur_check(acc, "parent is the last training column", setequal(names(p1), names(l1)) && all(p1[names(l1)] == l1))
  role <- function(r) tryCatch(kl2g_read_sources(row, r, study)[[r]]$rec, kn_run2_input_missing = function(e) NULL)
  K <- role("K"); N <- role("N")
  if (is.null(K) || is.null(N) || is.null(K$map)) return(kur_check(acc, "stored K map and N map present", FALSE))
  ex <- kur_expected(K$map, N$map, parent, rowSums(counts))
  kur_cmpnum(acc, "g0 of the unit record", ex$g0, rec$g0)
  kur_cmpnum(acc, "f0 = N's one value", rep(rec$f0, nrow(N$map)), N$map$mean)
  f <- stats::setNames(as.numeric(tg$ref_set$fitness), as.character(tg$ref_set$karyotype))
  fp <- f[names(p1)]
  if (all(is.finite(fp))) kur_cmpnum(acc, "f0 = true mean of the starting cells", sum(p1 * fp) / sum(p1), rec$f0)
  for (m in c("Ng0", "Nmapg0", "Kedge")) {
    mr <- rec$members[rec$members$member == m, , drop = FALSE]
    if (!nrow(mr)) next
    got <- kus_read_completed(kus_fc_file(s1, m, row$rate_id, id))
    if (is.null(got)) { kur_check(acc, paste("record present", m), !any(mr$status == "ok")); next }
    r <- got$rec; e <- ex[[m]]
    bad_level <- if (m == "Kedge") !isTRUE(ex$fill > 0) else !isTRUE(ex$g0 > 0)
    if (bad_level) { kur_check(acc, paste("level not above 0 gives no score", m), !any(mr$status == "ok")); next }
    if (is.null(r$map)) { kur_check(acc, paste("map present", m), !any(mr$status == "ok")); next }
    kur_check(acc, paste("map karyotypes and order", m), identical(as.character(r$map$k), e$k))
    kur_cmpnum(acc, paste("map values", m), r$map$mean[match(e$k, as.character(r$map$k))], e$mean)
    x0 <- r$x0[r$x0 > 0]
    kur_check(acc, paste("start karyotypes", m), setequal(names(x0), names(e$x0)))
    kur_cmpnum(acc, paste("start shares", m), x0[names(e$x0)], e$x0)
    want_share <- if (m == "Nmapg0") ex$share else 1
    if (!is.null(r$start_share)) kur_cmpnum(acc, paste("start_share", m), r$start_share, want_share)
    for (j in seq_along(KUR$days)) {
      h <- KUR$days[j]
      z <- mr[mr$horizon == h, , drop = FALSE]
      th <- tg$horizons[[as.character(h)]]
      q <- if (!is.null(r$q[[as.character(h)]])) r$q[[as.character(h)]] else if (is.null(names(r$q)) && length(r$q) >= j) r$q[[j]] else NULL
      theirs <- nrow(z) == 1L && identical(as.character(z$status), "ok")
      mine <- !is.null(q) && sum(q) > 0 && !is.null(th) && isTRUE(as.logical(th$scored_forecast))
      kur_check(acc, paste("score exists on the same days", m), theirs == mine)
      if (theirs && mine) kur_cmpnum(acc, paste("log score", m), kur_log_score(th$truth_on_U, q, th$S_size, sum(th$truth_out_cells)), z$log_score)
    }
  }
  # K_h from the stored maps
  if (is.null(rec$kh) || !NROW(rec$kh)) return(invisible(NULL))
  kmap <- stats::setNames(K$map$mean, as.character(K$map$k))
  off <- kur_cn_radix(setdiff(names(p1), names(kmap)))
  fmap <- c(kmap, stats::setNames(rep(ex$g0, length(off)), off))
  for (h in KUR$days) {
    th <- tg$horizons[[as.character(h)]]
    z <- rec$kh[rec$kh$horizon == h, , drop = FALSE]
    if (!nrow(z) || is.null(th)) next
    total <- sum(th$truth_cells)
    a <- kur_kh(kmap, f, th$truth_on_U, total, h); b <- kur_kh(fmap, f, th$truth_on_U, total, h)
    eq <- kur_kh(stats::setNames(rep(0, length(kmap)), names(kmap)), f, th$truth_on_U, total, h)
    zr <- function(map, col) { v <- z[[col]][z$map == map]; if (length(v) == 1L) v else NA_real_ }
    tol <- 1e-12
    nn <- as.character(N$map$k)
    own_n <- kur_kh(stats::setNames(N$map$mean, nn), f, th$truth_on_U, total, h)
    kur_cmpnum(acc, "C_N", own_n$C, zr("N", "C"), tol)
    if (a$n_S >= 2L) kur_cmpnum(acc, "Kh_N", own_n$Kh, zr("N", "Kh"), tol)
    kur_cmpnum(acc, "n_S of K", a$n_S, zr("K", "n_S"))
    kur_cmpnum(acc, "C_K", a$C, zr("K", "C"), tol)
    if (a$n_S >= 2L) {
      kur_cmpnum(acc, "Kh_K", a$Kh, zr("K", "Kh"), tol)
      kur_cmpnum(acc, "Kh_fill", b$Kh, zr("fill", "Kh"), tol)
      kur_cmpnum(acc, "Kh_N_on_K (K row, Kh_eq)", eq$Kh, zr("K", "Kh_eq"), tol)
    }
  }
  invisible(NULL)
}

kur_layerfc <- function(opt, n_pilot = 40L, n_edge = 20L) {
  study <- Sys.getenv("KN_STUDY")
  tasks <- kus_table_file(file.path(opt$s1, "tables"), "tasks_ua_s1_units.tsv")
  for (n in c("k_root", "t_root", "n_root", "data_root", "target_root")) tasks[[n]] <- as.character(tasks[[n]])
  t1 <- tasks[!duplicated(tasks$dataset_id), , drop = FALSE]
  p <- t1[t1$pilot_set %in% KUR$pilot_sets, ]
  e <- t1[!is.na(t1$edge) & t1$edge != "none", ]
  ids <- c(kur_select(p$dataset_id, p$pilot_set, n_pilot),
           kur_select(e$dataset_id, ifelse(e$main_set == "own_pool3", "edge_own", "edge_cpl"), n_edge))
  acc <- new.env(); acc$rows <- list()
  for (id in unique(ids)) {
    row <- t1[t1$dataset_id == id, ][1L, ]
    rec <- kur_read(kus_units_file(opt$s1, "u1", row$rate_id, id))
    if (is.null(rec)) { kur_check(acc, "unit record present", FALSE); next }
    kur_layer_one(acc, row, rec, study, opt$s1)
  }
  s <- kur_summary(acc$rows)
  kur_write(s, opt$out, "layer_fc")
  cat(sprintf("layerfc: data sets %d\n", length(unique(ids))))
  print(s, row.names = FALSE, digits = 3)
  invisible(s)
}

# ---- the layer below: items from node tables, fits and counts ----------------------------------------------
kur_cn <- function(labels) do.call(rbind, lapply(strsplit(as.character(labels), ".", fixed = TRUE), as.numeric))
# pairs (lo, hi = lo + one copy of one chromosome), row indices
kur_pairs <- function(labels) {
  cn <- kur_cn(labels)
  index <- stats::setNames(seq_along(labels), labels)
  do.call(rbind, lapply(seq_len(ncol(cn)), function(j) {
    up <- cn; up[, j] <- up[, j] + 1
    hi <- index[apply(up, 1L, function(z) paste(format(z, trim = TRUE, scientific = FALSE), collapse = "."))]
    k <- which(!is.na(hi))
    cbind(lo = k, hi = unname(hi[k]))
  }))
}
kur_items <- function(truth, fit, counts, interval, n_major) {
  nodes <- truth$nodes
  nodes$karyotype <- as.character(nodes$karyotype)
  kar <- nodes$karyotype
  total <- rowSums(counts)
  last <- stats::setNames(counts[, ncol(counts)], rownames(counts))
  domain <- as.character(fit$domain)
  majors <- domain[seq_len(n_major)]
  cells <- unname(total[kar]); cells[is.na(cells)] <- 0
  pred <- stats::setNames(as.numeric(fit$prediction$fitness), as.character(fit$prediction$karyotype))
  p <- unname(pred[kar])
  dropped_all <- setdiff(names(total)[total > 0], domain)
  # item 1
  b <- which(nodes$in_benchmark & is.finite(nodes$rate))
  bn <- nodes[b, ]
  tot <- bn$count_t0 + bn$count_t1
  el <- bn$distance == 0 & tot >= 5
  if (!any(el)) el <- bn$distance == 0
  w <- ifelse(el, tot, 0); w <- w / sum(w)
  tr <- bn$rate - sum(w * bn$rate)
  pf <- p[b]
  if (all(is.finite(pf[w > 0]))) { pr <- pf - sum((w * pf)[w > 0]); pr[!is.finite(pf)] <- 0 } else pr <- rep(0, length(b))
  err2 <- (pr - tr)^2
  wc <- cells[b] > 0
  dr1 <- wc & bn$karyotype %in% dropped_all
  item1 <- data.frame(n_cells = sum(wc), n_cells_drop = sum(dr1), sse_cells = sum(err2[wc]), sse_cells_drop = sum(err2[dr1]),
                      sst_cells_drop = sum(tr[dr1]^2), n_all = length(b), n_all_drop = sum(bn$karyotype %in% dropped_all),
                      sse_all = sum(err2), sse_all_drop = sum(err2[bn$karyotype %in% dropped_all]))
  # item 2
  p0 <- last[last > 0]
  if (is.null(fit$map)) {
    item2 <- data.frame(status = "no_map", value = NA_real_, share_all = NA_real_, off_cells = NA_real_, off_dropped_cells = NA_real_,
                        all_cells = sum(p0), n_kar = NA_real_, n_no_rate = NA_real_, sd70 = NA_real_)
  } else {
    off <- setdiff(names(p0), as.character(fit$map$k))
    od <- intersect(off, dropped_all)
    r <- nodes$rate[match(od, kar)]
    okr <- is.finite(r)
    sd70 <- NA_real_
    if (any(okr)) { wt <- p0[od][okr] / sum(p0[od][okr]); sd70 <- unname(sqrt(sum(wt * (r[okr] - sum(wt * r[okr]))^2)) * 70) }
    item2 <- data.frame(status = if (length(off)) "ok" else "no_off", value = if (length(off)) sum(p0[od]) / sum(p0[off]) else NA_real_,
                        share_all = sum(p0[od]) / sum(p0), off_cells = sum(p0[off]), off_dropped_cells = sum(p0[od]),
                        all_cells = sum(p0), n_kar = sum(okr), n_no_rate = sum(!okr), sd70 = sd70)
  }
  # edges
  e <- kur_pairs(kar)
  obs <- nodes$distance == 0
  e <- e[obs[e[, "lo"]] | obs[e[, "hi"]], , drop = FALSE]
  lo <- e[, "lo"]; hi <- e[, "hi"]
  base <- nodes$in_benchmark[lo] & nodes$in_benchmark[hi]
  dr <- nodes$rate[hi] - nodes$rate[lo]
  bd <- abs(dr[base & is.finite(dr)])
  theta <- if (length(bd)) max(3 * stats::median(bd), 0.005) else NA_real_
  large <- is.finite(dr) & is.finite(theta) & abs(dr) >= theta
  small <- base & is.finite(dr) & is.finite(theta) & abs(dr) < theta
  dp <- p[hi] - p[lo]
  risen_nodes <- kar %in% majors & nodes$count_t0 == 0
  risen <- risen_nodes[lo] | risen_nodes[hi]
  far <- pmin(cells[lo], cells[hi])
  class <- ifelse(far == 0, "far0", ifelse(far == 1, "far1", ifelse(far <= 4, "far2-4", ifelse(far <= 19, "far5-19", "far20+"))))
  item4 <- do.call(rbind, lapply(c("study", "bench"), function(nd) {
    use <- large & (nd == "study" | base)
    r <- use & risen & is.finite(dp); o <- use & !risen & is.finite(dp)
    data.frame(nodes = nd, n_risen_majors = sum(risen_nodes), n_large = sum(use), abs_all = sum(abs(dr[use])), abs_risen = sum(abs(dr[use & risen])),
               sq_all = sum(dr[use]^2), sq_risen = sum(dr[use & risen]^2), n_r = sum(r), pr_r = sum(dp[r] * dr[r]), rr_r = sum(dr[r]^2),
               n_o = sum(o), pr_o = sum(dp[o] * dr[o]), rr_o = sum(dr[o]^2), stringsAsFactors = FALSE)
  }))
  item5 <- do.call(rbind, lapply(c("study", "bench"), function(nd) do.call(rbind, lapply(KUR$classes, function(cl) {
    L <- large & (nd == "study" | base) & class == cl & is.finite(dp)
    S <- small & class == cl & is.finite(dp)
    data.frame(nodes = nd, class = cl, n_L = sum(L), pr_L = sum(dp[L] * dr[L]), rr_L = sum(dr[L]^2),
               n_S = sum(S), e2_S = sum((dp[S] - dr[S])^2), rr_S = sum(dr[S]^2), stringsAsFactors = FALSE)
  }))))
  # item 6: (major, one-step neighbour) pairs, in either direction of the copy step
  all <- kur_pairs(kar)
  a <- c(all[, "lo"], all[, "hi"]); n <- c(all[, "hi"], all[, "lo"])
  use <- kar[a] %in% majors & !kar[n] %in% majors & kar[n] %in% domain & nodes$in_benchmark[n] &
    is.finite(nodes$rate[a]) & is.finite(nodes$rate[n]) & is.finite(p[a]) & is.finite(p[n])
  a <- a[use]; n <- n[use]
  err <- (p[n] - p[a]) - (nodes$rate[n] - nodes$rate[a])
  wc <- cells[n] > 0
  cnt <- unname(last[kar]); cnt[is.na(cnt)] <- 0
  s <- cnt > 0 & is.finite(nodes$fitness)
  f0 <- sum(cnt[s] * nodes$fitness[s]) / sum(cnt[s])
  item6 <- data.frame(med_cells = if (any(wc)) stats::median(err[wc]) else NA_real_, n_cells = sum(wc),
                      med_nocells = if (any(!wc)) stats::median(err[!wc]) else NA_real_, n_nocells = sum(!wc),
                      bcast = 2 * truth$beta_own * interval * f0)
  list(item1 = item1, item2 = item2, item4 = item4, item5 = item5, item6 = item6, theta = theta, n_domain = length(domain))
}

kur_item_compare <- function(acc, mine, theirs, id, arm) {
  for (it in c("item1", "item2", "item4", "item5", "item6")) {
    a <- mine[[it]]; b <- theirs[[it]]
    b <- if (is.null(b)) NULL else b[b$dataset_id == id & b$arm == arm, , drop = FALSE]
    keys <- switch(it, item4 = "nodes", item5 = c("nodes", "class"), character(0))
    ka <- if (length(keys)) do.call(paste, a[keys]) else rep("", nrow(a))
    kb <- if (is.null(b) || !nrow(b)) character(0) else if (length(keys)) do.call(paste, b[keys]) else rep("", nrow(b))
    cols <- setdiff(names(a), keys)
    for (j in seq_len(nrow(a))) {
      k <- which(kb == ka[j])
      if (!length(k)) {
        # item 5 may leave out an empty class
        empty <- it == "item5" && a$n_L[j] == 0 && a$n_S[j] == 0
        kur_check(acc, paste(it, "row present"), empty)
        next
      }
      for (cn in cols) {
        if (!cn %in% names(b)) { kur_check(acc, paste(it, "column missing", cn), FALSE); next }
        if (is.character(a[[cn]])) kur_check(acc, paste(it, cn), identical(as.character(b[[cn]][k[1L]]), a[[cn]][j])) else
          kur_cmpnum(acc, paste(it, cn), a[[cn]][j], b[[cn]][k[1L]], 1e-12 * max(1, abs(a[[cn]][j]), na.rm = TRUE))
      }
    }
    if (length(setdiff(kb, ka))) kur_check(acc, paste(it, "row on their side only"), FALSE)
  }
}

kur_layeritem <- function(opt, n_main = 40L, n_ctl = 10L) {
  study <- Sys.getenv("KN_STUDY")
  tabs <- file.path(opt$s1, "tables")
  tasks <- lapply(c(own = "own", cpl = "cpl"), function(w) kus_table_file(tabs, paste0("tasks_ua_axis1_", w, ".tsv"), "ua_axis1_manifest.tsv"))
  cols <- c("dataset_id", "rate_id", "design_id", "generator", "fit_oracle", "fit_default", "fit_both", "fit_root", "truth_root", "data_root")
  tasks <- do.call(rbind, lapply(tasks, function(z) z[, cols]))
  prof <- c(kur_read_dir(file.path(opt$s1, "axis1", "u1", "own"), "^task_[0-9]+\\.rds$"),
            kur_read_dir(file.path(opt$s1, "axis1", "u1", "cpl"), "^task_[0-9]+\\.rds$"))
  T6 <- kur_profile_tables(prof)
  ok <- T6$meta[T6$meta$status == "ok", ]
  ids <- unlist(lapply(list(c("own_pool3", n_main), c("cpl_old15", n_main), c("bg-G", n_ctl), c("bg-MG", n_ctl)), function(z) {
    u <- ok$dataset_id[ok$set == z[1L]]
    kur_select(u, rep(z[1L], length(u)), as.integer(z[2L]))
  }))
  acc <- new.env(); acc$rows <- list(); n_arms <- 0L
  for (id in ids) {
    row <- tasks[tasks$dataset_id == id, ][1L, ]
    if (is.na(row$dataset_id)) { kur_check(acc, "task row present", FALSE); next }
    tf <- file.path(kl2g_abs(row$truth_root, study), "truths", "truth", row$rate_id, paste0(id, "__truth.rds"))
    truth <- kur_read(tf)$truth
    counts <- kl2g_read_counts(row$data_root, study, row$generator, id)$counts
    for (j in which(ok$dataset_id == id)) {
      arm <- ok$arm[j]
      fid <- row[[paste0("fit_", arm)]]
      fit <- kur_read(file.path(kl2g_abs(row$fit_root, study), "fits", "karst", row$rate_id, paste0(fid, ".rds")))
      if (is.null(truth) || is.null(fit)) { kur_check(acc, "truth and fit record present", FALSE); next }
      nm <- if (!is.null(fit$meta$n_major)) fit$meta$n_major else ok$n_major[j]
      interval <- kur_interval_of(row$design_id)
      m <- kur_items(truth, fit, counts, interval, nm)
      n_arms <- n_arms + 1L
      kur_cmpnum(acc, "n_major", nm, ok$n_major[j])
      kur_cmpnum(acc, "n_domain", m$n_domain, ok$n_domain[j])
      kur_cmpnum(acc, "theta against the truth object", m$theta, truth$summary$theta, 1e-12)
      kur_item_compare(acc, m, T6, id, arm)
    }
  }
  s <- kur_summary(acc$rows)
  kur_write(s, opt$out, "layer_items")
  cat(sprintf("layeritem: data sets %d, data set and arm %d\n", length(ids), n_arms))
  print(s, row.names = FALSE, digits = 3)
  invisible(s)
}

# ---- comparison with the scorers' tables ------------------------------------------------------------------
# Table of names (tab separated). One line per scorer column set:
#   label      one comparison (one row of the output), usually one scorer table
#   my_file    the long table of mine: p2 p3 p4 p5 kh p6 p6_check p7 u_p2 u_p4 counts
#   my_filter  conditions on my rows that are the scope of this label (same syntax as filter; empty: all)
#   their_file path relative to --scorer
#   set, reading, quantity   a literal, or a template with their column names in braces, e.g. item3:{cell}:{nodes}
#   value_col, lo_col, hi_col, word_col   their column names (empty: not compared)
#   filter     conditions on their values as they stand: col=value, col!=value, col~regex, col!~regex, joined by &
#   rename     col:theirs>mine|theirs>mine, several columns joined by ;   (empty: none)
kur_filter <- function(d, spec) {
  if (!nzchar(spec)) return(d)
  for (f in strsplit(spec, "&", fixed = TRUE)[[1L]]) {
    op <- regmatches(f, regexpr("!=|!~|=|~", f))
    col <- sub("(!=|!~|=|~).*$", "", f)
    val <- substring(f, nchar(col) + nchar(op) + 1L)
    if (!col %in% names(d)) stop("a filter names a column that the table does not have: ", col, call. = FALSE)
    x <- as.character(d[[col]])
    hit <- if (op %in% c("~", "!~")) grepl(val, x) else x %in% val
    d <- d[if (startsWith(op, "!")) !hit else hit, , drop = FALSE]
  }
  d
}
kur_fill <- function(tpl, d) {
  out <- rep(tpl, nrow(d))
  for (v in regmatches(tpl, gregexpr("\\{[^}]+\\}", tpl))[[1L]]) {
    col <- substr(v, 2L, nchar(v) - 1L)
    if (!col %in% names(d)) stop("the scorer's table has no column ", col, call. = FALSE)
    out <- vapply(seq_along(out), function(i) sub(v, as.character(d[[col]][i]), out[i], fixed = TRUE), "")
  }
  out
}
kur_their_rows <- function(line, d) {
  d <- kur_filter(d, line$filter)
  if (nzchar(line$rename)) for (r in strsplit(line$rename, ";", fixed = TRUE)[[1L]]) {
    col <- sub(":.*$", "", r)
    d[[col]] <- as.character(d[[col]])
    for (m in strsplit(sub("^[^:]*:", "", r), "|", fixed = TRUE)[[1L]]) {
      kv <- strsplit(m, ">", fixed = TRUE)[[1L]]
      d[[col]][d[[col]] %in% kv[1L]] <- if (length(kv) > 1L) kv[2L] else ""
    }
  }
  if (!nrow(d)) return(NULL)
  get <- function(col, num) {
    if (!nzchar(col)) return(if (num) rep(NA_real_, nrow(d)) else rep("", nrow(d)))
    if (!col %in% names(d)) stop("the scorer's table has no column ", col, call. = FALSE)
    if (num) suppressWarnings(as.numeric(d[[col]])) else { z <- as.character(d[[col]]); z[is.na(z)] <- ""; z }
  }
  data.frame(set = kur_fill(line$set, d), reading = kur_fill(line$reading, d), quantity = kur_fill(line$quantity, d),
             value = get(line$value_col, TRUE), lo = get(line$lo_col, TRUE), hi = get(line$hi_col, TRUE), word = get(line$word_col, FALSE),
             has_value = nzchar(line$value_col), has_lo = nzchar(line$lo_col), has_hi = nzchar(line$hi_col), has_word = nzchar(line$word_col),
             stringsAsFactors = FALSE)
}
kur_compare_table <- function(mine, theirs) {
  key <- function(d) paste(d$set, d$reading, d$quantity, sep = "\r")
  if (anyDuplicated(key(theirs))) {
    # several name lines may give different columns of one row: merge them
    theirs <- do.call(rbind, lapply(split(theirs, factor(key(theirs), unique(key(theirs)))), function(z) {
      r <- z[1L, ]
      for (f in c("value", "lo", "hi", "word")) { h <- which(z[[paste0("has_", f)]]); if (length(h) > 1L) stop("the name table gives one cell twice", call. = FALSE)
        if (length(h)) { r[[f]] <- z[[f]][h]; r[[paste0("has_", f)]] <- TRUE } }
      r
    }))
  }
  qs <- unique(theirs$quantity)
  m <- mine[mine$quantity %in% qs, , drop = FALSE]
  k <- match(key(theirs), key(m))
  both <- !is.na(k)
  a <- m[k[both], , drop = FALSE]; b <- theirs[both, , drop = FALSE]
  diffs <- function(f) {
    use <- b[[paste0("has_", f)]]
    x <- as.numeric(a[[f]])[use]; y <- b[[f]][use]
    na_side <- sum(is.na(x) != is.na(y))
    d <- abs(x - y); d[!is.na(x) & !is.na(y) & x == y] <- 0
    list(d = d[!is.na(d)], na = na_side)
  }
  v <- diffs("value"); l <- diffs("lo"); h <- diffs("hi")
  words <- sum(a$word[b$has_word] != b$word[b$has_word])
  only_mine <- sum(!key(m) %in% key(theirs)); only_theirs <- sum(!both)
  maxv <- if (length(v$d)) max(v$d) else 0
  maxe <- if (length(c(l$d, h$d))) max(c(l$d, h$d)) else 0
  na <- v$na + l$na + h$na
  data.frame(rows_compared = sum(both), max_diff_values = maxv, max_diff_ends = maxe, values_over_1e12 = sum(v$d > 1e-12),
             ends_over_1e9 = sum(c(l$d, h$d) > 1e-9), na_on_one_side = na, words_differ = words, only_mine = only_mine,
             only_theirs = only_theirs, mine_not_mapped = sum(!mine$quantity %in% qs),
             verdict = if (sum(both) > 0 && maxv <= 1e-12 && maxe <= 1e-9 && na == 0 && words == 0 && only_mine == 0 && only_theirs == 0) "agrees" else "does not agree",
             stringsAsFactors = FALSE)
}
kur_read_mine <- function(f) {
  x <- utils::read.delim(f, quote = "", comment.char = "", colClasses = "character", na.strings = character(0))
  for (n in c("value", "lo", "hi")) x[[n]] <- suppressWarnings(as.numeric(x[[n]]))
  x
}
kur_read_their <- function(f) {
  if (grepl("\\.rds$", f)) return(as.data.frame(readRDS(f)))
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) kl2g_read_table(f) else kl2g_read_plain(f)
}
kur_compare <- function(opt) {
  names_tab <- utils::read.delim(opt$names, quote = "", comment.char = "#", colClasses = "character", na.strings = character(0))
  out <- list()
  for (t in unique(names_tab$label)) {
    lines <- names_tab[names_tab$label == t, , drop = FALSE]
    if (length(unique(paste(lines$my_file, lines$my_filter))) != 1L) stop("one label has two files or filters of mine: ", t, call. = FALSE)
    th <- do.call(rbind, lapply(seq_len(nrow(lines)), function(i) kur_their_rows(lines[i, ], kur_read_their(file.path(opt$scorer, lines$their_file[i])))))
    mine <- kur_filter(kur_read_mine(file.path(opt$mine, paste0(lines$my_file[1L], ".tsv"))), lines$my_filter[1L])
    out[[t]] <- data.frame(table = t, kur_compare_table(mine, th), stringsAsFactors = FALSE)
  }
  s <- do.call(rbind, out)
  kur_write(s, opt$out, "compare")
  op <- options(width = 250); on.exit(options(op))
  print(s, row.names = FALSE, digits = 3)
  invisible(s)
}

# ---- unit values and counts of data sets -------------------------------------------------------------------
kur_long_units <- function(d, set, reading, cols) kur_bind(lapply(names(cols), function(q) {
  if (!nrow(d)) return(kur_bind(list()))
  data.frame(set = set, reading = reading, quantity = q, value = d[[cols[[q]]]], lo = NA_real_, hi = NA_real_, word = "", stringsAsFactors = FALSE)
}))
kur_counts_table <- function(T6) {
  meta <- T6$meta
  tally <- function(what, group) {
    if (!length(group)) return(kur_bind(list()))
    z <- table(group)
    kur_row(what, names(z), "n", as.vector(z))
  }
  a <- tally("data set by arm: set:arm:rate:status", paste(meta$set, meta$arm, meta$rate_id, meta$status, sep = ":"))
  i2 <- kur_join(T6$item2, meta)
  g <- paste(i2$.set, i2$arm, sep = ":")
  b <- tally("item 2: set:arm:status", paste(g, i2$status, sep = ":"))
  per <- function(what, v) {
    z <- tapply(v, g, sum, na.rm = TRUE)
    kur_row(what, names(z), "n", as.vector(z))
  }
  kur_bind(list(a, b,
    per("item 2: dropped starting karyotypes without a true rate: set:arm", as.numeric(i2$n_no_rate)),
    per("item 2: data sets with exactly one dropped, off-map karyotype with a true rate (SD 0 by construction): set:arm", i2$n_kar %in% 1),
    per("item 2: data sets with at least one dropped, off-map karyotype with a true rate: set:arm", !is.na(i2$n_kar) & i2$n_kar >= 1)))
}
kur_units <- function(opt) {
  cells <- kur_load_cells(opt$cells, opt$cells_sha)
  U <- kur_frame(kur_read_dir(file.path(opt$s1, "units_u1")), KUR$supp_members, cells)
  G <- kur_gap_units(kur_frame(kur_read_dir(file.path(opt$gap, "units_u1")), KUR$gap_members, cells))
  D <- kur_part2_units(U)
  u2 <- kur_long_units(D, D$pilot_set, paste(D$dataset_id, D$day, sep = ":"),
                       list(level_part = "level_p", support_part = "support_p", values_part = "values_p", gap = "gap_p"))
  C <- kur_cpl_old(G); C <- C[C$counted, , drop = FALSE]
  u4 <- kur_long_units(C, "cpl_old15", paste(C$dataset_id, C$day, sep = ":"), list(a = "a", b = "b", c = "c", gap = "g"))
  prof <- c(kur_read_dir(file.path(opt$s1, "axis1", "u1", "own"), "^task_[0-9]+\\.rds$"),
            kur_read_dir(file.path(opt$s1, "axis1", "u1", "cpl"), "^task_[0-9]+\\.rds$"))
  cn <- kur_counts_table(kur_profile_tables(prof))
  kur_write(u2, opt$out, "u_p2"); kur_write(u4, opt$out, "u_p4"); kur_write(cn, opt$out, "counts")
  cat(sprintf("units: rows u_p2 %d, u_p4 %d, counts %d\n", nrow(u2), nrow(u4), nrow(cn)))
  invisible(list(u_p2 = u2, u_p4 = u4, counts = cn))
}

# ---- entry ------------------------------------------------------------------------------------------------
kur_options <- function(args, study) {
  opt <- list(s1 = file.path(study, "results_hpc/ua/ua_s1_20261225"), gap = file.path(study, "results_hpc/l2d/l2d_gap_20261224"),
              cells = file.path(study, KUR$cells_file), cells_sha = KUR$cells_sha, out = NULL, mine = NULL, names = NULL,
              scorer = NULL, pilot_gate = NULL, pilot_sha = NULL)
  i <- 1L
  while (i <= length(args)) {
    n <- gsub("-", "_", sub("^--", "", args[i]))
    if (!n %in% names(opt) || i == length(args)) stop("unknown or empty option: ", args[i], call. = FALSE)
    opt[[n]] <- args[i + 1L]; i <- i + 2L
  }
  if (is.null(opt$out)) opt$out <- file.path(opt$s1, "recompute_u1")
  if (is.null(opt$mine)) opt$mine <- opt$out
  opt
}
kur_main <- function(args) {
  study <- normalizePath(Sys.getenv("KN_STUDY", "."))
  kur_setup(study)
  mode <- args[1L]
  opt <- kur_options(args[-1L], study)
  if (mode == "agg") {
    if (is.null(opt$pilot_gate) || is.null(opt$pilot_sha)) stop("agg needs --pilot-gate FILE and --pilot-sha SHA256 (spec 1.2)", call. = FALSE)
    invisible(kur_agg(opt))
  } else if (mode == "layerfc") invisible(kur_layerfc(opt)) else if (mode == "layeritem") invisible(kur_layeritem(opt)) else
    if (mode == "units") invisible(kur_units(opt)) else if (mode == "compare") invisible(kur_compare(opt)) else
      stop("mode: agg, layerfc, layeritem, units or compare", call. = FALSE)
}

if (sys.nframe() == 0L) kur_main(commandArgs(TRUE))
