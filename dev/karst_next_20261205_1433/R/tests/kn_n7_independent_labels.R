source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
source("R/kn_n7_dense_model.R")
source("R/kn_n7_dense_cond.R")
dyn.load(Sys.getenv("KN_N4_SO"))
kn_run2_assert_guard()
options(digits=16)
w<-c(.375,.125,.5)
worst<-0
for(a in d7_cases(FALSE)){
 d<-a$d;codes<-0:(2^d-1)
 bit<-sapply(1:d,function(i)floor(codes/2^(i-1))%%2==1)
 K<-rowSums(bit)
 g<-list(x=if(a$free)log(c(.0001,.01,.15)) else rep(log(.01),3),
         e=matrix(sin(seq_len(3*d)*.73)*.15,3,d))
 for(tt in c(.1,.75,1)){
  q<-d7_reference(a,tt,show=FALSE)
  for(D in 0:2){
   h<-d7_conditional(a,g,w,tt,q,D)
   tab<-matrix(0,length(codes),3)
   for(i in 1:3){
    s<-M(exp(g$x[i]));wide<-sqrt(s^2+M(".35")^2)
    e<-M(g$e[i,]);sds<-c(s,wide);broad<-M(".05");narrow<-M(".95")
    raw<-function(i){u<-c(narrow,broad)*phi(e[i]/sds)/sds;u/sum(u)}
    if(D==2){
      z<-do.call(c,pair(M(as.character(a$y[1:2])),s,M(as.character(a$rho)),M(as.character(tt)))$w)
      init<-as.numeric(z/sum(z))
    }else{
     if(D==1){
       y<-M(a$y[1])+M(a$rho)*(e[2]-M(a$y[2]))
       noise<-M(".05")^2*(1-M(a$rho)^2)/M(as.character(tt))
       z<-c(narrow,broad)*phi(y/sqrt(noise+sds^2))/sqrt(noise+sds^2);u<-z/sum(z)
     }else u<-raw(1)
     v<-raw(2);init<-as.numeric(c(u*v[1],u*v[2]))
    }
    prob<-init[(codes%%4)+1]
    if(d>2)for(j in 3:d){p<-as.numeric(raw(j));prob<-prob*p[1L+bit[,j]]}
    prob[length(prob)]<-prob[length(prob)]*exp(tt*a$tilt)
    tab[,i]<-prob/sum(prob)
    fullK<-vapply(0:d,function(k)sum(tab[K==k,i]),0)
    worst<-max(worst,max(abs(h$K[i,]-fullK)),max(abs(h$broad[i,]-drop(crossprod(tab[,i],bit)))))
   }
   worst<-max(worst,max(abs(drop(tab%*%w)-h$A)))
  }
 }
}
cat("DENSE_CONDITIONAL max abs, all tested allocations, K, marginals",worst,"\n")
stopifnot(worst<1e-10)
# The 32-state remainder uses complement of a disjoint portfolio. Calculate
# each Bernoulli product at 160 bits and aggregate by particle independently.
for(d in c(12L,32L)){
 p<-cbind(seq(.03,.96,length.out=d),rep(.01,d),rep(.8,d))
 if(d==32){p[1,3]<-1;p[2,3]<-0}
 z<-c(0,2^(d-1)+1,7)
 result<-.Call("n7_label",p,w,as.numeric(z))
 expectedCodes<-if(d==12)0:4095 else c(0,2^(0:31),unlist(lapply(1:31,function(i)2^i+2^(0:(i-1)))),
   vapply(0:31,function(i)sum(2^((i+0:2)%%32)),0),2^32-1,2^32)
 stopifnot(identical(as.numeric(expectedCodes),as.numeric(result[,1])))
 listed<-if(d==12)expectedCodes else head(expectedCodes,-1)
 m<-length(expectedCodes);ans<-matrix(0,m,4)
 for(i in 1:3){
   pr<-M(rep(1,length(listed)))
   for(j in 1:d){
    on<-floor(listed/2^(j-1))%%2==1
    h<-M(rep(p[j,i],length(listed)))
    h[!on]<-1-h[!on];pr<-pr*h
   }
   if(d==32)pr<-c(pr,1-sum(pr))
   v<-as.numeric(M(w[i])*pr);ans[,1]<-ans[,1]+v;ans[,2]<-ans[,2]+v^2
   whichCode<-match(z[i],listed,nomatch=m)
   ans[whichCode,3]<-ans[whichCode,3]+w[i];ans[whichCode,4]<-ans[whichCode,4]+w[i]^2
 }
 delta<-max(abs(ans-result[,-1]))
 cat("NATIVE_ALLOCATION",d,m,delta,"total",sum(result[,2]),"remainder",if(d==32)tail(result[,2],1) else 0,"\n")
 stopifnot(delta<1e-12,sum(result[,2])>1-1e-12)
}
kn_run2_assert_guard()
