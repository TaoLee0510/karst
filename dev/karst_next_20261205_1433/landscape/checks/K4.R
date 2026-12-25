# K4 (PLAN.md 7.4): with effect 1 the driver layer changes nothing; a favoured step multiplies fitness
# by exactly the effect; a context driver is inactive outside its patch. Also: isolated events.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
k0 <- rep(2L, 22L)
walk <- function(n, seed, force = NULL) {
  set.seed(seed)
  K <- matrix(2L, n, 22L)
  t <- sample.int(25L, n, replace = TRUE) - 1L
  for (s in 1:24) { a <- which(t >= s); ch <- sample.int(22L, length(a), replace = TRUE)
    nw <- K[cbind(a, ch)] + sample(c(-1L, 1L), length(a), replace = TRUE); nw[nw < 1L | nw > 8L] <- K[cbind(a, ch)][nw < 1L | nw > 8L]; K[cbind(a, ch)] <- nw }
  if (!is.null(force)) { pick <- sample.int(n, n %/% 2L); K[pick, force$chr] <- 2L + force$dir }
  K
}
S <- 165500L
bgs <- list(patchy = kn_landscape(kn_spec_mixture(J = 3, patch = 4, boundary = "gradual"), S), control = kn_control_grf(S, 0.8))
for (bn in names(bgs)) {
  bg <- bgs[[bn]]
  d <- kn_driver(bg, S, "chromosome", 2)
  K <- walk(20000L, 3L, list(chr = d$drv_chr, dir = d$drv_dir))
  fb <- rv_fitness(bg, K, 0L)
  # effect 1 changes nothing: every kind, two events, isolated
  for (kinds in list("chromosome", "context", c("chromosome", "context"), character(0))) for (iso in c(FALSE, TRUE)) {
    v <- kn_driver(bg, S, kinds, 1, iso = iso)
    kn_check(sprintf("K4 %s: effect 1 changes nothing (kinds: %s; isolated: %s)", bn, paste(kinds, collapse = "+"), iso),
             identical(rv_fitness(v, K, 0L), fb) && identical(rv_fitness(v, K, 1L), rv_fitness(bg, K, 1L)))
  }
  # a favoured step multiplies fitness by exactly the effect, others unchanged
  for (m in c(1.3, 2)) {
    v <- kn_driver(bg, S, "chromosome", m)
    fav <- v$drv_dir * (K[, v$drv_chr] - 2L) >= 1L
    f <- rv_fitness(v, K, 0L); p <- rv_landscape_parts(v, K)
    kn_check(sprintf("K4 %s: chromosome event x%s: favoured f_D = f x m exactly (one product), others unchanged", bn, m),
             identical(f[fav], fb[fav] * m) && identical(f[!fav], fb[!fav]) && identical(as.logical(p$active[, 1]), fav) && identical(p$multiplier[fav], rep(m, sum(fav))) &&
               identical(p$background, fb), sprintf("%d favoured of %d", sum(fav), length(fav)))
    kn_check(sprintf("K4 %s: chromosome event x%s keeps the sign of f", bn, m), identical(f <= 0, fb <= 0))
  }
  # context event: inactive outside its patch
  for (m in c(1.3, 2)) {
    v <- kn_driver(bg, S, "context", m)
    fav <- v$drv_dir * (K[, v$drv_chr] - 2L) >= 1L
    f <- rv_fitness(v, K, 0L)
    if (bn == "patchy") {
      dom <- rv_landscape_parts(bg, K)$dominant; q0 <- rv_landscape_parts(bg, matrix(k0, 1L))$dominant
      inside <- dom == q0
    } else {
      cen <- v$ctx_centroids
      z <- function(cn) apply(K, 1L, function(k) sum(sin(sqrt(colSums((t(cn) - k)^2)) / v$ctx_lambda)) / sqrt(5))
      q <- ifelse(z(cen[[1]]) >= z(cen[[2]]), 1L, 2L); inside <- q == 2L - 0L * 1L
      zk0 <- c(sum(sin(sqrt(colSums((t(cen[[1]]) - k0)^2)) / v$ctx_lambda)), sum(sin(sqrt(colSums((t(cen[[2]]) - k0)^2)) / v$ctx_lambda)))
      inside <- q == ifelse(zk0[1] >= zk0[2], 1L, 2L)
    }
    kn_check(sprintf("K4 %s: context event x%s inactive outside the founder's patch, exactly f x m inside", bn, m),
             identical(f[fav & !inside], fb[fav & !inside]) && identical(f[fav & inside], fb[fav & inside] * m) && identical(f[!fav], fb[!fav]) &&
               sum(fav & inside) > 100 && sum(fav & !inside) > 100, sprintf("favoured: %d inside, %d outside", sum(fav & inside), sum(fav & !inside)))
  }
  # two events: the product in the order of the events
  v <- kn_driver(bg, S, c("chromosome", "context"), c(2, 1.3))
  p <- rv_landscape_parts(v, K); f <- rv_fitness(v, K, 0L)
  expect <- fb * p$multiplier
  mult_ok <- all(p$multiplier %in% c(1, 2, 1.3, 2 * 1.3))
  kn_check(sprintf("K4 %s: two events (x2 chromosome, x1.3 context): f_D = f x (product of the active multipliers)", bn),
           identical(f, expect) && mult_ok, sprintf("multipliers seen: %s", paste(sort(unique(p$multiplier)), collapse = " ")))
  # isolated karyotypes
  v <- kn_driver(bg, S, character(0), 2, iso = TRUE)
  Kd <- unique(rbind(walk(60000L, 4L), matrix(k0, 1L)))
  p <- rv_landscape_parts(v, Kd); fd <- rv_fitness(v, Kd, 0L); fbd <- rv_fitness(bg, Kd, 0L)
  isfound <- apply(Kd, 1L, function(k) all(k == k0))
  aff <- p$multiplier != 1
  nd <- nrow(Kd)
  se <- sqrt(0.005 * 0.995 / nd)
  kn_check(sprintf("K4 %s: isolated karyotypes: founder never affected; multipliers 1, m or 1/m; share near pi = 0.005; both signs; sign of f kept", bn),
           !aff[isfound] && all(p$multiplier %in% c(1, 2, 0.5)) && abs(mean(aff) - 0.005) < 4 * se && sum(p$multiplier == 2) > 20 && sum(p$multiplier == 0.5) > 20 &&
             identical(fd, fbd * p$multiplier) && identical(fd <= 0, fbd <= 0) && identical(p$isolated, ifelse(p$multiplier == 2, 1L, ifelse(p$multiplier == 0.5, -1L, 0L))),
           sprintf("%d distinct karyotypes; affected share %.5f (SE %.5f); +: %d, -: %d", nd, mean(aff), se, sum(p$multiplier == 2), sum(p$multiplier == 0.5)))
}
# the driver layer's viability is the background's
bgD <- kn_landscape(kn_spec_mixture(components = c("D:weak@0.8", "D:strong@0.8"), patch = 4), S)
vD <- kn_driver(bgD, S, "chromosome", 2)
Kv <- walk(5000L, 6L)
kn_check("K4 the driver layer keeps the background's viability rule (min_cn, max_cn)", identical(rv_viable(vD, Kv), rv_viable(bgD, Kv)) && !all(rv_viable(vD, Kv)))
kn_check("K4 an event never uses a chromosome whose favoured state is not viable (D background)",
         { k <- k0; k[vD$drv_chr] <- 2L + vD$drv_dir; rv_viable(vD, matrix(k, 1L)) })
kn_write_results("K4")
