# B2 and B3. The surrounding loop owns particle identifiers and child masses.
# Every resampling argument except the packed state V and its index is local.

# Score the two frozen pilot thresholds per observed site in site-major order.
# Only observed major sites have positive weight in the centering sum.
f11_proxy <- function(B,P,V,ix) {
  j <- which(B$obs)
  at <- P$tailpts
  stopifnot(length(j)==3L,identical(dim(at),c(3L,2L)),all(is.finite(at)),
            all(at[,2]>=at[,1]))
  a <- rowSums(B$C$b$S$y)[j]*(j<=B$t$n_major)
  rate <- exp(V$X[B$V$g[j],ix,drop=FALSE])*(2*exp(B$t$log_self[j])-1)
  center <- drop(crossprod(a/sum(a),rate))
  F <- t(rate)-center
  band <- pmax(.001,.05*(at[,2]-at[,1]))
  J <- c(1L,1L,2L,2L,3L,3L)
  u <- (t(F[,J,drop=FALSE])-c(t(at))) * (rep(c(-1,1),3L)/band[J])
  H <- .001+.998*t(plogis(u))
  stopifnot(all(is.finite(H)))
  H
}

# Square-root founder allocation per tail, retaining proportional shares
# inside each founder. The explicit uniform component survives exp underflow.
f11_q <- function(w,id,H) {
  n <- length(w)
  stopifnot(n>=1L,length(id)==n,!anyNA(id),is.matrix(H),nrow(H)==n,ncol(H)>0L,
            all(is.finite(w)),all(w>=0),abs(sum(w)-1)<1e-7,
            all(is.finite(H)),all(H>0))
  a <- match(id,unique(id))
  h <- H*w
  v <- rowsum(h,a,reorder=FALSE)[a,,drop=FALSE]
  v[v==0] <- 1
  y <- h/sqrt(v)
  y <- t(t(y)/colSums(y))
  q <- .50*w+.05/n+.45*rowMeans(y)
  q <- q/sum(q)
  stopifnot(all(is.finite(q)),min(q)>0)
  q
}

# Always carry the realized random total into the evidence product.
f11_corr <- function(lw,q,pick) {
  n <- length(lw)
  stopifnot(length(q)==n,length(pick)==n,all(is.finite(q)),all(q>0),
            abs(sum(q)-1)<1e-10,all(pick>=1L & pick<=n & pick==floor(pick)),
            abs(sum(exp(lw))-1)<1e-7)
  a <- lw[pick]-log(n*q[pick])
  m <- max(a)
  stopifnot(is.finite(m))
  l <- m+log(sum(exp(a-m)))
  list(lw=a-l,l=l)
}

f11_stat <- function(w,id,H) {
  h <- H*w
  v <- rowsum(h,id,reorder=FALSE)
  a <- colSums(h)
  cbind(mass=a,ess=a^2/colSums(h*h),fe=a^2/colSums(v*v),top=apply(v,2,max)/a)
}

f11_reset <- function(B,P,V,ix,lw,id,aware=FALSE) {
  n <- length(ix)
  w <- exp(lw)
  stopifnot(n>=1L,length(lw)==n,length(id)==n,abs(sum(w)-1)<1e-7)
  H <- f11_proxy(B,P,V,ix)
  q <- if(aware)f11_q(w,id,H) else w
  pick <- s7_index(q,2L)
  s <- if(aware)f11_corr(lw,q,pick) else list(lw=rep(-log(n),n),l=0)
  stat <- cbind(f11_stat(w,id,H),f11_stat(exp(s$lw),id[pick],H[pick,,drop=FALSE]))
  colnames(stat) <- c("pre_mass","pre_ess","pre_fe","pre_top",
                      "post_mass","post_ess","post_fe","post_top")
  stopifnot(all(is.finite(stat)))
  list(pick=pick,lw=s$lw,l=s$l,stat=stat,q=q)
}

# Log reference density minus log proposal density. Rows are innovations,
# columns index the three observed sites. Marginalize the branch of origin.
f11_ratio <- function(U) {
  stopifnot(is.matrix(U),ncol(U)==3L,all(is.finite(U)))
  a <- 1.5*U
  z <- cbind(a,-a)-(1.5^2/2+log(12))
  b <- pmax(log(.5),z[,1],z[,2],z[,3],z[,4],z[,5],z[,6])
  -b-log(exp(log(.5)-b)+rowSums(exp(z-b)))
}

f11_start <- function(B,n,u,keys,aux=FALSE) {
  V <- s9_start(B,n,u,keys)
  if(!aux)return(list(V=V,lw=rep(-log(n),n),l=0,logratio=numeric(n),branch=integer(n)))
  j <- which(B$obs)
  stopifnot(length(j)==3L)
  branch <- pmax(0L,sample.int(12L,n,replace=TRUE)-6L)
  sd <- s6_sd(V$Z,V$b)
  take <- which(branch>0L)
  if(length(take)) {
    b <- branch[take]
    at <- cbind(j[(b+1L)%/%2L],take)
    E <- V$E
    E[at] <- E[at]+1.5*sd[at]*ifelse(b%%2L==1L,-1,1)
    V <- s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,V$b)
  }
  logratio <- f11_ratio(t(V$E[j,,drop=FALSE]/sd[j,,drop=FALSE]))
  m <- max(logratio)
  logsum <- m+log(sum(exp(logratio-m)))
  stopifnot(all(is.finite(logratio)),m<=log(2)+1e-12)
  list(V=V,lw=logratio-logsum,l=logsum-log(n),logratio=logratio,branch=branch)
}
