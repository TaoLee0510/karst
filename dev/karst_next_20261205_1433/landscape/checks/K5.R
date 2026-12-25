# K5 (PLAN.md 7.4): a repeated generation is identical; the seed base is free.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
k0 <- rep(2L, 22L)
specs <- list(
  mg_patchy = kn_spec_mixture(J_set = 2:4, patch = 4, boundary = "gradual"),
  mg_continuous = kn_spec_mixture(J_set = 2:6, continuous = TRUE, patch = 8, boundary = "sharp"),
  mg_global = kn_spec_mixture(J = 3, gate = "global"),
  mf_cross = kn_spec_mixture(components = c("G:0.4", "K:k4"), patch = 4, boundary = "sharp"),
  mf_D = kn_spec_mixture(components = c("D:weak@0.8", "D:strong@0.8"), patch = 2))
set.seed(1)
junk <- runif(10)  # the global RNG state differs between the two builds
for (nm in names(specs)) {
  a <- kn_landscape(specs[[nm]], 165600L)
  set.seed(999L); invisible(runif(7)); RNGkind("L'Ecuyer-CMRG")
  b <- kn_landscape(specs[[nm]], 165600L)
  RNGkind("Mersenne-Twister")
  kn_check(paste("K5 a repeated construction is identical (whatever the global RNG state):", nm), identical(a, b),
           sprintf("attempt %d, J %d", a$attempt, a$J))
}
a <- kn_driver(kn_landscape(specs$mg_patchy, 165601L), 165601L, c("chromosome", "context"), c(2, 1.3), iso = TRUE)
b <- kn_driver(kn_landscape(specs$mg_patchy, 165601L), 165601L, c("chromosome", "context"), c(2, 1.3), iso = TRUE)
kn_check("K5 a repeated driver layer is identical", identical(a, b))
# the seed base is free: any integer works, no register is read; different bases give different landscapes
bases <- c(1L, 7L, 160001L, 165001L, 170999L, 171000L, 2147483000L)
objs <- lapply(bases, function(S) kn_landscape(specs$mg_patchy, S))
K <- matrix(sample(1:8, 22L * 500L, replace = TRUE), 500L)
fs <- lapply(objs, rv_fitness, karyotypes = K, grf_style = 0L)
kn_check("K5 the seed base is free: every integer builds (1, 7, 160001, 165001, 170999, 171000, 2147483000); different bases differ",
         length(objs) == length(bases) && !anyDuplicated(lapply(fs, function(f) round(f, 12))), sprintf("%d bases", length(bases)))
kn_check("K5 seeds depend on no path and no session: kn_seed('ls|160001|0|J') is 575436360 in a fresh process", kn_seed("ls|160001|0|J") == 575436360L)
# the ABMs: a repeated trajectory is identical (a mixture with a driver layer, both simulators)
bg <- kn_landscape(kn_spec_mixture(J = 3, patch = 4, boundary = "gradual"), 165602L)
lsx <- kn_driver(bg, 165602L, c("chromosome", "context"), c(1.3, 1.3), iso = TRUE)
founder <- stats::setNames(5e4, paste(k0, collapse = "."))
for (sim in c("abm_karst", "abm_alfak")) for (land in list(M = bg, V = lsx)) {
  t1 <- system.time(r1 <- rv_sim_run(sim, land, founder, beta = 5e-5, seed = 321L, record_days = c(10, 20, 30), passages_until = 30, end_day = 30))
  r2 <- rv_sim_run(sim, land, founder, beta = 5e-5, seed = 321L, record_days = c(10, 20, 30), passages_until = 30, end_day = 30)
  r3 <- rv_sim_run(sim, land, founder, beta = 5e-5, seed = 322L, record_days = c(10, 20, 30), passages_until = 30, end_day = 30)
  kn_check(sprintf("K5 a repeated %s trajectory on a %s landscape is identical; another seed differs", sim, land$family),
           identical(r1, r2) && !identical(r1$snapshots, r3$snapshots), sprintf("%d clones at day 30, %d passages, %.1f s", length(r1$snapshots[[3]]), nrow(r1$passages), t1[["elapsed"]]))
}
# C3 findings F1, F4, F5 (phase 2)
cx <- kn_landscape(kn_spec_mixture(J_set = 2:6, continuous = TRUE, patch = 4), 165603L)
set.seed(20261205); invisible(runif(3)); RNGkind("L'Ecuyer-CMRG"); set.seed(5L)
ref_next <- { s <- .Random.seed; r <- runif(2); assign(".Random.seed", s, envir = globalenv()); r }
invisible(kn_landscape(kn_spec_mixture(components = c("D:weak@0.8", "K:k4")), 165604L)); invisible(kn_driver(cx, 165603L, c("chromosome", "context"), 1.3, iso = TRUE)); invisible(kn_control_grf(165603L, 0.8))
kn_check("K5 (F4) a build leaves the session's RNG kind and stream as they were", identical(RNGkind()[1L], "L'Ecuyer-CMRG") && identical(runif(2), ref_next))
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
wl <- cx$wavelengths
kn_check("K5 (F1) continuous variant: the component wavelengths are the drawn numbers bit for bit (no decimal text), 40 landscapes",
         all(vapply(1:40, function(i) { x <- kn_landscape(kn_spec_mixture(J_set = 2:6, continuous = TRUE, patch = 4), 165700L + i)
           identical(vapply(x$components, function(cp) cp$lambda, 1), x$wavelengths) }, TRUE)) && identical(vapply(cx$components, function(cp) cp$lambda, 1), wl))
bad <- c(function() kn_spec_mixture(J = 3, scale = "a"), function() kn_spec_mixture(J = 3, eta = c(1, 2)), function() kn_spec_mixture(J = 3, tau = -1),
         function() kn_spec_mixture(J = 3, scale = NA_real_), function() kn_spec_mixture(J = 3, patch = "4"), function() kn_spec_mixture(J = 3, boundary = "soft"))
kn_check("K5 (F5) kn_spec_mixture refuses a non-numeric, non-finite or non-positive scale, eta, tau, patch and a bad boundary",
         all(vapply(bad, function(f) inherits(try(f(), silent = TRUE), "try-error"), TRUE)))
kn_write_results("K5")
