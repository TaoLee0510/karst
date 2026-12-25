# Local artificial T9 supplement. This sources the guarded original synthetic test,
# including its cubature reference, residual integration, tables and stream record.
source("R/kn_boot_guard.R")
source("R/tests/kn_n2r_scales.R")
kn_run2_assert_guard()
cat("T9 independent integration order and pooled refinement, gpt-6.3-astra high\n")
stopifnot(!length(commandArgs(TRUE)), nrow(dd)==32L, length(v)==14L)
# X-first panels integrate the product of three scalar normalizers. Use
# partial-panel integration for CDF inversion, never discrete node quantiles.
inverse_order <- function(n,tabs=NULL) {
  breaks <- c(-12,-4,-2,-1,0,1,2,4,12)
  panels <- seq_len(length(breaks)-1L)
  mass <- function(l,u) {
    if(u==l) return(0)
    r <- r_rule(n,l,u)
    sum(r$w*exp(dnorm(r$z,log=TRUE)+r_cond(r$z,tabs)))
  }
  z <- c(0,cumsum(vapply(panels,function(i) mass(breaks[i],breaks[i+1]),0)))
  total <- tail(z,1)
  inverse <- function(prob) {
    target <- total*prob
    j <- which(z>=target)[1]-1L
    uniroot(function(u) (z[j]+mass(breaks[j],u)-target)/total,
            breaks[c(j,j+1)],tol=1e-11)$root
  }
  c(logF=log(total),lo=inverse(.025),hi=inverse(.975))
}
for(tab in 0:1) {
  previous <- NULL
  for(n in c(20L,32L)) {
    tabs <- if(tab) tables else NULL
    fit <- inverse_order(n,tabs)
    restored <- compare(n,tabs)
    err <- abs(fit-unname(v[c(2,6,7)]))
    delta <- if(is.null(previous)) NA_real_ else max(abs(fit-previous))
    cat("T9 inverse order table",tab,"nodes",n,"logF and endpoints",fit,
        "absolute errors",err,"step",delta,"restored gap",tail(restored,1),"\n")
    if(n==32L) stopifnot(max(err)<1e-7,delta<1e-7,tail(restored,1)<1e-7)
    previous <- fit
  }
}
# Replay the two frozen proposals exactly. Verify each reconstructed stream
# against its first evaluation before combining unnormalized weights.
recover <- function(kind,j) {
  seed <- km_seed(paste("N2R","T9",kind,j,sep="|"))
  set.seed(seed)
  u <- (seq2+runif(1))%%1
  x <- if(kind==1) qnorm(u) else qt(u,7)
  q <- if(kind==1) dnorm(x,log=TRUE) else dt(x,7,log=TRUE)
  lw <- dnorm(x,log=TRUE)-q+r_prior(r_m)+tables[[1]]$f(r_Q(r_t9[[1]],x))+
        tables[[2]]$f(r_Q(r_t9[[2]],x))+r_batch4(x,g)
  stopifnot(length(x)==16384,all(is.finite(lw)),length(lw)==length(x))
  cat("T9 replay",kind,j,seed,digest::digest(list(x,lw),algo="sha256"),"\n")
  list(x=x,lw=lw,seed=seed)
}
draws <- lapply(1:2,function(k) lapply(1:4,function(j)recover(k,j)))
stopifnot(!anyDuplicated(unlist(lapply(draws,function(a)vapply(a,"[[",0,"seed")))))
summarize <- function(D,n) {
  x <- unlist(lapply(D,function(y)y$x[seq_len(n)]))
  lw <- unlist(lapply(D,function(y)y$lw[seq_len(n)]))
  w <- r_gauss_weights(lw)
  c(ess=1/sum(w$w^2),maxw=max(w$w),logF=w$logF-log(length(x)),r_vector(w$w,x))
}
last <- NULL
streak <- 0L
for(n in c(256L,1024L,4096L,16384L)) {
  kn_run2_assert_guard()
  allstreams <- lapply(1:2,function(k) t(vapply(1:4,function(j) {
    D <- draws[[k]][[j]]
    a <- summarize(list(D),n)
    prior <- dd[dd[,1]==n & dd[,2]==k & dd[,3]==j,,drop=FALSE]
    stopifnot(nrow(prior)==1L,prior[1,4]==D$seed,max(abs(a-prior[1,5:12]))<1e-10)
    a
  },numeric(8))))
  pooled <- t(vapply(draws,summarize,numeric(8),n=n))
  # One common latent component and one history. Variance remains a separate
  # diagnostic. No multi-state rank exists for scalar x.
  limits <- c(logF=.005,mean=.01,positive=.01,lo=.01,hi=.01)
  columns <- c(3,4,6,7,8)
  current <- pooled[,columns]
  reference <- unname(v[c(2,3,5,6,7)])
  stream <- do.call(rbind,allstreams)
  good <- stream[,1]>=max(100,.05*n) & stream[,2]<=.01
  spread <- function(y) apply(y[,columns],2,function(a)diff(range(a)))
  metrics <- cbind(change=if(is.null(last)) limits+Inf else apply(abs(current-last),2,max),
      primary=spread(allstreams[[1]]),validation=spread(allstreams[[2]]),
      cross=abs(current[1,]-current[2,]),truth=apply(abs(sweep(current,2,reference)),2,max))
  stable <- all(good) && all(apply(metrics,1,max)<=limits)
  streak <- if(stable) streak+1L else 0L
  cat("T9 pooled n",n,"eligible",sum(good),"streak",streak,"\n")
  print(pooled)
  print(metrics)
  last <- current
}
cat("T9 shared x pooled Q2 passes",streak>=2L,"streak",streak,"\n")
kn_run2_assert_guard()
