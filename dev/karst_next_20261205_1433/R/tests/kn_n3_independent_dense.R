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
# This verifier receives no production dense target, root or moment helpers.
# Refine Gauss-Legendre nodes and weights in arbitrary precision.
rule <- function(n,bits) {
  M <- function(x) Rmpfr::mpfr(x,bits)
  x <- M(cos(pi*((1:n)-.25)/(n+.5)))
  for (i in 1:6) {
    prev <- M(rep(1,n))
    cur <- x
    for (k in 2:n) {
      nex <- ((2*k-1)*x*cur-(k-1)*prev)/k
      prev <- cur
      cur <- nex
    }
    slope <- n*(prev-x*cur)/(1-x*x)
    x <- x-cur/slope
  }
  list(x=x,w=2/((1-x*x)*slope^2))
}
logs <- strsplit(trimws(readLines("log/N3_20261215/denseCombo2/run.log"))," +")
lines_for <- function(tag,id) {
  matches <- Filter(function(s) identical(s[1:2],c(tag,id)),logs)
  stopifnot(length(matches)==1)
  matches[[1]]
}
# The checked rows use the printed precision of the development log.
check <- function(tag,got,ref) {
  gap <- max(abs(got-ref)/pmax(1,abs(ref)))
  cat(tag,"maxScaledGap",gap,"\n")
  stopifnot(length(got)==length(ref),is.finite(gap),gap<1e-7)
}
soft_moments <- function(type,a,p,n) {
  # Independent tensor quadrature over the two generating components.
  # Integrate conditional Gaussian noise directly on panels.
  j <- seq_len(n-1)
  T <- matrix(0,n,n)
  T[cbind(j,j+1)] <- j/sqrt(4*j*j-1)
  eig <- eigen(T+t(T),symmetric=TRUE)
  u <- (eig$values+1)/2
  w <- eig$vectors[1,]^2
  bounds <- seq(-12,12,by=1)
  noise <- c(outer(u,head(bounds,-1),"+"))
  wn <- rep(w,length(bounds)-1)*dnorm(noise)
  cut <- if(type==13)1/a-1 else NULL
  zs <- if(type==13)c(-1+(1+cut)*u,cut+(1-cut)*u^2) else 2*u-1
  wz <- if(type==13)c((1+cut)*w/2,(1-cut)*u*w) else w
  pieces <- lapply(seq_along(zs),function(i) {
    m <- if(type==13)a*(1+zs[i]) else a+zs[i]
    means <- if(type==13)c(-m,m) else c(0,m)
    sd <- if(type==13)c(1,1) else c(1,.6)
    prob <- if(type==13)c(.5,.5) else c(1-p,p)
    x <- c(means[1]+sd[1]*noise,means[2]+sd[2]*noise)
    wt <- c(prob[1]*wn,prob[2]*wn)
    if(type==13 && m<=1)return(c(1,0,0,1,0,0,sum(wt*x^2),0))
    dens <- function(x) vapply(1:2,function(k)prob[k]*dnorm(x,means[k],sd[k]),0)
    derivative <- function(x)sum(dens(x)*(means-x)/sd^2)
    roots <- if(type==13) {
      positive <- uniroot(function(q)m*tanh(m*q)-q,c(1e-12,m+1),tol=1e-13)$root
      c(-positive,positive)
    } else c(uniroot(derivative,c(-.5,.5),tol=1e-13)$root,
             uniroot(derivative,c(m-.3,m+.3),tol=1e-13)$root)
    h <- sapply(roots,function(q)sum(dens(q)*(1/sd^2-(q-means)^2/sd^4))/sum(dens(q)))
    L <- sapply(roots,function(q)sum(dens(q)))
    # Local mass times normalized curvature kernel cancels sqrt(H).
    ell <- h[1]*(x-roots[1])^2/2-h[2]*(x-roots[2])^2/2
    post <- plogis(ell+log(L[2]/L[1]))
    equal <- plogis(ell+log(h[2]/h[1])/2)
    mass <- sum(wt*post)
    eq <- sum(wt*equal)
    mu <- c(sum(wt*(1-post)*x)/(1-mass), sum(wt*post*x)/mass)
    within <- sum(wt*((1-post)*(x-mu[1])^2+post*(x-mu[2])^2))
    between <- (1-mass)*mass*diff(mu)^2
    if(type==13)c(0,1-mass,mass,0,1-eq,eq,within,between) else
      c(1-mass,mass,1-eq,eq,within,between)
  })
  c(do.call(cbind,pieces)%*%wz)
}
run <- function(n,bits,domain) {
  M <- function(x)Rmpfr::mpfr(x,bits)
  Phi <- function(q)Rmpfr::erfc(-q/sqrt(M(2)))/2
  g <- rule(n,bits)
  for(type in 11:14)for(i in 1:3) {
    a <- switch(as.character(type),"12"=c(6,9,12),"13"=c(1,2,4),c(1,3,6))[i]
    p <- c(.10,.03,.01)[i]
    d <- if(type==14)c(4,8,16)[i] else 1L
    id <- paste0("T",type,"_",i)
    raw <- lines_for("REFERENCE",id)
    mom <- lines_for("MOMENTS",id)
    obs <- matrix(as.numeric(tail(raw,5*d)),d)
    mlog <- as.numeric(tail(mom,7+2*(if(type==12)2 else if(type==13)3 else 1)))
    prob <- as.numeric(raw[4:(match("partitionGap",raw)-1)])
    L <- if(type==13)2*a else a
    cdf <- function(t) {
      if(type==12) return((1-p)*Phi(M(t))+p*sum(g$w*Phi((M(t)-a-g$x)/M(".6")))/2)
      sum(g$w*Phi(M(t)-L*g$x))/2
    }
    # Score independently integrated CDFs at logged endpoints. A local
    # inverse in double arithmetic reports the endpoint error in fixture units.
    inv <- function(f,u,t) {
      for(j in 1:2) {
        h <- .0001
        deriv <- as.numeric((f(t+h)-f(t-h))/(2*h))
        t <- t-as.numeric(f(t)-u)/deriv
      }
      t
    }
    mu <- if(type==12)p*a else 0
    var <- if(type==12)1-p+p*(a^2+1/3+.36)-mu^2 else 1+L^2/3
    ref <- c(mu,var,1-as.numeric(cdf(0)),inv(cdf,.025,obs[1,4]),inv(cdf,.975,obs[1,5]))
    check(paste(id,bits,"x"),obs[1,],ref)
    check(paste(id,bits,"logZ"),as.numeric(raw[3]),as.numeric(log(M("2.7"))))
    if(type %in% c(12,13)) {
      dec <- soft_moments(type,a,p,if(bits==128L)64L else 96L)
      k <- length(prob)
      mref <- c(mu,var,sqrt(var),tail(dec,2),if(type==12)p^2/3 else 0,0,head(dec,2*k))
      check(paste(id,bits,"softPartition"),prob,head(dec,k))
      if(type==12 && i==3)cat("REMOTE1PCT generating",p,"soft",dec[2],"equal",dec[4],"\n")
    } else mref <- c(mu,var,sqrt(var),1,0,a^2/3,0,1,1)
    check(paste(id,bits,"moments"),mlog,mref)
    if(type==14) {
      cuts <- seq(-L-domain,L+domain,by=2)
      x <- do.call(c,lapply(head(cuts,-1),function(lo)M(lo+1)+g$x))
      weights <- do.call(c,rep(list(g$w),length(cuts)-1))
      density <- (Phi(x+L)-Phi(x-L))/(2*L)
      w <- weights*density
      f <- M(".15")/sqrt(M(d-1))
      m <- x/2+f*(x^2-1)
      ycdf <- function(t)sum(w*Phi(M(t)-m))
      ym <- sum(w*m)
      yvar <- 1+sum(w*(m-ym)^2)
      yref <- c(as.numeric(ym),as.numeric(yvar),1-as.numeric(ycdf(0)),
                inv(ycdf,.025,obs[2,4]),inv(ycdf,.975,obs[2,5]))
      check(paste(id,bits,"y"),c(t(obs[-1,,drop=FALSE])),rep(yref,d-1))
      fourth <- 3+2*L^2+L^4/5
      covxy <- sum(w*x*(m-ym))
      covopp <- sum(w*(m-ym)*(-x/2+f*(x^2-1)-ym))
      check(paste(id,bits,"covariance"),as.numeric(c(covxy,covopp)),c(var/2,-var/4+as.numeric(f)^2*(fourth-var^2)))
      cat("Y_ENDPOINT",id,bits,yref[4:5],"\n")
    }
  }
}
for(bits in c(128L,192L))run(if(bits==128)24L else 36L,bits,if(bits==128)12L else 16L)
for(m in c(.99,1,1.01)) {
  curvature <- 1-m^2
  if(m>1) {
    root <- uniroot(function(x)m*tanh(m*x)-x,c(.001,m),tol=1e-13)$root
    stopifnot(1-m^2/cosh(m*root)^2>0)
  } else root <- 0
  cat("T13_MERGER",m,curvature,root,"\n")
}
kn_run2_assert_guard()
