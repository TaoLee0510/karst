# Restricted B1 regions, full model reference and independent streams.
e8_stops<-c(.10,.25,.5,.75,.9,.95,.99,1)
e8_grid<-function(B){
 g<-s6_groups(B,if(B$fixed)3L else 4L)
 g$num<-g$k+4L*(if(B$fixed)n4_band(matrix(B$z,3))-1L else g$h-1L)
 g
}
e8_pack<-function(V){
 out<-lapply(seq_len(6),function(i)do.call(if(i<5)cbind else c,lapply(V,"[[",i)))
 names(out)<-c("X","Z","E","b","q","L")
 out
}
e8_log<-function(x){h<-n4_lse(x);list(lw=x-h,l=h)}
e8_delta<-function(lw,L,start,stop,target){
 f<-function(x)2*n4_lse(lw+x*L)-n4_lse(lw+2*x*L)>=log(target)
 if(f(stop-start))return(stop)
 lo<-0;hi<-stop-start
 for(i in 1:62){
   v<-(hi+lo)*.5
   if(f(v))lo<-v else hi<-v
   if(lo>0&&hi-lo<1e-6*lo)break
 }
 stopifnot(lo>0,start+lo>start)
 start+lo
}
# Single-site prior refresh or a pilot-targeted symmetric swap.
# The separate pCN step preserves the standardized residual prior.
e8_refresh<-function(B,V,t,k,focus=NULL){
 n<-ncol(V$X);old<-V$b
 u<-V$E/s6_sd(V$Z,old)
 b<-old
 if(is.null(focus)){
   jj<-sample.int(B$n,n,TRUE);at<-cbind(jj,1:n)
   b[at]<-runif(n)<.05
   u[at]<-rnorm(n)
 }else{
   # Fixed site choice and symmetric ordered swap with a uniform partner.
   j<-sample.int(B$n,n,TRUE,focus);i<-sample.int(B$n,n,TRUE)
   a<-cbind(i,1:n);l<-cbind(j,1:n)
   b[a]<-old[l];b[l]<-old[a]
   u[a]<-rnorm(n);u[l]<-rnorm(n)
 }
 # Apply count rejection after the normalized unrestricted proposal.
 Y<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,u*s6_sd(V$Z,b),b)
 accept<-log(runif(n))<pmin(0,t*(Y$L-V$L))&s6_k(Y$b)==k
 list(V=s6_merge(V,Y,accept),n=sum(accept),ok=accept)
}
e8_pcn<-function(B,V,t){
 n<-ncol(V$X)
 # State-independent scale mixture preserves the standardized prior.
 a<-rep(sample(c(.06,.25,.7,1),n,TRUE),each=B$n)
 E<-V$E*sqrt(1-a*a)+s6_sd(V$Z,V$b)*a*rnorm(B$n*n)
 Y<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,V$b)
 ok<-log(runif(n))<pmin(0,t*(Y$L-V$L))
 list(V=s6_merge(V,Y,ok),n=sum(ok))
}
e8_step<-function(B,V,tt,k,h,sweeps,focus){
 # Only active cells are supplied. t is a per-particle temperature.
 n<-length(k);p<-0L;q<-0L;nf<-0L;acc<-0L
 for(s in seq_len(max(sweeps))){
   use<-sweeps>=s;v<-V
   v<-s6_update(B,v,tt,"shared",k,h,"silent",rep(1/n,n))$V
   if(!B$fixed)v<-s6_update(B,v,tt,"scale",k,h,"silent",rep(1/n,n))$V
   v<-e8_refresh(B,v,tt,k)$V
   v<-e8_pcn(B,v,tt)$V
   v<-s6_update(B,v,tt,"swap",k,h,"silent",rep(1/n,n))$V
   if(!is.null(focus)){
     z<-e8_refresh(B,v,tt,k,focus)
     nf<-nf+sum(use);acc<-acc+sum(z$ok & use)
     v<-z$V
   }
   V<-s6_merge(V,v,use)
 }
 list(V=V,n=nf,acc=acc)
}
e8_put<-function(V,X,idx){
 for(i in 1:4)V[[i]][,idx]<-X[[i]]
 for(i in 5:6)V[[i]][idx]<-X[[i]]
 V
}
e8_path<-function(B,counts,key,grid=NULL,cess=.9,reps=1L,focus=NULL,ais=FALSE,detail=FALSE){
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
 ts<-lapply(ix,function(x)0);init<-seq_len(n);val<-list()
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
  val[[length(val)+1L]]<-c(n4_lse(le),s7_checkpoint(B,V,w),le)
 }
 cat("PATH8",key,seed,n,targeted,accepted,up,down,clock_n2()-tm,"\n")
 W<-list(X=V$X,z=V$Z,F=n4_fx(B,V$X),b=V$b,id=id,w=w,logE=n4_lse(le),key=key)
 list(W=W,le=le,t=ts,L=L,ess=fees,steps=steps,reset=resets,cess=mm,cp=do.call(cbind,val),cost=clock_n2()-tm)
}
