source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n2r_error.R")
# Reduced scalar T9 and coupled T6. At every fixed z the log target
# is strictly quadratic in x. The second restart bit can only add cost.
set.seed(km_seed("N3|T6T9"))
one<-function(mu,s)function(x)list(J=-dnorm(x,mu,s,log=TRUE),g=(x-mu)/s^2,H=matrix(1/s^2))
t9<-r_xyz(64)
t6<-r_t6(64)
tabs<-lapply(2:4,function(k)r_tab(k,knots=2049L))
stopifnot(max(vapply(tabs,"[[",0,"max_error"))<1e-7)
models<-function(j){
 if(j==0L){
   point<-function(z){
     h<-exp(-2*z)
     A<-1+.0001*sum(h)
     B<--.01*sum(h*vapply(r_t9,"[",0,1))
     one(B/A,1/sqrt(A))
   }
   logt<-function(X) {
     x<-X[,1]
     dnorm(x,log=TRUE)+r_prior(r_m)+Reduce("+",lapply(1:3,function(i)tabs[[i]]$f(r_Q(r_t9[[i]],x))))
   }
   z<-rep(r_m,3)
   x<-n2_start(point(z),0)$x
   fun<-lapply(r_t9,function(r)n3_pct(function(t)r_norm(t,length(r),r_Q(r,x))))
   return(list(z=z,fn=point,logtarget=logt,fun=fun,ref=t9[2:7],d=1L))
 }
 centers<-rbind(rep(-4,3),c(-5,-3,-2),c(-4,-4,0))[j,]
 z<-n2_clip(centers); h<-log(c(1,4,16)[j]); ct<-log(2.7*c(1,2,.5)[j])
 point<-function(z)one(h+mean(z),.5)
 x<-n2_start(point(z),0)$x
 # Integrate the sum of two truncated normal coordinates. Given that sum,
 # the product in the remaining coordinate is a normal with known CDF.
 pair<-function(m,n){
   g<-r_rule(n);a<-n2_box[1];b<-n2_box[2]
   u<-c(a+g$z,b+g$z); rad<-pmin(u-2*a,2*b-u)
   w<-rep(g$w,2)*dnorm(u,sum(m),.6*sqrt(2))*(pnorm(rad,m[1]-m[2],.6*sqrt(2))-pnorm(-rad,m[1]-m[2],.6*sqrt(2)))
   list(u=u,w=w)
 }
 fun<-lapply(1:3,function(i){
   p<-pair(centers[-i],64)
   n3_pct(function(z)dnorm(z,centers[i],.6,log=TRUE)+log(c(dnorm(x,h+outer(z,p$u,"+")/3,.5)%*%p$w)))
 })
 logt<-function(X,n=48){
   p<-pair(centers[1:2],n); A<-1/.6^2+1/(9*.5^2)
   y<-outer(X[,1]-h,p$u/3,"-")
   m<-(centers[3]/.6^2+y/(3*.5^2))/A
   v<-dnorm(y,centers[3]/3,sqrt(.5^2+.6^2/9))*(pnorm(n2_box[2],m,1/sqrt(A))-pnorm(n2_box[1],m,1/sqrt(A)))
   ct+log(c(v%*%p$w))
 }
 test<-matrix(seq(-11,5,length.out=101))
 stopifnot(max(abs(logt(test)-logt(test,80)))<1e-7)
 I<-function(t)integrate(function(x)exp(logt(matrix(x))),-18,t,subdivisions=500L,rel.tol=1e-10)$value
 M<-I(12); mu<-integrate(function(x)x*exp(logt(matrix(x))),-18,12,rel.tol=1e-10)$value/M
 vr<-integrate(function(x)(x-mu)^2*exp(logt(matrix(x))),-18,12,rel.tol=1e-10)$value/M
 Q<-function(r)uniroot(function(q)I(q)/M-r,c(-15,10),tol=1e-11)$root
 stopifnot(abs(log(M)-t6[j])<1e-7)
 list(z=z,fn=point,logtarget=logt,fun=fun,ref=c(log(M),mu,vr,1-I(0)/M,Q(.025),Q(.975)),d=1L)
}
for(j in 0:3){
 a<-models(j)
 Z<-n3_z(a$z,list(a$fun),paste0("N3T6T9",j))$B[1:7,]
 paths<-lapply(1:7,function(i){
   f<-a$fn(Z[i,])
   m<-n2_start(f,0)
   sol<-lapply(c("A","B","C"),function(k){
     seed<-n2_seed("N3T6T9",j,k)
     fit<-lapply(runif(80,-16,16),function(u)n2_start(f,u))
     stopifnot(all(vapply(fit,function(x)!is.null(x)&&n2_match(m,x)[1]==1,TRUE)))
     seed
   })
   cat("UNIQUE3",j,i,unlist(sol),m$x,m$half,"\n")
   m
 })
 anchor<-n2_bank(a$fn(a$z),paths[1])
 for(n in c(1L,7L)){
   Q<-lapply(c(FALSE,TRUE),function(b){
     profiles<-lapply(paths[1:n],function(m)list(center=m$x,axes=matrix(1),profile=1/sqrt(m$H[1])))
     nr_proposal(list(p=rep(1/n,n)),profiles,"A",b)
   })
   ans<-nr_eval(a,anchor,Q,"RQ",paste("scale",j,n,sep="_"),list(logF=unname(a$ref[1]),p=1,obs=rbind(a$ref[-1])))
   cat("SCALECTRL",j,n,ans$pass,ans$nGood,ans$endErr,"\n")
 }
}
kn_run2_assert_guard()
