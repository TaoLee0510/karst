# Local artificial N3 dense multi-centre sampling. Independent reference code
# and the restart benchmark are separate from the proposal constructor.
n3_lsum <- function(x,y) pmax(x,y)+log1p(exp(-abs(x-y)))
n3_target <- function(model,x,n=48L) {
  # Scalar z integration in log space, no use of the analytic marginal.
  g <- n2_legendre(n)
  ans <- rep(-Inf,length(x))
  for(i in seq_along(g$u)) ans <- n3_lsum(ans,log(2.7*g$w[i])+model$logg(x,2*g$u[i]-1))
  ans
}

n3_locations <- function(model,bank,grid,anchor=0) {
  # The scalar toy coordinate is log scale relative to zero. Drop out-of-box
  # factors, then remove repeats at absolute tolerance 1e-9, preserving order.
  if(grid=="A") z <- anchor+log(c(1,.5,2,.25,4)) else {
    percentiles <- function(x) {
      g <- function(t)exp(model$logg(x,t))
      F <- function(v)integrate(g,-1,v,abs.tol=1e-12,rel.tol=1e-11)$value
      mass <- F(1)
      vapply(c(.05,.95,.25,.75,.5),function(p)
        uniroot(function(y)F(y)/mass-p,c(-1,1),tol=1e-11)$root,0)
    }
    centers <- n3_labels(bank)
    if(!length(centers)) return(numeric())
    z <- c(anchor,as.vector(t(vapply(centers,percentiles,numeric(5)))))
    if(grid=="C") {
      r <- 1:32; v <- rep(0,32); f <- 1
      while(any(r>0)) {
        f <- f/2; v <- v+f*(r%%2)
        r <- r%/%2
      }
      z <- c(z,-1,1,2*v-1)
    }
  }
  keep <- numeric()
  for(v in z)if(abs(v)<=1 && all(abs(v-keep)>1e-9))keep <- c(keep,v)
  head(keep,25)
}
n3_component <- function(fn,mode) {
  s <- 1/sqrt(mode$H[1,1])
  if(mode$lambda<.002) {
    widths <- c()
    for(side in c(-1,1)) for(rise in c(.5,2,4.5)) {
      f <- function(t)fn(mode$x+side*t)$J-mode$J-rise
      h <- .125
      while(f(h)<0 && h<2^24) h <- 2*h
      root <- uniroot(f,c(0,h),tol=1e-10)$root
      cat("WIDTH",mode$x,side,rise,h,root,f(root),"\n")
      stopifnot(abs(f(root))<1e-7)
      widths <- c(widths,root/sqrt(2*rise))
    }
    s <- median(widths)
  }
  c(m=unname(mode$x),s=unname(s),L=unname(mode$L))
}
n3_build <- function(model,rule,grid,nloc,nstart,whichS) {
  # A location search uses A/B only, challenges are never proposal inputs.
  singular <- function(z) {
    o <- model$objective(z)(0)
    abs(o$g)<=1e-12 && abs(o$H[1,1])<=1e-12
  }
  anchor <- 0
  if(singular(0)) {
    anchor <- -log(2)/2
    cat("SINGULAR_ANCHOR",model$id,"rejected",0,"replacement",anchor,"\n")
  }
  first <- n3_probe(model,anchor,rule,nstart)
  z <- if(whichS %in% c("0","1"))anchor else head(n3_locations(model,first,grid,anchor),nloc)
  if(!length(z))return(NULL)
  banks <- lapply(z,function(t) {
    if(singular(t))return(list(available=FALSE))
    if(t==anchor) first else n3_probe(model,t,rule,nstart)
  })
  n3_track(model,z,banks)
  if(!all(vapply(banks,function(b)b$available,TRUE)))return(NULL)
  components <- do.call(rbind,lapply(seq_along(z),function(i) {
    modes <- banks[[i]]$modes
    if(whichS %in% c("0","2")) modes <- modes[1]
    m <- t(vapply(modes,function(g)n3_component(model$objective(z[i]),g),numeric(3)))
    cbind(m,z=z[i])
  }))
  list(z=z,banks=banks,comp=components)
}
n3_density <- function(x,comp,p,validation,table=FALSE) {
  nu <- if(validation)5 else 7
  tail <- if(validation).25 else .10
  out <- rep(-Inf,length(x))
  if(table) parts <- matrix(0,length(x),length(p))
  for(i in seq_along(p)) {
    s <- comp[i,2]; u <- (x-comp[i,1])/s
    term <- log(p[i])-log(s)+n3_lsum(log1p(-tail)+dnorm(u,log=TRUE),
        log(tail)+dt(u,nu,log=TRUE))
    out <- n3_lsum(out,term)
    if(table) parts[,i] <- term
  }
  if(table)exp(parts-out) else out
}
n3_drawx <- function(comp,p,validation,u) {
  tail <- if(validation).25 else .10
  nu <- if(validation)5 else 7
  prob <- as.vector(rbind((1-tail)*p,tail*p))
  cuts <- c(0,cumsum(prob)); cuts[length(cuts)] <- 1
  j <- findInterval(u,cuts)
  t <- (u-cuts[j])/diff(cuts)[j]
  stopifnot(all(t>0 & t<1))
  heavy <- j%%2==0; k <- (j+1)%/%2
  r <- qnorm(t)
  r[heavy] <- qt(t[heavy],nu)
  comp[k,1]+comp[k,2]*r
}
n3_weights <- function(model,build,style,key) {
  comp <- build$comp
  eq <- rep(1/nrow(comp),nrow(comp))
  local <- n2_mass(exp(-comp[,3]+min(comp[,3])))
  base <- .8*local+.2*eq
  p <- switch(style,equal=eq,local=local,default=base,adapt={
    seed <- n3_seed(key,"pilot")
    x <- n3_drawx(comp,base,FALSE,runif(2048))
    lw <- n3_target(model,x)-n3_density(x,comp,base,FALSE)
    w <- exp(lw-n2_lse(lw))
    votes <- colSums(w*n3_density(x,comp,base,FALSE,TRUE))
    cat("PILOT",key,seed,1/sum(w*w),digest::digest(lw,algo="sha256"),"\n")
    .8*votes+.2*eq
  })
  stopifnot(all(p>0),abs(sum(p)-1)<1e-10)
  list(primary=n2_mass(p),validation=eq)
}

# Independent scoring only. Integrate the common same-scale allocation,
# retaining a separate pre-split branch at T13, and check the scale mixture.
n3_exact <- function(row,x) {
  a <- row$a
  L <- if(row$type==13)2*a else a
  uniform <- function(x,b,s) {
    h <- pnorm((b-abs(x))/s,log.p=TRUE)
    k <- pnorm((-b-abs(x))/s,log.p=TRUE)
    h+log(-expm1(k-h))-log(2*b)
  }
  v <- if(row$type==12) n3_lsum(log1p(-row$p)+dnorm(x,log=TRUE),
      log(row$p)+uniform(x-a,1,.6)) else uniform(x,L,1)
  log(2.7)+v
}
n3_partition <- function(row,model,n) {
  type <- row$type
  if(!type %in% c(12,13))return(function(x)list(r=matrix(1,length(x),1),
                                                     eq=matrix(1,length(x),1)))
  g <- n2_legendre(n)
  if(type==13) {
    lower <- 1/row$a-1
    z <- lower+(1-lower)*g$u^2
    w <- (1-lower)*g$u*g$w
  } else {z <- 2*g$u-1; w <- g$w}
  terms <- t(vapply(z,function(t) {
    roots <- n3_roots(row,t)
    info <- lapply(roots,model$objective(t))
    h <- vapply(info,function(v)v$H[1,1],0)
    stopifnot(all(h>0))
    lp <- -vapply(info,function(v)v$J,0)-log(h)/2
    c(roots,h,diff(lp))
  },numeric(5)))
  function(x) {
    v <- n3_exact(row,x)-log(2.7)
    left <- right <- equal <- 0*x
    for(i in seq_along(z)) {
      t <- terms[i,]
      logit <- .5*(log(t[4]/t[3])+t[3]*(x-t[1])^2-t[4]*(x-t[2])^2)
      r <- plogis(logit+t[5])
      mass <- w[i]*exp(model$logg(x,z[i])-v)
      left <- left+mass*(1-r); right <- right+mass*r
      equal <- equal+mass*plogis(logit)
    }
    if(type==13) {
      # The joined part has a uniform location from -1 to 1, width 2.
      h <- pnorm(1-abs(x),log.p=TRUE)
      k <- pnorm(-1-abs(x),log.p=TRUE)
      joined <- exp(h+log(-expm1(k-h))-log(4*row$a)-v)
      r <- cbind(joined,left,right)
      eq <- cbind(joined,left+right-equal,equal)
    } else {
      r <- cbind(left,right)
      eq <- cbind(left+right-equal,equal)
    }
    # Preserve remote tails by recomputing underresolved conditional integrals
    # with a denser quadrature, instead of dropping affected draws.
    retry <- abs(rowSums(r)-1)>1e-8
    if(any(retry)) {
      stopifnot(n<384)
      finer <- n3_partition(row,model,n*2)(x[retry])
      r[retry,] <- finer$r; eq[retry,] <- finer$eq
    }
    stopifnot(max(abs(rowSums(r)-1))<1e-7)
    list(r=r/rowSums(r),eq=eq/rowSums(eq))
  }
}
n3_reference <- function(row,model) {
  a <- row$a; p <- row$p
  L <- if(row$type==13) 2*a else a
  G <- function(x)x*pnorm(x)+dnorm(x)
  cdf <- function(x) if(row$type==12)
    (1-p)*pnorm(x)+p*.3*(G((x-a+1)/.6)-G((x-a-1)/.6)) else
    (G(x+L)-G(x-L))/(2*L)
  inverse <- function(f,u)uniroot(function(t)f(t)-u,c(-32,32),tol=1e-11)$root
  mu <- if(row$type==12)p*a else 0
  variance <- if(row$type==12)1-p+p*(a^2+1/3+.36)-mu^2 else 1+L^2/3
  obs <- matrix(c(mu,variance,1-cdf(0),inverse(cdf,.025),inverse(cdf,.975)),1)
  density <- function(x)exp(n3_exact(row,x))/2.7
  I <- function(f)integrate(function(x)density(x)*f(x),-32,32,
                            rel.tol=1e-11,abs.tol=1e-12,subdivisions=500)$value
  stopifnot(abs(I(function(x)1)-1)<1e-9,abs(I(identity)-mu)<1e-9,
            abs(I(function(x)(x-mu)^2)-variance)<1e-9)
  if(row$d>1) {
    y <- t(vapply(2:3,function(i) {
      f <- function(t) I(function(x)pnorm(t,model$y(x,i)))
      m <- I(function(x)model$y(x,i))
      v <- 1+I(function(x)(model$y(x,i)-m)^2)
      stopifnot(abs(m-.15/sqrt(row$d-1)*(variance-1))<1e-9)
      c(.15/sqrt(row$d-1)*(variance-1),v,1-f(0),inverse(f,.025),inverse(f,.975))
    },numeric(5)))
    obs <- rbind(obs,y[1+(2:row$d)%%2,,drop=FALSE])
  }
  if(row$type==12) {
    g <- n2_legendre(24)
    mass <- c(vapply(g$u,function(v)n3_partition_mass(row,model,2*v-1)$p[2],0)%*%g$w)
    prob <- c(1-mass,mass)
  } else if(row$type==13) {
    joined <- 1/(2*a)
    prob <- c(joined,rep((1-joined)/2,2))
  } else prob <- 1
  x <- seq(-16,16,length.out=91)
  stopifnot(max(abs(n3_target(model,x,128)-n3_exact(row,x)))<1e-7)
  part <- n3_partition(row,model,48)
  coarse <- part(x); fine <- n3_partition(row,model,96)(x)
  gap <- max(abs(c(coarse$r-fine$r,coarse$eq-fine$eq)))
  cat("REFERENCE",row$id,log(2.7),prob,"partitionGap",gap,"obs",obs,"\n")
  if(gap>1e-7) {
    part <- n3_partition(row,model,96)
    finest <- n3_partition(row,model,192)(x)
    gap <- max(abs(c(finest$r-fine$r,finest$eq-fine$eq)))
    cat("REFINEPART",row$id,gap,"\n")
    stopifnot(gap<1e-7)
  }
  list(logF=log(2.7),p=prob,obs=obs,part=part)
}

n3_hal <- function(index,base,shift) {
  x <- index; v <- 0; f <- 1
  while(any(x>0)) {f <- f/base; v <- v+f*(x%%base); x <- x%/%base}
  (v+shift)%%1
}
n3_batch <- function(row,model,ref,comp,p,validation,index,seed,full) {
  set.seed(seed)
  shifts <- runif(row$d)
  primes <- c(2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53)
  x <- n3_drawx(comp,p,validation,n3_hal(index,2,shifts[1]))
  q <- n3_density(x,comp,p,validation)
  logT <- n3_exact(row,x)
  allocation <- ref$part(x)
  y <- matrix(x,ncol=1)
  if(full) {
    density <- 0
    for(i in 2:row$d) {
      m <- model$y(x,i)
      yy <- m+qnorm(n3_hal(index,primes[i],shifts[i]))
      y <- cbind(y,yy)
      density <- density+dnorm(yy,m,1,log=TRUE)
    }
    logjoint <- logT+density
    jointq <- q+density
    lw <- logjoint-jointq
    stopifnot(max(abs(lw-(logT-q))/pmax(1,abs(logT-q)))<1e-7)
    q <- jointq
  } else lw <- logT-q
  stopifnot(all(is.finite(c(lw,y,q))))
  cbind(lw,q,y,allocation$r,allocation$eq)
}
n3_stats <- function(draws,model,ref,full) {
  K <- length(ref$p)
  lw <- draws[,1]
  mass <- n2_lse(lw)
  w <- exp(lw-mass)
  vec <- if(full)seq_len(model$d) else 1
  offset <- 2+length(vec)
  r <- draws[,offset+seq_len(K),drop=FALSE]
  v <- w*r; p <- colSums(v)
  ess <- 1/sum(w*w)
  ce <- apply(v,2,function(u)if(sum(u)>0)1/sum((u/sum(u))^2) else 0)
  empirical <- function(x) {
    mu <- sum(w*x)
    ord <- order(x); F <- cumsum(w[ord])
    c(mu,sum(w*(x-mu)^2),sum(w[x>0]),x[ord[which(F>=.025)[1]]],x[ord[which(F>=.975)[1]]])
  }
  obs <- t(vapply(vec,function(i)empirical(draws[,i+2]),numeric(5)))
  if(model$d>1 && !full) {
    y <- t(vapply(2:3,function(i) {
      m <- model$y(draws[,3],i); avg <- sum(w*m)
      inv <- function(p)uniroot(function(t)sum(w*pnorm(t,m))-p,c(min(m)-10,max(m)+10),
                                  tol=1e-10)$root
      c(avg,1+sum(w*(m-avg)^2),sum(w*pnorm(m)),inv(.025),inv(.975))
    },numeric(5)))
    obs <- rbind(obs,y[1+(2:model$d)%%2,,drop=FALSE])
  }
  active <- p>=.01 | ref$p>=.01
  list(logF=mass-log(length(w)),p=p,obs=obs,ess=ess,ce=ce,maxw=max(w),
       eq=colSums(w*draws[,offset+K+seq_len(K),drop=FALSE]),
       ok=ess>=max(100,.05*length(w)) && max(w)<=.01 && all(ce[active]>=50))
}
n3_delta <- function(a,b) {
  v <- abs(a$obs-b$obs)
  x <- a$obs[,1]; y <- b$obs[,1]
  rho <- if(length(unique(x))>1 && length(unique(y))>1)
    cor(x,y,method="spearman") else NA_real_
  c(logF=abs(a$logF-b$logF),mass=max(abs(a$p-b$p)),
    mean=max(v[,1]),positive=max(v[,3]),endpoint=max(v[,4:5]),
    sign=sum(x*y<0 & v[,1]>.01),rank=as.integer(is.finite(rho) && rho<.99))
}
n3_score <- function(row,model,ref,build,p,key,full,covered,fixed) {
  key <- paste(key,if(full)"joint" else "reduced",sep="_")
  seeds <- vapply(1:8,function(r)n3_seed(key,r),0)
  cat("STREAMKEY",key,seeds,"\n")
  stopifnot(!anyDuplicated(seeds))
  draws <- vector("list",8); prev <- NULL; previous <- 0L; streak <- 0L
  limits <- c(logF=.005,mass=.01,mean=.01,positive=.01,endpoint=.01,sign=0,rank=0)
  times <- c(); begin <- n3_cpu()
  for(n in c(256,1024,4096,16384)) {
    for(i in 1:8) {
      chunk <- n3_batch(row,model,ref,build$comp,p[[1+(i>4)]],i>4,
          (previous+1):n,seeds[i],full)
      draws[[i]] <- rbind(draws[[i]],chunk)
    }
    previous <- n
    stats <- lapply(draws,n3_stats,model=model,ref=ref,full=full)
    pool <- lapply(list(1:4,5:8),function(ix)
      n3_stats(do.call(rbind,draws[ix]),model,ref,full))
    spread <- function(ix) apply(combn(ix,2,function(t)n3_delta(stats[[t[1]]],stats[[t[2]]])),1,max)
    gap <- function(v)pmax(n3_delta(pool[[1]],v[[1]]),n3_delta(pool[[2]],v[[2]]))
    metrics <- cbind(change=if(is.null(prev))limits+Inf else gap(prev),primary=spread(1:4),
          validation=spread(5:8),cross=n3_delta(pool[[1]],pool[[2]]),reference=gap(list(ref,ref)))
    good <- vapply(stats,function(r)r$ok,TRUE)
    worst <- apply(metrics,1,max)
    stable <- all(good) && all(worst<=limits)
    streak <- if(stable)streak+1 else 0
    prev <- pool
    for(i in 1:8) {
      r <- stats[[i]]
      cat("STREAM",key,n,i,good[i],r$ess,r$maxw,r$ce,r$logF,r$p,r$obs,"\n")
    }
    for(i in 1:2)cat("POOL",key,n,i,pool[[i]]$logF,pool[[i]]$p,pool[[i]]$obs,
                        "equal",pool[[i]]$eq,"\n")
    cat("GATE",key,n,sum(good),streak,covered,"worst",worst,"arrays",c(metrics),"\n")
    times[as.character(n)] <- fixed+n3_cpu()-begin
    if(n==4096 && (!stable || !covered)) break
  }
  cat("WEIGHTHASH",key,digest::digest(draws,algo="sha256"),"\n")
  cat("RESULT",key,n,sum(good),streak,covered,covered && streak>=2,
      "timing",fixed,times,"\n")
  list(key=key,passed=covered && streak>=2,n=n,eligible=sum(good),covered=covered,
       stable=stable,times=times,err=worst,truth=metrics[,5])
}

n3_one <- function(row,model,ref,label,rule,grid,nloc,whichS,style="default",starts=80) {
  key <- paste(row$id,label,rule,grid,nloc,whichS,style,sep="_")
  t <- n3_cpu()
  build <- n3_build(model,rule,grid,nloc,starts,whichS)
  if(is.null(build)) {
    cat("UNAVAILABLE",key,"singular or unqualified",n3_cpu()-t,"\n")
    return(list())
  }
  p <- n3_weights(model,build,style,key)
  cat("FREEZE",key,starts,digest::digest(list(build$comp,p),algo="sha256"),
      "z",build$z,"components",c(build$comp),"weights",unlist(p),"\n")
  construct <- n3_cpu()-t
  good <- TRUE
  for(i in seq_along(build$z)) {
    z <- build$z[i]
    b <- build$banks[[i]]
    ch <- n3_probe(model,z,rule,starts,"C")
    ab <- n3_coverage(row,z,b)
    cc <- n3_coverage(row,z,ch)
    miss <- !ab$mask
    added <- miss & cc$mask
    mass <- if(any(miss))n3_partition_mass(row,model,z) else NULL
    motion <- if(any(added))n3_movement(mass,ab$mask,cc$mask) else rep(0,4)
    cat("COVER",key,z,ab$found,cc$found,"lost",sum(mass$p[miss]),
        "Cextra",sum(mass$p[added]),"movement",motion,"\n")
    good <- good && ab$found && !any(added)
  }
  # Singularities do not supply Gaussian centres. A coverage miss is still
  # measured through 4096 for a matched-draw diagnostic.
  fixed <- n3_cpu()-t
  cat("SETUP",key,"construct",construct,"withC",fixed,"\n")
  lapply(if(row$d>1)c(FALSE,TRUE) else FALSE,function(full)
    n3_score(row,model,ref,build,p,key,full,good,fixed))
}

n3_driver <- function(stage,held=FALSE) {
  cases <- n3_cases(held)
  if(stage=="screen")cases <- cases[c(2,5,8,11),]
  results <- list()
  for(i in seq_len(nrow(cases))) {
    kn_run2_assert_guard()
    row <- cases[i,]
    model <- n3_model(row)
    ref <- n3_reference(row,model)
    n3_moments(row,model,ref)
    output <- list()
    if(stage=="screen") {
      # Location ladder on the moving intermediate case. Target the remaining
      # three cases with the same short B ladder and S4 weight variants.
      if(row$type==11) for(grid in c("A","B","C")) {
        b <- n3_probe(model,0,"D",40)
        available <- length(n3_locations(model,b,grid))
        doses <- unique(pmin(available,c(1,3,7,13,25)))
        cat("LADDER",row$id,grid,available,doses,"\n")
        for(nloc in doses)
          output <- c(output,n3_one(row,model,ref,"S3","D",grid,nloc,"3",starts=40))
      }
      for(style in c("equal","local","adapt"))
        output <- c(output,n3_one(row,model,ref,"S4","D","B",7,"4",style,40))
    } else {
      for(bits in c("00","10","01","11")) {
        multi <- substr(bits,1,1)=="1"; expand <- substr(bits,2,2)=="1"
        scheme <- as.character(as.integer(multi)*2L+as.integer(expand))
        output <- c(output,n3_one(row,model,ref,bits,if(expand)"D" else "0","B",
                         if(multi)7 else 1,scheme))
      }
      for(kind in if(row$d>1)c("joint","reduced") else "reduced") {
        data <- Filter(function(a)endsWith(a$key,kind),output)
        if(!length(data))next
        budget <- data[[1]]$times["4096"]
        for(r in data) {
          affordable <- names(r$times)[r$times<=budget]
          cat("MATCHCPU",r$key,budget,"dose",if(length(affordable))tail(affordable,1) else "none","\n")
        }
      }
    }
    results <- c(results,output)
  }
  for(r in results)cat("FINAL",r$key,r$n,r$eligible,r$stable,r$covered,r$passed,
      "max",r$err,"truth",r$truth,"cpu",r$times,"\n")
  cat("N3 DENSE",stage,"held",held,"scored",length(results),
      "passed",sum(vapply(results,function(r)r$passed,TRUE)),"\n")
  kn_run2_assert_guard()
}


# Independent common-z decomposition. This verification table never enters q.
n3_moments <- function(row,model,ref) {
  compute <- function(n) {
    g <- n2_legendre(n)
    panels <- if(row$type==13)c(-1,1/row$a-1,1) else c(-1,1)
    z <- as.vector(outer(g$u,diff(panels))+rep(head(panels,-1),each=n))
    wz <- as.vector(outer(g$w,diff(panels)/2))
    if(row$type==13) {
      # Resolve the square-root branch opening in the second panel.
      z[n+seq_len(n)] <- panels[2]+diff(panels)[2]*g$u^2
      wz[n+seq_len(n)] <- diff(panels)[2]*g$u*g$w
    }
    x <- as.vector(outer(2*g$u,seq(-32,30,2),"+"))
    wx <- rep(2*g$w,32)
    raw <- lapply(seq_along(z),function(j) {
      t <- z[j]
      w <- wx*exp(model$logg(x,t))
      roots <- n3_roots(row,t)
      r <- eq <- matrix(1,length(x),1)
      fields <- 1
      if(length(roots)==2) {
        info <- lapply(roots,model$objective(t))
        h <- vapply(info,function(k)k$H[1,1],0)
        stopifnot(all(h>0))
        # Independent replay check at the common partition, separate
        # from optimization and proposal preparation.
        for(k in seq_along(roots)) {
          a <- n2_start(model$objective(t),roots[k])
          stopifnot(!is.null(a),abs(a$x-roots[k])<.001)
        }
        lp <- -vapply(info,function(k)k$J,0)-log(h)/2
        v <- sapply(1:2,function(k)dnorm(x,roots[k],1/sqrt(h[k]),log=TRUE))
        soft <- function(t)exp(t-n2_rows(t))
        r <- soft(sweep(v,2,lp,"+"))
        eq <- soft(v)
        fields <- if(row$type==13)2:3 else 1:2
      }
      p <- colSums(w*r)
      mu <- colSums(w*x*r)/p
      vv <- colSums(sweep(matrix(x,length(x),ncol(r)),2,mu)^2*r*w)/p
      stopifnot(abs(sum(p)-1)<1e-8)
      cbind(w=wz[j]*p,m=mu,v=vv,z=j,id=fields,eq=wz[j]*colSums(w*eq))
    })
    tab <- do.call(rbind,raw)
    dec <- n2_var(tab[,1],tab[,2],tab[,3],rep(1,nrow(tab)),tab[,4])
    p <- tapply(tab[,1],tab[,5],sum)
    eq <- tapply(tab[,6],tab[,5],sum)
    c(dec,p,eq)
  }
  low <- compute(48); high <- compute(96)
  k <- length(ref$p)
  gap <- max(abs(low-high))
  truth <- max(abs(c(high[1:2]-ref$obs[1,1:2],high[7+seq_len(k)]-ref$p)))
  cat("MOMENTS",row$id,"gap",gap,"truth",truth,"meanVarSD within mode scale history p equal",
      high,"\n")
  stopifnot(gap<=1e-7,truth<=1e-7)
}
