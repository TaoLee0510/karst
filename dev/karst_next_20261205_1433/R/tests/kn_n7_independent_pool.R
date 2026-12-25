source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n2_integrals.R")
source("R/kn_n4_smc.R")
source("R/kn_n7_dense_model.R")
source("R/kn_n7_dense_moves.R")
source("R/kn_n7_path.R")
kn_run2_assert_guard()
M<-function(x)mpfr(x,160L)
gap<-0
for(J in c(1L,4L,8L,16L)){
 # The islands exchange dominance repeatedly. Each state's conditional
 # expectation, normalizer and founder labels are traceable independently.
 island<-lapply(seq_len(J),function(i){
   k<-1:8
   Z<-1000+cos(.81*i*k)*i*20
   C<-rbind(Z,c(i*k),cos(k+i))
   w<-c(.11,.89)
   list(C=C,w=w,id=c(1L,1L),X=matrix(c(i,-i),1),z=matrix(0,3,2),F=matrix(0,2,2),
        logE=Z[8],b=matrix(FALSE,1,2))
 })
 fx<-s7_draw; env<-new.env(parent=.GlobalEnv);environment(fx)<-env
 env$s7_path<-function(B,arm,n,key,J,mode,reps,method,threshold,stress){
    i<-as.integer(tail(strsplit(key,":",fixed=TRUE)[[1]],1))
    island[[i]]
 }
 ans<-fx(list(key="artificial"),3L,2L*J,1L,J=J)
 for(k in 1:8){
    inDense<-lapply(island,function(s)list(L=s$C[1,k],g=list(e=t(s$X),z=t(s$b),x=c(1,1)),
                                          W=s$w,root=s$id))
    merge<-d7_merge(inDense)
    Z<-do.call(c,lapply(island,function(s)exp(M(s$C[1,k]))))
    share<-Z/sum(Z)
    val<-as.numeric(do.call(c,lapply(2:3,function(j)sum(share*M(vapply(island,function(s)s$C[j,k],0))))))
    expected<-c(as.numeric(log(sum(Z)/J)),val)
    gap<-max(gap,abs(ans$C[,k]-expected),abs(merge$L-expected[1]),abs(merge$island-as.numeric(share)))
    dest<-as.numeric(rep(share,each=2)*M(rep(c(.11,.89),J)))
    gap<-max(gap,abs(merge$W-dest))
    stopifnot(length(unique(merge$root))==J)
    if(k==8){gap<-max(gap,abs(ans$w-dest));stopifnot(length(unique(ans$id))==J)}
 }
}
cat("ISLAND_MERGE maximum error",gap,"across 1,4,8,16 islands and eight checkpoints\n")
stopifnot(gap<1e-9)
kn_run2_assert_guard()
