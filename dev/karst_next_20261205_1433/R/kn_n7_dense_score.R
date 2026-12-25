# Four outer streams. A shared path is priced in full in each standalone arm.
d7_fits <- function(a,S,ref,arm,n,samplecpu) {
  t0 <- d4_clock(); D <- if(arm==4)0 else if(arm==5)2 else -1
  streams <- lapply(1:4,function(r) {
    v <- S[[r]]
    levels <- lapply(1:8,function(j) {
      s <- v[[j]]
      h <- d7_measure(a,s$g,s$W,ref[[j]],d6_times[j],D)
      h$L <- s$L
      cat("LEVEL",a$id,arm,n,r,d6_times[j],s$L,h$gap,h$ce,h$omitted,h$missed,
          max(s$island),d4_ess(s$island),d7_ancestor(s$W,s$root),"K",tail(h$p,a$d+1),"\n")
      h
    })
    s <- v[[8]]; h <- levels[[8]]
    obs <- d7_fitness(a,s$g,s$W,if(D>=0)h$A,D)
    ess <- d4_ess(s$W); anc <- d7_ancestor(s$W,s$root)
    valid <- ess>=max(100,.05*n) && max(s$W)<=.01 && h$ce>=50 && anc[1]>=max(100,.05*n)
    stopifnot(all(is.finite(obs)))
    cat("STREAM",a$id,arm,n,r,valid,ess,max(s$W),h$ce,anc,"obs",obs,"\n")
    list(levels=levels,obs=obs,logF=h$L,p=h$p,valid=valid,anc=anc[1],
         leader=anc[2],island=max(s$island),ce=h$ce,
         missed=any(vapply(levels,"[[",TRUE,"missed")))
  })
  levels <- lapply(1:8,function(j) {
    samples <- lapply(streams,function(x)x$levels[[j]])
    z <- d7_pool(vapply(samples,"[[",0,"L"))
    avg <- function(key)Reduce("+",Map(function(x,w)x[[key]]*w,samples,z$w))
    h <- list(L=z$L,p=avg("p"),A=avg("A"))
    q <- ref[[j]]; sampled <- avg("sampled")
    weak <- q$alloc<.01
    h$missing <- sum(q$alloc[sampled==0])
    err <- max(abs(c(h$p-c(q$p,q$K),h$A-q$alloc)))
    cat("POOL",a$id,arm,n,d6_times[j],"L",h$L,"err",h$L-q$L,err,
        "sampled",sum(sampled>0),"sampledOmission",h$missing,
        "omitRange",range(vapply(samples,"[[",0,"omitted")),
        "analyticOnly",sum(h$A>0 & sampled==0),"numericalZeroMass",sum(q$alloc[h$A==0]),
        "weakTruthEstimate",sum(q$alloc[weak]),sum(h$A[weak]),
        "maxWeakRelative",if(any(weak))max(abs(h$A[weak]/q$alloc[weak]-1)) else 0,
        "p",h$p,"\n")
    h
  })
  g <- d7_merge(lapply(S,"[[",8))
  h <- levels[[8]]
  obs <- d7_fitness(a,g$g,g$W,if(D>=0)h$A,D)
  est <- list(levels=levels,p=h$p,obs=obs,logF=h$L)
  truth <- list(levels=lapply(ref,function(q)list(L=q$L,p=c(q$p,q$K),A=q$alloc)),
                p=c(ref[[8]]$p,ref[[8]]$K),obs=ref[[8]]$obs,logF=ref[[8]]$L)
  err <- d6_diff(est,truth)
  terminal <- d6_diff(est,truth,TRUE)
  spread <- apply(combn(4,2,function(ix)d6_diff(streams[[ix[1]]],streams[[ix[2]]])),1,max)
  elapsed <- d4_clock()-t0
  cat("FIT",a$id,arm,n,"terminal",terminal,"obs",obs,"sampling",samplecpu,
      "scoring",elapsed,"\n")
  list(est=est,err=err,terminal=terminal,spread=spread,valid=sum(vapply(streams,"[[",TRUE,"valid")),
       anc=min(vapply(streams,"[[",0,"anc")),leader=max(vapply(streams,"[[",0,"leader")),
       island=max(vapply(streams,"[[",0,"island")),ce=min(vapply(streams,"[[",0,"ce")),
       missed=any(vapply(streams,"[[",TRUE,"missed")),missing=h$missing,cpu=samplecpu+elapsed)
}
d7_compare <- function(a,phase) {
  kn_run2_assert_guard()
  start <- d4_clock(); a <- d6_fit(a); setup <- d4_clock()-start
  cat("FROZEN",a$id,setup,digest::digest(a,algo="sha256"),"\n")
  ref <- d7_refs(a)
  active <- 0:7; streak <- integer(8); previous <- vector("list",8); cpu <- rep(setup,8)
  result <- list()
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0)
  paths <- c(0,1,2,3,3,5,6,7)
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    curr <- vector("list",8)
    for(path in unique(paths[active+1])) {
      start <- d4_clock()
      S <- lapply(1:4,function(r)d7_stream(a,phase,d7_config(path),n,r))
      cost <- d4_clock()-start
      for(arm in active[paths[active+1]==path])curr[[arm+1]] <- d7_fits(a,S,ref,arm,n,cost)
    }
    nextarms <- integer()
    for(arm in active) {
      i <- arm+1; h <- curr[[i]]; other <- curr[[if(arm==7)7 else 8]]
      delta <- if(n==256)limit+Inf else d6_diff(h$est,previous[[i]])
      cross <- if(is.null(other))limit+Inf else d6_diff(h$est,other$est)
      worst <- pmax(delta,cross,h$spread,h$err)
      ok <- h$valid==4 && !h$missed && all(worst<=limit)
      if(n<4096 || ok)nextarms <- c(nextarms,arm)
      streak[i] <- if(ok)streak[i]+1L else 0L
      cpu[i] <- cpu[i]+h$cpu
      previous[[i]] <- h$est
      cat("GATE",a$id,arm,n,h$valid,streak[i],"missed",h$missed,"change",delta,"spread",h$spread,
        "cross",cross,"truth",h$err,"cpu",cpu[i],"\n")
      result[[length(result)+1]] <- data.frame(id=a$id,arm,n,eligible=h$valid,streak=streak[i],
        pass=streak[i]>=2,cpu=cpu[i],anc=h$anc,leader=h$leader,island=h$island,ce=h$ce,
        missed=h$missed,omitted=h$missing,maxLog=h$err[1],maxMass=h$err[2],
        logErr=h$terminal[1],massErr=h$terminal[2],meanErr=h$err[3],signErr=h$err[4],
        endErr=h$err[5],rankFail=h$err[7],row.names=NULL)
    }
    if(n==4096)nextarms <- nextarms[ifelse(nextarms==7,6,7) %in% nextarms]
    active <- nextarms
  }
  tab <- do.call(rbind,result)
  budget <- tab$cpu[tab$arm==4 & tab$n==4096]
  for(i in 0:7) {
    use <- tab$arm==i & tab$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(use))max(tab$n[use]) else 0,"\n")
  }
  tab
}
d7_driver <- function(held=FALSE) {
  data <- do.call(rbind,lapply(d7_cases(held),function(a)d7_compare(a,if(held)"held" else "main")))
  write.table(data,"",sep="\t",quote=FALSE,row.names=FALSE)
  for(n0 in sort(unique(data$n))) {
    tab <- data[data$n==n0,]
    cat("AGGREGATE",n0,nrow(tab),"\n")
    print(aggregate(cbind(eligible,pass,cpu)~arm,tab,sum))
  }
  cat("COMPLETE",held,"qualified",sum(data$n==16384 & data$pass),"\n")
  kn_run2_assert_guard()
}
