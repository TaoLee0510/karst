d8_prob <- function(a,r,q) {
  A <- r$A
  c(region=r$P,count=vapply(0:a$d,function(k)sum(A[rowSums(a$bits)==k]),0),
    band=vapply(1:4,function(k)sum(r$P[a$tab$b==k]),0),
    broad=c(A%*%a$bits),assignment=A,weak=sum(A[q$A<.01]))
}
d8_ess <- function(a,r,q,root) {
  W <- r$W
  U <- cbind(region=vapply(seq_len(a$H),function(j)
    rowSums(W[,a$K==a$tab$K[j],drop=FALSE])*(r$b==a$tab$b[j]),numeric(nrow(W))),
    count=vapply(0:a$d,function(k)rowSums(W[,rowSums(a$bits)==k,drop=FALSE]),numeric(nrow(W))),
    band=outer(r$b,1:4,"==")*rowSums(W),broad=W%*%a$bits,assignment=W,weak=rowSums(W[,q$A<.01,drop=FALSE]))
  truth <- d8_prob(a,q,q)
  stopifnot(max(abs(colSums(U)-d8_prob(a,r,q)))<1e-8)
  ix <- truth>=.01 | colSums(U)>=.01
  U <- U[,ix,drop=FALSE]
  E <- apply(U,2,d4_ess)
  F <- apply(U,2,function(w)d7_ancestor(w,root)[1])
  list(ce=min(E),founder=min(F),label=names(truth)[ix][which.min(E)])
}
d8_diff <- function(x,y) {
  d <- d4_diff(x,y)
  d[1] <- max(d[1],abs(x$L-y$L))
  k <- x$material|y$material
  regional <- if(any(!is.finite(c(x$cell[k],y$cell[k]))))Inf else max(abs(x$cell[k]-y$cell[k]))
  c(d,regional=regional)
}
d8_emp <- function(x,w) {
  ix <- order(x); a <- x[ix]; p <- cumsum(w[ix])
  c(sum(x*w),a[which(p>=.025)[1]],a[which(p>=.975)[1]])
}
d8_truth <- function(a,R) {
  L <- vapply(R,"[[",0,"L")
  list(obs=R[[8]]$obs,p=unlist(lapply(R,function(q)d8_prob(a,q,q))),L=L,logF=L[8],
      cell=unlist(lapply(R,function(q)q$L+log(q$P))),
      material=unlist(lapply(R,function(q)q$P>=.01)))
}
d8_assess <- function(a,S,R,arm,n,r) {
  rows <- Map(function(s,q,t) {
    h <- d8_cond(a,s,t,arm)
    h$p <- d8_prob(a,h,q)
    h$missing <- any(h$p==0 & d8_prob(a,q,q)>=.01)
    h
  },S,R,d6_times)
  s <- S[[8]]; h <- rows[[8]]; q <- R[[8]]
  obs <- d8_obs(d8_laws(a,h))
  valid <- FALSE
  ans <- list(obs=obs,L=vapply(rows,"[[",0,"L"),logF=s$L,p=unlist(lapply(rows,"[[","p")),
       cell=unlist(lapply(rows,function(z)z$L+log(z$P))),
       material=unlist(Map(function(z,q)z$P>=.01|q$P>=.01,rows,R)),
       missed=any(vapply(rows,"[[",TRUE,"missing")))
  if(!r) {
    for(j in 1:8)cat("POOL",a$id,arm,n,d6_times[j],ans$L[j],"P",rows[[j]]$P,"A",rows[[j]]$A,"\n")
    # Hold reference shape or reference weights fixed in turn. No substituted estimate is scored.
    e <- function(x)max(abs(x[,4:5]-q$obs[,4:5]))
    ans$wt <- e(d8_obs(d8_laws(a,q,h$P)))
    ans$shape <- if(any(h$P==0))Inf else e(d8_obs(d8_laws(a,h,q$P)))
    cat("ATTRIB",a$id,arm,n,ans$wt,ans$shape,e(obs),"obs",obs,"\n")
    return(ans)
  }
  w <- s$W; nt <- d4_ess(w); anc <- d7_ancestor(w,s$root)[1]
  ce <- d8_ess(a,h,q,s$root)
  tails <- d8_tail(a,h,obs)
  E <- vapply(tails,function(t)d4_ess(t$w),0)
  F <- vapply(tails,function(t)d7_ancestor(t$w,s$root)[1],0)
  bias <- max(vapply(tails,function(t)abs(t$delta)/t$density,0))
  empirical <- t(apply(expm1(s$g$e),2,d8_emp,w=w))
  empiricalE <- unlist(lapply(seq_len(a$d),function(j) {
    y <- expm1(s$g$e[,j])
    c(d4_ess(w[y<=obs[j,4]]),d4_ess(w[y>=obs[j,5]]))
  }))
  # Keep conditional CDFs recombinable, including point-mass scale designs.
  mix <- if(a$free)list(x=h$x,b=h$b,W=h$W) else list(x=d4_m,b=4,W=matrix(h$A,1))
  saveRDS(mix,d8_file(paste0(a$id,"_",arm,"_",n,"_",r,".rds")),compress=FALSE)
  ans$valid <- !ans$missed && nt>=max(100,.05*n) && max(w)<=.01 && ce$ce>=50 &&
    min(E)>=50 && is.finite(bias) && bias<=.001
  ans$metrics <- c(ess=nt,top=max(w),anc=anc,ce=ce$ce,cf=ce$founder,te=min(E),tf=min(F),
    rawTe=min(empiricalE),integr=bias,raw=max(abs(empirical[,2:3]-q$obs[,4:5])))
  cat("STREAM",a$id,arm,n,r,ans$valid,"weight",nt,max(w),anc,"limiting",ce$label,ce$ce,ce$founder,
    "islands",max(s$island),d4_ess(s$island),"tails",E,"founders",F,"raw",empiricalE,
    "obs",obs,"empirical",empirical,"parts",unlist(lapply(tails,"[[","parts")),"\n")
  ans
}
d8_run <- function(a,R,train,arm,n,phase,reps=4L) {
  start <- d4_clock()
  if(arm>=2) {
    col <- c("equal","equal","evidence","tail","joint","equal","mass")[arm-1]
    sizes <- d8_equip(n,train$v[,col])
    grid <- if(arm %in% c(2,7))rep(list(z8_grid(d6_schedule,as.integer(arm==7))),a$H) else train$grid
    cat("SIZE",a$id,arm,n,col,sizes,"\n")
  }
  key <- paste(phase,arm,n,sep="_")
  S <- lapply(seq_len(reps),function(r) {
    if(arm<2)return(d7_stream(a,paste0("N8",phase),d7_config(c(3,5)[arm+1]),n,r))
    pairs <- lapply(seq_len(a$H),function(k)d8_two(a,key,k,sizes[k],r,grid[[k]],arm==6,arm==7))
    d8_join(pairs)
  })
  fit <- lapply(seq_len(reps),function(r)d8_assess(a,S[[r]],R,arm,n,r))
  pool <- lapply(1:8,function(j)d7_merge(lapply(S,"[[",j)))
  est <- d8_assess(a,pool,R,arm,n,0)
  err <- d8_diff(est,d8_truth(a,R))
  spread <- apply(combn(reps,2,function(ix)d8_diff(fit[[ix[1]]],fit[[ix[2]]])),1,max)
  se <- apply(vapply(fit,function(x)c(x$obs[,4:5]),numeric(2*a$d)),1,sd)/sqrt(reps)
  cat("SE",a$id,arm,n,se,"\n")
  M <- do.call(rbind,lapply(fit,"[[","metrics"))
  V <- apply(M,2,min)
  V[c("raw","integr","top")] <- apply(M[,c("raw","integr","top")],2,max)
  metrics <- c(V,mcse=max(se),weight=est$wt,shape=est$shape)
  list(est=est,err=err,spread=spread,eligible=sum(vapply(fit,"[[",TRUE,"valid")),
       missed=any(vapply(fit,"[[",TRUE,"missed")),metrics=metrics,cpu=d4_clock()-start)
}
d8_compare <- function(a) {
  start <- d4_clock()
  a <- d6_fit(a)
  initial <- d4_clock()-start
  R <- d8_refs(a)[-1]
  tr <- d8_train(a)
  cpu <- initial+c(0,0,0,tr$setup,rep(tr$full,3),0)
  cat("FROZEN",a$id,initial,tr$setup,tr$full,digest::digest(list(a,tr$grid,tr$v),algo="sha256"),"\n")
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0,regional=.01)
  active <- 0:7
  streak <- integer(8)
  old <- vector("list",8)
  rows <- list()
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    runs <- vector("list",8)
    for(arm in active)runs[[arm+1]] <- d8_run(a,R,tr,arm,n,if(a$held)"reserved" else "development")
    advance <- integer()
    for(arm in active) {
      i <- arm+1
      h <- runs[[i]]
      j <- if(arm==7)7 else 8
      delta <- if(n==256)limit+Inf else d8_diff(h$est,old[[i]])
      cross <- if(is.null(runs[[j]]))limit+Inf else d8_diff(h$est,runs[[j]]$est)
      ok <- h$eligible==4 && !h$missed && all(pmax(delta,cross,h$spread,h$err)<=limit)
      if(n<4096 || ok)advance <- c(advance,arm)
      streak[i] <- if(ok)streak[i]+1L else 0L
      old[[i]] <- h$est
      cpu[i] <- cpu[i]+h$cpu
      cat("GATE",a$id,arm,n,h$eligible,streak[i],"missed",h$missed,"change",delta,
        "spread",h$spread,"cross",cross,"truth",h$err,"cpu",cpu[i],"\n")
      cols <- function(prefix,v)as.list(setNames(v,paste0(prefix,names(limit))))
      rows[[length(rows)+1]] <- data.frame(id=a$id,arm,n,eligible=h$eligible,streak=streak[i],
        pass=streak[i]>=2,missed=h$missed,cpu=cpu[i],terminal=abs(h$est$logF-R[[8]]$L),
        as.list(h$metrics),cols("truth_",h$err),cols("spread_",h$spread),cols("change_",delta),
        cols("cross_",cross),row.names=NULL)
    }
    if(n==4096)advance <- advance[ifelse(advance==7,6,7) %in% advance]
    active <- advance
  }
  tab <- do.call(rbind,rows)
  budget <- tab$cpu[tab$arm==6 & tab$n==4096]
  for(i in 0:7) {
    use <- tab$arm==i & tab$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(use))max(tab$n[use]) else 0,"\n")
  }
  tab
}
d8_driver <- function(held=FALSE) {
  rows <- do.call(rbind,lapply(d8_cases(held),d8_compare))
  d8_write(rows,"results.tsv")
  cat("COMPLETE",held,nrow(rows),"qualified",sum(rows$n==16384 & rows$pass),"\n")
  kn_run2_assert_guard()
}
