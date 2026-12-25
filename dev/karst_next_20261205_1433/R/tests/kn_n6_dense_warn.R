source("R/kn_boot_guard.R")
source("R/tests/kn_n6_dense_init.R")
source("R/kn_n6_dense_moves.R")
source("R/kn_n6_dense_sample.R")
options(warn=1)
for(a in d6_cases()[c(2,6)]) {
  a <- d6_fit(a)
  ref <- d6_refs(a)
  invisible(d6_sample(a,ref,"warning",2,256,1))
}
