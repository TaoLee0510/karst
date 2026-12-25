source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_evidence.R")
source("R/kn_n9_train.R")
source("R/kn_n9_kernel.R")
source("R/kn_n9_convert.R")
source("R/kn_n9_replay.R")
source("R/kn_n9_runner.R")
source("R/kn_n9_label.R")
source("R/kn_n10_labels.R")
source("R/kn_n10_run.R")

# Reconstruct tail weights, membership and ESS directly from the persisted draws.
base10<-"log/N11_20261216"
collect10<-function(test=FALSE){
 tag<-if(test)"smoke11" else "main11"
 files<-list.files(file.path(base10,tag),pattern="[.]rds$",full.names=TRUE)
 stopifnot(length(files)==if(test)4 else 144)
 stats<-function(z,g){
    v<-rowsum(z,g,reorder=FALSE)[,1]/sum(z)
    c(1/sum(v*v),max(v))
 }
 U<-list();audit<-list();damage<-list();probes<-list();CP<-list()
 for(file in files){
    a<-strsplit(sub("[.]rds$","",basename(file)),"_")[[1]]
    p<-a[1];cname<-paste(a[2:3],collapse="_");arm<-as.integer(a[4]);n<-as.integer(a[5])
    meta<-data.frame(phase=p,case=cname,arm=arm,N=n)
    z<-readRDS(file);readit<-function(folder,q)readRDS(file.path(folder,paste0(p,"_",cname,"_",q,"_",n,".rds")))
    stopifnot(length(z$w)==4*n,abs(sum(z$w)-1)<1e-9,length(z$curves)==3)
    if(!arm){
       old<-readit("log/N9_20261216/main9",1)
       stopifnot(all(old$id==z$id),all(old$code==z$code),all(old$J==z$J),max(abs(old$w-z$w))<1e-10)
       for(j in 1:3)stopifnot(max(abs(old$curves[[j]]$fit[1:6,1:4]-z$curves[[j]]$fit[1:6,1:4]))<1e-7)
    }
    ref<-z$protection
    stem<-paste(p,cname,n,sep=":")
    info<-U[[stem]]
    if(is.null(info)){
       P<-readRDS(file.path(base10,"extend11",paste0(p,"_",cname,".rds")))
       info<-list(pilot=P$monitor,tail=P$tailflags,ids=ref$ids,active=numeric(),weak=numeric())
    }
    stopifnot(identical(info$ids,ref$ids))
    info$active<-union(info$active,ref$ids[apply(ref$P,1,max)>=.01])
    info$weak<-union(info$weak,ref$ids[apply(ref$P>=.001 & ref$E<50,1,any)])
    cand<-unique(z$code)
    ixCode<-match(z$code,cand)
    for(ii in 1:5){
       w0<-z$w
       if(ii<=4){
          w0[-((ii-1)*n+seq_len(n))]<-0
          w0<-w0/sum(w0)
       }
       r<-as.numeric(rowsum(w0,ixCode,reorder=TRUE))
       ess<-r^2/pmax(as.numeric(rowsum(w0*w0,ixCode,reorder=TRUE)),1e-300)
       info$weak<-union(info$weak,cand[(r>=.001 & ess<50)|r>=.01])
       for(h in z$curves){
          q<-if(ii==5)h$pooled else h$individual
          q[w0==0,]<-0
          stopifnot(max(abs(drop(w0%*%q)-.025))<1e-7)
          ss<-rowsum(w0*q,ixCode,reorder=TRUE)
          info$tail<-union(info$tail,cand[pmax(ss[,1],ss[,2])>=.00025])
       }
    }
    U[[stem]]<-info
    for(i in 1:4){
       I<-(i-1)*n+seq_len(n);w<-z$w[I]/sum(z$w[I]);root<-z$id[I];group<-z$G[I];pop<-z$pop[I];region<-z$J[I]
       stopifnot(all(root%in%I),length(unique(root))==nrow(unique(cbind(root,region,pop,group))))
       m<-max(region)
       p1<-z$start[[i]][9+seq_len(m),8]
       p0<-as.numeric(rowsum(z$w,z$J))
       err0<-max(abs(rowsum(w,region)-p1))
       v<-w*p0[region]/p1[region]
       stopifnot(abs(sum(v)-1)<1e-8,err0<1e-7,max(abs(rowsum(v,region)-p0))<1e-8)
       for(h in z$curves)for(side in 1:2){
          prob<-h$grid[I,side]
          q<-rowsum(prob*w,region)[,1]/p1
          stopifnot(abs(sum(q*p0)-sum(prob*v))<1e-8)
          CP[[length(CP)+1L]]<-data.frame(meta,stream=i,site=h$j,side=side,
             region=seq_len(m),mass=p1,common=p0,conditional=q,fixed=h$fit[c(4,6)[side],16+i],
             threshold=h$at[side],mass_error=err0)
          prob<-h$individual[I,side]
          missing<-which(!is.finite(prob))
          if(length(missing)){
             stopifnot(all(w[missing]==0),all(is.na(prob[missing])))
             cat("ZERO11",basename(file),i,h$j,side,length(missing),"\n")
          }
          stopifnot(all(is.finite(prob[w>0])),all(is.finite(w)),min(w)>=0)
          q<-numeric(n)
          q[w>0]<-w[w>0]*prob[w>0]
          if(abs(sum(q)-.025)>=1e-7)stop(paste(file,i,h$j,side,sum(q)))
          u<-rowsum(q,root,reorder=FALSE)
          id<-as.integer(rownames(u)[which.max(u)])
          hit<-which(root==id)
          r<-region[hit[1]];same<-region==r
          est<-c(sum(q)^2/sum(q*q),stats(q,root),stats(q,pop),stats(q,2L*group+pop),stats(q,region))
          names(est)<-c("te","fe","root_share","rank_ess","rank_share","pop_ess","pop_share","region_ess","region_share")
          stopifnot(est["pop_share"]<=est["rank_share"]+1e-8)
          audit[[length(audit)+1L]]<-data.frame(meta,stream=i,site=h$j,side=side,t(est),
           founder=id-(i-1L)*n,descendants=length(hit),weight=sum(w[hit]),region=r,local=max(u)/sum(q[same]),
           particle=max(q)/sum(q),endpoint=h$fit[c(4,6)[side],i])
       }
    }
 }

 # Restore previously unlisted codes with the same conditional probability law.
 expand<-function(z,ids,d){
   L<-z$protection;k<-match(ids,L$ids)
   E<-L$E[k,1:4,drop=FALSE];p<-L$P[k,,drop=FALSE]
   miss<-which(is.na(k))
   if(length(miss)){
      stopifnot(d==32,!is.null(z$ratio))
      X<-z$ratio;b<-p9_decode(ids[miss],d)
      a<-exp(crossprod(1*b,plogis(X,log.p=TRUE))+crossprod(1*!b,plogis(-X,log.p=TRUE)))
      for(i in 1:5){
         w<-z$w
         if(i<5){w[-((i-1)*n+seq_len(n))]<-0;w<-w/sum(w)}
         q<-drop(a%*%w)
         p[miss,i]<-q
         if(i<5)E[miss,i]<-q^2/pmax(drop((a*a)%*%(w*w)),1e-300)
      }
   }
   for(i in 1:4){
      ii<-which(p[,i]<1e-80|E[,i]<.99999)
      if(length(ii)){
          stopifnot(!is.null(z$ratio))
          I<-(i-1L)*n+seq_len(n)
          w<-z$w[I]/sum(z$w[I])
          b<-p9_decode(ids[ii],d);X<-z$ratio[,I,drop=FALSE]
          logp<-sweep(crossprod(1*b,plogis(X,log.p=TRUE))+crossprod(1*!b,plogis(-X,log.p=TRUE)),2,log(w),"+")
          mx<-apply(logp,1,max)
          q<-exp(logp-mx)
          eff<-rowSums(q)^2/rowSums(q*q)
          stopifnot(all(is.finite(eff)),min(eff)>.99999,max(eff)<=length(I)+1e-6)
          cat("TINY11",pmin(d,32L),i,length(ii),min(mx),max(abs(eff-E[ii,i])),"\n")
          E[ii,i]<-eff
      }
   }
   stopifnot(all(is.finite(E)),all(is.finite(p)),max(colSums(p))<=1+1e-7)
   list(E=E,P=p)
 }
 for(stem in names(U)){
    a<-strsplit(stem,":")[[1]]
    p<-a[1];cname<-a[2];n<-as.integer(a[3]);d<-as.numeric(sub("_B1","",cname))
    info<-U[[stem]]
    ids<-sort(unique(c(info$pilot,info$tail,info$active,info$weak)))
    arms<-if(test)c(0L,7L) else 0:7
    Z<-lapply(arms,function(arm)expand(readit(file.path(base10,tag),arm),ids,d))
    ref<-Z[[1]];F<-ref$E
    ma<-Reduce("|",lapply(Z,function(x)apply(x$P,1,max)>=.01))
    ok<-apply(F,1,min)>=50;min0<-apply(F,1,min)
    for(k in seq_along(arms)){
       meta<-data.frame(phase=p,case=cname,arm=arms[k],N=n)
       sub<-Z[[k]];E<-sub$E;now<-apply(E,1,min)
       drop<-now<50;weaker<-now<.8*min0
       for(what in c("material","pilot","tail","combined")){
         take<-switch(what,material=ma,pilot=ids%in%info$pilot,tail=ids%in%info$tail,combined=rep(TRUE,length(ids)))
         damage[[length(damage)+1L]]<-data.frame(meta,criterion=what,codes=sum(take),baseline=sum(take&ok),
             lost=sum(take&ok&drop),weak=sum(take&!ok),worse=sum(take&!ok&weaker),gained=sum(take&!ok&!drop),
             paired=sum(take&F>=50&E<50),weakpaired=sum(take&F<50&E<.8*F),
             pmax=max(c(0,abs(sub$P[take,,drop=FALSE]-ref$P[take,,drop=FALSE]))),
             minESS=min(c(Inf,now[take])),missing=sum(take&apply(sub$P,1,max)<=0))
       }
       probes[[length(probes)+1L]]<-data.frame(meta,code=ids,material=ma,pilot=ids%in%info$pilot,
           tail=ids%in%info$tail,p=sub$P[,5],p0=ref$P[,5],base=min0,now=now,lost=ok&drop,worse=!ok&weaker,
           paired=rowSums(F>=50&E<50),weakpaired=rowSums(F<50&E<.8*F),p1=sub$P[,1],p2=sub$P[,2],p3=sub$P[,3],p4=sub$P[,4])
    }
 }
 write10<-function(x,f){
   a<-do.call(rbind,x)
   dest<-file.path(Sys.getenv("KN11_DIR"),paste0(f,".tsv"));stopifnot(!file.exists(dest))
   write.table(a,dest,sep="\t",quote=FALSE,row.names=FALSE)
   cat("REBUILT11",f,nrow(a),"\n")
 }
 write10(audit,"anatomy");write10(damage,"loss");write10(probes,"codes");write10(CP,"reweight")
}

collect10(TRUE)
kn_run2_assert_guard()
cat("END11 rehearse11\n")
