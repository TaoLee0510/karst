d9_draw <- function(a,h,ids,n,code=NULL) {
  # Only relative branch weights are supplied to the categorical sampler.
  if(is.null(code)) {
    v <- h$L[ids]
    code <- ids[sample.int(length(ids),n,TRUE,exp(v-max(v)))]
  }
  u <- matrix(rnorm(n*a$d),n)
  e <- h$M[code,,drop=FALSE]+h$S[code,,drop=FALSE]*u
  for(i in seq(1,a$d,2)) {
    b <- h$B[[(i+1)/2]][code]
    e[,i+1] <- h$M[code,i+1]+u[,i]*b+u[,i+1]*sqrt(h$S[code,i+1]^2-b^2)
  }
  list(e=e,z=a$bits[code,,drop=FALSE],x=rep(d4_m,n))
}
d9_target <- function(a,tr,ids) {
  Z <- a$bits[ids,,drop=FALSE]
  distance <- as.matrix(dist(Z,method="manhattan"))
  # Null transition is admissible. Single-site flips and swaps are neighbors.
  nbr <- 1*(distance<=2)
  q <- sweep(nbr,2,tr$mass[ids],FUN="*")
  empty <- rowSums(q)==0
  q[empty,] <- nbr[empty,,drop=FALSE]
  q <- .75*q/rowSums(q)+.25*nbr/rowSums(nbr)
  stopifnot(max(abs(rowSums(q)-1))<1e-12,all((q>0)==(t(q)>0)))
  q
}
d9_pathB <- function(a,tr,key,k,ids,n,r,j,grid,target=TRUE) {
  # Preserve the exact subcell throughout every update.
  seed <- n2_seed("N9",a$id,key,k,ids[1],n,r,j)
  prior <- a$prior[ids]; mass <- sum(prior)
  L <- log(mass); lw <- rep(-log(n),n)
  ref <- d9_kernel(a,0)
  g <- d9_draw(a,ref,ids,n)
  root <- seq_len(n); S <- list(); t <- 0; reset <- 0
  q <- d9_target(a,tr,ids)
  cum <- t(apply(q,1,cumsum))
  cum[,ncol(cum)] <- 1
  acc <- numeric(4)
  for(u in grid[-1]) {
    lw <- lw+(u-t)*d7_ell(a,g); v <- d4_norm(lw); lw <- lw-v$log
    L <- L+v$log
    if(u<1 && d4_ess(v$w)<n/2) {
      ix <- d7_resample(v$w,3)
      root <- root[ix]; lw[] <- -log(n); reset <- reset+1
      g <- list(z=g$z[ix,,drop=FALSE],e=g$e[ix,,drop=FALSE],x=g$x[ix])
    }
    # Independent restricted prior jump. Its density cancels on both sides.
    y <- d9_draw(a,ref,ids,n)
    g <- d6_mh(g,y,u*(d7_ell(a,y)-d7_ell(a,g)))
    acc[1] <- acc[1]+attr(g,"accepted")
    if(length(ids)>1 && target) {
      old <- match(d7_codes(g$z),ids)
      jj <- 1+rowSums(cum[old,,drop=FALSE]<runif(n))
      y <- g; y$z <- a$bits[ids[jj],,drop=FALSE]
      # Innovations unchanged. Normal Jacobian cancels the branch SD ratio.
      y$e <- g$e*sqrt((.01^2+.35^2*y$z)/(.01^2+.35^2*g$z))
      logr <- log(prior[jj]/prior[old])+log(q[cbind(jj,old)]/q[cbind(old,jj)])
      g <- d6_mh(g,y,logr+u*(d7_ell(a,y)-d7_ell(a,g)))
      acc[2] <- acc[2]+attr(g,"accepted")
      ij <- sample.int(a$d,2); y <- g
      y$z[,ij] <- g$z[,rev(ij)]; y$e[,ij] <- g$e[,rev(ij)]
      bad <- !d7_codes(y$z)%in%ids
      y$z[bad,] <- g$z[bad,];y$e[bad,] <- g$e[bad,]
      g <- d6_mh(g,y,u*(d7_ell(a,y)-d7_ell(a,g)))
      acc[3] <- acc[3]+attr(g,"accepted")-sum(bad)
    }
    # Gibbs refresh of each adjacent pair, respecting every excluded code.
    h <- d9_kernel(a,u)
    z <- d7_codes(g$z)
    for(i in seq(1,a$d,2)) {
      exterior <- seq_len(a$nc)-1L-(a$bits[,i]+2*a$bits[,i+1])*2^(i-1)
      for(vv in unique(exterior[ids])) {
        ix <- which(exterior[z]==vv)
        if(!length(ix))next
        allowed <- ids[exterior[ids]==vv]
        p <- h$L[allowed]
        z[ix] <- allowed[sample.int(length(allowed),length(ix),TRUE,exp(p-max(p)))]
      }
    }
    g <- d9_draw(a,h,ids,n,z)
    stopifnot(all(d7_codes(g$z)%in%ids))
    # N8 corrected physical defensive bank proposal at a fixed label.
    i <- sample.int(a$d,1); b <- a$bank[[i]]; x <- g$e[,i]; y <- d4_mixdraw(b,n)
    sig <- sqrt(.01^2+.35^2*g$z[,i]); dest <- g; dest$e[,i] <- y
    lr <- dnorm(y,0,sig,log=TRUE)-dnorm(x,0,sig,log=TRUE)+d4_mixlog(b,x)-d4_mixlog(b,y)
    g <- d6_mh(g,dest,lr+u*(d7_ell(a,dest)-d7_ell(a,g)))
    acc[4] <- acc[4]+attr(g,"accepted")
    if(u %in% d6_times)S[[length(S)+1]] <- list(g=g,L=L,W=exp(lw),root=root)
    t <- u
  }
  cat("BPOP",key,k,ids[1],r,j,seed,n,reset,acc,"\n")
  S
}
d9_merge <- function(a,paths,groups) {
  # Population means are linear within subcell. Subcells are then summed.
  lapply(1:8,function(i) {
    S <- lapply(paths,function(P)d7_merge(lapply(P,"[[",i)))
    h <- d7_merge(S)
    h$L <- h$L+log(length(S))
    off <- c(0,head(cumsum(vapply(S,function(s)length(s$W),0)),-1))
    h$root <- unlist(Map(function(s,o)s$root+o,S,off))
    h$island <- unlist(Map(function(s,p)s$island*p,S,h$island))
    h$sub <- rep(seq_along(S),vapply(S,function(s)length(s$W),0))
    h$groups <- groups
    h
  })
}
