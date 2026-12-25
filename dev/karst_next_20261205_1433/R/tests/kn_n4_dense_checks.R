# Development diagnostics only. No new scores, tuning, or held inputs.
source("R/kn_boot_guard.R")
source("R/tests/kn_n4_dense_init.R")
kn_run2_assert_guard()
cases <- d4_cases()
for(i in seq_len(nrow(cases))) {
  a <- cases[i,]; d <- a$d
  b <- d4_fit(a)
  r <- d4_keptref(a)
  u <- matrix(sin(1:(d*12)),12,d)
  if(d4_scale(a))u <- cbind(u,c(d4_u[1:4]+diff(d4_u)*.5,seq(.01,.99,length.out=8)))
  if(a$type==17) {
    # Conditional normal completion within each allocation. Collapse only
    # after calculating the original conditional numerator and denominator.
    variances <- .05^2*d4_sd^2/(.05^2+d4_sd^2)
    means <- b$y[1]*d4_sd^2/(.05^2+d4_sd^2)
    groups <- lapply(which(r$w>=.01),function(j)j)
    groups[[length(groups)+1]] <- which(r$w<.01)
    for(j in seq_along(groups)) {
      ix <- groups[[j]]; mass <- sum(r$w[ix])
      cond <- function(ids)n2_normal(r$w[ids],means[1+r$all[ids,1]],sqrt(variances[1+r$all[ids,1]]))
      summary <- cond(ix)
      cdf <- function(t)sum(r$w[ix]*pnorm(t,means[1+r$all[ix,1]],
                                        sqrt(variances[1+r$all[ix,1]])))/mass
      stopifnot(abs(mass-r$p[d+1+j])<1e-10,abs(cdf(summary[4])-.025)<1e-9,
                abs(cdf(summary[5])-.975)<1e-9)
      cat("LABELREF",a$id,d+1+j,"mass",mass,"conditional",summary,"dropChange",
          cond(setdiff(seq_along(r$w),ix))-r$obs[1,],"\n")
    }
    for(g in b$b[1:4]) {
      cuts <- c(-Inf,-.25,-.075,-.025,0,.025,.075,.25,Inf)
      mass <- sum(vapply(1:(length(cuts)-1),function(k)
        integrate(function(x)exp(d4_mixlog(g,x)),cuts[k],cuts[k+1],rel.tol=1e-10)$value,0))
      stopifnot(abs(mass-1)<1e-8)
    }
  }
  if(a$type==18)for(j in 1:4) {
    m <- r$p[j]; y <- if(j==1)3 else 0
    remaining <- if(j==1)0 else r$p[1]/(1-m)
    z <- n2_normal(c(remaining,1-remaining),c(3,0),c(1,1))
    cat("LABELREF",a$id,j,"mass",m,"conditional",d4_normal(y,1),
        "dropChange",z-r$obs[1,],"\n")
  }
  explicit <- function(alpha) {
    if(a$type==15) {
      v <- d4_features(u,a,b,alpha)[,1:d]
      centered <- sweep(v,2,b$ar$mu)
      V <- a$p^abs(outer(1:d,1:d,"-"))
      lp <- -.5*(d*log(2*pi)+as.numeric(determinant(V)$modulus)+rowSums((centered%*%solve(V))*centered))
      lq <- rowSums(dnorm(u,log=TRUE))-sum(log(diag(b$ar$L)))
    } else if(a$type==17) {
      v <- d4_e(u,b)
      lp <- lq <- numeric(nrow(v))
      for(j in 1:d) {
        lp <- lp+log(.95*dnorm(v[,j],0,.01)+.05*dnorm(v[,j],0,d4_sd[2]))+
                 dnorm(b$y[j],v[,j],.05,log=TRUE)
        lq <- lq+dnorm(v[,j],b$m[j],b$s[j],log=TRUE)
      }
    } else {
      z <- d4_z(u[,d+1]); v <- u[,1:d]*exp(alpha*z+(1-alpha)*d4_m)
      r0 <- if(a$type==18)ifelse(z<d4_breaks[2],3,0) else rep(0,nrow(v))
      loc <- matrix(0,nrow(v),d); loc[,1] <- r0*exp(z)
      lp <- d4_prior(z)+rowSums(dnorm(v,loc,exp(z),log=TRUE))
      if(a$type==18)lp <- lp+ifelse(z<d4_breaks[2],log(a$p/d4_u[2]),log((1-a$p)/(1-d4_u[2])))
      lq <- d4_prior(z)+rowSums(dnorm(v,0,exp(alpha*z+(1-alpha)*d4_m),log=TRUE))
    }
    log(2.7)+lp-lq
  }
  gap <- max(vapply(c(0,.5,1),function(alpha)
      max(abs(explicit(alpha)-d4_ell(u,a,b,alpha))/pmax(1,abs(explicit(alpha)))),0))
  v <- rev(seq_len(nrow(u)))
  ell <- explicit(1)
  q <- rowSums(dnorm(u[,1:d],log=TRUE))
  h <- q+d4_switch(a,b,u=u)
  t0 <- .37
  direct <- q[v]+t0*ell[v]-q-t0*ell+h-h[v]
  hq <- d4_switch(a,b,u=u)
  delta <- t0*(d4_ell(u,a,b,1)[v]-d4_ell(u,a,b,1))+hq-hq[v]
  balance <- max(abs(direct-delta))
  stopifnot(gap<1e-7,balance<1e-7)
  cat("LEVEL",a$id,"ratioGap",gap,"MHGap",balance,"\n")
}
kn_run2_assert_guard()
cat("DENSE checks passed\n")
