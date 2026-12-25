# C3 phase 2, K2 audit, reference side: build every condition of c3_conditions.R with C3's
# reference (landscape/ref/kn_ref.R, from DEFINITION.md alone), evaluate the karyotypes of the C2
# side and compare everything C2's label evaluator returns, in both GRF styles.
# Reads landscape/ref/out/c3_k2_c2side.rds; writes landscape/ref/out/c3_k2_audit.tsv and .txt.
study <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"),
                 allowed = c(study, "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code"))
source(file.path(study, "landscape", "ref", "kn_ref.R"))
kn_ref_setup(dirname(dirname(study)))
source(file.path(study, "landscape", "ref", "audit", "c3_conditions.R"))
c2 <- readRDS(file.path(study, "landscape", "ref", "out", "c3_k2_c2side.rds"))
g <- function(x, d) if (is.null(x)) d else x

matched <- NULL
my_spec <- function(cond) {
  s <- cond$spec
  cc <- g(s[["c"]], 1)
  if (isTRUE(s[["matched"]])) {
    if (is.null(matched)) matched <<- kn_ref_matched_c(kn_ref_spec_mg(J = 3L, patch = 4, tau = 0.3))
    cc <- matched$c
  }
  if (cond$type == "MG") {
    kn_ref_spec_mg(J = s[["J"]], J_set = g(s[["J_set"]], 2:4), levels = if (isTRUE(s[["continuous"]])) "continuous" else "discrete",
                   gate = g(s[["gate"]], "softmax"), patch = g(s[["patch"]], 4), tau = s[["tau"]], amp = g(s[["amp"]], TRUE), eta = g(s[["eta"]], 0.5), c = cc)
  } else {
    kn_ref_spec_mf(s[["components"]], gate = g(s[["gate"]], "softmax"), patch = g(s[["patch"]], 4), tau = s[["tau"]], amp = g(s[["amp"]], TRUE),
                   eta = g(s[["eta"]], 0.5), c = cc)
  }
}
my_background <- function(bg, S) switch(bg,
  control_grf08 = { RNGkind("Mersenne-Twister", "Inversion", "Rejection")
                    rv_landscape_grf(kn_ref_seed(paste("ls", S, 0, "comp", 1, sep = "|")), 0.8) },
  patchy_J3 = kn_ref_build_mixture(S, kn_ref_spec_mg(J = 3L, patch = 4, tau = 0.3)),
  global_J3 = kn_ref_build_mixture(S, kn_ref_spec_mg(J = 3L, gate = "global")),
  one_comp_G08 = kn_ref_build_mixture(S, kn_ref_spec_mf("G:0.8", amp = TRUE, eta = 0.5)),
  mix_D = kn_ref_build_mixture(S, kn_ref_spec_mf(c("D:weak@0.8", "D:strong@0.8"), patch = 4, tau = 0.3)))
my_driver <- function(bg, S, kinds, iso, m) {
  ev <- NULL; src <- 0L; cc <- NULL
  if (length(kinds)) {
    dr <- kn_ref_draw_events(bg, S, E = length(kinds), mult = m, ctx = 0L)
    ev <- dr$events
    ev$ctx <- as.integer(kinds == "context")
    if (any(ev$ctx == 1L)) {
      if (identical(bg$kind, "M") && identical(bg$gate, "softmax")) src <- 1L else {
        src <- 2L
        cc <- lapply(1:2, function(i) kn_ref_field_centroids(paste("drv", S, "ctx", i, sep = "|")))
      }
    }
  }
  kn_ref_driver(bg, events = ev, ctx_source = src, ctx_centroids = cc,
                iso_threshold = if (iso) kn_ref_iso_threshold(kn_ref_const$pi_iso) else 0,
                iso_seed = kn_ref_seed(paste("drv", S, "iso", sep = "|")), iso_mult = m)
}

rows <- list()
add <- function(id, item, n, d, tol, note = "") {
  rows[[length(rows) + 1L]] <<- data.frame(id = id, item = item, n = n, max_abs_diff = d, tol = tol,
                                           pass = !is.na(d) && d <= tol, note = note, stringsAsFactors = FALSE)
}
mx <- function(a, b) { a <- as.numeric(a); b <- as.numeric(b); if (length(a) != length(b)) return(NA_real_)
  na <- is.na(a) & is.na(b); d <- abs(a - b); d[na] <- 0; if (!length(d)) 0 else max(d) }
ulps <- function(a, b) { d <- abs(a - b) / (.Machine$double.eps * pmax(abs(a), abs(b), .Machine$double.xmin)); d[a == b] <- 0; d }
order_rows <- list()

conds <- c3_conditions()
for (cond in conds) {
  id <- cond$id; r <- c2$results[[id]]; K <- r$K; obj2 <- r$obj
  if (cond$kind == "M") {
    me <- kn_ref_build_mixture(cond$S, my_spec(cond))
    add(id, "attempt", 1, abs(me$attempt - obj2$attempt), 0)
    add(id, "J, amplitudes", me$J, mx(c(me$J, me$amp), c(obj2$J, obj2$amp)), 0)
    if (!is.null(me$levels_drawn)) add(id, "wavelengths drawn", me$J, mx(me$levels_drawn, obj2$wavelengths), 0)
    if (identical(me$gate, "softmax")) add(id, "gate centroids, wavelength, tau", me$J,
                                           mx(c(unlist(me$gate_centroids), me$gate_lambda, me$tau), c(unlist(obj2$gate_centroids), obj2$gate_lambda, obj2$tau)), 0)
    if (me$eta != 0) add(id, "height centroids", 1, mx(me$height_centroids, obj2$height_centroids), 0)
    add(id, "gate code", 1, abs(match(me$gate, c("none", "global", "softmax")) - 1L - obj2$gate_code), 0)
    add(id, "c", 1, abs(me$c - obj2$c), 0)
    rule_same <- identical(as.integer(me$min_cn), as.integer(obj2$min_cn)) && identical(as.integer(me$max_cn), as.integer(g(obj2$max_cn, integer(0))))
    add(id, "min_cn, max_cn", 1, if (rule_same) 0 else 1, 0)
    for (st in 0:1) {
      p <- kn_ref_mix_parts(me, K, st); q <- if (st == 0L) r$p0 else r$p1
      add(id, sprintf("style %d fitness", st), nrow(K), mx(p$f, q$fitness), 1e-12)
      add(id, sprintf("style %d weights", st), length(p$W), mx(p$W, q$weights), 1e-12)
      add(id, sprintf("style %d dominant", st), nrow(K), mx(p$dom, q$dominant), 0)
      add(id, sprintf("style %d height", st), nrow(K), mx(p$H, q$height), 1e-12)
    }
    at0 <- which(rowSums(K != 2L) == 0)
    # P1 on C2's own object: f(k0) equals F_1(k0) of C2's first component, bit for bit
    if (length(at0)) add(id, "P1 f(k0) = F_1(k0) of C2's own component (bitwise)", length(at0),
                         max(abs(r$p0$fitness[at0] - rv_fitness(obj2$components[[1L]], matrix(2L, 1, 22), 0L))), 0)
    if (!is.null(obj2$wavelengths))
      add(id, "C2 component wavelength = drawn wavelength (bitwise)", me$J,
          mx(vapply(obj2$components, function(x) x$lambda, 1), obj2$wavelengths), 0,
          "component built from decimal text G:<17 digits>")
  } else {
    bg <- my_background(cond$background, cond$S)
    me <- my_driver(bg, cond$S, cond$kinds, cond$iso, cond$m)
    E <- nrow(me$events)
    add(id, "events chr, dir, ctx, mult", E, mx(c(me$events$chr, me$events$dir, me$events$ctx, me$events$mult),
                                               c(obj2$drv_chr, obj2$drv_dir, obj2$drv_ctx, obj2$drv_mult)), 0)
    add(id, "context source", 1, abs(me$ctx_source - obj2$drv_ctx_source) * (E > 0 && any(me$events$ctx == 1L)), 0)
    if (identical(me$ctx_source, 2L)) add(id, "own context centroids", 2, mx(unlist(me$ctx_centroids), unlist(obj2$ctx_centroids)), 0)
    if (cond$iso) add(id, "iso seed, threshold, m", 3, mx(c(me$iso_seed, me$iso_threshold, me$iso_mult),
                                                          c(obj2$iso_seed, obj2$iso_threshold, obj2$iso_mult)), 0)
    rule_same <- identical(as.integer(kn_ref_rule(me)$min_cn), as.integer(obj2$min_cn)) &&
      identical(as.integer(kn_ref_rule(me)$max_cn), as.integer(g(obj2$max_cn, integer(0))))
    add(id, "min_cn, max_cn (background's)", 1, if (rule_same) 0 else 1, 0)
    for (st in 0:1) {
      d <- kn_ref_drv_parts(me, K, st); q <- if (st == 0L) r$p0 else r$p1
      add(id, sprintf("style %d fitness f_D", st), nrow(K), mx(d$f_D, q$fitness), 1e-12)
      add(id, sprintf("style %d background", st), nrow(K), mx(d$f, q$background), 1e-12)
      add(id, sprintf("style %d multiplier", st), nrow(K), mx(d$multiplier, q$multiplier), 1e-12)
      add(id, sprintf("style %d active events", st), length(d$active), mx(d$active, q$active), 0)
      add(id, sprintf("style %d isolated state", st), nrow(K), mx(d$iso, q$isolated), 0)
      if (!is.null(d$background)) {
        add(id, sprintf("style %d background weights, dominant, H", st), nrow(K),
            mx(c(d$background$W, d$background$dom, d$background$H), c(q$weights, q$dominant, q$height)), 1e-12)
      } else {
        add(id, sprintf("style %d non-mixture background: weights 1, dominant 1, H 1 (C2)", st), nrow(K),
            mx(c(q$weights, q$dominant, q$height), rep(1, 3 * nrow(K))), 0)
      }
      # DEFINITION v2 13b.7: fitness = background x D, D = ((1 x M_1) x M_2 ...) x M_iso, bit for bit;
      # D from the reference, applied to C2's own background value
      add(id, sprintf("style %d C2 fitness == C2 background x reference D (bitwise)", st), nrow(K),
          sum(q$fitness != q$background * d$multiplier), 0, "count of karyotypes that differ")
      if (st == 0L) {
        seqp <- q$background
        for (e in seq_len(E)) seqp[d$active[, e]] <- seqp[d$active[, e]] * me$events$mult[e]
        isoM <- ifelse(d$iso == 1L, me$iso_mult, ifelse(d$iso == -1L, 1 / me$iso_mult, 1))
        seqp <- seqp * isoM
        nact <- rowSums(d$active) + (d$iso != 0)
        order_rows[[id]] <- data.frame(id = id, events = E, iso = cond$iso, karyotypes = nrow(K),
                                       two_or_more_active = sum(nact >= 2),
                                       sequential_differs = sum(seqp != q$fitness),
                                       max_ulps = max(ulps(seqp, q$fitness)))
      }
    }
    add(id, "isolated share among non-founder karyotypes (info, pi = 0.005)", nrow(K),
        if (cond$iso) abs(mean(r$p0$isolated != 0) - 0.005) else 0, if (cond$iso) 0.002 else 0)
  }
  rl <- kn_ref_rule(me)
  ok <- rep(TRUE, nrow(K))
  if (length(rl$min_cn)) ok <- ok & rowSums(sweep(K, 2L, rl$min_cn, "<")) == 0
  if (length(rl$max_cn)) ok <- ok & rowSums(sweep(K, 2L, rl$max_cn, ">")) == 0
  add(id, "viability: the landscape's own rule (rv_viable)", nrow(K), mx(ok, r$viable), 0)
  cat(id, "done\n")
}
if (!is.null(matched)) add("matched_c", "c bitwise (200 calibration landscapes)", 200, abs(matched$c - c2$matched$c), 0,
                           sprintf("C3 %s, C2 %s", sprintf("%a", matched$c), sprintf("%a", c2$matched$c)))
res <- do.call(rbind, rows)
ord <- do.call(rbind, order_rows)
utils::write.table(res, file.path(study, "landscape", "ref", "out", "c3_k2_audit.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(ord, file.path(study, "landscape", "ref", "out", "c3_k2_product_order.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 220)
fails <- res[!res$pass, ]
lines <- c("C3 phase 2: K2 audit. C2's builder + C++ (build/lib_rvsim_kn) against C3's reference built independently from DEFINITION.md v2.",
  sprintf("Run %s. Conditions: %d (%d mixtures, %d driver layers). Karyotypes: 10,000 per condition (50,000 with isolated events),",
          format(Sys.time(), "%Y-%m-%d %H:%M %Z"), length(conds), sum(vapply(conds, function(x) x$kind == "M", TRUE)),
          sum(vapply(conds, function(x) x$kind == "V", TRUE))),
  "70% walks of 0-16 steps inside 1-8, 20% with 1-3 chromosomes uniform in 0..10, favoured states injected for events.",
  sprintf("Comparisons: %d; passed %d; failed %d.", nrow(res), sum(res$pass), sum(!res$pass)),
  sprintf("Largest |difference| of the 1e-12 comparisons: %.3g (fitness only: %.3g).",
          max(res$max_abs_diff[res$tol == 1e-12], na.rm = TRUE), max(res$max_abs_diff[grepl("fitness", res$item)], na.rm = TRUE)),
  "", "Failures:", if (nrow(fails)) utils::capture.output(print(fails, row.names = FALSE)) else "none",
  "", "Driver product order on C2's own background values: the sequential order ((f x M_1) x M_2) x M_iso against C2 (= f x D, checked bitwise above):",
  utils::capture.output(print(ord, row.names = FALSE)))
writeLines(lines, file.path(study, "landscape", "ref", "out", "c3_k2_audit.txt"))
cat(lines, sep = "\n")
