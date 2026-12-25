# Estimate all fitness functionals on a shared population. Aggregate CDFs
# precede inversion, including the empirical point masses for zero slopes.
d5_summary <- function(a,f,o,ref,conditional) {
  x <- o$x; w <- o$w; d <- a$d; k <- f$k; n <- nrow(x)
  R <- if(a$type==21) {
    aux <- a; aux$type <- 17
    d4_masses(aux,x,ref)
  } else if(a$type==22)outer(findInterval(x[,3],d4_breaks),1:4,"==")*1 else matrix(1,n,1)
  p <- colSums(w*R); ce <- apply(w*R,2,d4_ess); ess <- d4_ess(w)
  active <- p>=.01 | ref$p>=.01
  eligible <- ess>=max(100,.05*n) && max(w)<=.01 && o$anc>=max(100,.05*n) &&
      all(ce[active]>=50) && all(p[ref$p>=.01]>0)
  if(!conditional) {
    y <- if(a$type==22)expm1(.16*x[,1:2]) else if(a$type==20) {
      g <- sweep(exp(x),2,k$co,"*")
      g-c(g%*%k$w)
    } else expm1(x)
    obs <- t(apply(y,2,function(h) {
      i <- order(h,method="radix")
      cdf <- cumsum(w[i]); mu <- sum(w*h)
      c(mu,sum(w*(h-mu)^2),sum(w[h>0]),h[i[which(cdf>=.025)[1]]],h[i[which(cdf>=.975)[1]]])
    }))
  } else if(a$type==22) {
    obs <- rbind(d5_obs(c(p[1],1-p[1]),c(.48,0),.16),d5_obs(1,0,.16))
  } else obs <- t(vapply(1:d,function(i) {
    if(a$type==19) {
      j <- c(i-1,i+1); j <- j[j>=1 & j<=d]
      denom <- if(length(j)==1)1 else 1+k$rho^2
      adj <- rowSums(x[,j,drop=FALSE])-sum(k$mu[j])
      d5_obs(w,k$mu[i]+adj*k$rho/denom,.15*sqrt((1-k$rho^2)/denom))
    } else if(a$type==20) {
      j <- 3-i
      d5_obs(w,k$mu[i]+k$rho*(x[,j]-k$mu[j]),.15*sqrt(1-k$rho^2),
         (1-k$w[i])*k$co[i],-k$w[j]*k$co[j]*exp(x[,j]))
    } else {
      h <- d5_single_at(x,k,i)
      d5_obs(c(w*(1-h$p),w*h$p),c(h$y*h$b[1],h$y*h$b[2]),rep(sqrt(h$v),each=n))
    }
  },numeric(5)))
  stopifnot(all(is.finite(c(p,obs,ce))),all(obs[,2]>=-1e-10))
  list(logF=o$logF,p=p,obs=obs,ce=ce,ess=ess,ok=eligible)
}
d5_pool <- function(out) {
  logs <- vapply(out,"[[",0,"logF")
  L <- n2_lse(logs)
  list(x=do.call(rbind,lapply(out,"[[","x")),w=unlist(Map(function(o,l)o$w*exp(l-L),out,logs)),
       anc=Inf,logF=L-log(length(logs)))
}
d5_score <- function(a,f,ref,arm,n,out,cost) {
  t0 <- d4_clock()
  cond <- !(arm %in% c(0,2))
  ss <- lapply(out,function(o)d5_summary(a,f,o,ref,cond))
  est <- d5_summary(a,f,d5_pool(out),ref,cond)
  spread <- apply(combn(4,2,function(i)d4_diff(ss[[i[1]]],ss[[i[2]]])),1,max)
  err <- sapply(ss,function(s)c(s$obs[,4:5]-ref$obs[,4:5]))
  good <- sum(vapply(ss,"[[",TRUE,"ok"))
  seconds <- d4_clock()-t0
  for(i in 1:4) {
    s <- ss[[i]]
    cat("STREAM",a$id,arm,n,i,s$ok,s$logF,"p",s$p,"ce",s$ce,"obs",s$obs,"\n")
  }
  cat("POOL",a$id,arm,n,est$logF,"p",est$p,"obs",est$obs,"eligible",good,
    "sample",cost,"estimate",seconds,"\n")
  list(est=est,spread=spread,eligible=good,cpu=cost+seconds,err=err,
       minESS=min(vapply(ss,"[[",0,"ess")),anc=min(vapply(out,"[[",0,"anc")),
       pre=min(vapply(out,"[[",0,"minESS")),top=max(vapply(out,"[[",0,"maxw")))
}
d5_compare <- function(a,phase) {
  kn_run2_assert_guard()
  t0 <- d4_clock()
  f <- d5_fit(a)
  setup <- d4_clock()-t0
  cat("SETUP",a$id,phase,setup,digest::digest(f,algo="sha256"),"\n")
  ref <- d5_ref(a)
  active <- 0:5; streak <- integer(6); cpu <- rep(setup,6)
  previous <- vector("list",6); results <- list()
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0)
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    current <- vector("list",6)
    group <- if(a$type==21)c(0,0,2,2,4,5) else c(0,0,0,0,0,5)
    for(g in unique(group[active+1])) {
      t0 <- d4_clock()
      out <- lapply(1:4,function(r)d5_run(a,f,g,n,r,phase,if(g==2)"BB" else "BBCD"))
      elapsed <- d4_clock()-t0
      cache <- list()
      for(arm in active[group[active+1]==g]) {
        label <- if(arm %in% c(0,2))"emp" else "cond"
        if(is.null(cache[[label]]))cache[[label]] <- d5_score(a,f,ref,arm,n,out,elapsed) else
          cat("SHARED",a$id,arm,n,g,label,"\n")
        i <- arm+1; current[[i]] <- cache[[label]]
        cpu[i] <- cpu[i]+current[[i]]$cpu
      }
    }
    for(i in c(1,3))if(!is.null(current[[i]])&&!is.null(current[[i+1]])) {
      u <- current[[i]]$err; v <- current[[i+1]]$err
      reduction <- 1-sqrt(rowMeans(v^2)/rowMeans(u^2))
      cat("PAIRED",a$id,i-1,n,"combined",1-sqrt(mean(v^2)/mean(u^2)),
          "count70",sum(reduction>=.7,na.rm=TRUE),length(reduction),
          "reductions",reduction,"emp",u,"cond",v,"\n")
    }
    nextarms <- integer()
    for(arm in active) {
      i <- arm+1; x <- current[[i]]
      ind <- current[[if(arm==5)5 else 6]]
      delta <- if(n==256)limit+Inf else d4_diff(x$est,previous[[i]])
      cross <- if(is.null(ind))limit+Inf else d4_diff(x$est,ind$est)
      err <- d4_diff(x$est,ref)
      ok <- x$eligible==4 && all(pmax(delta,x$spread,cross,err)<=limit)
      streak[i] <- if(ok)streak[i]+1L else 0L
      previous[[i]] <- x$est
      cat("GATE",a$id,arm,n,x$eligible,streak[i],"change",delta,"spread",x$spread,
        "cross",cross,"truth",err,"cumulative",cpu[i],"\n")
      results[[length(results)+1L]] <- data.frame(id=a$id,arm=arm,n=n,eligible=x$eligible,
        streak=streak[i],pass=streak[i]>=2,cpu=cpu[i],minESS=x$minESS,anc=x$anc,
        pre=x$pre,top=x$top,logErr=err[1],massErr=err[2],muErr=err[3],signErr=err[4],
        endErr=err[5],rankFail=err[7],row.names=NULL)
      if(n<4096 || ok)nextarms <- c(nextarms,arm)
    }
    if(n==4096)nextarms <- nextarms[ifelse(nextarms==5,4,5) %in% nextarms]
    active <- nextarms
  }
  tab <- do.call(rbind,results)
  budget <- tab$cpu[tab$arm==4 & tab$n==4096]
  for(i in 0:5) {
    use <- tab$arm==i & tab$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(use))max(tab$n[use]) else 0,"\n")
  }
  tab
}
d5_driver <- function(held=FALSE) {
  cases <- d5_cases(held)
  result <- do.call(rbind,lapply(seq_len(nrow(cases)),function(i)
    d5_compare(cases[i,],if(held)"held" else "main")))
  write.table(result,"",sep="\t",quote=FALSE,row.names=FALSE)
  for(n0 in sort(unique(result$n))) {
    tab <- result[result$n==n0,]
    cat("AGGREGATE",n0,nrow(tab),"\n")
    print(aggregate(cbind(eligible,pass,cpu)~arm,tab,sum))
  }
  cat("COMPLETE",held,nrow(cases),"qualified at cap",sum(result$pass & result$n==16384),"\n")
  kn_run2_assert_guard()
}
