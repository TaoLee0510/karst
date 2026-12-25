# Reuse the frozen N10 evaluator. Only its particle generator is rebound,
# in a local environment specific to this call.
d11_score <- function(a,tr,R,arm,n,phase,choice) {
  begin <- d4_clock()
  setting <- list(A=if(arm%in%c(1,4,5,7))choice$A else 0,
        B=if(arm%in%c(2,4,6,7))choice$B else "B0",
        C=if(arm%in%c(3,5,6,7))choice$C else 0)
  estimate <- d10_scored
  run <- function(a,tr,phase,arm,n,r,A,B,C)
    d11_stream(a,tr,phase,arm,n,r,setting$A,setting$B,setting$C)
  environment(estimate) <- list2env(list(d10_stream=run),parent=environment(estimate))
  h <- estimate(a,tr,R,arm,n,phase)
  masses <- h$est$p[seq_len(a$H)+7*(length(h$est$p)/8)]
  stopifnot(max(abs(masses-d7_tab(a$K+1,tail(exp(h$est$alloc-h$est$logF),a$nc),a$H)))<1e-9)
  J <- lapply(1:4,function(r) {
    A <- h$A[r,]; P <- d7_tab(a$K+1,A,a$H)
    H <- list(P=P,A=A)
    raw <- d9_law(tr$ker,A)
    monitored <- d11_screened(A,h$ce[r,],d9_parts(tr$ker,raw)*A/.025)
    v <- d11_fixed(a,H,R[[8]]$P,tr$ker)
    w <- d11_fixed(a,H,masses,tr$ker)
    cat("SHAPE",a$id,arm,n,r,"truthK",v,"pooledK",w,"\n")
    list(mask=monitored,ref=v,pooled=w)
  })
  h$union <- Reduce("|",lapply(J,"[[","mask"))
  h$fixed <- d11_range(do.call(rbind,lapply(J,"[[","ref")))
  h$pooled <- d11_range(do.call(rbind,lapply(J,"[[","pooled")))
  h$shape <- max(h$fixed,h$pooled)
  h$cpu <- d4_clock()-begin
  h
}
d11_union <- function(a,tr,R,current) {
  ref <- R[[8]]
  fixed <- d11_screened(ref$A,rep(Inf,a$nc),d9_parts(tr$ker,ref$obs)*ref$A/.025)
  Reduce("|",lapply(Filter(Negate(is.null),current),"[[","union"),init=tr$pick|fixed)
}
d11_loss <- function(h,base,union,id,arm,n) {
  keep <- matrix(union,4,length(union),byrow=TRUE)
  loss <- keep & base$ce>=50 & h$ce<50
  weak <- keep & base$ce<50 & h$ce<.8*base$ce
  gain <- keep & base$ce<50 & h$ce>=50
  if(any(loss|weak|gain)) {
    ix <- which(loss|weak|gain,arr.ind=TRUE)
    cat("BILATERAL",id,arm,n,c(t(cbind(ix[,1],ix[,2]-1,base$ce[ix],h$ce[ix]))),"\n")
  }
  c(lost=sum(loss),weakLoss=sum(weak),improved=sum(gain))
}
d11_compare <- function(a,choice) {
  start <- d4_clock()
  a <- d10_fit(a); setup <- d4_clock()-start
  R <- tail(d10_refs(a),8)
  tr <- d11_train(a)
  price <- setup+c(rep(tr$full,8),0)+tr$extra*c(0,1,1,1,1,1,1,1,0)
  cat("FROZEN",a$id,price,digest::digest(list(a,tr$grid,tr$mass,tr$pick,tr$alloc,
      tr$cov,tr$eff,tr$danger,choice),algo="sha256"),"\n")
  limit <- c(logF=.005,mass=.01,mu=.01,positive=.01,endpoints=.01,flip=0,rank=0,
             regional=.01,assignment=.01)
  previous <- vector("list",8); active <- 0:7; streak <- integer(8); data <- list()
  for(n in c(256,1024,4096,16384)) {
    if(!length(active))break
    current <- vector("list",9)
    for(arm in c(active,8)) {
      h <- d11_score(a,tr,R,arm,n,if(a$held)"reserved" else "main",choice)
      price[arm+1] <- price[arm+1]+h$cpu
      current[[arm+1]] <- h
    }
    union <- d11_union(a,tr,R,current[1:8])
    cat("UNION",a$id,n,which(union)-1,"\n")
    nextset <- integer()
    for(arm in active) {
      j <- arm+1; h <- current[[j]]
      delta <- if(n==256)limit+Inf else d10_diff(h$est,previous[[j]])
      ais <- d10_diff(h$est,current[[9]]$est)
      gate <- pmax(h$err,h$spread,delta,ais)
      prior <- d10_loss(h,current[[1]],R[[8]],a$id,arm,n)
      trade <- d11_loss(h,current[[1]],union,a$id,arm,n)
      basic <- h$old==4 && !h$missed && all(gate[-9]<=limit[-9])
      ok <- basic && h$eligible==4 && gate[9]<=limit[9] && all(trade[1:2]==0) && h$shape<=.01
      streak[j] <- if(ok)streak[j]+1L else 0L
      if(n<4096 || ok)nextset <- c(nextset,arm)
      previous[[j]] <- h$est
      extended <- max(abs(tail(h$est$alloc,a$nc)[union]-(R[[8]]$L+log(R[[8]]$A[union]))))
      cat("GATE",a$id,arm,n,h$eligible,basic,ok,streak[j],"trade",trade,
         "worst",gate,"shape",h$shape,"CPU",price[j],"\n")
      cols <- function(key,val)as.list(setNames(val,paste0(key,names(limit))))
      data[[length(data)+1]] <- data.frame(id=a$id,arm,n,eligible=h$eligible,old=h$old,
        ancestry=h$ancestry,basic=basic,streak=streak[j],pass=streak[j]>=2,missed=h$missed,
        cpu=price[j],aiscpu=price[9],as.list(trade),as.list(h$metrics),
        cols("truth_",h$err),cols("spread_",h$spread),cols("change_",delta),
        cols("ais_",ais),shape=h$shape,shapeTruth=h$fixed,shapePooled=h$pooled,
        unionSize=sum(union),unionCE=min(h$ce[,union]),unionLogZ=extended,
        massLost=prior[1],massWeakLoss=prior[2],massImproved=prior[3],row.names=NULL)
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
d11_driver <- function(held,choice) {
  cat("CHOICE",choice$A,choice$B,choice$C,"\n")
  data <- do.call(rbind,lapply(d11_cases(held),d11_compare,choice=choice))
  d8_write(data,"results.tsv")
  cat("COMPLETE",held,nrow(data),sum(data$pass),"\n")
  kn_run2_assert_guard()
}
