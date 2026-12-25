source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")

for(p in c(3L,8L)){
  B<-n4_pairs(n4_search(n4_make(p,"B1"),FALSE));B$mask<-n5_mask(B,B$A)
  for(act in c("A","B","C","D","all"))for(power in if(act=="all")c(1,2,4) else 1){
    for(i in 1:4){
      w<-n5_smc(B,256L,4,i,"screen",power,act)
      cat("SCREEN5",w$key,w$seed,w$logE,w$ess,w$top,w$anc,n4_vec(w$w,w$F),"\n")
    }
  }
}
kn_run2_assert_guard()
cat("END SCREEN\n")
