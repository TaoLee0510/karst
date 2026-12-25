# Complete conditional laws after reassembling all count cells.
d7_codes <- function(z)1L+as.integer(z%*%2^(0:(ncol(z)-1)))
d7_tab <- function(code,w,k) {
  a <- numeric(k)
  a[unique(code)] <- c(rowsum(w,code,reorder=FALSE))
  a
}
d7_expand <- function(M,p) {
  if(!is.null(p))for(j in seq_len(ncol(p)))M <- cbind(M*(1-p[,j]),M*p[,j])
  M
}
d7_law <- function(a,g,t,D) {
  n <- length(g$x)
  # Responsibilities condition on physical e. The T28 tilt enters separately.
  v <- exp(2*g$x)
  p <- plogis(log(.05/.95)+dnorm(g$e,0,sqrt(v+.35^2),log=TRUE)-dnorm(g$e,0,sqrt(v),log=TRUE))
  if(D==1) {
    y <- a$y[1]+a$rho*(g$e[,2]-a$y[2])
    R <- .05^2*(1-a$rho^2)
    logI <- function(V)-.5*(log1p(t*V/R)+t*y*y/(R+t*V))
    p[,1] <- plogis(log(.05/.95)+logI(v+.35^2)-logI(v))
  }
  if(D==2) {
    pair <- d6_pair(a,1,t,if(a$free)g$x else d4_m)
    block <- vapply(pair$p,function(x)rep_len(x,n),numeric(n))
  } else {
    x <- p[,1]; y <- p[,2]
    block <- cbind((1-x)*(1-y),x*(1-y),(1-x)*y,x*y)
  }
  # Joint first pair, then the remaining conditionally independent sites.
  p[,1] <- block[,2]+block[,4]; p[,2] <- block[,3]+block[,4]
  K <- cbind(block[,1],block[,2]+block[,3],block[,4])
  if(a$d>2)for(j in 3:a$d)K <- cbind(K*(1-p[,j]),0)+cbind(0,K*p[,j])
  extra <- expm1(t*a$tilt)*K[,a$d+1]
  den <- 1+extra
  K[,a$d+1] <- K[,a$d+1]+extra
  list(K=K/den,marg=(p+extra)/den,block=block,p=p,extra=extra,den=den)
}
d7_conditional <- function(a,g,w,t,q,D) {
  n <- length(w); d <- a$d
  h <- d7_law(a,g,t,D)
  # Outer products of the two half-label matrices evaluate every assignment.
  # The first pair is never split. The last entry receives the all-broad tilt.
  mid <- max(2L,d%/%2)
  ix <- if(mid>2)3:mid
  jx <- if(mid<d)(mid+1):d
  A <- numeric(2^d)
  for(lo in seq(1,n,by=1024L)) {
    r <- lo:min(n,lo+1023L)
    X <- d7_expand(h$block[r,,drop=FALSE],if(length(ix))h$p[r,ix,drop=FALSE])
    Y <- d7_expand(matrix(1,length(r),1),if(length(jx))h$p[r,jx,drop=FALSE])
    A <- A+c(crossprod(X*(w[r]/h$den[r]),Y))
  }
  A[length(A)] <- A[length(A)]+sum(w*h$extra/h$den)
  active <- matrix(0,n,length(q$idx))
  for(k in seq_along(q$idx)) {
    z <- q$idx[k]-1
    P <- h$block[,1+z%%4]
    if(d>2)for(j in 3:d)P <- P*if(z%/%2^(j-1)%%2)h$p[,j] else 1-h$p[,j]
    if(z==2^d-1)P <- P+h$extra
    active[,k] <- P/h$den
  }
  weak <- 1-rowSums(active)
  stopifnot(min(weak)>=-1e-10,abs(sum(A)-1)<1e-9,max(abs(rowSums(h$K)-1))<1e-9,
    max(c(0,abs(A[q$idx]-colSums(w*active))))<1e-9)
  list(A=A,K=h$K,broad=h$marg,active=active,weak=pmax(weak,0))
}
d7_measure <- function(a,g,w,q,t,D=-1) {
  d <- a$d; code <- d7_codes(g$z)
  sampled <- d7_tab(code,w,2^d)
  if(D<0) {
    h <- list(A=sampled,K=outer(rowSums(g$z),0:d,"==")*1,broad=g$z,
      active=outer(code,q$idx,"==")*1,weak=as.numeric(!code %in% q$idx))
  } else h <- d7_conditional(a,g,w,t,q,D)
  hk <- cbind(h$K[,1:3],if(d>2)rowSums(h$K[,-(1:3),drop=FALSE]) else 0)
  R <- cbind(h$broad,hk,if(a$free)outer(findInterval(g$x,d4_breaks),1:4,"==")*1,
             h$active,h$weak,h$K)
  p <- colSums(w*R)
  ce <- p*p/pmax(1e-300,colSums((w*R)^2))
  target <- c(q$p,q$K)
  stopifnot(length(p)==length(target),abs(sum(sampled)-1)<1e-8)
  list(p=p,A=h$A,ce=min(ce[p>=.01 | target>=.01]),sampled=sampled,
       missed=any(h$A[q$idx]==0),omitted=sum(q$alloc[sampled==0]),
       gap=max(abs(c(p-target,h$A-q$alloc))))
}
d7_fitness <- function(a,g,w,A,D) {
  d <- a$d
  obs <- matrix(0,d,5)
  for(i in seq(1,d,2)) {
    h <- d6_pair(a,i,1,if(a$free)g$x else d4_m)
    if(a$free) {
      # Reassemble by scale. For the sole free-scale pair keep its label
      # conditional on that particular scale, never the pooled label alone.
      if(is.null(A)) {
        code <- 1+g$z[,1]+2*g$z[,2]
        ww <- w
        at <- function(k)unlist(lapply(h$h,"[[",k))[seq_along(w)+length(w)*(code-1)]
      } else {
        ww <- as.numeric(w*d7_law(a,g,1,D)$block)
        at <- function(k)unlist(lapply(h$h,"[[",k))
      }
    } else {
      if(is.null(A))ww <- d7_tab(1+g$z[,i]+2*g$z[,i+1],w,4) else
        ww <- d7_tab(1+(seq_along(A)-1)%/%2^(i-1)%%4,A,4)
      at <- function(k)unlist(lapply(h$h,"[[",k))
    }
    for(j in 1:2)obs[i+j-1,] <- d5_obs(ww,at(paste0("m",j)),sqrt(at(paste0("v",j))))
  }
  obs
}
