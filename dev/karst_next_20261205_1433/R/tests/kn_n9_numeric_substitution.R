source("R/kn_boot_guard.R")
source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_cond.R")
kn_run2_assert_guard()
options(digits=16)
M<-function(x)Rmpfr::mpfr(x,160L)
oracle<-read.delim("log/N9_20261216/numericTruth/reference.tsv",check.names=FALSE)
maxH<-maxQ<-maxNorm<-0
for(a in d9_cases(FALSE)){
 d<-a$d;nc<-a$nc
 # Represent every exact pattern; include multi-assignment complement strata.
 code<-rep(1:nc,each=2);n<-length(code);z<-a$bits[code,,drop=FALSE]
 x<-matrix(.065*sin(seq_len(n*d)*.91)+.033*cos(seq_len(n*d)*.36),n,d)
 g<-list(z=z,e=x,x=rep(log(.01),n))
 groups<-unlist(lapply(split(1:nc,a$K),function(ids){if(length(ids)==1)list(ids) else list(ids[1],ids[-1])}),recursive=FALSE)
 subgroup<-vapply(code,function(i)which(vapply(groups,function(s)i%in%s,TRUE)),1L)
 w<-seq_len(n)/sum(seq_len(n))
 s<-list(g=g,W=w,L=0,sub=subgroup,groups=groups)
 h<-d9_cond(a,s,1L,3L);side<-matrix(0,n,nc)
 for(i in 1:n){
   ids<-groups[[subgroup[i]]]
   raw<-vapply(ids,function(k){
    sd<-sqrt(.01^2+.35^2*a$bits[k,])
    log(a$prior[k])+sum(dnorm(x[i,],0,sd,log=TRUE))
   },0)
   p<-exp(M(raw)-max(M(raw)));side[i,ids]<-w[i]*as.numeric(p/sum(p))
 }
 maxH<-max(maxH,abs(side-h$W))
 truth0<-oracle[oracle$id==a$id & oracle$t==1 & oracle$K==-1,]
 base<-as.numeric(truth0[paste0("c",0:(nc-1))]);kr<-a$K+1
 p0<-vapply(1:a$H,function(k)sum(base[kr==k]),0)
 q<-list(A=base,P=p0);got<-d9_split(a,g,h,q,d9_kernel(a),3,256)
 post<-colSums(side);pp<-vapply(1:a$H,function(k)sum(post[kr==k]),0)
 # Four combinations of region and conditional assignment factors.
 paths<-list(base,base/p0[kr]*pp[kr],post/pp[kr]*p0[kr],post)
 maxNorm<-max(maxNorm,abs(vapply(paths,sum,0)-1))
 trueLaw<-lapply(1:d,function(i){
  j<-if(i%%2)i+1 else i-1
  ij<-c(i,j);S<-.05^2*matrix(c(1,a$rho,a$rho,1),2)
  R<-.05^2*(1-a$rho^2)
  mu<-sd<-matrix(0,n,nc);mm<-ss<-numeric(nc)
  for(k in 1:nc){
   D<-diag(.01^2+.35^2*a$bits[k,ij]);V<-solve(solve(D)+solve(S))
   mm[k]<-(V%*%solve(S,a$y[ij]))[1];ss[k]<-sqrt(V[1,1])
   v<-1/(1/D[1,1]+1/R);sd[,k]<-sqrt(v)
   mu[,k]<-v/R*(a$y[i]-a$rho*(a$y[j]-x[,j]))
  }
  list(mu=mu,sd=sd,mm=mm,ss=ss)
 })
 endpoint<-function(w,mu,sd,p){
   uniroot(function(y)sum(w*pnorm(y,mu,sd))-p,c(-4,4),tol=1e-13)$root |> expm1()
 }
 all<-do.call(cbind,lapply(0:7,function(k){
  pat<-paths[[1+k%%4]]
  unlist(lapply(c(.025,.975),function(p)vapply(trueLaw,function(L){
   if(k<4)return(endpoint(pat,L$mm,L$ss,p))
   weight<-sweep(side,2,pat/post,"*")
   endpoint(weight,L$mu,L$sd,p)
  },0)))
 }))
 delta<-all-all[,1]
 inter<-delta[,8]-delta[,2]-delta[,3]-delta[,5]
 want<-c(apply(abs(delta[,c(2,3,5,8)]),2,max),max(abs(inter)))
 maxQ<-max(maxQ,abs(got-want))
 empty<-h;empty$A[1]<-0
 stopifnot(all(is.na(d9_split(a,g,empty,q,d9_kernel(a),3,256))))
 cat("DENSE_SUBSTITUTION",a$id,"comparison",max(abs(got-want)),"full",want[4],"interaction",want[5],"\n")
}
cat("SUBSTITUTION_MAX",maxH,maxQ,maxNorm,"\n")
stopifnot(max(maxH,maxQ,maxNorm)<1e-7)
kn_run2_assert_guard()
