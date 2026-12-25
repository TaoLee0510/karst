# Local bridge samplers, common physical target. No post-resample gate.
n4_band<-function(z)findInterval(z[3,],log(c(.0002,.001,.01)))+1L
n4_lse<-function(x){h<-max(x);h+log(sum(exp(x-h)))}
n4_step<-function(lw,L,t) {
  tm<-1-t
  passes<-function(d)2*n4_lse(lw+d*L)-n4_lse(lw+2*d*L)>=log(.8)
  if(passes(tm))return(tm)
  lo<-0;hi<-tm
  # Very unlikely points can have large negative log likelihood. Never clip.
  for(i in 1:64){
    mid<-(lo+hi)/2
    if(passes(mid))lo<-mid else hi<-mid
    if(lo>0&&hi-lo<lo*1e-7)break
  }
  stopifnot(is.finite(lo),lo>0,t+lo>t)
  lo
}
n4_ancestral<-function(w,id) {
  s<-rowsum(w,id,reorder=FALSE)
  c(sum(s>0),1/sum(s*s))
}
n4_refresh<-function(B,x,z,kind,a) {
  n<-ncol(x);D<-0;y<-x;r<-z
  if(kind=="full"){
    h<-.35
    y<-B$x+sqrt(1-h*h)*(x-B$x)+h*backsolve(B$Q$U,matrix(rnorm(B$d*n),B$d))
  }else if(kind=="scale"){
    r<-n4_z(n)
  }else if(kind%in%c("resid","trend","abundance")){
    b<-B$block[[match(kind,c("resid","trend","abundance"))]]
    i<-b$i;h<-.55
    y[i,]<-x[i,,drop=FALSE]-(1-sqrt(1-h*h))*(b$A%*%(x-B$x))+
        h*backsolve(b$U,matrix(rnorm(length(i)*n),length(i)))
  }else{
    v<-n4_switch(B,x,z,a,kind)
    y<-v$y
    D<-n4_logq(B,y,z)-n4_logq(B,x,z)+v$D
  }
  list(x=y,z=r,D=D)
}
n4_smc<-function(B,n,arm,stream,stage="main",moves=5L,alpha=if(arm==2)0 else 1) {
  tm<-clock_n2();key<-paste(B$key,arm,n,stream,stage,moves,alpha,sep=":")
  seed<-n4_seed(B,key)
  kind<-c("resid","trend","abundance","scale","jump")
  ais<-arm==5
  grid<-(0:32/32)^3
  t<-0;logE<-0;lw<-rep(-log(n),n);w<-rep(1/n,n)
  z<-n4_z(n)
  x<-B$x+backsolve(B$Q$U,matrix(rnorm(B$d*n),B$d))
  L<-n4_ratio(B,x,z,alpha)
  nd<-n;id<-seq_len(n)
  k<-rs<-total<-0L
  evalT<-clock_n2()-tm;mvT<-reT<-tempT<-0
  accept<-tries<-setNames(numeric(8),c(kind[1:4],"one","pair","bank","full"))
  maxjump<-0;miness<-n;maxw<-0
  while(t<1){
    k<-k+1L
    stopifnot(k<=160)
    tic<-clock_n2()
    step<-if(arm==1)1 else if(ais)grid[k+1L]-grid[k] else n4_step(lw,L,t)
    t<-if(step>=1-t||ais&&k==32L)1 else t+step
    u<-lw+step*L; inc<-n4_lse(u);lw<-u-inc;logE<-logE+inc;w<-exp(lw)
    ess<-1/sum(w^2);top<-max(w);miness<-min(ess,miness);maxw<-max(maxw,top)
    stopifnot(abs(sum(w)-1)<1e-7,is.finite(logE))
    tempT<-tempT+clock_n2()-tic
    redo<-arm%in%2:4 && ess<.5*n && t<1
    tic<-clock_n2()
    pre<-n4_band(z)
    pm<-vapply(1:4,function(i)sum(w[pre==i]),0)
    if(redo){
      ix<-sample.int(n)
      cdf<-cumsum(w[ix]);cdf<-cdf/cdf[n]
      stopifnot(all(diff(cdf)>=0),cdf[n]==1)
      off<-findInterval(((0:(n-1L))+runif(1))/n,cdf)+1L
      if(B$k=="B1"){
        R<-n4_resp(B,n4_transform(B,x,z,alpha)$x,z)
        b<-c(R%*%w);f<-rowMeans(R[,ix[off],drop=FALSE])
        cat("PREBROAD4",key,k,max(abs(b-f)),sum(b>=.01&f==0),b,f,"\n")
      }
      stopifnot(all(off<=n))
      ix<-ix[off];id<-id[ix];z<-z[,ix,drop=FALSE];x<-x[,ix,drop=FALSE];L<-L[ix]
      w[]<-1/n;lw[]<- -log(n);rs<-rs+1L
    }
    post<-if(redo)tabulate(pre[ix],nbins=4)/n else pm
    jump<-max(abs(pm-post));maxjump<-max(jump,maxjump)
    cat("BRIDGE4",key,k,t,step,inc,ess,top,redo,n4_ancestral(w,id),pm,post,jump,"\n")
    reT<-reT+clock_n2()-tic
    reps<-if(ais)1L else if(redo)moves else 0L
    for(j in seq_len(reps)){
      total<-total+1L
      part<-if(arm<4)if(total%%3L==0)"scale" else "full" else kind[(total-1L)%%5L+1L]
      if(part=="jump")part<-if(B$k=="B1")c("one","pair","bank")[(total%/%5L-1L)%%3L+1L] else "bank"
      tic<-clock_n2()
      cand<-n4_refresh(B,x,z,part,alpha)
      btime<-clock_n2()
      nextL<-n4_ratio(B,cand$x,cand$z,alpha)
      et<-clock_n2()-btime
      evalT<-evalT+et;nd<-nd+n
      take<-log(runif(n))<pmin(0,t*(nextL-L)+cand$D)
      stopifnot(!anyNA(take))
      if(B$k=="B1"&&part%in%c("one","pair","bank")){
        ob<-n4_resp(B,n4_transform(B,x,z,alpha)$x,z)>.5
        nb<-n4_resp(B,n4_transform(B,cand$x,cand$z,alpha)$x,cand$z)>.5
        nf<-colSums(ob!=nb)
        cat("FLIP4",key,k,part,sum(take),sum(take&nf>0),sum(take&nf>1),sum(w[take&nf>0]),"\n")
      }
      x[,take]<-cand$x[,take,drop=FALSE]
      z[,take]<-cand$z[,take,drop=FALSE]
      L[take]<-nextL[take]
      accept[part]<-accept[part]+sum(take);tries[part]<-tries[part]+n
      mvT<-mvT+clock_n2()-tic-et
    }
  }
  anc<-n4_ancestral(w,id)
  cat("METER4",key,seed,nd,k,rs,total,evalT,tempT,reT,mvT,clock_n2()-tm,miness,maxw,maxjump,accept,tries,"\n")
  X<-n4_transform(B,x,z,alpha)$x
  F<-n4_fx(B,X)
  list(w=w,z=z,id=id,logE=logE,F=F,X=X,ess=ess,top=top,anc=anc,key=key,seed=seed)
}
n4_vec<-function(w,F) {
  stopifnot(abs(sum(w)-1)<1e-7)
  as.vector(apply(F,2,function(x)r_vector(w,x)))
}
n4_pool<-function(D) {
  le<-vapply(D,"[[",0,"logE");p<-exp(le-n4_lse(le))
  w<-unlist(Map(function(a,b)a$w*b,D,p),use.names=FALSE)
  F<-do.call(rbind,lapply(D,"[[","F")); z<-do.call(cbind,lapply(D,"[[","z"))
  id<-unlist(Map(function(a,i)a$id+(i-1L)*length(a$id),D,seq_along(D)))
  list(w=w,F=F,z=z,id=id,logE=n4_lse(le)-log(length(D)),X=do.call(cbind,lapply(D,"[[","X")))
}
n4_diag<-function(B,D,key) {
  w<-D$w;F<-D$F;z<-D$z;v<-n4_vec(w,F)
  band<-n4_band(z);bs<-vapply(1:4,function(i)sum(w[band==i]),0)
  # Full mixture quantiles come from the combined weighted empirical CDF.
  moments<-matrix(0,ncol(F),2)
  ids<-list(band==1,band==2,band==3,band==4,z[3,]>=log(.0001),z[3,]>=log(.0002),z[3,]>=log(.0005),z[3,]>=log(.001),band!=1,band!=2,band!=3,band!=4)
  for(j in seq_along(ids)){
    I<-ids[[j]];q<-sum(w[I]);vk<-rep(NA_real_,length(v));ess<-root<-0
    if(q>0){
      p<-w[I]/q;ess<-1/sum(p*p);root<-n4_ancestral(p,D$id[I])[2]
      vk<-n4_vec(p,F[I,,drop=FALSE])
      if(j<=4L){
        V<-matrix(vk,5)
        moments<-moments+cbind(V[1,],V[2,]+V[1,]^2)*q
      }
    }
    cat("REGION4",key,j,q,ess,root,vk,"\n")
  }
  stopifnot(max(abs(moments[,1]-matrix(v,5)[1,]))<1e-7,
    max(abs(moments[,2]-moments[,1]^2-matrix(v,5)[2,]))<1e-7)
  if(B$k=="B1"){
    R<-n4_resp(B,D$X,z)
    probs<-c(R%*%w)
    cat("BROAD4",key,sum(probs),probs,"\n")
  }
  c(D$logE,1/sum(w^2),max(w),n4_ancestral(w,D$id),bs,v)
}
n4_series<-function(B,arm,stage="main",moves=5L,alpha=if(arm==2)0 else 1,cap=16384L){
  prev<-NULL;time<-clock_n2()
  for(n in c(256,1024,4096,16384)){
    if(n>cap)break
    D<-lapply(1:4,function(i)n4_smc(B,n,arm,i,stage,moves,alpha))
    A<-do.call(rbind,lapply(D,function(d){
      gap<-n4_diag(B,d,d$key)
      cat("STREAM4",d$key,d$seed,gap,"\n");gap
    }))
    key<-paste(B$key,arm,n,"pool",stage,moves,alpha,sep=":")
    V<-n4_diag(B,n4_pool(D),key);cat("POOL4",key,V,"\n")
    s<-apply(A,2,function(x)diff(range(x)));if(!is.null(prev))s<-pmax(s,abs(prev-V))
    vi<-seq(10,length(s),by=5)
    met<-c(s[1],max(s[6:9]),max(s[vi]),max(s[vi+2]),max(s[c(vi+3,vi+4)]))
    good<-A[,2]>=max(100,.05*n)&A[,3]<=.01
    pass<-all(good)&&all(met<=c(.005,.01,.01,.01,.01))
    cat("SUMMARY4",key,sum(good),min(A[,2]),max(A[,3]),min(A[,5]),met,clock_n2()-time,pass,"\n")
    prev<-V
    if(n==4096&&!pass)break
  }
}
