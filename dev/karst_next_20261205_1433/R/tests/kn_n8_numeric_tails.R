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
source("R/kn_n8_dense_paths.R")
kn_run2_assert_guard()
M<-function(x)mpfr(x,160)
Phi<-function(x)erfc(-x/sqrt(M(2)))/2
for(a in d8_cases(FALSE)){
 r<-d8_ref(a,1)
 for(site in 1:a$d){
  start<-2*((site-1)%/%2)+1L;end<-site-start+1
  state<-1+a$bits[,start]+2*a$bits[,start+1]
  h<-d6_pair(a,start,1,r$x)$h
  m<-sapply(h,"[[",paste0("m",end));v<-sapply(h,"[[",paste0("v",end))
  m<-matrix(m,ncol=4)[,state,drop=FALSE];s<-sqrt(matrix(v,ncol=4)[,state,drop=FALSE])
  logit<-function(p)log(p/(1-p))
  for(side in 1:2){
   prob<-c(.025,.975)[side]
   quantile<-r$obs[site,c(4,5)[side]]
   z<-(M(log1p(quantile))-M(c(m)))/M(c(s))
   # Complementary normal probabilities are computed in their own tail.
   tail<-matrix(as.numeric(Phi(if(side==1)z else -z)),nrow(r$W))
   target<-if(side==1)prob else 1-prob
   cdf<-sum(tail*r$W)
   cell<-vapply(1:a$H,function(i){
      active<-outer(r$b==a$tab$b[i],a$K==a$tab$K[i],"&")
      sum(r$W[active]*tail[active])
   },0)
   stopifnot(abs(cdf-target)<1e-8,abs(sum(cell)-cdf)<1e-12)
   if(a$id=="T33")cat("T33_TAIL",site,side,"endpoint",quantile,"regionalMass",r$P,
      "tailFractions",cell/cdf,"\n")
   # Derivative of a mixture quantile to a log regional normalizer shift.
   density<-sum(c(r$W)*dnorm(log1p(quantile),c(m),c(s)))/(1+quantile)
   F<-if(side==1)cell/r$P else 1-cell/r$P
   j<-which.max(abs(r$P*(F-prob)))
   perturb<-function(eps){
     wt<-r$W
     mask<-outer(r$b==a$tab$b[j],a$K==a$tab$K[j],"&")
     wt[mask]<-wt[mask]*exp(eps);wt<-wt/sum(wt)
     uniroot(function(x)sum(c(wt)*pnorm(log1p(x),c(m),c(s)))-prob,
            c(-.95,4),tol=1e-13)$root
   }
   predicted<- -r$P[j]*(F[j]-prob)/density
   fd<-(perturb(.00001)-perturb(-.00001))/.00002
   stopifnot(abs(fd-predicted)<1e-7)
  }
 }
}
# Regions with different allocated counts must carry their regional evidence
# into the pooled samples and give duplicate island roots distinct namespaces.
size<-c(4L,8L,6L,14L);m<-c(.02,.09,.71,.18)
pairs<-lapply(1:4,function(i){
 vals<-lapply(1:8,function(k){
  n<-size[i];w<-seq_len(n)/sum(seq_len(n));L<-log(m[i])+.25*k*i
  list(L=L,W=w,root=rep(1L,n),g=list(e=matrix(i,n,2),z=matrix(0,n,2),x=rep(log(.01),n)),island=c(.3,.7))
 })
 list(levels=vals)
})
mix<-d8_join(pairs)
for(k in 1:8){
 z<-M(m)*exp(M(.25)*k*(1:4));pr<-as.numeric(z/sum(z));truth<-log(sum(z))
 est<-mix[[k]]
 stopifnot(abs(est$L-as.numeric(truth))<1e-12,length(unique(est$root))==4)
 for(i in 1:4)stopifnot(abs(sum(est$W[est$g$e[,1]==i])-pr[i])<1e-12)
 stopifnot(max(abs(est$island-as.numeric(rep(pr,each=2)*rep(c(.3,.7),4))))<1e-12)
}
for(n in c(32,256,1024))for(score in list(c(2,5,7,11),c(0,0,0,1),c(.0001,.99,.01,0))){
 allocation<-d8_equip(n,score)
 floor2<-2*max(1,floor(.25*n/(2*length(score))))
 ideal<-floor2+(n-length(score)*floor2)*score/sum(score)
 stopifnot(sum(allocation)==n,all(allocation%%2==0),all(allocation>=floor2),max(abs(allocation-ideal))<=2)
}
cat("FINITE_TAILS full regional CDFs, tail sensitivities, variable-size merging and floor allocations passed\n")
kn_run2_assert_guard()
