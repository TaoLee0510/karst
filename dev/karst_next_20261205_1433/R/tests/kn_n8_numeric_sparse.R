source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
dyn.load(Sys.getenv("KN_N4_SO"))
options(digits=15,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")

source("R/kn_n8_cdf.R")
kn_run2_assert_guard()
options(digits=16)
B<-s6_setup(n4_pairs(n4_search(n4_make(3L,"B1"),FALSE)),2L)
# Work at six distinct supported physical exteriors and known scales, with
# one low and one high probability side of the admissible-label boundary.
N<-6L
Z<-matrix(B$z,3,N)
Z[3,]<-log(c(.0001,.0002,.001,.01,.1,.45))
X<-matrix(B$x,B$d,N)
for(i in 1:N)X[,i]<-X[,i]+.004*cos(seq_len(B$d)*.31+i)
w<-c(.05,.20,.15,.15,.37,.08)
W<-cbind(c(w[1:3]/sum(w[1:3]),0,0,0),c(0,0,0,w[4:6]/sum(w[4:6])),w)
rules<-function(n){
  j<-1:(n-1);J<-matrix(0,n,n);J[cbind(j,j+1)]<-j/sqrt(4*j*j-1L)
  v<-eigen(J+t(J),symmetric=TRUE)
  list(x=v$values,w=2*v$vectors[1,]^2)
}
curve<-function(j,i,allow,n){
 x<-X[,i];z<-Z[,i];sd<-exp(z[3]);d<-c(sd,sqrt(sd^2+.35^2))
 trend<-drop(B$D[j,,drop=FALSE]%*%x[B$V$coef])
 # Recalculate the fitness coordinate from two full count-centered draws.
 xx<-matrix(x,nrow=B$d,ncol=2)
 xx[B$V$g[j],]<-trend+c(0,log(2))
 f<-n4_fx(B,xx)[,match(j,which(B$obs))]
 a<-f[2]-f[1];b<-f[1]-a
 h<-B$cfgH;u<-rules(n)
 half<-c(0,.025,.05,.1,.2,.35,.5,.75,1,1.5,2,3,4,5,7,10,14,18)
 knots<-sort(unique(c(-half,half)));lo<-head(knots,-1);hi<-tail(knots,-1)
 use<-if(allow==2)0:1 else allow
 evaluate<-function(zlabel,left,right){
    rad<-(right-left)/2
    at<-as.vector(outer(u$x,rad,"*")+rep((right+left)/2,each=n))
    ex<-at*d[zlabel+1]
    Q<-matrix(x,B$d,length(at));Q[B$V$g[j],]<-trend+ex
    hval<-.Call("n4_level",Q,matrix(z,3,length(at)),h)
    logw<-hval+dnorm(at,log=TRUE)+log(rep(u$w,length(rad)))+log(rep(rad,each=n))+
        if(zlabel==1)log(.05) else log(.95)
    list(lw=logw,value=b+a*exp(ex))
 }
 batches<-lapply(use,evaluate,left=lo,right=hi)
 center<-max(unlist(lapply(batches,"[[","lw")))
 wt<-lapply(batches,function(v)exp(v$lw-center));total<-sum(unlist(wt))
 byPanel<-lapply(wt,function(v)colSums(matrix(v,nrow=n)))
 cdf<-function(y){
   if(abs(a)<1e-15)return(as.numeric(y>=b))
   ratio<-(y-b)/a
   if(ratio<=0)return(as.numeric(a<0))
   at<-log(ratio)
   left<-vapply(seq_along(use),function(p){
     xx<-at/d[use[p]+1L];idx<-findInterval(xx,knots)
     if(idx==0)return(0)
     if(idx==length(knots))return(sum(byPanel[[p]]))
     base<-if(idx>1)sum(byPanel[[p]][1:(idx-1L)]) else 0
     if(xx<=knots[idx])return(base)
     base+sum(exp(evaluate(use[p],knots[idx],xx)$lw-center))
   },0)
   prob<-sum(left)/total
   if(a>0)prob else 1-prob
 }
 mean<-sum(unlist(Map(function(z,m)z$value*m,batches,wt)))/total
 second<-sum(unlist(Map(function(z,m)z$value^2*m,batches,wt)))/total
 broad<-if(allow==2)sum(wt[[2]])/total else as.numeric(allow==1)
 list(cdf=cdf,mu=mean,second=second,p=broad)
}
for(j in which(B$obs)){
 # Derive each policy by counting admissible labels with the exterior fixed.
 outside<-c(0,0,1,2,3,4);region<-c(0,1,1,3,3,3)
 admissible<-lapply(1:N,function(i)(0:1)[pmin(outside[i]+0:1,3L)==region[i]])
 allow<-vapply(admissible,function(v)if(length(v)==2)2L else as.integer(v[1]),1L)
 qs<-c(-.5,-.05,0,.03,.1,.3)
 native<-n8_curve(B,X,Z,j,W,allow,qs,2L)
 high<-lapply(1:N,function(i)curve(j,i,allow[i],24L))
 low<-lapply(1:N,function(i)curve(j,i,allow[i],14L))
 evalcdf<-function(C,y)vapply(C,function(o)o$cdf(y),0)
 maxCDF<-maxTail<-maxFit<-maxRefine<-0
 for(q in seq_along(qs))maxCDF<-max(maxCDF,abs(evalcdf(high,qs[q])-native[[3]][,q]))
 for(g in 1:ncol(W)){
   wg<-W[,g];cdf<-function(y)sum(wg*evalcdf(high,y))
   qq<-vapply(c(.025,.5,.975),function(p)uniroot(function(x)cdf(x)-p,c(-5,5),tol=1e-12)$root,0)
   prob<-cbind(evalcdf(high,qq[1]),1-evalcdf(high,qq[3]))
   if(g==3)maxTail<-max(maxTail,abs(prob-native[[4]])) else {
     ix<-wg>0
     maxTail<-max(maxTail,abs(prob[ix,,drop=FALSE]-native[[5]][ix,,drop=FALSE]))
   }
   for(t in 1:3)maxRefine<-max(maxRefine,abs(evalcdf(high,qq[t])-evalcdf(low,qq[t])))
   mu<-sum(wg*vapply(high,"[[",0,"mu"));e2<-sum(wg*vapply(high,"[[",0,"second"))
   expected<-c(mu,e2-mu^2,1-cdf(0),qq,sum(wg*vapply(high,"[[",0,"p")))
   maxFit<-max(maxFit,abs(expected-native[[1]][1:7,g]))
 }
 cat("SPARSE_CDF",j,"allow",allow,"query",maxCDF,"tails",maxTail,"summaries",maxFit,"refine",maxRefine,"\n")
 stopifnot(maxCDF<1e-7,maxTail<1e-7,maxFit<1e-7,maxRefine<1e-7)
}
kn_run2_assert_guard()
