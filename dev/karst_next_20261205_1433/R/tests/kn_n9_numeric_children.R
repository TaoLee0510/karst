source("R/kn_boot_guard.R")
source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_paths.R")
kn_run2_assert_guard()
options(digits=16)
ref<-read.delim("log/N9_20261216/numericTruth/reference.tsv",check.names=FALSE)
maxDraw<-maxEvidence<-maxRatio<-maxBalance<-0
for(a in d9_cases(FALSE)){
 K<-a$K;z<-a$bits;N<-nrow(z)
 ix<-seq_len(N)
 tr<-list(mass=(seq_len(N)+1)^2/sum((seq_len(N)+1)^2),v=cbind(joint=seq_len(a$H)),pick=(seq_len(N)%%3)!=0,pop=rep_len(c(2,4,8),a$H))
 for(A in 0:3)for(B in c(FALSE,TRUE)){
  p<-d9_layout(a,tr,256,A,B)
  stopifnot(all(p$size>=2*p$m),sum(p$size)==256,all(p$size%%p$m==0),!anyDuplicated(unlist(p$group)),
   setequal(unlist(p$group),ix))
  for(j in seq_along(p$group)){
    ids<-p$group[[j]]
    stopifnot(all(K[ids]+1==p$k[j]),abs(p$prior[j]-sum(a$prior[ids]))<1e-12)
  }
 }
 for(t in c(0,.0001,.25,1)){
  h<-d9_kernel(a,t);record<-ref[ref$id==a$id &ref$t==t&ref$K==-1,]
  truth<-record$L+log(as.numeric(record[paste0("c",0:(N-1))]))
  maxEvidence<-max(maxEvidence,abs(h$L+t*log(2.7)-truth))
  set.seed(55321);draw<-d9_draw(a,h,ix,N,code=ix)
  set.seed(55321);rn<-matrix(rnorm(N*a$d),N)
  for(i in ix)for(j in seq(1,a$d,2)){
   ids<-j:(j+1);D<-diag(.01^2+.35^2*z[i,ids]);S<-.05^2*matrix(c(1,a$rho,a$rho,1),2)
   V<-solve(solve(D)+t*solve(S));mu<-V%*%(t*solve(S,a$y[ids]))
   expected<-mu+t(chol(V))%*%rn[i,ids]
   maxDraw<-max(maxDraw,abs(expected-draw$e[i,ids]))
  }
  for(k in seq_len(a$H)){
   ids<-which(K==k-1)
   q<-d9_target(a,tr,ids)
   for(r in seq_along(ids))for(s in which(q[r,]>0)){
    j<-ids[r];l<-ids[s];D<-sqrt(.01^2+.35^2*z[j,]);U<-sqrt(.01^2+.35^2*z[l,])
    x<-draw$e[j,];y<-x*U/D
    ell<-function(v)sum(vapply(seq(1,a$d,2),function(i){u<-v[i:(i+1)]-a$y[i:(i+1)]
      -sum(u*solve(.05^2*matrix(c(1,a$rho,a$rho,1),2),u))/2},0))
    logTarget<-function(i,v)log(a$prior[i])+sum(dnorm(v,0,sqrt(.01^2+.35^2*z[i,]),log=TRUE))+t*ell(v)
    ratio<-log(a$prior[l]/a$prior[j])+log(q[s,r]/q[r,s])+t*(ell(y)-ell(x))
    jac<-sum(log(U/D))
    direct<-logTarget(l,y)-logTarget(j,x)+jac+log(q[s,r]/q[r,s])
    maxRatio<-max(maxRatio,abs(ratio-direct)/max(1,abs(direct)))
    lhs<-logTarget(j,x)+log(q[r,s])+min(0,ratio)
    rhs<-logTarget(l,y)+jac+log(q[s,r])+min(0,-ratio)
    maxBalance<-max(maxBalance,abs(lhs-rhs)/max(1,abs(lhs)))
   }
  }
 }
}
cat("DENSE_CHILD actual draw",maxDraw,"full-assignment logZ",maxEvidence,"Jacobian ratio scaled",maxRatio,"detailed balance scaled",maxBalance,"\n")
stopifnot(max(c(maxDraw,maxEvidence,maxRatio,maxBalance))<1e-7)
kn_run2_assert_guard()
