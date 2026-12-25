# C3 phase 2: C2's RNGkind fix. Build a D+K mixture, a continuous mixed GRF and a context driver
# under the default kind and under other kinds; compare; report the kind left in the session.
study <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
source(file.path(study, "R", "kn_guard.R"))
kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"),
                 allowed = c(study, "/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code"))
code <- file.path(study, "landscape", "code")
Sys.setenv(ROUND_HOME = code, RVSIM_LIB = file.path(study, "build", "lib_rvsim_kn"))
source(file.path(code, "sim", "sim_api.R")); source(file.path(code, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
build <- function() {
  a <- kn_landscape(kn_spec_mixture(components = c("D:weak@0.4", "K:k4"), patch = 4), 160351L)
  b <- kn_landscape(kn_spec_mixture(J_set = 2:6, continuous = TRUE, patch = 2, boundary = "sharp"), 160352L)
  v <- kn_driver(kn_control_grf(160353L, 0.8), 160353L, kinds = "context", effect = 2, iso = TRUE)
  list(a, b, v)
}
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); ref <- build()
for (k in list(c("Knuth-TAOCP-2002", "Box-Muller", "Rounding"), c("L'Ecuyer-CMRG", "Ahrens-Dieter", "Rejection"),
               c("Mersenne-Twister", "Inversion", "Rounding"))) {
  suppressWarnings(RNGkind(k[1], k[2], k[3])); set.seed(5)
  x <- build()
  cat(paste(k, collapse = "/"), ": identical =", identical(x, ref), "; kind after:", paste(RNGkind(), collapse = "/"), "\n")
}
