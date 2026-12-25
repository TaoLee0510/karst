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
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_evidence.R")
source("R/kn_n9_train.R")
source("R/kn_n9_kernel.R")
source("R/kn_n11_founder.R")
stopifnot(nzchar(Sys.getenv("KN11_DIR")))
# Deterministic finite test for resampling correction. Exhaust all possible
# offspring sequences under iid q, which shares expected counts with s7_index.
w <- c(.73,.19,.07,.01)
id <- c(10,10,10,16)
H <- matrix((1:24)/25,4,6)
q <- f11_q(w,id,H)
Y <- as.matrix(expand.grid(rep(list(1:4),4)))
expected <- numeric(4)
for(k in seq_len(nrow(Y))) {
  pick <- Y[k,]
  z <- f11_corr(log(w),q,pick)
  expected <- expected+prod(q[pick])*drop(crossprod(exp(z$lw+z$l),diag(4)[pick,,drop=FALSE]))
}
stopifnot(max(abs(expected-w))<1e-11,min(q)>0)
cat("ENUM11",nrow(Y),q,max(abs(expected-w)),"\n")
# Exact expectation for residual-stratified draws, conditional on each fixed
# permutation. Integrate each independent uniform over all its boundaries.
for(i in 1:4) {
  ord <- c(i:4,if(i>1)seq_len(i-1))
  b <- floor(4*q[ord])
  d <- 4-sum(b)
  v <- c(0,cumsum(4*q[ord]-b))
  a <- b
  for(j in seq_len(d))a <- a+pmax(0,pmin(v[-1],j)-pmax(v[-5],j-1))
  stopifnot(max(abs(a*w[ord]/(4*q[ord])-w[ord]))<1e-12)
}
extreme <- c(0,-1000,-5000,-10000)
p <- f11_q(exp(extreme),id,H)
z <- f11_corr(extreme,p,c(1,1,2,3))
stopifnot(all(p>0),all(is.finite(z$lw)),is.finite(z$l))
cat("UNDERFLOW11",p,z$lw,z$l,"\n")
# Gaussian tensor quadrature of the full mixture times the implemented
# correction. Mean and second moments are known under the reference.
m <- 16L
T <- matrix(0,m,m)
T[cbind(1:(m-1),2:m)] <- sqrt(1:(m-1))
E <- eigen(T+t(T),symmetric=TRUE)
g <- as.matrix(expand.grid(rep(list(seq_len(m)),3)))
U <- matrix(E$values[g],ncol=3)
a <- apply(matrix(E$vectors[1,][g]^2,ncol=3),1,prod)
base <- apply(dnorm(U),1,prod)
density <- base*.5
for(i in 1:3)for(f in c(-1.5,1.5)) {
  V <- U
  V[,i] <- V[,i]-f
  density <- density+apply(dnorm(V),1,prod)/12
}
gaps <- a*(density/base)*exp(f11_ratio(U))
D <- max(abs(c(sum(gaps)-1,crossprod(gaps,U),crossprod(U*gaps,U)-diag(3))))
stopifnot(D<1e-11)
cat("GAUSSIAN11",nrow(U),D,"\n")
# Exercise physical charts, exact codes and complements in each fixed or
# free fixture. Compare the inexpensive tail surrogate to full fitness.
for(loc in c(0L,2L,3L))for(p in c(3L,8L)) {
  B <- e8_case(p,loc)
  P <- readRDS(s9_file(B))
  g <- e8_grid(B)
  keys <- lapply(P$keys,head,2L)
  e <- numeric(7)
  rows <- branches <- 0L
  for(j in seq_len(nrow(g)))for(code in c(keys[[j]],-1)) {
    u <- data.frame(J=j,k=g$k[j],h=g$h[j],code=code)
    n <- 19L
    seed <- n2_seed("B11",P$key,j,code)
    x <- s9_start(B,n,u,keys)
    set.seed(seed)
    z <- f11_start(B,n,u,keys)
    stopifnot(identical(x,z$V),z$l==0,all(z$lw== -log(n)))
    set.seed(seed)
    y <- f11_start(B,n,u,keys,TRUE)
    rows <- rows+1L
    branches <- branches+sum(y$branch>0)
    W <- y$V
    stopifnot(identical(W$b,x$b),identical(W$Z,x$Z),
              all(s6_k(W$b)==u$k),B$fixed||all(n4_band(W$Z)==u$h))
    if(code<0)stopifnot(!any(p9_code(W$b)%in%keys[[j]])) else stopifnot(all(p9_code(W$b)==code))
    J <- which(B$obs)
    sd <- s6_sd(W$Z,W$b)
    delta <- matrix(0,B$n,n)
    for(r in which(y$branch>0L))
      delta[J[ceiling(y$branch[r]/2)],r] <- if(y$branch[r]%%2L) -1.5 else 1.5
    e[1] <- max(e[1],abs(W$E/sd-x$E/sd-delta))
    base <- colSums(dnorm(W$E,sd=sd,log=TRUE))
    ratio <- rep(.5,n)
    for(l in J)for(sign in c(-1.5,1.5)) {
      m <- matrix(0,B$n,n)
      m[l,] <- sign*sd[l,]
      ratio <- ratio+exp(colSums(dnorm(W$E,m,sd,log=TRUE))-base)/12
    }
    e[2] <- max(e[2],abs(y$logratio+log(ratio)),abs(exp(y$l+y$lw)*n*ratio-1))
    ix <- sample.int(n,n-1L)
    z <- f11_proxy(B,P,W,ix)
    F <- n4_fx(B,W$X)[ix,,drop=FALSE]
    for(l in 1:3)for(side in 1:2) {
      b <- max(.001,.05*diff(P$tailpts[l,]))
      h <- .001+.998*plogis((F[,l]-P$tailpts[l,side])*(if(side==1) -1 else 1)/b)
      e[3] <- max(e[3],abs(z[,2*l-2+side]-h))
    }
    lw <- e8_log(y$lw[ix]+.4*W$L[ix])$lw
    ids <- rep(901:906,length.out=length(ix))
    set.seed(seed)
    ind <- s7_index(exp(lw),2L)
    set.seed(seed)
    old <- f11_reset(B,P,W,ix,lw,ids)
    stopifnot(identical(ind,old$pick),old$l==0)
    set.seed(seed)
    res <- f11_reset(B,P,W,ix,lw,ids,TRUE)
    pick <- res$pick
    h <- exp(lw[pick])/(length(ix)*res$q[pick])
    e[4] <- max(e[4],abs(sum(h)-exp(res$l)),abs(exp(res$lw)-h/sum(h)))
    for(l in 1:6) {
      direct <- function(w,ids,a) {
        v <- w*a
        r <- as.vector(tapply(v,ids,sum))
        c(sum(v),sum(v)^2/sum(v^2),sum(r)^2/sum(r^2),max(r)/sum(r))
      }
      v <- c(direct(exp(lw),ids,z[,l]),direct(h/sum(h),ids[pick],z[pick,l]))
      e[5] <- max(e[5],abs(v-res$stat[l,]))
    }
    e[6] <- max(e[6],abs(sum(res$q)-1))
    e[7] <- max(e[7],abs(sum(exp(y$lw))-1))
  }
  cat("NATIVE11",P$key,rows,branches,e,"\n")
  stopifnot(all(e<1e-8))
}
kn_run2_assert_guard()
cat("END11 founder\n")
