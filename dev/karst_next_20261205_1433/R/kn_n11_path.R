s11_path<-function(B,P,D,r,key,A,F){
 frac<-switch(as.character(F),"5"=.1,"6"=.2,"7"=.3,"8"=.2,0)
 pre<-F%in%c(1:3,8);aware<-F%in%c(4,8)
 thresh<-switch(as.character(F),"1"=.25,"2"=.35,"3"=.5,"8"=.35,.5)

 seed<-km_seed(paste("N11path",key,r,sep="|"));set.seed(seed)
 u<-D$T[D$T$R>=r,,drop=FALSE]
 counts<-u$count%/%u$R+as.integer(u$count%%u$R>=r)
 if(frac>0){
    tailN<-pmax(1L,pmin(u$count-1L,floor(frac*u$count+.5)))
    counts<-as.integer(if(r==1L)u$count-tailN else tailN)
 }
 alpha<-if(frac>0)counts/u$count else rep(.5,length(counts))
 m<-nrow(u);n<-sum(counts);init<-seq_len(n)
 z<-rep(seq_len(m),counts)
 ix<-split(init,z)
 k<-u$k[z];h<-u$h[z]
 info<-list(j=u$J[z],idx=u$idx[z],keys=D$keys,restricted=any(lengths(D$keys)>0L))
 starts<-lapply(seq_len(m),function(l)c11_start(B,P,counts[l],u[l,],D,r,r==2L&&frac>0))
 V<-e8_pack(lapply(starts,"[[","V"))
 stopifnot(all(p9_child(p9_code(V$b),info$j,D$keys)==info$idx))
 lw<-unlist(lapply(starts,"[[","lw"),use.names=FALSE)
 corr<-vapply(starts,"[[",0,"l")
 le<-log(u$m)+log(2*alpha)+corr;id<-init
 for(l in seq_len(m))cat("ORIGIN11",key,r,l,u$J[l],counts[l],alpha[l],corr[l],sum(starts[[l]]$branch>0),u$tilted[l],"\n")
 first<-a11_center(B,V);last<-first;left<-rep(FALSE,n);came<-left;serial<-0L
 ts<-numeric(m);steps<-integer(m);moves<-matrix(0,3,3)
 checkpoints<-list()
 for(stop in e8_stops){
  while(any(ts<stop)){
    active<-which(ts<stop);pick<-init
    if(pre){
       # A pilot-only rule. Move at the old power before the step to a checkpoint.
       use<-active[P$hot[u$J[active]] & vapply(active,function(l)P$grid[[u$J[l]]][steps[l]+2L]==stop,TRUE)]
       if(length(use)){
          v<-unlist(ix[use],use.names=FALSE)
          inf<-info;inf$j<-info$j[v];inf$idx<-info$idx[v]
          Y<-s9_sweep(B,s6_sub(V,v),ts[z[v]],k[v],h[v],rep(1L,length(v)),P$focus,inf)
          V<-e8_put(V,Y,v)
       }
    }
    for(l in active){
      x<-ix[[l]];steps[l]<-steps[l]+1L
      a<-P$grid[[u$J[l]]][steps[l]+1L]
      stopifnot(a>ts[l],a<=stop)
      q<-e8_log(lw[x]+(a-ts[l])*V$L[x]);ts[l]<-a
      lw[x]<-q$lw;le[l]<-le[l]+q$l;w<-exp(q$lw)
      if(sum(w*w)>1/(thresh*length(x))&&a<1){
        q<-f11_reset(B,P,V,x,lw[x],id[x],aware)
        pick[x]<-x[q$pick];lw[x]<-q$lw;le[l]<-le[l]+q$l
        serial<-serial+1L
        cat("RESET11",key,r,serial,l,a,q$l,as.vector(q$stat),"\n")
      }
    }
    if(any(pick!=init)){V<-s6_sub(V,pick);id<-id[pick];first<-first[pick];last<-last[pick];left<-left[pick];came<-came[pick]}
    v<-unlist(ix[active],use.names=FALSE)
    inf<-info;inf$j<-info$j[v];inf$idx<-info$idx[v]
    nextV<-s9_sweep(B,s6_sub(V,v),ts[z[v]],k[v],h[v],P$reps[inf$j],P$focus,inf)
    V<-e8_put(V,nextV,v)
  }
  for(move in c("one","pair",if(length(B$A)>1)"bank")){
     v<-s6_update(B,V,stop,move,k,h,key,exp(lw+le[z]-n4_lse(le)))
     V<-s9_guard(V,v$V,info)
  }
  if(A>0)V<-a11_step(B,V,stop,P,info$j,A,paste0(key,"/",r))
  mode<-a11_center(B,V)
  returns<-left & mode==first & last!=first
  cat("CENTER11",key,r,stop,sum(last!=mode),sum(mode>last),sum(mode<last),sum(returns),length(unique(mode)),length(unique(id)),"\n")
  came<-came|returns;left<-left|mode!=first;last<-mode
  stopifnot(all(p9_child(p9_code(V$b),info$j,D$keys)==info$idx),all(s6_k(V$b)==k),B$fixed||all(n4_band(V$Z)==h))
  # Columns summarize the conditional law of each child, before reassembly.
  R<-n4_resp(B,V$X,V$Z);K<-s7_K(s7_DP(R))
  Q<-rbind(V$b,K,R)
  checkpoints[[length(checkpoints)+1L]]<-list(le=le,stat=t(rowsum(t(Q)*exp(lw),z,reorder=FALSE)))
 }
 cat("PATH9",key,r,seed,n,as.vector(t(moves)),"\n")
 list(V=V,cp=checkpoints,T=u,z=z,w=exp(lw),id=id,seed=seed)
}
s11_run<-function(B,P,D,key,A,F){
 for(j in unique(D$T$J)){
   x<-D$T[D$T$J==j,,drop=FALSE]
   cat("SIZE9",key,j,x$target[1],x$R[1],sum(x$count),nrow(x),x$wanted[1],"\n")
   for(i in seq_len(nrow(x)))cat("SLOT11",key,j,x$group[i],x$code[i],x$base[i],x$count[i],x$need[i],x$eff[i],x$tilted[i],"\n")
 }
 U<-lapply(1:2,function(r)s11_path(B,P,D,r,key,A,F))
 s9_join(B,P,D,U,key)
}
