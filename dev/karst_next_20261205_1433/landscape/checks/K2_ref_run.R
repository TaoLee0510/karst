# K2 part B, reference side: C3's independent reference (landscape/ref/kn_ref.R) computes the fitness
# of the karyotypes of out/K2_inputs.rds. Run by K2.R in its own process (the reference sources the
# existing landscape.R into the global environment). The reference's code is called, not read here.
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(STUDY, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(STUDY, "isolation", "SEALED.tsv"),
                 allowed = c(STUDY, "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code"))
source(file.path(STUDY, "landscape", "ref", "kn_ref.R"))
kn_ref_setup(dirname(dirname(STUDY)))
inp <- readRDS(file.path(STUDY, "landscape", "checks", "out", "K2_inputs.rds"))
res <- list()
ref_mixture <- function(cond) {
  s <- cond$spec
  g <- function(x, d) if (is.null(x)) d else x
  if (cond$type == "MG") {
    sp <- kn_ref_spec_mg(J = s[["J"]], J_set = g(s[["J_set"]], 2:4), levels = if (isTRUE(s[["continuous"]])) "continuous" else "discrete",
                         gate = g(s[["gate"]], "softmax"), patch = s[["patch"]], tau = s[["tau"]], amp = g(s[["amp"]], TRUE), eta = g(s[["eta"]], 0.5), c = g(s[["c"]], 1))
  } else {
    sp <- kn_ref_spec_mf(s[["components"]], gate = g(s[["gate"]], "softmax"), patch = g(s[["patch"]], 4), tau = s[["tau"]], amp = g(s[["amp"]], TRUE),
                         eta = g(s[["eta"]], 0.5), c = g(s[["c"]], 1))
  }
  kn_ref_build_mixture(cond$S, sp)
}
ref_background <- function(bg, S) {
  if (bg == "control_grf08") rv_landscape_grf(kn_ref_seed(sprintf("ls|%d|0|comp|1", S)), 0.8)
  else kn_ref_build_mixture(S, kn_ref_spec_mg(J = 3, patch = 4, tau = 0.3))
}
for (cond in inp$conditions) {
  K <- inp$K[[cond$id]]
  r <- tryCatch({
    obj <- if (cond$kind == "M") ref_mixture(cond) else
      kn_ref_build_driver(ref_background(cond$background, cond$S), cond$S, cond$driver_kind, cond$m, E = cond$E)
    list(f = kn_ref_fitness(obj, K), attempt = obj$attempt)
  }, error = function(e) list(error = conditionMessage(e)))
  res[[cond$id]] <- r
  cat(cond$id, if (is.null(r$error)) "ok" else paste("ERROR", r$error), "\n")
}
saveRDS(res, file.path(STUDY, "landscape", "checks", "out", "K2_ref.rds"))
