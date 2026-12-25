source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
source("R/kn_n6_dense_moves.R")
source("R/kn_n7_dense_model.R")
source("R/kn_n7_dense_moves.R")
source("R/kn_n7_dense_cond.R")
source("R/kn_n8_dense_model.R")
source("R/kn_n8_dense_tail.R")
source("R/kn_n8_dense_score.R")
source("R/kn_n6_kernel.R")
source("R/kn_n8_pilot.R")
kn_run2_assert_guard()
M<-function(x)mpfr(x,160L)
options(digits=16)
egap<-pgap<-tgap<-0
for(a in d8_cases(FALSE)){
 K<-rep(a$tab$K,each=3);band<-rep(a$tab$b,each=3);n<-length(K)
 s<-if(a$free)c(.0001,.0002,.001,.5)[band] else rep(.01,n)
 d<-a$d;z<-matrix(FALSE,n,d)
 for(i in seq_len(n)){
  eligible<-which(a$K==K[i]);z[i,]<-a$bits[eligible[1+((i-1)%%length(eligible))],]
 }
 x<-log(s);e<-matrix(.021*sin(seq_len(n*d)*.8)+.024*cos(seq_len(n*d)*.49),n,d)
 if(a$free)e[1,]<-c(.025,-.03)
 W<-seq_len(n)/sum(seq_len(n));roots<-rep(seq_len(ceiling(n/2)),each=2,length.out=n)
 s0<-list(g=list(x=x,e=e,z=z),W=W,L=-3)
 tab<-matrix(0,n,nrow(a$bits))
 for(i in 1:n){
  sd<-M(s[i]);wide<-sqrt(sd^2+M(".35")^2)
  lm<-M(rep(0,nrow(a$bits)))
  for(j in 1:d){
   u<-M(e[i,j]);narrow<-log(M(".95")/sd)-u^2/(2*sd^2)
   broad<-log(M(".05")/wide)-u^2/(2*wide^2)
   lm<-lm+narrow+M(a$bits[,j])*(broad-narrow)
  }
  ii<-a$K==K[i];v<-exp(lm[ii]-max(lm[ii]))
  tab[i,ii]<-as.numeric(v/sum(v))*W[i]
 }
 for(tt in c(0,.25,.99,1)){
  scored<-d8_cond(a,s0,tt,2L)
  pgap<-max(pgap,abs(tab-scored$W))
  stopifnot(identical(as.integer(scored$b),as.integer(band)),max(abs(rowSums(tab)-W))<1e-12)
 }
 # Reproduce all component/assignment/scale and founder ESS values using
 # the independent restricted-label table and the fixture's exact bit map.
 U<-cbind(sapply(1:a$H,function(j)W*(K==a$tab$K[j]&band==a$tab$b[j])),
  sapply(0:d,function(k)rowSums(tab[,rowSums(a$bits)==k,drop=FALSE])),
  sapply(1:4,function(i)W*(band==i)),tab%*%a$bits,tab,rowSums(tab[,scored$A<.01,drop=FALSE]))
 U<-U[,colSums(U)>=.01,drop=FALSE]
 eff<-function(v){y<-M(v);as.numeric(sum(y)^2/sum(y^2))}
 anc<-function(v)eff(vapply(unique(roots),function(i)sum(v[roots==i]),0))
 comp<-d8_ess(a,scored,scored,roots)
 egap<-max(egap,abs(comp$ce-min(apply(U,2,eff))),abs(comp$founder-min(apply(U,2,anc))))
 q<-d8_obs(d8_laws(a,scored))
 tails<-d8_tail(a,scored,q)
 for(j in 1:d){
   start<-2*((j-1)%/%2)+1L;h<-d6_pair(a,start,1,if(a$free)x else d4_m)$h
   branch<-1+a$bits[,start]+2*a$bits[,start+1]
   code<-1+(j-1)%%2
   extract<-function(s)matrix(unlist(lapply(h,"[[",s)),ncol=4)[,branch,drop=FALSE]
   mu<-extract(paste0("m",code));sig<-sqrt(extract(paste0("v",code)))
   if(!a$free){
    mu<-matrix(rep(c(mu),each=n),n);sig<-matrix(rep(c(sig),each=n),n)
   }
   for(side in 1:2){
    zval<-(M(log1p(q[j,3+side]))-M(c(mu)))/M(c(sig))
    F<-erfc(if(side==1)-zval/sqrt(M(2)) else zval/sqrt(M(2)))/2
    v<-rowSums(tab*matrix(as.numeric(F),n))
    obs<-tails[[2*(j-1)+side]]
    tgap<-max(tgap,abs(obs$w-v),abs(eff(v)-e8_ess(obs$w)),abs(anc(v)-d7_ancestor(obs$w,roots)[1]))
   }
 }
 Wsp<-list(b=t(z));sz<-colSums(Wsp$b)
 for(j in 1:d){
  reference<-vapply(1:n,function(i){
    ks<-pmin(3,sz[i]-z[i,j]+0:1);ad<-(0:1)[ks==K[i]]
    if(length(ad)==2)2L else ad[1]
  },1L)
  stopifnot(identical(as.integer(e8_allow(Wsp,j)),reference))
 }
}
cat("RESTRICTED_LABEL maximum absolute",pgap,"componentESS",egap,"tailProbabilityAndESS",tgap,"\n")
stopifnot(pgap<1e-8,egap<1e-8,tgap<1e-8)
kn_run2_assert_guard()
