# kn_l2d_m1_gates_Ver4.R (L2D-M1 S3, step M1.16 of line L2d, brief L2D_M1.S3): Ver4 of R/kn_l2d_m1_gates_Ver3.R (unchanged). Every changed or new line is marked `# L2D-M1 S3`; the rest is Ver3's text.
# What is new, for the core of stage M1 (design/D2d_RATE_M1_core_decisions.md, items 9 and 10; log/L2D_M1.16r.md (d)):
#   g6b                gate 6b: gate 6's check of the truth object, selected by generator, condition and rate (ABM-alfak with b = 1 - beta_own, rate r1, the event condition MD-G0p8-chr-x1p3),
#                      base seed 165201, design T2-i2-d3, the three true rules per cell; runs after the core's first populations, data sets and truth objects exist; verdict log/l2d_m1_gate6b.txt
#   g8b-r1-compute     gate 8b at rate r1 (5e-5), one task (map, engine, block) as g8b-compute; work folder <work>/g8b_r1, its own seed keys; g8b-r1-judge: verdict log/l2d_m1_gate8b_r1.txt
#   core-summary       the core's summary: the pilot's ten verdicts (read, never rewritten) plus 6b and 8b_r1, all PASS; writes log/l2d_m1c_gates_summary.tsv (never log/l2d_m1_gates_summary.tsv)
# The pilot's commands (maps, g1 ... g9, g8b-compute, g8b-judge, summary) are kept as they were, so Ver4 runs the pilot's gates the same way; the pilot's ten verdicts stand and are not rewritten.
# O-6 (log/L2D_M1.S5.md, 2026-12-19): the ABM-alfak form is confirmed (g = 2 P_kk - 1 - mean(beta_c); the truth object's rate is log(1 + dt f b)/dt with b = 1 - beta_own); gate 6b checks that form, in kn_l2d_g6_b_form().
# Earlier history of this file:
# (as kn_l2d_m1_gates_Ver3.R: L2D-M1 fix3 of kn_l2d_m1_gates_Ver2.R, unchanged: gate 6 read the truth file's record as the truth object; see the marked lines; Ver2 was fix round L2D_M1.7_fix of kn_l2d_m1_gates.R, unchanged; audit L2D_M1.8 findings 8, 11) -- the nine gates before any array of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md, sha256
# efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, section 6). A failure is a stop: every judge ends the process with exit 1 and writes
# FAIL on line 1 of its verdict file; a pass writes PASS. Each verdict file (log/l2d_m1_gate<N>.txt) also holds the hashes of its inputs, of the code and of the
# builds (key=value lines), so that a pass can be tied to what it saw.
#
# The gates run by sbatch on RED on the study's builds (hpc/l2d_m1_gates_job_Ver4.sh)  # L2D-M1 fix3: script name. Some need two R sessions, because both builds of a package have the same name   # L2D-M1 S3: script name Ver3 -> Ver4
# (karst: lib_l2d_rate and lib_l2d_rate_base; alfakR: lib_l2d_engine and the image's own). A session computes and saves; a judge compares the saved files.
#
#   Rscript R/kn_l2d_m1_gates_Ver4.R <command> --table TABLE [--key value ...]      # L2D-M1 fix3: script name   # L2D-M1 S3: script name Ver3 -> Ver4
#
#   command            library of the session              what it does
#   maps               any                                 picks the three gate maps (stored KARST maps, arm both, variant default, design T2-i2-d3, base seeds 165201 ...)
#                                                          and the gate data set; writes <work>/gate_inputs.rds (+ log/l2d_m1_gate_maps.tsv)
#   g1-compute  --side base|patched                        gate 1 on the gate data set: kernel, self probability, one fit, predict, as_alfak (base: lib_l2d_rate_base; patched: lib_l2d_rate)
#   g1-judge                                               identical() of the two sides
#   g2                 lib_l2d_rate                        gate 2, kernel law against the brute-force product, probability scale, 1e-14 relative
#   g3-fit, g3-reload  lib_l2d_rate                        gate 3: a fit under wlen, saved; read again in a fresh session; guard stops with another rule
#   g3-unpatched       lib_l2d_rate_base                   gate 3: the guard stops in a session with the unpatched library
#   g3-judge                                               gate 3 verdict
#   g4                 simulators (RVSIM_LIB)              gate 4, generator law: both simulators, uniform and per chromosome, against the closed form (see below)
#   g5                 simulators                          gate 5, population task, old path
#   g6                 simulators                          gate 6, truth objects of the three new populations of base seed 165201
#   g7-engine          lib_l2d_engine                      gate 7: the wrapper without a rule (engine library)
#   g7-image           the image's own alfakR              gate 7: kn_e2_engine (the image's alfakR)
#   g7-judge                                               gate 7 verdict
#   g8a                lib_l2d_engine + a karst library    gate 8a, one division against the closed form
#   g8b-compute --map i --engine old|new|old12 --block b   gate 8b: 200 replicates of one map and one engine (one Slurm task)
#   g8b-judge --blocks 1[,2,..]                            gate 8b verdict
#   g9                 any                                 gate 9, the length table and the weights computed by other code
#
# Gate 4 (open question of step M1.6, answered here): the closed-form check of the simulators' own README (gate G3, "the missegregation kernel, uniform and per
# chromosome") is not in this study's landscape/checks. It is written here, for the study's build, through rv_sim_run() as the population task calls it: n diploid
# cells, one step of dt = 0.1 day, no thinning. The number of cells that carry one extra copy of chromosome c is, for both simulators, binomial or Poisson with mean
# n f dt 2 P(diploid -> gain of c), P the single-daughter kernel at the rates in use; the two daughters of a division are mirror images, so the cells with one copy
# less of c are as many (exactly) as those with one more. One z per chromosome, summed over the 22 chromosomes against a chi-square with 22 degrees of freedom.
#
# Setup order (rule 1 of the split guard): kn_boot_guard.R (or kn_task_common.R, which holds it), every package and source(), the guard again,
# kn_split_guard_start(<table>) as the LAST setup step. Every read of a data set, population, truth object or fit follows kn_run2_assert_guard().

KL2DG <- list(
  version = "L2d M1 gates Ver4 (design/D2d_RATE_M1_r2.md efaa61a2; core decisions design/D2d_RATE_M1_core_decisions.md)",   # L2D-M1 S3: version string
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  gate_dataset_design = "T2-i2-d3", gate_rate = "r1", gate_condition = "G-w0p8", gate_seeds = 165201:165215, n_maps = 3L,
  rel_tol_kernel = 1e-14, mean_tol = 1e-14,
  rates_g2 = c(5e-5, 0.00049, 0.01),
  g8a = list(beta = 0.01, n = 1e6, p_min = 0.001, z_joint = 4, min_exp = 5,
             karyotypes = c(diploid = paste(rep(2L, 22), collapse = "."),
                            ii = "4.4.4.4.4.3.3.3.3.3.2.2.2.2.2.2.2.1.1.1.1.1",
                            iii = "1.2.3.4.5.6.7.8.2.2.2.2.2.2.2.2.2.2.2.2.2.2")),
  g8b = list(beta = 0.00049, horizons = c(11, 26, 70), n_block = 200L, top = 20L, z_max = 4, alive_share = 0.95, boot = 2000L, boot_share = 0.95, factor = 1.2),
  g4 = list(beta = 0.01, n = 1e6, p_min = 0.001, wavelength = 0.8, dt = 0.1)
)
# L2D-M1 S3: gate 6b (the cells of the core that gate 6 never saw), gate 8b at r1, the core summary. Gate 6's own cell (abm_karst, G-w0p8, lit2) is gate 6's, not 6b's.
KL2DG$g6b <- list(id = "6b", base_seed = 165201L, design = "T2-i2-d3", rules = c("wuni", "wlin3", "wlen"), core_condition = "MD-G0p8-chr-x1p3",
                  generators = c("abm_karst", "abm_alfak"), conditions = c("G-w0p8", "MD-G0p8-chr-x1p3"), rates = c("r1", "lit2"), excluded = "abm_karst:G-w0p8:lit2")
KL2DG$g8b_r1 <- list(id = "8b_r1", beta = 5e-5, work = "g8b_r1", seed_tag = "gate8b_r1", boot_key = "L2d|M1|gate8b_r1|boot")
KL2DG$core <- list(pilot_ids = c("1", "2", "3", "4", "5", "6", "7", "8a", "8b", "9"), core_ids = c("6b", "8b_r1"), summary_file = "l2d_m1c_gates_summary.tsv", pilot_summary_file = "l2d_m1_gates_summary.tsv")

# ---- 0. Helpers ---------------------------------------------------------------------------------------------------------------------------------
kn_l2d_g_fail <- function(msg) stop(structure(class = c("kn_l2d_gate_fail", "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))
kn_l2d_g_sha <- function(f) digest::digest(file = f, algo = "sha256")
# No absolute path in an output field (audit finding 11): a library or the simulators' library is written by its folder name only.
kn_l2d_g_libname <- function(p) basename(p)
# The rule a gate-8b verdict was made under (note 6, gate 8b): block 1 alone is the first test; one later block alone is "run once more with new seeds" (200 new replicates, judged on its
# own); several blocks pooled is a sensitivity step (400, 800, 1,600 replicates).
kn_l2d_g8b_rule <- function(blocks) {
  n <- KL2DG$g8b$n_block
  if (length(blocks) == 1L && blocks == 1L) sprintf("first test: block 1 alone (%d replicates per engine)", n)
  else if (length(blocks) == 1L) sprintf("rerun with new seeds: block %d alone (%d replicates per engine, seeds of replicates %d to %d)", blocks, n, (blocks - 1L) * n + 1L, blocks * n)
  else sprintf("sensitivity step: blocks %s pooled (%d replicates per engine)", paste(blocks, collapse = ","), length(blocks) * n)
}
kn_l2d_g_seed <- function(key) kn_run2_seed(key)
kn_l2d_g_study <- function() Sys.getenv("KN_STUDY")
kn_l2d_g_pkg_hash <- function(pkg) {
  d <- system.file("DESCRIPTION", package = pkg)
  if (!nzchar(d)) return(NA_character_)
  f <- c(d, system.file("R", paste0(pkg, ".rdb"), package = pkg), system.file("libs", paste0(pkg, .Platform$dynlib.ext), package = pkg)); f <- f[nzchar(f)]
  digest::digest(paste(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""), collapse = ";"), algo = "sha256", serialize = FALSE)
}

# Writes a verdict file: line 1 PASS or FAIL, then key=value lines. `items` is a named list of scalars (or short vectors, joined by ";").
kn_l2d_g_write <- function(path, gate, pass, items = list()) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  kv <- vapply(items, function(x) paste(format(x, digits = 15, trim = TRUE), collapse = ";"), "")
  base <- c(gate = as.character(gate), note_sha256 = KL2DG$note_sha256, gates_code_version = KL2DG$version, time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
  writeLines(c(if (isTRUE(pass)) "PASS" else "FAIL", paste0(names(base), "=", base), paste0(names(kv), "=", kv)), path)
  invisible(path)
}
kn_l2d_g_verdict_path <- function(gate, study = kn_l2d_g_study()) file.path(study, "log", sprintf("l2d_m1_gate%s.txt", gate))
# L2D-M1 S3: the decision note of the core (design/D2d_RATE_M1_core_decisions.md): its sha256 goes into the verdicts of 6b and 8b_r1 (NA when the file is not in the study folder)
kn_l2d_g_core_note_sha <- function(study = kn_l2d_g_study()) { f <- file.path(study, "design", "D2d_RATE_M1_core_decisions.md"); if (file.exists(f)) kn_l2d_g_sha(f) else NA_character_ }
# L2D-M1 S3: a verdict file read back: line 1 and the key=value lines
kn_l2d_g_read_verdict <- function(f) {
  x <- readLines(f, warn = FALSE); kv <- x[-1L][grepl("=", x[-1L], fixed = TRUE)]
  list(first = if (length(x)) x[1L] else NA_character_, kv = stats::setNames(sub("^[^=]*=", "", kv), sub("=.*$", "", kv)))
}
# A judge: writes the verdict and stops (exit 1) on a failure.
kn_l2d_g_finish <- function(gate, pass, items, why = "", study = kn_l2d_g_study(), verdict = kn_l2d_g_verdict_path(gate, study)) {
  kn_l2d_g_write(verdict, gate, pass, c(items, if (!pass) list(reason = why)))
  cat(sprintf("gate %s: %s%s (%s)\n", gate, if (pass) "PASS" else "FAIL", if (!pass) paste0(": ", why) else "", verdict))
  if (!pass) kn_l2d_g_fail(sprintf("gate %s failed: %s", gate, why))
  invisible(TRUE)
}

# ---- 1. Gate 9: the length table and the weights computed twice by different code -------------------------------------------------------------
# The weights by this file's own code (not the code of R/kn_l2d_m1_lengths.R): from the autosome lengths only.
kn_l2d_g9_weights <- function(L) {
  u <- (L - min(L)) / (max(L) - min(L))
  rho <- max(L) / min(L)
  norm <- function(v) v / mean(v)
  list(rho = rho, u = u,
       wuni = rep(1, length(L)), wlin3 = norm(1 + 2 * u), wlen = norm(L), wlin3rev = norm(1 - (2 / 3) * u), wlenrev = norm(1 + (1 / rho - 1) * u),
       wlinrho = norm(1 + (rho - 1) * u))
}
kn_l2d_g9_check <- function(study = kn_l2d_g_study(), betas = c(5e-5, 0.00049)) {
  lf <- file.path(study, "design", "tables", "l2d_m1_lengths.tsv"); wf <- file.path(study, "design", "tables", "l2d_m1_weights.tsv")
  cf <- file.path(study, "design", "tables", "l2d_m1_weights_checks.txt")
  lens <- utils::read.delim(lf, stringsAsFactors = FALSE); wt <- utils::read.delim(wf, stringsAsFactors = FALSE, colClasses = c(rule_id = "character"))
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  add(identical(as.integer(lens$chr), 1:22) && !anyNA(lens$length_bp) && all(lens$length_bp > 0), "the lengths table is not 22 autosomes with positive lengths")
  src <- unique(lens$source_sha256); src_name <- unique(lens$source_file)
  add(length(src) == 1L && length(src_name) == 1L, "the lengths table names more than one source file")
  src_file <- file.path(study, "design", "tables", "source", src_name[1L])
  src_ok <- file.exists(src_file) && identical(kn_l2d_g_sha(src_file), src[1L])
  add(src_ok, sprintf("the named source file %s is missing or its sha256 is not the table's %s", src_name[1L], src[1L]))
  chk <- if (file.exists(cf)) readLines(cf, warn = FALSE) else character(0)
  add(any(grepl(paste0("^lengths_sha256 ", kn_l2d_g_sha(lf), "$"), chk)) && any(grepl(paste0("^weights_sha256 ", kn_l2d_g_sha(wf), "$"), chk)),
      "the sha256 of the lengths or weights table is not the one in l2d_m1_weights_checks.txt")
  L <- as.numeric(lens$length_bp)
  g <- kn_l2d_g9_weights(L)
  maxdiff <- numeric(0)
  for (id in c("wuni", "wlin3", "wlen", "wlin3rev", "wlenrev")) {
    z <- wt[wt$rule_id == id, , drop = FALSE]
    add(nrow(z) == 22L && identical(as.integer(z$chr), 1:22), sprintf("rule %s: not 22 rows in the order of the chromosomes", id))
    add(isTRUE(all.equal(as.numeric(z$length_bp), L, tolerance = 0)), sprintf("rule %s: lengths differ from the lengths table", id))
    w <- as.numeric(z$w); a <- g[[id]]
    d <- max(abs(w - a)); maxdiff[id] <- d
    add(d < KL2DG$mean_tol, sprintf("rule %s: the table's weights differ from the second computation by %g", id, d))
    add(all(is.finite(w)) && all(w > 0), sprintf("rule %s: a weight is not finite and positive", id))
    add(abs(mean(w) - 1) < KL2DG$mean_tol, sprintf("rule %s: |mean(w) - 1| = %g", id, abs(mean(w) - 1)))
    add(all(betas * max(w) < 1), sprintf("rule %s: beta * w >= 1 for a rate in use", id))
  }
  add(identical(as.numeric(wt$w[wt$rule_id == "wuni"]), rep(1, 22)), "wuni is not exactly 1")
  add(max(abs(g$wlen - g$wlinrho)) < KL2DG$mean_tol, "wlen is not W-lin(rho) within 1e-14")
  add(abs(max(wt$w[wt$rule_id == "wlen"]) / min(wt$w[wt$rule_id == "wlen"]) - g$rho) < 1e-12 * g$rho, "the ratio of the longest to the shortest weight of wlen is not rho")
  list(pass = !length(fails), why = paste(fails, collapse = "; "),
       items = list(lengths_sha256 = kn_l2d_g_sha(lf), weights_sha256 = kn_l2d_g_sha(wf), source_file = src_name[1L], source_sha256 = src[1L], source_file_found = src_ok,
                    rho = g$rho, max_diff_by_rule = paste(sprintf("%s:%.3g", names(maxdiff), maxdiff), collapse = " ")))
}

# ---- 2. Gate 2: kernel law (P4) -----------------------------------------------------------------------------------------------------------------------
# A domain of six karyotypes on 22 chromosomes (diploid; +1 and -1 of chromosome 1; +1 of chromosome 21; one two-step state; one state with copy numbers 1 to 4).
kn_l2d_g2_domain <- function() {
  dip <- rep(2L, 22)
  a <- dip; a[1] <- 3L; b <- dip; b[1] <- 1L; c <- dip; c[21] <- 3L
  d <- dip; d[2] <- 3L; d[5] <- 1L                                 # one two-step state
  e <- rep(c(1L, 2L, 3L, 4L), length.out = 22)                      # copy numbers 1 to 4
  rbind(diploid = dip, g1 = a, l1 = b, g21 = c, two_step = d, cn1to4 = e)
}
# Brute force: for every ordered pair differing by one copy of one chromosome, the product over the 22 chromosomes of karst_pij at beta * w_c, as a plain loop.
kn_l2d_g2_check <- function(weights = list(), betas = KL2DG$rates_g2, tol = KL2DG$rel_tol_kernel) {
  ns <- asNamespace("karst")
  pij <- get("karst_pij_cpp", envir = ns)
  K <- kn_l2d_g2_domain(); storage.mode(K) <- "integer"
  n <- nrow(K)
  arb <- { set.seed(kn_l2d_g_seed("L2d|M1|gate2|arbitrary")); v <- stats::runif(22, 0.3, 2); v / mean(v) }
  ws <- c(weights, list(arbitrary = arb))
  worst <- 0; n_edges <- 0L; fails <- character(0)
  for (wn in names(ws)) for (beta in betas) {
    w <- ws[[wn]]
    br <- kn_l2d_beta_chr(beta, w)
    kern <- ns$sparse_division_kernel(K, structure(beta, kn_rate_w = w))
    # brute-force edges
    edge_p <- matrix(NA_real_, n, n); self_p <- numeric(n)
    for (i in seq_len(n)) {
      self_p[i] <- prod(vapply(seq_len(22), function(c) pij(K[i, c], K[i, c], br[c]), 0))
      for (j in seq_len(n)) {
        dif <- K[j, ] - K[i, ]
        if (sum(dif != 0L) == 1L && sum(abs(dif)) == 1L) {
          c0 <- which(dif != 0L)
          edge_p[i, j] <- prod(vapply(seq_len(22), function(c) if (c == c0) pij(K[i, c], K[j, c], br[c]) else pij(K[i, c], K[i, c], br[c]), 0))
        }
      }
    }
    bf <- which(!is.na(edge_p), arr.ind = TRUE)
    key <- function(a, b) paste(a, b)
    got <- stats::setNames(exp(kern$log_prob), key(kern$from, kern$to))
    want <- stats::setNames(edge_p[bf], key(bf[, 1], bf[, 2]))
    if (!setequal(names(got), names(want)) || length(got) != length(want)) { fails <- c(fails, sprintf("%s, beta %g: the edge sets differ", wn, beta)); next }
    rel <- abs(got[names(want)] - want) / want
    rel_self <- abs(exp(kern$log_self) - self_p) / self_p
    worst <- max(worst, rel, rel_self); n_edges <- n_edges + length(want)
    if (any(rel > tol) || any(rel_self > tol)) fails <- c(fails, sprintf("%s, beta %g: relative difference %.3g (edges) / %.3g (self) above %g", wn, beta, max(rel), max(rel_self), tol))
    # the rule must matter: a non-uniform rule gives another kernel than equal rates
    if (wn != "wuni") {
      eq <- ns$sparse_division_kernel(K, beta)
      if (identical(eq$log_prob, kern$log_prob)) fails <- c(fails, sprintf("%s, beta %g: the kernel equals the one with equal rates", wn, beta))
    }
  }
  list(pass = !length(fails), why = paste(fails, collapse = "; "), worst = worst, n_edges = n_edges)
}

# ---- 3. Gate 8a: one division against the closed form --------------------------------------------------------------------------------------------
# Pools the cells with an expected count below `min_exp` on each side, from the tail towards 0, never with d = 0. `d` ascending, `obs`/`exp` aligned.
kn_l2d_g8a_pool <- function(d, obs, ex, min_exp = KL2DG$g8a$min_exp) {
  groups <- list()
  side <- function(idx) {                              # idx: positions ordered from the tail inward
    acc_o <- 0; acc_e <- 0; out <- list()
    for (i in idx) {
      acc_o <- acc_o + obs[i]; acc_e <- acc_e + ex[i]
      if (acc_e >= min_exp) { out[[length(out) + 1L]] <- c(o = acc_o, e = acc_e); acc_o <- 0; acc_e <- 0 }
    }
    if (acc_o > 0 || acc_e > 0) {
      if (length(out)) out[[length(out)]] <- out[[length(out)]] + c(o = acc_o, e = acc_e) else out[[1L]] <- c(o = acc_o, e = acc_e)
    }
    out
  }
  pos <- which(d > 0); neg <- which(d < 0); zero <- which(d == 0)
  g <- c(side(rev(pos)), side(neg), list(c(o = obs[zero], e = ex[zero])))
  m <- do.call(rbind, g)
  m
}
# Chi-square of one chromosome's counts of the change d in daughter 1 against karst_pij_cpp(k, k + d, beta_c).
kn_l2d_g8a_case <- function(counts_row, k, beta_c, n, dmax, pij) {
  d <- -dmax:dmax
  p <- vapply(d, function(x) if (k + x < 0L) 0 else pij(k, k + x, beta_c), 0)
  ex <- n * p
  if (any(counts_row[ex == 0] > 0)) return(list(stat = Inf, df = NA_integer_, p = 0, groups = NA_integer_))
  m <- kn_l2d_g8a_pool(d, counts_row, ex)
  m <- m[m[, "e"] > 0, , drop = FALSE]
  stat <- sum((m[, "o"] - m[, "e"])^2 / m[, "e"]); df <- nrow(m) - 1L
  list(stat = stat, df = df, p = if (df > 0) stats::pchisq(stat, df, lower.tail = FALSE) else NA_real_, groups = nrow(m))
}
# All cases of one sampler setting on one karyotype: `fn(seed)` returns the export's list. Returns a data frame, one row per chromosome.
kn_l2d_g8a_setting <- function(fn, karyotype, rates, seed_key, label) {
  parent <- as.integer(strsplit(karyotype, ".", fixed = TRUE)[[1L]])
  pij <- get("karst_pij_cpp", envir = asNamespace("karst"))
  n <- KL2DG$g8a$n
  one <- function(seed) {
    o <- fn(seed)
    cases <- do.call(rbind, lapply(seq_along(parent), function(c) {
      r <- kn_l2d_g8a_case(o$counts[c, ], parent[c], rates[c], n, o$dmax, pij)
      data.frame(setting = label, karyotype = karyotype, chromosome = c, stat = r$stat, df = r$df, p = r$p, stringsAsFactors = FALSE)
    }))
    p_joint <- 1 - prod((1 - rates)^parent)
    z_joint <- (o$n_with_error - n * p_joint) / sqrt(n * p_joint * (1 - p_joint))
    list(cases = cases, joint = data.frame(setting = label, karyotype = karyotype, z_joint = z_joint, n_mirror = o$n_mirror, n_invalid = o$n_invalid, path = o$path, stringsAsFactors = FALSE))
  }
  r1 <- one(kn_l2d_g_seed(paste0(seed_key, "|1")))
  r1$cases$repeated <- FALSE; r1$cases$p_final <- r1$cases$p; r1$cases$stat_final <- r1$cases$stat
  low <- which((!is.na(r1$cases$p) & r1$cases$p < KL2DG$g8a$p_min) | r1$cases$stat == Inf)
  if (length(low)) {                                               # a case below 0.001 is run once more with a second seed and fails if it is below 0.001 again
    r2 <- one(kn_l2d_g_seed(paste0(seed_key, "|2")))
    r1$cases$repeated[low] <- TRUE; r1$cases$p_final[low] <- r2$cases$p[low]; r1$cases$stat_final[low] <- r2$cases$stat[low]
  }
  r1
}
# The judge of gate 8a: `fn_new(karyotype, rates, seed)` and `fn_old(karyotype, beta, seed)` call the test export (E5).
kn_l2d_g8a_run <- function(fn_new, fn_old, weights, karyotypes = KL2DG$g8a$karyotypes, beta = KL2DG$g8a$beta) {
  cases <- list(); joint <- list()
  for (kn in names(karyotypes)) {
    k <- karyotypes[[kn]]
    for (rn in c("wuni", "wlen")) {
      rates <- kn_l2d_beta_chr(beta, weights[[rn]])
      r <- kn_l2d_g8a_setting(function(s) fn_new(k, rates, s), k, rates, sprintf("L2d|M1|gate8a|%s|new-%s", kn, rn), paste0("new-", rn))
      cases[[length(cases) + 1L]] <- r$cases; joint[[length(joint) + 1L]] <- r$joint
    }
    rates <- rep(beta, 22)
    r <- kn_l2d_g8a_setting(function(s) fn_old(k, beta, s), k, rates, sprintf("L2d|M1|gate8a|%s|old", kn), "old")
    cases[[length(cases) + 1L]] <- r$cases; joint[[length(joint) + 1L]] <- r$joint
  }
  cases <- do.call(rbind, cases); joint <- do.call(rbind, joint)
  bad_case <- (!is.na(cases$p_final) & cases$p_final < KL2DG$g8a$p_min) | cases$stat_final == Inf
  want_path <- ifelse(startsWith(joint$setting, "new-"), "chr", "scalar")
  fails <- c(if (any(bad_case)) sprintf("%d case(s) below p = %g after the second seed (first: %s, karyotype %s, chromosome %d)", sum(bad_case), KL2DG$g8a$p_min,
                                         cases$setting[bad_case][1L], names(karyotypes)[match(cases$karyotype[bad_case][1L], karyotypes)], cases$chromosome[bad_case][1L]),
             if (any(joint$n_mirror != KL2DG$g8a$n)) "daughter 2 is not the mirror of daughter 1 in every division",
             if (any(joint$n_invalid != 0)) "a daughter was returned empty",
             if (any(abs(joint$z_joint) > KL2DG$g8a$z_joint)) sprintf("the number of divisions with an error is %.2f standard errors from its closed form (limit %g)", max(abs(joint$z_joint)), KL2DG$g8a$z_joint),
             if (!identical(joint$path, want_path)) "misseg_path is not chr for the new sampler and scalar for the old one")
  list(pass = !length(fails), why = paste(fails, collapse = "; "), cases = cases, joint = joint, n_cases = nrow(cases), n_repeated = sum(cases$repeated),
       min_p = min(cases$p_final, na.rm = TRUE), max_abs_z_joint = max(abs(joint$z_joint)))
}

# ---- 4. Gate 8b: whole forecasts against today's engine, weights 1 --------------------------------------------------------------------------------
# A replicate set: `reps` a list of replicates, each a list over the horizons ("11", "26", "70") of a named frequency vector (positive entries) or NULL; `x0` the start.
# For one horizon, the comparisons of two sets: the `top` karyotypes (largest mean frequency over both sets; ties by label) and the new mass (the summed frequency of
# the karyotypes absent at the start). Returns a named vector of z, with the number of comparisons with no spread.
kn_l2d_g8b_matrix <- function(reps, h, ks) {
  live <- Filter(function(r) !is.null(r[[h]]), reps)
  m <- matrix(0, nrow = length(live), ncol = length(ks), dimnames = list(NULL, ks))
  for (i in seq_along(live)) { v <- live[[i]][[h]]; hit <- intersect(names(v), ks); m[i, hit] <- v[hit] }
  m
}
kn_l2d_g8b_z <- function(ma, mb) {                    # columns compared one by one; z = difference of the means over its standard error
  na <- nrow(ma); nb <- nrow(mb)
  mean_a <- colMeans(ma); mean_b <- colMeans(mb)
  var_a <- if (na > 1L) apply(ma, 2L, stats::var) else rep(NA_real_, ncol(ma)); var_b <- if (nb > 1L) apply(mb, 2L, stats::var) else rep(NA_real_, ncol(mb))
  se <- sqrt(var_a / na + var_b / nb)
  z <- (mean_a - mean_b) / se
  eq <- mean_a == mean_b
  z[se == 0 & eq] <- 0; z[se == 0 & !eq] <- Inf        # no spread in either: z = 0 when the means are equal, above 4 when they differ
  z
}
kn_l2d_g8b_compare <- function(reps_a, reps_b, x0, horizons = KL2DG$g8b$horizons, top = KL2DG$g8b$top) {
  out <- list(); nospread <- 0L; ncmp <- integer(0)
  for (h in as.character(horizons)) {
    ks_all <- sort(unique(c(unlist(lapply(reps_a, function(r) names(r[[h]]))), unlist(lapply(reps_b, function(r) names(r[[h]]))))), method = "radix")
    ma <- kn_l2d_g8b_matrix(reps_a, h, ks_all); mb <- kn_l2d_g8b_matrix(reps_b, h, ks_all)
    if (!nrow(ma) || !nrow(mb)) { out[[h]] <- stats::setNames(Inf, "no live replicate"); next }
    pooled <- (colMeans(ma) + colMeans(mb)) / 2
    o <- order(-pooled, ks_all, method = "radix")
    sel <- ks_all[o][seq_len(min(top, length(ks_all)))]
    ncmp[h] <- length(sel)
    absent <- setdiff(ks_all, names(x0)[x0 > 0])
    A <- cbind(ma[, sel, drop = FALSE], new_mass = rowSums(ma[, absent, drop = FALSE])); B <- cbind(mb[, sel, drop = FALSE], new_mass = rowSums(mb[, absent, drop = FALSE]))
    z <- kn_l2d_g8b_z(A, B)
    out[[h]] <- z
    nospread <- nospread + sum(!is.finite(z) | is.na(z))
  }
  list(z = out, max_abs_z = max(abs(unlist(out)), na.rm = TRUE), n_comparisons = length(unlist(out)), n_no_spread = nospread, n_by_horizon = ncmp)
}
# The sensitivity: bootstrap pairs from the two pools (rate x 1 and rate x 1.2), the test applied to each; the share with a largest |z| above 4. The top karyotypes
# are those of the observed pools (they are fixed, not found again in each resample). `maps` is a list over maps of list(a = reps, b = reps, x0 = named numeric).
kn_l2d_g8b_sensitivity <- function(maps, n_boot = KL2DG$g8b$boot, horizons = KL2DG$g8b$horizons, top = KL2DG$g8b$top, key = "L2d|M1|gate8b|boot") {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE); old <- if (had) get(".Random.seed", envir = globalenv()) else NULL; kind <- RNGkind()
  on.exit({ do.call(RNGkind, as.list(kind)); if (had) assign(".Random.seed", old, envir = globalenv()) }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kn_l2d_g_seed(key))
  max_z <- rep(0, n_boot)
  for (mp in maps) for (h in as.character(horizons)) {
    ks_all <- sort(unique(c(unlist(lapply(mp$a, function(r) names(r[[h]]))), unlist(lapply(mp$b, function(r) names(r[[h]]))))), method = "radix")
    ma <- kn_l2d_g8b_matrix(mp$a, h, ks_all); mb <- kn_l2d_g8b_matrix(mp$b, h, ks_all)
    pooled <- (colMeans(ma) + colMeans(mb)) / 2
    sel <- ks_all[order(-pooled, ks_all, method = "radix")][seq_len(min(top, length(ks_all)))]
    new <- setdiff(ks_all, names(mp$x0)[mp$x0 > 0])
    A <- cbind(ma[, sel, drop = FALSE], new_mass = rowSums(ma[, new, drop = FALSE])); B <- cbind(mb[, sel, drop = FALSE], new_mass = rowSums(mb[, new, drop = FALSE]))
    na <- nrow(A); nb <- nrow(B)
    ia <- matrix(sample.int(na, na * n_boot, replace = TRUE), na); ib <- matrix(sample.int(nb, nb * n_boot, replace = TRUE), nb)
    for (j in seq_len(ncol(A))) {
      xa <- matrix(A[, j][ia], na); xb <- matrix(B[, j][ib], nb)
      ma_j <- colMeans(xa); mb_j <- colMeans(xb)
      va <- (colSums(xa^2) - na * ma_j^2) / (na - 1); vb <- (colSums(xb^2) - nb * mb_j^2) / (nb - 1)
      se <- sqrt(pmax(va, 0) / na + pmax(vb, 0) / nb)
      z <- abs(ma_j - mb_j) / se; z[se == 0] <- ifelse(ma_j[se == 0] == mb_j[se == 0], 0, Inf)
      max_z <- pmax(max_z, z, na.rm = TRUE)
    }
  }
  mean(max_z > KL2DG$g8b$z_max)
}

# ---- 5. Judges of the two-session gates (1, 3, 7) -----------------------------------------------------------------------------------------------------
# What a fit holds, apart from the attribute on data$beta (and the seconds of the run).
kn_l2d_g_fit_parts <- function(fit) {
  d <- fit$diagnostics
  list(summary = fit$summary, dropped = fit$dropped, settings = fit$settings, posterior = fit$posterior, trend = fit$trend,
       diagnostics = d[intersect(c("convergence", "message", "objective", "posterior_objective", "n_states", "n_major", "n_edges", "dropped_karyotypes", "dropped_cells",
                                    "birth_rate", "fitted_birth_rate", "initial_state", "history", "balance_level", "min_cn", "max_cn"), names(d))],
       data = fit$data[setdiff(names(fit$data), "beta")], beta = as.numeric(fit$data$beta))
}
kn_l2d_g1_judge <- function(base, patched) {
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  add(identical(base$domain, patched$domain), "the two fits have different domains")
  for (nm in c("from", "to", "log_prob", "log_self")) {
    add(identical(base$kernel[[nm]], patched$kernel_a[[nm]]), sprintf("kernel (a) without the attribute: %s differs from the unpatched library", nm))
    add(identical(base$kernel[[nm]], patched$kernel_b[[nm]]), sprintf("kernel (b) with 22 ones: %s differs from the unpatched library", nm))
  }
  add(identical(base$self, patched$self_a), "self probabilities (a) differ"); add(identical(base$self, patched$self_b), "self probabilities (b) differ")
  add(identical(base$parts, patched$parts), "the fit with 22 ones differs from the fit of the unpatched library (summary, trend, posterior, settings, diagnostics or data)")
  add(identical(base$predict, patched$predict), "predict output differs")
  add(identical(base$map, patched$map), "the as_alfak export differs")
  add(!is.null(patched$beta_attr) && identical(unname(patched$beta_attr), rep(1, 22)), "the patched fit does not carry the 22 ones on data$beta")
  list(pass = !length(fails), why = paste(fails, collapse = "; "))
}
kn_l2d_g7_judge <- function(engine, image) {
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  add(identical(names(engine$maps), names(image$maps)), "the two sessions ran different maps")
  for (m in names(engine$maps)) {
    a <- engine$maps[[m]]; b <- image$maps[[m]]
    add(identical(a$replicates, b$replicates), sprintf("map %s: a replicate's frequency vectors differ", m))
    add(identical(a$q, b$q), sprintf("map %s: q differs", m))
    add(identical(a$status, b$status), sprintf("map %s: the outcome texts differ", m))
    add(identical(a$misseg_path, "scalar"), sprintf("map %s: misseg_path of the engine library's wrapper is %s, not scalar", m, paste(a$misseg_path, collapse = ",")))
  }
  list(pass = !length(fails), why = paste(fails, collapse = "; "))
}

# ---- 6. The gate data set and the three gate maps ----------------------------------------------------------------------------------------------------
# `tab`: a task table read through kn_split_guard_start (the stage-2 baseline fit table: columns row_id, kind, method, arm, variant, rate_id, generator, design_id, condition_id,
# base_seed, dataset_id). The three gate maps are the stored KARST maps (arm both, variant default) of design T2-i2-d3 on base seeds 165201, 165202, 165203; if one is
# missing or has no map, the next base seed is taken and the skipped ones are listed. Reads follow kn_run2_assert_guard().
kn_l2d_g_pick_maps <- function(tab, ds_root, fits_root, n = KL2DG$n_maps) {
  kn_run2_assert_guard()
  cand <- tab[tab$kind == "fit" & tab$method == "karst" & tab$variant == "default" & tab$arm == "both" & tab$design_id == KL2DG$gate_dataset_design &
                tab$rate_id == KL2DG$gate_rate & tab$generator == "abm_karst" & tab$condition_id == KL2DG$gate_condition & tab$base_seed %in% KL2DG$gate_seeds, , drop = FALSE]
  cand <- cand[order(cand$base_seed), , drop = FALSE]
  items <- list(); skipped <- character(0)
  for (i in seq_len(nrow(cand))) {
    if (length(items) >= n) break
    r <- cand[i, , drop = FALSE]
    f <- kn_run2_out_file(fits_root, list(kind = "fit", method = r$method, rate_id = r$rate_id, row_id = r$row_id))
    if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) { skipped <- c(skipped, sprintf("base seed %d: no completed fit record", r$base_seed)); next }
    kn_run2_assert_guard(); fit <- readRDS(f)
    if (!identical(fit$status, "ok") || is.null(fit$map)) { skipped <- c(skipped, sprintf("base seed %d: the fit has no map", r$base_seed)); next }
    dsf <- file.path(ds_root, r$generator, paste0(r$dataset_id, ".rds"))
    if (!file.exists(dsf)) { skipped <- c(skipped, sprintf("base seed %d: no data set file", r$base_seed)); next }
    kn_run2_assert_guard(); ds <- readRDS(dsf)
    train <- list(dataset_id = ds$dataset_id, counts = ds$counts, days = ds$days, days_rel = ds$days_rel, depth = ds$depth, cutoff_day = ds$cutoff_day, t0 = ds$t0)
    parent <- { x <- train$counts[, ncol(train$counts)]; x[x > 0] }
    items[[length(items) + 1L]] <- list(base_seed = r$base_seed, dataset_id = r$dataset_id, rate_id = r$rate_id, generator = r$generator, row_id = r$row_id,
                                        map = fit$map, parent = parent, train = train, fit_sha256 = kn_run2_sha256(f), dataset_sha256 = kn_run2_sha256(dsf))
  }
  if (length(items) < n) kn_l2d_g_fail(sprintf("only %d gate maps could be found (%d wanted); skipped: %s", length(items), n, paste(skipped, collapse = "; ")))
  list(items = items, skipped = skipped)
}

# ---- 7. Gate 1 and gate 3: fits and exports ---------------------------------------------------------------------------------------------------------------
kn_l2d_g_fit <- function(item, rule_w = NULL) {                    # one fit as the plug-in makes it (R/kn_l2d_rate_plugins_Ver2.R); rule_w NULL: scalar beta
  ct <- kn_e2_counts_times(item$train); counts <- ct$counts; times <- ct$times
  beta <- kt_beta(item$rate_id)
  key0 <- sprintf("fit|%s|karst|default", item$dataset_id)
  given <- if (is.null(rule_w)) beta else structure(beta, kn_rate_w = rule_w)
  set.seed(kn_run2_seed(key0))
  fit <- do.call(karst::fit_sparse_joint, list(counts, dt = diff(times), beta = given))
  list(fit = fit, times = times, sub = kn_e2_subseed(key0, "as_alfak"), beta = beta)
}
kn_l2d_g_export <- function(fit, times, sub) {                      # predict on the domain and the as_alfak export (seed given), as the plug-in
  pr <- stats::predict(fit, as.character(fit$summary$karyotype))
  out <- tryCatch(do.call(karst::as_alfak, list(fit, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE, first_time = times[1L], xval = FALSE, seed = sub)),
                  error = function(e) e)
  list(predict = pr, map = if (inherits(out, "error")) paste("error:", conditionMessage(out)) else out$landscape)
}
kn_l2d_g1_compute <- function(item, side) {
  stopifnot(side %in% c("base", "patched"))
  ns <- asNamespace("karst"); ones <- rep(1, 22)
  f <- kn_l2d_g_fit(item, if (side == "patched") ones else NULL)
  dom <- ns$parse_karyotypes(as.character(f$fit$summary$karyotype))
  pick <- function(k) k[c("from", "to", "log_prob", "log_self")]
  res <- list(side = side, domain = dom, parts = kn_l2d_g_fit_parts(f$fit), beta_attr = attr(f$fit$data$beta, "kn_rate_w", exact = TRUE),
              library_hash = kn_l2d_g_pkg_hash("karst"), library_path = kn_l2d_g_libname(dirname(system.file(package = "karst"))))
  ex <- kn_l2d_g_export(f$fit, f$times, f$sub); res$predict <- ex$predict; res$map <- ex$map
  if (side == "base") { res$kernel <- pick(ns$sparse_division_kernel(dom, f$beta)); res$self <- ns$sparse_joint_self_probability(dom, f$beta) }
  else {
    res$kernel_a <- pick(ns$sparse_division_kernel(dom, f$beta)); res$self_a <- ns$sparse_joint_self_probability(dom, f$beta)                              # (a) without the attribute
    res$kernel_b <- pick(ns$sparse_division_kernel(dom, structure(f$beta, kn_rate_w = ones))); res$self_b <- ns$sparse_joint_self_probability(dom, structure(f$beta, kn_rate_w = ones))  # (b) 22 ones
  }
  res
}
kn_l2d_g3_fit <- function(item) {
  w <- kn_l2d_rate_weights("wlen")
  f <- kn_l2d_g_fit(item, w)
  kn_l2d_rate_guard(f$fit, "wlen")
  ex <- kn_l2d_g_export(f$fit, f$times, f$sub)
  list(fit = f$fit, times = f$times, sub = f$sub, predict = ex$predict, map = ex$map, library_hash = kn_l2d_g_pkg_hash("karst"), dataset_id = item$dataset_id)
}
kn_l2d_g3_reload <- function(saved) {
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  guard <- tryCatch(kn_l2d_rate_guard(saved$fit, "wlen"), error = function(e) e)
  add(!inherits(guard, "error"), "the guard stops a fit under its own rule in a fresh session of the rate library")
  ex <- kn_l2d_g_export(saved$fit, saved$times, saved$sub)
  add(identical(ex$predict, saved$predict), "predict differs after the fit was saved and read in a fresh session")
  add(identical(ex$map, saved$map), "the as_alfak export differs after the fit was saved and read in a fresh session")
  other <- tryCatch(kn_l2d_rate_guard(saved$fit, "wuni"), error = function(e) e)
  add(inherits(other, "kn_l2d_rate_mismatch"), "the guard does not stop (class kn_l2d_rate_mismatch) with another rule active")
  rec <- tryCatch(kn_l2d_rate_guard(saved$fit, "wlen", recorded = "wuni"), error = function(e) e)
  add(inherits(rec, "kn_l2d_rate_mismatch"), "the guard does not stop with another rule written in the record")
  list(pass = !length(fails), why = paste(fails, collapse = "; "), library_hash = kn_l2d_g_pkg_hash("karst"))
}
kn_l2d_g3_unpatched <- function(saved) {
  r <- tryCatch(kn_l2d_rate_guard(saved$fit, "wlen"), error = function(e) e)
  list(pass = inherits(r, "kn_l2d_rate_mismatch"), why = "the guard does not stop (class kn_l2d_rate_mismatch) in a session with the unpatched library",
       library_hash = kn_l2d_g_pkg_hash("karst"), marker_present = exists(KL2DR$marker, envir = asNamespace("karst"), inherits = FALSE))
}

# ---- 8. Gate 7 and gate 8b: the engine ---------------------------------------------------------------------------------------------------------------------
kn_l2d_g_map_df <- function(item) { m <- item$map; m[, intersect(c("k", "mean", "in_domain"), names(m)), drop = FALSE] }
# Gate 7: `which` = "engine" (the wrapper without a rule, engine library) or "image" (kn_e2_engine, the image's alfakR); the standard five replicate seeds.
kn_l2d_g7_compute <- function(items, which) {
  stopifnot(which %in% c("engine", "image"))
  maps <- lapply(stats::setNames(items, vapply(items, function(i) i$dataset_id, "")), function(it) {
    keys <- kn_run2_fc_seed_keys(it$dataset_id); seeds <- kn_run2_seed(keys); mp <- kn_l2d_g_map_df(it)
    r <- if (which == "engine") kn_l2d_m1_engine(mp, it$parent, KL2DG$g8b$beta, KR2$horizons, seeds, keys, rule_id = NULL)
         else kn_e2_engine(mp, it$parent, KL2DG$g8b$beta, KR2$horizons, seeds, keys)
    list(replicates = r$replicates, q = r$q, status = r$status, misseg_path = if (which == "engine") r$engine$misseg_path else "image")
  })
  list(which = which, maps = maps, build_hash = kn_l2d_g_pkg_hash("alfakR"), library_path = kn_l2d_g_libname(dirname(system.file(package = "alfakR"))))
}
# Gate 8b, one task: 200 replicates of one map and one engine; engine "old" (scalar path), "new" (the new path under wuni), "old12" (the scalar path at 1.2 x the rate).
kn_l2d_g8b_seed_key <- function(dataset_id, engine, i) sprintf("L2d|M1|gate8b|%s|%s|%d", dataset_id, engine, i)
kn_l2d_g8b_compute <- function(item, engine, block) {
  stopifnot(engine %in% c("old", "new", "old12"), block >= 1L)
  idx <- (block - 1L) * KL2DG$g8b$n_block + seq_len(KL2DG$g8b$n_block)
  keys <- kn_l2d_g8b_seed_key(item$dataset_id, engine, idx); seeds <- kn_run2_seed(keys)
  beta <- KL2DG$g8b$beta * if (engine == "old12") KL2DG$g8b$factor else 1
  r <- kn_l2d_m1_engine(kn_l2d_g_map_df(item), item$parent, beta, KL2DG$g8b$horizons, seeds, keys, rule_id = if (engine == "new") "wuni" else NULL)
  list(dataset_id = item$dataset_id, engine = engine, block = block, beta = beta, reps = r$replicates, x0 = r$x0, misseg_path = r$engine$misseg_path,
       build_hash = kn_l2d_g_pkg_hash("alfakR"), library_path = kn_l2d_g_libname(dirname(system.file(package = "alfakR"))))
}
# L2D-M1 S3: gate 8b at r1 (5e-5), one task as kn_l2d_g8b_compute() but at KL2DG$g8b_r1$beta (old12 at 1.2 x that) and under its own seed keys (the pilot's replicates are not reused).
kn_l2d_g8b_r1_seed_key <- function(dataset_id, engine, i) sprintf("L2d|M1|%s|%s|%s|%d", KL2DG$g8b_r1$seed_tag, dataset_id, engine, i)
kn_l2d_g8b_r1_compute <- function(item, engine, block) {
  stopifnot(engine %in% c("old", "new", "old12"), block >= 1L)
  idx <- (block - 1L) * KL2DG$g8b$n_block + seq_len(KL2DG$g8b$n_block)
  keys <- kn_l2d_g8b_r1_seed_key(item$dataset_id, engine, idx); seeds <- kn_run2_seed(keys)
  beta <- KL2DG$g8b_r1$beta * if (engine == "old12") KL2DG$g8b$factor else 1
  r <- kn_l2d_m1_engine(kn_l2d_g_map_df(item), item$parent, beta, KL2DG$g8b$horizons, seeds, keys, rule_id = if (engine == "new") "wuni" else NULL)
  list(dataset_id = item$dataset_id, engine = engine, block = block, beta = beta, reps = r$replicates, x0 = r$x0, misseg_path = r$engine$misseg_path,
       build_hash = kn_l2d_g_pkg_hash("alfakR"), library_path = kn_l2d_g_libname(dirname(system.file(package = "alfakR"))))
}
# L2D-M1 S3: every block the r1 judge reads was made at r1 (so a pilot block at 0.00049 can never be judged as r1); `blocks` as for kn_l2d_g8b_judge. Returns "" or the reasons.
kn_l2d_g8b_r1_beta_check <- function(blocks) {
  want <- c(old = KL2DG$g8b_r1$beta, new = KL2DG$g8b_r1$beta, old12 = KL2DG$g8b_r1$beta * KL2DG$g8b$factor)
  bad <- character(0)
  for (i in seq_along(blocks)) for (e in names(want)) for (b in blocks[[i]][[e]]) {
    if (!is.numeric(b$beta) || length(b$beta) != 1L || !isTRUE(abs(b$beta - want[[e]]) <= 1e-12 * want[[e]])) bad <- c(bad, sprintf("map %d, engine %s: a block was made at beta %s, not %g", i, e, paste(format(b$beta), collapse = ","), want[[e]]))
  }
  paste(bad, collapse = "; ")
}
# The judge of 8b: `blocks` a list over maps of list(old = list of block results, new = ..., old12 = ...).
kn_l2d_g8b_judge <- function(blocks, boot_key = "L2d|M1|gate8b|boot") {   # L2D-M1 S3: boot_key (the default is Ver3's key; 8b_r1 passes its own)
  g <- KL2DG$g8b; fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  maps <- lapply(blocks, function(m) {
    cat_reps <- function(l) do.call(c, lapply(l, function(b) b$reps))
    list(old = cat_reps(m$old), new = cat_reps(m$new), old12 = cat_reps(m$old12), x0 = m$old[[1L]]$x0)
  })
  zmax <- numeric(0); n_cmp <- 0L; n_nospread <- 0L; alive_min <- Inf; evaluable <- TRUE
  for (i in seq_along(maps)) {
    m <- maps[[i]]; nm <- as.character(i)
    bl <- blocks[[i]]
    add(all(vapply(bl$old, function(b) identical(b$misseg_path, "scalar"), NA)) && all(vapply(bl$old12, function(b) identical(b$misseg_path, "scalar"), NA)), "the old engine did not run the scalar sampler")
    add(all(vapply(bl$new, function(b) identical(b$misseg_path, "chr"), NA)), "the new engine did not run the per-chromosome sampler (a routing of weights 1 to the old code is not a pass)")
    for (e in c("old", "new", "old12")) for (h in as.character(g$horizons)) {
      alive <- sum(vapply(m[[e]], function(r) !is.null(r[[h]]), NA)); alive_min <- min(alive_min, alive / length(m[[e]]))
      if (alive < g$alive_share * length(m[[e]])) evaluable <- FALSE
    }
    cmp <- kn_l2d_g8b_compare(m$old, m$new, m$x0)
    zmax[nm] <- cmp$max_abs_z; n_cmp <- n_cmp + cmp$n_comparisons; n_nospread <- n_nospread + cmp$n_no_spread
  }
  if (!evaluable) return(list(pass = FALSE, evaluable = FALSE, why = sprintf("not evaluable: an engine has fewer than %.0f%% of its replicates alive at a horizon (smallest share %.3f)", 100 * g$alive_share, alive_min),
                              max_abs_z = max(zmax), n_comparisons = n_cmp))
  add(max(zmax) <= g$z_max, sprintf("the largest |z| between today's engine and the new path under wuni is %.2f (limit %g): run once more with new seeds (next block)", max(zmax), g$z_max))
  share <- kn_l2d_g8b_sensitivity(lapply(maps, function(m) list(a = m$old, b = m$old12, x0 = m$x0)), key = boot_key)   # L2D-M1 S3: key = boot_key
  add(share >= g$boot_share, sprintf("the sensitivity share is %.3f (needs %g): the gate does not see a factor %g on these maps; run with more blocks (400, 800, 1600 replicates); below %g at 1,600: stop for Tao",
                                      share, g$boot_share, g$factor, g$boot_share))
  list(pass = !length(fails[nzchar(fails)]), evaluable = TRUE, why = paste(fails[nzchar(fails)], collapse = "; "), max_abs_z = max(zmax), z_by_map = zmax, n_comparisons = n_cmp,
       n_no_spread = n_nospread, sensitivity_share = share, n_replicates = length(maps[[1L]]$old), alive_min_share = alive_min)
}

# ---- 9. Gate 4: generator law -----------------------------------------------------------------------------------------------------------------------------
# `sim_run(generator, rates, seed)` returns the population after one step (named cell counts); `f0` the diploid fitness of the landscape. Returns the per-chromosome table.
kn_l2d_g4_case <- function(generator, rates, f0, sim_run, seed) {
  g <- KL2DG$g4; n <- g$n
  pij <- get("karst_pij_cpp", envir = asNamespace("karst"))
  pop <- sim_run(generator, rates, seed)
  dip <- rep(2L, 22); lab <- function(c, d) { v <- dip; v[c] <- v[c] + d; paste(v, collapse = ".") }
  stay <- vapply(seq_len(22), function(c) pij(2L, 2L, rates[c]), 0)
  pg <- vapply(seq_len(22), function(c) prod(stay[-c]) * pij(2L, 3L, rates[c]), 0)
  mean_cnt <- n * f0 * g$dt * 2 * pg
  gain <- vapply(seq_len(22), function(c) { v <- pop[lab(c, 1L)]; if (is.na(v)) 0 else as.numeric(v) }, 0)
  loss <- vapply(seq_len(22), function(c) { v <- pop[lab(c, -1L)]; if (is.na(v)) 0 else as.numeric(v) }, 0)
  var <- if (generator == "abm_karst") mean_cnt * (1 - 2 * f0 * g$dt * pg) else mean_cnt        # binomial (ABM-Karst) or Poisson (ABM-alfak) divisions
  z <- (gain - mean_cnt) / sqrt(var)
  stat <- sum(z^2)
  list(table = data.frame(generator = generator, chromosome = 1:22, rate = rates, expected = mean_cnt, gain = gain, loss = loss, z = z, stringsAsFactors = FALSE),
       stat = stat, p = stats::pchisq(stat, 22, lower.tail = FALSE), mirror = all(gain == loss), max_abs_z = max(abs(z)))
}
kn_l2d_g4_judge <- function(cases) {
  fails <- character(0)
  for (nm in names(cases)) {
    cs <- cases[[nm]]
    if (cs$p < KL2DG$g4$p_min) fails <- c(fails, sprintf("%s: chi-square %.1f on 22 degrees of freedom, p = %.2g", nm, cs$stat, cs$p))
    if (!cs$mirror) fails <- c(fails, sprintf("%s: the cells with one copy more and one copy less of a chromosome are not equal in number (the daughters are not mirror images)", nm))
    if (cs$max_abs_z > 5) fails <- c(fails, sprintf("%s: a chromosome is %.1f standard errors from its closed form", nm, cs$max_abs_z))
  }
  list(pass = !length(fails), why = paste(fails, collapse = "; "))
}

# ---- 10. Gates 5 and 6: the population task and the truth objects ------------------------------------------------------------------------------------------
# Gate 5: `new` and `stored` are population objects; the md5 of every record day and the timeline must be equal.
kn_l2d_g5_compare <- function(new, stored) {
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  add(identical(new$digests$day, stored$digests$day), "the record days differ")
  add(identical(new$digests$md5, stored$digests$md5), sprintf("the md5 of a record day differs (%d of %d)", sum(new$digests$md5 != stored$digests$md5, na.rm = TRUE), nrow(stored$digests)))
  add(identical(new$timeline, stored$timeline), "the timeline differs")
  add(identical(new$record_days, stored$record_days), "the record days of the population differ")
  list(pass = !length(fails), why = paste(fails, collapse = "; "))
}
# L2D-M1 fix3: the truth object inside the record the truth task saves (R/kn_l2d_m1_truth_task_Ver2.R: list(dataset_id, row_id, status, message, truth, ...)). Returns list(truth) or list(why).
kn_l2d_g6_truth_of <- function(rec) {
  if (!is.list(rec) || is.null(rec$truth)) return(list(why = sprintf("the truth file holds no truth object (status %s)", if (is.list(rec) && length(rec$status) == 1L) as.character(rec$status) else "unknown")))
  if (!identical(as.character(rec$status), "ok")) return(list(why = sprintf("the truth record's status is %s, not ok", paste(as.character(rec$status), collapse = ","))))
  tr <- rec$truth
  if (!is.list(tr) || !is.character(tr$generator) || length(tr$generator) != 1L || is.na(tr$generator) || !is.data.frame(tr$nodes)) return(list(why = "the truth object has no single generator or no node table"))
  list(truth = tr)
}
# L2D-M1 S3: the factor b of the true net rate log(1 + dt f b)/dt: 1 for ABM-Karst, 1 - beta_own for ABM-alfak (O-6, log/L2D_M1.S5.md: confirmed, g = 2 P_kk - 1 - mean(beta_c) = b when P_kk = 1).
kn_l2d_g6_b_form <- function(gen, beta_own) if (identical(gen, "abm_alfak")) 1 - beta_own else 1
# Gate 6: by other code than the truth task (the simulators' own fitness function), for one truth object `truth` and its population `pop`.
kn_l2d_g6_check <- function(truth, pop, rule_id, dt = KT$dt, tol = 1e-12) {
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  gen <- truth$generator; style <- rv_grf_style(gen)
  nd <- truth$nodes
  f <- as.numeric(rv_fitness(pop$landscape, as.character(nd$karyotype), style))
  b <- kn_l2d_g6_b_form(gen, truth$beta_own)   # L2D-M1 S3: the form in one place (it was `if (gen == "abm_alfak") 1 - truth$beta_own else 1` here); the same value
  want <- ifelse(is.finite(f) & f > 0, log(1 + dt * f * b) / dt, NA_real_)
  both <- is.finite(want) & is.finite(nd$rate)
  add(identical(is.finite(want), is.finite(nd$rate)), "the nodes whose rate is finite are not those with a positive fitness")
  add(all(abs(nd$rate[both] - want[both]) <= tol), sprintf("the field rate differs from log(1 + dt f b) / dt by %g", max(abs(nd$rate[both] - want[both]))))
  fin <- is.finite(nd$fitness) & is.finite(f)
  add(all(abs(nd$fitness[fin] - f[fin]) <= tol), "the field fitness differs from the simulators' fitness function")
  beta <- kt_beta(truth$rate_id)
  add(isTRUE(abs(truth$beta_own - beta) <= 1e-12 * beta) && isTRUE(abs(truth$beta_own - mean(truth$beta_own_chr)) <= 1e-14 * beta), "beta_own is not the mean rate")
  add(identical(as.numeric(truth$beta_own_chr), kn_l2d_beta_chr(beta, kn_l2d_rate_weights(rule_id))), "beta_own_chr is not beta * w of the rule")
  add(identical(as.character(truth$rate_rule_own), rule_id), "rate_rule_own is not the rule id")
  list(pass = !length(fails), why = paste(fails, collapse = "; "), n_nodes = nrow(nd), max_abs_rate_diff = if (any(both)) max(abs(nd$rate[both] - want[both])) else NA_real_)
}

# ---- 10b. Gate 6b (L2D-M1 S3): gate 6 for the cells of the core that gate 6 never saw -----------------------------------------------------------------------
# The cells are generator:condition:rate; the default is every cell of the core except gate 6's own (abm_karst:G-w0p8:lit2), seven cells, three true rules each (21 truth objects).
# `spec` is NULL or "all" (the default) or a comma list of cells. A cell outside the core's cells is refused.
kn_l2d_g6b_cells <- function(spec = NULL, g = KL2DG$g6b) {
  grid <- expand.grid(generator = g$generators, condition_id = g$conditions, rate_id = g$rates, stringsAsFactors = FALSE)
  grid$cell <- paste(grid$generator, grid$condition_id, grid$rate_id, sep = ":")
  grid <- grid[!grid$cell %in% g$excluded, , drop = FALSE]
  if (is.null(spec) || !nzchar(spec) || identical(spec, "all")) return(grid[order(match(grid$generator, g$generators), match(grid$condition_id, g$conditions), match(grid$rate_id, g$rates)), , drop = FALSE])
  want <- trimws(strsplit(spec, ",", fixed = TRUE)[[1L]])
  if (anyDuplicated(want) || !all(want %in% grid$cell)) kn_l2d_g_fail(sprintf("gate 6b: --cells holds a cell that is not a cell of the core or is repeated: %s (cells: %s)", paste(setdiff(want, grid$cell), collapse = ", "), paste(grid$cell, collapse = ", ")))
  grid[match(want, grid$cell), , drop = FALSE]
}
# What the selection covers: ABM-alfak, rate r1 and the event condition each need at least one cell.
kn_l2d_g6b_coverage <- function(cells, g = KL2DG$g6b) list(abm_alfak = any(cells$generator == "abm_alfak"), r1 = any(cells$rate_id == "r1"), event = any(cells$condition_id == g$core_condition))
# The data-set rows of the cells: base seed 165201, design T2-i2-d3, one row per true rule. Returns list(sel, fails); a cell without exactly the three rules is a failure, not a skip.
kn_l2d_g6b_select <- function(tab, cells, g = KL2DG$g6b) {
  need <- c("base_seed", "design_id", "generator", "condition_id", "rate_id", "rule_id", "dataset_id", "population_id")
  if (!all(need %in% names(tab))) kn_l2d_g_fail(sprintf("gate 6b: the data-set table lacks column(s) %s", paste(setdiff(need, names(tab)), collapse = ", ")))
  out <- list(); fails <- character(0)
  for (i in seq_len(nrow(cells))) {
    s <- tab[tab$base_seed == g$base_seed & tab$design_id == g$design & tab$generator == cells$generator[i] & tab$condition_id == cells$condition_id[i] & tab$rate_id == cells$rate_id[i], , drop = FALSE]
    if (nrow(s) != length(g$rules) || !setequal(s$rule_id, g$rules)) { fails <- c(fails, sprintf("cell %s: %d data-set row(s) at base seed %d, %s, not one per true rule (%s)", cells$cell[i], nrow(s), g$base_seed, g$design, paste(g$rules, collapse = ", "))); next }
    s <- s[match(g$rules, s$rule_id), , drop = FALSE]; s$cell <- cells$cell[i]; out[[cells$cell[i]]] <- s
  }
  list(sel = if (length(out)) do.call(rbind, out) else tab[0L, , drop = FALSE], fails = fails)
}
# Gate 6b for one truth object: gate 6's check, plus that the object and its population are those of the cell (generator, rate id, condition).
kn_l2d_g6b_check <- function(truth, pop, rule_id, cell_row) {
  r <- kn_l2d_g6_check(truth, pop, rule_id)
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  add(identical(as.character(truth$generator), cell_row$generator), sprintf("the truth object's generator is %s, not the cell's %s", paste(truth$generator, collapse = ","), cell_row$generator))
  add(identical(as.character(truth$rate_id), cell_row$rate_id), sprintf("the truth object's rate id is %s, not the cell's %s", paste(truth$rate_id, collapse = ","), cell_row$rate_id))
  pr <- pop$row
  for (nm in c("condition_id", "generator", "rate_id")) {
    want <- cell_row[[nm]]; got <- if (is.null(pr)) NULL else as.character(pr[[nm]])
    add(length(got) == 1L && !is.na(got) && identical(got, want), sprintf("the population row's %s is %s, not the cell's %s", nm, if (length(got)) paste(got, collapse = ",") else "missing", want))
  }
  list(pass = r$pass && !length(fails), why = paste(c(if (!r$pass) r$why, fails), collapse = "; "), n_nodes = r$n_nodes)
}

# ---- 10c. The core's summary (L2D-M1 S3) ------------------------------------------------------------------------------------------------------------------
# The pilot's ten verdict files are READ from `pilot_dir` (never written; their sha256 are listed; with `pilot_summary` (the pilot's own summary file: gate, verdict, sha256) each file must still have the
# sha256 recorded there), and the core's two (6b, 8b_r1) from `core_dir`. Every one must say PASS on line 1; the pilot's carry the note's sha256; 6b covers ABM-alfak, r1 and the event condition; 8b_r1 ran at r1.
# Writes <core_dir>/l2d_m1c_gates_summary.tsv (never l2d_m1_gates_summary.tsv) and stops (exit 1) unless all twelve pass.
kn_l2d_g_core_summary <- function(study = kn_l2d_g_study(), pilot_dir = file.path(study, "log"), core_dir = file.path(study, "log"), pilot_summary = NULL, out = file.path(core_dir, KL2DG$core$summary_file)) {
  if (identical(basename(out), KL2DG$core$pilot_summary_file)) kn_l2d_g_fail("the core summary must not be written to the pilot's summary file")
  fails <- character(0); add <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
  expect <- NULL
  if (!is.null(pilot_summary)) {
    ps <- utils::read.delim(pilot_summary, stringsAsFactors = FALSE, colClasses = "character")
    add(all(c("gate", "verdict", "sha256") %in% names(ps)), "the pilot's summary file lacks gate, verdict or sha256")
    if (all(c("gate", "verdict", "sha256") %in% names(ps))) {
      add(setequal(ps$gate, KL2DG$core$pilot_ids) && !anyDuplicated(ps$gate), "the pilot's summary file does not list exactly the ten pilot gates")
      add(all(ps$verdict == "PASS"), "the pilot's summary file holds a verdict that is not PASS")
      expect <- stats::setNames(ps$sha256, ps$gate)
    }
  }
  rows <- list()
  kvget <- function(v, k) if (k %in% names(v$kv)) unname(v$kv[[k]]) else NA_character_
  one <- function(id, dir, src) {
    f <- file.path(dir, sprintf("l2d_m1_gate%s.txt", id))
    if (!file.exists(f)) { add(FALSE, sprintf("gate %s: verdict file %s is missing", id, basename(f))); return(data.frame(gate = id, source = src, verdict = "MISSING", sha256 = NA_character_, file = basename(f), stringsAsFactors = FALSE)) }
    v <- kn_l2d_g_read_verdict(f); sh <- kn_l2d_g_sha(f)
    add(identical(v$first, "PASS"), sprintf("gate %s: line 1 of %s is %s", id, basename(f), v$first))
    add(identical(kvget(v, "gate"), id), sprintf("gate %s: the file says gate=%s", id, kvget(v, "gate")))
    add(identical(kvget(v, "note_sha256"), KL2DG$note_sha256), sprintf("gate %s: note_sha256 is not the rate note's", id))
    if (src == "pilot" && !is.null(expect)) add(identical(unname(expect[id]), sh), sprintf("gate %s: the sha256 of %s is not the one in the pilot's summary (the pilot's verdict was changed)", id, basename(f)))
    if (id == KL2DG$g6b$id) for (k in c("covers_abm_alfak", "covers_r1", "covers_event")) add(identical(kvget(v, k), "TRUE"), sprintf("gate 6b: %s is not TRUE (the selection did not cover it)", k))
    if (id == KL2DG$g8b_r1$id) add(isTRUE(abs(suppressWarnings(as.numeric(kvget(v, "beta_engine"))) - KL2DG$g8b_r1$beta) <= 1e-12) && isTRUE(nzchar(kvget(v, "rule_applied"))), "gate 8b_r1: the verdict does not say it ran at beta 5e-5 or does not state its rule")
    data.frame(gate = id, source = src, verdict = v$first, sha256 = sh, file = basename(f), stringsAsFactors = FALSE)
  }
  for (id in KL2DG$core$pilot_ids) rows[[length(rows) + 1L]] <- one(id, pilot_dir, "pilot")
  for (id in KL2DG$core$core_ids) rows[[length(rows) + 1L]] <- one(id, core_dir, "core")
  tab <- do.call(rbind, rows)
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(tab, out, sep = "\t", quote = FALSE, row.names = FALSE)
  print(tab, row.names = FALSE)
  if (length(fails)) kn_l2d_g_fail(sprintf("core gates not passed: %s", paste(fails, collapse = "; ")))
  invisible(tab)
}

# ---- 11. The commands ------------------------------------------------------------------------------------------------------------------------------------
kn_l2d_g_opts <- function(a) {
  o <- list(); i <- 1L
  while (i <= length(a)) {
    if (!startsWith(a[i], "--") || i == length(a)) stop("usage: kn_l2d_m1_gates_Ver4.R <command> --table TABLE [--key value ...]; bad argument: ", a[i], call. = FALSE)   # L2D-M1 fix3: script name   # L2D-M1 S3: script name Ver3 -> Ver4
    o[[sub("^--", "", a[i])]] <- a[i + 1L]; i <- i + 2L
  }
  o
}
kn_l2d_g_code_items <- function(study = kn_l2d_g_study()) {
  f <- c("R/kn_l2d_m1_gates_Ver4.R", "R/kn_l2d_m1_engine_Ver2.R", "R/kn_l2d_m1_engine_Ver2.patch", "R/kn_l2d_rate_plugins_Ver2.R", "R/kn_l2d_rate.patch")   # L2D-M1 S3: script name Ver3 -> Ver4
  stats::setNames(lapply(f, function(x) if (file.exists(file.path(study, x))) kn_l2d_g_sha(file.path(study, x)) else NA_character_), paste0("sha256:", f))
}
kn_l2d_g_atomic <- function(x, file) { dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE); tmp <- paste0(file, ".tmp", Sys.getpid()); saveRDS(x, tmp); if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE); invisible(file) }

kn_l2d_g_run <- function(cmd, o, tab, work, ds_root, fits_root, study, out_root) {
  rd <- function(f) { kn_run2_assert_guard(); readRDS(f) }
  inputs <- function() rd(file.path(work, "gate_inputs.rds"))
  hashes_of_inputs <- function(inp) c(stats::setNames(lapply(inp$items, function(i) i$dataset_sha256), paste0("input_dataset_sha256:", vapply(inp$items, function(i) i$dataset_id, ""))),
                                      stats::setNames(lapply(inp$items, function(i) i$fit_sha256), paste0("input_fit_sha256:", vapply(inp$items, function(i) i$row_id, ""))))
  code <- kn_l2d_g_code_items(study)
  switch(cmd,
    maps = {
      sel <- kn_l2d_g_pick_maps(tab, ds_root, fits_root)
      kn_l2d_g_atomic(sel, file.path(work, "gate_inputs.rds"))
      m <- data.frame(base_seed = vapply(sel$items, function(i) i$base_seed, 1L), dataset_id = vapply(sel$items, function(i) i$dataset_id, ""), fit_row_id = vapply(sel$items, function(i) i$row_id, ""),
                      fit_sha256 = vapply(sel$items, function(i) i$fit_sha256, ""), dataset_sha256 = vapply(sel$items, function(i) i$dataset_sha256, ""), stringsAsFactors = FALSE)
      dir.create(file.path(study, "log"), showWarnings = FALSE, recursive = TRUE)
      utils::write.table(m, file.path(study, "log", "l2d_m1_gate_maps.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
      cat(sprintf("gate maps: base seeds %s; skipped: %s\n", paste(m$base_seed, collapse = ", "), if (length(sel$skipped)) paste(sel$skipped, collapse = "; ") else "none"))
    },
    `g1-compute` = {
      side <- o$side; if (side == "patched") kn_l2d_rate_assert_library()
      kn_l2d_g_atomic(kn_l2d_g1_compute(inputs()$items[[1L]], side), file.path(work, sprintf("g1_%s.rds", side)))
    },
    `g1-judge` = {
      inp <- inputs(); b <- rd(file.path(work, "g1_base.rds")); p <- rd(file.path(work, "g1_patched.rds"))
      j <- kn_l2d_g1_judge(b, p)
      if (!identical(Sys.getenv("KN_L2D_TEST"), "1")) {
        if (!identical(basename(b$library_path), "lib_l2d_rate_base") || !identical(basename(p$library_path), "lib_l2d_rate")) { j$pass <- FALSE; j$why <- paste0(j$why, "; the two sessions did not load lib_l2d_rate_base and lib_l2d_rate") }
        if (identical(b$library_hash, p$library_hash)) { j$pass <- FALSE; j$why <- paste0(j$why, "; the two libraries are the same build") }
      }
      kn_l2d_g_finish("1", j$pass, c(list(gate_data_set = inp$items[[1L]]$dataset_id, base_library_hash = b$library_hash, patched_library_hash = p$library_hash, n_domain = nrow(p$domain)),
                                    hashes_of_inputs(inp), code), j$why, study)
    },
    g2 = {
      kn_l2d_rate_assert_library()
      r <- kn_l2d_g2_check(list(wlen = kn_l2d_rate_weights("wlen")))
      kn_l2d_g_finish("2", r$pass, c(list(worst_relative_difference = r$worst, n_edges_checked = r$n_edges, library_hash = kn_l2d_g_pkg_hash("karst"), weights_sha256 = KL2DR$tables$weights_sha256), code), r$why, study)
    },
    `g3-fit` = { kn_l2d_rate_assert_library(); kn_l2d_g_atomic(kn_l2d_g3_fit(inputs()$items[[1L]]), file.path(work, "g3_fit.rds")) },
    `g3-reload` = { kn_l2d_rate_assert_library(); kn_l2d_g_atomic(kn_l2d_g3_reload(rd(file.path(work, "g3_fit.rds"))), file.path(work, "g3_reload.rds")) },
    `g3-unpatched` = { kn_l2d_g_atomic(kn_l2d_g3_unpatched(rd(file.path(work, "g3_fit.rds"))), file.path(work, "g3_unpatched.rds")) },
    `g3-judge` = {
      inp <- inputs(); f <- rd(file.path(work, "g3_fit.rds")); r <- rd(file.path(work, "g3_reload.rds")); u <- rd(file.path(work, "g3_unpatched.rds"))
      pass <- isTRUE(r$pass) && isTRUE(u$pass) && !isTRUE(u$marker_present) && identical(f$library_hash, r$library_hash) && !identical(f$library_hash, u$library_hash)
      why <- paste(c(if (!isTRUE(r$pass)) r$why, if (!isTRUE(u$pass)) u$why, if (isTRUE(u$marker_present)) "the 'unpatched' session holds the marker", if (!identical(f$library_hash, r$library_hash)) "the fitting and the fresh session used different libraries"), collapse = "; ")
      kn_l2d_g_finish("3", pass, c(list(gate_data_set = f$dataset_id, rate_library_hash = f$library_hash, unpatched_library_hash = u$library_hash), hashes_of_inputs(inp), code), why, study)
    },
    `g7-engine` = { kn_l2d_m1_engine_check_build(); kn_l2d_g_atomic(kn_l2d_g7_compute(inputs()$items, "engine"), file.path(work, "g7_engine.rds")) },
    `g7-image` = kn_l2d_g_atomic(kn_l2d_g7_compute(inputs()$items, "image"), file.path(work, "g7_image.rds")),
    `g7-judge` = {
      inp <- inputs(); e <- rd(file.path(work, "g7_engine.rds")); im <- rd(file.path(work, "g7_image.rds"))
      j <- kn_l2d_g7_judge(e, im)
      kn_l2d_g_finish("7", j$pass, c(list(engine_library_hash = e$build_hash, image_library_hash = im$build_hash, engine_library_path = e$library_path, image_library_path = im$library_path), hashes_of_inputs(inp), code), j$why, study)
    },
    g8a = {
      kn_l2d_m1_engine_check_build()
      w <- list(wuni = kn_l2d_rate_weights("wuni"), wlen = kn_l2d_rate_weights("wlen")); n <- KL2DG$g8a$n
      fn_new <- function(k, rates, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), mean(rates), as.numeric(rates), n, as.integer(seed))
      fn_old <- function(k, beta, seed) alfakR:::kn_division_outcomes(as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]), beta, numeric(0), n, as.integer(seed))
      r <- kn_l2d_g8a_run(fn_new, fn_old, w)
      utils::write.table(r$cases, file.path(study, "log", "l2d_m1_gate8a_cases.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
      kn_l2d_g_finish("8a", r$pass, c(list(n_cases = r$n_cases, n_repeated_with_second_seed = r$n_repeated, smallest_p = r$min_p, largest_abs_z_joint = r$max_abs_z_joint, divisions_per_setting = n,
                                           engine_library_hash = kn_l2d_g_pkg_hash("alfakR"), karst_library_hash = kn_l2d_g_pkg_hash("karst")), code), r$why, study)
    },
    `g8b-compute` = {
      kn_l2d_m1_engine_check_build()
      i <- as.integer(o$map); e <- o$engine; b <- as.integer(o$block)
      res <- kn_l2d_g8b_compute(inputs()$items[[i]], e, b)
      kn_l2d_g_atomic(res, file.path(work, "g8b", sprintf("map%d_%s_block%d.rds", i, e, b)))
    },
    `g8b-judge` = {
      inp <- inputs(); bl <- as.integer(strsplit(o$blocks, ",", fixed = TRUE)[[1L]])
      blocks <- lapply(seq_along(inp$items), function(i) lapply(stats::setNames(nm = c("old", "new", "old12")), function(e)
        lapply(bl, function(b) rd(file.path(work, "g8b", sprintf("map%d_%s_block%d.rds", i, e, b))))))
      r <- kn_l2d_g8b_judge(blocks)
      kn_l2d_g_finish("8b", r$pass, c(list(blocks = paste(bl, collapse = ","), rule_applied = kn_l2d_g8b_rule(bl), n_replicates_per_engine = r$n_replicates, largest_abs_z = r$max_abs_z, z_by_map = r$z_by_map, n_comparisons = r$n_comparisons,
                                           n_comparisons_with_no_spread = r$n_no_spread, sensitivity_share = r$sensitivity_share, smallest_alive_share = r$alive_min_share), hashes_of_inputs(inp), code), r$why, study)
    },
    `g8b-r1-compute` = {   # L2D-M1 S3: gate 8b at r1; the pilot's work folder g8b is not touched, the blocks go to <work>/g8b_r1
      kn_l2d_m1_engine_check_build()
      i <- as.integer(o$map); e <- o$engine; b <- as.integer(o$block)
      res <- kn_l2d_g8b_r1_compute(inputs()$items[[i]], e, b)
      kn_l2d_g_atomic(res, file.path(work, KL2DG$g8b_r1$work, sprintf("map%d_%s_block%d.rds", i, e, b)))
    },
    `g8b-r1-judge` = {   # L2D-M1 S3
      inp <- inputs(); bl <- as.integer(strsplit(o$blocks, ",", fixed = TRUE)[[1L]])
      blocks <- lapply(seq_along(inp$items), function(i) lapply(stats::setNames(nm = c("old", "new", "old12")), function(e)
        lapply(bl, function(b) rd(file.path(work, KL2DG$g8b_r1$work, sprintf("map%d_%s_block%d.rds", i, e, b))))))
      r <- kn_l2d_g8b_judge(blocks, boot_key = KL2DG$g8b_r1$boot_key); bad <- kn_l2d_g8b_r1_beta_check(blocks)
      pass <- isTRUE(r$pass) && !nzchar(bad); why <- paste(c(if (!isTRUE(r$pass)) r$why, if (nzchar(bad)) bad), collapse = "; ")
      kn_l2d_g_finish(KL2DG$g8b_r1$id, pass, c(list(blocks = paste(bl, collapse = ","), rule_applied = kn_l2d_g8b_rule(bl), beta_engine = KL2DG$g8b_r1$beta, beta_old12 = KL2DG$g8b_r1$beta * KL2DG$g8b$factor,
                                                    n_replicates_per_engine = r$n_replicates, largest_abs_z = r$max_abs_z, z_by_map = r$z_by_map, n_comparisons = r$n_comparisons,
                                                    n_comparisons_with_no_spread = r$n_no_spread, sensitivity_share = r$sensitivity_share, smallest_alive_share = r$alive_min_share,
                                                    core_decisions_sha256 = kn_l2d_g_core_note_sha(study)), hashes_of_inputs(inp), code), why, study)
    },
    g9 = { r <- kn_l2d_g9_check(study); kn_l2d_g_finish("9", r$pass, c(r$items, code), r$why, study) },
    stop("unknown command: ", cmd, call. = FALSE))
}

# Commands that need the simulators (gates 4, 5, 6, 6b): run after kn_task_common.R and kn_l2d_m1_tables_Ver2.R are sourced.
kn_l2d_g_run_sim <- function(cmd, o, tab, work, study, out_root) {
  rd <- function(f) { kn_run2_assert_guard(); readRDS(f) }
  code <- kn_l2d_g_code_items(study)
  pop_root <- Sys.getenv("KN_POP_ROOT", file.path(out_root, "populations"))
  switch(cmd,
    g4 = {
      conditions <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
      crow <- conditions[conditions$condition_id == KL2DG$gate_condition, ]
      landscape <- kn_build_landscape(crow, KL2DG$gate_seeds[1L], conditions)
      dip <- paste(rep(2L, 22), collapse = "."); founder <- stats::setNames(KL2DG$g4$n, dip)
      cases <- list()
      for (gen in c("abm_karst", "abm_alfak")) {
        f0 <- as.numeric(rv_fitness(landscape, dip, rv_grf_style(gen)))
        if (!is.finite(f0) || f0 <= 0) kn_l2d_g_fail("the diploid founder has no positive fitness on the gate landscape")
        for (rn in c("wuni", "wlen")) {
          rates <- kn_l2d_beta_chr(KL2DG$g4$beta, kn_l2d_rate_weights(rn))
          sim_run <- function(g, r, seed) { run <- rv_sim_run(g, landscape, founder, beta = mean(r), seed = seed, record_days = KL2DG$g4$dt, passages_until = 0, end_day = KL2DG$g4$dt, beta_chr = r); run$snapshots[[1L]] }
          cases[[paste(gen, rn)]] <- kn_l2d_g4_case(gen, rates, f0, sim_run, kn_l2d_g_seed(sprintf("L2d|M1|gate4|%s|%s", gen, rn)))
        }
      }
      j <- kn_l2d_g4_judge(cases)
      utils::write.table(do.call(rbind, lapply(names(cases), function(nm) cbind(case = nm, cases[[nm]]$table))), file.path(study, "log", "l2d_m1_gate4_cases.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
      kn_l2d_g_finish("4", j$pass, c(list(chi_square_p = paste(sprintf("%s:%.3g", names(cases), vapply(cases, function(x) x$p, 0)), collapse = " "), rvsim_lib = kn_l2d_g_libname(Sys.getenv("RVSIM_LIB")),
                                          rvsim_sources_md5 = tryCatch(tools::md5sum(file.path(Sys.getenv("RVSIM_LIB"), "rvsim", "sources.tsv"))[[1L]], error = function(e) NA_character_)), code), j$why, study)
    },
    g5 = {
      # the stored development rows of base seed 165201, ABM-Karst and ABM-alfak at r1, as rows WITHOUT a rule (the table of stage 2 has no rule_id column)
      sel <- tab[tab$base_seed == KL2DG$gate_seeds[1L] & tab$condition_id == KL2DG$gate_condition & tab$rate_id == KL2DG$gate_rate & tab$generator %in% c("abm_karst", "abm_alfak"), , drop = FALSE]
      sel <- sel[order(match(sel$generator, c("abm_karst", "abm_alfak"))), , drop = FALSE]
      if (nrow(sel) != 2L) kn_l2d_g_fail(sprintf("%d stored populations of base seed %d at r1, not 2", nrow(sel), KL2DG$gate_seeds[1L]))
      g5 <- file.path(work, "g5"); dir.create(file.path(g5, "populations"), recursive = TRUE, showWarnings = FALSE)
      sel$task <- seq_len(nrow(sel))
      tbl <- file.path(g5, "l2d_m1_gate5_populations.tsv"); kt_write_tsv(sel, tbl)
      for (f in c("record_days.tsv", "record_days_pilot.tsv")) if (file.exists(file.path(study, "design", "tables", f))) file.copy(file.path(study, "design", "tables", f), file.path(g5, f), overwrite = TRUE)
      rscript <- file.path(R.home("bin"), "Rscript"); fails <- character(0); sha <- list()
      for (i in seq_len(nrow(sel))) {
        st <- system2(rscript, c("--vanilla", shQuote(file.path(study, "R", "kn_l2d_m1_population_task_Ver2.R")), shQuote(tbl), i),
                      env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", out_root), paste0("RVSIM_LIB=", Sys.getenv("RVSIM_LIB")), paste0("KN_L2D_M1_POPULATIONS=", file.path(g5, "populations"))))
        if (!identical(as.integer(st), 0L)) { fails <- c(fails, sprintf("the population task for %s ended with status %s", sel$generator[i], st)); next }
        newf <- file.path(g5, "populations", sel$generator[i], paste0(sel$population_id[i], ".rds")); oldf <- file.path(pop_root, sel$generator[i], paste0(sel$population_id[i], ".rds"))
        if (!file.exists(oldf)) { fails <- c(fails, sprintf("the stored population %s is missing", sel$population_id[i])); next }
        kn_run2_assert_guard(); cmp <- kn_l2d_g5_compare(readRDS(newf), readRDS(oldf))
        sha[[paste0("stored_population_sha256:", sel$population_id[i])]] <- kn_run2_sha256(oldf)
        if (!cmp$pass) fails <- c(fails, sprintf("%s: %s", sel$generator[i], cmp$why))
      }
      kn_l2d_g_finish("5", !length(fails), c(list(populations = paste(sel$population_id, collapse = ";"), record_days_sha256 = kn_l2d_g_sha(file.path(study, "design", "tables", "record_days.tsv"))), sha, code), paste(fails, collapse = "; "), study)
    },
    g6 = {
      truth_root <- Sys.getenv("KN_L2D_M1_TRUTH", file.path(out_root, "l2d_m1_truths")); pr <- Sys.getenv("KN_L2D_M1_POPULATIONS", file.path(out_root, "l2d_m1_populations"))
      sel <- tab[tab$base_seed == KL2DG$gate_seeds[1L] & tab$design_id == KL2DG$gate_dataset_design & tab$generator == "abm_karst" & tab$rate_id == "lit2", , drop = FALSE]
      if (nrow(sel) != 3L || !setequal(sel$rule_id, c("wuni", "wlin3", "wlen"))) kn_l2d_g_fail("the gate-6 data sets (base seed 165201, T2-i2-d3, one per true rule) are not in the table")
      fails <- character(0); sha <- list(); nn <- 0L
      for (i in seq_len(nrow(sel))) {
        tf <- file.path(truth_root, sel$generator[i], paste0(sel$dataset_id[i], "__truth.rds")); pf <- file.path(pr, sel$generator[i], paste0(sel$population_id[i], ".rds"))
        if (!file.exists(tf) || !file.exists(pf)) { fails <- c(fails, sprintf("%s: truth object or population is missing", sel$rule_id[i])); next }
        # L2D-M1 fix3: the file is the truth task's RECORD (dataset_id, row_id, status, message, truth, ...); the truth object is its field `truth`. Ver2 passed the record itself, so
        # `truth$generator` was NULL and switch(NULL, ...) in rv_grf_style() stopped with "EXPR must be a length 1 vector" (job 25493140).
        tr <- kn_l2d_g6_truth_of(rd(tf))
        if (!is.null(tr$why)) { fails <- c(fails, sprintf("%s: %s", sel$rule_id[i], tr$why)); next }
        r <- kn_l2d_g6_check(tr$truth, rd(pf), sel$rule_id[i]); nn <- nn + r$n_nodes
        sha[[paste0("truth_sha256:", sel$dataset_id[i])]] <- kn_run2_sha256(tf); sha[[paste0("population_sha256:", sel$population_id[i])]] <- kn_run2_sha256(pf)
        if (!r$pass) fails <- c(fails, sprintf("%s: %s", sel$rule_id[i], r$why))
      }
      kn_l2d_g_finish("6", !length(fails), c(list(n_nodes_checked = nn), sha, code), paste(fails, collapse = "; "), study)
    },
    g6b = {   # L2D-M1 S3: gate 6 for the cells of the core that gate 6 never saw; verdict log/l2d_m1_gate6b.txt (never l2d_m1_gate6.txt)
      truth_root <- Sys.getenv("KN_L2D_M1_TRUTH", file.path(out_root, "l2d_m1_truths")); pr <- Sys.getenv("KN_L2D_M1_POPULATIONS", file.path(out_root, "l2d_m1_populations"))
      cells <- kn_l2d_g6b_cells(o$cells); cov <- kn_l2d_g6b_coverage(cells)
      fails <- character(0); sha <- list(); nn <- 0L; n_obj <- 0L
      if (!all(unlist(cov))) fails <- c(fails, sprintf("the selection does not cover %s (gate 6b must cover ABM-alfak, rate r1 and the event condition)", paste(names(cov)[!unlist(cov)], collapse = ", ")))
      pick <- kn_l2d_g6b_select(tab, cells); fails <- c(fails, pick$fails); sel <- pick$sel
      for (i in seq_len(nrow(sel))) {
        tf <- file.path(truth_root, sel$generator[i], paste0(sel$dataset_id[i], "__truth.rds")); pf <- file.path(pr, sel$generator[i], paste0(sel$population_id[i], ".rds"))
        who <- sprintf("%s, rule %s", sel$cell[i], sel$rule_id[i])
        if (!file.exists(tf) || !file.exists(pf)) { fails <- c(fails, sprintf("%s: truth object or population is missing", who)); next }
        tr <- kn_l2d_g6_truth_of(rd(tf))
        if (!is.null(tr$why)) { fails <- c(fails, sprintf("%s: %s", who, tr$why)); next }
        r <- kn_l2d_g6b_check(tr$truth, rd(pf), sel$rule_id[i], sel[i, c("generator", "condition_id", "rate_id")]); nn <- nn + r$n_nodes; n_obj <- n_obj + 1L
        sha[[paste0("truth_sha256:", sel$dataset_id[i])]] <- kn_run2_sha256(tf); sha[[paste0("population_sha256:", sel$population_id[i])]] <- kn_run2_sha256(pf)
        if (!r$pass) fails <- c(fails, sprintf("%s: %s", who, r$why))
      }
      kn_l2d_g_finish(KL2DG$g6b$id, !length(fails), c(list(cells = paste(cells$cell, collapse = ";"), base_seed = KL2DG$g6b$base_seed, design = KL2DG$g6b$design, n_objects_checked = n_obj, n_nodes_checked = nn,
                                                          covers_abm_alfak = cov$abm_alfak, covers_r1 = cov$r1, covers_event = cov$event, core_decisions_sha256 = kn_l2d_g_core_note_sha(study)), sha, code), paste(fails, collapse = "; "), study)
    },
    stop("unknown command: ", cmd, call. = FALSE))
}

# The summary of the nine gates (Table C5's gate part): every verdict file, its first line and the sha256 of the file. Stops unless all of 1, 2, 3, 4, 5, 6, 7, 8a, 8b, 9 are PASS.
kn_l2d_g_summary <- function(study = kn_l2d_g_study()) {
  ids <- c("1", "2", "3", "4", "5", "6", "7", "8a", "8b", "9")
  rows <- do.call(rbind, lapply(ids, function(g) {
    f <- kn_l2d_g_verdict_path(g, study)
    data.frame(gate = g, verdict = if (file.exists(f)) readLines(f, n = 1L, warn = FALSE) else "MISSING", sha256 = if (file.exists(f)) kn_l2d_g_sha(f) else NA_character_, stringsAsFactors = FALSE)
  }))
  utils::write.table(rows, file.path(study, "log", "l2d_m1_gates_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  print(rows, row.names = FALSE)
  if (any(rows$verdict != "PASS")) kn_l2d_g_fail(sprintf("gate(s) not passed: %s", paste(rows$gate[rows$verdict != "PASS"], collapse = ", ")))
  invisible(rows)
}

if (sys.nframe() == 0L) {
  a <- commandArgs(trailingOnly = TRUE)
  if (!length(a)) stop("usage: kn_l2d_m1_gates_Ver4.R <command> --table TABLE [--key value ...]", call. = FALSE)   # L2D-M1 fix3: script name   # L2D-M1 S3: script name Ver3 -> Ver4
  cmd <- a[[1L]]; o <- kn_l2d_g_opts(a[-1L])
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  sim_cmds <- c("g4", "g5", "g6", "g6b")   # L2D-M1 S3: g6b
  if (cmd %in% sim_cmds) {
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                           # (1) kn_guard, simulators, kn_guard again
    suppressPackageStartupMessages(library(digest))
    source(file.path(KN_STUDY, "R", "kn_split_guard.R")); source(file.path(KN_STUDY, "R", "kn_l2d_m1_tables_Ver2.R"))
    if (cmd == "g4") loadNamespace("karst")
  } else {
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    source(file.path(KN_STUDY, "R", "kn_split_guard.R")); source(file.path(KN_STUDY, "R", "kn_run2_lib.R")); source(file.path(KN_STUDY, "R", "kn_l2d_m1_engine_Ver2.R"))
    if (cmd %in% c("g1-compute", "g2", "g3-fit", "g3-reload", "g3-unpatched", "g8a")) loadNamespace("karst")
    if (cmd %in% c("g7-engine", "g7-image", "g8a", "g8b-compute", "g8b-r1-compute")) loadNamespace("alfakR")   # L2D-M1 S3: g8b-r1-compute
  }
  if (cmd == "summary") { kn_l2d_g_summary(KN_STUDY); quit(status = 0L) }
  if (cmd == "core-summary") {   # L2D-M1 S3: reads the pilot's verdicts, writes only l2d_m1c_gates_summary.tsv; exit 1 (not 0) when a gate is not PASS
    cr <- tryCatch({ kn_l2d_g_core_summary(KN_STUDY, pilot_dir = if (!is.null(o$`pilot-dir`)) o$`pilot-dir` else file.path(KN_STUDY, "log"), core_dir = if (!is.null(o$`core-dir`)) o$`core-dir` else file.path(KN_STUDY, "log"),
                                           pilot_summary = o$`pilot-summary`); 0L }, error = function(e) e)
    if (inherits(cr, "error")) { message("kn_l2d_m1_gates: ", conditionMessage(cr)); quit(status = 1L) }
    quit(status = 0L)
  }
  kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
  if (is.null(o$table)) stop("--table TABLE is required (a development table with a `split` column)", call. = FALSE)
  table_file <- if (grepl("^/", o$table)) o$table else file.path(KN_STUDY, o$table)
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                    # (3) kn_split_guard_start(): LAST setup step
  out_root <- KN_OUT
  work <- if (!is.null(o$work)) o$work else file.path(out_root, "l2d_m1_gates")
  r <- tryCatch({
    if (cmd %in% sim_cmds) kn_l2d_g_run_sim(cmd, o, tab, work, KN_STUDY, out_root)
    else kn_l2d_g_run(cmd, o, tab, work, Sys.getenv("KN_RUN2_DATASETS", file.path(out_root, "datasets")), Sys.getenv("KN_RUN2_OUT", file.path(out_root, "run2")), KN_STUDY, out_root)
    0L
  }, error = function(e) e)
  if (inherits(r, "error")) {
    message("kn_l2d_m1_gates: ", conditionMessage(r))
    quit(status = if (inherits(r, "kn_split_read_error") || inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) 5L else 1L)
  }
}
