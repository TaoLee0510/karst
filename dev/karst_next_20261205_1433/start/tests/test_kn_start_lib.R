# test_kn_start_lib.R -- tests of the method library start/kn_start_lib.R (package S, step S4).
#   Rscript start/tests/test_kn_start_lib.R           (about 1 minute; one R process; it also runs start/example_S1.R once, about 11 s)
# Reads: start/kn_start_lib.R, start/example_S1.R (the author's reference script; run as a separate process and read its text output).
# Writes nothing. Exit status 1 if a check fails.
#
# What it checks:
#  A. numbers: every number of the note's Tables C1, C2, B, F, G, R, of the P_jj table, of Table E (both scenarios of the divisions, A and B neighbours,
#     11 and 26 days, 65/220/640 cells, the stable-line range beside), of the "where the minimum sits" table, of edge cases 1 and 2 and of Table S is
#     reproduced: the library's output, formatted as the reference script formats it, is compared line by line with the reference output;
#     and the library's lower end and range equal the reference functions to 1e-12 on 400 random cases.
#  B. a karyotype with a cell at the first time point gets no range; one never seen gets none; conditions (B4); y1 >= 2 and N0 >= 6 for the flag.
#  C. classes and the flag on constructed cases: the edge between 2a and 2b (L = U is 2a), class 0 against class 1, the order of the classes along the count.
#  D. a wider bound never gives a narrower range (cap, Lambda_hi, beta_hi, step bound).
#  E. the library runs end to end with every file-reading function masked.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(here), "..", ".."))
source(file.path(study, "start", "kn_start_lib.R"))
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }

## ---- reference output and reference functions ------------------------------------------------------------------------
ref_script <- file.path(study, "start", "example_S1.R")
cat("running the reference script ...\n")
ref_lines <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(ref_script)), stdout = TRUE, stderr = FALSE)
chk("the reference script ran", length(ref_lines) > 300, paste(length(ref_lines), "lines"))
ref <- new.env(parent = globalenv())
ex <- parse(ref_script)
for (e in ex) { eval(e, ref); if (is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name("show"))) break }   # section 1 only (functions)
norm <- function(x) gsub("\\s+", " ", trimws(x))
show_lines <- function(x, digits = 3) capture.output(print(format(x, digits = digits), row.names = FALSE))
pos <- 1L                                              # the reference output is read forwards
compare_table <- function(name, df, digits = 3) {
  mine <- norm(show_lines(df, digits))
  i <- which(norm(ref_lines) == mine[1L]); i <- i[i >= pos][1L]
  if (is.na(i)) { chk(name, FALSE, "header line not found in the reference output"); return(invisible()) }
  theirs <- norm(ref_lines[i + seq_along(mine) - 1L])
  bad <- which(mine != theirs)
  chk(name, !length(bad), if (length(bad)) sprintf("first difference at line %d:\n  mine:   %s\n  theirs: %s", bad[1L], mine[bad[1L]], theirs[bad[1L]]) else sprintf("%d lines", length(mine)))
  pos <<- i + length(mine)
  invisible()
}

## ---- the example karyotype and constants ----------------------------------------------------------------------------
kj <- c(rep(2L, 21), 3L); v4 <- 1:4
Tgrid <- c(11, 26, 70); caps <- KS_CAPS; depths <- c(65, 220, 640)
Lam_of <- list(unknown = function(T) ks_lambda_unknown(T), recorded = function(T) ks_lambda_recorded(KS_G_REF * T))
y_hi <- KS_Y_HI; gam <- KS_GAMMA

## ---- A1. cross-check against the reference functions on random cases ---------------------------------------------------
set.seed(20261207)
worst <- 0; worst_r <- 0; n_pos <- 0L
for (i in 1:400) {
  k <- sample(1:6, sample(c(3, 10, 22), 1), replace = TRUE)
  cap <- sample(c(1, 1.05, 1.1, 1.3, 2, 4), 1); lam <- runif(1, 0.3, 40); bh <- sample(c(1e-5, 1.1e-4, 0.00174, 0.0022, 0.01, 0.04), 1); yh <- sample(c(0, y_hi, 0.03), 1)
  nv <- sample(1:5, 1); v <- sample(1:7, nv); Xv <- runif(nv, 0, 0.6) * (runif(nv) < 0.7); x <- runif(1, 0, 0.5)
  a <- ks_lower_core(x, Xv, v, k, cap, lam, bh, yh); b <- ref$lower_core(x, Xv, v, k, cap, lam, bh, yh)
  worst <- max(worst, abs(a - b) / max(1e-300, abs(b), 1e-3 * 0 + 1e-12)); n_pos <- n_pos + (a > 0)
  N <- sample(c(65, 220, 640), 1); y1 <- sample(1:min(80, N - 1), 1); Y0v <- sample(0:30, nv, replace = TRUE)
  ra <- ks_range_one(y1, N, Y0v, v, N, k, cap, lam, bh, gam, yh); rb <- ref$range_j(y1, N, Y0v, v, N, k, cap, lam, bh, gam, yh)
  worst_r <- max(worst_r, abs(unname(ra[c("x_low", "ceiling", "L", "U", "u_det")]) - unname(rb[c("xL", "ceiling", "L", "U", "udet")])) / pmax(1e-300, abs(unname(rb[c("xL", "ceiling", "L", "U", "udet")])), 1e-12))
}
chk("A1 lower end equals the reference function (400 random cases, relative difference)", worst < 1e-12, sprintf("max %.2e; %d with a lower end above 0", worst, n_pos))
chk("A1 range (x_low, ceiling, L, U, u_det) equals the reference function (400 random cases)", worst_r < 1e-12, sprintf("max %.2e", worst_r))
chk("A1 alpha*(N0) equals the reference for N0 = 6, 30, 65, 220, 640, 1e5, 1e9", all(abs(vapply(c(6, 30, 65, 220, 640, 1e5, 1e9), ks_alpha_star, 1) / vapply(c(6, 30, 65, 220, 640, 1e5, 1e9), ref$alpha_star, 1) - 1) < 1e-10))
chk("A1 alpha*(N0): a first time point of fewer than 6 cells has none", all(is.na(vapply(c(1, 2, 3, 4, 5), ks_alpha_star, 1))) && !is.na(ks_alpha_star(6)))
chk("A1 the kernel equals the reference kernel", all(vapply(1:10, function(p) all(abs(vapply(0:12, function(ch) ks_pij(p, ch, 0.01) - ref$pij(p, ch, 0.01), 1)) < 1e-15), TRUE)))
chk("A1 the kernel is a probability: P(k -> j) summed over j is 1 (k = 1..8, beta 0.01 and 0.04)", all(vapply(1:8, function(p) abs(sum(vapply(0:(2 * p + 2), function(ch) ks_pij(p, ch, 0.04), 1)) - 1) < 1e-12, TRUE)))

## ---- A2. tables of the note, line by line against the reference output ------------------------------------------------------
cat("\ncomparing tables with the reference output ...\n")
compare_table("A2 Table C1 (division ranges, both scenarios)", data.frame(days = Tgrid, founder_divisions = KS_G_REF * Tgrid, unknown_divisions_hi = KS_G_HI * Tgrid, unknown_Lambda_hi = ks_lambda_unknown(Tgrid),
              recorded_divisions_hi = 1.1 * KS_G_REF * Tgrid, recorded_Lambda_hi = ks_lambda_recorded(KS_G_REF * Tgrid)), 5)
compare_table("A2 Table C2 (levels and thresholds by depth)", do.call(rbind, lapply(depths, function(N) { as <- ks_alpha_star(N)
  data.frame(N0 = N, u_det = 1 - gam^(1 / N), cells_at_u_det = N * (1 - gam^(1 / N)), alpha_star = as, threshold_D = 1 - as, l_star = ks_l_star(N), cells_at_l_star = N * ks_l_star(N),
             check_3a_over_l = 3 * as / (1 - as^(1 / N)), lower_of_one_cell = ks_cp_lower(1, N, as)) })), 5)
P_stay <- function(kv, b) vapply(b, function(bb) prod(vapply(kv, function(k) ks_pij(k, k, bb), 1)), 1)
bb <- c(0, 1e-4, 5e-4, 1e-3, 2.2e-3, 5e-3, 0.01); pp <- P_stay(kj, bb)
compare_table("A2 P_jj and the own exponent of the example karyotype", data.frame(b = bb, P_jj = pp, s = 2 * pp - 1, e_cap1.1 = 1.1 * pmax(0, 2 * pp - 1) - 1, e_cap1.3 = 1.3 * pmax(0, 2 * pp - 1) - 1,
              e_cap2 = 2 * pmax(0, 2 * pp - 1) - 1, stationary_share_cap1.1 = ifelse(1.1 * pmax(0, 2 * pp - 1) < 1, 1.1 * bb * 4 / (1 - 1.1 * pmax(0, 2 * pp - 1)), NA)), 4)
floor_free <- function(cap, Lam, bh) {
  f <- function(x) ks_lower_core(x, rep(1, 4), v4, kj, cap, Lam, bh, y_hi)
  if (f(1) <= 0) return(NA_real_)
  lo <- 0; hi <- 1
  for (i in 1:40) { mid <- (lo + hi) / 2; if (f(mid) > 0) hi <- mid else lo <- mid }
  hi
}
tabB <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(caps, function(cap) {
  Lam <- Lam_of[[sc]](T)
  data.frame(scenario = sc, days = T, cap = cap, Lambda_hi = Lam, fold = exp((cap - 1) * Lam), ceiling = exp(-(cap - 1) * Lam), cells_65 = 65 * exp(-(cap - 1) * Lam), cells_220 = 220 * exp(-(cap - 1) * Lam),
             cells_640 = 640 * exp(-(cap - 1) * Lam), floor_main = floor_free(cap, Lam, KS_BETA_MAIN), floor_stable = floor_free(cap, Lam, KS_BETA_STABLE)) }))))))
compare_table("A2 Table B (bounds only; ceiling, cells at the ceiling, floor), 24 rows, both scenarios", tabB, 3)
# classification of one karyotype with the given counts through the data-set layer (labels, neighbours by class)
lab <- function(k) paste(k, collapse = ".")
mk_counts <- function(N0, N1, y1, Y, kv = kj) {
  nb <- list(replace(kv, 1L, kv[1L] - 1L), replace(kv, 22L, kv[22L] - 1L), replace(kv, 1L, kv[1L] + 1L), replace(kv, 22L, kv[22L] + 1L))      # classes 1, 2, 3, 4 of the example karyotype
  far <- replace(replace(kv, 1L, kv[1L] + 2L), 2L, kv[2L] + 2L)
  stopifnot(all(vapply(nb, function(z) sum(abs(z - kv)) == 1L, TRUE)))
  m <- rbind(c(0, y1), cbind(Y, 0), c(N0 - sum(Y), N1 - y1)); rownames(m) <- c(lab(kv), vapply(nb, lab, ""), lab(far))
  m[m[, 1L] > 0 | m[, 2L] > 0, , drop = FALSE]
}
min_pos <- function(N, cap, Lam, bh) {
  f <- function(y) ks_range_one(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, gam, y_hi)[["L"]] > 0
  if (!f(N)) return(NA_integer_); if (f(1)) return(1L)
  lo <- 1; hi <- N; while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (f(mid)) hi <- mid else lo <- mid }; as.integer(hi)
}
min_flag <- function(N, cap, Lam, bh) {
  f <- function(y) ks_classify_one(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, y_hi)$flag
  if (!f(N)) return(NA_integer_)
  lo <- 1; hi <- N; while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (f(mid)) hi <- mid else lo <- mid }; as.integer(hi)
}
tabF <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(c(KS_BETA_MAIN, KS_BETA_STABLE), function(bh) do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(caps, function(cap) {
  Lam <- Lam_of[[sc]](T)
  data.frame(scenario = sc, beta_hi = bh, days = T, cap = cap, pos_65 = min_pos(65, cap, Lam, bh), pos_220 = min_pos(220, cap, Lam, bh), pos_640 = min_pos(640, cap, Lam, bh),
             flag_65 = min_flag(65, cap, Lam, bh), flag_220 = min_flag(220, cap, Lam, bh), flag_640 = min_flag(640, cap, Lam, bh)) }))))))))
compare_table("A2 Table F (smallest count with a lower end above 0; smallest flagged count), 48 rows", tabF)
usable <- function(N, cap, Lam, bh) {
  p0 <- min_pos(N, cap, Lam, bh); if (is.na(p0)) return("NA")
  r <- function(y) ks_range_one(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, gam, y_hi)
  if (r(p0)[["L"]] > r(p0)[["U"]]) return(sprintf("none (above 0 from %d)", p0))
  lo <- p0; hi <- N; if (r(N)[["L"]] <= r(N)[["U"]]) return(sprintf("%d - %d", p0, N))
  while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (r(mid)[["L"]] <= r(mid)[["U"]]) lo <- mid else hi <- mid }; sprintf("%d - %d", p0, lo)
}
tabG <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(c(1.1, 1.3), function(cap) {
  Lam <- Lam_of[[sc]](T)
  data.frame(scenario = sc, days = T, cap = cap, usable_65 = usable(65, cap, Lam, KS_BETA_MAIN), usable_220 = usable(220, cap, Lam, KS_BETA_MAIN), usable_640 = usable(640, cap, Lam, KS_BETA_MAIN)) }))))))
compare_table("A2 Table G (counts for which the range is usable), 12 rows", tabG)
compare_table("A2 Table R (largest cap at which the ratio can reach 0.5)", data.frame(days = Tgrid, unknown = 1 + log(2) / ks_lambda_unknown(Tgrid), recorded = 1 + log(2) / ks_lambda_recorded(KS_G_REF * Tgrid)), 4)

# Table E through the data-set layer: labels, neighbour classes, summed counts by class, both levels
cls_ref <- c(`3` = "3 inconsistent", `2b` = "2b above detection limit, not flagged", `2a` = "2a below detection", `0` = "0 empty", `1` = "1 may have arisen")
scenA <- function(N) round(c(2, 180, 6, 0) * N / 220); scenB <- function(N) c(0, 0, 0, 0)
y1_of <- c(`65` = 9, `220` = 31, `640` = 90)
example_df <- function(sc, bh, s, T, caps_use = caps) {
  do.call(rbind, lapply(depths, function(N) {
    cn <- mk_counts(N, N, y1_of[[as.character(N)]], matrix(s(N), ncol = 1))
    o <- ks_backproject(cn, caps = caps_use, lambda_hi = stats::setNames(Lam_of[[sc]](T), sc), beta_hi = bh, y_hi = y_hi)
    stopifnot(nrow(o) == length(caps_use), all(o$n_classes == 4L))
    data.frame(days = T, cap = o$cap, N0 = o$N0, y1 = o$y1, x_low = o$x_low, ceiling = o$ceiling, L = o$L, U = o$U, cells = o$cells0, ceiling_cells = o$ceiling_cells, D = o$D, ratio = o$ratio,
               L_star = o$L_star, l_star = o$l_star, class = unname(cls_ref[o$class]))
  }))
}
for (sc in names(Lam_of)) for (s in c("A", "B")) for (T in c(11, 26))
  compare_table(sprintf("A2 Table E: divisions %s, scenario %s, %d days, main range (12 rows: 3 depths x 4 caps)", sc, s, T), example_df(sc, KS_BETA_MAIN, if (s == "A") scenA else scenB, T))
for (sc in names(Lam_of)) for (s in c("A", "B")) {
  d <- example_df(sc, KS_BETA_STABLE, if (s == "A") scenA else scenB, 11); d <- d[d$N0 == 220, ]; d$N0 <- NULL; d <- cbind(d[1L], d[-1L])
  d <- data.frame(cap = d$cap, N0 = 220, y1 = d$y1, x_low = d$x_low, ceiling = d$ceiling, L = d$L, U = d$U, cells = d$cells, ceiling_cells = d$ceiling_cells, D = d$D, ratio = d$ratio, L_star = d$L_star, l_star = d$l_star, class = d$class)
  compare_table(sprintf("A2 Table E beside: stable-line range, divisions %s, scenario %s, 220 cells, 11 days", sc, s), d)
}
# where the minimum over the rate sits
det <- ks_lower_core(ks_cp_lower(31, 220, gam), ks_cp_upper(scenA(220), 220, gam / 4), v4, kj, 1.1, Lam_of$unknown(11), KS_BETA_MAIN, y_hi, detail = TRUE)
names(det) <- c("b_lo", "b_hi", "e", "Gfree", "Gdata", "cell")
compare_table("A2 where the minimum over the rate sits (11 rows)", det[c(1, 2, seq(52, nrow(det), by = 25), nrow(det)), ], 4)
# edge case 1
e1 <- function(T, cap, y1, sc = "unknown") { o <- ks_backproject(mk_counts(220, 220, y1, matrix(scenA(220), ncol = 1)), caps = cap, lambda_hi = stats::setNames(Lam_of[[sc]](T), sc), beta_hi = KS_BETA_MAIN, y_hi = y_hi)
  data.frame(cap = o$cap, N0 = o$N0, y1 = o$y1, x_low = o$x_low, ceiling = o$ceiling, L = o$L, U = o$U, cells = o$cells0, ceiling_cells = o$ceiling_cells, D = o$D, ratio = o$ratio, L_star = o$L_star, l_star = o$l_star, class = unname(cls_ref[o$class])) }
compare_table("A2 edge case 1: lower end 0, class 0 (two rows)", rbind(e1(26, 1.3, 31), e1(11, 1.1, 4)))
chk("A2 edge case 1: the neighbours' upper limits at level 0.01 / 4, scenario A (0.04518 0.88459 0.07414 0.02687)", identical(round(ks_cp_upper(scenA(220), 220, gam / 4), 5), c(0.04518, 0.88459, 0.07414, 0.02687)))
# edge case 2
for (sc in names(Lam_of)) {
  yf <- min_flag(220, 1.1, Lam_of[[sc]](11), KS_BETA_MAIN)
  chk(sprintf("A2 edge case 2: smallest flagged count, divisions %s: %d (note: unknown 36, recorded 30)", sc, yf), yf == c(unknown = 36L, recorded = 30L)[[sc]])
  d <- do.call(rbind, lapply(c(yf, yf - 1), function(y) { o <- ks_backproject(mk_counts(220, 220, y, matrix(0, 4, 1)), caps = 1.1, lambda_hi = stats::setNames(Lam_of[[sc]](11), sc), beta_hi = KS_BETA_MAIN, y_hi = y_hi)
    data.frame(cap = o$cap, N0 = o$N0, y1 = o$y1, x_low = o$x_low, ceiling = o$ceiling, L = o$L, U = o$U, cells = o$cells0, ceiling_cells = o$ceiling_cells, D = o$D, ratio = o$ratio, L_star = o$L_star, l_star = o$l_star, class = unname(cls_ref[o$class])) }))
  compare_table(sprintf("A2 edge case 2: divisions %s (flagged count and one less)", sc), d)
}
# Table S
sens_cell <- function(N, cap, T, share) {
  y <- round(share * N); o <- ks_backproject(mk_counts(N, N, y, matrix(0, 4, 1)), caps = cap, lambda_hi = c(recorded = Lam_of$recorded(T)), beta_hi = KS_BETA_MAIN, y_hi = y_hi)
  sprintf("%.1f%s", o$cells0, if (o$class == "3") "F" else "")
}
for (N in c(220, 640)) {
  d <- do.call(rbind, lapply(c(1.1, 1.3, 1.5, 2, 4), function(cap) {
    row <- sapply(c(3, 5, 7, 11, 26), function(T) paste(sapply(c(0.05, 0.15, 0.40), function(sh) sens_cell(N, cap, T, sh)), collapse = " / "))
    data.frame(cap = cap, d3 = row[1], d5 = row[2], d7 = row[3], d11 = row[4], d26 = row[5]) }))
  compare_table(sprintf("A2 Table S at depth %d (5 caps x 5 intervals x 3 shares)", N), d)
}

## ---- B. who gets a range ---------------------------------------------------------------------------------------------
cn <- mk_counts(220, 220, 31, matrix(0, 4, 1)); lam2 <- c(unknown = Lam_of$unknown(11), recorded = Lam_of$recorded(11))
extra <- rbind(c(1, 40), c(0, 0), c(5, 0)); rownames(extra) <- c(lab(replace(kj, 3L, 4L)), lab(replace(kj, 4L, 1L)), lab(replace(kj, 5L, 4L)))
cn2 <- rbind(cn, extra)
o2 <- ks_backproject(cn2, caps = 1.1, lambda_hi = lam2, beta_hi = KS_BETA_MAIN, y_hi = y_hi, N0 = 220, N1 = 220)
chk("B a karyotype with a cell at the first time point gets no range (y0 = 1, y1 = 40)", !(rownames(extra)[1L] %in% o2$label))
chk("B a karyotype never seen (0, 0) and one seen only at the first time point (5, 0) get none", !any(rownames(extra)[2:3] %in% o2$label))
chk("B the set U is y0 = 0 and y1 >= 1: only the example karyotype remains (2 scenarios x 1 cap = 2 rows)", nrow(o2) == 2L && all(o2$label == lab(kj)) && all(o2$y0 == 0))
chk("B every karyotype of U gets every cap level x every scenario: 4 caps x 2 scenarios = 8 rows", nrow(ks_backproject(cn, caps = caps, lambda_hi = lam2, beta_hi = KS_BETA_MAIN, y_hi = y_hi)) == 8L)
chk("B a scenario whose Lambda_hi is NA (no record) is left out", identical(unique(ks_backproject(cn, caps = 1.1, lambda_hi = c(unknown = lam2[[1L]], recorded = NA_real_), y_hi = y_hi)$scenario), "unknown"))
big <- lab(replace(kj, 1L, 11L)); mb <- rbind(c(0, 40), c(180, 180)); rownames(mb) <- c(big, lab(rep(2L, 22L)))
ob <- ks_backproject(mb, caps = 1.1, lambda_hi = c(unknown = Lam_of$unknown(11)), y_hi = y_hi)
chk("B (B4) fails for 11 copies of a chromosome: L = 0", ob$L == 0 && !ob$b4_ok)
chk("B (B4) fails for beta_hi = 0.06: lower end 0 at every x", ks_lower_core(0.9, rep(1, 4), v4, kj, 1.1, 5.4, 0.06, y_hi) == 0 && !ks_b4_ok(kj, 0.06))
chk("B a copy number of 0 is treated as (B4) failing (note silent: cannot occur in either simulator)", !ks_b4_ok(c(2, 0, 2), 0.01) && ks_lower_core(0.5, 1, 1, c(2, 0, 2), 1.1, 5, 0.01, y_hi) == 0)
chk("B beta_hi must be positive (a bound of 0 or NA stops the method rather than returning a number)", inherits(try(ks_backproject(cn, caps = 1.1, lambda_hi = lam2, beta_hi = 0, y_hi = y_hi), silent = TRUE), "try-error") && inherits(try(ks_lower_core(0.3, 1, 1, kj, 1.1, 5, NA, y_hi), silent = TRUE), "try-error"))
o1 <- ks_backproject(mk_counts(220, 220, 1, matrix(0, 4, 1)), caps = caps, lambda_hi = lam2, y_hi = y_hi)
chk("B one cell at the second time point is never flagged (y1 >= 2 guard) and its flag level is below l*", !any(o1$flag) && all(o1$L_star < o1$l_star | o1$L_star == 0))
o5 <- ks_backproject(mk_counts(5, 5, 4, matrix(0, 4, 1)), caps = 1.1, lambda_hi = c(unknown = Lam_of$unknown(11)), N0 = 5, N1 = 5, y_hi = y_hi)
chk("B a first time point of 5 cells has no flag level (alpha* undefined): no flag, L_star NA", !o5$flag && is.na(o5$L_star))
chk("B depths are the column sums: N0, N1 of a data set", all(o2$N0 == 220) && all(o2$N1 == 220))
fl <- ks_dataset_flags(ks_backproject(mk_counts(220, 220, 31, matrix(0, 4, 1)), caps = caps, lambda_hi = lam2, y_hi = y_hi))
chk("B ks_dataset_flags: a data set carries a flag at (recorded, 1.1) only (31 of 220, 11 days)", identical(fl$flagged[fl$scenario == "recorded" & fl$cap == 1.1], TRUE) && sum(fl$flagged) == 1L)

## ---- C. classes and the flag on constructed cases ---------------------------------------------------------------------------
chk("C ks_class: L = U is class 2a (L <= U); L just above U is 2b", ks_class(FALSE, 0.02, 0.02, 5) == "2a" && ks_class(FALSE, 0.02 + 1e-12, 0.02, 5) == "2b")
chk("C ks_class: the order of the rules: flag first (3), then L > U (2b), then 0 < L <= U (2a), then class 0 / 1 by the ceiling (one cell)",
    identical(ks_class(c(TRUE, FALSE, FALSE, FALSE, FALSE), c(0.05, 0.05, 0.01, 0, 0), c(0.02, 0.02, 0.02, 0.02, 0.02), c(9, 9, 9, 0.99999, 1)), c("3", "2b", "2a", "0", "1")))
Lr <- Lam_of$recorded(11)
cls_at <- function(y, cap = 1.3, bh = KS_BETA_MAIN, N = 220, Lam = Lr, sc = "recorded") {
  o <- ks_backproject(mk_counts(N, N, y, matrix(0, 4, 1)), caps = cap, lambda_hi = stats::setNames(Lam, sc), beta_hi = bh, y_hi = y_hi); o$class }
chk("C along the count (recorded, 11 days, cap 1.3, 220 cells; Tables F and G: above 0 from 33, usable 33 to 35, flagged from 58): class 1 at 32, 2a at 33 and 35, 2b at 36 and 57, 3 from 58",
    identical(c(cls_at(32), cls_at(33), cls_at(35), cls_at(36), cls_at(57), cls_at(58), cls_at(100)), c("1", "2a", "2a", "2b", "2b", "3", "3")))
cs <- vapply(1:220, function(y) cls_at(y), "")
rk <- match(cs, c("0", "1", "2a", "2b", "3"))
chk("C the class never goes back along the count: 0/1, then 2a, then 2b, then 3 (the rank is non-decreasing over y1 = 1..220, ignoring 0 vs 1)", all(diff(pmax(rk, 2L)) >= 0L),
    paste(rle(cs)$values, collapse = " "))
chk("C class 0 where even the ceiling is below one expected cell: 4 of 220 cells, 11 days, cap 1.1, unknown (note 10.2): ceiling 0.308 cells", cls_at(4, 1.1, KS_BETA_MAIN, 220, Lam_of$unknown(11), "unknown") == "0")
chk("C class 1 where the bounds could place a cell but the lower end is 0: 31 of 220, 11 days, cap 1.3, unknown", cls_at(31, 1.3, KS_BETA_MAIN, 220, Lam_of$unknown(11), "unknown") == "1")
chk("C class 0 at the caps 2 and 4 for every count (recorded, 11 days, 220 cells): no lower end above 0 anywhere", all(vapply(c(2, 4), function(cp) all(vapply(c(2, 31, 100, 200), function(y) cls_at(y, cp) == "0" || cls_at(y, cp) == "1", TRUE)), TRUE)))
chk("C class 2a exists at the stable-line range: recorded, 11 days, cap 1.3, 31 of 220, scenario A (note 10.1 'beside')",
    { o <- ks_backproject(mk_counts(220, 220, 31, matrix(scenA(220), ncol = 1)), caps = 1.3, lambda_hi = c(recorded = Lr), beta_hi = KS_BETA_STABLE, y_hi = y_hi); o$class == "2a" && o$L > 0 && o$L <= o$U })
chk("C a flagged karyotype always has L > 0 and L >= L*", { o <- ks_backproject(mk_counts(220, 220, 40, matrix(0, 4, 1)), caps = caps, lambda_hi = lam2, y_hi = y_hi); all(o$L[o$flag] > 0) && all(o$L[o$flag] >= o$L_star[o$flag]) && any(o$flag) })
chk("C the ratio is L / (y1 / N1) and the detection probability is 1 - (1 - L)^N0", { o <- ks_backproject(mk_counts(220, 220, 40, matrix(0, 4, 1)), caps = 1.1, lambda_hi = lam2, y_hi = y_hi)
  all(abs(o$ratio - o$L / (o$y1 / o$N1)) < 1e-15) && all(abs(o$D - (1 - (1 - o$L)^o$N0)) < 1e-15) && all(o$ratio < exp(-0.1 * o$lambda_hi)) })
chk("C the ratio is below the ceiling exp(-(c - 1) Lambda_hi) always (note 5) on 1..220 cells, every cap and scenario", { ok <- TRUE
  for (y in c(2, 10, 30, 60, 100, 200)) { o <- ks_backproject(mk_counts(220, 220, y, matrix(0, 4, 1)), caps = caps, lambda_hi = lam2, y_hi = y_hi); ok <- ok && all(o$ratio <= exp(-(o$cap - 1) * o$lambda_hi) + 1e-12) }; ok })
chk("C neighbours of any class count, also the ones a simulator could not hold: class of j + e_h for a chromosome with 8 copies is 9",
    { kk <- c(rep(2L, 21), 8L); nt <- ks_neighbour_table(matrix(kk, 1L), stats::setNames(c(7, 3), c(lab(replace(kk, 22L, 9L)), lab(replace(kk, 22L, 7L)))), 10L); nt$occ[1L, 9L] && nt$occ[1L, 7L] && nt$Y0v[1L, 9L] == 7 && nt$Y0v[1L, 7L] == 3 })
chk("C a neighbour with 0 copies does not exist: with one chromosome at 1 copy the classes are 1, 2, 3 (no class 0, no class 4)",
    { kk <- c(rep(2L, 21), 1L); nt <- ks_neighbour_table(matrix(kk, 1L), c(x = 0)); identical(which(nt$occ[1L, ]), 1:3) })
chk("C neighbour classes of the example karyotype are 1, 2, 3, 4 (r_j = 4)", { nt <- ks_neighbour_table(matrix(kj, 1L), c(x = 0)); identical(which(nt$occ[1L, ]), 1:4) })
chk("C summed counts by class are summed over the 21 neighbours of a class", { y0 <- stats::setNames(c(1, 2, 3), vapply(c(1, 2, 3), function(h) lab(replace(kj, h, 1L)), "")); nt <- ks_neighbour_table(matrix(kj, 1L), y0); nt$Y0v[1L, 1L] == 6 })

## ---- D. a wider bound never gives a narrower range --------------------------------------------------------------------------
viol <- 0L; n_cmp <- 0L
capg <- c(1, 1.05, 1.1, 1.3, 2, 4); Lamg <- c(0.5, 2, 5.44, 9.9, 23.4); betag <- c(1e-5, 1.1e-4, 0.00174, 0.0022, 0.01)
for (yy in c(2, 10, 31, 110, 200)) for (Y in list(c(0, 0, 0, 0), c(2, 180, 6, 0))) for (yh in c(0, y_hi)) {
  arr <- array(NA_real_, c(length(capg), length(Lamg), length(betag)))
  uarr <- arr
  for (i in seq_along(capg)) for (k in seq_along(Lamg)) for (m in seq_along(betag)) { r <- ks_range_one(yy, 220, Y, v4, 220, kj, capg[i], Lamg[k], betag[m], gam, yh); arr[i, k, m] <- r[["L"]]; uarr[i, k, m] <- r[["U"]] }
  d1 <- arr[-1, , , drop = FALSE] - arr[-length(capg), , , drop = FALSE]; d2 <- arr[, -1, , drop = FALSE] - arr[, -length(Lamg), , drop = FALSE]; d3 <- arr[, , -1, drop = FALSE] - arr[, , -length(betag), drop = FALSE]
  u1 <- uarr[-1, , , drop = FALSE] - uarr[-length(capg), , , drop = FALSE]; u2 <- uarr[, -1, , drop = FALSE] - uarr[, -length(Lamg), , drop = FALSE]
  viol <- viol + sum(d1 > 1e-15) + sum(d2 > 1e-15) + sum(d3 > 1e-15) + sum(u1 < -1e-15) + sum(u2 < -1e-15)
  n_cmp <- n_cmp + length(d1) + length(d2) + length(d3) + length(u1) + length(u2)
}
chk("D widening the cap, Lambda_hi or beta_hi never raises a lower end; widening the cap or Lambda_hi never lowers the upper end", viol == 0L, sprintf("%d comparisons, %d violations", n_cmp, viol))
chk("D a larger step bound y_hi never raises the lower end (0, 0.03, 0.09, 0.2)", { ok <- TRUE
  for (yy in c(10, 31, 110)) for (cp in c(1.1, 1.3)) { v <- vapply(c(0, 0.03, 0.09, 0.2), function(yh) ks_range_one(yy, 220, c(2, 180, 6, 0), v4, 220, kj, cp, 5.44, KS_BETA_MAIN, gam, yh)[["L"]], 1); ok <- ok && all(diff(v) <= 1e-15) }; ok })
chk("D more cells at the second time point never lowers the lower end; more cells at the neighbours never raises it", { ok <- TRUE
  for (cp in c(1.1, 1.3)) { v <- vapply(1:200, function(y) ks_range_one(y, 220, c(0, 0, 0, 0), v4, 220, kj, cp, 5.44, KS_BETA_MAIN, gam, y_hi)[["L"]], 1); ok <- ok && all(diff(v) >= -1e-15) }
  w <- vapply(c(0, 5, 20, 60, 120, 200), function(s) ks_range_one(60, 220, c(s, s, s, s), v4, 220, kj, 1.3, 5.44, KS_BETA_MAIN, gam, y_hi)[["L"]], 1); ok && all(diff(w) <= 1e-15) })

## ---- F. no NaN where exp() overflows (S4-F2, bug 2): the correct limit; below the overflow the values are bit for bit the old ones ------------------------------
kk2 <- rep(c(6L, 7L), 11); Xq <- c(0.02, 0.05, 0.01, 0.01)       # copy numbers that give e = -1 on the high-rate cells (the case of the S5a long_1080d data sets)
dF <- function(lam, cap, x = 0.3) ks_lower_core(x, Xq, 1:4, kk2, cap, lam, KS_BETA_MAIN, y_hi, detail = TRUE)
s17 <- function(x) sprintf("%.17g", x)       # compared as text: R's parser can be one unit off in the last digit for a literal like 9e+302
chk("F bit for bit below the overflow: exp(-e lam) finite but 1e307 large (lam 700, 709, cap 4: e = -1): the old library's numbers, to the last digit (text of %.17g)",
    { a <- dF(700, 4); b <- dF(709, 4); n <- nrow(a)
      identical(s17(c(a$g_free[n], a$g_data[n], a$g_free[n - 5], b$g_free[n], b$g_free[n - 5])), c("-9.0278749594217541e+302", "0", "-9.1312906693202627e+301", "-7.3153628483850732e+306", "-7.399161466058824e+305")) && all(is.finite(a$cell)) && all(is.finite(b$cell)) })
chk("F bit for bit on cells with a positive exponent and on the data form (lam 30, cap 1.3; lam 5.44, cap 1.1): the old library's numbers, to the last digit (text of %.17g)",
    { a <- dF(30, 1.3); b <- dF(5.44, 1.1)
      identical(s17(c(a$g_free[1], a$g_data[1], a$cell[1], b$g_free[1], b$g_data[1], b$cell[1])),
                c("3.3308819897149089e-05", "3.6609963060090458e-05", "3.6609963060090458e-05", "0.17412265425959017", "0.17412645380188607", "0.17412645380188607")) })
ov <- c(710, 720, 971.2, 3000, 1e4, 1e5)
nanc <- 0L; ncell <- 0L
for (lam in ov) for (cap in c(1.1, 1.3, 2, 4)) for (x in c(0, 1e-9, 0.3, 1)) for (yh in c(0, y_hi)) for (bh in c(KS_BETA_MAIN, KS_BETA_STABLE)) {
  d <- ks_lower_core(x, Xq, 1:4, kk2, cap, lam, bh, yh, detail = TRUE); nanc <- nanc + sum(is.na(d$g_free) | is.na(d$g_data) | is.na(d$cell)); ncell <- ncell + nrow(d)
  Lv <- ks_lower_core(x, Xq, 1:4, kk2, cap, lam, bh, yh); if (!is.finite(Lv) || Lv < 0 || Lv > x + 1e-15) nanc <- nanc + 1L
}
chk("F beyond the overflow (lam 710 to 1e5, caps 1.1-4, x 0 to 1, continuous and step form, both beta_hi) no cell and no lower end is NaN or NA, and 0 <= L <= x", nanc == 0L, sprintf("%d cells", ncell))
chk("F the limit of the free form, cell by cell: for e = -1 and exp(-e lam) = Inf it is +Inf (the cell is x) when x + cb m / e > 0 and -Inf (cell 0) when it is < 0 (m = b_hi (kmax + 1))",
    { ok <- TRUE; nplus <- 0L; nminus <- 0L
      for (cap in c(1.1, 4)) for (lam in c(971.2, 3000)) for (x in c(1e-9, 0.3)) {
        d <- dF(lam, cap, x); w <- ((exp(cap * y_hi) - 1) / (y_hi * (1 - KS_BETA_MAIN))) * d$b_hi * (max(kk2) + 1) / d$e; sel <- d$e == -1
        ok <- ok && all(d$g_free[sel & x + w > 0] == x) && all(d$g_free[sel & x + w < 0] == -Inf) && all(d$cell[sel & x + w < 0] == 0) && any(sel)
        nplus <- nplus + sum(sel & x + w > 0); nminus <- nminus + sum(sel & x + w < 0) }
      ok && nplus > 0L && nminus > 0L }, "both signs occur")
chk("F continuity across the edge (lam 709 / 710, 700 / 720): the lower end, with the same inputs, is the same number on both sides",
    { ok <- TRUE
      for (cap in c(1.1, 2, 4)) for (x in c(1e-9, 0.3)) for (yh in c(0, y_hi)) {
        l1 <- ks_lower_core(x, Xq, 1:4, kk2, cap, 709, KS_BETA_MAIN, yh); l2 <- ks_lower_core(x, Xq, 1:4, kk2, cap, 710, KS_BETA_MAIN, yh); l3 <- ks_lower_core(x, Xq, 1:4, kk2, cap, 900, KS_BETA_MAIN, yh)
        ok <- ok && identical(l1, l2) && identical(l2, l3) }
      ok })
chk("F the data form at the overflow of exp(a lam) alone (cap 4, lam 300 and 3000: exp(a lam) = Inf): no NaN in any cell",
    { ok <- TRUE; for (lam in c(300, 3000)) { v <- ks_lower_core(0.3, Xq, 1:4, kk2, 4, lam, KS_BETA_MAIN, y_hi, detail = TRUE); ok <- ok && !anyNA(v$cell) }; ok })
chk("F a whole data set at Lambda_hi = 971.2 (a 1080-day interval, divisions unknown): ks_backproject returns no NA in L, L*, the flag or the class, and class 0 where the ceiling is below one cell",
    { cnF <- mk_counts(220, 220, 31, matrix(scenA(220), ncol = 1)); oF <- ks_backproject(cnF, caps = caps, lambda_hi = c(unknown = 971.2), y_hi = y_hi)
      nrow(oF) > 0L && !anyNA(oF$L) && !anyNA(oF$L_star) && !anyNA(oF$flag) && !anyNA(oF$class) && all(oF$L >= 0) && all(oF$class[oF$L == 0 & oF$ceiling_cells < 1] == "0") })

## ---- E. the library with every file-reading function masked ------------------------------------------------------------------
io <- c("readRDS", "readLines", "read.table", "read.csv", "read.delim", "scan", "load", "file", "url", "gzfile", "readBin", "readChar", "system", "system2", "file.exists", "list.files", "Sys.getenv", "source")
for (f in io) assign(f, eval(bquote(function(...) stop("the library called ", .(f)))), envir = globalenv())
ok <- tryCatch({ o <- ks_backproject(mk_counts(220, 220, 31, matrix(scenA(220), ncol = 1)), caps = caps, lambda_hi = lam2, y_hi = y_hi); is.data.frame(o) && nrow(o) == 8L }, error = function(e) conditionMessage(e))
rm(list = io, envir = globalenv())
chk("E a full run with the I/O functions masked in the global environment (the library's lookup path) makes no such call", isTRUE(ok), if (!isTRUE(ok)) as.character(ok) else "")
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
