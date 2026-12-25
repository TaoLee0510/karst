source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n9_partition.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)mpfr(x,192L)
pi1<-M(".05");pi0<-M(".95")
counts<-function(code,d)Reduce("+",lapply(0:(d-1),function(i)(code%/%2^i)%%2))
raw<-function(d,l)pi1^l*pi0^(d-l)
maxAbs<-maxRel<-0; cases<-0L
for(d in c(12L,32L)){
 ids<-if(d==12)0:(2^d-1) else c(0,2^(0:31),combn(2^(0:31),2,sum),2^32-1,7,2^31+5)
 K<-pmin(3,counts(ids,d))
 keys<-vector("list",4)
 for(k in 1:4){
  feasible<-ids[K==k-1]
  small<-unique(feasible[round(seq(1,length(feasible),length.out=min(4,length(feasible))))])
  keys[[k]]<-small
  sets<-list(numeric(0),small)
  if(d==12||k<4)sets<-c(sets,list(feasible,head(feasible,-1)))
  if(d==12&&k==4)sets<-c(sets,list(feasible[feasible!=2^d-1]))
  for(s in sets){
   l<-counts(s,d);total<-M(0)
   for(j in 0:d)if(min(3,j)==k-1)total<-total+(choose(d,j)-sum(l==j))*raw(d,j)
   ref<-c(raw(d,l),total);got<-p9_mass(d,k,s)
   dif<-abs(as.numeric(ref)-got);pos<-which(ref>0)
   maxAbs<-max(maxAbs,dif);maxRel<-max(maxRel,0,dif[pos]/as.numeric(ref[pos]));cases<-cases+1
   stopifnot(length(got)==length(ref),all(is.finite(got)),all(got>=0),all(got[ref==0]==0))
  }
 }
 # Each column keeps its count group and either the identical selected code or
 # the complement of all selected codes. Check both endpoints for every site.
 select<-unique(c(unlist(keys),ids[seq(1,length(ids),length.out=min(90,length(ids)))%/%1]))
 b<-sapply(select,function(z)(z%/%2^(0:(d-1)))%%2==1)
 g<-pmin(3,counts(select,d))+1L
 for(j in 1:d){
  expected<-vapply(seq_along(select),function(i){
    curr<-select[i];p<-keys[[g[i]]];base<-curr-as.double(b[j,i])*2^(j-1)
    id<-base+c(0,2^(j-1));h<-pmin(3,counts(id,d))+1L
    ok<-(0:1)[h==g[i] & (if(curr%in%p)id==curr else !id%in%p)]
    if(length(ok)==2)2L else ok[1]
  },1L)
  stopifnot(identical(as.integer(p9_allow(b,j,g,keys)),expected))
 }
}
stopifnot(maxAbs<1e-13,maxRel<1e-8)
cat("PRIOR_AND_MASK",cases,"maximum absolute",maxAbs,"relative",maxRel,"\n")
# Explicit factor replacements on unequal streams. Independent reference laws
# are defined by first drawing a parent, then child, then a conditional atom.
J<-rep(c(4L,1L,2L,3L),c(6,6,6,6));G<-c(8L,7L,8L,7L,8L,7L,2L,1L,2L,1L,2L,1L,
  3L,4L,3L,4L,3L,4L,6L,5L,6L,5L,6L,5L)
i<-seq_along(J);n<-length(i)
B<-sapply(1:4,function(j){u<-exp(sin(i*j*.7)*2+cos(j*G)*1.1+j*J*.11);u/sum(u)})
w<-drop(B%*%c(.1,.3,.25,.35))
fit<-p9_weights(J,G,B,w);maxW<-maxQ<-interaction<-0
mu<-sin(i*1.4)*.12+.01*J;sd<-.03+.015*(i%%5)
qfun<-function(u,p)uniroot(function(z)sum(u*pnorm(z,mu,sd))-p,c(-2,2),tol=1e-13)$root
for(j in 1:4){
 law<-function(atomWeights){
  wt<-M(atomWeights);total<-sum(wt)
  parents<-do.call(c,lapply(J,function(h)sum(wt[J==h])))
  children<-do.call(c,lapply(G,function(h)sum(wt[G==h])))
  list(P=parents/total,A=children/parents,F=wt/children)
 }
 a<-law(w);b<-law(B[,j])
 one<-list(mass=as.numeric(b$P*a$A*a$F),assign=as.numeric(a$P*b$A*a$F),shape=as.numeric(a$P*a$A*b$F))
 for(name in names(one)){
   observed<-fit[[name]][,j];ref<-one[[name]]
   maxW<-max(maxW,abs(ref-observed),abs(sum(observed)-1))
   for(p in c(.025,.975))maxQ<-max(maxQ,abs(qfun(ref,p)-qfun(observed,p)))
 }
 for(p in c(.025,.975)){
  q0<-qfun(w,p);dAll<-qfun(B[,j],p)-q0
  interaction<-max(interaction,abs(dAll-sum(vapply(one,function(u)qfun(u,p)-q0,0))))
 }
}
stopifnot(maxW<1e-12,maxQ<1e-11,interaction>.00001)
cat("CDF_SUBSTITUTION weight",maxW,"endpoint",maxQ,"largest observed interaction",interaction,"\n")
kn_run2_assert_guard()
