source("R/kn_boot_guard.R")
source("R/tests/kn_n5_dense_init.R")
source("R/kn_n5_dense_sampler.R")
# Diagnostic replay in each actual correlated pair. Never supplied to moves.
a <- subset(d5_cases(),id=="T21_1")
k <- d5_config(a)
for(i in c(1,3)) {
  y <- k$y[i:(i+1)]
  Q <- solve(.05^2*matrix(c(1,k$rho,k$rho,1),2))
  fn <- function(x) {
    r <- d4_broad(x)
    h <- 1/d4_sd^2
    P <- h[1]+r*diff(h)
    u <- c(Q%*%(x-y))
    list(J=.5*sum((x-y)*u)-sum(d5_logprior(x)),
      g=u+x*P,H=Q+diag(P-r*(1-r)*x^2*diff(h)^2))
  }
  run <- function(key) {
    seed <- n2_seed("N5","block",i,key)
    X <- matrix(rnorm(160,0,.07),80,2)
    if(key!="C")X[1:4,] <- rbind(0*y,y,y*c(1,0),y*c(0,1))
    cat("PILOT",i,key,seed,digest::digest(X,algo="sha256"),"\n")
    lapply(1:80,function(j)n2_start(fn,X[j,]))
  }
  A <- run("A");B <- run("B");C <- run("C")
  for(n in c(4,8,16,40,80)) {
    ab <- n2_bank(fn,c(A[1:n],B[1:n]))
    ch <- n2_bank(fn,C[1:n])
    added <- vapply(ch$modes,function(m)!any(vapply(ab$modes,
      function(b)as.logical(n2_match(m,b)["merge"]),TRUE)),TRUE)
    cat("BANK",i,n,"AB",length(ab$modes),"C",length(ch$modes),"extra",sum(added),
      "fails",ab$fail,ch$fail,"centers",unlist(lapply(ab$modes,"[[","x")),"\n")
  }
  stopifnot(!any(added))
  # Verify the component proposal density by a physical-space likelihood ratio.
  h <- d5_pair(y,k$rho)
  for(j in 1:4)for(x in list(c(.001,.08),c(-.15,.13))) {
    z <- h$z[j,]
    prior <- sum(log(c(.95,.05)[1+z])+dnorm(x,0,d4_sd[1+z],log=TRUE))
    ll <- -log(2*pi)+.5*log(det(Q))-.5*sum((x-y)*(Q%*%(x-y)))
    v <- solve(t(h$R[[j]]),x-h$m[j,])
    logq <- log(h$p[j])+sum(dnorm(v,log=TRUE))-sum(log(diag(h$R[[j]])))
    gap <- abs(prior+ll-logq-h$logF)
    cat("JOINT",i,j,gap,"\n")
    stopifnot(gap<1e-7)
  }
  for(other in c(-.12,.003,.19))for(x in c(-.03,.08)) {
    center <- y[1]+k$rho*(other-y[2])
    s <- .05*sqrt(1-k$rho^2)
    h <- d5_single(center,s)
    gap <- max(abs(log(c(.95,.05))+dnorm(x,0,d4_sd,log=TRUE)+dnorm(center,x,s,log=TRUE)-
      log(c(1-h$p,h$p))-dnorm(x,h$b*center,sqrt(h$v),log=TRUE)-h$L))
    cat("SINGLE",i,other,x,gap,"\n")
    stopifnot(gap<1e-7)
  }
}
kn_run2_assert_guard()
