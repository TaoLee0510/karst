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

# Reconstruct tail weights, membership and ESS directly from the persisted draws.
base10<-"log/N10_20261216"
collect10<-function(test=FALSE){
 tag<-if(test)"smoke10" else "main10"
 files<-list.files(file.path(base10,tag),pattern="[.]rds$",full.names=TRUE)
 stopifnot(length(files)==if(test)4 else 144)
 stats<-function(z,g){
    v<-rowsum(z,g,reorder=FALSE)[,1]/sum(z)
    c(1/sum(v*v),max(v))
 }
 audit<-list();damage<-list();probes<-list();CP<-list()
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
    ref<-if(!arm)z$protection else readit(file.path(base10,tag),0)$protection
    sub<-z$protection
    key<-paste(p,cname,sep="_")
    P<-readRDS(file.path(base10,"train10",paste0(key,".rds")))
    M<-P$labels
    stopifnot(identical(sub$ids,ref$ids),all(M$code%in%ref$ids))
    ma<-apply(pmax(sub$P,ref$P),1,max)>=.01
    F<-ref$E[,1:4];E<-sub$E[,1:4]
    ok<-apply(F,1,min)>=50
    drop<-apply(E,1,min)<50
    weaker<-apply(E,1,min)<.8*apply(F,1,min)
    for(what in c("material","pilot","tail","combined")){
       U<-switch(what,material=ma,pilot=ref$ids%in%M$code,tail=ref$ids%in%M$code[M$risk>=.01],
                    combined=ma|ref$ids%in%M$code)
       damage[[length(damage)+1L]]<-data.frame(meta,criterion=what,codes=sum(U),baseline=sum(U&ok),lost=sum(U&ok&drop),
          weak=sum(U&!ok),worse=sum(U&!ok&weaker),gained=sum(U&!ok&!drop),paired=sum(U&F>=50&E<50),
          weakpaired=sum(U&F<50&E<.8*F),pmax=max(c(0,abs(sub$P[U,,drop=FALSE]-ref$P[U,,drop=FALSE]))))
    }
    for(q in which(ma|ref$ids%in%M$code)){
       probes[[length(probes)+1L]]<-data.frame(meta,code=ref$ids[q],material=ma[q],pilot=ref$ids[q]%in%M$code,
         tail=ref$ids[q]%in%M$code[M$risk>=.01],p=sub$P[q,5],p0=ref$P[q,5],base=min(F[q,]),now=min(E[q,]),
         lost=ok[q]&drop[q],worse=!ok[q]&weaker[q],paired=sum(F[q,]>=50&E[q,]<50),weakpaired=sum(F[q,]<50&E[q,]<.8*F[q,]))
    }
    for(i in 1:4){
       I<-(i-1)*n+seq_len(n);w<-z$w[I]/sum(z$w[I]);root<-z$id[I];group<-z$G[I];pop<-z$pop[I];region<-z$J[I]
       stopifnot(all(root%in%I),length(unique(root))==nrow(unique(cbind(root,region,pop,group))))
       v<-z$paired[I,i]
       stopifnot(abs(sum(v)-1)<1e-8)
       gap<-max(vapply(unique(region),function(r){
          x<-which(region==r);max(abs(v[x]/sum(v[x])-w[x]/sum(w[x])))
       },0))
       stopifnot(gap<1e-9)
       m<-max(region);region_rows<-9+seq_len(m)
       p1<-z$start[[i]][region_rows,,drop=FALSE];p2<-z$extra[[i]][region_rows,,drop=FALSE]
       z2<-z$extra[[i]][1,]
       stopifnot(max(abs(colSums(p1)-1),abs(colSums(p2)-1))<1e-8)
       calc<-if(test)"log/N9_20261216/power9" else file.path(base10,"thermal10")
       th<-readRDS(file.path(calc,paste0(key,"_",n,"_",i,".rds")))
       err<-max(abs(sweep(log(p2),2,z2,"+")-th$L))
       err0<-max(abs(rowsum(w,region)-p1[,8]),abs(rowsum(v,region)-p2[,8]))
       stopifnot(err<1e-7,err0<1e-7)
       CP[[length(CP)+1L]]<-data.frame(meta,stream=i,conditional=gap,root_error=err0,L_error=err)
       for(h in z$curves)for(side in 1:2){
          prob<-h$individual[I,side]
          missing<-which(!is.finite(prob))
          if(length(missing)){
             stopifnot(all(w[missing]==0),all(is.na(prob[missing])))
             cat("ZERO10",basename(file),i,h$j,side,length(missing),"\n")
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
 write10<-function(x,f){
   a<-do.call(rbind,x)
   dest<-file.path(Sys.getenv("KN10_DIR"),paste0(f,".tsv"));stopifnot(!file.exists(dest))
   write.table(a,dest,sep="\t",quote=FALSE,row.names=FALSE)
   cat("REBUILT10",f,nrow(a),"\n")
 }
 write10(audit,"anatomy");write10(damage,"loss");write10(probes,"codes");write10(CP,"reweight")
}

collect10(FALSE)
kn_run2_assert_guard()
cat("END10 review102\n")
