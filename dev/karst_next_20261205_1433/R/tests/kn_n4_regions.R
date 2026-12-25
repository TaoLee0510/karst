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
# Diagnostic only. Each proper q_j is q0 conditional on band j. The
# unchanged target is integrated on that support. The four Z_j add.
orig_z<-n4_z;orig_q<-n4_logq
cuts<-pnorm(log(c(.0001,.0002,.001,.01,.5)),r_m,1.5)
n4_z<-function(n){
  z<-orig_z(n)
  z[3,]<-qnorm(runif(n,cuts[j],cuts[j+1]),r_m,1.5)
  stopifnot(all(n4_band(z)==j))
  z
}
n4_logq<-function(B,x,z)orig_q(B,x,z)-log(diff(cuts)[j]/diff(range(cuts)))
for(p in c(3L,8L)){
  B<-n4_pairs(n4_search(n4_make(p,"B1"),FALSE))
  for(arm in 4:5)for(n in c(1024L,4096L)){
    bystream<-list()
    for(i in 1:4){
      U<-list()
      for(j in 1:4){
        V<-n4_smc(B,n,arm,i,paste0("band",j))
        U[[j]]<-V
        cat("STRATUM4",V$key,V$seed,V$logE,V$ess,V$top,V$anc,n4_vec(V$w,V$F),"\n")
      }
      W<-n4_pool(U);W$logE<-W$logE+log(4)
      key<-paste(B$key,arm,n,i,"strat",5,1,sep=":")
      bystream[[i]]<-W
      vals<-n4_diag(B,W,key)
      cat("STRAT4",key,vals,"\n")
    }
    key<-paste(B$key,arm,n,"pool","strat",5,1,sep=":")
    vals<-n4_diag(B,n4_pool(bystream),key)
    cat("STRAT4",key,vals,"\n")
  }
}
kn_run2_assert_guard()
cat("END REGIONS\n")
