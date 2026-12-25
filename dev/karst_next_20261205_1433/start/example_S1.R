# example_S1.R, revision 2 (after the re-check of audit S2): every number of start/DEFINITION_START.md (step S1, package S).
# Revision 2 changes the class labels only (classes 0, 1, 2a, 2b, 3 of the note's 4.4); no formula and no other number.
#
# Run from anywhere:  Rscript start/example_S1.R
# It reads no file and writes no file. It prints the tables of the note.
# Base R and the package `digest` (seeds of the self-checks, as the study's kn_seed()). One process.
# Version 1 of this file is kept as log/S1_example_Ver1.R, revision 1 as log/S1_example_Ver2.R.

options(width = 170, digits = 6)

## ---------------------------------------------------------------------------------------------
## 1. The functions of the definition (note, sections 3 and 4)
## ---------------------------------------------------------------------------------------------

H_a <- function(a, L) if (abs(a) < 1e-12) L else (1 - exp(-a * L)) / a          # integral_0^L exp(-a t) dt
J_a <- function(a, L) if (abs(a) < 1e-12) L^2 / 2 else (L - H_a(a, L)) / a      # integral_0^L (L - t) exp(-a t) dt
I_a <- function(X, a, L) {                                                      # integral_0^L min(exp(-a t), X) dt
  X <- pmin(pmax(X, 0), 1)
  if (abs(a) < 1e-12) return(X * L)
  vapply(X, function(x) {
    if (x <= exp(-a * L)) return(x * L)
    x * (-log(x) / a) + (x - exp(-a * L)) / a
  }, numeric(1))
}
cp_lower <- function(y, N, level) ifelse(y <= 0, 0, qbeta(level, y, N - y + 1))
cp_upper <- function(y, N, level) ifelse(y >= N, 1, qbeta(1 - level, y + 1, N - y))
# Level of the flag: the root of 3 alpha / (1 - alpha^(1/N0)) = 0.05, searched on the log scale in [1e-12, 0.01]
alpha_star <- function(N0, fwer = 0.05) {
  exp(uniroot(function(la) 3 * exp(la) - fwer * (1 - exp(la / N0)), c(log(1e-12), log(0.01)), tol = 1e-14)$root)
}
# Single-daughter chromosome kernel, as chromosome_transition_probability() of src/karst_core.h
pij <- function(p, ch, beta) {
  d <- abs(p - ch)
  if (d > p) return(0)
  tot <- 0
  m <- d
  while (m <= p) {
    lost <- (m + p - ch) / 2
    if (lost >= 0 && lost <= m) tot <- tot + choose(p, m) * beta^m * (1 - beta)^(p - m) * 0.5^m * choose(m, lost)
    m <- m + 2
  }
  tot
}
# The fixed ladder of rates: 0, then 10^(-7 + k / 50). A cell is [b_lo, b_hi]; the last cell ends at beta_hi.
LADDER <- c(0, 10^(-7 + (0:300) / 50))        # up to 0.1
# log P(k -> k) on the ladder, k = 1..10 (rows), for P_jj(b) = product over the chromosomes of j
LOGSTAY <- t(vapply(1:10, function(k) log(vapply(LADDER, function(b) pij(k, k, b), numeric(1))), numeric(length(LADDER))))
rate_cells <- function(beta_hi) {
  idx <- which(LADDER < beta_hi)                 # includes the rate 0
  list(lo_idx = idx, lo = LADDER[idx], hi = c(LADDER[idx[-1]], beta_hi))
}
# P_jj(b) at any rates (used for printing only)
P_stay <- function(kvec, b) vapply(b, function(bb) prod(vapply(kvec, function(k) pij(k, k, bb), numeric(1))), numeric(1))

# The lower end for a later share x and neighbour shares Xv (true values or confidence limits).
#   kvec  copy numbers of j;  cap  c;  Lam  Lambda_hi;  beta_hi;  y_hi  largest clock of one step (0: continuous)
lower_core <- function(x, Xv, v, kvec, cap, Lam, beta_hi, y_hi = 0, detail = FALSE) {
  a <- cap - 1
  kmax <- max(kvec); k1 <- kmax + 1; kp <- kmax + 2; K <- sum(kvec)
  ok <- (K + k1) * beta_hi <= 2 && beta_hi * kp^2 <= 2 * k1 && kmax <= 10 && beta_hi <= 0.05   # condition (B4)
  if (!ok) return(if (detail) NULL else 0)
  cl <- rate_cells(beta_hi)
  s <- pmax(0, 2 * exp(colSums(LOGSTAY[kvec, cl$lo_idx, drop = FALSE])) - 1)
  if (y_hi > 0) {
    cb <- (exp(cap * y_hi) - 1) / (y_hi * (1 - beta_hi))
    e <- log1p((exp(cap * y_hi) - 1) * s) / y_hi - 1
  } else {
    cb <- cap
    e <- cap * s - 1
  }
  b <- cl$hi
  m <- b * k1
  # free form: no data
  Lfree <- ifelse(abs(e) < 1e-12, x - cb * m * Lam, x * exp(-e * Lam) - cb * m * (1 - exp(-e * Lam)) / e)
  Gfree <- pmin(x, Lfree)
  # data form
  lam2 <- 2 * b * k1 + 2 * (b * kp)^2
  eps2 <- (b * kp)^2 / 2
  q1 <- cb * b * sum(v * I_a(Xv, a, Lam))
  q2 <- cb^2 * b * k1 * lam2 * J_a(a, Lam) + cb * eps2 * H_a(a, Lam)
  Q <- pmin(q1 + q2, cb * b * k1 * H_a(a, Lam))
  d <- a - e
  D <- exp(e * Lam) + cb * b * k1 * exp(e * Lam) * ifelse(d < 1e-12, Lam, expm1(d * Lam) / pmax(d, 1e-300))
  Dbar <- pmin(exp(a * Lam), ifelse(cb * b * k1 <= d, pmax(1, D), Inf))
  Gdata <- pmax(0, x - exp(a * Lam) * Q) / Dbar
  cell <- pmax(Gfree, Gdata, 0)
  if (detail) return(data.frame(b_lo = cl$lo, b_hi = b, e = e, Gfree = Gfree, Gdata = Gdata, cell = cell))
  min(cell)
}

# The range of one karyotype j with no cell at the first time point.
range_j <- function(y1, N1, Y0v, v, N0, kvec, cap, Lam, beta_hi, level, y_hi = 0) {
  xL <- cp_lower(y1, N1, level)
  xU <- cp_upper(y1, N1, level)
  Uv <- cp_upper(Y0v, N0, level / length(v))
  L <- lower_core(xL, Uv, v, kvec, cap, Lam, beta_hi, y_hi)
  delta <- cap * max(0, 1 - 2 * (1 - beta_hi)^sum(kvec))
  udet <- 1 - level^(1 / N0)
  c(xL = xL, ceiling = exp(-(cap - 1) * Lam) * xL, L = L, U = min(udet, xU * exp((1 + delta) * Lam), 1), udet = udet)
}
gam <- 0.01                                   # level of the range's confidence limits
classify <- function(y1, N1, Y0v, v, N0, kvec, cap, Lam, beta_hi, y_hi = 0) {
  as <- alpha_star(N0)
  ls <- 1 - as^(1 / N0)
  r <- range_j(y1, N1, Y0v, v, N0, kvec, cap, Lam, beta_hi, gam, y_hi)
  s <- range_j(y1, N1, Y0v, v, N0, kvec, cap, Lam, beta_hi, as, y_hi)
  flag <- y1 >= 2 && s[["L"]] >= ls
  # classes (note 4.4): 3 flagged; 2b L > U, not flagged; 2a 0 < L <= U; 0 empty (L = 0 and the ceiling is below one
  # expected cell); 1 may have arisen (L = 0, ceiling of one cell or more)
  cls <- if (flag) "3 inconsistent" else if (r[["L"]] > r[["U"]]) "2b above detection limit, not flagged" else
    if (r[["L"]] > 0) "2a below detection" else if (N0 * r[["ceiling"]] < 1) "0 empty" else "1 may have arisen"
  data.frame(cap = cap, N0 = N0, y1 = y1, x_low = r[["xL"]], ceiling = r[["ceiling"]], L = r[["L"]], U = r[["U"]],
             cells = N0 * r[["L"]], ceiling_cells = N0 * r[["ceiling"]], D = 1 - (1 - r[["L"]])^N0, ratio = r[["L"]] / (y1 / N1),
             L_star = s[["L"]], l_star = ls, class = cls)
}
show <- function(x, digits = 3) print(format(x, digits = digits), row.names = FALSE)

## ---------------------------------------------------------------------------------------------
## 2. Constants (note, sections 2, 4, 6, 7)
## ---------------------------------------------------------------------------------------------
cat("\n== Table C1. Division ranges of the simulated system, two scenarios\n")
f_founder <- 0.459894905394435                 # design/DESIGN.md 7.2
r_ref <- log(1 + 0.1 * f_founder) / 0.1        # founder's rate per day
g_ref <- r_ref / log(2)                        # founder's divisions per day
g_hi <- 2 * g_ref
y_hi <- 0.1 * log(2) * g_hi                    # largest clock of one 0.1-day step
cat(sprintf("r_ref %.6f per day; g_ref %.5f divisions per day (one per %.4f days); g_lo %.5f; g_hi %.5f; y_hi %.6f\n",
            r_ref, g_ref, 1 / g_ref, g_ref / 2, g_hi, y_hi))
cat(sprintf("family K and S founder (f = 0.5): rate %.4f per day, %.1f%% above r_ref\n",
            log(1.05) / 0.1, 100 * (log(1.05) / 0.1 / r_ref - 1)))
Tgrid <- c(11, 26, 70)
Lam_U <- function(T) g_hi * T * log(2)                 # "divisions unknown": twice the founder's rate
Lam_R <- function(T, D_rec = g_ref * T) 1.1 * log(2) * D_rec   # "divisions recorded"; the tables take the founder's rate
Lam_of <- list(unknown = Lam_U, recorded = function(T) Lam_R(T))
show(data.frame(days = Tgrid, founder_divisions = g_ref * Tgrid, unknown_divisions_hi = g_hi * Tgrid, unknown_Lambda_hi = Lam_U(Tgrid),
                recorded_divisions_hi = 1.1 * g_ref * Tgrid, recorded_Lambda_hi = Lam_R(Tgrid)), 5)

caps <- c(1.1, 1.3, 2, 4)
cat("\n== Step constants for one 0.1-day step (y_hi above): production factor and own exponent at s = 2 P_jj - 1\n")
show(data.frame(cap = caps, c_bar_ABM_Karst = (exp(caps * y_hi) - 1) / y_hi, c_bar_ABM_alfak_used = (exp(caps * y_hi) - 1) / (y_hi * 0.99),
                e_bar_s0.9 = log1p((exp(caps * y_hi) - 1) * 0.9) / y_hi - 1, continuous_s0.9 = caps * 0.9 - 1,
                e_bar_s0.5 = log1p((exp(caps * y_hi) - 1) * 0.5) / y_hi - 1, continuous_s0.5 = caps * 0.5 - 1), 5)

cat("\n== Table C2. Levels and thresholds by depth\n")
depths <- c(65, 220, 640)
show(do.call(rbind, lapply(depths, function(N) {
  as <- alpha_star(N)
  data.frame(N0 = N, u_det = 1 - gam^(1 / N), cells_at_u_det = N * (1 - gam^(1 / N)), alpha_star = as,
             threshold_D = 1 - as, l_star = 1 - as^(1 / N), cells_at_l_star = N * (1 - as^(1 / N)),
             check_3a_over_l = 3 * as / (1 - as^(1 / N)), lower_of_one_cell = cp_lower(1, N, as))
})), 5)

beta_card <- 0.01      # cards/DESIGN_RANGES.tsv line 76, max (cell_line_cancer)
beta_stable <- 0.00174 # cards/DESIGN_RANGES.tsv line 77, max (cell_line_noncancer_or_stable)

## ---------------------------------------------------------------------------------------------
## 3. What the closed form neglects (note, section 1)
## ---------------------------------------------------------------------------------------------
cat("\n== Table N. Neglected terms of the first-order closed form, kappa = 2, 44 neighbours, 44 copies\n")
rates <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)
show(do.call(rbind, lapply(names(rates), function(nm) do.call(rbind, lapply(Tgrid, function(T) {
  u <- rates[[nm]] * 2 * r_ref * T
  data.frame(rate = nm, beta = rates[[nm]], days = T, u = u, two_step = u / 2, reversion = 44 * u^2 / 2,
             loss = 2 * 44 * rates[[nm]] * r_ref * T)
})))), 3)

## ---------------------------------------------------------------------------------------------
## 4. The example karyotype and what the bounds alone decide (note, sections 3.7 and 10)
## ---------------------------------------------------------------------------------------------
# j: diploid with three copies of one chromosome. 45 copies. Neighbour classes v = 1 (21), 2 (1), 3 (21), 4 (1).
kj <- c(rep(2, 21), 3)
v4 <- 1:4
cat("\n== P_jj and the own exponent of the example karyotype (continuous form), by rate\n")
bb <- c(0, 1e-4, 5e-4, 1e-3, 2.2e-3, 5e-3, 0.01)
pp <- P_stay(kj, bb)
show(data.frame(b = bb, P_jj = pp, s = 2 * pp - 1, e_cap1.1 = 1.1 * pmax(0, 2 * pp - 1) - 1, e_cap1.3 = 1.3 * pmax(0, 2 * pp - 1) - 1,
                e_cap2 = 2 * pmax(0, 2 * pp - 1) - 1, stationary_share_cap1.1 = ifelse(1.1 * pmax(0, 2 * pp - 1) < 1, 1.1 * bb * 4 / (1 - 1.1 * pmax(0, 2 * pp - 1)), NA)), 4)

# data-free floor: the smallest later share with a lower end above 0 when nothing is known of the neighbours
floor_free <- function(cap, Lam, bh) {
  f <- function(x) lower_core(x, rep(1, 4), v4, kj, cap, Lam, bh, y_hi)
  if (f(1) <= 0) return(NA_real_)
  lo <- 0; hi <- 1
  for (i in 1:40) { mid <- (lo + hi) / 2; if (f(mid) > 0) hi <- mid else lo <- mid }
  hi
}
cat("\n== Table B. Bounds only, both scenarios. fold = exp((c-1) Lambda_hi); ceiling = 1 / fold = the largest ratio\n")
cat("   L / later share that any valid bound can give; floor = the smallest later share with a lower end above 0\n")
cat("   when nothing is known of the neighbours (NA: none); cells_N = N x ceiling (expected cells at the ceiling for a later share of 1).\n")
tabB <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(caps, function(cap) {
  Lam <- Lam_of[[sc]](T)
  data.frame(scenario = sc, days = T, cap = cap, Lambda_hi = Lam, fold = exp((cap - 1) * Lam), ceiling = exp(-(cap - 1) * Lam),
             cells_65 = 65 * exp(-(cap - 1) * Lam), cells_220 = 220 * exp(-(cap - 1) * Lam), cells_640 = 640 * exp(-(cap - 1) * Lam),
             floor_main = floor_free(cap, Lam, beta_card), floor_stable = floor_free(cap, Lam, beta_stable))
}))))))
show(tabB, 3)

min_flag <- function(N, cap, Lam, bh) {
  as <- alpha_star(N)
  ls <- 1 - as^(1 / N)
  f <- function(y) range_j(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, as, y_hi)[["L"]] >= ls
  if (!f(N)) return(NA_integer_)
  lo <- 1; hi <- N                              # the lower end rises with the count; one cell is never flagged
  while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (f(mid)) hi <- mid else lo <- mid }
  as.integer(hi)
}
min_pos <- function(N, cap, Lam, bh) {
  f <- function(y) range_j(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, gam, y_hi)[["L"]] > 0
  if (!f(N)) return(NA_integer_)
  if (f(1)) return(1L)
  lo <- 1; hi <- N
  while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (f(mid)) hi <- mid else lo <- mid }
  as.integer(hi)
}
cat("\n== Table F. Smallest count at the second time point with a lower end above 0 (pos_N) and smallest flagged count (flag_N).\n")
cat("   No neighbour seen at first; the example karyotype; equal depths. NA: no count up to N.\n")
tabF <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(c(beta_card, beta_stable), function(bh)
  do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(caps, function(cap) {
    Lam <- Lam_of[[sc]](T)
    data.frame(scenario = sc, beta_hi = bh, days = T, cap = cap,
               pos_65 = min_pos(65, cap, Lam, bh), pos_220 = min_pos(220, cap, Lam, bh), pos_640 = min_pos(640, cap, Lam, bh),
               flag_65 = min_flag(65, cap, Lam, bh), flag_220 = min_flag(220, cap, Lam, bh), flag_640 = min_flag(640, cap, Lam, bh))
  }))))))))
show(tabF)

cat("\n== Table G. Counts at the second time point (of N) for which the range is usable: 0 < L_j <= U_j (from - to; NA: none).\n")
cat("   Above `to` the lower end lies above the detection limit u_det: the range of one karyotype is empty. Main range, no neighbour seen.\n")
usable <- function(N, cap, Lam, bh) {
  p0 <- min_pos(N, cap, Lam, bh)
  if (is.na(p0)) return("NA")
  r <- function(y) range_j(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam, bh, gam, y_hi)
  if (r(p0)[["L"]] > r(p0)[["U"]]) return(sprintf("none (above 0 from %d)", p0))
  lo <- p0; hi <- N
  if (r(N)[["L"]] <= r(N)[["U"]]) return(sprintf("%d - %d", p0, N))
  while (hi - lo > 1) { mid <- (lo + hi) %/% 2; if (r(mid)[["L"]] <= r(mid)[["U"]]) lo <- mid else hi <- mid }
  sprintf("%d - %d", p0, lo)
}
tabG <- do.call(rbind, lapply(names(Lam_of), function(sc) do.call(rbind, lapply(Tgrid, function(T) do.call(rbind, lapply(c(1.1, 1.3), function(cap) {
  Lam <- Lam_of[[sc]](T)
  data.frame(scenario = sc, days = T, cap = cap, usable_65 = usable(65, cap, Lam, beta_card), usable_220 = usable(220, cap, Lam, beta_card),
             usable_640 = usable(640, cap, Lam, beta_card))
}))))))
show(tabG)

cat("\n== Table R. Tao's ratio (lower end / later share) is at most the ceiling. Largest cap at which it can reach 0.5:\n")
show(data.frame(days = Tgrid, unknown = 1 + log(2) / Lam_U(Tgrid), recorded = 1 + log(2) / Lam_R(Tgrid)), 4)

## ---------------------------------------------------------------------------------------------
## 5. Worked example on the frozen grid (note, section 10)
## ---------------------------------------------------------------------------------------------
y1_of <- c(`65` = 9, `220` = 31, `640` = 90)          # 14% of the cells at the second time point
scen <- list(
  A = function(N) round(c(2, 180, 6, 0) * N / 220),   # next to the modal karyotype (82% diploid at first)
  B = function(N) c(0, 0, 0, 0))                      # no neighbour seen at first
cat("\n== Pooled neighbour counts at the first time point, scenario A (classes v = 1..4)\n")
show(data.frame(N0 = depths, t(sapply(depths, function(N) scen$A(N)))))
example <- function(sc, bh, s, T) do.call(rbind, lapply(depths, function(N) do.call(rbind, lapply(caps, function(cap)
  cbind(days = T, classify(y1_of[[as.character(N)]], N, scen[[s]](N), v4, N, kj, cap, Lam_of[[sc]](T), bh, y_hi))))))
for (sc in names(Lam_of)) for (s in c("A", "B")) for (T in c(11, 26)) {
  cat(sprintf("\n== Table E. divisions %s, main range (beta_hi = 0.01), scenario %s, %d days\n", sc, s, T))
  show(example(sc, beta_card, s, T))
}
cat("\n== Table E, beside: stable-line range (beta_hi = 0.00174), 220 cells, 11 days, both scenarios of the divisions\n")
for (sc in names(Lam_of)) for (s in c("A", "B")) {
  cat(sprintf("   divisions %s, scenario %s\n", sc, s))
  show(do.call(rbind, lapply(caps, function(cap) classify(31, 220, scen[[s]](220), v4, 220, kj, cap, Lam_of[[sc]](11), beta_stable, y_hi))))
}

cat("\n== Where the minimum over the rate sits: 220 cells, 11 days, cap 1.1, divisions unknown, main range, scenario A\n")
det <- lower_core(cp_lower(31, 220, gam), cp_upper(scen$A(220), 220, gam / 4), v4, kj, 1.1, Lam_U(11), beta_card, y_hi, detail = TRUE)
show(det[c(1, 2, seq(52, nrow(det), by = 25), nrow(det)), ], 4)
cat(sprintf("   minimum %.6f in the cell ending at b = %.3g; ceiling %.6f\n", min(det$cell), det$b_hi[which.min(det$cell)],
            exp(-0.1 * Lam_U(11)) * cp_lower(31, 220, gam)))

cat("\n== Edge case 1: lower end 0. 220 cells, 26 days, cap 1.3, divisions unknown; and 4 of 220 cells, 11 days, cap 1.1, scenario A\n")
show(rbind(classify(31, 220, scen$A(220), v4, 220, kj, 1.3, Lam_U(26), beta_card, y_hi),
           classify(4, 220, scen$A(220), v4, 220, kj, 1.1, Lam_U(11), beta_card, y_hi)))
cat("   neighbours' upper limits at level 0.01 / 4, scenario A, 220 cells:\n")
print(round(cp_upper(scen$A(220), 220, gam / 4), 5))

cat("\n== Edge case 2: inconsistent with a fair first sample. 220 cells, 11 days, cap 1.1, no neighbour seen, main range\n")
for (sc in names(Lam_of)) {
  yf <- min_flag(220, 1.1, Lam_of[[sc]](11), beta_card)
  cat(sprintf("   divisions %s: smallest flagged count %d\n", sc, yf))
  show(rbind(classify(yf, 220, c(0, 0, 0, 0), v4, 220, kj, 1.1, Lam_of[[sc]](11), beta_card, y_hi),
             classify(yf - 1, 220, c(0, 0, 0, 0), v4, 220, kj, 1.1, Lam_of[[sc]](11), beta_card, y_hi)))
}

cat("\n== Table S. Sensitivity, not a rule. Divisions recorded (at the founder's rate, 10% margin), main range, no neighbour seen.\n")
cat("   Expected cells at the first time point at the lower end (N x L) for a later share of 5% / 15% / 40%; F = flagged.\n")
sens_cell <- function(N, cap, T, share) {
  y <- round(share * N)
  r <- classify(y, N, c(0, 0, 0, 0), v4, N, kj, cap, Lam_R(T), beta_card, y_hi)
  sprintf("%.1f%s", r$cells, if (r$class == "3 inconsistent") "F" else "")
}
for (N in c(220, 640)) {
  cat(sprintf("   depth %d\n", N))
  show(do.call(rbind, lapply(c(1.1, 1.3, 1.5, 2, 4), function(cap) {
    row <- sapply(c(3, 5, 7, 11, 26), function(T) paste(sapply(c(0.05, 0.15, 0.40), function(sh) sens_cell(N, cap, T, sh)), collapse = " / "))
    data.frame(cap = cap, d3 = row[1], d5 = row[2], d7 = row[3], d11 = row[4], d26 = row[5])
  })))
}

cat("\n== The rough example of PLAN_Ver4.md 17.2, recomputed with its own inputs (production neglected)\n")
rough <- function(T, cap) { f <- exp((cap - 1) * 0.9 * log(2) * T); c(days = T, cap = cap, fold = f, lower = 0.14 / f, cells = 500 * 0.14 / f) }
print(round(rbind(rough(10, 1.3), rough(10, 2), rough(30, 1.3)), 5))

## ---------------------------------------------------------------------------------------------
## 6. Checks of the definition (note, section 3.8)
## ---------------------------------------------------------------------------------------------
cat("\n== Check M. The lower end never rises when a bound is widened (cap, Lambda_hi, beta_hi), on a grid\n")
viol <- 0L
n_cmp <- 0L
capg <- c(1, 1.05, 1.1, 1.3, 2, 4)
Lamg <- c(0.5, 2, 5.44, 9.9, 23.4)
betag <- c(1e-5, 1.1e-4, 0.00174, 0.0022, 0.01)
for (yy in c(2, 10, 31, 110, 200)) for (Y in list(c(0, 0, 0, 0), c(2, 180, 6, 0))) for (yh in c(0, y_hi)) {
  arr <- array(NA_real_, c(length(capg), length(Lamg), length(betag)))
  for (i in seq_along(capg)) for (k in seq_along(Lamg)) for (m in seq_along(betag))
    arr[i, k, m] <- range_j(yy, 220, Y, v4, 220, kj, capg[i], Lamg[k], betag[m], gam, yh)[["L"]]
  d1 <- arr[-1, , , drop = FALSE] - arr[-length(capg), , , drop = FALSE]
  d2 <- arr[, -1, , drop = FALSE] - arr[, -length(Lamg), , drop = FALSE]
  d3 <- arr[, , -1, drop = FALSE] - arr[, , -length(betag), drop = FALSE]
  viol <- viol + sum(d1 > 1e-15) + sum(d2 > 1e-15) + sum(d3 > 1e-15)
  n_cmp <- n_cmp + length(d1) + length(d2) + length(d3)
}
cat(sprintf("comparisons %d, rises %d\n", n_cmp, viol))

cat("\n== Check P. Kernel: P(k -> k+-1) <= k b / 2, P(k -> k+-2) <= (k b)^2 / 4, and P(k -> k) falls as b rises (k = 1..10, b up to 0.05)\n")
okP <- TRUE
for (b in c(5e-5, 1e-4, 0.00174, 0.01, 0.03, 0.05)) for (cn in 1:10) {
  okP <- okP && pij(cn, cn + 1, b) <= cn * b / 2 && pij(cn, cn - 1, b) <= cn * b / 2 &&
    pij(cn, cn + 2, b) <= (cn * b)^2 / 4 && (cn < 2 || pij(cn, cn - 2, b) <= (cn * b)^2 / 4)
}
bfine <- seq(0, 0.05, length.out = 501)
for (cn in 1:10) okP <- okP && all(diff(vapply(bfine, function(b) pij(cn, cn, b), numeric(1))) < 0)
cat("all hold:", okP, "\n")

cat("\n== Check L. The closed rule over the clock is not above the two forms at any clock in (0, Lambda_hi] (one rate cell at a time)\n")
worstL <- Inf
for (cap in c(1.1, 1.3, 2)) for (LamH in c(5.44, 9.89, 23.4)) for (x in c(0.02, 0.09, 0.4)) for (bb1 in c(1e-4, 6e-4, 2e-3, 0.01)) {
  Uv <- c(0.045, 0.885, 0.074, 0.027)
  one <- function(Lam, closed) {       # the cell [bb1, bb1] alone, at clock Lam
    a <- cap - 1; k1 <- 4; kp <- 5
    e <- cap * max(0, 2 * P_stay(kj, bb1) - 1) - 1; m <- bb1 * k1
    Lf <- if (abs(e) < 1e-12) x - cap * m * Lam else x * exp(-e * Lam) - cap * m * (1 - exp(-e * Lam)) / e
    lam2 <- 2 * bb1 * k1 + 2 * (bb1 * kp)^2; eps2 <- (bb1 * kp)^2 / 2
    Q <- min(cap * bb1 * sum(v4 * I_a(Uv, a, Lam)) + cap^2 * bb1 * k1 * lam2 * J_a(a, Lam) + cap * eps2 * H_a(a, Lam), cap * bb1 * k1 * H_a(a, Lam))
    d <- a - e; D <- exp(e * Lam) + cap * bb1 * k1 * exp(e * Lam) * (if (d < 1e-12) Lam else expm1(d * Lam) / d)
    if (closed) max(min(x, Lf), max(0, x - exp(a * Lam) * Q) / min(exp(a * Lam), max(1, D)), 0)
    else max(Lf, (x - exp(a * Lam) * Q) / D, 0)
  }
  pts <- vapply(seq(LamH / 400, LamH, length.out = 400), one, numeric(1), closed = FALSE)
  worstL <- min(worstL, min(pts) - one(LamH, TRUE))
}
cat(sprintf("smallest (minimum over 400 clocks - closed rule): %.3e (not negative: the closed rule is a lower bound)\n", worstL))

kn_seed <- function(key) {                  # the study's rule (R/kn_tables_lib.R), copied
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
}
# One small system: 3 chromosomes, copy numbers 1 to 4 (64 karyotypes), exact kernel, daughters outside the box die.
#   form "cont": dn/dt = A n.  form "karst" / "alfak": the expected step of 0.1 day of each simulator.
exact_case <- function(key, beta, Tt, spread, sparse0, form = "cont") {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(kn_seed(key))
  K <- as.matrix(expand.grid(rep(list(1:4), 3)))
  n <- nrow(K)
  tab <- outer(0:5, 0:5, Vectorize(function(p, ch) pij(p, ch, beta)))
  P <- matrix(1, n, n)
  for (cc in 1:3) P <- P * tab[K[, cc] + 1, K[, cc] + 1]      # P[i, j]: a daughter of i is j
  f <- 0.45 * exp(rnorm(n, 0, spread))
  x0 <- if (sparse0) { z <- numeric(n); z[sample(n, 3)] <- c(0.9, 0.08, 0.02); z } else { z <- rexp(n)^3; z / sum(z) }
  nn <- x0
  cmax <- 0; ymax <- 0; Lam <- 0
  if (form == "cont") {
    A <- t(2 * P) %*% diag(f) - diag(f)
    h <- 0.01
    E <- diag(n); term <- diag(n)
    for (k in 1:20) { term <- term %*% (A * h) / k; E <- E + term }
    for (s in seq_len(round(Tt / h))) { cmax <- max(cmax, max(f) / (sum(A %*% nn) / sum(nn))); nn <- as.numeric(E %*% nn) }
    cmax <- max(cmax, max(f) / (sum(A %*% nn) / sum(nn)))
    Lam <- log(sum(nn))
  } else {
    dl <- 0.1
    loss <- if (form == "alfak") beta else 0
    S <- diag(n) + dl * (t(2 * P) %*% diag(f) - diag(f) - diag(loss * f))   # expected step
    rate <- log(1 + dl * f * (1 - loss)) / dl                              # true rates
    for (s in seq_len(round(Tt / dl))) {
      new <- as.numeric(S %*% nn)
      y <- log(sum(new) / sum(nn))
      cmax <- max(cmax, max(rate) * dl / y); ymax <- max(ymax, y); Lam <- Lam + y
      nn <- new
    }
  }
  xT <- nn / sum(nn)
  worst <- Inf; worst_pos <- Inf; n_pos <- 0L; best <- 0
  for (j in seq_len(n)) {
    par <- which(rowSums(abs(sweep(K, 2, K[j, ]))) == 1)
    kap <- vapply(par, function(i) K[i, which(K[i, ] != K[j, ])], numeric(1))
    v <- sort(unique(kap))
    Xv <- vapply(v, function(u) sum(x0[par[kap == u]]), numeric(1))
    bound <- lower_core(xT[j], Xv, v, K[j, ], cmax, Lam, beta, if (form == "cont") 0 else ymax)
    worst <- min(worst, x0[j] - bound)
    if (bound > 0) { n_pos <- n_pos + 1L; worst_pos <- min(worst_pos, x0[j] - bound); if (x0[j] > 0) best <- max(best, bound / x0[j]) }
  }
  data.frame(form = form, beta = beta, T = Tt, cap = cmax, Lambda = Lam, min_start_minus_bound = worst, min_pos = worst_pos,
             n_positive = n_pos, largest_bound_over_start = best)
}
cat("\n== Check X. The lower end against exact propagation of the mean dynamics, true shares, no sampling\n")
cat("   cap = the largest rate / population rate met on the path; Lambda = the realised ln growth; beta_hi = the true rate.\n")
cases <- expand.grid(s = 1:4, beta = c(1e-4, 0.002, 0.01, 0.03), Tt = c(3, 11, 26), spread = c(0.05, 0.3), sp = c(TRUE, FALSE),
                     form = c("cont", "karst", "alfak"), stringsAsFactors = FALSE)
chk <- do.call(rbind, lapply(seq_len(nrow(cases)), function(i) {
  z <- cases[i, ]
  exact_case(sprintf("S1r1|check|%d|%g|%g|%g|%d|%s", z$s, z$beta, z$Tt, z$spread, as.integer(z$sp), z$form), z$beta, z$Tt, z$spread, z$sp, z$form)
}))
for (fm in c("cont", "karst", "alfak")) {
  z <- chk[chk$form == fm, ]
  cat(sprintf("form %-5s: systems %d; karyotypes %d; systems with a start below the lower end: %d;\n            positive lower ends: %d; smallest (start - lower end) among them: %.3e; largest lower end / start: %.4f; cap %.3f to %.3f; Lambda %.2f to %.2f\n",
              fm, nrow(z), 64L * nrow(z), sum(z$min_start_minus_bound < -1e-12), sum(z$n_positive), min(z$min_pos),
              max(z$largest_bound_over_start), min(z$cap), max(z$cap), min(z$Lambda), max(z$Lambda)))
}
show(aggregate(cbind(n_positive, largest_bound_over_start) ~ beta + T + form, chk, function(z) round(max(z), 4)))

# A karyotype with many copies, where the loss is large: j and its neighbours only (a star), 22 chromosomes.
# States: j (45 copies), one neighbour per class, and a sink for everything else. Exact for the own term and the
# one-step returns; used to see the loss at work, at the cap with equality.
cat("\n== Check K. Large loss: the example karyotype alone at the cap (rate c times the rest), rest of the population at rate 1\n")
star <- function(b, cap, Lam, x0) {
  P <- P_stay(kj, b)
  # shares: j and 'rest'. j keeps daughters with probability P; a daughter of the rest is j with probability at most b * 4 / 2 (taken as that).
  h <- 1e-3; x <- x0
  for (s in seq_len(round(Lam / h))) {
    rbar <- cap * x * 1 + (1 - x)                       # all daughters viable; clock in units of the rest's rate
    dx <- (cap * (2 * P - 1) * x + (1 - x) * 2 * (b * 4 / 2)) / rbar - x
    x <- x + h * dx
  }
  x
}
kchk <- do.call(rbind, lapply(c(1e-4, 1e-3, 0.01), function(b) do.call(rbind, lapply(c(1.1, 1.3), function(cap) do.call(rbind, lapply(c(0, 0.02), function(x0) {
  Lam <- 9.89
  xT <- star(b, cap, Lam, x0)
  data.frame(b = b, cap = cap, start = x0, later = xT, lower_end = lower_core(xT, rep(1, 4), v4, kj, cap, Lam * 1.3, b, 0))
}))))))
show(kchk, 4)
cat("lower end never above the start:", all(kchk$lower_end <= kchk$start + 1e-9), "\n")
