# Instrument N8-6 from its original keys. Only read conditional checkpoint probabilities.
s9_original<-function(B,counts,key,grid=NULL,cess=.9,reps=1L,focus=NULL,ais=FALSE,detail=FALSE){
 seed<-km_seed(paste("N8",key,sep="|"));set.seed(seed)
 tm<-clock_n2();g<-e8_grid(B);m<-nrow(g);n<-sum(counts)
 stopifnot(length(counts)==m,min(counts)>=2,all(counts==floor(counts)),!ais||!is.null(grid))
 reps<-rep_len(reps,m);cess<-rep_len(cess,m)
 ix<-split(seq_len(n),rep(seq_len(m),counts))
 k<-rep(g$k,counts);h<-rep(g$h,counts)
 V<-e8_pack(lapply(1:m,function(j)s6_start(B,counts[j],g$k[j],g$h[j])))
 lw<- -log(rep(counts,counts));le<-log(g$m);id<-seq_len(n)
 t<-numeric(m);steps<-resets<-integer(m)
 L<-lapply(ix,function(x)list(list(L=V$L[x],w=exp(lw[x]))))
 ts<-lapply(ix,function(x)0);init<-seq_len(n);val<-extra<-list()
 mm<-rep(1,m);fees<-as.numeric(counts);previous<-list()
 targeted<-accepted<-up<-down<-0
 for(stop in e8_stops){
  while(any(t<stop)){
    active<-which(t<stop);pick<-init;delta<-numeric(m);pre<-s6_sign(V)
    for(j in active){
      x<-ix[[j]];steps[j]<-steps[j]+1L;stopifnot(steps[j]<=800)
      a<-if(is.null(grid))e8_delta(lw[x],V$L[x],t[j],stop,cess[j]) else grid[[j]][steps[j]+1L]
      stopifnot(a>t[j],a<=stop)
      delta[j]<-a-t[j];t[j]<-a
      p<-lw[x]+delta[j]*V$L[x];v<-e8_log(p)
      cs<-min(1,exp(2*v$l-n4_lse(lw[x]+2*delta[j]*V$L[x])))
      mm[j]<-min(mm[j],cs);le[j]<-le[j]+v$l;lw[x]<-v$lw
      w<-exp(lw[x]);ne<-1/sum(w^2)
      an<-s7_anc(w,id[x]);fees[j]<-min(fees[j],an[3])
      reset<- !ais&&ne<.5*length(x)&&a<1
      if(reset){
        pick[x]<-x[s7_index(w,2L)];lw[x]<- -log(length(x));resets[j]<-resets[j]+1L
      }
      if(detail)cat("INC8",key,j,steps[j],a,cs,v$l,le[j],ne,an[3:4],as.integer(reset),"\n")
      ts[[j]]<-c(ts[[j]],a)
    }
    if(any(pick!=init)){V<-s6_sub(V,pick);id<-id[pick];pre<-pre[,pick,drop=FALSE]}
    v<-unlist(ix[active],use.names=FALSE);idx<-rep(active,counts[active])
    z<-e8_step(B,s6_sub(V,v),t[idx],k[v],h[v],reps[idx],focus)
    targeted<-targeted+z$n;accepted<-accepted+z$acc
    V<-e8_put(V,z$V,v)
    post<-s6_sign(V);up<-up+sum(!pre&post);down<-down+sum(pre&!post)
    for(j in active){
      x<-ix[[j]];L[[j]][[steps[j]+1L]]<-list(L=V$L[x],w=exp(lw[x]))
    }
  }
  # Synchronized checkpoints allow the original corrected N6 proposals.
  for(move in c("one","pair",if(length(B$A)>1)"bank")){
    z<-s6_update(B,V,stop,move,k,h,key,exp(lw+rep(le-n4_lse(le),counts)))
    V<-z$V
    if(detail)cat("KERNEL8",key,stop,move,n,z$n,z$veto,"\n")
  }
  stopifnot(all(s6_k(V$b)==k),B$fixed||all(n4_band(V$Z)==h))
  for(j in 1:m)L[[j]][[steps[j]+1L]]$L<-V$L[ix[[j]]]
  w<-exp(lw+rep(le-n4_lse(le),counts))
  stopifnot(abs(sum(w)-1)<1e-7)
  R<-n4_resp(B,V$X,V$Z)
  extra[[length(extra)+1L]]<-t(rowsum(t(rbind(V$b,s7_K(s7_DP(R)),R))*exp(lw),rep(seq_len(m),counts),reorder=FALSE))
  val[[length(val)+1L]]<-c(n4_lse(le),s7_checkpoint(B,V,w),le)
 }
 cat("PATH8",key,seed,n,targeted,accepted,up,down,clock_n2()-tm,"\n")
 W<-list(X=V$X,z=V$Z,F=n4_fx(B,V$X),b=V$b,id=id,w=w,logE=n4_lse(le),key=key)
 list(W=W,extra=extra,le=le,t=ts,L=L,ess=fees,steps=steps,reset=resets,cess=mm,cp=do.call(cbind,val),cost=clock_n2()-tm)
}

s9_anchor<-function(B,P,n,i,ph){
 key<-paste(ph,B$key,6,n,i,sep=":")
 counts<-e8_allocate(P,n,"joint")
 H<-lapply(1:2,function(j)s9_original(B,counts,paste(key,j,sep=":"),grid=P$grid,reps=P$reps,focus=P$focus))
 W<-s7_join(lapply(H,"[[","W"))
 g<-e8_grid(B);m<-nrow(g);d<-B$n
 W$cp<-lapply(1:8,function(s){
   le<-lapply(H,function(a)a$cp[29+2*d+seq_len(m),s])
   total<-mapply(function(x,y)n4_lse(c(x,y)),le[[1]],le[[2]])
   Q<-Reduce("+",lapply(1:2,function(j)sweep(H[[j]]$extra[[s]],2,exp(le[[j]]-total),"*")))
   list(L=as.numeric(total-log(2)),Q=Q)
 })
 W$J<-W$G<-e8_regions(B,W);W$sub<-rep(list(numeric()),m)
 W$pop<-rep(1:2,each=n%/%2L)
 W$base<-W$w/exp(W$cp[[8]]$L[W$J]-W$logE)
 W$key<-key
 W
}
