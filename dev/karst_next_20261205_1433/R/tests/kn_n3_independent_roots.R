source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=16, width=200)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
# Conditional density derivatives without cancellation of mixture tails.
# Isolate both maxima and intervening minimum for the inclusive one-percent case.
M <- function(x)Rmpfr::mpfr(x,256L)
bisect <- function(fun,l,r) {
  left <- M(l)
  right <- M(r)
  s <- sign(fun(left))
  stopifnot(s*sign(fun(right))<0)
  for(i in 1:180) {
    mid <- (left+right)/2
    f <- fun(mid)
    if(f==0)return(mid)
    if(sign(f)==s)left<-mid else right<-mid
  }
  (left+right)/2
}
for(z in c(-1,0,1)) {
  m <- M(12+z)
  sd <- M(".6")
  p <- M(".01")
  # A common constant sqrt(2*pi) cancels in density derivatives.
  derivative <- function(x) {
    (1-p)*(-x)*exp(-x^2/2) + p*(m-x)/sd^3*exp(-((x-m)/sd)^2/2)
  }
  curvature <- function(x) {
    (1-p)*(x^2-1)*exp(-x^2/2) + p/sd^3*(((x-m)/sd)^2-1)*exp(-((x-m)/sd)^2/2)
  }
  x1 <- bisect(derivative,-.25,.25)
  valley <- bisect(derivative,1,as.numeric(m)-1)
  x2 <- bisect(derivative,as.numeric(m)-.25,as.numeric(m)+.25)
  stopifnot(curvature(x1)<0,curvature(valley)>0,curvature(x2)<0)
  cat("T12 development 1 percent z",z,"left valley right",
      as.numeric(c(x1,valley,x2)),"remote curvature",as.numeric(curvature(x2)),"\n")
}
for(s in c(".99","1","1.01")) {
  m <- M(s)
  # Positive x intervals have one crossing only for m>1, since the
  # derivative of m*tanh(mx)-x is strictly decreasing for x>0.
  f <- function(x)m*tanh(m*x)-x
  h <- 1-m^2
  if(m>1) {
    pos <- bisect(f,.001,2)
    stopifnot(h<0,1-m^2/cosh(m*pos)^2>0)
  } else {
    pos <- M(0)
    stopifnot(h>=0,f(M(".0001"))<0)
  }
  cat("T13 merger m",s,"negativeLogHessianAtZero",as.numeric(h),
      "positiveMode",as.numeric(pos),"\n")
}
kn_run2_assert_guard()
