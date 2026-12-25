# N7 artificial sparse kernels. Label restrictions are part of the proposal.
s7_transport<-function(B,V,t,tn,k,j){
 n<-ncol(V$X);jj<-rep(j,n);ind<-cbind(jj,seq_len(n))
 q<-s6_proposal(B,V$X,V$Z,jj,tn)
 E<-V$E;b<-V$b;old<-b[ind]
 forced<-k>0 & (k<4 | colSums(b)-old<3)
 b[ind]<-d<-ifelse(forced,old,runif(n)<q$p)
 def<-runif(n)<.05
 mu<-ifelse(def,0,ifelse(d,q$m1,q$m0))
 sd<-ifelse(def,ifelse(d,q$w,q$s),ifelse(d,q$h1,q$h0))
 E[ind]<-v<-rnorm(n,mu,sd)
 Y<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,b)
 qr<-s6_proposal(B,Y$X,Y$Z,jj,t)
 f<-n5_qlog(q,d,v)-forced*log(ifelse(d,q$p,1-q$p))
 r<-n5_qlog(qr,old,V$E[ind])-forced*log(ifelse(old,qr$p,1-qr$p))
 a<-tn*Y$L-t*V$L+s6_prior(Y)-s6_prior(V)+r-f
 stopifnot(all(is.finite(a)),all(k==0|s6_k(b)==k))
 list(Y=Y,f=f,r=r,logA=a)
}
s7_index<-function(w,kind){
 n<-length(w);u<-sample.int(n);p<-w[u]/sum(w)
 if(kind==0){
   return(u[findInterval(((0:(n-1L))+runif(1))/n,cumsum(p)/sum(p))+1L])
 }
 base<-if(kind==2)floor(n*p) else rep(0,n)
 d<-as.integer(n-sum(base));out<-rep(u,base)
 if(d){
   q<-cumsum(p*n-base)
   out<-c(out,u[findInterval((0:(d-1L)+runif(d))/d,q/q[n])+1L])
 }
 stopifnot(length(out)==n,!anyNA(out))
 out
}
s7_anc<-function(w,id){
 if(length(w)==0||sum(w)<=0)return(c(0,0,0,0))
 p<-rowsum(w,id,reorder=FALSE)[,1];p<-p/sum(p)
 c(sum(w),sum(p>0),1/sum(p^2),max(p))
}
s7_trace<-function(key,step,t,V,id,lid,w,when,detail){
 z<-s7_anc(w,id)
 L<-vapply(lid,function(x)if(is.null(x))rep(NA_real_,3) else s7_anc(w,x)[2:4],numeric(3))
 cat("ROOT7",key,step,t,when,1/sum(w*w),z,L,"\n")
 if(detail){
   for(v in c("count","band")){
     h<-if(v=="count")s6_k(V$b) else n4_band(V$Z)
     a<-vapply(1:4,function(j){ii<-h==j;s7_anc(w[ii],id[ii])},numeric(4))
     cat("GROUP7",key,step,t,when,v,a,"\n")
   }
 }
}
s7_DP<-function(R){
 n<-ncol(R);m<-nrow(R);P<-matrix(0,m+1L,n);P[1,]<-1
 for(j in 1:m){
   p<-rep(R[j,],each=j);u<-P[1:j,,drop=FALSE]
   P[1:j,]<-u*(1-p)
   P[1+1:j,]<-P[1+1:j,,drop=FALSE]+u*p
 }
 stopifnot(max(abs(colSums(P)-1))<1e-9,min(P)>=0)
 P
}
s7_K<-function(P)rbind(P[1:3,,drop=FALSE],colSums(P[-(1:3),,drop=FALSE]))
s7_checkpoint<-function(B,V,w){
 r<-n4_resp(B,V$X,V$Z)
 K<-s7_K(s7_DP(r))
 c(s6_catmass(w,V),c(K%*%w),c(r%*%w))
}
s7_thresh<-function(t,mode){
 c(.80,.90,if(t<.25).8 else if(t<.75).95 else .98,if(t<.25).90 else if(t<.75).98 else .99)[mode+1L]
}
s7_step<-function(lw,L,t,g,target){
  if(nrow(g)==1 && target==.8)return(n4_step(lw,L,t))
  ok<-function(u){
    h<-s6_norm(lw+u*L,g)$inc
    all(2*h-s6_norm(lw+2*u*L,g)$inc>=log(target))
  }
  lo<-0;hi<-1-t
  if(ok(hi))return(hi)
  for(j in 1:55){
    m<-(lo+hi)*.5
    if(ok(m))lo<-m else hi<-m
    if(lo>0&&hi-lo<1e-7*lo)break
  }
  stopifnot(t+lo>t)
  lo
}
s7_path<-function(B,arm,n,key,J=1L,mode=0L,reps=1L,method=0L,threshold=.5,stress=FALSE){
  bl<-3L;dl<-3L
  tm<-clock_n2()
  seedkey<-if(stress)"main:12_B1:3:1024:1:2:3:3" else key
  seed<-km_seed(paste("N6",seedkey,sep="|"));set.seed(seed)
  a<-switch(as.character(arm),"0"=2L,"6"=5L,"7"=6L,3L)
  ais<-a==6; transport<-a==5; d3<-arm==5
  checkpoints<-list();lid<-vector("list",3L)
  g<-s6_groups(B,a);m<-n/nrow(g)
  k<-rep(g$k,each=m);h<-rep(g$h,each=m)
  V<-s6_startall(B,g,n,seedkey);set.seed(seed)
  stops<-c(.10,.25,.50,.75,.90,.95,.99,1)
  grid<-sort(unique(c(.0001,.0005,.0025,.01,.025,.05,stops)))
  lw<-rep(-log(m),n);le<-log(g$m);t<-0;step<-0L
  miness<-n;top<-0;id<-seq_len(n)
  last<-ever<-rep(FALSE,n);start<-s6_sign(V);first<-NA_real_
  nexit<-nreturn<-early<-total<-0; massIn<-massOut<-0
  while(t<1){
    step<-step+1L;stopifnot(step<=420L)
    tn<-if(ais||transport)grid[step] else min(t+s7_step(lw,V$L,t,g,s7_thresh(t,mode)),min(stops[stops>t]))
    stopifnot(tn>t)
    pre<-s6_w(lw,le,g)
    before<-s6_sign(V)
    if(transport){
      jj<-if(dl==3)1L+(step-1L)%%B$n else 1L
      j<-rep(jj,n);ids<-if(dl==2)list(j,B$pair[j]) else list(j)
      v<-s6_local(B,V,t,tn,ids)
      inc<-v$logA;V<-v$Y
    }else if(d3){
      jj<-1L+(step-1L)%%B$n
      v<-s7_transport(B,V,t,tn,k,jj)
      inc<-v$logA;V<-v$Y
    }else inc<-(tn-t)*V$L
    norm<-s6_norm(lw+inc,g);oldle<-n4_lse(le)
    cess<-min(exp(pmin(0,2*norm$inc-s6_norm(lw+2*inc,g)$inc)))
    le<-le+norm$inc;lw<-norm$lw
    w<-s6_w(lw,le,g)
    ess<-1/sum(w*w);miness<-min(miness,ess);top<-max(top,max(w))
    es<-1/colSums(matrix(exp(2*lw),m));reset<-es<threshold*m & tn<1 & !ais
    # Weight of particles that changed after the previous weight update.
    mi<-sum(pre[last]);mo<-sum(w[last]);massIn<-massIn+mi;massOut<-massOut+mo
    ix<-seq_len(n)
    for(r in which(reset)){
      l<-(r-1L)*m+seq_len(m)
      ix[l]<-l[s7_index(exp(lw[l]),method)]
      lw[l]<- -log(m)
    }
    retained<-if(any(last))length(intersect(ix,which(last)))/sum(last) else NA_real_
    if(tn%in%c(.25,.50,.75))lid[[match(tn,c(.25,.5,.75))]]<-seq_len(n)
    s7_trace(key,step,tn,V,id,lid,w,"pre",TRUE)
    anc<-n4_ancestral(w,id)
    cat("PATH6",key,step,t,tn,n4_lse(le)-oldle,n4_lse(le),cess,ess,max(w),anc,min(es),sum(reset),sum(last),mi,mo,retained,"\n")
    if(tn%in%stops)cat("MASSIN6",key,tn,s6_catmass(w,V),"\n")
    if(transport||d3){
      tr<-colSums(s6_sign(V)!=before)>0
      cat("PRETRANSPORT6",key,step,tn,sum(tr),sum(pre[tr]),sum(w[tr]),length(intersect(ix,which(tr))),"\n")
    }
    for(r in 1:nrow(g)){
      sub<-(r-1L)*m+seq_len(m)
      u<-exp(lw[sub])
      cat("CELLANC6",key,step,r,es[r],n4_ancestral(u,id[ix[sub]]),le[r],reset[r],"\n")
    }
    if(any(reset)){
      V<-s6_sub(V,ix);before<-before[,ix,drop=FALSE];id<-id[ix]
      lid<-lapply(lid,function(l)if(is.null(l))NULL else l[ix])
      start<-start[,ix,drop=FALSE];ever<-ever[ix]
      w<-s6_w(lw,le,g)
    }
    s7_trace(key,step,tn,V,id,lid,w,"post",TRUE)
    t<-tn
    actions<-c("shared",if(!B$fixed&&B$ref!=1)"scale",if(a==1)"prior" else "one",
               if(a!=1&&bl>=2)"pair",if(a%in%3:4)"swap",
               if(a!=1&&bl>=3&&length(B$A)>1&&t%in%stops)"bank")
    # D changes precede this increment. Separate them from ordinary post-weight moves.
    now<-s6_sign(V)
    if(transport||d3)cat("TRANSPORT6",key,step,t,sum(colSums(now!=before)>0),"\n")
    changed<-rep(FALSE,n);away<-colSums(now!=start)>0
    ever<-ever|away
    for(act in rep(actions,if(t>=.25&&t<1)reps else 1L)){
      z<-s6_update(B,V,t,act,k,h,key,w)
      nlabel<-sum(colSums(z$V$b!=V$b)>0)
      V<-z$V;post<-s6_sign(V)
      nz<-colSums(now!=post);ch<-nz>0
      back<-ever&colSums(post!=start)==0&ch
      cat("MOVE6",key,step,t,act,n,z$n,sum(ch),sum(nz>1),sum(post&!now),sum(now&!post),sum(w[ch]),sum(back),z$veto,nlabel,"\n")
      nreturn<-nreturn+sum(back);ever<-ever|ch;changed<-changed|ch;now<-post
      total<-total+sum(ch);if(t<1)early<-early+sum(ch)
    }
    if(any(changed)&&is.na(first))first<-t
    last<-changed
    if(any(k))stopifnot(all(k==s6_k(V$b)))
    if(any(h))stopifnot(all(h==n4_band(V$Z)))
    if(t%in%stops){
      r<-c(n4_lse(le),s7_checkpoint(B,V,w))
      checkpoints[[length(checkpoints)+1L]]<-r
      cat("CHECK7",key,t,r,"\n")
    }
  }
  F<-n4_fx(B,V$X)
  cat("STRATA6",key,le,"\n")
  cat("METER6",key,seed,step,first,total,early,nreturn,massIn,massOut,miness,top,clock_n2()-tm,"\n")
  list(X=V$X,z=V$Z,b=V$b,F=F,C=do.call(cbind,checkpoints),w=w,id=id,logE=n4_lse(le),ess=1/sum(w^2),top=max(w),anc=n4_ancestral(w,id),key=key,seed=seed)
}
s7_draw<-function(B,arm,n,i,phase="main",J=if(arm%in%3:5)4L else 1L,mode=if(arm%in%2:5)2L else 0L,reps=if(arm%in%2:5)3L else 1L,method=if(arm%in%3:5)2L else 0L,threshold=.5,stress=FALSE){
 stopifnot(arm!=4,n%%J==0)
 key<-paste(phase,B$key,arm,n,i,sep=":")
 D<-lapply(1:J,function(j)s7_path(B,arm,n%/%J,paste0(key,":",j),J,mode,reps,method,threshold,stress))
 W<-n4_pool(D);W$b<-do.call(cbind,lapply(D,"[[","b"))
 p<-exp(vapply(D,"[[",0,"logE")-W$logE)/J
 stopifnot(abs(sum(p)-1)<1e-8)
 W$key<-key;W$island<-p
 W$C<-sapply(1:8,function(j){
    M<-do.call(cbind,lapply(D,function(u)u$C[,j]))
    z<-n4_lse(M[1,])
    c(z-log(J),M[-1,,drop=FALSE]%*%exp(M[1,]-z))
 })
 stopifnot(abs(W$C[1,8]-W$logE)<1e-8)
 cat("ISLAND7",key,J,1/sum(p*p),max(p),s7_anc(W$w,W$id),p,"\n")
 W
}
