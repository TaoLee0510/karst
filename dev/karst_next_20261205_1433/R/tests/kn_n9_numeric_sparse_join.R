source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n4_smc.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n7_path.R")
source("R/kn_n8_path.R")
source("R/kn_n8_pilot.R")
source("R/kn_n9_kernel.R")
source("R/kn_n9_convert.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)mpfr(x,160L)
d<-12L;B<-list(n=d,fixed=TRUE,z=log(rep(.01,3)),kp=c(dbinom(0:2,d,.05),pbinom(2,d,.05,lower.tail=FALSE)))
J<-c(1,2,2,3,3,4,4);code<-c(0,1,2,3,5,7,15);R<-c(2,4,2,8,4,2,8)
count<-2L*R+c(1,2,0,7,3,1,5)
T<-data.frame(group=1:7,J=J,idx=c(1,1,2,1,2,1,2),code=code,R=R,count=count)
D<-list(T=T,keys=rep(list(numeric()),4))
known<-function(j,r,t){-78*(j-3)^2/8+sin(.9*r*t+j)*.65*t-.035*r*j+t*2.3}
U<-lapply(seq_len(max(R)),function(r){
 h<-T[T$R>=r,];m<-nrow(h);sz<-h$count%/%h$R+as.integer(h$count%%h$R>=r)
 groups<-rep(seq_len(m),sz);n<-length(groups)
 bits<-sapply(h$code,function(i)(i%/%2^(0:(d-1)))%%2==1)
 V<-list(X=matrix(seq_len(n),1,n),Z=matrix(B$z,3,n),E=matrix(0,d,n),b=bits[,groups,drop=FALSE],q=rep(0,n),L=rep(0,n))
 w<-unlist(lapply(sz,function(k)seq_len(k)/sum(seq_len(k))),use.names=FALSE)
 root<-rep(1:m,sz)
 cp<-lapply(1:8,function(t){
   ell<-known(h$group,r,t)
   list(le=ell,stat=rbind(bits,outer(1:4,h$J,"=="),bits))
 })
 list(V=V,T=h,z=groups,id=root,w=w,cp=cp)
})
# This fixture tests reassembly. It supplies an identity output coordinate in
# place of the physical fitness calculation, which consumes the real sparse model.
join<-s9_join;env<-new.env(parent=.GlobalEnv);env$n4_fx<-function(B,X)t(X);environment(join)<-env
W<-join(B,NULL,D,U,"numeric9")
evidence<-sapply(1:8,function(t){
  m<-do.call(c,lapply(T$group,function(i)sum(exp(M(known(i,1:R[i],t))))/R[i]))
  vapply(1:4,function(j)as.numeric(log(sum(m[J==j]))),0)
})
maxL<-max(abs(evidence-sapply(W$cp,"[[","L")));maxW<-maxGroup<-0
for(alt in c(FALSE,TRUE)){
 thermal<-if(alt)list(L=evidence+outer(1:4,1:8,function(j,t)sin(.37*j*t)*2)) else NULL
 v<-s9_apply(B,W,"numeric9",thermal)
 ell<-if(alt)thermal$L else evidence;T8<-exp(M(ell[,8]));T8<-T8/sum(T8)
 normal<-exp(M(evidence[,8]));dest<-lapply(seq_along(U),function(r){
    u<-U[[r]];i<-u$T$group[u$z];p<-J[i]
    M(u$w)*exp(M(known(i,r,8)))/M(R[i])/normal[p]*T8[p]
 })
 w<-as.numeric(do.call(c,dest))
 maxW<-max(maxW,abs(v$w-w),abs(sum(v$w)-1))
 pops<-vapply(dest,function(x)as.numeric(sum(x)),0)
 maxGroup<-max(maxGroup,abs(pops-v$island),
     abs(as.numeric(T8)-vapply(1:4,function(j)sum(v$w[v$J==j]),0)))
 stopifnot(length(unique(v$id))==sum(R))
}
cat("SPARSE_JOIN parentLogZ",maxL,"particle",maxW,"parentAndPopulationShare",maxGroup,
 "children",nrow(T),"parents",length(unique(J)),"independentChildPopulations",sum(R),"particles",sum(count),"\n")
stopifnot(max(maxL,maxW,maxGroup)<1e-10)
kn_run2_assert_guard()
