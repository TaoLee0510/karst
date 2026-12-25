# Restricted initial distributions and temperature-matched physical moves.
d6_cells <- function(a,arm,n) {
  K <- if(arm %in% 3:4)0:min(3,a$d) else -1
  J <- if(arm==4 && a$free)1:4 else 0
  tab <- expand.grid(K=K,J=J)
  h <- nrow(tab)
  sizes <- n%/%h+as.integer(seq_len(h)<=n%%h)
  index <- rep(seq_len(h),sizes)
  tab$p <- vapply(seq_len(h),function(i) {
    k <- tab$K[i]; j <- tab$J[i]
    counts <- if(k<0)0:a$d else which(pmin(0:a$d,3)==k)-1
    sum(dbinom(counts,a$d,.05))*if(j)diff(d4_u)[j] else 1
  },0)
  stopifnot(abs(sum(tab$p)-1)<1e-12,all(tab$p>0))
  list(tab=tab,h=h,ix=split(seq_len(n),index),index=index,K=tab$K[index],
       J=tab$J[index],sizes=sizes)
}
d6_start <- function(a,cell,A,base) {
  n <- length(cell$K); d <- a$d
  if(cell$K[1]<0)z <- matrix(runif(n*d)<.05,n)*1 else {
    counts <- cell$K
    ix <- which(counts==3)
    if(length(ix))counts[ix] <- 2+sample.int(d-2,length(ix),TRUE,dbinom(3:d,d,.05))
    # Sort continuous keys independently in each row.
    keys <- matrix(runif(n*d),n)
    ord <- order(rep(seq_len(n),d),c(keys),method="radix")
    z <- matrix(0,n,d)
    z[ord] <- as.numeric(rep(1:d,n)<=rep(counts,each=d))
  }
  x <- rep(d4_m,n)
  if(a$free) {
    if(A==1) {
      u <- runif(n); j <- cell$J
      if(j[1]>0)u <- d4_u[j]+u*diff(d4_u)[j]
      x <- d4_z(u)
    } else {
      stopifnot(all(cell$J==0))
      b <- a$sb
      label <- if(A==2)rep(1,n) else sample.int(3,n,TRUE,c(.8*b$p,.2))
      m <- c(b$m,d4_m)[label]; s <- c(b$s,1.5)[label]
      lo <- pnorm(d6_bound[1],m,s); hi <- pnorm(d6_bound[2],m,s)
      x <- qnorm(lo+runif(n)*(hi-lo),m,s)
    }
  }
  e <- matrix(rnorm(n*d),n)
  if(base)e <- sweep(sweep(e,2,a$s,"*"),2,a$m,"+") else e <- e*sqrt(exp(2*x)+.35^2*z)
  list(z=z,x=x,e=e)
}
d6_ll <- function(a,g,A,base) {
  d <- sweep(g$e,2,a$y)
  j <- seq(1,a$d,2); r <- a$rho
  L <- log(2.7)-a$d/2*(log(2*pi*.05^2)+.5*log1p(-r^2))-
     .5*(rowSums(d*d)-2*r*rowSums(d[,j,drop=FALSE]*d[,j+1,drop=FALSE]))/(.05^2*(1-r*r))
  if(a$free)L <- L+d6_mix(a,g$x)-d6_q(a,g$x,A)
  if(base) {
    n <- nrow(d)
    L <- L+rowSums(dnorm(g$e,0,sqrt(exp(2*g$x)+.35^2*g$z),log=TRUE)-
         dnorm(g$e,rep(a$m,each=n),rep(a$s,each=n),log=TRUE))
  }
  L
}
d6_mh <- function(g,h,lr) {
  stopifnot(all(is.finite(lr)))
  ix <- log(runif(length(lr)))<lr
  g$e[ix,] <- h$e[ix,]; g$z[ix,] <- h$z[ix,]; g$x[ix] <- h$x[ix]
  attr(g,"accepted") <- sum(ix)
  g
}
d6_pairdraw <- function(a,g,i,t,cell,h=NULL) {
  n <- nrow(g$z)
  if(is.null(h))h <- d6_pair(a,i,t,if(a$free)g$x else d4_m)
  pp <- h$p
  if(cell$K[1]>=0) {
    rem <- rowSums(g$z)-g$z[,i]-g$z[,i+1]
    for(k in 1:4)pp[[k]] <- pp[[k]]*(pmin(3,rem+c(0,1,1,2)[k])==cell$K)
  }
  total <- Reduce("+",pp)
  stopifnot(all(total>0))
  v <- runif(n)*total
  l <- 1+(v>=pp[[1]])+(v>=pp[[1]]+pp[[2]])+(v>=pp[[1]]+pp[[2]]+pp[[3]])
  g$z[,i] <- (l-1)%%2;g$z[,i+1] <- (l-1)%/%2
  at <- function(field) {
    v <- unlist(lapply(h$h,"[[",field),use.names=FALSE)
    if(a$free)v[seq_len(n)+(l-1)*n] else v[l]
  }
  u <- rnorm(n); r <- sqrt(at("v1")); c1 <- at("cov")/r
  g$e[,i] <- at("m1")+r*u
  g$e[,i+1] <- at("m2")+u*c1+rnorm(n)*sqrt(at("v2")-c1^2)
  g
}
d6_single <- function(a,g,i,t,draw=TRUE) {
  j <- if(i%%2)i+1 else i-1
  y <- a$y[i]+a$rho*(g$e[,j]-a$y[j])
  R <- .05^2*(1-a$rho^2)
  prior <- exp(2*g$x)
  h <- lapply(0:1,function(k) {
    V <- prior+.35^2*k
    P <- 1/V+t/R
    M <- t*y/R/P
    list(m=M,s=1/sqrt(P),lp=log(if(k).05 else .95)-
      .5*(t*log(2*pi*R)+log(V*P)+t*y*y/R-P*M*M))
  })
  L <- d4_add(h[[1]]$lp,h[[2]]$lp)
  if(draw) {
    n <- length(y)
    z <- runif(n)<exp(h[[2]]$lp-L)
    g$z[,i] <- z*1
    g$e[,i] <- ifelse(z,h[[2]]$m,h[[1]]$m)+rnorm(n)*ifelse(z,h[[2]]$s,h[[1]]$s)
  }
  list(g=g,L=L,ell=dnorm(g$e[,i],y,sqrt(R),log=TRUE))
}
d6_D <- function(a,g,t,u,ell,D,step) {
  if(D==1) {
    old <- d6_single(a,g,1,t,FALSE); new <- d6_single(a,g,1,u)
    return(list(g=new$g,inc=(u-t)*(ell-old$ell)+new$L-old$L))
  }
  i <- if(D==2)1 else 1+2*((step-1)%%(a$d/2))
  x <- if(a$free)g$x else d4_m
  old <- d6_pair(a,i,t,x); new <- d6_pair(a,i,u,x)
  d1 <- g$e[,i]-a$y[i]; d2 <- g$e[,i+1]-a$y[i+1]
  e <- dnorm(d1,0,.05,log=TRUE)+dnorm(d2,a$rho*d1,.05*sqrt(1-a$rho^2),log=TRUE)
  list(g=d6_pairdraw(a,g,i,u,list(K=-1),new),inc=(u-t)*(ell-e)+new$L-old$L)
}
d6_move <- function(a,g,t,cell,A,B,base,checkpoint) {
  n <- length(g$x)
  # An independent restricted reference connects disconnected pair allocations.
  h <- d6_start(a,cell,A,base)
  L <- function(g)d6_ll(a,g,A,base)
  g <- d6_mh(g,h,t*(L(h)-L(g)))
  acc <- c(attr(g,"accepted"),0,0)
  if(base && checkpoint) {
    for(kind in 1:3) {
      i <- sample.int(a$d,1)
      h <- if(kind<3)d6_single(a,g,i,1)$g else d6_pairdraw(a,g,2*ceiling(i/2)-1,1,cell)
      g <- d6_mh(g,h,(t-1)*(L(h)-L(g)))
      acc[2] <- acc[2]+attr(g,"accepted")
    }
  }
  if(!base && B==1)for(i in 1:a$d)g <- d6_single(a,g,i,t)$g
  if(!base && B>=2)for(i in seq(1,a$d,2))g <- d6_pairdraw(a,g,i,t,cell)
  if((B>=3 || base) && checkpoint) {
    i <- sample.int(a$d,1)
    b <- a$bank[[i]]
    h <- g; x <- g$e[,i]; y <- d4_mixdraw(b,n);h$e[,i] <- y
    m <- if(base)a$m[i] else 0
    s <- if(base)a$s[i] else sqrt(exp(2*g$x)+.35^2*g$z[,i])
    ratio <- dnorm(y,m,s,log=TRUE)-dnorm(x,m,s,log=TRUE)+d4_mixlog(b,x)-d4_mixlog(b,y)
    g <- d6_mh(g,h,t*(L(h)-L(g))+ratio)
    acc[3] <- attr(g,"accepted")
    if(a$free && !base) {
      # Conditional reference draw of scale at fixed innovation and label.
      h <- g; h$x <- d6_start(a,cell,A,FALSE)$x
      h$e <- g$e*sqrt((exp(2*h$x)+.35^2*g$z)/(exp(2*g$x)+.35^2*g$z))
      g <- d6_mh(g,h,t*(L(h)-L(g)))
      acc <- c(acc,attr(g,"accepted"))
    }
  }
  if(cell$K[1]>=0)stopifnot(all(pmin(3,rowSums(g$z))==cell$K))
  if(cell$J[1]>0)stopifnot(all(findInterval(g$x,d4_breaks)==cell$J))
  list(g=g,acc=acc)
}
