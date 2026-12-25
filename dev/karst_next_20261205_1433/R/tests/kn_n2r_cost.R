source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2_restart.R")
kn_run2_assert_guard()
options(digits=11,width=200)
for(p in c(3L,8L,18L,22L))for(k in c("control","B1",if(p==3L)c("A2","C1","D2"))){
  b<-r_sparse_fit(p,k)
  id<-r_T10_check(b)
}
cat("All sparse identities passed\n")
