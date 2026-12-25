# State-independent proposals on artificial B1 controls.
s6_groups<-function(B,a){
  g<-expand.grid(k=if(a%in%3:4)1:4 else 0L,h=if(a==4&&!B$fixed)1:4 else 0L)
  g$m<-mapply(function(k,h)s6_mass(B,k,h),g$k,g$h)
  stopifnot(abs(sum(g$m)-1)<1e-10)
  g
}
s6_startall<-function(B,g,n,key){
  m<-n/nrow(g)
  stopifnot(m==as.integer(m),m>=2L)
  A<-lapply(1:nrow(g),function(i){
    seed<-km_seed(paste("N6Init",key,g$k[i],g$h[i],sep="|"))
    set.seed(seed)
    cat("CELL6",key,i,g$k[i],g$h[i],g$m[i],seed,m,"\n")
    s6_start(B,m,g$k[i],g$h[i])
  })
  V<-A[[1]]
  if(nrow(g)>1L)for(i in seq_along(V)){
    u<-lapply(A,"[[",i);V[[i]]<-if(i<5)do.call(cbind,u) else unlist(u,use.names=FALSE)
  }
  V
}
s6_sign<-function(V)n5_odds(V$E,matrix(exp(V$Z[3,]),nrow(V$b),ncol(V$b),byrow=TRUE))>0
s6_update<-function(B,V,t,kind,k,h,key,w){
  n<-ncol(V$X);S<-V$X[B$ix,,drop=FALSE];old<-V$Z;veto<-0
  if(kind=="shared"){
    # Mixture independence proposal in s conditional on scales.
    Y<-s6_eval(B,s6_shared(B,old),old,V$E,V$b)
    ratio<-t*(Y$L-V$L)
  }else if(kind=="scale"){
    stopifnot(!B$fixed,B$ref!=1)
    Z<-n4_z(n)
    if(any(h>0))Z[3,]<-qnorm(runif(n,B$cuts[h],B$cuts[h+1]),r_m,1.5)
    S<-S/s6_scale(B,old)*s6_scale(B,Z)
    E<-V$E/s6_sd(old,V$b)*s6_sd(Z,V$b)
    Y<-s6_eval(B,S,Z,E,V$b)
    ratio<-t*(Y$L-V$L)
  }else if(kind=="bank"){
    x<-n4_transform(B,V$X,old,1,TRUE)$x
    v<-n5_bank(B,x,old,t,n4_ratio(B,x,old,1),bits=V$b,tag=key,wt=w)
    veto<-sum(v$blocked)
    X<-n4_transform(B,v$y,old,1)$x
    Y<-s6_eval(B,X[B$ix,,drop=FALSE],old,n5_e(B,X),v$newbits)
    ratio<-Y$q-V$q+t*(Y$L-V$L)+s6_prior(Y)-s6_prior(V)+v$D
    ratio[v$blocked]<- -Inf
  }else if(kind=="swap"){
    # Uniform ordered index pair. Swap the two labels and residuals together.
    i<-sample.int(B$n,n,TRUE);j<-1L+(i-1L+sample.int(B$n-1,n,TRUE))%%B$n
    a<-cbind(i,1:n);b<-cbind(j,1:n)
    E<-V$E;z<-V$b
    E[a]<-V$E[b];E[b]<-V$E[a];z[a]<-V$b[b];z[b]<-V$b[a]
    Y<-s6_eval(B,S,old,E,z)
    ratio<-t*(Y$L-V$L)
  }else if(kind=="prior"){
    j<-cbind(sample.int(B$n,n,TRUE),1:n)
    b<-V$b;E<-V$E
    b[j]<-runif(n)<.05
    E[j]<-rnorm(n,0,sqrt(exp(2*old[3,])+.35^2*b[j]))
    Y<-s6_eval(B,S,old,E,b);ratio<-t*(Y$L-V$L)
  }else{
    j<-sample.int(B$n,n,TRUE);ids<-if(kind=="pair")list(j,B$pair[j]) else list(j)
    v<-s6_local(B,V,t,t,ids)
    Y<-v$Y;ratio<-v$logA
  }
  stopifnot(!anyNA(ratio),!any(ratio==Inf))
  take<-log(runif(n))<pmin(ratio,0)&(k==0|s6_k(Y$b)==k)
  list(V=s6_merge(V,Y,take),n=sum(take),veto=veto)
}
s6_norm<-function(lw,g){
  a<-matrix(lw,ncol=nrow(g))
  hi<-apply(a,2,max)
  w<-exp(sweep(a,2,hi,"-"));inc<-hi+log(colSums(w))
  stopifnot(all(is.finite(inc)))
  list(lw=c(sweep(a,2,inc,"-")),inc=inc)
}
s6_w<-function(lw,le,g){
  p<-exp(le-n4_lse(le))
  w<-c(sweep(matrix(exp(lw),ncol=nrow(g)),2,p,"*"))
  stopifnot(abs(sum(w)-1)<1e-7)
  w
}
s6_catmass<-function(w,V){
  h<-n4_band(V$Z);k<-s6_k(V$b)
  bin<-function(i,m) drop(crossprod(w,outer(i,seq_len(m),"==")))
  c(bin(k,4),bin(h,4),bin(k+4*(h-1),16),c(V$b%*%w))
}
s6_step<-function(lw,L,t,g){
  if(nrow(g)==1)return(n4_step(lw,L,t))
  ok<-function(u){
    h<-s6_norm(lw+u*L,g)$inc
    all(2*h-s6_norm(lw+2*u*L,g)$inc>=log(.8))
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
s6_run<-function(B,a,n,i,phase="main",bl=3L,dl=3L){
  tm<-clock_n2()
  key<-paste(phase,B$key,a,n,i,B$ref,bl,dl,sep=":")
  seed<-km_seed(paste("N6",key,sep="|"));set.seed(seed)
  ais<-a==6; transport<-a==5
  g<-s6_groups(B,a);m<-n/nrow(g)
  k<-rep(g$k,each=m);h<-rep(g$h,each=m)
  V<-s6_startall(B,g,n,key);set.seed(seed)
  stops<-c(.10,.25,.50,.75,.90,.95,.99,1)
  grid<-sort(unique(c(.0001,.0005,.0025,.01,.025,.05,stops)))
  lw<-rep(-log(m),n);le<-log(g$m);t<-0;step<-0L
  miness<-n;top<-0;id<-seq_len(n)
  last<-ever<-rep(FALSE,n);start<-s6_sign(V);first<-NA_real_
  nexit<-nreturn<-early<-total<-0; massIn<-massOut<-0
  while(t<1){
    step<-step+1L;stopifnot(step<=240L)
    tn<-if(ais||transport)grid[step] else min(t+s6_step(lw,V$L,t,g),min(stops[stops>t]))
    stopifnot(tn>t)
    pre<-s6_w(lw,le,g)
    before<-s6_sign(V)
    if(transport){
      jj<-if(dl==3)1L+(step-1L)%%B$n else 1L
      j<-rep(jj,n);ids<-if(dl==2)list(j,B$pair[j]) else list(j)
      v<-s6_local(B,V,t,tn,ids)
      inc<-v$logA;V<-v$Y
    }else inc<-(tn-t)*V$L
    norm<-s6_norm(lw+inc,g);oldle<-n4_lse(le)
    cess<-min(exp(pmin(0,2*norm$inc-s6_norm(lw+2*inc,g)$inc)))
    le<-le+norm$inc;lw<-norm$lw
    w<-s6_w(lw,le,g)
    ess<-1/sum(w*w);miness<-min(miness,ess);top<-max(top,max(w))
    es<-1/colSums(matrix(exp(2*lw),m));reset<-es<.5*m & tn<1 & !ais
    # Weight of particles that changed after the previous weight update.
    mi<-sum(pre[last]);mo<-sum(w[last]);massIn<-massIn+mi;massOut<-massOut+mo
    ix<-seq_len(n)
    for(r in which(reset)){
      l<-(r-1L)*m+seq_len(m);u<-sample(l,m)
      q<-cumsum(exp(lw[u]));q<-q/q[m]
      ix[l]<-u[findInterval((seq_len(m)-1+runif(1))/m,q)+1L]
      lw[l]<- -log(m)
    }
    retained<-if(any(last))length(intersect(ix,which(last)))/sum(last) else NA_real_
    anc<-n4_ancestral(w,id)
    cat("PATH6",key,step,t,tn,n4_lse(le)-oldle,n4_lse(le),cess,ess,max(w),anc,min(es),sum(reset),sum(last),mi,mo,retained,"\n")
    if(tn%in%stops)cat("MASSIN6",key,tn,s6_catmass(w,V),"\n")
    if(transport){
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
      start<-start[,ix,drop=FALSE];ever<-ever[ix]
      w<-s6_w(lw,le,g)
    }
    t<-tn
    actions<-c("shared",if(!B$fixed&&B$ref!=1)"scale",if(a==1)"prior" else "one",
               if(a!=1&&bl>=2)"pair",if(a%in%3:4)"swap",
               if(a!=1&&bl>=3&&length(B$A)>1&&t%in%stops)"bank")
    # D changes precede this increment. Separate them from ordinary post-weight moves.
    now<-s6_sign(V)
    if(transport)cat("TRANSPORT6",key,step,t,sum(colSums(now!=before)>0),"\n")
    changed<-rep(FALSE,n);away<-colSums(now!=start)>0
    ever<-ever|away
    for(act in actions){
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
    if(t%in%stops)cat("MASSOUT6",key,t,s6_catmass(w,V),"\n")
  }
  F<-n4_fx(B,V$X)
  cat("STRATA6",key,le,"\n")
  cat("METER6",key,seed,step,first,total,early,nreturn,massIn,massOut,miness,top,clock_n2()-tm,"\n")
  list(X=V$X,z=V$Z,b=V$b,F=F,w=w,id=id,logE=n4_lse(le),ess=1/sum(w^2),top=max(w),anc=n4_ancestral(w,id),key=key,seed=seed)
}
