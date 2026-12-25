# Main endpoints integrate a complete pair conditional on supported labels.
d9_summary <- function(a,R,s,ker) {
  ans <- list(obs=d9_law(ker,s[[8]]$A),L=vapply(s,"[[",0,"L"),
       logF=s[[8]]$L,p=unlist(Map(function(h,q)d8_prob(a,h,q),s,R)),
       cell=unlist(lapply(s,function(h)h$L+log(h$P))),
       material=unlist(Map(function(h,q)h$P>=.01|q$P>=.01,s,R)),
       assign=unlist(lapply(s,function(h)h$L+log(h$A))),
       active=unlist(Map(function(h,q)h$A>=.01|q$A>=.01,s,R)))
  ans$missed <- any(!is.finite(ans$assign[ans$active]))||any(!is.finite(ans$cell[ans$material]))
  ans
}
d9_diff <- function(x,y) {
  k <- x$active|y$active
  v <- if(any(!is.finite(c(x$assign[k],y$assign[k]))))Inf else max(abs(x$assign[k]-y$assign[k]))
  c(d8_diff(x,y),assignment=v)
}
d9_scored <- function(a,tr,R,arm,n,phase) {
  begin <- d4_clock()
  ker <- d9_kernel(a)
  A <- if(arm%in%c(2,5,7))3 else 0
  B <- arm%in%c(3,5,6,7)
  C <- arm%in%c(4,6,7)
  fits <- lapply(1:4,function(r) {
    S <- d9_stream(a,tr,arm,n,r,phase,A,B,power=C)
    H <- Map(function(s,t)d9_cond(a,s,t,arm),S,d6_times)
    row <- d9_summary(a,R,H,ker)
    h <- S[[8]]
    quality <- d9_anchor(a,h,H[[8]],R[[8]],row$obs)
    V <- quality$stats
    ok <- !isFALSE(attr(S,"valid")) && !row$missed && V["ess"]>=max(100,.05*n) &&
      V["top"]<=.01 && min(V[c("ce","te")])>=50 && V["integration"]<=.001
    seen <- d7_tab(d7_codes(h$g$z),h$W,a$nc)
    cat("STREAM",a$id,arm,n,r,ok,quality$label,V,"sampledOmission",sum(R[[8]]$A[seen==0]),
         "L",row$L,"obs",row$obs,"A",H[[8]]$A,"\n")
    list(row=row,stats=V,ok=ok,H=H,g=h$g)
  })
  rows <- lapply(fits,"[[","row")
  pool <- lapply(1:8,function(i) {
    h <- lapply(fits,function(f)f$H[[i]])
    z <- d7_pool(vapply(h,"[[",0,"L"))
    A <- Reduce("+",Map(function(x,w)x$A*w,h,z$w))
    P <- d7_tab(a$K+1,A,a$H)
    stopifnot(abs(sum(P)-1)<1e-10)
    cat("POOL",a$id,arm,n,d6_times[i],z$L,"P",P,"A",A,"\n")
    list(L=z$L,A=A,P=P,W=if(i==8)do.call(rbind,Map(function(x,w)x$W*w,h,z$w)))
  })
  est <- d9_summary(a,R,pool,ker)
  truth <- d9_summary(a,R,R,ker)
  truth$obs <- R[[8]]$obs
  g <- list(e=do.call(rbind,lapply(fits,function(x)x$g$e)))
  substitution <- d9_split(a,g,pool[[8]],R[[8]],ker,arm,n)
  err <- d9_diff(est,truth)
  spread <- apply(combn(4,2,function(ix)d9_diff(rows[[ix[1]]],rows[[ix[2]]])),1,max)
  V <- do.call(rbind,lapply(fits,"[[","stats"))
  worst <- apply(V,2,min)
  hi <- c("largest","pop","integration","top")
  worst[hi] <- apply(V[,hi],2,max)
  se <- max(apply(vapply(rows,function(y)c(y$obs[,4:5]),numeric(2*a$d)),1,sd))/2
  L <- vapply(rows,"[[",0,"logF")
  rel <- exp(L-max(L))
  m <- c(worst,substitution,Qmcse=se,Lmcse=sd(rel)/2/mean(rel),terminal=abs(est$logF-truth$logF))
  list(est=est,err=err,spread=spread,metrics=m,eligible=sum(vapply(fits,"[[",TRUE,"ok")),
       missed=any(vapply(rows,"[[",TRUE,"missed")),cpu=d4_clock()-begin)
}
d9_compare <- function(a) {
  begin <- d4_clock()
  a <- d6_fit(a); setup <- d4_clock()-begin
  R <- tail(d9_refs(a),8)
  tr <- d9_train(a)
  tr$C <- d9_clocks(a,tr)
  price <- setup+c(0,rep(tr$full,7),0)
  price[c(2,3,5,6,7)+1] <- price[c(2,3,5,6,7)+1]+tr$extra
  price[5] <- price[5]+tr$C[[1]]$cpu
  price[c(7,8)] <- price[c(7,8)]+tr$C[[2]]$cpu
  cat("FROZEN",a$id,price,digest::digest(list(a,tr$grid,tr$mass,tr$pick,tr$pop,
          lapply(tr$C,"[[","grid")),algo="sha256"),"\n")
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0,regional=.01,assignment=.01)
  prior <- vector("list",9); active <- 0:7; streak <- integer(8); data <- list()
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    curr <- vector("list",9)
    for(arm in c(active,8)) {
      i <- arm+1
      curr[[i]] <- d9_scored(a,tr,R,arm,n,if(a$held)"held" else "main")
      price[i] <- price[i]+curr[[i]]$cpu
    }
    advance <- integer()
    for(arm in active) {
      i <- arm+1; h <- curr[[i]]
      alt <- if(arm%in%c(4,6,7))1 else 4
      delta <- if(n==256)limit+Inf else d9_diff(h$est,prior[[i]])
      cross <- if(is.null(curr[[alt+1]]))limit+Inf else d9_diff(h$est,curr[[alt+1]]$est)
      ais <- d9_diff(h$est,curr[[9]]$est)
      gate <- pmax(h$err,h$spread,delta,cross,ais)
      basic <- h$eligible==4 && !h$missed && all(gate[-9]<=limit[-9])
      ok <- basic && gate[9]<=limit[9]
      streak[i] <- if(ok)streak[i]+1L else 0L
      if(n<4096 || ok)advance <- c(advance,arm)
      prior[[i]] <- h$est
      cat("GATE",a$id,arm,n,h$eligible,basic,ok,streak[i],"worst",gate,"cpu",price[i],"\n")
      cols <- function(key,val)as.list(setNames(val,paste0(key,names(limit))))
      data[[length(data)+1]] <- data.frame(id=a$id,arm,n,eligible=h$eligible,basic=basic,
         streak=streak[i],pass=streak[i]>=2,missed=h$missed,cpu=price[i],aiscpu=price[9],
         altcpu=price[alt+1],as.list(h$metrics),cols("truth_",h$err),cols("spread_",h$spread),
         cols("change_",delta),cols("other_",cross),cols("ais_",ais),row.names=NULL)
    }
    if(n==4096 && !all(c(1,4)%in%advance))advance <- integer()
    active <- advance
  }
  df <- do.call(rbind,data)
  budget <- df$cpu[df$n==4096&df$arm==6]
  for(i in 0:7) {
    ix <- df$arm==i&df$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(ix))max(df$n[ix]) else 0,"\n")
  }
  df
}
d9_driver <- function(held=FALSE) {
  data <- do.call(rbind,lapply(d9_cases(held),d9_compare))
  d8_write(data,"results.tsv")
  cat("COMPLETE",held,nrow(data),sum(data$pass),"\n")
  kn_run2_assert_guard()
}
