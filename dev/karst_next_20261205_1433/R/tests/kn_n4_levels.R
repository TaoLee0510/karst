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
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
for(p in c(3L,8L))for(k in c("control","B1",if(p==3L)c("A2","C1","D2"))){
  B<-n4_make(p,k);b<-B$C$b
  n4_seed(B,"level")
  X<-B$x+backsolve(B$Q$U,matrix(rnorm(B$d*9),B$d,9))*.4
  Z<-cbind(B$z,rep(n2_box[1],3),rep(n2_box[2],3),n4_z(6))
  for(a in c(0,.5,1)){
    v<-n4_transform(B,X,Z,a)
    back<-n4_transform(B,v$x,Z,a,TRUE)
    check<-vapply(1:9,function(i){
      y<-b$X;y[b$u[-B$C$it]]<-v$x[,i];y[b$z]<-Z[,i]
      L<-n3_exact_level(B$C,y)
      A<-b$env$report(y)$log_intensity1
      Y<-sum(B$t$y1);total<-n2_lse(A);y[b$u[B$C$it]]<-y[b$u[B$C$it]]+log(Y)-total
      direct<- -as.numeric(b$env$f(y,order=0L))-(Y*log(Y)-Y-lgamma(Y))
      if(min(A-total+log(Y))< -650)direct<-n3_exact_level(B$C,y)
      M<-n4_transform(B,diag(B$d),matrix(Z[,i],3,B$d),a)$x
      c(level=L,tape=abs(direct-L)/max(1,abs(L)),jac=abs(as.numeric(determinant(M,logarithm=TRUE)$modulus)-v$J[i]))
    },numeric(3))
    target<-n4_level(B,v$x,Z)
    delta<-c(max(abs(X-back$x)),max(abs(v$J+back$J)),max(check[2,]),max(check[3,]),max(abs(check[1,]-target)/pmax(1,abs(target))))
    cat("LEVEL",B$key,a,delta,"\n")
    stopifnot(all(is.finite(delta)),max(delta)<1e-7)
  }
}
cat("N4 LEVELS PASS\n")
kn_run2_assert_guard()
