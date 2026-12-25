# Unit tests of R/kn_bias_lib.R on made-up populations (BIAS_ARM.md section 11: K6, C1 to C4, C7 to C9, and the digests of 5.1). Nothing is read but the study's R code.
#   Rscript R/tests/test_kn_bias_lib.R        (cwd: the study folder)
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
study <- normalizePath("."); stopifnot(file.exists(file.path(study, "R", "kn_bias_lib.R")))
source(file.path(study, "R", "kn_tables_lib.R"))     # kn_seed, kn_set_seed
source(file.path(study, "R", "kn_bias_lib.R"))
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
lab <- function(cn) paste(cn, collapse = ".")
Fl <- lab(rep(2, 22)); Gl <- lab(c(3, rep(2, 21))); Hl <- lab(c(rep(2, 21), 1))

# ---- K6 / C2: the six values of Appendix C, and the 32-bit trap ---------------------------------------------------------------
want <- c(`165001|F` = -1.646558225696, `165001|G` = -0.800707879091, `165001|H` = -0.808351781994,
          `165002|F` = -0.266908678771, `165002|G` = 0.962358809956, `165002|H` = 0.926342450234)
got <- c(kb_score(165001L, c(Fl, Gl, Hl)), kb_score(165002L, c(Fl, Gl, Hl)))
chk("K6 the six scores of Appendix C equal to 1e-12", all(abs(got - want) < 1e-12), sprintf("max diff %.2e", max(abs(got - want))))
v <- kb_hash32(c("bias_z|165001|", "bias_z|165002|")); 
chk("hash of a key above 2^31 is not NA (two halves of 4 hex digits)", !anyNA(kb_hash32(paste0("bias_z|165002|", Gl))) && kb_hash32(paste0("bias_z|165002|", Gl)) == 3573693258 && kb_hash32(paste0("bias_z|165001|", Fl)) == 213994346)
chk("the vectorised SHA-256 equals one call per text", { tx <- paste0("karst_next|bias_z|", 1:50, "|", Fl); identical(kb_sha256_text(tx), vapply(tx, digest::digest, "", algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)) })
chk("kn_seed reproduces two values of DEFINITION.md Example E", kn_seed("ls|160001|0|J") == 575436360L && kn_seed("ls|160001|0|comp|1") == 2008053222L)
chk("C2 a score is a pure function of base seed and label: order and set of the other labels do not matter", { a <- kb_score(165001L, c(Fl, Gl, Hl)); b <- kb_score(165001L, c(Hl, Fl)); identical(a[c(3, 1)], b[c(1, 2)][c(1, 2)]) && a[1] == kb_score(165001L, Fl) })
chk("C2 the bound |z| <= 6.34", abs(stats::qnorm((0 + 0.5) / 2^32)) < 6.34 && abs(stats::qnorm((2^32 - 1 + 0.5) / 2^32)) < 6.34)
chk("C2 labels match ^[0-9]+([.][0-9]+){21}$", all(grepl("^[0-9]+([.][0-9]+){21}$", c(Fl, Gl, Hl))))

# ---- digests (5.1) ------------------------------------------------------------------------------------------------------------------
chk("digest of the empty set", kb_cells_md5(NULL) == "d41d8cd98f00b204e9800998ecf8427e" && kb_cells_md5(numeric(0)) == "d41d8cd98f00b204e9800998ecf8427e" && kb_cells_md5(stats::setNames(c(0, 0), c("a", "b"))) == "d41d8cd98f00b204e9800998ecf8427e")
chk("digest of the worked example (200 cells of F and 20 of G)", kb_cells_md5(stats::setNames(c(20, 200), c(Gl, Fl))) == "0b670082d896808dce21dc0f4c7e7a0c", kb_cells_text(stats::setNames(c(20, 200), c(Gl, Fl))))
chk("digest: radix order, integer text, zeros dropped, count 100000 has no exponent", kb_cells_text(c(b = 100000, a = 2, c = 0)) == "a:2;b:100000")

chk("kb_sum: a million shares sum to within 1e-14 of a Neumaier-compensated reference (a plain sum can be off by 1e-12 where long double is no wider than double)", {
  set.seed(3); v <- stats::rexp(1e6); neu <- function(x) { s <- 0; cc <- 0; for (xi in x) { t <- s + xi; cc <- cc + if (abs(s) >= abs(xi)) (s - t) + xi else (xi - t) + s; s <- t }; s + cc }
  ref <- neu(v); abs(kb_sum(v) - ref) < 1e-14 * ref && kb_sum(1:5 / 15) == sum(1:5 / 15) }, sprintf("plain sum error %.1e", { set.seed(3); v <- stats::rexp(1e6); abs(sum(v) - kb_sum(v)) }))
# ---- made-up populations --------------------------------------------------------------------------------------------------------------
mklab <- function(i) { cn <- rep(2L, 22L); k <- (i - 1L) %% 22L + 1L; cn[k] <- cn[k] + 1L + (i - 1L) %/% 22L; lab(cn) }
mkpop <- function(n, shares) { stopifnot(length(shares) <= n); labs <- vapply(seq_len(n), mklab, ""); x <- numeric(n); x[seq_along(shares)] <- shares; x[-seq_along(shares)] <- (1 - sum(shares)) / (n - length(shares)); stats::setNames(x, labs) }
# 10 karyotypes: shares for C7 (counts large so that the snapshot is an exact multiple)
shares10 <- c(0.40, 0.20, 0.15, 0.10, 0.06, 0.04, 0.02, 0.015, 0.01, 0.005)
c10 <- stats::setNames(round(shares10 * 1e6), vapply(1:10, mklab, ""))
S <- 165001L; dep <- c(65L, 220L, 640L)
# ---- C1: with every weight 1 and the fair keys the bias path returns the fair cells, bit for bit -------------------------------------------------
c0 <- stats::setNames(round(runif(300, 1, 50)), vapply(1:300, mklab, "")); set.seed(1)
fair <- local({
  t <- list(population_id = "popX"); D3 <- 640L; depths <- dep
  pop <- list(snapshots = list("60" = c0), missing_days = numeric(0))
  # draw_full and draw_depth of R/kn_dataset_task.R, copied unchanged
  draw_full <- function(day) {
    p <- pop$snapshots[[format(day, scientific = FALSE, trim = TRUE)]]
    if (is.null(p) && !(day %in% pop$missing_days))
      stop("DEFECT: the population has no snapshot on day ", day, ", which the table lists as a record day (no_snapshot is not an extinction): ", t$population_id, call. = FALSE)
    if (is.null(p) || !length(p) || sum(p) <= 0) return(list(status = "extinct", counts = NULL))
    kn_set_seed(sprintf("obs|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(D3)))
    x <- stats::rmultinom(1L, D3, p / sum(p))[, 1L]
    names(x) <- names(p)
    x <- x[x > 0]
    list(status = "ok", counts = x[order(names(x))])
  }
  draw_depth <- function(full, day, depth) {
    if (is.null(full$counts)) return(NULL)
    if (depth >= D3) return(full$counts)
    parent <- draw_depth(full, day, depths[which(depths > depth)[1L]])
    kn_set_seed(sprintf("obs_sub|%s|%s|%d", t$population_id, format(day, scientific = FALSE, trim = TRUE), as.integer(depth)))
    cells <- sample(rep(names(parent), parent), depth)
    x <- table(cells)
    stats::setNames(as.numeric(x), names(x))[order(names(x))]
  }
  f <- draw_full(60); lapply(stats::setNames(dep, dep), function(b) draw_depth(f, 60, b))
})
w1 <- rep(1, length(c0)); prob1 <- (c0 * w1) / sum(c0 * w1)
bf <- kb_draw_full(c0, prob1, 640L, "popX", 60, "obs", NULL)
bias1 <- lapply(stats::setNames(dep, dep), function(b) kb_draw_depth(bf, 60, b, dep, 640L, "popX", "obs_sub", NULL))
chk("C1 all weights 1 + fair keys: the bias path returns the fair cells at 640, 220 and 65, bit for bit", identical(bias1, fair))

# ---- C3 / C4 / C9 on kb_make_bias ---------------------------------------------------------------------------------------------------
pop0 <- c10; pop1 <- stats::setNames(round(c(0.30, 0.18, 0.05, 0.22, 0.05, 0.05, 0.04, 0.03, 0.02, 0.06) * 1e6), names(c10))
col2 <- local({ kn_set_seed("test|col2"); x <- stats::rmultinom(1L, 220L, pop1 / sum(pop1))[, 1L]; names(x) <- names(pop1); x[x > 0] })
for (lv in c("s0p5", "s1", "s2", "miss")) {
  r <- kb_make_bias(pop0, pop1, col2, lv, S, "popY", 60, 220L, dep)
  b <- r$bias; lab_ <- b$labels
  chk(paste0("C3/C4 ", lv, ": status built"), identical(r$status, "built"), b$status)
  chk(paste0("C3 ", lv, ": q sums to 1 (stored + rest) within 1e-12; p and x too"), abs(sum(lab_$q_t0) + b$rest$q - 1) < 1e-12 && abs(sum(lab_$p_t0) + b$rest$p - 1) < 1e-12 && abs(sum(lab_$x_t1) + b$rest$x - 1) < 1e-12)
  p <- pop0 / sum(pop0); w <- if (lv == "miss") ifelse(names(p) == b$missed$label, 0, 1) else exp(KB$levels$sigma[KB$levels$level == lv] * kb_score(S, names(p)))
  chk(paste0("C3 ", lv, ": q equals p w / W"), max(abs(lab_$q_t0[match(names(p), lab_$label)] - p * w / sum(p * w))) < 1e-12 && abs(b$mean_weight - sum(p * w)) < 1e-12)
  fd <- b$first_draws
  chk(paste0("C4 ", lv, ": the biased cells total 65, 220 and 640"), identical(vapply(fd, sum, 1), c(`65` = 65, `220` = 220, `640` = 640)))
  nest <- all(vapply(names(fd[["65"]]), function(k) fd[["65"]][k] <= fd[["220"]][k] && fd[["220"]][k] <= fd[["640"]][k], TRUE)) && all(names(fd[["65"]]) %in% names(fd[["220"]])) && all(names(fd[["220"]]) %in% names(fd[["640"]]))
  chk(paste0("C4 ", lv, ": each count does not fall from 65 to 220 to 640"), nest)
  # C9
  a2 <- with(lab_, p_t0 >= b$p_det & q_t0 <= b$q_hid & x_t1 >= b$p_det)
  aw <- with(lab_, p_t0 >= b$p_det & (1 - (1 - q_t0)^220) <= 0.5 & x_t1 >= b$p_det)
  chk(paste0("C9 ", lv, ": affected and affected_wide equal conditions a, b, c recomputed"), identical(lab_$affected, a2) && identical(lab_$affected_wide, aw) && b$n_affected == sum(a2) && b$n_affected_wide == sum(aw))
  stored_rule <- all(lab_$p_t0 >= 0.05 / 640 | lab_$q_t0 >= 0.05 / 640 | lab_$x_t1 >= 0.05 / 640 | lab_$count_t0 > 0 | lab_$count_t1 > 0)
  chk(paste0("C9 ", lv, ": every stored karyotype follows the stored-set rule"), stored_rule)
  chk(paste0("C9 ", lv, ": count columns are the data set's columns"), sum(lab_$count_t0) == 220 && sum(lab_$count_t1) == 220)
  if (lv == "miss") {
    chk("C9 miss: exactly one affected karyotype and it is k*", b$n_affected == 1L && identical(lab_$label[lab_$affected], b$missed$label))
    chk("C3 miss: the karyotype with weight 0 has no cell at any depth", all(vapply(fd, function(v) !(b$missed$label %in% names(v)), TRUE)) && lab_$weight[lab_$label == b$missed$label] == 0 && lab_$q_t0[lab_$label == b$missed$label] == 0)
  }
}
# a built strength level of a population with many labels: the rest is summarised
big <- stats::setNames(rep(1, 4000), vapply(1:4000, mklab, "")); big[1] <- 4e6
rb <- kb_make_bias(big, big, col2 = NULL, "s1", S, "popB", 60, 220L, dep)
chk("stored set of a many-label population is small and the rest is counted", rb$status == "built" && nrow(rb$bias$labels) < 1000 && rb$bias$rest$n + nrow(rb$bias$labels) == 4000L)

# ---- C8: the missed-karyotype rule on hand-made cases ---------------------------------------------------------------------------------
cs <- function(shares, labs = names(shares)) stats::setNames(shares, labs)
D <- 220L; pdet <- kb_p_det(D)
chk("p_det(220) = 0.0135247", abs(pdet - 0.0135247) < 1e-7, sprintf("%.7f", pdet)); chk("q_hid(220) = 0.000233124", abs(kb_q_hid(220) - 0.000233124) < 1e-9); chk("q_wide(220) = 0.00314571", abs(kb_q_wide(220) - 0.00314571) < 1e-8)
p <- cs(c(F = 0.50, A = 0.10, B = 0.05, C = 0.30, E = 0.0100, Gz = 0.04))      # C above 0.20; E below p_det
x <- cs(c(F = 0.30, A = 0.15, B = 0.30, C = 0.10, E = 0.2, Gz = 0.0100))        # Gz: x below p_det
m <- kb_missed(p, x, D)
chk("C8 the largest rise wins; modal, a share above 0.20, a share below p_det at T0 or at T1 are out", identical(m$k_star, "B") && identical(sort(m$candidates$label), c("A", "B")), paste(m$candidates$label, collapse = ","))
m <- kb_missed(cs(c(F = 0.15, A = 0.0625, B = 0.1875, Cc = 0.2, Dd = 0.4)), cs(c(F = 0.5, A = 0.125, B = 0.125, Cc = 0.2, Dd = 0.05)), D)
chk("C8 the modal karyotype is never taken even when it rises most (share limit above the modal, Dd modal and above 0.20)", !("Dd" %in% m$candidates$label))
pt <- cs(c(F = 0.5, A = 0.0625, B = 0.125, B2 = 0.125, Dd = 0.1875)); xt <- cs(c(F = 0.3125, A = 0.125, B = 0.1875, B2 = 0.1875, Dd = 0.1875))
mt <- kb_missed(pt, xt, D)    # A: delta .0625, x .125; B and B2: delta .0625, x .1875 -> the larger x, then the smallest label; Dd: delta 0
chk("C8 a tie goes to the larger x, then the smallest label", identical(mt$k_star, "B") && identical(mt$candidates$label[1:4], c("B", "B2", "A", "Dd")), paste(mt$candidates$label, collapse = ","))
chk("C8 a negative rise is allowed (the candidate that falls is still missed)", identical(kb_missed(cs(c(F = 0.8, A = 0.15, B = 0.05)), cs(c(F = 0.9, A = 0.06, B = 0.04)), D)$k_star, "B") && identical(kb_missed(cs(c(F = 0.8, A = 0.2)), cs(c(F = 0.9, A = 0.1)), D)$k_star, "A"))
chk("C8 the modal tie goes to the smallest label", identical(kb_missed(cs(c(B = 0.4, A = 0.4, C = 0.2)), cs(c(B = 0.4, A = 0.4, C = 0.2)), D)$modal, "A"))
pn <- stats::setNames(c(0.99, 0.0001, 0.0099), vapply(1:3, mklab, "")); rn <- kb_make_bias(round(pn * 1e6), round(pn * 1e6), NULL, "miss", S, "popN", 60, 220L, dep)
chk("C8 no candidate: status no_candidate, no first draws, no threshold relaxed", rn$status == "no_candidate" && is.null(rn$first) && rn$bias$n_candidates == 0L)
re <- kb_make_bias(NULL, pop1, col2, "s1", S, "popE", 60, 220L, dep); re2 <- kb_make_bias(pop0, numeric(0), NULL, "miss", S, "popE", 60, 220L, dep)
chk("status extinct comes first, whatever the level", re$status == "extinct" && re2$status == "extinct")

# ---- C7: distribution (10 karyotypes, 2,000 draws, test-only keys) ------------------------------------------------------------------------
p10 <- c10 / sum(c10); w10 <- exp(1 * kb_score(S, names(c10))); q10 <- p10 * w10 / sum(p10 * w10); prob10 <- (c10 * w10) / sum(c10 * w10)
nd <- 2000L; tot <- lapply(list(`640` = 640L, `220` = 220L, `65` = 65L), function(b) matrix(0, nd, 10, dimnames = list(NULL, names(c10))))
for (i in seq_len(nd)) {
  f <- kb_draw_full(c10, prob10, 640L, "testpop", i, "test_bias", "s1")
  for (b in c(640L, 220L, 65L)) { y <- kb_draw_depth(f, i, b, dep, 640L, "testpop", "test_bias_sub", "s1"); tot[[as.character(b)]][i, names(y)] <- y }
}
for (b in c(640L, 220L, 65L)) {
  m <- tot[[as.character(b)]]; e <- b * q10; se <- sqrt(b * q10 * (1 - q10) / nd)
  z <- (colMeans(m) - e) / se
  ct <- colSums(m); ex <- nd * b * q10; X2 <- sum((ct - ex)^2 / ex); pv <- stats::pchisq(X2, 9L, lower.tail = FALSE)
  chk(sprintf("C7 depth %d: each mean count within 4 SE of the expectation; chi-square p not below 0.001", b), all(abs(z) < 4) && pv >= 0.001, sprintf("max |z| %.2f, p %.3f", max(abs(z)), pv))
}
n <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - n, nrow(res))); if (n) quit(status = 1L)
