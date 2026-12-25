source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n2_integrals.R")
source("R/kn_n4_dense_model.R")
options(digits=15)
stopifnot(!length(commandArgs(TRUE)))
M <- function(x)mpfr(x,192)
F0 <- function(x)erfc(-(x-log(M(".01")))/(M("1.5")*sqrt(M(2))))/2
bounds <- log(M(c(".0001",".0002",".001",".01",".5")))
breaks <- as.numeric((F0(bounds)-F0(bounds[1]))/(F0(bounds[5])-F0(bounds[1])))
n <- 36L
T <- matrix(0,n,n); j <- 1:(n-1L)
T[cbind(j,j+1L)] <- sqrt(j)
eig <- eigen(T+t(T),symmetric=TRUE)
w <- eig$vectors[1,]^2
stopifnot(abs(sum(w)-1)<1e-12)
for(p in c(.001,.01,.05,.1,.25)){
 a <- list(type=18,d=2,p=p)
 mass <- vapply(1:4,function(j){
   U <- cbind(eig$values,0,mean(breaks[j:(j+1)]))
   ell <- d4_ell(U,a,list(),1)
   as.numeric(sum(M(w)*exp(M(ell))))*diff(breaks)[j]
 },0)
 obs <- mass/sum(mass)
 target <- c(p,(1-p)*diff(breaks)[-1]/(1-breaks[2]))
 discrepancy <- 0
 for(alpha in c(0,.5,1))for(j in 1:4){
   U <- matrix(c(.47,-.31,mean(breaks[j:(j+1)])),1)
   z <- log(.01)+1.5*qnorm(as.numeric(F0(bounds[1])+U[3]*(F0(bounds[5])-F0(bounds[1]))))
   scale <- exp(z)
   # q0 begins with standard-normal innovations. Compute the target in
   # physical x, pull it back, then divide by q0. The z prior cancels.
   map <- .01^(1-alpha)*scale^alpha
   x <- U[1:2]*map
   likelihood <- sum(dnorm(x,scale*c(if(j==1)3 else 0,0),scale,log=TRUE))
   ratio <- log(2.7)+log(target[j]/diff(breaks)[j])+likelihood+
      2*log(map)-sum(dnorm(U[1:2],log=TRUE))
   discrepancy <- max(discrepancy,abs(ratio-d4_ell(U,a,list(),alpha))/max(1,abs(ratio)))
 }
 cat("T18_IMPLEMENTED_TARGET",p,sum(mass),obs,discrepancy,"\n")
 stopifnot(abs(sum(mass)-2.7)<1e-10,max(abs(obs-target))<1e-10,discrepancy<1e-10)
}
kn_run2_assert_guard()
