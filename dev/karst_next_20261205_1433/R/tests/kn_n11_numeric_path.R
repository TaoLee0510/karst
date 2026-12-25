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
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_kernel.R")
source("R/kn_n11_train.R")
source("R/kn_n11_move.R")
source("R/kn_n11_founder.R")
source("R/kn_n11_alloc.R")
source("R/kn_n11_path.R")
kn_run2_assert_guard()
options(digits=16)
B<-e8_case(3L,2L)
P<-readRDS("log/N11_20261216/train11/fixed2_12_B1.rds")
P$grid<-rep(list(c(0,.01,e8_stops)),4);P$reps<-rep(1,4);P$hot<-rep(TRUE,4)
keys<-list(numeric(),1,numeric(),numeric());target<-list(numeric(),numeric(),c(3,5,9),numeric())
J<-c(1,2,2,3,4);counts<-c(7,9,13,19,35)
T<-data.frame(J=J,idx=c(1,1,2,1,1),code=c(-1,1,-1,-1,-1),group=seq_along(J),k=J,h=0,
  m=unlist(lapply(1:4,function(j)p9_mass(B$n,j,keys[[j]]))),count=counts,R=2L,target=2L,tilted=lengths(target)[J])
D<-list(T=T,keys=keys,targets=target)
# The suite fixes two mechanisms to obtain a known full path: a bounded
# synthetic tilt and identity rejuvenation. Start, ancestry-aware resampling,
# region normalizers, integer allocation, checkpoint updates and pooling are
# the study implementations. Conditional states stay fixed between resets.
env<-new.env(parent=.GlobalEnv)
env$c11_start<-function(B,P,n,u,D,r,aux){
 z<-c11_start(B,P,n,u,D,r,aux)
 z$V$L<-seq(-110,70,length.out=n)+.17*u$group+r*.97
 env$start[[u$group]]<-z;z
}
env$s9_sweep<-function(B,V,...)V
env$s6_update<-function(B,V,...)list(V=V)
env$f11_reset<-function(B,P,V,ix,lw,id,aware){
 z<-f11_reset(B,P,V,ix,lw,id,aware)
 caller<-parent.frame()
 env$resets[[length(env$resets)+1L]]<-list(group=caller$l,t=caller$a,pick=z$pick,q=z$q)
 z
}
path<-s11_path;environment(path)<-env
mx<-0;resetN<-0;weightN<-0
for(F in 4:8){
 f<-c(0,.1,.2,.3,.2)[F-3]
 rank<-vector("list",2L);byRank<-vector("list",2L)
 for(r in 1:2){
  env$start<-list();env$resets<-list()
  act<-path(B,P,D,r,paste("weighttest",F),0L,F)
  s<-env$start;logc<-matrix(0,nrow(T),8);end<-es<-list()
  for(j in 1:nrow(T)){
    v<-s[[j]];n<-length(v$V$L);rem<-max(1L,min(counts[j]-1,floor(counts[j]*f+.5)))
    expect<-if(f>0){if(r==2L)rem else counts[j]-rem}else if(r==1L)ceiling(counts[j]/2)else floor(counts[j]/2)
    stopifnot(n==expect)
    alpha<-if(f>0)n/counts[j] else .5
    # Keep absolute masses per particle throughout, in direct linear arithmetic.
    w<-alpha*T$m[j]*exp(v$logratio)/n
    L<-v$V$L;id<-seq_len(n);old<-0;ptr<-0L
    for(t in P$grid[[J[j]]][-1]){
      w<-w*exp((t-old)*L);old<-t
      for(q in env$resets)if(q$group==j&&q$t==t){
         w<-w[q$pick]/(n*q$q[q$pick]);L<-L[q$pick];id<-id[q$pick]
         resetN<-resetN+1L
      }
      if(t%in%e8_stops){ptr<-ptr+1L;logc[j,ptr]<-log(sum(w));mx<-max(mx,abs(act$cp[[ptr]]$le[j]-log(sum(w))-log(2)))}
    }
    mask<-which(act$z==j)
    mx<-max(mx,abs(act$w[mask]-w/sum(w)))
    stopifnot(identical(as.numeric(id+min(mask)-1),as.numeric(act$id[mask])))
    end[[j]]<-w;weightN<-weightN+n
  }
  rank[[r]]<-act;byRank[[r]]<-list(logc=logc,end=end)
 }
 all<-s9_join(B,P,D,rank,"syntheticWeight")
 expected<-sapply(1:8,function(t)vapply(1:4,function(j)log(sum(unlist(lapply(byRank,function(x)exp(x$logc[J==j,t]))))),0))
 mx<-max(mx,abs(expected-sapply(all$cp,"[[","L")))
 absolute<-unlist(lapply(byRank,function(x)x$end))
 mx<-max(mx,abs(all$base-absolute/exp(expected[all$J,8])))
}
cat("PATH_CORRECTION 5 rules",resetN,"actual corrected or ordinary resampling events;",weightN,"final particles; maximum",mx,"\n")
stopifnot(resetN>=20,mx<1e-9)
kn_run2_assert_guard()
