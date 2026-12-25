source("R/kn_boot_guard.R")
source("R/tests/kn_n7_dense_init.R")
for(a in d7_cases()) {
  h <- d7_reference(a,0,show=FALSE)
  stopifnot(abs(h$L)<1e-10,max(abs(h$K-dbinom(0:a$d,a$d,.05)))<1e-9)
  invisible(d7_refs(a))
}
n2_seed("N7","dense","identities")
for(method in 1:3)for(w in list(c(.25,.25,.25,.25),c(.06,.2,.35,.39),c(0,.8,.2,0))) {
  expectation <- rowMeans(replicate(4000,tabulate(d7_resample(w,method),4)))/4
  cat("RESET",method,w,expectation,"\n")
  stopifnot(max(abs(expectation-w))<.015)
}
stopifnot(max(abs(d7_ancestor(c(.2,.3,.5),c(1,1,4))-c(2,.5,2)))<1e-10,
          abs(d7_pool(log(c(2,3,4)))$L-log(3))<1e-10)
kn_run2_assert_guard()
