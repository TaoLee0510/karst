# Independent-temperature estimators for one positive-mass cell.
# Each matrix has draws in time down rows and independent chains across columns.
# A and B and all temperatures must use disjoint random histories.
z9_lmean <- function(x) {
  m <- max(x)
  if (!is.finite(m)) return(m)
  m + log(mean(exp(x-m)))
}

# Estimate the variance of a scalar sample average, not the variance of a draw.
# The between-chain and batch terms are safeguards, not bias corrections.
z9_meanvar <- function(x,iid=FALSE) {
  N <- length(x)
  if (N<2L) return(NA_real_)
  n <- nrow(x)
  m <- ncol(x)
  y <- x-mean(x)
  v <- sum(y*y)/((N-1)*N)
  if (iid || n==1L) return(v)
  if (m>1L) v <- max(v, sum(colMeans(y)^2)/(m*(m-1)))
  if (n>=4L) {
    b <- floor(sqrt(n))
    k <- n%/%b
    # Equal, complete, nonoverlapping batches. A possible suffix is omitted
    # from this variance proxy only. All draws enter the actual estimate.
    a <- colMeans(matrix(y[seq_len(k*b),,drop=FALSE],b))
    v <- max(v,b*sum((a-mean(a))^2)/((length(a)-1)*N))
  }
  v
}

z9_diag <- function(x,iid=FALSE) {
  stopifnot(is.matrix(x),is.numeric(x),min(dim(x))>0,all(is.finite(x)))
  n <- nrow(x)
  m <- ncol(x)
  N <- length(x)
  mu <- mean(x)
  y <- x-mu
  v <- if (N>=2L) sum(y*y)/(N-1) else NA_real_
  vm <- z9_meanvar(x,iid)
  ess <- if (iid) N else if (is.finite(vm) && vm>0) min(N,v/vm) else NA_real_
  rho <- between <- rhat <- NA_real_
  if (m>=2L) between <- sum(colMeans(y)^2)/(m-1)
  if (n>=2L) {
    u <- sweep(y,2L,colMeans(y),"-")
    den <- sum(u*u)
    if (den>0) rho <- sum(u[-n,,drop=FALSE]*u[-1L,,drop=FALSE])/den
    h <- n%/%2L
    z <- if (h>=2L) cbind(y[seq_len(h),,drop=FALSE],
                             y[n-h+seq_len(h),,drop=FALSE]) else y
    if (ncol(z)>=2L) {
      a <- colMeans(z)
      w <- sum(sweep(z,2L,a,"-")^2)/((nrow(z)-1)*ncol(z))
      b <- sum((a-mean(a))^2)/(length(a)-1)
      if (w>0) rhat <- sqrt(1-1/nrow(z)+b/w)
      else if (b>0) rhat <- Inf
    }
  }
  c(mean=mu,variance=v,ess=ess,rho1=rho,between=between,rhat=rhat,
    mcse=sqrt(vm),draws=n,chains=m)
}

z9_stone <- function(x,iid) {
  a <- exp(x-max(x))
  rel <- a/mean(a)
  c(log=as.numeric(max(x)+log(mean(a))),mcse=sqrt(z9_meanvar(rel,iid)),
    ess=sum(a)^2/sum(a*a))
}

z9_logsig <- function(x) pmin(x,0)-log1p(exp(-abs(x)))
z9_edge <- function(x,y,dt,iid) {
  # x comes from batch A at the lower power and y from B at the higher one.
  a <- x*dt
  b <- y*dt
  f <- z9_stone(a,iid)
  r <- z9_stone(-b,iid)
  # Equal weight per normalized distribution even for unequal sample sizes.
  # Near saturation solve the equivalent equation on the complementary side.
  fn <- function(u) {
    l <- z9_lmean(z9_logsig(a-u))
    h <- z9_lmean(z9_logsig(u-b))
    if (min(l,h)> -log(2))
      return(z9_lmean(z9_logsig(b-u))-z9_lmean(z9_logsig(u-a)))
    l-h
  }
  lo <- min(a,b)
  hi <- max(a,b)
  c0 <- if (lo==hi) lo else stats::uniroot(fn,c(lo,hi),tol=1e-12,
                 maxiter=1000L,check.conv=TRUE)$root
  p <- plogis(a-c0)
  q <- plogis(c0-b)
  pc <- plogis(c0-a)
  qc <- plogis(b-c0)
  da <- mean(p*pc)
  db <- mean(q*qc)
  den <- da+db
  overlap <- mean(p)+mean(q)
  logover <- z9_lmean(c(z9_lmean(z9_logsig(a-c0)),
                         z9_lmean(z9_logsig(c0-b))))+log(2)
  # Implicit derivative of mean(p)-mean(q) with respect to c is -(da+db).
  # Scale first so that squaring a tiny probability does not underflow.
  sm <- so <- NA_real_
  if (den>0 && overlap>0) {
    va <- z9_meanvar((if (mean(p)>.5) pc else p)/den,iid)
    vb <- z9_meanvar((if (mean(q)>.5) qc else q)/den,iid)
    sm <- sqrt(va+vb)
    so <- 2*sqrt((db/den)^2*va+(da/den)^2*vb)*den
  }
  c(forward=unname(f["log"]),reverse= -unname(r["log"]),bridge=c0,
    overlap=overlap,log_overlap=logover,mcse=unname(f["mcse"]),
    reverse_mcse=unname(r["mcse"]),bridge_mcse=sm,overlap_mcse=so,
    ess_forward=unname(f["ess"]),ess_reverse=unname(r["ess"]),slope=den)
}

z9_checkgrid <- function(t) {
  stopifnot(is.numeric(t),is.null(dim(t)),length(t)>=2L,all(is.finite(t)),
            t[1]==0,tail(t,1)==1,all(diff(t)>0))
}

# Pilot-only refinement. Preserve every supplied checkpoint. Partition the
# largest estimated thermodynamic lengths using linearly interpolated SD.
z9_refine <- function(t,variance,extra) {
  z9_checkgrid(t)
  stopifnot(is.numeric(variance),length(t)==length(variance),is.null(dim(variance)),
            all(is.finite(variance)),all(variance>=0),length(extra)==1L,
            is.finite(extra),extra==as.integer(extra),extra>=0)
  if (!extra) return(t)
  s <- sqrt(variance)
  if (max(s)>0) s <- s/max(s) else s[] <- 1
  d <- diff(t)
  len <- d*(s[-1L]+s[-length(s)])/2
  n <- rep(1L,length(d))
  for (k in seq_len(extra)) {
    j <- which.max(len/n)
    n[j] <- n[j]+1L
  }
  add <- lapply(which(n>1L),function(j) {
    f <- seq_len(n[j]-1L)/n[j]
    a <- s[j]
    b <- s[j+1L]
    x <- f*(a+b)/(a+sqrt((1-f)*a^2+f*b^2))
    t[j]+d[j]*x
  })
  out <- sort(c(t,unlist(add)))
  z9_checkgrid(out)
  out
}

z9_est <- function(t,A,B,log_mass=0,iid=FALSE) {
  z9_checkgrid(t)
  m <- length(t)
  stopifnot(is.list(A),is.list(B),length(A)==m,length(B)==m,
            is.numeric(log_mass),is.finite(log_mass),length(log_mass)==1L,
            log_mass<=1e-10,is.logical(iid),length(iid)==1L,!is.na(iid))
  t <- as.numeric(t)
  v <- function(d) {
    x <- t(vapply(d,z9_diag,numeric(9),iid=iid,USE.NAMES=FALSE))
    colnames(x) <- c("mean","variance","ess","rho1","between","rhat","mcse","draws","chains")
    x
  }
  a <- v(A)
  b <- v(B)
  colnames(b) <- paste0(colnames(b),"_B")
  dt <- diff(t)
  j <- seq_len(m-1L)
  e <- t(vapply(j,function(i)z9_edge(A[[i]],B[[i+1L]],dt[i],iid),numeric(12),USE.NAMES=FALSE))
  colnames(e) <- c("forward","reverse","bridge","overlap","log_overlap","mcse",
                   "reverse_mcse","bridge_mcse","overlap_mcse","ess_forward","ess_reverse","slope")
  edges <- data.frame(from=t[j],to=t[j+1L],e)
  weight <- (c(0,dt)+c(dt,0))/2
  nodes <- data.frame(t=t,a,b,weight=weight)
  nodes$contribution <- weight*nodes$mean
  nodes$logZ <- log_mass+c(0,cumsum(edges$forward))
  nodes$bridge <- log_mass+c(0,cumsum(edges$bridge))
  nodes$reverse <- log_mass+c(0,cumsum(edges$reverse))
  # Trapezoids in the original power measure. Coarse uses the same draws.
  mu <- nodes$mean
  edges$TI <- dt*(mu[j]+mu[j+1L])/2
  edges$TI_mcse <- dt*sqrt(nodes$mcse[j]^2+nodes$mcse[j+1L]^2)/2
  edges$forward_TI <- edges$forward-edges$TI
  nodes$TI <- log_mass+c(0,cumsum(edges$TI))
  ix <- unique(c(seq.int(1L,m,2L),m))
  dc <- diff(t[ix])
  wc <- numeric(m)
  wc[ix] <- (c(0,dc)+c(dc,0))/2
  nodes$coarse_weight <- wc
  nodes$gap_contribution <- (weight-wc)*mu
  coarse <- if (length(ix)<m) log_mass+sum(wc*mu) else NA_real_
  gap <- if (length(ix)<m) sum(nodes$gap_contribution) else NA_real_
  norm <- function(x) sqrt(sum(x*x))
  # Shared interior nodes contribute once with the sum of their two weights.
  ti_se <- norm(weight*nodes$mcse)
  gap_se <- if (length(ix)<m) norm((weight-wc)*nodes$mcse) else NA_real_
  ranks <- c(nodes$rhat,nodes$rhat_B)
  ne <- c(nodes$ess,nodes$ess_B)
  valid <- all(is.finite(c(nodes$logZ,nodes$bridge,nodes$reverse,nodes$TI,
                           edges$log_overlap,nodes$mean,nodes$mean_B))) &&
    all(edges$overlap>0 & edges$slope>0)
  mixed <- if (iid) NA else all(is.finite(ranks)) && max(ranks)<=1.01 &&
    all(nodes$chains>=2 & nodes$chains_B>=2 & nodes$draws>=4 & nodes$draws_B>=4)
  list(logZ=nodes$logZ[m],bridge=nodes$bridge[m],reverse=nodes$reverse[m],
       TI=nodes$TI[m],TI_coarse=coarse,gap=gap,overlap=min(edges$overlap),
       mcse=norm(edges$mcse),bridge_mcse=norm(edges$bridge_mcse),
       reverse_mcse=norm(edges$reverse_mcse),TI_mcse=ti_se,gap_mcse=gap_se,
       min_ess=min(ne),max_rhat=max(ranks),valid=valid,mixed=mixed,
       nodes=nodes,edges=edges)
}
