source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n8_evidence.R")
kn_run2_assert_guard()
options(digits=16)
M <- function(x) mpfr(x,160L)
u <- c(.10,.25,.50,.75,.90,.95,.99,1)
grid <- c(0,u)
priorC <- c(.31,.13,.08,.48)
priorS <- c(.03,.07,.21,.69)
q <- M(c(".0002",".012",".17",".04",".23",".5478"))
stopifnot(abs(sum(q)-1)<1e-38)
make <- function(g,cost,mass,pilot=NULL){
  E <- M(cost)
  Z <- do.call(c,lapply(g,function(t)sum(q*exp(M(t)*E))))
  weights <- lapply(g,function(t){P<-q*exp(M(t)*E);P/sum(P)})
  construct <- function(P,dup,reverse=FALSE){
   index<-rep(seq_along(E),dup); if(reverse)index<-rev(index)
   list(L=cost[index],w=as.numeric(P[index]/dup[index]))
  }
  A<-lapply(weights,construct,dup=c(1,3,1,4,2,3))
  B<-lapply(weights,construct,dup=c(4,2,5,1,2,3),reverse=TRUE)
  obj<-z8_evidence(g,A,B,log(mass),pilot=pilot)
  truth<-as.numeric(log(Z)+log(M(mass)))
  h<-vapply(weights,function(P)as.numeric(sum(P*E)),0)
  TI<-log(mass)+c(0,cumsum(diff(g)*(head(h,-1)+tail(h,-1))/2))
  delta<-max(abs(c(obj$forward-truth,obj$reverse-truth,obj$bridge-truth,obj$ti-TI)))
  step<-obj$steps
  stopifnot(isTRUE(obj$valid),delta<1e-8,all(is.finite(step$ess_a)),all(is.finite(step$ess_b)))
  for(i in seq_along(diff(g))){
   inc<-log(Z[i+1]/Z[i]); x<-M(diff(g)[i])*E
   av<-sum(weights[[i]]/(1+exp(inc-x)))
   bv<-sum(weights[[i+1]]/(1+exp(x-inc)))
   stopifnot(abs(av-bv)<1e-35,abs(as.numeric(av+bv)-step$overlap[i])<1e-8)
  }
  list(obj=obj,truth=truth,delta=delta)
}
E0<-c(-228,12,-1.6,-.05,3,29)
expected<-got<-matrix(0,16,length(grid));mx<-0
for(k in 1:4)for(j in 1:4){
 r<-k+4*(j-1);mass<-priorC[k]*priorS[j]
 v<-E0/(k+j)+.7*k-.3*j
 u<-make(grid,v,mass)
 expected[r,]<-u$truth;got[r,]<-u$obj$bridge;mx<-max(mx,u$delta)
}
combine<-function(x)apply(x,2,function(a)as.numeric(log(sum(exp(M(a))))))
combined<-max(abs(combine(expected)-combine(got)))
stopifnot(abs(combine(got)[1])<1e-12,combined<1e-10)
for(offset in c(-1000,-2,2,1000)){
 test<-make(grid,E0,.15,rep(offset,length(grid)-1));mx<-max(mx,test$delta)
}
shift<-make(grid,E0+123,.15); base<-make(grid,E0,.15)
stopifnot(max(abs(shift$obj$bridge-base$obj$bridge-123*grid))<1e-8)
tigrids<-c(17,65,257)
tiError<-vapply(tigrids,function(n){
 u<-make(seq(0,1,length.out=n),E0,.15)
 abs(tail(u$obj$ti-u$truth,1L))
},0)
stopifnot(all(diff(tiError)<0),tiError[3]<.005)
cat("REGIONAL_BRIDGE rows",16,"checkpoints",length(grid),"maximum",mx,"pooled",combined,
    "TI grids",tigrids,"errors",tiError,"\n")
A<-rep(list(list(L=c(-2000,-2000),w=c(.3,.7))),2)
B<-rep(list(list(L=c(2000,2000,2000),w=c(.17,.29,.54))),2)
bad<-z8_evidence(c(0,1),A,B,0)
cat("NO_OVERLAP valid",bad$valid,"log-overlap",bad$steps$log_overlap,"log-bridge",bad$bridge[2],"TI gap",bad$gap,"\n")
stopifnot(!bad$valid,abs(bad$bridge[2])<1e-7,bad$steps$log_overlap < -1000,is.na(bad$gap))
kn_run2_assert_guard()
