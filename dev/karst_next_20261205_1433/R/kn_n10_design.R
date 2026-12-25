# N10 stratified design. No scored outcome enters a choice of sample counts.
t10_design<-function(B,P,n,A=0L,b=0L,R=2L){
 stopifnot(A%in%0:3,b%in%0:4,R%in%c(2L,4L),n%%2==0)
 g<-e8_grid(B);m<-nrow(g);base<-2L*e8_allocate(P,n,"joint")
 size<-base
 if(A>0){
   # Reserve 75% of the original plan with deterministic rounding.
   floorN<-pmax(2L*R,floor(.75*base))
   stopifnot(sum(floorN)<=n)
   size<-floorN+e8_round(P$allocation[,A],n-sum(floorN))
 }
 stopifnot(sum(size)==n,all(size>=2L*R))
 keys<-vector("list",m);parts<-vector("list",m)
 for(j in seq_len(m)){
    slots<-size[j];lim<-min(length(P$keys[[j]]),5L)
    # N9 comparator uses its original cap and discretionary half.
    if(b==1)lim<-min(lim,max(0L,slots%/%(4L*R)-1L))
    if(b==0)lim<-0L
    repeat{
       floorFrac<-switch(as.character(b),"0"=1,"1"=0,"2"=.70,"3"=.85,"4"=P$remainder[[j]][lim+1L])
       need<-max(2L*R,ceiling(floorFrac*slots))
       if(need+lim*2L*R<=slots)break
       lim<-lim-1L;stopifnot(lim>=0)
    }
    ids<-head(P$keys[[j]],lim)
    if(!lim)cnt<-slots else if(b==1){
       cnt<-2L*R+e8_round(c(rep(.5/lim,lim),.5),slots-(lim+1L)*2L*R)
    }else{
       extra<-slots-need-2L*R*lim
       cnt<-c(2L*R+e8_round(rep(1/lim,lim),extra),need)
    }
    keys[[j]]<-ids
    prior<-p9_mass(B$n,g$k[j],ids)*(g$m[j]/B$kp[g$k[j]])
    stopifnot(min(prior)>0,sum(cnt)==slots,min(cnt)>=2L*R,tail(cnt,1)>=need)
    parts[[j]]<-data.frame(J=j,idx=seq_along(cnt),code=c(ids,-1),m=prior,
       count=cnt,target=R,R=R,k=g$k[j],h=g$h[j],floor=floorFrac,base=base[j])
 }
 h<-do.call(rbind,parts);h$group<-seq_len(nrow(h))
 stopifnot(sum(h$count)==n,max(abs(rowsum(h$m,h$J)[,1]-g$m))<1e-12)
 list(T=h,keys=keys)
}
# Independent, complete parent paths provide a defensive estimate.
# f and 1-f multiply unnormalized measures, not normalized particles.
t10_defensive<-function(B,P,n,key,f=.75){
 a<-s9_run(B,P,t10_design(B,P,f*n,0L,0L),paste0(key,"-whole"),FALSE)
 b<-s9_run(B,P,t10_design(B,P,(1-f)*n,0L,1L),paste0(key,"-split"),TRUE)
 L<-list(a,b);coef<-c(f,1-f)
 cp<-lapply(1:8,function(i){
    M<-do.call(rbind,lapply(L,function(x)x$cp[[i]]$L))+log(coef)
    z<-apply(M,2,n4_lse)
    rho<-exp(sweep(M,2,z,"-"))
    Q<-Reduce("+",lapply(1:2,function(j)sweep(L[[j]]$cp[[i]]$Q,2,rho[j,],"*")))
    stopifnot(max(abs(colSums(rho)-1))<1e-9)
    list(L=z,Q=Q,rho=rho)
 })
 W<-list(cp=cp,base=c(a$base*cp[[8]]$rho[1,a$J],b$base*cp[[8]]$rho[2,b$J]),
      J=c(a$J,b$J),id=c(a$id,b$id+length(a$id)),pop=c(a$pop,b$pop+max(a$pop)),
      X=cbind(a$X,b$X),z=cbind(a$z,b$z),b=cbind(a$b,b$b),F=rbind(a$F,b$F),
      separate=L,key=key)
 stopifnot(length(W$id)==n,max(abs(rowsum(W$base,W$J)-1))<1e-7)
 W
}
t10_mask<-function(W,j){
 if(is.null(W$separate))return(p9_allow(W$b,j,W$J,W$sub))
 unlist(lapply(W$separate,function(x)p9_allow(x$b,j,x$J,x$sub)),use.names=FALSE)
}

