# L2d, stage C, step C.8 (agent L2D_C.8s): the second computation of the coupling `cpl` of every landscape of the table
# (design/D2d_COUPLING_r2.md, section 2.2; note 11.2 part (a)). Written from section 2.2 and 4.4 alone: it does not use the
# constructor's measure kernel, its measure functions or its check. What it shares with the constructor is only what the note
# calls the landscape itself: the rebuild of a landscape from its stored row (kn_l2d_cpl_landscape_from_row) and the fitness
# evaluator (rv_fitness). The solve sample is drawn here again from its key (4.4), and compared with the constructor's sampler in the test.
#
#   Rscript R/kn_l2d_cpl_second.R run TABLE --out DIR [--part K --of N] [--ids ID1,ID2,...]
#   Rscript R/kn_l2d_cpl_second.R summary TABLE --root DIR --out DIR --verdict FILE
#
# Environment (as the line's other jobs): KN_STUDY, KN_CPL_CODE (folder lib_l2d_cpl_code), RVSIM_LIB (folder lib_l2d_cpl_rvsim), KN_OUT.
# run     reads the landscape table through the split guard, rebuilds the landscapes of part K of N (rows k, k + N, k + 2N, ...),
#         and writes DIR/second_part_<K>_of_<N>.tsv (refused if it exists). It prints counts only.
# summary reads the part files of DIR_ROOT, checks that every landscape of the table is there exactly once, writes the per-level
#         summary and the verdict file (line 1 PASS or FAIL). A solved level (not str, not the hinge twin) fails if |own - stored| > 1e-9
#         or |own - set level| > 0.001; str and the hinge twin are compared with the stored value only.
# Reading of section 2.2 (choices where it leaves one) is in log/L2D_C.8s.md.

KN2 <- list(tol_stored = 1e-9, tol_set = 0.001, rate_k = 0.1, solved = c("m0p50", "m0p25", "p0p00", "p0p25"),
            cols = c("landscape_id", "cpl_level_id", "cpl_level_set", "cpl_stored", "cpl_own", "d_stored", "d_set", "n_units",
                     "slope_stored", "slope_own", "cor_stored", "cor_own", "vr_stored", "vr_own", "n_solve", "status"))

# ---- the two functions of section 2.2, in plain R ------------------------------------------------------------------------------
# True rate of ABM-Karst's formula (GRF style 0) from a fitness f: log(1 + 0.1 f) / 0.1 (f > 0).
kn2_rate <- function(f, k = KN2$rate_k) log1p(k * f) / k

# The solve sample of 4.4: t uniform on 0..W, then for each karyotype with t > 0 a chromosome draw and a direction draw;
# a step that would leave [lo_c, hi_c] takes the other direction. The key seeds the stream (kn_set_seed of the study's code).
kn2_region <- function(n, W, key, lo, hi, n_chr = 22L, founder = 2L) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_set_seed(key)
  X <- matrix(as.integer(founder), n, n_chr)
  t <- sample.int(W + 1L, n, replace = TRUE) - 1L
  for (i in seq_len(n)) {
    if (t[i] == 0L) next
    ch <- sample.int(n_chr, t[i], replace = TRUE)
    di <- sample(c(-1L, 1L), t[i], replace = TRUE)
    for (s in seq_len(t[i])) {
      v <- X[i, ch[s]] + di[s]
      if (v < lo[ch[s]] || v > hi[ch[s]]) v <- X[i, ch[s]] - di[s]
      X[i, ch[s]] <- v
    }
  }
  X
}

# cpl, cpl_slope, cpl_cor, the variance ratio and the number of units from the true gain and loss steps.
# g, l: matrices (karyotypes x chromosomes); NA where (x, c) is not a unit. Section 2.2:
#  * the other chromosomes of x that are units, in chromosome order, go alternately to half A (ranks 1, 3, 5, ...) and half B (ranks 2, 4, ...);
#  * levA, levB = median of the gain and loss steps of the chromosomes of the half; each half needs at least 3 sides (gain and loss values);
#  * cpl = sum[(g - levB)(l - levA) + (l - levB)(g - levA)] / sum[(l - levA)(l - levB) + (g - levA)(g - levB)] over the units that have both levels;
#  * beside: lev = median of all sides of the other unit chromosomes; G = g - lev, L = l - lev; slope = 2 sum GL / (sum G^2 + sum L^2),
#    cor = sum GL / sqrt(sum G^2 sum L^2), variance ratio = sum G^2 / sum L^2 (over the same units).
kn2_coupling <- function(g, l) {
  num <- 0; den <- 0; sgl <- 0; sgg <- 0; sll <- 0; nu <- 0L
  for (i in seq_len(nrow(g))) {
    un <- which(!is.na(g[i, ]) & !is.na(l[i, ]))
    if (length(un) < 5L) next                            # a unit needs at least 4 other unit chromosomes (2 per half, 3 sides each)
    for (c in un) {
      oth <- un[un != c]
      a <- oth[seq(1L, length(oth), by = 2L)]
      b <- if (length(oth) >= 2L) oth[seq(2L, length(oth), by = 2L)] else integer(0)
      sa <- c(g[i, a], l[i, a]); sb <- c(g[i, b], l[i, b])
      if (length(sa) < 3L || length(sb) < 3L) next
      la <- median(sa); lb <- median(sb)
      gg <- g[i, c]; ll <- l[i, c]
      num <- num + (gg - lb) * (ll - la) + (ll - lb) * (gg - la)
      den <- den + (ll - la) * (ll - lb) + (gg - la) * (gg - lb)
      lev <- median(c(g[i, oth], l[i, oth])); G <- gg - lev; L <- ll - lev
      sgl <- sgl + G * L; sgg <- sgg + G^2; sll <- sll + L^2
      nu <- nu + 1L
    }
  }
  c(cpl = num / den, cpl_slope = 2 * sgl / (sgg + sll), cpl_cor = sgl / sqrt(sgg * sll), var_ratio = sgg / sll, n_units = nu)
}

# The steps of a landscape at the karyotypes X: fitness at x and at its two neighbours of every chromosome (NA outside [lo, hi]);
# a unit has both neighbours inside the bounds and f > 0 at x and at both neighbours. The evaluator is the landscape's own (rv_fitness, style 0).
kn2_steps <- function(ls, X, lo, hi) {
  n <- nrow(X); C <- ncol(X)
  f0 <- as.numeric(rv_fitness(ls, X, 0L))
  g <- matrix(NA_real_, n, C); l <- matrix(NA_real_, n, C)
  for (c in seq_len(C)) {
    up <- X; dn <- X; up[, c] <- up[, c] + 1L; dn[, c] <- dn[, c] - 1L
    ok <- up[, c] <= hi[c] & dn[, c] >= lo[c]
    if (!any(ok)) next
    fu <- rep(NA_real_, n); fd <- rep(NA_real_, n)
    fu[ok] <- as.numeric(rv_fitness(ls, up[ok, , drop = FALSE], 0L)); fd[ok] <- as.numeric(rv_fitness(ls, dn[ok, , drop = FALSE], 0L))
    unit <- ok & !is.na(f0) & f0 > 0 & !is.na(fu) & fu > 0 & !is.na(fd) & fd > 0
    r0 <- kn2_rate(f0[unit])
    g[unit, c] <- kn2_rate(fu[unit]) - r0
    l[unit, c] <- kn2_rate(fd[unit]) - r0
  }
  list(g = g, l = l)
}

# The second computation for one landscape object x of the family C, on its own solve sample (key, region and size of its record).
kn2_measure <- function(x, n_solve = x$solve$n_solve, W = x$solve$region_W, key = x$solve$key) {
  C <- length(x$cpl_founder)
  lo <- if (length(x$min_cn)) pmax(1L, as.integer(x$min_cn)) else rep(1L, C)
  hi <- if (length(x$max_cn)) pmin(8L, as.integer(x$max_cn)) else rep(8L, C)
  if (length(lo) == 1L) lo <- rep(lo, C); if (length(hi) == 1L) hi <- rep(hi, C)
  X <- kn2_region(n_solve, W, key, lo, hi, n_chr = C, founder = x$cpl_founder[1L])
  s <- kn2_steps(x, X, lo, hi)
  kn2_coupling(s$g, s$l)
}

# ---- the table ------------------------------------------------------------------------------------------------------------------
kn2_num <- function(v) suppressWarnings(as.numeric(as.character(v)))

# One row of the output for one landscape row of the table. The event of a row is set to "none": the stored value belongs to the bare landscape.
kn2_row <- function(row) {
  bare <- row; bare$cpl_event <- "none"
  x <- kn_l2d_cpl_landscape_from_row(bare)
  m <- kn2_measure(x)
  lvl <- as.character(row$cpl_level_id)
  set <- if (lvl %in% KN2$solved) kn2_num(row$cpl_level) else NA_real_
  stored <- kn2_num(row$cpl_measured)
  d_st <- unname(m["cpl"]) - stored; d_set <- unname(m["cpl"]) - set
  bad <- is.na(m["cpl"]) || is.na(d_st) || abs(d_st) > KN2$tol_stored || (lvl %in% KN2$solved && (is.na(d_set) || abs(d_set) > KN2$tol_set))
  data.frame(landscape_id = as.character(row$landscape_id), cpl_level_id = lvl, cpl_level_set = set, cpl_stored = stored, cpl_own = unname(m["cpl"]),
             d_stored = d_st, d_set = d_set, n_units = unname(m["n_units"]),
             slope_stored = kn2_num(row$cpl_slope), slope_own = unname(m["cpl_slope"]), cor_stored = kn2_num(row$cpl_cor), cor_own = unname(m["cpl_cor"]),
             vr_stored = kn2_num(row$cpl_var_ratio), vr_own = unname(m["var_ratio"]), n_solve = kn2_num(row$cpl_n_solve),
             status = if (bad) "FAIL" else "ok", stringsAsFactors = FALSE)
}

kn2_write_tsv <- function(d, file) {
  if (file.exists(file)) stop("refused: ", file, " exists (nothing is overwritten)", call. = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  utils::write.table(d, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}

# Mode run. `tab` is the guarded table (development rows only).
kn2_run <- function(tab, out, part = 1L, of = 1L, ids = NULL) {
  if (!is.finite(part) || !is.finite(of) || of < 1L || part < 1L || part > of) stop("--part K --of N needs 1 <= K <= N", call. = FALSE)
  if (anyDuplicated(tab$landscape_id)) stop("the landscape table has a repeated landscape_id", call. = FALSE)
  if (!is.null(ids)) tab <- tab[tab$landscape_id %in% ids, , drop = FALSE]
  mine <- tab[((seq_len(nrow(tab)) - 1L) %% of) + 1L == part, , drop = FALSE]
  file <- file.path(out, sprintf("second_part_%d_of_%d.tsv", as.integer(part), as.integer(of)))
  if (file.exists(file)) stop("refused: ", file, " exists (nothing is overwritten)", call. = FALSE)
  rows <- lapply(seq_len(nrow(mine)), function(i) kn2_row(mine[i, , drop = FALSE]))
  d <- if (length(rows)) do.call(rbind, rows) else as.data.frame(stats::setNames(rep(list(character(0)), length(KN2$cols)), KN2$cols))
  kn2_write_tsv(d, file)
  cat(sprintf("kn_l2d_cpl_second run: part %d of %d: %d landscape(s), %d failed\n", as.integer(part), as.integer(of), nrow(d), sum(d$status == "FAIL")))
  invisible(d)
}

# Mode summary: all parts of `root`, against the ids of the table `tab`.
kn2_summary <- function(tab, root, out, verdict) {
  if (file.exists(verdict) || file.exists(file.path(out, "second_all.tsv"))) stop("refused: the verdict file or the summary exists (nothing is overwritten)", call. = FALSE)
  fs <- sort(list.files(root, pattern = "^second_part_[0-9]+_of_[0-9]+\\.tsv$", full.names = TRUE))
  if (!length(fs)) stop("no part file under ", root, call. = FALSE)
  ofs <- unique(sub("^second_part_[0-9]+_of_([0-9]+)\\.tsv$", "\\1", basename(fs)))
  if (length(ofs) != 1L) stop("part files of different N under ", root, call. = FALSE)
  if (length(fs) != as.integer(ofs)) stop(sprintf("%d part file(s) found, %s expected", length(fs), ofs), call. = FALSE)
  d <- do.call(rbind, lapply(fs, utils::read.delim, stringsAsFactors = FALSE))
  miss <- setdiff(tab$landscape_id, d$landscape_id); extra <- setdiff(d$landscape_id, tab$landscape_id)
  dup <- sum(duplicated(d$landscape_id))
  d$class <- ifelse(d$cpl_level_id %in% KN2$solved, "solved", d$cpl_level_id)
  sm <- do.call(rbind, lapply(split(d, d$cpl_level_id), function(z) data.frame(
    cpl_level_id = z$cpl_level_id[1L], n = nrow(z), n_fail = sum(z$status == "FAIL"), max_abs_d_stored = max(abs(z$d_stored), na.rm = TRUE),
    max_abs_d_set = if (all(is.na(z$d_set))) NA_real_ else max(abs(z$d_set), na.rm = TRUE), median_n_units = stats::median(z$n_units),
    max_abs_slope_diff = max(abs(z$slope_own - z$slope_stored), na.rm = TRUE), max_abs_cor_diff = max(abs(z$cor_own - z$cor_stored), na.rm = TRUE),
    max_abs_vr_diff = max(abs(z$vr_own - z$vr_stored), na.rm = TRUE), stringsAsFactors = FALSE)))
  pass <- !length(miss) && !length(extra) && dup == 0L && all(d$status == "ok") && !anyNA(d$cpl_own)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  kn2_write_tsv(d[, setdiff(names(d), "class")], file.path(out, "second_all.tsv"))
  kn2_write_tsv(sm, file.path(out, "second_by_level.tsv"))
  lines <- c(if (pass) "PASS" else "FAIL",
             sprintf("landscapes in the table: %d; computed: %d; missing: %d; not in the table: %d; repeated: %d", nrow(tab), nrow(d), length(miss), length(extra), dup),
             sprintf("failed rows: %d (solved levels: %d of %d)", sum(d$status == "FAIL"), sum(d$status == "FAIL" & d$class == "solved"), sum(d$class == "solved")),
             sprintf("largest |own - stored|: %.3g (limit %.0e); largest |own - set level| on solved levels: %.3g (limit %.3g)", max(abs(d$d_stored), na.rm = TRUE), KN2$tol_stored,
                     max(abs(d$d_set[d$class == "solved"]), na.rm = TRUE), KN2$tol_set),
             sprintf("rule: a solved level fails with a difference above %.0e from the stored value or %.3g from the set level; str and the hinge twin are compared with the stored value only", KN2$tol_stored, KN2$tol_set))
  tmp <- paste0(verdict, ".tmp", Sys.getpid()); writeLines(lines, tmp); if (!file.rename(tmp, verdict)) stop("could not write ", verdict, call. = FALSE)
  cat(sprintf("kn_l2d_cpl_second summary: %s; %d landscape(s), %d failed, %d missing\n", lines[1L], nrow(d), sum(d$status == "FAIL"), length(miss)))
  invisible(pass)
}

# ---- the script -----------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default = NULL) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  usage <- "usage: kn_l2d_cpl_second.R run TABLE --out DIR [--part K --of N] [--ids A,B] | summary TABLE --root DIR --out DIR --verdict FILE"
  if (length(args) < 2L || !(args[1L] %in% c("run", "summary"))) stop(usage, call. = FALSE)
  mode <- args[1L]; table_path <- args[2L]
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_task_common_Ver2.R"))     # the guard, the patched code and library, the simulators (the line's job form)
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))                           # constants, ids, keys, hexadecimal text; no compiled code is set up
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_tables_Ver2.R"))                         # kn_l2d_cpl_landscape_from_row (functions only)
  tab <- kn_split_guard_start(table_path)                                              # development rows of the landscape table, through the guard
  if (is.null(tab) || !all(c("landscape_id", "cpl_level_id", "cpl_measured") %in% names(tab))) stop("the table is not a landscape table of stage C", call. = FALSE)
  if (identical(mode, "run")) {
    out <- opt("out"); if (is.null(out)) stop(usage, call. = FALSE)
    ids <- opt("ids"); if (!is.null(ids)) ids <- strsplit(ids, ",", fixed = TRUE)[[1L]]
    kn2_run(tab, out, part = as.integer(opt("part", 1L)), of = as.integer(opt("of", 1L)), ids = ids)
  } else {
    root <- opt("root"); out <- opt("out"); verdict <- opt("verdict")
    if (is.null(root) || is.null(out) || is.null(verdict)) stop(usage, call. = FALSE)
    kn2_summary(tab, root, out, verdict)
  }
}
