source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
source("R/kn_n4_dense_sampler.R")
source("R/kn_n5_dense_model.R")
source("R/kn_n6_dense_model.R")
options(digits=16)
# Use the frozen fitted Gaussian parameters solely to define the actual
# comparison bridge. Probability integration has independent implementations.
priorpair <- pair
pair <- function(y,sd,rho,t){
 if(!physical)return(priorpair(y,sd,rho,t))
 idx<-match(as.numeric(y),current$y); m<-M(current$m[idx]); s<-M(current$s[idx])
 p<-M(c(".95",".05"))
 a<-c(1,2,1,2);b<-c(1,1,2,2); v<-M(".05")^2
 W<-m1<-m2<-s1<-s2<-vector("list",4)
 for(i in 1:4){
  d1<-sd^2+(a[i]-1)*M(".35")^2;d2<-sd^2+(b[i]-1)*M(".35")^2
  # Product q(e)^(1-t) f_k(e)^t is a Gaussian times this integral.
  prod <- function(D,mu,s){
    V<-1/((1-t)/s^2+t/D); lm<-(1-t)*mu*V/s^2
    cst<-(log(V)-(1-t)*2*log(s)-t*log(D)-(1-t)*mu^2/s^2+lm^2/V)/2
    list(m=lm,V=V,log=cst)
  }
  x<-prod(d1,m[1],s[1]);z<-prod(d2,m[2],s[2])
  vx<-x$V+v/t;vy<-z$V+v/t;off<-rho*v/t
  cy<-vy-off^2/vx
  u<-y[1]-x$m; h<-y[2]-z$m-off*u/vx
  lp<-(1-t)*(log(2*piM*v)+log(1-rho^2)/2)-log(t)+
     log(phi(u/sqrt(vx))/sqrt(vx))+log(phi(h/sqrt(cy))/sqrt(cy))+x$log+z$log
  W[[i]]<-p[a[i]]*p[b[i]]*exp(lp)
  m1[[i]]<-x$m+x$V*(u/vx-off*h/(cy*vx));m2[[i]]<-z$m+z$V*h/cy
  s1[[i]]<-x$V*(1-x$V*(1/vx+off^2/(cy*vx^2)))
  s2[[i]]<-z$V*(1-z$V/cy)
 }
 list(w=W,mu=list(m1,m2),s2=list(s1,s2))
}
base_scale <- scale_reference
scale_reference <- function(x){
 if(A==1L)return(base_scale(x))
 theta<-current$sb
 val<-function(i)truncnorm(x,M(theta$m[i]),M(theta$s[i]))
 if(A==2L)return(val(1))
 M(".2")*base_scale(x)+M(".8")*(M(theta$p[1])*val(1)+M(theta$p[2])*val(2))
}
for(cas in d6_cases(FALSE)){
 current<-d6_fit(cas)
 physical<-TRUE; A<-1L
 cat("ALT_BEGIN",cas$id,as.integer(physical),A,"\n")
 if(cas$free) {
   invisible(scale_run(24L,TRUE))
   physical<-FALSE
   for(A in 2:3){
      cat("ALT_BEGIN",cas$id,as.integer(physical),A,"\n")
      invisible(scale_run(24L,TRUE))
   }
 } else {
  pair_id<-matrix(cas$y,2)
  pairkey<-apply(pair_id,2,paste,collapse=","); first<-!duplicated(pairkey)
  ys<-lapply(which(first),function(j)as.character(pair_id[,j]))
  fixed(cas$id,cas$d,ys,as.character(cas$rho),match(pairkey,pairkey[first]))
 }
}
kn_run2_assert_guard()
