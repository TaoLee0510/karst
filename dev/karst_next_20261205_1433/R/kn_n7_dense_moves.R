# Count-restricted bridges. Each island chooses its own next temperature.
d7_bonus <- function(a,g)if(a$tilt>0)a$tilt*(rowSums(g$z)==a$d) else 0
d7_ell <- function(a,g)d6_ll(a,g,1,FALSE)+d7_bonus(a,g)
d7_block <- function(a,g,cell,i,t) {
  pair <- d6_pair(a,i,t,if(a$free)g$x else d4_m)
  if(cell$K[1]<0 && a$tilt==0)return(pair)
  outside <- rowSums(g$z)-g$z[,i]-g$z[,i+1]
  if(a$tilt>0)pair$p[[4]] <- pair$p[[4]]*exp(t*a$tilt*(outside==a$d-2))
  if(cell$K[1]>=0)for(j in 1:4)pair$p[[j]] <- pair$p[[j]]*
    (pmin(3,outside+c(0,1,1,2)[j])==cell$K)
  total <- Reduce("+",pair$p)
  stopifnot(all(total>0))
  pair$L <- pair$L+log(total)
  pair$p <- lapply(pair$p,function(z)z/total)
  pair
}
d7_pairmove <- function(a,g,cell,i,t) {
  h <- d7_block(a,g,cell,i,t)
  d6_pairdraw(a,g,i,t,list(K=-1),h)
}
d7_increment <- function(a,g,cell,t,i) {
  if(i==0) {
    ell <- d7_ell(a,g)
    return(function(u)(u-t)*ell)
  }
  # Exclude the entire tilted pair contribution from the exterior.
  ll <- d6_ll(a,g,1,FALSE)
  d1 <- g$e[,i]-a$y[i]; d2 <- g$e[,i+1]-a$y[i+1]
  exterior <- ll-dnorm(d1,0,.05,log=TRUE)-dnorm(d2,a$rho*d1,.05*sqrt(1-a$rho^2),log=TRUE)
  initial <- d7_block(a,g,cell,i,t)$L
  function(u)(u-t)*exterior+d7_block(a,g,cell,i,u)$L-initial
}
d7_step <- function(cell,lw,t,cap,threshold,inc) {
  W <- exp(lw)
  quality <- function(u) {
    v <- inc(u)
    min(vapply(cell$ix,function(k) {
      h <- v[k]; r <- exp(h-max(h)); p <- W[k]
      sum(p*r)^2/sum(p*r*r)
    },0))
  }
  if(threshold==0 || quality(cap)>=threshold)return(cap)
  lo <- t; hi <- cap
  for(k in 1:20) {
    mid <- (lo+hi)/2
    if(quality(mid)>=threshold)lo <- mid else hi <- mid
  }
  stopifnot(lo>t)
  lo
}
d7_sweep <- function(a,g,t,cell,extra) {
  # Independent restricted reference proposal connects fixed-K allocations.
  h <- d6_start(a,cell,1,FALSE)
  g <- d6_mh(g,h,t*(d7_ell(a,h)-d7_ell(a,g)))
  acc <- c(attr(g,"accepted"),0,0,0)
  if(extra) {
    i <- sample.int(a$d,1)
    h <- d6_single(a,g,i,t)$g
    # Ordinary full conditional proposal, corrected for the tilt, with
    # symmetric rejection of destinations outside the current count cell.
    lr <- rep_len(t*(d7_bonus(a,h)-d7_bonus(a,g)),length(g$x))
    ok <- log(runif(length(lr)))<lr
    if(cell$K[1]>=0)ok <- ok & pmin(3,rowSums(h$z))==cell$K
    g$e[ok,i] <- h$e[ok,i]; g$z[ok,i] <- h$z[ok,i]
    acc[2] <- sum(ok)
  }
  for(i in seq(1,a$d,2))g <- d7_pairmove(a,g,cell,i,t)
  if(extra) {
    n <- length(g$x); i <- sample.int(a$d,1)
    b <- a$bank[[i]]; x <- g$e[,i]; y <- d4_mixdraw(b,n)
    h <- g; h$e[,i] <- y
    s <- sqrt(exp(2*g$x)+.35^2*g$z[,i])
    ratio <- dnorm(y,0,s,log=TRUE)-dnorm(x,0,s,log=TRUE)+d4_mixlog(b,x)-d4_mixlog(b,y)
    g <- d6_mh(g,h,t*(d7_ell(a,h)-d7_ell(a,g))+ratio)
    acc[3] <- attr(g,"accepted")
    if(a$free) {
      h <- g; h$x <- d4_z(runif(n))
      h$e <- g$e*sqrt((exp(2*h$x)+.35^2*g$z)/(exp(2*g$x)+.35^2*g$z))
      g <- d6_mh(g,h,t*(d7_ell(a,h)-d7_ell(a,g)))
      acc[4] <- attr(g,"accepted")
    }
  }
  if(cell$K[1]>=0)stopifnot(all(pmin(3,rowSums(g$z))==cell$K))
  list(g=g,acc=acc)
}
d7_config <- function(arm,rule=if(arm %in% 2:5)2 else 0,
                       sweeps=if(arm %in% 2:5)3 else 1,
                       islands=if(arm %in% 3:5)4 else 1,
                       method=if(arm %in% 3:5)3 else 1,trigger=.5) {
  list(arm=arm,rule=rule,sweeps=sweeps,islands=islands,method=method,trigger=trigger)
}
d7_diag <- function(g,W,id,a) {
  group <- pmin(3,rowSums(g$z))
  counts <- lapply(0:3,function(j)which(group==j))
  if(a$free)counts <- c(counts,lapply(1:4,function(j)which(findInterval(g$x,d4_breaks)==j)))
  unlist(lapply(c(list(seq_along(W)),counts),function(ix)c(d7_ancestor(W[ix],id[ix]),sum(W[ix]))))
}
d7_island <- function(a,phase,conf,N,r,island,raw=FALSE) {
  arm <- conf$arm; n <- N/conf$islands
  seed <- n2_seed("N7","dense",phase,a$id,arm,N,r,island,conf$rule,conf$sweeps,
                  conf$islands,conf$method,conf$trigger)
  cell <- d6_cells(a,if(arm %in% 1:5)3 else 2,n)
  g <- d6_start(a,cell,1,FALSE)
  anchors <- matrix(seq_len(n),n,1)
  t <- 0; step <- 0L; S <- list(); path <- list(); masks <- list()
  lw <- -log(cell$sizes[cell$index]); L <- log(cell$tab$p)
  times <- if(arm==7)sort(c(d6_schedule,(d6_schedule+c(0,head(d6_schedule,-1)))/2)) else
           if(arm==6)d6_schedule else d6_times
  quality <- list(c(.8,.8,.8),c(.9,.9,.9),c(.8,.95,.98),c(.9,.98,.99))[[conf$rule+1]]
  cat("BEGIN",a$id,phase,unlist(conf),N,r,island,seed,"sizes",cell$sizes,"\n")
  while(t<1) {
    step <- step+1L
    stopifnot(step<512)
    i <- if(arm %in% c(5,6))1+2*((step-1)%%(a$d/2)) else 0
    inc <- d7_increment(a,g,cell,t,i)
    target <- if(arm>=6)0 else quality[1+(t>=.25)+(t>=.75)]
    u <- d7_step(cell,lw,t,min(times[times>t]),target,inc)
    z <- inc(u)
    if(i>0)g <- d7_pairmove(a,g,cell,i,u)
    ix <- seq_len(n)
    reset <- logical(cell$h); ess <- top <- cess <- loginc <- numeric(cell$h)
    for(j in seq_len(cell$h)) {
      m <- cell$ix[[j]]
      v <- d4_norm(lw[m]+z[m])
      loginc[j] <- v$log
      cess[j] <- exp(2*v$log-n2_lse(lw[m]+2*z[m]))
      lw[m] <- lw[m]+z[m]-v$log
      ess[j] <- d4_ess(v$w); top[j] <- max(v$w)
      reset[j] <- arm!=7 && u<1 && ess[j]<conf$trigger*length(m)
      if(reset[j])ix[m] <- m[d7_resample(v$w,conf$method)]
    }
    stopifnot(min(cess)>=target-1e-8)
    L <- L+loginc
    tot <- n2_lse(L)
    W <- exp(lw+L[cell$index]-tot)
    if(u %in% c(.25,.5,.75))anchors <- cbind(anchors,seq_len(n))
    pre <- d7_diag(g,W,anchors[,1],a)
    if(any(reset) && ncol(anchors)>1)cat("LOCALPRE",seed,u,apply(anchors[,-1,drop=FALSE],2,function(id)d7_diag(g,W,id,a)),"\n")
    if(any(reset)) {
      if(raw)cat("RAW",a$id,seed,step,"weights",W,"index",ix,"\n")
      masks[[length(masks)+1L]] <- digest::digest(list(W,ix),algo="xxhash64")
      lw[reset[cell$index]] <- -log(cell$sizes[cell$index[reset[cell$index]]])
      g <- list(x=g$x[ix],e=g$e[ix,,drop=FALSE],z=g$z[ix,,drop=FALSE])
      anchors <- anchors[ix,,drop=FALSE]
      W <- exp(lw+L[cell$index]-tot)
    }
    post <- if(any(reset))d7_diag(g,W,anchors[,1],a) else pre
    if(any(reset) && ncol(anchors)>1)cat("LOCALPOST",seed,u,apply(anchors[,-1,drop=FALSE],2,function(id)d7_diag(g,W,id,a)),"\n")
    stopifnot(abs(sum(W)-1)<1e-8)
    checkpoint <- u %in% d6_times
    old <- g$z; acc <- numeric(4)
    for(j in seq_len(if(u>=.25)conf$sweeps else 1)) {
      h <- d7_sweep(a,g,u,cell,checkpoint || arm %in% 2:5)
      g <- h$g;acc <- acc+h$acc
    }
    path[[step]] <- c(u,tot,min(cess),min(ess),max(top),sum(reset),pre[1:3],post[1:3],
                    sum(g$z>old),sum(g$z<old),acc)
    if(raw || any(reset) || checkpoint)cat("RESET",seed,step,u,"pre",pre,"post",post,
             "cellLogZ",L,"cess",cess,"ess",ess,"top",top,"reset",as.integer(reset),"\n")
    if(checkpoint) {
      local <- apply(anchors,2,function(id)d7_diag(g,W,id,a))
      cat("LINEAGE",seed,u,"globalAndLocal",local,"\n")
      S[[length(S)+1L]] <- list(g=g,W=W,L=tot,cells=L,root=anchors[,1])
    }
    t <- u
  }
  cat("PATH",seed,length(path),unlist(path),"hash",
    digest::digest(list(masks,g,anchors,W),algo="sha256"),"\n")
  S
}
d7_merge <- function(s) {
  pooled <- d7_pool(vapply(s,"[[",0,"L"))
  Z <- lapply(s,"[[","g")
  g <- list(e=do.call(rbind,lapply(Z,"[[","e")),z=do.call(rbind,lapply(Z,"[[","z")),
            x=unlist(lapply(Z,"[[","x")))
  W <- unlist(Map(function(x,w)x$W*w,s,pooled$w))
  roots <- unlist(Map(function(x,k)x$root+(k-1)*length(x$W),s,seq_along(s)))
  stopifnot(abs(sum(W)-1)<1e-8)
  list(g=g,W=W,L=pooled$L,root=roots,island=pooled$w)
}
d7_stream <- function(a,phase,conf,N,r,raw=FALSE) {
  S <- lapply(seq_len(conf$islands),function(j)d7_island(a,phase,conf,N,r,j,raw))
  lapply(1:8,function(j)d7_merge(lapply(S,"[[",j)))
}
