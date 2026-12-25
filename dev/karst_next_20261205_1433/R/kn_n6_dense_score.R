# All allocation vectors are compared, including those small at a checkpoint.
d6_summary <- function(a,o) {
  obs <- d6_fitobs(a,o$z,o$x,o$W)
  last <- o$levels[[8]]
  list(logF=last$L,p=last$p,obs=obs,levels=o$levels)
}
d6_diff <- function(x,y,terminal=FALSE) {
  d <- d4_diff(x,y)
  ii <- if(terminal)8 else 1:8
  for(j in ii) {
    u <- x$levels[[j]]; v <- y$levels[[j]]
    d[1] <- max(d[1],abs(u$L-v$L))
    d[2] <- max(d[2],abs(u$p-v$p),abs(u$A-v$A))
  }
  d
}
d6_reps <- function(a,arm,n,phase,ref) {
  start <- d4_clock()
  out <- lapply(1:4,function(r)d6_sample(a,ref,phase,arm,n,r))
  streams <- lapply(out,function(o)d6_summary(a,o))
  valid <- sum(vapply(out,"[[",TRUE,"valid"))
  anc <- min(vapply(out,"[[",0,"anc"))
  pool <- list(z=do.call(rbind,lapply(out,"[[","z")),x=unlist(lapply(out,"[[","x")))
  missed <- FALSE
  for(j in 1:8) {
    z <- lapply(out,function(o)o$levels[[j]])
    lw <- d4_norm(vapply(z,"[[",0,"L"))
    combine <- function(name)Reduce("+",Map(function(o,w)o[[name]]*w,z,lw$w))
    q <- ref[[j]]
    h <- list(L=lw$log-log(4),p=combine("p"),A=combine("A"))
    pool$levels[[j]] <- h
    miss <- sum(q$alloc[h$A==0])
    missed <- missed || any(vapply(z,function(o)any(o$A[q$idx]==0),TRUE))
    vals <- do.call(cbind,lapply(z,"[[","A"))
    weak <- q$alloc<.01
    rel <- if(any(weak))max(abs(h$A[weak]/q$alloc[weak]-1)) else 0
    lo <- do.call(pmin,lapply(z,"[[","A")); hi <- do.call(pmax,lapply(z,"[[","A"))
    ranges <- range(vapply(z,"[[",0,"omitted"))
    cat("POOLED",a$id,arm,n,d6_times[j],"logZ",h$L,"p",h$p,
      "err",h$L-q$L,max(abs(h$p-q$p)),max(abs(h$A-q$alloc)),"weakMaxRelative",rel,
      "weakAbs",if(any(weak))max(abs(h$A[weak]-q$alloc[weak])) else 0,
      "omitted",miss,"omittedRange",ranges,"observed",sum(h$A>0),
      "maxWidth",max(hi-lo),"truthOutsideRange",sum(q$alloc<lo | q$alloc>hi),
      "pooledWeakRange",range(colSums(vals[weak,,drop=FALSE])),"\n")
  }
  pool$W <- unlist(Map(function(o,w)o$W*w,out,lw$w))
  est <- d6_summary(a,pool)
  spread <- apply(combn(4,2,function(i)d6_diff(streams[[i[1]]],streams[[i[2]]])),1,max)
  truth <- list(logF=ref[[8]]$L,p=ref[[8]]$p,obs=ref[[8]]$obs,
    levels=lapply(ref,function(h)list(L=h$L,p=h$p,A=h$alloc)))
  err <- d6_diff(est,truth)
  endpoint <- d6_diff(est,truth,TRUE)
  cat("FIT",a$id,arm,n,"pooled",est$obs,"streams",unlist(lapply(streams,"[[","obs")),
      "terminalError",endpoint,"\n")
  list(est=est,spread=spread,valid=valid,missed=missed,anc=anc,err=err,terminal=endpoint,
       omitted=miss,cpu=d4_clock()-start)
}
d6_compare <- function(a,phase) {
  kn_run2_assert_guard()
  begin <- d4_clock()
  a <- d6_fit(a)
  setup <- d4_clock()-begin
  cat("FROZEN",a$id,setup,a$m,a$s,digest::digest(a,algo="sha256"),"\n")
  ref <- d6_refs(a); alt <- d6_refs(a,TRUE)
  active <- 0:6; cpu <- rep(setup,7); streak <- integer(7)
  previous <- vector("list",7); result <- list()
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0)
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    curr <- vector("list",7)
    for(arm in active)curr[[arm+1]] <- d6_reps(a,arm,n,phase,if(arm==0)alt else ref)
    nextarms <- integer()
    for(arm in active) {
      i <- arm+1; h <- curr[[i]]
      other <- curr[[if(arm==6)6 else 7]]
      delta <- if(n==256)limit+Inf else d6_diff(h$est,previous[[i]])
      cross <- if(is.null(other))limit+Inf else d6_diff(h$est,other$est,arm==0)
      worst <- pmax(delta,cross,h$spread,h$err)
      ok <- h$valid==4 && !h$missed && all(worst<=limit)
      if(n<4096 || ok)nextarms <- c(nextarms,arm)
      streak[i] <- if(ok)streak[i]+1L else 0L
      cpu[i] <- cpu[i]+h$cpu
      previous[[i]] <- h$est
      cat("GATE",a$id,arm,n,h$valid,streak[i],"missed",h$missed,"change",delta,"spread",h$spread,
          "cross",cross,"truth",h$err,"cpu",cpu[i],"\n")
      result[[length(result)+1]] <- data.frame(id=a$id,arm,n,eligible=h$valid,streak=streak[i],
        pass=streak[i]>=2,cpu=cpu[i],anc=h$anc,missed=h$missed,omitted=h$omitted,
        maxLog=h$err[1],maxMass=h$err[2],logErr=h$terminal[1],massErr=h$terminal[2],
        meanErr=h$err[3],signErr=h$err[4],endErr=h$err[5],rankFail=h$err[7],row.names=NULL)
    }
    if(n==4096)nextarms <- nextarms[ifelse(nextarms==6,5,6) %in% nextarms]
    active <- nextarms
  }
  tab <- do.call(rbind,result)
  budget <- tab$cpu[tab$arm==4 & tab$n==4096]
  for(i in 0:6) {
    use <- tab$arm==i & tab$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(use))max(tab$n[use]) else 0,"\n")
  }
  tab
}
d6_driver <- function(held=FALSE) {
  data <- do.call(rbind,lapply(d6_cases(held),function(a)d6_compare(a,if(held)"held" else "compare")))
  write.table(data,"",sep="\t",quote=FALSE,row.names=FALSE)
  for(n0 in sort(unique(data$n))) {
    tab <- data[data$n==n0,]
    cat("AGGREGATE",n0,nrow(tab),"\n")
    print(aggregate(cbind(eligible,pass,cpu)~arm,tab,sum))
  }
  cat("COMPLETE",held,"qualified",sum(data$n==16384 & data$pass),"\n")
  kn_run2_assert_guard()
}
