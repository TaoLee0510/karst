source("R/kn_boot_guard.R")
source("R/tests/kn_n7_dense_init.R")
source("R/kn_n6_dense_score.R")
source("R/kn_n7_dense_cond.R")
source("R/kn_n7_dense_moves.R")
source("R/kn_n7_dense_score.R")
# Independent C/D estimator smoke checks, no comparison decisions.
for(a in d7_cases()[c(2,6,7)]) {
  a <- d6_fit(a)
  ref <- d7_refs(a)
  S <- lapply(1:4,function(r)d7_stream(a,"estimate",d7_config(3,islands=1),256,r))
  for(arm in 3:5) {
    h <- d7_fits(a,S,ref,arm,256,0)
    stopifnot(all(is.finite(c(h$err,h$spread,h$anc,h$ce))))
    cat("ESTIMATOR",a$id,arm,h$cpu,h$err,h$spread,"\n")
  }
}
kn_run2_assert_guard()
