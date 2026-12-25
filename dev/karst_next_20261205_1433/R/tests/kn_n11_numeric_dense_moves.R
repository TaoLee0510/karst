source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_moves.R")
kn_run2_assert_guard()
options(digits=16)
n<-64
R<-matrix(c(.9,.11,.19,0,.11,.85,0,.10,.19,0,1.1,-.20,0,.1,-.20,.95),4,4)
error<-0;srej<-mhrej<-0;points<-0
for(a in d11_cases()){
 S<-.05^2*kronecker(diag(2),matrix(c(1,a$rho,a$rho,1),2))
 ell<-function(e){
   d<-sweep(e,2,a$y,"-")
   log(2.7)-a$d*log(2*pi)/2-as.numeric(determinant(S,logarithm=TRUE)$modulus)/2-rowSums((d%*%solve(S))*d)/2
 }
 set.seed(37040);z<-a$bits[rep(1:16,length.out=n),];sd<-sqrt(a$sigma^2+.35^2*z)
 g<-list(e=matrix(rnorm(length(z)),n)*sd,z=z,x=rep(log(a$sigma),n))
 for(ix in list(2L,1:2,1:4))for(t in c(0,.43,1)){
   seed<-933L+length(ix)+round(t*22)
   set.seed(seed);slice<-d11_slice(a,g,t,ix)
   set.seed(seed);rw<-d11_rw(a,g,t,ix,R)
   set.seed(seed);Q<-matrix(rnorm(n*length(ix)),n);L0<-ell(g$e)
   cut<-t*L0+log(runif(n));theta<-runif(n,0,2*pi)
   a0<-theta-2*pi;a1<-theta;ndx<-seq_len(n);v<-g$e
   while(length(ndx)){
     y<-g$e[ndx,,drop=FALSE]
     for(j in seq_along(ndx)){
       i<-ndx[j];y[j,ix]<-Re((g$e[i,ix]-1i*Q[i,]*sd[i,ix])*exp(1i*theta[i]))
     }
     good<-t*ell(y)>=cut[ndx];if(any(good))v[ndx[good],]<-y[good,,drop=FALSE]
     ndx<-ndx[!good];srej<-srej+length(ndx)
     for(i in ndx)if(theta[i]>0)a1[i]<-theta[i] else a0[i]<-theta[i]
     theta[ndx]<-runif(length(ndx),a0[ndx],a1[ndx])
   }
   error<-max(error,abs(v-slice$e))
   set.seed(seed);Q<-matrix(rnorm(n*length(ix)),n);u<-g$e
   for(i in 1:n)u[i,ix]<-g$e[i,ix]+drop(t(chol(R[ix,ix,drop=FALSE]))%*%Q[i,])*sd[i,ix]*1.25/sqrt(length(ix))
   ratio<-t*(ell(u)-L0)+rowSums(dnorm(u,0,sd,log=TRUE)-dnorm(g$e,0,sd,log=TRUE))
   ok<-log(runif(n))<ratio
   v<-g$e;v[ok,]<-u[ok,,drop=FALSE]
   mhrej<-mhrej+sum(!ok);error<-max(error,abs(v-rw$e));points<-points+2*n
 }
}
cat("DENSE_MOVES",points,"proposals, bracket / RW rejections",srej,mhrej,"max physical error",error,"\n")
stopifnot(error<1e-8,srej>0,mhrej>0)
kn_run2_assert_guard()
