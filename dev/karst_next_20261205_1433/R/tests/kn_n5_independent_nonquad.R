source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
stopifnot(!length(commandArgs(TRUE)))
for(pass in 1:2) {
 bits <- c(128L,224L)[pass]; n <- c(16L,24L)[pass]; limit <- c(12L,15L)[pass]
 M <- function(x)mpfr(x,bits)
 s <- M(c(".01",".05",".35")); p <- M(c(".95",".05")); y <- M(".16")
 priorvar <- c(s[1]^2,s[1]^2+s[3]^2)
 v <- 1/(1/priorvar+1/s[2]^2); mu <- v*y/s[2]^2
 phi <- function(x)exp(-x^2/2)/sqrt(2*Const("pi",bits))
 pref <- p*phi(y/sqrt(priorvar+s[2]^2))/sqrt(priorvar+s[2]^2)
 nodes <- M(cos(pi*((1:n)-.25)/(n+.5)))
 for(i in 1:5){
  a <- M(rep(1,n)); b <- nodes
  for(k in 2:n){nx <- ((2*k-1)*nodes*b-(k-1)*a)/k; a<-b; b<-nx}
  der<-n*(a-nodes*b)/(1-nodes^2); nodes<-nodes-b/der
 }
 weights <- 2/((1-nodes^2)*der^2)
 # Pull the non-Gaussian factor back to each posterior-normal coordinate.
 integ <- function(k,upto=Inf,mom=0L) {
  h <- min(limit,as.numeric((upto-mu[k])/sqrt(v[k])))
  if(h<= -limit) return(M(0))
  br <- seq(-limit,h,length.out=1L+ceiling((h+limit)/2))
  width <- diff(br)/2; mid <- head(br,-1)+width
  x <- do.call(c,lapply(seq_along(mid),function(j)M(mid[j])+width[j]*nodes))
  w <- do.call(c,lapply(width,function(j)weights*j))
  e <- mu[k]+sqrt(v[k])*x
  pref[k]*sum(w*phi(x)*exp(-M(".3")*e^4)/(1+exp(-4*e))*expm1(e)^mom)
 }
 total <- function(x=Inf,m=0L)integ(1,x,m)+integ(2,x,m)
 Z<-total(); first<-total(m=1L)/Z
 f <- function(q)uniroot(function(x)as.numeric(total(x)/Z-M(q)),c(-.4,.7),tol=1e-14)$root
 out <- c(as.numeric(first),as.numeric(total(m=2L)/Z-first^2),as.numeric(1-total(0)/Z),
          expm1(f(".025")),expm1(f(".975")))
 cat("N5NONQUAD",bits,"logF",as.numeric(log(Z)),"obs",out,"branches",as.numeric(c(integ(1),integ(2))/Z),"\n")
 if(pass==1)coarse<-c(as.numeric(log(Z)),out) else stopifnot(max(abs(c(as.numeric(log(Z)),out)-coarse))<1e-10)
}
kn_run2_assert_guard()
