# Paired empirical and integrated summaries on identical weighted particles.
n5_stat<-function(B,V){
  b<-n4_band(V$z);w<-V$w
  p<-vapply(1:4,function(i)sum(w[b==i]),0)
  comp<-vapply(1:4,function(i)if(p[i]>=.01)p[i]^2/sum(w[b==i]^2) else Inf,0)
  main<-c(V$logE,1/sum(w^2),max(w),n4_ancestral(w,V$id),p)
  f<-n4_vec(w,V$F)
  if(B$k=="D2")f[c(1,2,6,7,11,12)]<-NA_real_
  if(B$k=="B1"){
    W<-n4_resp(B,V$X,V$z);pm<-c(W%*%w)
    T<-cbind(t(W),t(1-W))*w
    cx<-colSums(T)^2/colSums(T^2)
    comp<-c(comp,cx[colSums(T)>=.01])
    broad<-pm
  }else broad<-numeric()
  list(v=c(main,f),ce=min(comp),broad=broad)
}
n5_assess<-function(B,n,a,M,prev,comp){
  spread<-function(x)if(all(is.na(x)))NA_real_ else diff(range(x))
  v<-apply(M[,1:4],1,spread)
  if(!is.null(prev))v<-pmax(v,abs(M[,5]-prev))
  ix<-c(10,15,20)
  metrics<-c(v[1],max(v[6:9]),max(v[ix]),max(v[ix+2]),max(v[c(ix+3,ix+4)]))
  ok<-M[2,1:4]>=max(100,n*.05)&M[3,1:4]<=.01
  pass<-all(ok)&&min(comp[1:4])>=50&&!anyNA(metrics)&&all(metrics<=c(.005,.01,.01,.01,.01))
  cat("GATE5",B$key,a,n,sum(ok),min(comp[1:4]),metrics,pass,"\n")
  pass
}
n5_series<-function(B){
  time<-clock_n2();B<-n4_pairs(n4_search(B,FALSE))
  if(B$k=="B1")B$mask<-n5_mask(B,B$A)
  setup<-B$total+clock_n2()-time
  active<-c(0L,2L,4L,5L)
  previous<-vector("list",6L);cost<-rep(setup,6L)
  for(n in c(256L,1024L,4096L,16384L)){
    qualified<-logical(6)
    for(a in active){
      tic<-clock_n2()
      D<-lapply(1:4,function(i)if(a==0)n4_smc(B,n,4L,i) else n5_smc(B,n,a,i))
      W<-n4_pool(D)
      S<-lapply(c(D,list(W)),function(x)n5_stat(B,x))
      empirical<-do.call(cbind,lapply(S,"[[","v"))
      ce<-vapply(S,"[[",0,"ce")
      seeds<-vapply(D,"[[",0,"seed")
      for(i in 1:5)if(B$k=="B1")cat("BROAD5",B$key,a,n,i,S[[i]]$broad,"\n")
      sampleT<-clock_n2()-tic
      Q<-n5_join(B,D);rb<-rbind(empirical[1:9,],Q$M)
      cat("PAIR5",B$key,a,n,n1_hash(list(W$F,W$w,W$z)),seeds,Q$evals,Q$cpu,sampleT,"\n")
      for(b in if(a<4)c(a,a+1L) else a){
        raw<-b%in%c(0,2)
        M<-if(raw)empirical else rb
        cost[b+1L]<-cost[b+1L]+sampleT+if(raw)0 else Q$cpu
        for(i in 1:5)cat("EST5",B$key,b,n,i,if(i==5)0 else seeds[i],ce[i],M[,i],"\n")
        cat("COST5",B$key,b,n,setup,cost[b+1L],if(raw)0 else Q$cpu,sampleT,"\n")
        qualified[b+1]<-n5_assess(B,n,b,M,previous[[b+1]],ce)
        previous[[b+1]]<-M[,5]
      }
      cat("ENDARM",B$key,n,a,"\n")
      flush(stdout())
    }
    if(n==4096L){
      if(!all(qualified[5:6]))break
      active<-active[vapply(active,function(a)if(a<4)any(qualified[c(a+1,a+2)]) else qualified[a+1],TRUE)]
    }
  }
}

