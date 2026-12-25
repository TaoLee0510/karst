# Restricted reference proposals, fixed schedules and independent path pairs.
d8_swap <- function(a,g,t) {
  ij <- sample.int(a$d,2)
  h <- g
  h$z[,ij] <- g$z[,rev(ij)]
  h$e[,ij] <- g$e[,rev(ij)]
  # Exchange the full physical pair of sites. The iid B1 prior and K are invariant.
  d6_mh(g,h,t*(d7_ell(a,h)-d7_ell(a,g)))
}
d8_one <- function(a,key,k,n,r,j,grid=NULL,threshold=.95,sweeps=1,swap=FALSE,ais=FALSE) {
  seed <- n2_seed("N8",key,a$id,k,n,r,j)
  cell <- list(K=rep(a$tab$K[k],n),J=rep(a$tab$J[k],n),ix=list(seq_len(n)))
  g <- d6_start(a,cell,1,FALSE)
  L <- log(a$tab$p[k]); lw <- rep(-log(n),n)
  ell <- d7_ell(a,g); path <- list(list(L=ell,w=exp(lw)))
  levels <- list(); root <- seq_len(n); diag <- list()
  t <- 0; step <- 0
  while(t<1) {
    step <- step+1L
    stopifnot(step<=512)
    u <- if(is.null(grid))d7_step(cell,lw,t,min(d6_times[d6_times>t]),threshold,
                  function(x)(x-t)*ell) else grid[step+1]
    z <- (u-t)*ell; h <- d4_norm(lw+z)
    cess <- exp(2*h$log-n2_lse(lw+2*z))
    if(is.null(grid))stopifnot(cess>=threshold-1e-8)
    L <- L+h$log; lw <- lw+z-h$log
    ess <- d4_ess(h$w); pre <- d7_ancestor(h$w,root)
    reset <- !ais && u<1 && ess<n/2
    if(reset) {
      idx <- d7_resample(h$w,3)
      root <- root[idx]; lw[] <- -log(n)
      g <- list(z=g$z[idx,,drop=FALSE],e=g$e[idx,,drop=FALSE],x=g$x[idx])
    }
    W <- exp(lw)
    acc <- numeric(5)
    for(m in seq_len(sweeps)) {
      step1 <- d6_move(a,g,u,cell,1,3,FALSE,TRUE)
      g <- step1$g; ix <- seq_along(step1$acc)
      acc[ix] <- acc[ix]+step1$acc
      if(swap) {
        g <- d8_swap(a,g,u)
        acc[5] <- acc[5]+attr(g,"accepted")
      }
    }
    ell <- d7_ell(a,g); path[[step+1L]] <- list(L=ell,w=W)
    if(u %in% d6_times)levels[[length(levels)+1L]] <- list(g=g,W=W,L=L,root=root)
    diag[[step]] <- c(t=u,L=L,cess=cess,ess=ess,max=max(h$w),reset=reset,
      pre=pre[1],post=d7_ancestor(W,root)[1],prior=acc[1],defensive=acc[3],scale=acc[4],swap=acc[5])
    t <- u
  }
  diag <- do.call(rbind,diag)
  stopifnot(length(levels)==8)
  list(levels=levels,grid=c(0,diag[,"t"]),diag=diag,path=path,seed=seed)
}
d8_two <- function(a,key,k,n,r,grid,swap=FALSE,ais=FALSE,sweeps=1,verbose=TRUE) {
  stopifnot(n%%2==0)
  f <- function(j)d8_one(a,key,k,n/2,r,j,grid,sweeps=sweeps,swap=swap,ais=ais)
  A <- f(1); B <- f(2)
  coarse <- if(ais)z8_grid(d6_schedule,0) else NULL
  ev <- z8_evidence(grid,A$path,B$path,log(a$tab$p[k]),coarse=coarse)
  stopifnot(ev$valid,max(abs(ev$forward[-1]-A$diag[,"L"]))<1e-8)
  pair <- Map(function(x,y)d7_merge(list(x,y)),A$levels,B$levels)
  ds <- rbind(A$diag,B$diag)
  if(verbose) {
    cat("PAIR",a$id,key,k,n,r,A$seed,B$seed,length(grid)-1,min(ds[,"cess"]),
      sum(ds[,"reset"]),min(ds[,"pre"]),min(ds[,"post"]),colSums(ds[,9:12]),
      "L",pair[[8]]$L,"diagnostics",ev$summary,"\n")
    cat("EDGE",a$id,key,k,n,r,"end,overlap,vF,vB,delta",
      c(t(as.matrix(ev$steps[,c("to","overlap","v_forward","v_bridge","disagreement")]))),"\n")
  }
  list(levels=pair,ev=ev$summary)
}
d8_join <- function(pairs) {
  lapply(1:8,function(i) {
    S <- lapply(pairs,function(p)p$levels[[i]])
    offsets <- c(0,head(cumsum(vapply(S,function(h)length(h$W),0)),-1))
    H <- d7_merge(S)
    H$L <- H$L+log(length(S))
    H$root <- unlist(Map(function(s,o)s$root+o,S,offsets))
    H$island <- unlist(Map(function(s,p)s$island*p,S,H$island))
    H
  })
}
d8_equip <- function(n,v) {
  stopifnot(n%%2==0,n/2>=length(v),all(is.finite(v)),all(v>=0),sum(v)>0)
  floor0 <- max(1,floor(.25*n/(2*length(v))))
  x <- (n/2-floor0*length(v))*v/sum(v)
  u <- floor(x)
  j <- head(order(x-u,decreasing=TRUE),n/2-floor0*length(v)-sum(u))
  u[j] <- u[j]+1
  stopifnot(sum(2*(floor0+u))==n)
  2*(floor0+u)
}
