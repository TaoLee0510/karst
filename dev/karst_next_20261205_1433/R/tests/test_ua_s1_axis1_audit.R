# test_ua_s1_axis1_audit.R -- copied from the auditor's check results_local/ua/audit_s1/B/base/R/tests/audit_b.R (UA_1.3sB, finding S7): items 1 to 6 worked out a second time on irregular made-up data.
# A new file; the only addition to the auditor's text is the exit status in the last line.
#   Rscript R/tests/test_ua_s1_axis1_audit.R     (writes nothing; exit 0 = no difference)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R")); library(digest)
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R", "kn_ua_axis1_lib.R")) source(file.path(KN_STUDY, "R", f))
ka4u_code_files <- function(mode = "units") character(0)
for (f in setdiff(unique(c(kax_deps("profile"), kax_deps("score"))), c("R/kn_boot_guard.R", "R/kn_guard.R"))) source(file.path(KN_STUDY, f))
nok <- 0L; options(error = function() { traceback(3); quit(status = 1) })
ck <- function(n, a, b, tol = 1e-10) { ok <- isTRUE(all.equal(unname(a), unname(b), tolerance = tol)); if (!ok) nok <<- nok + 1L; cat(if (ok) "same  " else "DIFF  ", n, if (!ok) paste(" mine", paste(format(a, digits = 8), collapse = ","), " code", paste(format(b, digits = 8), collapse = ",")), "\n") }
NC <- 9L
P <- function(k) as.integer(strsplit(k, ".", fixed = TRUE)[[1]]); L <- function(v) paste(v, collapse = ".")
nb1 <- function(k) { v <- P(k); unlist(lapply(seq_along(v), function(i) sapply(c(1L, -1L), function(d) { w <- v; w[i] <- w[i] + d; L(w) }))) }
mk <- function(seed, base, rate_id, dt) {
  set.seed(seed)
  M1 <- L(rep(2L, NC)); obs <- c(M1, sample(nb1(M1), 7)); far <- nb1(sample(nb1(M1), 1)); obs <- c(obs, sample(setdiff(far, obs), 4), L(c(4, 4, 3, rep(2, NC - 3))), L(c(1, 1, 1, rep(3, NC - 3))))
  obs <- unique(obs); n <- length(obs)
  c0 <- c(sample(150:300, 1), sample(0:12, n - 1, TRUE)); c1 <- c(sample(100:300, 1), sample(0:14, n - 1, TRUE)); z <- c0 + c1 == 0; c1[z] <- 1L
  cn <- cbind(c0, c1); dimnames(cn) <- list(obs, c("0", dt))
  sh <- pmax(c0 / sum(c0), c1 / sum(c1)); maj <- obs[sh >= .01 & c0 + c1 >= 3]
  mx <- max(sapply(obs, P)) + 1L
  dom <- unique(c(maj, Filter(function(k) all(P(k) >= 1 & P(k) <= mx), unlist(lapply(maj, nb1)))))
  s1 <- setdiff(unique(unlist(lapply(obs, nb1))), obs); s1 <- s1[sapply(s1, function(k) all(P(k) >= 0))]
  part <- sample(s1, round(length(s1) * .15)); s1b <- setdiff(s1, part)
  s2 <- setdiff(sample(unique(unlist(lapply(sample(s1b, 10), nb1))), 30), c(obs, s1)); s2 <- s2[sapply(s2, function(k) all(P(k) >= 0))]
  k <- c(obs, s1b, s2, part); N <- length(k)
  nd <- data.frame(karyotype = k, distance = rep(c(0L, 1L, 2L, 1L), c(n, length(s1b), length(s2), length(part))), count_t0 = c(c0, rep(0, N - n)), count_t1 = c(c1, rep(0, N - n)),
                   in_benchmark = rep(c(TRUE, FALSE), c(N - length(part), length(part))), stringsAsFactors = FALSE)
  nd$partner <- !nd$in_benchmark
  nd$rate <- 0.4 + round(rnorm(N, 0, .02) + ifelse(runif(N) < .25, rnorm(N, 0, .12), 0), 4); nd$rate[sample(N, 4)] <- NA
  nd$fitness <- nd$rate * 1.07; nd$multiplier <- sample(c(1, 1.3), N, TRUE, c(.7, .3)); nd$dominant <- NA_integer_
  pk <- k[k %in% dom | runif(N) < .3]; pr <- data.frame(karyotype = pk, fitness = nd$rate[match(pk, k)] * .5 + rnorm(length(pk), 0, .04), stringsAsFactors = FALSE)
  pr$fitness[is.na(pr$fitness)] <- .01; pr$fitness[sample(nrow(pr), 2)] <- NA
  mapk <- sample(dom, round(length(dom) * .6))
  list(id = paste0("d", seed), base = base, rate_id = rate_id, dt = dt, counts = cn, nodes = nd, pred = pr, dom = dom, maj = maj, map = mapk)
}
# ---- my own item functions, from the spec only
mine <- function(x) {
  nd <- x$nodes; r <- setNames(nd$rate, nd$karyotype); tot <- setNames(nd$count_t0 + nd$count_t1, nd$karyotype); c0 <- setNames(nd$count_t0, nd$karyotype); ben <- setNames(nd$in_benchmark, nd$karyotype)
  p <- setNames(x$pred$fitness, x$pred$karyotype); mu <- setNames(nd$multiplier, nd$karyotype)
  dropped <- setdiff(names(tot)[tot > 0], x$dom)
  o <- list(dropped = dropped)
  # 1
  b <- nd$karyotype[nd$in_benchmark & is.finite(nd$rate)]; w <- ifelse(tot[b] >= 5, tot[b], 0); if (!any(w > 0)) w <- tot[b]; w <- w / sum(w)
  te <- r[b] - sum(w * r[b]); pv <- p[b]; if (any(is.na(pv[w > 0]))) pe <- 0 * te else { pe <- pv - sum((w * pv)[w > 0]); pe[is.na(pe)] <- 0 }
  e2 <- (pe - te)^2; ce <- tot[b] > 0; dr <- b %in% dropped
  o$i1 <- c(sum(ce & dr) / sum(ce), sum(e2[ce & dr]) / sum(e2[ce]), sqrt(mean(e2[ce & dr])) / sqrt(mean(te[ce & dr]^2)), mean(dr), sum(e2[dr]) / sum(e2))
  # 2
  P0 <- x$counts[, 2]; P0 <- P0[P0 > 0]; off <- P0[!(names(P0) %in% x$map)]; od <- off[names(off) %in% dropped]; rr <- r[names(od)]; g <- is.finite(rr)
  o$i2 <- c(sum(od) / sum(off), sum(od) / sum(P0), if (any(g)) sqrt(sum(od[g] * (rr[g] - weighted.mean(rr[g], od[g]))^2) / sum(od[g])) * 70 else NA)
  # edges
  E <- do.call(rbind, lapply(nd$karyotype, function(k) do.call(rbind, lapply(seq_len(NC), function(i) { v <- P(k); v[i] <- v[i] + 1L; h <- L(v); if (h %in% nd$karyotype && (tot[[k]] > 0 || tot[[h]] > 0)) data.frame(lo = k, hi = h) })))) 
  E$dr <- unname(r[E$hi] - r[E$lo]); E$dp <- unname(p[E$hi] - p[E$lo]); E$b <- unname(ben[E$lo] & ben[E$hi])
  th <- max(km_rules$theta_factor * median(abs(E$dr[E$b & is.finite(E$dr)])), km_rules$theta_floor); o$theta <- th
  E$large <- abs(E$dr) >= th; E$far <- unname(pmin(tot[E$lo], tot[E$hi])); risen <- x$maj[c0[x$maj] == 0]; E$ris <- E$lo %in% risen | E$hi %in% risen; o$E <- E
  # 3
  u <- do.call(rbind, lapply(x$maj, function(K) do.call(rbind, lapply(seq_len(NC), function(i) { v <- P(K); a <- v; a[i] <- a[i] + 1L; z <- v; z[i] <- z[i] - 1L; a <- L(a); z <- L(z)
    if (!all(c(a, z) %in% x$dom) || !all(is.finite(r[c(K, a, z)])) || !all(is.finite(p[c(K, a, z)]))) return(NULL)
    data.frame(K = K, a = a, z = z) }))))
  u$oa <- tot[u$a] > 0; u$oz <- tot[u$z] > 0; none <- !u$oa & !u$oz & !(u$a %in% x$maj) & !(u$z %in% x$maj)
  lev <- 2 * sapply(u$K, function(K) sum(none & u$K == K)) >= 5
  one <- u$oa != u$oz; I <- ifelse(u$oa, u$a, u$z); U <- ifelse(u$oa, u$z, u$a)
  mI <- mu[I] != mu[u$K]; mU <- mu[U] != mu[u$K]; pe <- unname(p[U] - p[u$K]); te <- unname(r[U] - r[u$K]); all_b <- ben[u$K] & ben[u$a] & ben[u$z]
  f <- function(s) c(sum(s), sum(pe[s] - te[s] <= -th), sum(s & abs(te) >= th), sum(s & abs(te) >= th & pe * te < 0))
  o$i3 <- lapply(list(study = TRUE, bench = all_b), function(q) list(event = f(q & one & lev & mI & !mU), onesided = f(q & one & lev), event_loose = f(q & one & mI)))
  # 6
  er <- c(); h <- c(); for (K in x$maj) if (ben[[K]] && is.finite(r[K]) && is.finite(p[K])) for (n in nb1(K)) if (n %in% nd$karyotype && ben[[n]] && n %in% x$dom && !(n %in% x$maj) && is.finite(r[n]) && is.finite(p[n])) { er <- c(er, (p[[n]] - p[[K]]) - (r[[n]] - r[[K]])); h <- c(h, tot[[n]] > 0) }
  o$i6 <- c(if (any(h)) median(er[h]) else NA, sum(h), if (any(!h)) median(er[!h]) else NA, sum(!h))
  o
}
D <- list(); s <- 0L
for (b in 1:7) for (q in 1:6) { s <- s + 1L; D[[s]] <- mk(1000L + s, as.character(10 + b), c("lit1", "lit2", "lit3")[(q - 1) %% 3 + 1], c(11, 26, 70)[(b + q) %% 3 + 1]) }
its <- setNames(rep(list(list()), 6), paste0("item", 1:6)); meta <- list(); my <- list(); bad <- list()
for (x in D) {
  m <- mine(x); my[[x$id]] <- m
  truth <- list(dataset_id = x$id, base_id = x$base, condition_id = "c", rate_level = x$rate_id, generator = "g", design_id = "T2-i1-d1", truth_valid = TRUE, component_class = NULL, patches_crossed = NA_real_, nodes = x$nodes, beta_own = 2.2e-3)
  fit <- list(status = "ok", prediction = x$pred, prediction_on = "nodes", map = data.frame(k = x$map, mean = 1), beta_given = 2.2e-3)
  ed <- kax_edges(truth); dm <- list(domain = x$dom, majors = x$maj, dropped = m$dropped)
  a <- kax_arm_items(truth, fit, dm, x$counts, x$dt, ed, NULL)
  t <- function(n, y, z) if (!isTRUE(all.equal(unname(y), unname(z), tolerance = 1e-10))) bad[[length(bad) + 1L]] <<- paste(x$id, n, "mine", paste(format(y), collapse = " "), "code", paste(format(z), collapse = " "))
  t("theta", m$theta, attr(ed, "theta")); t("i1", m$i1, unlist(kax_item1_values(a$item1))); t("i2", m$i2, c(a$item2$value, a$item2$share_all, a$item2$sd70))
  for (n in c("study", "bench")) for (k in names(m$i3[[n]])) t(paste("i3", n, k), m$i3[[n]][[k]], unlist(a$item3[a$item3$nodes == n & a$item3$cell == k, c("n_low_den", "n_low", "n_sign_den", "n_sign")]))
  t("i6", m$i6, unlist(a$item6[1:4]))
  w <- x$nodes$count_t1; ff <- x$nodes$fitness; t("bcast", 2 * 2.2e-3 * x$dt * sum((w * ff)[w > 0], na.rm = TRUE) / sum(w[w > 0 & is.finite(ff)]), a$item6$bcast)
  meta[[length(meta) + 1L]] <- data.frame(dataset_id = x$id, set = "own_pool3", base = x$base, rate_id = x$rate_id, interval = x$dt, arm = "oracle", status = "ok", stringsAsFactors = FALSE)
  for (k in 1:6) { y <- a[[k]]; id <- data.frame(dataset_id = x$id, arm = "oracle"); y <- cbind(id[rep(1, nrow(y)), ], y); if (k == 3) y$frame <- "arm"; its[[k]][[length(its[[k]]) + 1L]] <- y }
}
cat("per data set differences:", length(bad), "of", length(D), "data sets\n"); for (z in utils::head(bad, 8)) cat("  ", z, "\n"); nok <- nok + length(bad)
meta <- do.call(rbind, meta); tb <- kax_tables(meta, lapply(its, function(l) do.call(rbind, l)))
g <- function(it, cell, nodes, q, rates = "lit1-3") { x <- tb[[it]]; x <- x[x$set == "own_pool3" & x$arm == "oracle" & x$cell == cell & x$nodes == nodes & x$quantity == q & x$rates == rates, ]; stopifnot(nrow(x) == 1L); c(x$median, x$mean, x$lo, x$hi, x$n_bases) }
sm <- function(v, name) { v <- v[order(names(v), method = "radix")]; v <- v[is.finite(v)]; n <- length(v); set.seed(km_seed(paste0("UA|boot|own_pool3|", name))); ix <- matrix(sample.int(n, n * 10000, TRUE), 10000); b <- apply(ix, 1, function(i) median(v[i])); q <- if (n < 6) c(NA, NA) else quantile(b, c(.025, .975), names = FALSE); c(median(v), mean(v), q, n) }
ba <- sapply(D, `[[`, "base"); ids <- sapply(D, `[[`, "id"); mb <- function(v) { v2 <- tapply(v, ba, function(z) mean(z[is.finite(z)])); setNames(as.numeric(v2), names(v2)) }
q1 <- sapply(my, function(m) m$i1); ck("item1 share dropped", sm(mb(q1[1, ]), "item1:counted:bench:oracle:lit1-3"), g("item1", "counted", "bench", "share_dropped"))
ck("item1 share sq error", sm(mb(q1[2, ]), "item1:counted:bench:oracle:lit1-3"), g("item1", "counted", "bench", "share_sqerr")); ck("item1 ratio", sm(mb(q1[3, ]), "item1:counted:bench:oracle:lit1-3"), g("item1", "counted", "bench", "rmse_rel_zero"))
ck("item1 all nodes sq", sm(mb(q1[5, ]), "item1:allnodes:bench:oracle:lit1-3"), g("item1", "allnodes", "bench", "share_sqerr"))
q2 <- sapply(my, function(m) m$i2); for (j in 1:3) ck(paste("item2", j), sm(mb(q2[j, ]), "item2:all:bench:oracle:lit1-3"), g("item2", "all", "bench", c("share_dropped_of_off_map", "share_dropped_off_of_all_start", "sd_true_rate_x70")[j]))
for (n in c("study", "bench")) for (k in c("event", "onesided", "event_loose")) for (h in 1:2) { z <- sapply(my, function(m) m$i3[[n]][[k]][c(1, 2) + 2 * (h - 1)]); den <- tapply(z[1, ], ba, sum); nds <- tapply(z[1, ] > 0, ba, sum); v <- tapply(z[2, ], ba, sum) / den; v <- setNames(as.numeric(v), names(den))[den >= 20 & nds >= 3]
  r <- g("item3", k, n, c("wrongly_low", "wrong_sign")[h]); if (length(v)) ck(paste("item3", n, k, h, "bases", length(v)), sm(v, sprintf("item3:%s:%s:oracle:lit1-3", k, n)), r) else ck(paste("item3", n, k, h, "no base"), 0, r[5]) }
for (n in c("study", "bench")) { S <- lapply(split(seq_along(D), ba), function(j) { E <- do.call(rbind, lapply(my[j], `[[`, "E")); if (n == "bench") rbind(E[E$b, ]) else E })
  key <- sprintf("item4:all:%s:oracle:lit1-3", n); lg <- lapply(S, function(E) E[E$large %in% TRUE, ])
  ck(paste("item4 abs", n), sm(sapply(lg, function(E) if (nrow(E) >= 5) sum(abs(E$dr[E$ris])) / sum(abs(E$dr)) else NA), key), g("item4", "all", n, "size_share_abs")); ck(paste("item4 sq", n), sm(sapply(lg, function(E) sum(E$dr[E$ris]^2) / sum(E$dr^2)), key), g("item4", "all", n, "size_share_sq"))
  df <- sapply(lg, function(E) { E <- E[is.finite(E$dp), ]; a <- E[E$ris, ]; z <- E[!E$ris, ]; if (nrow(a) < 5 || nrow(z) < 5) NA else sum(z$dp * z$dr) / sum(z$dr^2) - sum(a$dp * a$dr) / sum(a$dr^2) }); ck(paste("item4 deficit", n), sm(df, key), g("item4", "all", n, "deficit_other_minus_risen"))
  cl <- list(far0 = c(0, 0), far1 = c(1, 1), `far2-4` = c(2, 4), `far5-19` = c(5, 19), `far20+` = c(20, Inf))
  for (c1 in names(cl)) { inn <- function(E) E[E$far >= cl[[c1]][1] & E$far <= cl[[c1]][2] & is.finite(E$dp) & is.finite(E$dr), ]; key <- sprintf("item5:%s:%s:oracle:lit1-3", c1, n)
    v <- sapply(S, function(E) { E <- inn(E); E <- E[E$large, ]; if (nrow(E) < 5) NA else sum(E$dp * E$dr) / sum(E$dr^2) }); r <- g("item5", c1, n, "r_large"); if (any(is.finite(v))) ck(paste("item5 L", c1, n), sm(v, key), r) else ck(paste("item5 L none", c1), 0, r[5])
    v <- sapply(S, function(E) { E <- inn(E[E$b, ]); E <- E[!E$large, ]; if (nrow(E) < 5) NA else sqrt(sum((E$dp - E$dr)^2) / sum(E$dr^2)) }); r <- g("item5", c1, n, "r_small"); if (any(is.finite(v))) ck(paste("item5 S", c1, n), sm(v, key), r) else ck(paste("item5 S none", c1), 0, r[5])
    v <- sapply(S, function(E) { E <- E[E$b & is.finite(E$dp) & is.finite(E$dr), ]; E <- E[!E$large, ]; e <- (E$dp - E$dr)^2; sum(e[E$far >= cl[[c1]][1] & E$far <= cl[[c1]][2]]) / sum(e) }); ck(paste("item5 share", c1, n), sm(v, key), g("item5", c1, n, "share_of_small_sqerr")) } }
q6 <- sapply(my, function(m) m$i6); dt <- sapply(D, `[[`, "dt"); rt <- sapply(D, `[[`, "rate_id")
for (h in c(11, 26, 70)) for (r0 in c("lit1", "lit2", "lit3")) for (w in 1:2) { j <- dt == h & rt == r0; v <- tapply(q6[2 * w - 1, j], ba[j], function(z) mean(z[is.finite(z)])); if (!length(v)) next; v <- setNames(as.numeric(v), names(v)); ck(sprintf("item6 %d %s %d (bases %d)", h, r0, w, sum(is.finite(v))), sm(v, sprintf("item6:int%d:%s:bench:oracle:%s", h, c("cells", "nocells")[w], r0)), g("item6", sprintf("int%d:%s", h, c("cells", "nocells")[w]), "bench", "median_step_error", r0)) }
cat("not equal:", nok, "\n")
for (n in c("study", "bench")) for (k in c("event", "onesided", "event_loose")) cat(n, k, rowSums(sapply(my, function(m) m$i3[[n]][[k]])), "
"); cat("risen majors", sum(sapply(D, function(x) sum(x$counts[x$maj, 1] == 0))), " two-neighbouring-major data sets", sum(sapply(D, function(x) any(unlist(lapply(x$maj, nb1)) %in% x$maj))), "
")
quit(status = if (nok) 1L else 0L)
