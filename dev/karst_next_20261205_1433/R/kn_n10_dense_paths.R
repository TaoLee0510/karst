d10_path <- function(a,tr,key,k,ids,n,r,j,grid,target=TRUE) {
  # Preserve the exact subcell throughout every update.
  seed <- n2_seed("N10",a$id,key,k,ids[1],n,r,j)
  prior <- a$prior[ids]; mass <- sum(prior)
  L <- log(mass); lw <- rep(-log(n),n)
  ref <- d10_kernel(a,0)
  g <- d10_draw(a,ref,ids,n)
  root <- seq_len(n); S <- list(); t <- 0; reset <- 0
  q <- d9_target(a,tr,ids)
  cum <- t(apply(q,1,cumsum))
  cum[,ncol(cum)] <- 1
  acc <- numeric(5)
  for(u in grid[-1]) {
    lw <- lw+(u-t)*d7_ell(a,g); v <- d4_norm(lw); lw <- lw-v$log
    L <- L+v$log
    if(u<1 && d4_ess(v$w)<n/2) {
      ix <- d7_resample(v$w,3)
      root <- root[ix]; lw[] <- -log(n); reset <- reset+1
      g <- list(z=g$z[ix,,drop=FALSE],e=g$e[ix,,drop=FALSE],x=g$x[ix])
    }
    # Independent restricted prior jump. Its density cancels on both sides.
    y <- d10_draw(a,ref,ids,n)
    g <- d6_mh(g,y,u*(d7_ell(a,y)-d7_ell(a,g)))
    acc[1] <- acc[1]+attr(g,"accepted")
    if(length(ids)>1 && target) {
      old <- match(d7_codes(g$z),ids)
      jj <- 1+rowSums(cum[old,,drop=FALSE]<runif(n))
      y <- g; y$z <- a$bits[ids[jj],,drop=FALSE]
      # Innovations unchanged. Normal Jacobian cancels the branch SD ratio.
      y$e <- g$e*sqrt((a$sigma^2+.35^2*y$z)/(a$sigma^2+.35^2*g$z))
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
    h <- d10_kernel(a,u)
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
    if(target && length(ids)>1) {
      # Independent proposal of a complete supported label. Accept under the
      # marginal branch weights, then restore all residuals conditionally.
      prob <- tr$mass[ids]
      prob <- if(sum(prob)>0).75*prob/sum(prob)+.25/length(ids) else rep(1/length(ids),length(ids))
      new <- sample.int(length(ids),n,TRUE,prob)
      old <- match(z,ids)
      lr <- h$L[ids[new]]-h$L[z]+log(prob[old]/prob[new])
      use <- log(runif(n))<lr
      acc[5] <- acc[5]+sum(use & ids[new]!=z)
      z[use] <- ids[new[use]]
    }
    g <- d10_draw(a,h,ids,n,z)
    stopifnot(all(d7_codes(g$z)%in%ids))
    # N8 corrected physical defensive bank proposal at a fixed label.
    i <- sample.int(a$d,1); b <- a$bank[[i]]; x <- g$e[,i]; y <- d4_mixdraw(b,n)
    sig <- sqrt(a$sigma^2+.35^2*g$z[,i]); dest <- g; dest$e[,i] <- y
    lr <- dnorm(y,0,sig,log=TRUE)-dnorm(x,0,sig,log=TRUE)+d4_mixlog(b,x)-d4_mixlog(b,y)
    g <- d6_mh(g,dest,lr+u*(d7_ell(a,dest)-d7_ell(a,g)))
    acc[4] <- acc[4]+attr(g,"accepted")
    if(u %in% d6_times)S[[length(S)+1]] <- list(g=g,L=L,W=exp(lw),root=root)
    t <- u
  }
  cat("BPOP",key,k,ids[1],r,j,seed,n,reset,acc,"\n")
  S
}
d10_stream <- function(a,tr,phase,arm,n,r,A,B,C,m=2) {
  key <- paste("N10",phase,arm,n,sep="_")
  E <- d10_old(a)
  if(arm==8)tr$alloc[,1] <- 1
  l <- d10_layout(a,tr,n,A,B,m)
  if(arm==8)stopifnot(!A&&!B&&!C)
  paths <- lapply(seq_along(l$tab),function(i) {
    o <- l$tab[[i]]
    if(r==1)cat("GROUP",a$id,key,i,o$k,o$path,o$lambda,o$u*m,l$N[o$k]*m,
        o$rem,o$floor,o$p,"codes",o$ids-1,"\n")
    res <- lapply(seq_len(m),function(j) {
      grid <- if(arm==8)z8_grid(d6_schedule,1) else tr$grid[[o$k]]
      seedname <- paste0(key,"_",i)
      if(!C && length(o$ids)==sum(a$K==o$k-1)) {
        v <- E$d8_one(a,seedname,o$k,o$u,r,j,grid,swap=arm!=8,ais=arm==8)
        P <- v$levels
        cat("SPOP",a$id,seedname,r,j,v$seed,sum(v$diag[,"reset"]),"\n")
      } else P <- d10_path(a,tr,seedname,o$k,o$ids,o$u,r,j,grid,C)
      lapply(P,function(p) {
        p$L <- p$L+log(o$lambda)
        p
      })
    })
    L <- vapply(res,function(z)z[[8]]$L,0); p <- d7_pool(L)
    cat("POP",a$id,key,r,i,o$k,p$L,max(p$w),d4_ess(p$w),sd(p$w)*sqrt(m),"\n")
    res
  })
  S <- d9_merge(a,paths,lapply(l$tab,"[[","ids"))
  S[[8]]$pop <- rep(seq_len(m*length(paths)),rep(vapply(l$tab,"[[",0,"u"),each=m))
  S[[8]]$parent <- vapply(l$tab,"[[",0,"k")[S[[8]]$sub]
  stopifnot(length(S[[8]]$W)==n,length(unique(S[[8]]$pop))==length(paths)*m,
    all(pmin(3,rowSums(S[[8]]$g$z))==S[[8]]$parent-1),
    all(S[[8]]$root>=1 & S[[8]]$root<=n))
  S
}
d10_tail <- function(a,s,h,obs,ker) {
  v <- h$W%*%d9_parts(ker,obs)
  stopifnot(max(abs(colSums(v)-.025))<1e-7)
  byTail <- t(vapply(seq_len(ncol(v)),function(i) {
    w <- v[,i]
    c(particle=d4_ess(w),founder=d10_stats(w,s$root),population=d10_stats(w,s$pop),
      region=d10_stats(w,s$parent))
  },numeric(7)))
  region <- do.call(rbind,lapply(seq_len(a$H),function(k) {
    ix <- which(s$parent==k)
    do.call(rbind,lapply(seq_len(ncol(v)),function(i) {
      w <- v[ix,i]
      g <- function(id)if(sum(w)>0)d10_stats(w,id[ix]) else c(NA,NA)
      c(k,i,sum(w)/.025,d4_ess(w),g(s$root),g(s$pop))
    }))
  }))
  list(tail=byTail,byRegion=region,
       stats=c(te=min(byTail[,1]),tf=min(byTail[,2]),topFounder=max(byTail[,3]),
        topPopulation=max(byTail[,5]),topRegion=max(byTail[,7])))
}
d10_fit <- function(a) {
  # Fixed .01 remains solely the proposal-bank design anchor.
  d6_fit(a)
}
