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
# Supplemental terminal allocation logging only, after reassembly. No RNG here.
s6_original<-s6_run
s6_run<-function(B,...){
  V<-s6_original(B,...)
  w<-V$w
  lab<-c(2^(0:(B$n-1))%*%V$b)
  M<-rowsum(cbind(w,w*w,rep(1,length(w))),lab,reorder=FALSE)
  stopifnot(abs(sum(M[,1])-1)<1e-9)
  cat("ALLOC6",V$key,nrow(M),as.vector(rbind(as.numeric(rownames(M)),t(M))),"\n")
  # Recombine the conditional probabilities exactly for K=0,1,2,3+.
  r<-n4_resp(B,V$X,V$z)
  P<-rbind(rep(1,length(w)),matrix(0,3,length(w)))
  for(j in seq_len(B$n)){
    x<-r[j,];P<-rbind(P[1,]*(1-x),P[2,]*(1-x)+P[1,]*x,
                       P[3,]*(1-x)+P[2,]*x,P[4,]+P[3,]*x)
  }
  stopifnot(max(abs(colSums(P)-1))<1e-9)
  cat("RBK6",V$key,c(P%*%w),"\n")
  V
}
B<-s6_setup(n4_pairs(n4_search(n4_make(3L,"B1"),FALSE)))
for(a in c(2L,4L)){
 D<-lapply(1:4,function(i)s6_run(B,a,4096L,i,"main"))
 W<-n4_pool(D);W$b<-do.call(cbind,lapply(D,"[[","b"))
 cat("REPLAY6",a,n1_hash(list(W$X,W$b,W$z,W$w)),"\n")
}
kn_run2_assert_guard()
cat("END sparse_alloc12\n")
