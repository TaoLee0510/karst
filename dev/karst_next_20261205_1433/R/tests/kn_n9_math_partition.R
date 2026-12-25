source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n9_partition.R")
options(digits=16,width=220)
stopifnot(nzchar(Sys.getenv("KN9_DIR")),!length(commandArgs(TRUE)))
# A finite law permits direct independent checks against every label.
d <- 12L
code <- 0:(2^d-1L)
bits <- vapply(code,function(i)as.logical(intToBits(i)[1:d]),logical(d))
b <- colSums(bits)
K <- 1L+pmin(3L,b)
p <- apply(ifelse(bits,.05,.95),2,prod)
keys <- list(numeric(0),c(1,16),c(3,18),c(7,31,333,4095))
stopifnot(max(abs(p9_code(bits)-code))==0)
branches <- p9_child(code,K,keys)
delta <- 0
for(j in 1:4) {
  ix <- K==j
  obs <- p9_mass(d,j,keys[[j]])
  ref <- vapply(seq_along(obs),function(l)sum(p[ix & branches==l]),0)
  delta <- max(delta,max(abs(obs/ref-1)))
}
# Enumerate both label values even at a boundary of the saturated count.
for(j in seq_len(d)) {
  temp <- bits
  temp[j,] <- !bits[j,]
  at <- 1+as.numeric(2^(0:(d-1))%*%temp)
  ref <- ifelse(K==K[at] & branches==branches[at],2L,as.integer(bits[j,]))
  stopifnot(all(p9_allow(bits,j,K,keys)==ref))
}
# Leave a single all-broad label in the remainder. Direct subtraction from
# parent probability would lose the label at this scale.
tiny <- tail(p9_mass(d,4L,code[K==4L & code<max(code)]),1)
stopifnot(delta<1e-12,abs(tiny/.05^12-1)<1e-12)
cat("PRIOR",d,delta,tiny,"all flips checked\n")
# 32-site codes include the highest bit and exactly representable 2^32-1.
ids <- c(2^31+3,2^32-1,2^32-2,7,31)
stopifnot(all(p9_code(p9_decode(ids,32L))==ids))
d32 <- p9_mass(32L,4L,ids)
stopifnot(abs(d32[2]/.05^32-1)<1e-12,
          abs(sum(d32)-pbinom(2,32,.05,lower.tail=FALSE))<1e-12)
cat("PRIOR",32,d32,"\n")
# Two parent classes, two positive subcells per class, two CDF components
# per subcell and two disjoint independent sample sets. All ratios have
# an analytically normalized common support.
J <- rep(c(1L,2L),each=4L,times=2L)
G <- rep(1:4,each=2L,times=2L)
M <- cbind(c(.1,.2,.2,.05,.04,.08,.01,.32,rep(0,8)),
           c(rep(0,8),.15,.1,.1,.2,.15,.1,.05,.15))
w <- drop(M%*%c(.6,.4))
A <- p9_weights(J,G,M,w)
mu <- c(1,2,0,.1,.1,.5,.5,1.2, .7,1.85,.7,.05,.25,.8,.6,1.5)
s <- .3
invert <- function(F,p) uniroot(function(x)F(x)-p,c(-10,10),tol=1e-13)$root
root <- function(w,p) invert(function(x)sum(w*pnorm(x,mu,s)),p)
for(i in 1:2) for(tail in c(.025,.975)) {
  V <- M[,i]
  # Direct recomposition, selecting the mass, conditional assignment
  # probability and conditional Gaussian mixture independently.
  Q <- function(v,a,u) invert(function(x) {
     sum(vapply(1:4,function(g){
        ix <- G==g
        j <- J==unique(J[ix])
        sum(v[j])*(sum(a[ix])/sum(a[j]))*
          sum(u[ix]*pnorm(x,mu[ix],s))/sum(u[ix])
     },0))
  },tail)
  ref <- c(Q(V,w,w),Q(w,V,w),Q(w,w,V))
  est <- vapply(A,function(a)root(a[,i],tail),0)
  interaction <- root(V,tail)-root(w,tail)-sum(est-root(w,tail))
  stopifnot(max(abs(ref-est))<1e-10)
  cat("QUANTILE",i,tail,est,"error",max(abs(ref-est)),"joint residual",interaction,"\n")
}
missing <- M
missing[G==4L,1] <- 0
missing[,1] <- missing[,1]/sum(missing[,1])
stopifnot(inherits(try(p9_weights(J,G,missing,w),silent=TRUE),"try-error"))
kn_run2_assert_guard()
cat("END N9 finite support checks\n")
