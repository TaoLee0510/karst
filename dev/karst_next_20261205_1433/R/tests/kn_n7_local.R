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
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))

for(p in c(3L,8L)){
 B<-s6_setup(n4_pairs(n4_search(n4_make(p,"B1"),FALSE)))
 n<-256L
 for(a in c(3L,5L)){
    D<-lapply(1:4,function(i)s7_draw(B,a,n,i,"local"))
    H<-s7_common(B,D,B$key,"local",a,n,TRUE)
    for(i in 1:4){
      zz<-z7_local(B,D[[i]])
      cat("LOCAL7",D[[i]]$key,unname(zz),"\n")
    }
    W<-s7_join(D)
    lab<-H$A[[5]]$labs;R<-n4_resp(B,W$X,W$z)
    for(j in unique(c(1L,2L,10L,32L,33L,nrow(lab)-1L,if(p==3L)nrow(lab)))){
        x<-floor(lab[j,1]/2^(0:(B$n-1)))%%2
        u<-apply(R*x+(1-R)*(1-x),2,prod)
        stopifnot(abs(sum(u*W$w)-lab[j,2])<1e-10)
    }
    cat("LOCALREF7",B$key,a,H$price,H$hash,"\n")
 }
}
kn_run2_assert_guard()
cat("END local7\n")
