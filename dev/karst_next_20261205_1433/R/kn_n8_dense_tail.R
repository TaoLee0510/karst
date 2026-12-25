# Rao-Blackwellized assignment and endpoint contributions.
d8_cond <- function(a,s,t,arm) {
  g <- s$g
  v <- exp(2*g$x)
  odds <- log(.05/.95)+dnorm(g$e,0,sqrt(v+.35^2),log=TRUE)-dnorm(g$e,0,sqrt(v),log=TRUE)
  if(arm==1) {
    odds[,1:2] <- 0
    p <- d6_pair(a,1,t,g$x)$h
    pair <- do.call(cbind,lapply(p,"[[","lp"))
    U <- odds%*%t(a$bits)+pair[,1+a$bits[,1]+2*a$bits[,2],drop=FALSE]
  } else U <- odds%*%t(a$bits)
  if(arm>=2)U[outer(pmin(3,rowSums(g$z)),a$K,"!=")] <- -Inf
  M <- exp(U-U[cbind(seq_len(nrow(U)),max.col(U,ties.method="first"))])
  M <- M/rowSums(M)
  stopifnot(max(abs(rowSums(M)-1))<1e-9)
  b <- if(a$free)findInterval(g$x,d4_breaks,rightmost.closed=TRUE) else rep(4,length(s$W))
  W <- s$W*M
  r <- d8_flat(a,W,b)
  r$L <- s$L; r$W <- W; r$x <- g$x; r$b <- b
  r
}
d8_laws <- function(a,r,weights=r$P) {
  ratio <- weights/pmax(r$P,1e-300)
  M <- r$W
  for(i in seq_along(a$K))M[,i] <- M[,i]*ratio[d8_region(a,a$K[i],r$b)]
  if(a$free)d8_law(a,r$x,M) else d8_law(a,d4_m,matrix(colSums(M),1))
}
d8_tail <- function(a,r,obs) {
  H <- d8_law(a,if(a$free)r$x else d4_m,r$W)
  out <- list()
  for(i in seq_len(a$d))for(side in 1:2) {
    y <- obs[i,3+side]; z <- log1p(y); p <- if(side==1).025 else .975
    h <- H[[i]]
    F <- matrix(pnorm(z,h$m,h$s),ncol=4)
    D <- matrix(dnorm(z,h$m,h$s),ncol=4)/(1+y)
    if(!a$free) {
      F <- matrix(rep(F,each=nrow(h$p)),ncol=4)
      D <- matrix(rep(D,each=nrow(h$p)),ncol=4)
    }
    w <- rowSums(h$p*F)
    wt <- if(side==1)w else rowSums(h$p*(1-F))
    j <- 2*ceiling(i/2)-1
    prob <- F[,1+a$bits[,j]+2*a$bits[,j+1],drop=FALSE]
    parts <- d8_flat(a,r$W*if(side==1)prob else 1-prob,r$b)$P
    stopifnot(abs(sum(wt)-sum(parts))<1e-9)
    out[[length(out)+1]] <- list(w=wt,parts=parts,delta=sum(w)-p,density=sum(h$p*D))
  }
  out
}
d8_train <- function(a) {
  start <- d4_clock()
  kk <- seq_len(a$H)
  grid <- lapply(kk,function(k) {
    p <- d8_one(a,"train",k,96,1,1)
    cat("SCHEDULE",a$id,k,p$seed,p$grid,"\n")
    p$grid
  })
  cost1 <- d4_clock()-start
  pilot <- lapply(kk,function(k)lapply(1:4,function(j) {
    h <- d8_one(a,"risk",k,64,j,1,grid[[k]])$levels[[8]]
    d8_cond(a,h,1,3)
  }))
  L <- t(vapply(pilot,function(ss)vapply(ss,"[[",0,"L"),numeric(4)))
  Z <- exp(L-max(L)); Zm <- rowMeans(Z)
  P <- Zm/sum(Zm)
  W <- do.call(rbind,unlist(lapply(kk,function(k)lapply(1:4,function(j)
    pilot[[k]][[j]]$W*Z[k,j]/sum(Z))),recursive=FALSE))
  x <- unlist(lapply(pilot,function(ss)lapply(ss,"[[","x")))
  H <- d8_law(a,if(a$free)x else d4_m,W)
  Q <- d8_obs(H)
  dens <- vapply(d8_tail(a,list(x=x,W=W,b=if(a$free)findInterval(x,d4_breaks,rightmost.closed=TRUE) else rep(4,length(x))),Q),
                 "[[",0,"density")
  stopifnot(all(dens>0))
  scores <- t(vapply(kk,function(k) {
    rZ <- Z[k,]/Zm[k]
    delta <- t(vapply(pilot[[k]],function(r)vapply(d8_tail(a,r,Q),"[[",0,"delta"),numeric(2*a$d)))
    e <- sd(rZ)*8
    v <- apply(rZ*delta,2,sd)*8/dens
    cat("RISK",a$id,k,P[k],"unit",e,v,"cov",cov(rZ,delta),"\n")
    c(evidence=e,tail=max(v),joint=sqrt((e/.005)^2+sum((v/.01)^2)))
  },numeric(3)))
  cost <- lengths(grid)-1L
  v <- cbind(equal=1,mass=P,scores*(P/sqrt(cost)))
  stopifnot(all(is.finite(v)),min(v)>=0)
  cat("PILOT",a$id,"mass",P,"obs",Q,"density",dens,"\n")
  list(grid=grid,v=v,setup=cost1,full=d4_clock()-start)
}
