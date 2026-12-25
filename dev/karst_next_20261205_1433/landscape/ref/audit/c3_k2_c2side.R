# C3 phase 2, K2 audit, C2 side: build every condition of c3_conditions.R with C2's builder
# (landscape/code/sim/landscape/kn_landscape.R) and evaluate it with C2's compiled code
# (build/lib_rvsim_kn: rv_landscape_parts_cpp, rv_viable) in both GRF styles.
# Writes landscape/ref/out/c3_k2_c2side.rds. Run before c3_k2_compare.R.
study <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"),
                 allowed = c(study, "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code"))
code <- file.path(study, "landscape", "code")
Sys.setenv(ROUND_HOME = code, RVSIM_LIB = file.path(study, "build", "lib_rvsim_kn"))
source(file.path(code, "sim", "sim_api.R"))
source(file.path(code, "sim", "landscape", "kn_landscape.R"))
rv_load_simulators()
source(file.path(study, "landscape", "ref", "audit", "c3_conditions.R"))
g <- function(x, d) if (is.null(x)) d else x

matched <- NULL
c2_spec <- function(cond) {
  s <- cond$spec
  sc <- g(s[["c"]], 1)
  if (isTRUE(s[["matched"]])) {
    if (is.null(matched)) matched <<- kn_matched_scale(kn_spec_mixture(J = 3, patch = 4, boundary = "gradual"))
    sc <- matched$c
  }
  kn_spec_mixture(components = s[["components"]], J = s[["J"]], J_set = s[["J_set"]], continuous = isTRUE(s[["continuous"]]),
                  gate = g(s[["gate"]], "softmax"), patch = g(s[["patch"]], 4), tau = s[["tau"]], amplitudes = g(s[["amp"]], TRUE),
                  eta = g(s[["eta"]], 0.5), scale = sc)
}
c2_background <- function(bg, S) switch(bg,
  control_grf08 = kn_control_grf(S, 0.8),
  patchy_J3 = kn_landscape(kn_spec_mixture(J = 3, patch = 4, boundary = "gradual"), S),
  global_J3 = kn_landscape(kn_spec_mixture(J = 3, gate = "global"), S),
  one_comp_G08 = kn_landscape(kn_spec_mixture(components = "G:0.8", eta = 0.5), S),
  mix_D = kn_landscape(kn_spec_mixture(components = c("D:weak@0.8", "D:strong@0.8"), patch = 4, boundary = "gradual"), S))

out <- list()
for (i in seq_along(conds <- c3_conditions())) {
  cond <- conds[[i]]
  obj <- if (cond$kind == "M") kn_landscape(c2_spec(cond), cond$S) else
    kn_driver(c2_background(cond$background, cond$S), cond$S, kinds = cond$kinds, effect = cond$m, iso = cond$iso)
  n <- if (cond$kind == "V" && cond$iso) 50000L else 10000L
  K <- c3_karyotypes(n, 7000L + i)
  if (cond$kind == "V" && length(obj$drv_chr)) {
    pick <- sample.int(n, n %/% 10L)
    for (e in seq_along(obj$drv_chr)) K[pick, obj$drv_chr[e]] <- 2L + obj$drv_dir[e]
  }
  storage.mode(K) <- "integer"
  p0 <- rv_landscape_parts(obj, K, 0L)
  p1 <- rv_landscape_parts(obj, K, 1L)
  out[[cond$id]] <- list(obj = obj, K = K, p0 = p0, p1 = p1, viable = rv_viable(obj, K))
  cat(cond$id, "built, attempt", g(obj$attempt, NA), "\n")
}
saveRDS(list(results = out, matched = matched), file.path(study, "landscape", "ref", "out", "c3_k2_c2side.rds"))
