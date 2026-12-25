source("R/kn_boot_guard.R")
options(warn=1)
source("R/tests/kn_n6_dense_init.R")
source("R/kn_n6_dense_moves.R")
source("R/kn_n6_dense_sample.R")
for(a in d6_cases()[c(2,6)]) {
  a <- d6_fit(a)
  for(A in if(a$free)1:3 else 1) {
    ref <- d6_refs(a,FALSE,A)
    for(B in 0:3)for(r in 1:4) {
      o <- d6_sample(a,ref,"screen",if(B)2 else 1,256,r,A,B)
      h <- o$levels[[8]]
      cat("AB",a$id,A,B,r,o$valid,h$L-ref[[8]]$L,max(abs(h$p-ref[[8]]$p)),h$omitted,"\n")
    }
  }
}
kn_run2_assert_guard()
