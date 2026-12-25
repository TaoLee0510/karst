d11_slice <- function(a,g,t,ix) {
  n <- nrow(g$e); d <- length(ix)
  scale <- sqrt(a$sigma^2+.35^2*g$z[,ix,drop=FALSE])
  nu <- matrix(rnorm(n*d),n)*scale
  level <- t*d7_ell(a,g)+log(runif(n))
  angle <- runif(n,0,2*pi)
  left <- angle-2*pi; right <- angle
  pending <- seq_len(n); iter <- 0
  while(length(pending)) {
    iter <- iter+1L;stopifnot(iter<256)
    idx <- pending; theta <- angle[idx]
    y <- g$e[idx,,drop=FALSE]
    y[,ix] <- y[,ix,drop=FALSE]*cos(theta)+nu[idx,,drop=FALSE]*sin(theta)
    ok <- t*d7_ell(a,list(e=y))>=level[idx]
    if(any(ok))g$e[idx[ok],ix] <- y[ok,ix,drop=FALSE]
    pending <- idx[!ok]
    if(!length(pending))break
    neg <- pending[angle[pending]<0];pos <- pending[angle[pending]>=0]
    left[neg] <- angle[neg]; right[pos] <- angle[pos]
    angle[pending] <- runif(length(pending),left[pending],right[pending])
  }
  g
}
d11_rw <- function(a,g,t,ix,V) {
  n <- nrow(g$e); d <- length(ix)
  sd <- sqrt(a$sigma^2+.35^2*g$z[,ix,drop=FALSE])
  x <- g$e[,ix,drop=FALSE]/sd
  y <- x+matrix(rnorm(n*d),n)%*%chol(V[ix,ix,drop=FALSE])*(1.25/sqrt(d))
  h <- g; h$e[,ix] <- y*sd
  d6_mh(g,h,t*(d7_ell(a,h)-d7_ell(a,g))+.5*rowSums(x*x-y*y))
}
d11_restricted <- function(a,g,t,ids) {
  n <- nrow(g$z)
  y <- d10_draw(a,d10_kernel(a,0),ids,n)
  g <- d6_mh(g,y,t*(d7_ell(a,y)-d7_ell(a,g)))
  h <- d10_kernel(a,t); z <- d7_codes(g$z)
  for(i in seq(1,a$d,2)) {
    ex <- seq_len(a$nc)-1L-(a$bits[,i]+2*a$bits[,i+1])*2^(i-1)
    for(v in unique(ex[ids])) {
      idx <- which(ex[z]==v)
      if(!length(idx))next
      allow <- ids[ex[ids]==v]
      p <- h$L[allow]
      z[idx] <- allow[sample.int(length(allow),length(idx),TRUE,exp(p-max(p)))]
    }
  }
  g <- d10_draw(a,h,ids,n,z)
  i <- sample.int(a$d,1); b <- a$bank[[i]]; x <- g$e[,i]
  y <- d4_mixdraw(b,n); sd <- sqrt(a$sigma^2+.35^2*g$z[,i]); dest <- g; dest$e[,i] <- y
  lr <- dnorm(y,0,sd,log=TRUE)-dnorm(x,0,sd,log=TRUE)+d4_mixlog(b,x)-d4_mixlog(b,y)
  d6_mh(g,dest,lr+t*(d7_ell(a,dest)-d7_ell(a,g)))
}
d11_move <- function(a,tr,E,cell,g,t,stage,o,A,ais=FALSE) {
  ids <- o$ids; n <- nrow(g$e)
  if(o$split)g <- d11_restricted(a,g,t,ids) else {
    g <- E$d6_move(a,g,t,cell,1,3,FALSE,TRUE)$g
    if(!ais)g <- d8_swap(a,g,t)
  }
  if(A>0) {
    ix <- switch(1+(stage-1)%%3,sample.int(a$d,1),2*sample.int(a$d/2,1)+c(-1,0),seq_len(a$d))
    if(A%in%c(1,3))g <- d11_slice(a,g,t,ix)
    if(A%in%c(2,3))g <- d11_rw(a,g,t,ix,tr$cov[[o$k]])
    if(A==3&&length(ids)>1) {
      h <- d10_kernel(a,t); p <- d11_law(a,ids,tr$mass)$q
      old <- match(d7_codes(g$z),ids)
      new <- sample.int(length(ids),n,TRUE,p)
      ok <- log(runif(n))<(h$L[ids[new]]-h$L[ids[old]]+log(p[old]/p[new]))
      old[ok] <- new[ok]
      g <- d10_draw(a,h,ids,n,ids[old])
    }
  }
  stopifnot(all(d7_codes(g$z)%in%ids))
  g
}
d11_monitor <- function(z,W,root,tr) {
  T <- tr$cut[z,,drop=FALSE]*W
  c(vapply(seq_len(ncol(T)),function(i) {
    x <- T[,i]
    if(!sum(x))return(c(0,0,0,0))
    c(sum(x),d4_ess(x),d10_stats(x,root))
  },numeric(4)))
}
d11_path <- function(a,tr,E,o,key,index,r,j,A,B,ais) {
  n <- o$u; ids <- o$ids; k <- o$k
  seed <- n2_seed("N11",a$id,key,index,r,j)
  grid <- if(ais)z8_grid(d6_schedule,1) else tr$grid[[k]]
  cell <- list(K=rep(a$tab$K[k],n),J=rep(a$tab$J[k],n),ix=list(seq_len(n)))
  L <- log(sum(a$prior[ids])); lw <- rep(-log(n),n)
  if(o$kind=="base") {
    g <- if(!o$split)E$d6_start(a,cell,1,FALSE) else d10_draw(a,d10_kernel(a,0),ids,n)
  } else {
    z <- d11_law(a,ids,if(o$kind=="tail")tr$tail else tr$weak)
    jj <- sample.int(length(ids),n,TRUE,z$q)
    g <- d10_draw(a,d10_kernel(a,0),ids,n,ids[jj])
    v <- d4_norm(lw+log(z$ratio[jj]))
    L <- L+v$log; lw <- log(v$w)
  }
  root <- seq_len(n); S <- list(); t <- 0
  trigger <- switch(B,B11=.25,B12=.35,B4=.35,.5)
  reset <- priorMoves <- up <- down <- back <- 0
  original <- g$z[,1]; away <- rep(FALSE,n)
  for(s in seq_len(length(grid)-1)) {
    u <- grid[s+1]
    lw <- lw+(u-t)*d7_ell(a,g)
    v <- d4_norm(lw); L <- L+v$log; lw <- lw-v$log
    if(!ais && u<1 && d4_ess(v$w)<n*trigger) {
      if(B%in%c("B11","B12","B13","B4")&&tr$danger[[k]][s]) {
        g <- d11_move(a,tr,E,cell,g,u,s,o,A)
        priorMoves <- priorMoves+1
      }
      reset <- reset+1L
      z <- d7_codes(g$z)
      before <- d11_monitor(z,v$w,root,tr)
      q <- if(B%in%c("B2","B4"))d11_q(v$w,root) else v$w
      idx <- d7_resample(q,3)
      fac <- d11_weights(v$w,q,idx)
      L <- L+fac$dL; lw <- log(fac$W)
      root <- root[idx]
      original <- original[idx]; away <- away[idx]
      g <- list(e=g$e[idx,,drop=FALSE],z=g$z[idx,,drop=FALSE],x=g$x[idx])
      after <- d11_monitor(z[idx],fac$W,root,tr)
      cat("RESET",seed,s,u,fac$dL,signif(c(before,after),5),"\n")
    }
    old <- g$z[,1]
    g <- d11_move(a,tr,E,cell,g,u,s,o,A,ais)
    new <- g$z[,1]
    up <- up+sum(new>old); down <- down+sum(new<old)
    away <- away | old!=original
    back <- back+sum(away & new==original);away <- new!=original
    if(u%in%d6_times)S[[length(S)+1]] <- list(g=g,L=L+log(o$lambda),W=exp(lw),root=root)
    t <- u
  }
  stopifnot(length(S)==8)
  cat("PATH",a$id,key,index,k,r,j,seed,n,o$kind,reset,priorMoves,up,down,back,L,"\n")
  list(S=S,diag=c(reset,priorMoves,up,down,back))
}
d11_stream <- function(a,tr,phase,arm,n,r,A,B,C) {
  key <- paste(phase,arm,n,sep="_"); E <- d10_old(a)
  ais <- phase%in%c("main","reserved") && arm==8
  if(ais)tr$v[,"joint"] <- 1
  groups <- d11_layout(a,tr,n,B,C)
  D <- numeric(5)
  paths <- lapply(seq_along(groups),function(i) {
    o <- groups[[i]]
    if(r==1)cat("GROUP",a$id,key,i,o$k,o$kind,o$lambda,o$u*2,o$split,o$selected,
          o$minimum,o$predicted,"codes",o$ids-1,"\n")
    lapply(1:2,function(j) {
      p <- d11_path(a,tr,E,o,key,i,r,j,A,B,ais)
      D <<- D+p$diag
      p$S
    })
  })
  S <- d9_merge(a,paths,lapply(groups,"[[","ids"))
  S[[8]]$pop <- rep(seq_len(2*length(paths)),rep(vapply(groups,"[[",0,"u"),each=2))
  S[[8]]$parent <- vapply(groups,"[[",0,"k")[S[[8]]$sub]
  stopifnot(length(S[[8]]$W)==n,all(S[[8]]$root>=1 & S[[8]]$root<=n),
      all(pmin(3,rowSums(S[[8]]$g$z))==S[[8]]$parent-1))
  attr(S,"diag") <- D
  S
}
