# N4 dense artificial SMC, AIS and independent importance comparisons.
d4_norm <- function(logw) {
  s <- n2_lse(logw)
  list(log=s,w=exp(logw-s))
}
d4_ess <- function(w) if(sum(w)==0)0 else sum(w)^2/sum(w^2)
d4_next <- function(w,ell,t) {
  e <- ell-max(ell)
  ratio <- function(step) {
    r <- exp(step*e)
    sum(w*r)^2/sum(w*r*r)
  }
  remaining <- 1-t
  if(ratio(remaining)>=.8)return(1)
  low <- 0; high <- remaining
  for(i in 1:45) {
    h <- (low+high)/2
    if(ratio(h)>=.8)low <- h else high <- h
    if(low>0 && high-low<1e-9*low)break
  }
  stopifnot(low>0,t+low>t)
  t+low
}
d4_systematic <- function(w) {
  cdf <- cumsum(w)
  cdf <- cdf/cdf[length(w)]
  stopifnot(all(diff(cdf)>=0),cdf[length(w)]==1)
  1L+findInterval((0:(length(w)-1)+runif(1))/length(w),cdf)
}
d4_sample <- function(a,b,arm,n,r,moves=2,partial=FALSE,phase="main") {
  begin <- d4_clock()
  seed <- d4_seed(a$id,phase,arm,n,r,moves,partial)
  alpha <- if(partial).5 else as.numeric(arm %in% c(1,3,4,5))
  time <- c(target=0,step=0,resample=0,move=0)
  calls <- 0L
  evalell <- function(U) {
    t0 <- d4_clock()
    x <- d4_ell(U,a,b,alpha)
    time[1] <<- time[1]+d4_clock()-t0
    calls <<- calls+1L
    stopifnot(length(x)==n,all(is.finite(x)))
    x
  }
  U <- if(arm==0)d4_switch(a,b,n=n,base=TRUE) else d4_init(a,n)
  ell <- evalell(U)
  roots <- seq_len(n)
  logw <- rep(-log(n),n); w <- rep(1/n,n)
  t <- 0; evidence <- 0; history <- list()
  attempts <- accepts <- integer(3)
  resampled <- 0; genealogy <- list()
  while(t<1) {
    i <- length(history)+1
    stopifnot(i<=512)
    t0 <- d4_clock()
    nextt <- if(arm<2)1 else if(arm==5)(i/12)^2 else d4_next(w,ell,t)
    inc <- (nextt-t)*ell
    if(arm==0)inc <- inc-d4_switch(a,b,u=U,base=TRUE)
    normalized <- d4_norm(logw+inc)
    cess <- n*exp(2*normalized$log-n2_lse(logw+2*inc))
    logw <- logw+inc-normalized$log
    w <- normalized$w
    evidence <- evidence+normalized$log
    ess <- d4_ess(w)
    t <- nextt
    if(arm %in% 2:4)stopifnot(cess>=n*(.8-1e-7))
    doResample <- arm %in% 2:4 && t<1 && ess<n/2
    history[[i]] <- c(t=t,loginc=normalized$log,cess=cess,ess=ess,mw=max(w),
                      reset=as.integer(doResample))
    time[2] <- time[2]+d4_clock()-t0
    if(doResample) {
      t0 <- d4_clock()
      picks <- d4_systematic(w)
      resampled <- resampled+1
      genealogy[[resampled]] <- picks
      roots <- roots[picks]
      U <- U[picks,,drop=FALSE]
      ell <- ell[picks]
      logw[] <- -log(n); w[] <- 1/n
      time[3] <- time[3]+d4_clock()-t0
    }
    nm <- if(doResample)moves else if(arm==5)1 else 0
    if(nm>0)for(j in seq_len(nm)) {
      t0 <- d4_clock()
      target0 <- time[1]
      iter <- if(arm==5)i else j
      kind <- if(arm<4)1 else if(iter%%2==1)2 else 3
      correction <- 0
      if(kind==3) {
        Y <- d4_switch(a,b,n=n)
        correction <- d4_switch(a,b,u=U)-d4_switch(a,b,u=Y)
      } else {
        Y <- U
        # The independent, whitened reference coordinates justify a
        # conditional block update even when the original chart is correlated.
        idx <- if(kind==1)seq_len(a$d) else
            sample.int(a$d,max(1L,ceiling(a$d/3)))
        rho <- .7
        Y[,idx] <- sqrt(1-rho^2)*U[,idx,drop=FALSE]+rho*rnorm(n*length(idx))
        if(d4_scale(a) && (kind==1 || runif(1)<.5))Y[,a$d+1] <- runif(n)
      }
      value <- evalell(Y)
      accepted <- log(runif(n))<t*(value-ell)+correction
      attempts[kind] <- attempts[kind]+n
      accepts[kind] <- accepts[kind]+sum(accepted)
      U[accepted,] <- Y[accepted,,drop=FALSE]
      ell[accepted] <- value[accepted]
      time[4] <- time[4]+d4_clock()-t0-(time[1]-target0)
    }
  }
  H <- do.call(rbind,history)
  founders <- rowsum(w,roots,reorder=FALSE)
  stopifnot(abs(sum(w)-1)<1e-8,abs(evidence-sum(H[,2]))<1e-7)
  cpu <- d4_clock()-begin
  cat("RUN",a$id,phase,arm,n,r,moves,alpha,seed,evidence,ess,max(w),
      "ancestors",length(founders),d4_ess(founders),"resamples",resampled,
      "accept",accepts/pmax(attempts,1),"attempts",attempts,
      "cpu",cpu,"targetStepResampleMove",time,"evalBatches",calls,
      "hash",digest::digest(list(U,logw,genealogy),algo="sha256"),"\n")
  cat("PATH",a$id,arm,n,r,"temperature_increment_cess_ess_maxw_reset",c(t(H)),"\n")
  list(obs=d4_features(U,a,b,alpha),w=w,logF=evidence,roots=roots,
       anc=d4_ess(founders),minESS=min(H[,4]),maxw=max(H[,5]),cpu=cpu,
       steps=nrow(H),resampled=resampled)
}

d4_masses <- function(a,x,ref) {
  if(d4_scale(a))return(outer(findInterval(x[,3],d4_breaks),1:4,"==")*1)
  if(a$type==17) {
    r <- d4_broad(x[,seq_len(a$d),drop=FALSE])
    v <- matrix(1,nrow(x),nrow(ref$alloc))
    for(j in seq_len(a$d)) {
      ix <- which(ref$alloc[,j]==1)
      if(length(ix))v[,ix] <- v[,ix,drop=FALSE]*r[,j]
      i0 <- which(ref$alloc[,j]==0)
      if(length(i0))v[,i0] <- v[,i0,drop=FALSE]*(1-r[,j])
    }
    tail <- 1-rowSums(v)
    stopifnot(min(tail)>=-1e-12)
    return(cbind(r,r[,1]*r[,2],v,pmax(0,tail)))
  }
  if(!is.null(a$assignment))return(a$assignment(x[,1]))
  matrix(1,nrow(x),1)
}
d4_summary <- function(a,out,ref,show=FALSE) {
  x <- out$obs; w <- out$w
  R <- d4_masses(a,x,ref)
  p <- colSums(w*R)
  ess <- d4_ess(w)
  ce <- apply(w*R,2,d4_ess)
  active <- p>=.01 | ref$p>=.01
  valid <- ess>=max(100,.05*length(w)) && max(w)<=.01 && all(ce[active]>=50) &&
             out$anc>=max(100,.05*length(w))
  summarize <- function(x,w) {
    i <- order(x,method="radix")
    F <- cumsum(w[i])
    mu <- sum(w*x)
    c(mu,sum(w*(x-mu)^2),sum(w[x>0]),x[i[which(F>=.025)[1]]],x[i[which(F>=.975)[1]]])
  }
  obs <- t(apply(x,2,summarize,w=w))
  if(show && (a$type==17 || d4_scale(a))) {
    labels <- if(a$type==17)(a$d+2):length(p) else 1:4
    for(j in labels) {
      ww <- w*R[,j]
      conditional <- if(sum(ww)>0)summarize(x[,1],ww/sum(ww)) else rep(NA_real_,5)
      rest <- w*(1-R[,j])
      shift <- if(sum(rest)>0)summarize(x[,1],rest/sum(rest))-obs[1,] else rep(NA_real_,5)
      cat("REGIONAL",j,"mass",p[j],"ESS",ce[j],"conditional",conditional,
          "dropChange",shift,"\n")
    }
  }
  list(logF=out$logF,p=p,obs=obs,ce=ce,ess=ess,ok=valid)
}

d4_diff <- function(a,b) {
  delta <- abs(a$obs-b$obs)
  x <- a$obs[,1]; y <- b$obs[,1]
  rho <- if(length(unique(x))>1 && length(unique(y))>1)
    cor(x,y,method="spearman") else NA_real_
  c(logF=abs(a$logF-b$logF),mass=max(abs(a$p-b$p)),mu=max(delta[,1]),
    positive=max(delta[,3]),endpoints=max(delta[,4:5]),flip=sum(x*y<0 & delta[,1]>.01),
    rank=as.integer(is.finite(rho) && rho<.99))
}
d4_replicates <- function(a,b,ref,arm,n,phase="main",moves=2,partial=FALSE) {
  start <- d4_clock()
  out <- lapply(1:4,function(r)d4_sample(a,b,arm,n,r,moves,partial,phase))
  stats <- lapply(out,function(o)d4_summary(a,o,ref))
  for(j in 1:4) {
    s <- stats[[j]]
    cat("STREAM",a$id,arm,n,j,s$ok,"logF",s$logF,"p",s$p,"ce",s$ce,
        "obs",s$obs,"\n")
  }
  good <- sum(vapply(stats,function(o)o$ok,TRUE))
  logs <- vapply(out,function(o)o$logF,0)
  total <- n2_lse(logs)
  pooled <- list(obs=do.call(rbind,lapply(out,"[[","obs")),
    w=unlist(Map(function(o,r)o$w*exp(r-total),out,logs)),logF=total-log(4),anc=Inf)
  cat("POOLSTART",a$id,arm,n,"\n")
  estimate <- d4_summary(a,pooled,ref,TRUE)
  spread <- apply(combn(4,2,function(i)d4_diff(stats[[i[1]]],stats[[i[2]]])),1,max)
  costs <- d4_clock()-start
  cat("POOL",a$id,arm,n,estimate$logF,"p",estimate$p,"obs",estimate$obs,
      "eligible",good,"cpu",costs,"\n")
  diagnostics <- c(medianESS=median(vapply(stats,function(o)o$ess,0)),
      minAncestor=min(vapply(out,function(o)o$anc,0)),worstWeight=max(vapply(out,function(o)o$maxw,0)),
      minPreESS=min(vapply(out,function(o)o$minESS,0)),steps=max(vapply(out,function(o)o$steps,0)),
      resamples=max(vapply(out,function(o)o$resampled,0)))
  list(estimate=estimate,spread=spread,eligible=good,cpu=costs,diagnostics=diagnostics)
}
d4_keptref <- function(a) {
  r <- if(a$type<15)a$ref else d4_ref(a)
  if(a$type==17) {
    r$p <- c(r$p,sum(r$w[r$w<.01]))
    cat("ALLOCATION_ORDER",a$id,apply(r$alloc,1,paste,collapse=""),"other",
        "probabilities",r$p,"\n")
  }
  r
}
d4_test <- function() {
  cases <- d4_cases()
  out <- list()
  for(i in c(5,8)) {
    kn_run2_assert_guard()
    a <- cases[i,]; b <- d4_fit(a); ref <- d4_keptref(a)
    for(arm in 2:4)for(m in c(2,5,10)) {
      v <- d4_replicates(a,b,ref,arm,256,"moves",m)
      cat("MOVES",a$id,arm,m,v$eligible,v$cpu,v$diagnostics,
          "truth",d4_diff(v$estimate,ref),"\n")
    }
    v <- d4_replicates(a,b,ref,2,256,"partial",2,TRUE)
    cat("PARTIAL",a$id,v$eligible,v$cpu,v$diagnostics,"truth",d4_diff(v$estimate,ref),"\n")
    for(arm in c(0,1,5))invisible(d4_replicates(a,b,ref,arm,256,"check"))
  }
  kn_run2_assert_guard()
}

d4_compare <- function(a,phase="main") {
  kn_run2_assert_guard()
  t0 <- d4_clock()
  b <- d4_fit(a)
  setup <- d4_clock()-t0
  cat("FROZEN",a$id,phase,setup,digest::digest(b,algo="sha256"),"\n")
  ref <- d4_keptref(a)
  active <- 0:5
  previous <- vector("list",6)
  steps <- integer(6)
  scores <- list()
  cumulative <- rep(setup,6)
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0)
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    current <- vector("list",6)
    for(arm in active) {
      obj <- d4_replicates(a,b,ref,arm,n,phase)
      current[[arm+1]] <- obj
      cumulative[arm+1] <- cumulative[arm+1]+obj$cpu
    }
    nextarms <- integer()
    for(arm in active) {
      i <- arm+1
      x <- current[[i]]
      validation <- current[[if(arm==5)5 else 6]]
      delta <- if(n==256)limit+Inf else d4_diff(x$estimate,previous[[i]])
      cross <- if(is.null(validation))limit+Inf else d4_diff(x$estimate,validation$estimate)
      err <- d4_diff(x$estimate,ref)
      worst <- pmax(delta,x$spread,cross,err)
      ok <- x$eligible==4 && all(worst<=limit)
      steps[i] <- if(ok)steps[i]+1L else 0L
      previous[[i]] <- x$estimate
      cat("GATE",a$id,arm,n,x$eligible,steps[i],"change",delta,"spread",x$spread,
           "cross",cross,"truth",err,"cumulative",cumulative[i],"\n")
      scores[[length(scores)+1L]] <- data.frame(id=a$id,arm=arm,n=n,eligible=x$eligible,
        streak=steps[i],pass=steps[i]>=2,cpu=cumulative[i],t(x$diagnostics),
        logErr=err[1],massErr=err[2],muErr=err[3],signErr=err[4],
        endErr=err[5],rankFail=err[7],row.names=NULL)
      if(n<4096 || ok)nextarms <- c(nextarms,arm)
    }
    if(n==4096) {
      valid <- ifelse(nextarms==5,4,5)
      nextarms <- nextarms[valid %in% nextarms]
    }
    active <- nextarms
  }
  tab <- do.call(rbind,scores)
  budget <- tab$cpu[tab$arm==4 & tab$n==4096]
  for(i in 0:5) {
    use <- tab$arm==i & tab$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(use))max(tab$n[use]) else 0,"\n")
  }
  tab
}
d4_driver <- function(held=FALSE) {
  cases <- d4_cases(held)
  result <- do.call(rbind,lapply(seq_len(nrow(cases)),function(i) {
    if(held)d4_verify(cases[i,])
    d4_compare(cases[i,],if(held)"held" else "main")
  }))
  write.table(result,"",sep="\t",quote=FALSE,row.names=FALSE)
  for(n0 in sort(unique(result$n))) {
    d <- result[result$n==n0,]
    cat("AGGREGATE",n0,"nRows",nrow(d),"\n")
    print(aggregate(cbind(eligible,pass,cpu)~arm,d,sum))
  }
  cat("COMPLETE",held,"cases",nrow(cases),"passes",sum(result$pass & result$n==16384),"\n")
  kn_run2_assert_guard()
}
