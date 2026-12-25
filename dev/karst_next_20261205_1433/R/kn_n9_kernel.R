# Independent A populations within positive-mass B children.
s9_design<-function(B,P,n,rule=0L,split=FALSE){
 g<-e8_grid(B);m<-nrow(g)
 sizes<-2L*e8_allocate(P,n,"joint")
 target<-switch(as.character(rule),"0"=rep(2L,m),"1"=rep(4L,m),"2"=rep(8L,m),"3"=P$pop)
 stopifnot(length(target)==m)
 keys<-vector("list",m);T<-list()
 for(j in seq_len(m)){
   size<-sizes[j]
   r<-max(c(2,4,8)[c(2,4,8)<=min(target[j],size%/%2)])
   cap<-min(5L,max(0L,size%/%(4L*r)-1L))
   key<-if(split)head(P$keys[[j]],cap) else numeric()
   keys[[j]]<-key
   pr<-p9_mass(B$n,g$k[j],key)
   stopifnot(all(pr>0))
   m0<-length(pr)
   # Protect the remainder and all selected labels. Never allocate by truth.
   q<-if(!length(key))1 else c(rep(.5/length(key),length(key)),.5)
   cnt<-2L*r+e8_round(q,size-2L*r*m0)
   T[[j]]<-data.frame(J=j,idx=seq_len(m0),code=c(key,-1),m=pr*(g$m[j]/B$kp[g$k[j]]),
      count=cnt,target=target[j],R=r,k=g$k[j],h=g$h[j])
 }
 h<-do.call(rbind,T);h$group<-seq_len(nrow(h))
 stopifnot(sum(h$count)==n,all(h$count>=h$R*2),max(abs(rowsum(h$m,h$J)[,1]-g$m))<1e-10)
 list(T=h,keys=keys)
}
s9_start<-function(B,n,u,keys){
 z<-s6_Z(B,n,u$h)
 if(u$code>=0){
    b<-p9_decode(rep(u$code,n),B$n)
 }else{
    b<-s6_bits(B,n,u$k);forbid<-keys[[u$J]]
    if(length(forbid))repeat{
       bad<-p9_code(b)%in%forbid
       if(!any(bad))break
       b[,bad]<-s6_bits(B,sum(bad),u$k)
    }
 }
 S<-s6_shared(B,z);E<-s6_sd(z,b)*matrix(rnorm(n*B$n),B$n)
 s6_eval(B,S,z,E,b)
}
# Reject a departure on each reversible substep, including the bank.
s9_guard<-function(V,Y,info){
 if(!info$restricted)return(Y)
 good<-p9_child(p9_code(Y$b),info$j,info$keys)==info$idx
 if(all(good))return(Y)
 s6_merge(Y,V,!good)
}
s9_aux<-function(B,V,t,k,focus,info,kind){
 n<-ncol(V$X)
 # Indices are fixed by the pilot distribution or a random cyclic offset.
 # One or three independent prior refreshes form a reversible block.
 b<-V$b;E<-V$E
 j<-sample.int(B$n,n,TRUE,focus)
 if(kind==2L){
   l<-cbind(j,seq_len(n))
   m<-cbind(sample.int(B$n,n,TRUE),seq_len(n))
   b[l]<-V$b[m];b[m]<-V$b[l]
   E[l]<-rnorm(n,0,sqrt(exp(2*V$Z[3,])+.35^2*b[l]))
   E[m]<-rnorm(n,0,sqrt(exp(2*V$Z[3,])+.35^2*b[m]))
 }else{
   for(h in seq_len(kind)){
     at<-cbind(1+(j+h-2)%%B$n,seq_len(n))
     b[at]<-runif(n)<.05
     E[at]<-rnorm(n,0,sqrt(exp(2*V$Z[3,])+.35^2*b[at]))
   }
 }
 Y<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,b)
 ok<-log(runif(n))<pmin(0,t*(Y$L-V$L)) & s6_k(b)==k
 if(info$restricted)ok<-ok & p9_child(p9_code(b),info$j,info$keys)==info$idx
 list(V=s6_merge(V,Y,ok),counts=c(n,sum(ok),sum(ok & colSums(V$b!=b)>0)))
}
s9_sweep<-function(B,V,t,k,h,reps,focus,info){
 n<-length(k)
 for(s in seq_len(max(reps))){
   v<-s6_update(B,V,t,"shared",k,h,"silent",rep(1/n,n))$V
   if(!B$fixed)v<-s6_update(B,v,t,"scale",k,h,"silent",rep(1/n,n))$V
   v<-s9_guard(v,e8_refresh(B,v,t,k)$V,info)
   v<-e8_pcn(B,v,t)$V
   v<-s9_guard(v,s6_update(B,v,t,"swap",k,h,"silent",rep(1/n,n))$V,info)
   v<-s9_guard(v,e8_refresh(B,v,t,k,focus)$V,info)
   V<-s6_merge(V,v,reps>=s)
 }
 V
}
s9_path<-function(B,P,D,r,key,target=FALSE){
 seed<-km_seed(paste("N9path",key,r,sep="|"));set.seed(seed)
 u<-D$T[D$T$R>=r,,drop=FALSE]
 counts<-u$count%/%u$R+as.integer(u$count%%u$R>=r)
 m<-nrow(u);n<-sum(counts);init<-seq_len(n)
 z<-rep(seq_len(m),counts)
 ix<-split(init,z)
 k<-u$k[z];h<-u$h[z]
 info<-list(j=u$J[z],idx=u$idx[z],keys=D$keys,restricted=any(lengths(D$keys)>0L))
 V<-e8_pack(lapply(seq_len(m),function(l)s9_start(B,counts[l],u[l,],D$keys)))
 stopifnot(all(p9_child(p9_code(V$b),info$j,D$keys)==info$idx))
 lw<- -log(counts[z]);le<-log(u$m);id<-init
 ts<-numeric(m);steps<-integer(m);moves<-matrix(0,3,3)
 checkpoints<-list()
 for(stop in e8_stops){
  while(any(ts<stop)){
    active<-which(ts<stop);pick<-init
    for(l in active){
      x<-ix[[l]];steps[l]<-steps[l]+1L
      a<-P$grid[[u$J[l]]][steps[l]+1L]
      stopifnot(a>ts[l],a<=stop)
      q<-e8_log(lw[x]+(a-ts[l])*V$L[x]);ts[l]<-a
      lw[x]<-q$lw;le[l]<-le[l]+q$l;w<-exp(q$lw)
      if(sum(w*w)>2/length(x)&&a<1){
        pick[x]<-x[s7_index(w,2L)];lw[x]<- -log(length(x))
      }
    }
    if(any(pick!=init)){V<-s6_sub(V,pick);id<-id[pick]}
    v<-unlist(ix[active],use.names=FALSE)
    inf<-info;inf$j<-info$j[v];inf$idx<-info$idx[v]
    nextV<-s9_sweep(B,s6_sub(V,v),ts[z[v]],k[v],h[v],P$reps[inf$j],P$focus,inf)
    V<-e8_put(V,nextV,v)
  }
  for(move in c("one","pair",if(length(B$A)>1)"bank")){
     v<-s6_update(B,V,stop,move,k,h,key,exp(lw+le[z]-n4_lse(le)))
     V<-s9_guard(V,v$V,info)
  }
  if(target)for(type in 1:3){
    res<-s9_aux(B,V,stop,k,P$focus,info,type);V<-res$V
    moves[type,]<-moves[type,]+res$counts
  }
  stopifnot(all(p9_child(p9_code(V$b),info$j,D$keys)==info$idx),all(s6_k(V$b)==k),B$fixed||all(n4_band(V$Z)==h))
  # Columns summarize the conditional law of each child, before reassembly.
  R<-n4_resp(B,V$X,V$Z);K<-s7_K(s7_DP(R))
  Q<-rbind(V$b,K,R)
  checkpoints[[length(checkpoints)+1L]]<-list(le=le,stat=t(rowsum(t(Q)*exp(lw),z,reorder=FALSE)))
 }
 cat("PATH9",key,r,seed,n,as.vector(t(moves)),"\n")
 list(V=V,cp=checkpoints,T=u,z=z,w=exp(lw),id=id,seed=seed)
}
s9_join<-function(B,P,D,U,key){
 # The assigned particles may differ by one. Each population contributes
 # an equal fraction of its child's evidence, including reference mass.
 g<-e8_grid(B)
 V<-e8_pack(lapply(U,"[[","V"));tm<-do.call(rbind,lapply(U,"[[","T"))
 z<-unlist(Map(function(a,off)a$z+off,U,c(0,head(cumsum(vapply(U,function(x)nrow(x$T),0)),-1L))))
 id<-unlist(Map(function(a,off)a$id+off,U,c(0,head(cumsum(vapply(U,function(x)length(x$id),0)),-1L))))
 w<-unlist(lapply(U,"[[","w"));J<-tm$J[z];G<-tm$group[z]
 stopifnot(length(w)==sum(D$T$count),all(tabulate(G,nbins=nrow(D$T))==D$T$count))
 cp<-lapply(1:8,function(s){
   le<-unlist(lapply(U,function(a)a$cp[[s]]$le))-log(tm$R)
   stat<-do.call(cbind,lapply(U,function(a)a$cp[[s]]$stat))
   L<-vapply(seq_len(nrow(g)),function(j)n4_lse(le[tm$J==j]),0)
   cond<-exp(le-L[tm$J])
   Q<-t(rowsum(t(stat)*cond,tm$J,reorder=FALSE))
   list(L=L,Q=Q,le=le,cond=cond)
 })
 p<-cp[[8]]
 base<-w*p$cond[z]
 for(j in seq_len(nrow(g))){
    v<-which(J==j);q<-which(tm$J==j)
    stopifnot(abs(sum(base[v])-1)<1e-7)
    an<-s7_anc(base[v],id[v])
    cat("PARENT9",key,j,p$L[j],length(v),max(tm$R[q]),an[3:4],e8_ess(base[v]),"\n")
 }
 for(b in seq_len(nrow(D$T))){
    q<-which(tm$group==b);z0<-p$le[q];norm<-n4_lse(z0)
    cat("CHILD9",key,b,D$T$J[b],D$T$code[b],D$T$count[b],D$T$R[b],norm,max(exp(z0-norm)),sd(exp(z0-norm))*length(q),z0+log(length(q)),"\n")
 }
 list(X=V$X,b=V$b,z=V$Z,id=id,F=n4_fx(B,V$X),cp=cp,J=J,G=G,base=base,sub=D$keys,key=key,
      pop=rep(seq_along(U),vapply(U,function(a)length(a$id),0)))
}
s9_run<-function(B,P,D,key,target){
 for(j in unique(D$T$J)){
    x<-D$T[D$T$J==j,,drop=FALSE]
    cat("SIZE9",key,j,x$target[1],x$R[1],sum(x$count),nrow(x),length(P$keys[[j]]),"\n")
 }
 U<-lapply(seq_len(max(D$T$R)),function(r)s9_path(B,P,D,r,key,target))
 s9_join(B,P,D,U,key)
}
