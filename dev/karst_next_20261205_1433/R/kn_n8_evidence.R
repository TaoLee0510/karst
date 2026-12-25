# Regional power bridge. Each input trajectory belongs to one cell only.
# A and B have independent random histories. An input node is list(L=...,w=...).
# L is the complete log tilt. Input weights are normalized within this cell.
z8_grid <- function(t,refine=1L) {
  stopifnot(is.numeric(t),all(is.finite(t)),all(t>=0&t<=1),length(refine)==1L,
            is.finite(refine),refine>=0,refine==as.integer(refine))
  t <- sort(unique(c(0,as.numeric(t),1)))
  for(j in seq_len(refine)) {
    u <- sqrt(sqrt(t))
    mid <- ((u[-1]+u[-length(u)])/2)^4
    stopifnot(all(mid>t[-length(t)] & mid<t[-1]))
    t <- sort(c(t,mid))
  }
  t
}

z8_node <- function(v) {
  l <- v[["L"]]; w <- v[["w"]]
  stopifnot(is.numeric(l),is.numeric(w),length(w)>0L,length(w)==length(l),
            all(is.finite(l)),all(is.finite(w)),all(w>=0),abs(sum(w)-1)<=1e-8)
  i <- w>0
  w <- as.numeric(w[i])/sum(w)
  l <- as.numeric(l[i])
  list(L=l,w=w,lw=log(w),mean=sum(w*l),ess=1/sum(w*w))
}

z8_lse <- function(x) {
  h <- max(x)
  if(!is.finite(h))return(h)
  h+log(sum(exp(x-h)))
}

# Self-normalized influence proxy for a log mean and ESS of its contributions.
# Genealogical and cross-step covariances require independent stream replication.
z8_moment <- function(v,h) {
  x <- v$lw+h; m <- max(x)
  stopifnot(is.finite(m))
  a <- exp(x-m); b <- sum(a); p <- a/b
  list(log=m+log(b),ess=1/sum(p*p),v=sum((p-v$w)^2))
}

z8_logistic <- function(x)pmin(x,0)-log1p(exp(-abs(x)))

z8_edge <- function(a,b,delta,center=NULL) {
  x <- delta*a$L; y <- delta*b$L
  f <- z8_moment(a,x); r <- z8_moment(b,-y)
  means <- function(c0)c(z8_lse(a$lw+z8_logistic(x-c0)),
                         z8_lse(b$lw+z8_logistic(c0-y)))
  if(is.null(center)) {
    # Equal weight to each normalized ensemble, regardless of sample count.
    difference <- function(c0) {
      d <- means(c0)
      d[1]-d[2]
    }
    lo <- min(x,y); hi <- max(x,y)
    center <- if(lo==hi)lo else stats::uniroot(difference,c(lo,hi),tol=1e-12,
                                                maxiter=200L,check.conv=TRUE)$root
  }
  # Absorb the pilot scale on the side where its cancellation can lose digits.
  # The same additive constant for every term leaves ESS unchanged.
  if(center>=0) {
    u <- z8_moment(a,pmin(x,center)-log1p(exp(-abs(x-center))))
    v <- z8_moment(b,z8_logistic(center-y))
  } else {
    u <- z8_moment(a,z8_logistic(x-center))
    v <- z8_moment(b,-pmax(y,center)-log1p(exp(-abs(center-y))))
  }
  ratio <- u$log-v$log
  # At the true ratio the population sum is the harmonic overlap in [0,1].
  # Keep the empirical sum uncapped. A positive estimate cannot certify support.
  overlap <- z8_lse(means(ratio))
  c(forward=f$log,reverse= -r$log,bridge=ratio,overlap=exp(overlap),
    log_overlap=overlap,center=center,ess_a=u$ess,ess_b=v$ess,
    v_forward=f$v,v_reverse=r$v,v_bridge=u$v+v$v,ess_forward=f$ess,ess_reverse=r$ess)
}

z8_evidence <- function(t,A,B,log_mass,pilot=NULL,coarse=NULL) {
  m <- length(t); k <- seq_len(m-1L)
  stopifnot(m>=2L,is.numeric(t),all(is.finite(t)),t[1]==0,t[m]==1,all(diff(t)>0),
            length(A)==m,length(B)==m,length(log_mass)==1L,is.finite(log_mass),
            is.numeric(log_mass),log_mass<=1e-10)
  t <- as.numeric(t); log_mass <- as.numeric(log_mass)
  if(!is.null(pilot)) {
    stopifnot(is.numeric(pilot),length(pilot)==m-1L,all(is.finite(pilot)))
    pilot <- as.numeric(pilot)
  }
  if(is.null(coarse)) {
    ix <- unique(c(seq.int(1L,m,2L),m))
  } else if(is.numeric(coarse)&&length(coarse)>=2L&&coarse[1]==0) {
    ix <- match(coarse,t)
  } else {
    stopifnot(is.numeric(coarse),all(is.finite(coarse)),all(coarse==as.integer(coarse)))
    ix <- as.integer(coarse)
  }
  stopifnot(length(ix)>=2L,!anyNA(ix),ix[1]==1L,tail(ix,1L)==m,all(diff(ix)>0))
  a <- lapply(A,z8_node); b <- lapply(B,z8_node)
  dt <- diff(t)
  edges <- t(vapply(k,function(i)z8_edge(a[[i]],b[[i+1L]],dt[i],
                                   if(!is.null(pilot))pilot[i]),numeric(13)))
  steps <- data.frame(from=t[k],to=t[k+1L],edges,check.names=FALSE)
  # TI uses A only. Integrate in the original t measure even on a power grid.
  mu <- vapply(a,"[[",0,"mean")
  trap <- function(idx) {
    u <- mu[idx]
    diff(t[idx])*(u[-1]/2+u[-length(u)]/2)
  }
  steps$ti <- trap(seq_len(m))
  path <- function(v)log_mass+c(0,cumsum(v))
  forward <- path(steps$forward); reverse <- path(steps$reverse)
  bridge <- path(steps$bridge); ti <- path(steps$ti)
  ti_coarse <- rep(NA_real_,m); ti_coarse[ix] <- path(trap(ix))
  gap <- if(length(ix)<m)ti[m]-ti_coarse[m] else NA_real_
  steps$ti_gap <- NA_real_
  if(length(ix)<m)steps$ti_gap[ix[-1]-1L] <- diff(ti[ix]-ti_coarse[ix])
  steps$disagreement <- steps$forward-steps$bridge
  steps$valid <- is.finite(steps$bridge)&is.finite(steps$log_overlap)&steps$overlap>0
  valid <- all(steps$valid)&&all(is.finite(c(forward,reverse,bridge,ti,ti_coarse[ix])))
  summary <- c(forward=forward[m],reverse=reverse[m],bridge=bridge[m],
               ti=ti[m],ti_coarse=ti_coarse[m],gap=gap,overlap=min(steps$overlap),
               min_ess=min(steps$ess_a,steps$ess_b),v_forward=sum(steps$v_forward),
               v_reverse=sum(steps$v_reverse),v_bridge=sum(steps$v_bridge),valid=as.numeric(valid))
  nodes <- data.frame(t=t,mean=unname(mu),ess_a=unname(vapply(a,"[[",0,"ess")),
                      ess_b=unname(vapply(b,"[[",0,"ess")),
                      ti_weight=(c(0,dt)+c(dt,0))/2)
  list(t=t,forward=forward,reverse=reverse,bridge=bridge,ti=ti,ti_coarse=ti_coarse,
       steps=steps,nodes=nodes,coarse=ix,gap=gap,valid=valid,summary=summary)
}
