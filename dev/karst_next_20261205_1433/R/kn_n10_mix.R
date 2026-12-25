# Extra invariant transitions after weighting and before the next increment.
# All proposal scales and site choices are independent of the particle.
t10_move<-function(B,V,t,k,h,info,kind){
 n<-length(k);Z<-V$Z;S<-V$X[B$ix,,drop=FALSE];b<-V$b
 sd<-s6_sd(Z,b);u<-V$E/sd
 if(kind=="linked"){
   # Transpose broad flags while updating the two standardized errors jointly.
   j<-sample.int(B$n,n,TRUE)
   a<-cbind(j,seq_len(n));d<-cbind(B$pair[j],seq_len(n))
   stopifnot(all(a[,1]!=d[,1]))
   b[a]<-V$b[d];b[d]<-V$b[a]
   rho<-.65
   u[a]<-rho*u[a]+sqrt(1-rho^2)*rnorm(n)
   u[d]<-rho*u[d]+sqrt(1-rho^2)*rnorm(n)
 }else if(kind=="shared"){
   stopifnot(B$ref==2L,length(B$base)==1L)
   center<-B$base[[1]]$m*s6_scale(B,Z)
   r<-sample(c(.065,.20,.50),n,TRUE)
   S<-center+sweep(S-center,2,sqrt(1-r*r),"*")+sweep(s6_shared(B,Z)-center,2,r,"*")
   u<-sweep(u,2,sqrt(1-r*r),"*")+sweep(matrix(rnorm(length(u)),B$n),2,r,"*")
 }else{
   stopifnot(kind=="scale",!B$fixed,all(h>0L))
   # Symmetric reflected step in the restricted prior CDF.
   lo<-B$cuts[h];span<-B$cuts[h+1L]-lo
   p<-(pnorm(Z[3,],r_m,1.5)-lo)/span
   q<-1-abs(1-((p+runif(n,-.20,.20))%%2))
   Z[3,]<-qnorm(lo+span*q,r_m,1.5)
   # A change in scale 3 leaves the standardized shared coordinates unchanged.
   u<-sqrt(1-.08^2)*u+.08*rnorm(length(u))
 }
 Y<-s6_eval(B,S,Z,u*s6_sd(Z,b),b)
 ok<-log(runif(n))<pmin(0,t*(Y$L-V$L)) & s6_k(b)==k
 if(!B$fixed)ok<-ok & n4_band(Z)==h
 if(info$restricted)ok<-ok & p9_child(p9_code(b),info$j,info$keys)==info$idx
 W<-s6_merge(V,Y,ok)
 list(V=W,stat=c(n,sum(ok),sum(ok&colSums(V$b!=b)>0),sum(ok&colSums(s6_sign(V)!=s6_sign(Y))>0)))
}
t10_mix<-function(B,V,t,k,h,info,key,w,C){
 if(C%in%c(1L,3L))for(move in c("linked","shared",if(!B$fixed)"scale")){
    v<-t10_move(B,V,t,k,h,info,move)
    V<-v$V
    cat("BLOCK10",key,t,move,v$stat,"\n")
 }
 if(C%in%c(2L,3L)&&length(B$A)>1){
    U<-s9_guard(V,s6_update(B,V,t,"bank",k,h,key,w)$V,info)
    cat("BLOCK10",key,t,"bank",length(k),sum(V$L!=U$L),sum(colSums(U$b!=V$b)>0),
        sum(colSums(s6_sign(V)!=s6_sign(U))>0),"\n")
    V<-U
 }
 V
}
t10_path<-function(B,P,D,r,key,target=FALSE,C=0L){
 seed<-km_seed(paste("N10path",key,r,sep="|"));set.seed(seed)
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
  if(C>0)V<-t10_mix(B,V,stop,k,h,info,paste0(key,"/",r),exp(lw+le[z]-n4_lse(le)),C)
  stopifnot(all(p9_child(p9_code(V$b),info$j,D$keys)==info$idx),all(s6_k(V$b)==k),B$fixed||all(n4_band(V$Z)==h))
  # Columns summarize the conditional law of each child, before reassembly.
  R<-n4_resp(B,V$X,V$Z);K<-s7_K(s7_DP(R))
  Q<-rbind(V$b,K,R)
  checkpoints[[length(checkpoints)+1L]]<-list(le=le,stat=t(rowsum(t(Q)*exp(lw),z,reorder=FALSE)))
 }
 cat("PATH9",key,r,seed,n,as.vector(t(moves)),"\n")
 list(V=V,cp=checkpoints,T=u,z=z,w=exp(lw),id=id,seed=seed)
}
t10_run<-function(B,P,D,key,target,C=0L){
 for(j in unique(D$T$J)){
    x<-D$T[D$T$J==j,,drop=FALSE]
    cat("SLOT10",key,j,x$base[1],x$floor[1],tail(x$count,1),"\n")
    cat("SIZE9",key,j,x$target[1],x$R[1],sum(x$count),nrow(x),length(P$keys[[j]]),"\n")
 }
 U<-lapply(seq_len(max(D$T$R)),function(r)t10_path(B,P,D,r,key,target,C))
 s9_join(B,P,D,U,key)
}

