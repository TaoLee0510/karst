# N4 pre-move weighting with five mandatory checkpoints and chart-preserving updates.
n5_smc<-function(B,n,arm,stream,stage="new",power=1L,only="all") {
  moves<-5L;alpha<-1
  stopifnot(arm%in%c(2,4,5))
  tm<-clock_n2();key<-paste(B$key,arm,n,stream,stage,power,only,sep=":")
  seed<-n4_seed(B,key)
  kind<-c("resid","trend","abundance","scale","jump")
  ais<-arm==5
  stops<-c(.25,.5,.75,.90,1)
  grid<-sort(unique(c((0:32/32)^3,stops)))
  extra<-jumpT<-0;forced<-0L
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
    edge<-min(stops[stops>t])
    nextT<-if(ais)grid[k+1L] else min(edge,t+n4_step(lw,L,t))
    step<-nextT-t;stopifnot(step>0)
    t<-nextT
    u<-lw+step*L; inc<-n4_lse(u);lw<-u-inc;logE<-logE+inc;w<-exp(lw)
    ess<-1/sum(w^2);top<-max(w);miness<-min(ess,miness);maxw<-max(maxw,top)
    stopifnot(abs(sum(w)-1)<1e-7,is.finite(logE))
    tempT<-tempT+clock_n2()-tic
    redo<-!ais && ess<.5*n && t<1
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
        cat("PREBROAD5",key,k,max(abs(b-f)),sum(b>=.01&f==0),b,f,"\n")
      }
      stopifnot(all(off<=n))
      ix<-ix[off];id<-id[ix];z<-z[,ix,drop=FALSE];x<-x[,ix,drop=FALSE];L<-L[ix]
      w[]<-1/n;lw[]<- -log(n);rs<-rs+1L
    }
    post<-if(redo)tabulate(pre[ix],nbins=4)/n else pm
    jump<-max(abs(pm-post));maxjump<-max(jump,maxjump)
    cat("BRIDGE5",key,k,t,step,inc,ess,top,redo,n4_ancestral(w,id),pm,post,jump,"\n")
    reT<-reT+clock_n2()-tic
    reps<-if(ais)1L else if(redo)moves else 0L
    for(j in seq_len(reps)){
      total<-total+1L
      part<-kind[(total-1L)%%5L+1L]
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
        cat("FLIP5",key,k,part,sum(take),sum(take&nf>0),sum(take&nf>1),sum(w[take&nf>0]),"\n")
      }
      x[,take]<-cand$x[,take,drop=FALSE]
      z[,take]<-cand$z[,take,drop=FALSE]
      L[take]<-nextL[take]
      accept[part]<-accept[part]+sum(take);tries[part]<-tries[part]+n
      mvT<-mvT+clock_n2()-tic-et
    }
    if(t%in%stops){
      forced<-forced+1L
      if(B$k=="B1"){
        tic<-clock_n2()
        start<-n5_oddsall(B,x,z)>0
        now<-start;away<-matrix(FALSE,nrow(start),n);back<-away
        initial<-apply(start,2,paste0,collapse="")
        acts<-if(arm==2)c("B","B") else c("B","B","C","D")
        if(only!="all")acts<-only
        for(act in rep(acts,power)){
          code<-0
          if(act=="A"){
            logit<-n5_oddsall(B,x,z)
            flip<-colSums((matrix(runif(length(logit)),nrow(logit))<plogis(logit))!=(matrix(runif(length(logit)),nrow(logit))<plogis(logit)))
            cat("JUMP5",key,t,act,n,sum(flip>0),0,0,0,0,0,0,"\n")
            next
          }
          if(act=="D"){
            v<-n5_bank(B,x,z,t,L,tag=key,wt=w)
          }else{
            j<-sample.int(B$n,n,TRUE)
            ids<-if(act=="C")list(j,B$pair[j]) else list(j)
            v<-n5_local(B,x,z,t,L,ids)
          }
          stopifnot(if(act=="D")all(is.finite(v$logA)==!v$blocked) else all(is.finite(v$logA)))
          ok<-log(runif(n))<pmin(0,v$logA)
          x[,ok]<-v$y[,ok,drop=FALSE];L[ok]<-v$L[ok]
          post<-n5_oddsall(B,x,z)>0
          nf<-colSums(now!=post)
          back<-back|(away&(post==start))
          away<-away|(post!=start)
          cat("JUMP5",key,t,act,sum(ok),sum(ok&v$labels>0),sum(nf>0),sum(nf>1),sum(post&!now),
            sum(now&!post),sum(w[nf>0]),sum(w*ok),"\n")
          now<-post;extra<-extra+n
        }
        cat("RETURN5",key,t,sum(colSums(away)>0),sum(colSums(back)>0),
            sum(colSums(away)>0&colSums(now!=start)==0),sum(w[colSums(back)>0]),length(unique(initial)),
            nrow(unique(t(now))),"\n")
        jumpT<-jumpT+clock_n2()-tic
      }
    }
  }
  stopifnot(forced==5L)
  cat("JTIME5",key,forced,extra,jumpT,"\n")
  anc<-n4_ancestral(w,id)
  cat("METER5",key,seed,nd,k,rs,total,evalT,tempT,reT,mvT,clock_n2()-tm,miness,maxw,maxjump,accept,tries,"\n")
  X<-n4_transform(B,x,z,alpha)$x
  F<-n4_fx(B,X)
  list(w=w,z=z,id=id,logE=logE,F=F,X=X,ess=ess,top=top,anc=anc,key=key,seed=seed)
}

