# Eight checkpoint comparisons of the original K partitions and all labels.
d10_summary <- function(a,R,H,ker) {
  ans <- list(obs=d9_law(ker,H[[8]]$A),L=vapply(H,"[[",0,"L"),logF=H[[8]]$L,
    p=unlist(Map(function(x,q)d8_prob(a,x,q),H,R)),
    cell=unlist(lapply(H,function(x)x$L+log(x$P))),
    material=unlist(Map(function(x,q)x$P>=.01|q$P>=.01,H,R)),
    alloc=unlist(lapply(H,function(x)x$L+log(x$A))),
    active=unlist(Map(function(x,q)x$A>=.01|q$A>=.01,H,R)))
  ans$missed <- any(!is.finite(ans$alloc[ans$active]))||any(!is.finite(ans$cell[ans$material]))
  ans
}
d10_diff <- function(x,y) {
  ix <- x$active|y$active
  u <- if(any(!is.finite(c(x$alloc[ix],y$alloc[ix]))))Inf else max(abs(x$alloc[ix]-y$alloc[ix]))
  c(d8_diff(x,y),assignment=u)
}
d10_scored <- function(a,tr,R,arm,n,phase) {
  begin <- d4_clock()
  A <- 3*as.numeric(arm%in%c(1,4,5,7))
  B <- 4*as.numeric(arm%in%c(2,4,6,7))
  C <- arm%in%c(3,5,6,7)
  ker <- d10_kernel(a)
  rows <- lapply(1:4,function(r) {
    S <- d10_stream(a,tr,phase,arm,n,r,A,B,C)
    H <- lapply(S,function(s)d10_cond(a,s))
    h <- S[[8]]; y <- H[[8]]; q <- R[[8]]
    row <- d10_summary(a,R,H,ker)
    J <- d10_tail(a,h,y,row$obs,ker)
    E <- d8_ess(a,y,q,h$root)
    code <- apply(y$W,2,d4_ess)
    assignment <- y$A
    empirical <- d7_tab(d7_codes(h$g$z),h$W,a$nc)
    parts <- d9_parts(ker,row$obs)
    residual <- max(abs(colSums(parts*y$A)-.025))
    root <- d7_ancestor(h$W,h$root)
    V <- c(ess=d4_ess(h$W),top=max(h$W),ce=E$ce,cf=E$founder,J$stats,
           anc=root[1],largest=root[2],pop=max(h$island),integration=residual)
    old <- !row$missed && V["ess"]>=max(100,.05*n) && V["top"]<=.01 &&
      min(V[c("ce","te")])>=50 && residual<=1e-7
    ancestry <- V["tf"]>=10 && V["topFounder"]<=.25 && V["topPopulation"]<=.75
    cat("STREAM",a$id,arm,n,r,old,ancestry,E$label,V,"sampledOmission",sum(q$A[empirical==0]),
        "L",row$L,"obs",row$obs,"A",assignment,"codeESS",code,"\n")
    cat("TAIL",a$id,arm,n,r,c(t(J$tail)),"\n")
    cat("REGTAIL",a$id,arm,n,r,c(t(J$byRegion)),"\n")
    list(row=row,H=H,V=V,old=old,ancestry=ancestry,ok=old&&ancestry,ce=code,A=assignment)
  })
  S <- lapply(rows,"[[","row")
  pooled <- lapply(1:8,function(j) {
    z <- d7_pool(vapply(S,function(x)x$L[j],0))
    A <- Reduce("+",Map(function(y,w)y$H[[j]]$A*w,rows,z$w))
    P <- d7_tab(a$K+1,A,a$H)
    stopifnot(abs(sum(A)-1)<1e-9)
    cat("POOL",a$id,arm,n,d6_times[j],z$L,"P",P,"A",A,"\n")
    list(L=z$L,P=P,A=A)
  })
  est <- d10_summary(a,R,pooled,ker)
  truth <- d10_summary(a,R,R,ker)
  truth$obs <- R[[8]]$obs
  err <- d10_diff(est,truth)
  spread <- apply(combn(4,2,function(i)d10_diff(S[[i[1]]],S[[i[2]]])),1,max)
  V <- do.call(rbind,lapply(rows,"[[","V"))
  worst <- apply(V,2,min)
  hi <- c("topFounder","topPopulation","topRegion","largest","pop","integration","top")
  worst[hi] <- apply(V[,hi],2,max)
  se <- max(apply(vapply(S,function(x)c(x$obs[,4:5]),numeric(2*a$d)),1,sd))/2
  L <- vapply(S,"[[",0,"logF"); z <- exp(L-max(L))
  m <- c(worst,Qmcse=se,Lmcse=sd(z)/mean(z)/2,terminal=abs(est$logF-truth$logF))
  list(est=est,err=err,spread=spread,metrics=m,eligible=sum(vapply(rows,"[[",TRUE,"ok")),
       old=sum(vapply(rows,"[[",TRUE,"old")),ancestry=sum(vapply(rows,"[[",TRUE,"ancestry")),
       missed=any(vapply(S,"[[",TRUE,"missed")),ce=do.call(rbind,lapply(rows,"[[","ce")),
       A=do.call(rbind,lapply(rows,"[[","A")),cpu=d4_clock()-begin)
}
d10_loss <- function(h,base,q,id,arm,n) {
  if(is.null(base))return(c(lost=Inf,weakLoss=Inf,improved=0))
  ix <- h$A>=.01|base$A>=.01|matrix(q$A>=.01,4,length(q$A),byrow=TRUE)
  drop <- ix & base$ce>=50 & h$ce<50
  weak <- ix & base$ce<50 & h$ce<.8*base$ce
  improve <- ix & base$ce<50 & h$ce>=50
  if(any(drop|weak|improve)) {
    hits <- which(drop|weak|improve,arr.ind=TRUE)
    cat("TRADE",id,arm,n,c(t(cbind(hits[,1],hits[,2]-1,base$ce[hits],h$ce[hits]))),"\n")
  }
  c(lost=sum(drop),weakLoss=sum(weak),improved=sum(improve))
}
d10_compare <- function(a) {
  start <- d4_clock()
  a <- d10_fit(a); setup <- d4_clock()-start
  R <- tail(d10_refs(a),8)
  tr <- d10_train(a)
  price <- setup+c(rep(tr$full,8),0)+tr$extra*c(0,1,1,1,1,1,1,1,0)
  cat("FROZEN",a$id,price,digest::digest(list(a,tr$grid,tr$mass,tr$pick,tr$alloc),
      algo="sha256"),"\n")
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0,
             regional=.01,assignment=.01)
  previous <- vector("list",8); active <- 0:7; streak <- integer(8); data <- list()
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    current <- vector("list",9)
    for(arm in c(active,8)) {
      h <- d10_scored(a,tr,R,arm,n,if(a$held)"reserved" else "main")
      price[arm+1] <- price[arm+1]+h$cpu
      current[[arm+1]] <- h
    }
    nextset <- integer()
    for(arm in active) {
      j <- arm+1; h <- current[[j]]
      delta <- if(n==256)limit+Inf else d10_diff(h$est,previous[[j]])
      ais <- d10_diff(h$est,current[[9]]$est)
      gate <- pmax(h$err,h$spread,delta,ais)
      trade <- d10_loss(h,current[[1]],R[[8]],a$id,arm,n)
      basic <- h$old==4 && !h$missed && all(gate[-9]<=limit[-9])
      ok <- basic && h$eligible==4 && gate[9]<=limit[9] && trade[1]==0
      streak[j] <- if(ok)streak[j]+1L else 0L
      if(n<4096 || ok)nextset <- c(nextset,arm)
      previous[[j]] <- h$est
      cat("GATE",a$id,arm,n,h$eligible,basic,ok,streak[j],"trade",trade,
         "worst",gate,"CPU",price[j],"\n")
      cols <- function(key,val)as.list(setNames(val,paste0(key,names(limit))))
      data[[length(data)+1]] <- data.frame(id=a$id,arm,n,eligible=h$eligible,old=h$old,
        ancestry=h$ancestry,basic=basic,streak=streak[j],pass=streak[j]>=2,missed=h$missed,
        cpu=price[j],aiscpu=price[9],as.list(trade),as.list(h$metrics),
        cols("truth_",h$err),cols("spread_",h$spread),cols("change_",delta),
        cols("ais_",ais),row.names=NULL)
    }
    if(n==4096 && !0%in%nextset)nextset <- integer()
    active <- nextset
  }
  df <- do.call(rbind,data)
  budget <- df$cpu[df$n==4096&df$arm==0]
  for(i in 0:7) {
    ix <- df$arm==i&df$cpu<=budget
    cat("MATCH",a$id,i,budget,if(any(ix))max(df$n[ix]) else 0,"\n")
  }
  df
}
d10_driver <- function(held=FALSE) {
  data <- do.call(rbind,lapply(d10_cases(held),d10_compare))
  d8_write(data,"results.tsv")
  cat("COMPLETE",held,nrow(data),sum(data$pass),"\n")
  kn_run2_assert_guard()
}
