# Sparse evaluator with paired parent normalizer substitutions.
t10_fit<-function(B,D,W,key,P,paired,verify=FALSE){
 tic<-clock_n2();A<-e8_weights(B,D,W,TRUE);M<-A$M
 idx<-unlist(lapply(D,"[[","G"))
 S<-p9_weights(A$J,idx,M[,1:4,drop=FALSE],W$w)
 # Paired stream CDFs and three single-factor perturbations.
 M<-cbind(M[,1:4,drop=FALSE],S$mass,S$assign,S$shape,paired,W$w)
 G<-ncol(M);n<-length(D[[1]]$w);J<-A$J;m<-length(A$p0)
 ii<-split(seq_along(J),rep(1:4,each=n))
 s<-0L;res<-list();sites<-which(B$obs);audit<-0
 for(j in sites){
   s<-s+1L;mask<-p9_allow(W$b,j,J,D[[1]]$sub)
   y<-W$F[,s]
   at<-if(is.null(P))numeric() else P$tailpts[s,]
   h<-n8_curve(B,W$X,W$z,j,M,mask,at)
   gap<-NA_real_
   if(verify||n>=4096L){
      tic2<-clock_n2()
      hi<-n8_curve(B,W$X,W$z,j,M[,c(1:4,G)],mask,at,2L)
      gap<-max(abs(h[[1]][c(1,3,4,6),c(1:4,G)]-hi[[1]][c(1,3,4,6),]))
      audit<-audit+(clock_n2()-tic2)
   }
   stopifnot(all(is.finite(h[[1]])),max(abs(drop(W$w%*%h[[4]])-.025))<1e-7)
   cats<-matrix(0,5,6)
   for(i in c(1:4,G)){
      q<-h[[1]][1:6,i]
      u<-if(i==G)seq_along(J) else ii[[i]]
      i5<-if(i==G)5L else i
      w<-M[u,i];z<-if(i==G)h[[4]] else h[[5]][u,,drop=FALSE]
      z[w==0,]<-0
      stopifnot(all(is.finite(z)),max(abs(c(w%*%z)-.025))<1e-7)
      ess<-apply(z,2,function(p)e8_ess(w*p))
      anc<-apply(z,2,function(p)s7_anc(w*p,W$id[u])[3])
      emp<-r_vector(w,y[u])
      et<-c(e8_ess(w*(y[u]<=emp[4])),e8_ess(w*(y[u]>=emp[5])))
      cats[i5,]<-q
      cat("FIT8",key,j,i5,q,ess,anc,emp,et,gap,"\n")
      if(i<=4){
        for(l in 1:2){
           tv<-w*z[,l];root<-W$id[u];pop<-D[[i]]$pop
           fc<-rowsum(tv,root,reorder=FALSE);founder<-as.numeric(rownames(fc)[which.max(fc)])
           pick<-which(root==founder)
           stopifnot(length(unique(J[u][pick]))==1)
           cat("TRACE10",key,i,j,l,ess[l],anc[l],max(fc)/sum(tv),s7_anc(tv,pop)[4],
              founder,length(pick),sum(w[pick]),J[u][pick[1]],max(tv)/sum(tv),"\n")
        }
        m1<-h[[1]][c(4,6),4+i];m2<-h[[1]][c(4,6),8+i];m3<-h[[1]][c(4,6),12+i]
        q0<-h[[1]][c(4,6),G]
        interaction<-q[c(4,6)]-m1-m2-m3+2*q0
        cat("SUB9",key,j,i,m1,m2,m3,interaction,"\n")
      }
   }
   if(ncol(paired)>0L){
      for(i in 1:5){
         from<-h[[1]][c(1,3,4,6),if(i==5)G else i];to<-h[[1]][c(1,3,4,6),16+i]
         cat("REPLACE10",key,i,j,from,to,"\n")
      }
   }
   for(l in 1:2){
      p<-h[[4]][,l]
      for(r in seq_len(m)){
         u<-which(J==r)
         v<-W$w[u]*p[u]
         cat("TAIL8",key,j,l,r,A$p0[r],sum(v),e8_ess(v),s7_anc(v,W$id[u])[3],"\n")
      }
   }
   res[[s]]<-list(j=j,mask=mask,at=at,grid=h[[3]],pooled=h[[4]],individual=h[[5]],fit=h[[1]])
 }
 list(weights=A,curves=res,cost=clock_n2()-tic-audit,audit=audit)
}

t10_score<-function(B,P,H,F,ph,arm,n,Z,draw,anchor,verify){
 tic<-clock_n2()
 key<-paste(ph,B$key,arm,n,sep=":")
 D<-lapply(1:4,function(i){
    p<-s9_apply(B,H[[i]],paste(key,i,sep=":"))
    p$anchor<-H[[i]]$key
    p
 })
 W<-s7_join(D)
 l<-t10_labels(B,D,W,key,"conditional")
 x<-t10_exact(B,P,D,W,key)
 mon<-t10_protection(B,l,x,anchor,key)
 if(B$fixed)e8_fixed(B,D,F,key)
 paired<-matrix(nrow=4*n,ncol=0);extra<-NULL
 if(!is.null(Z)){
   J<-unlist(lapply(D,"[[","J"))
   paired<-matrix(0,4*n,5)
   logs<-numeric(4)
   extra<-lapply(1:4,function(i){
      u<-(i-1L)*n+seq_len(n)
      y<-s9_apply(B,H[[i]],paste(key,i,sep=":"),Z[[i]])
      stopifnot(identical(y$id,D[[i]]$id),identical(y$b,D[[i]]$b))
      paired[u,i]<<-y$w
      logs[i]<<-y$logE
      for(g in unique(y$J)){
         ix<-which(y$J==g)
         stopifnot(max(abs(y$w[ix]/sum(y$w[ix])-D[[i]]$w[ix]/sum(D[[i]]$w[ix])))<1e-9)
      }
      for(k in seq_along(e8_stops)){
         v<-D[[i]]$C[,k];b<-y$C[,k]
         ii<-9+e8_grid(B)$num
         take<-ii[pmax(v[ii],b[ii])>=.01]
         cat("MASS10",key,i,k,b[1]-v[1],max(abs(b[-1]-v[-1])),
             max(abs(b[1]+log(b[take])-v[1]-log(v[take]))),"\n")
      }
      y$C
   })
   paired[,5]<-paired[,1:4]%*%exp(logs-n4_lse(logs))
   stopifnot(max(abs(colSums(paired)-1))<1e-8)
 }
 result<-t10_fit(B,D,W,key,P,paired,verify)
 storage<-list(id=W$id,w=W$w,start=lapply(D,"[[","C"),code=p9_code(W$b),
     J=result$weights$J,G=unlist(lapply(D,"[[","G")),pop=unlist(lapply(D,"[[","pop")),
     curves=result$curves,extra=extra,paired=paired,protection=mon)
 file<-file.path(Sys.getenv("KN10_DIR"),paste0(gsub(":","_",key),".rds"))
 stopifnot(!file.exists(file))
 saveRDS(storage,file)
 sig<-n1_hash(list(W$X,W$b,W$z,W$w))
 cpu<-clock_n2()-tic-result$audit
 cat("CHECKCDF9",key,result$audit,"\n")
 cat("TIME9",key,draw,0,cpu,result$cost,sig,"\n")
 mon
}
t10_job<-function(B,ph,ns=c(256L,1024L,4096L),arms=0:7,test=FALSE){
 start<-clock_n2()
 P<-readRDS(file.path("log/N10_20261216/train10",paste0(e8_key(B),".rds")))
 stopifnot(P$key==e8_key(B))
 F<-if(B$fixed)e8_challenge(B) else NULL
 cat("BEGIN9",ph,B$key,n1_hash(P),B$setup10+clock_n2()-start,P$cost,P$pilot9,P$pilot10,"\n")
 for(n in ns){
   anchor<-NULL
   Z<-if(test)lapply(1:4,function(i)readRDS(file.path("log/N9_20261216/power9",paste0(P$key,"_",n,"_",i,".rds")))) else
      lapply(1:4,function(i)readRDS(file.path("log/N10_20261216/thermal10",paste0(P$key,"_",n,"_",i,".rds"))))
   if(!test)for(i in 1:4)stopifnot(Z[[i]]$key==paste("temp10","score",P$key,"refined",n,i,sep=":"))
   for(arm in arms){
      tm<-clock_n2()
      A<-if(arm%in%c(1,4,5,7))3L else 0L
      b<-if(arm%in%c(2,4,6,7))4L else 0L
      C<-if(arm%in%c(3,5,6,7))3L else 0L
      Design<-t10_design(B,P,n,A,b)
      H<-lapply(1:4,function(i){
          key<-paste(if(test)"eng10" else ph,B$key,arm,n,i,sep=":")
          if(arm==0)s9_anchor(B,P,n,i,ph) else t10_run(B,P,Design,key,b>0,C)
      })
      if(arm==0){
          old<-read.delim("log/N8_20261216/final/sparse.tsv",stringsAsFactors=FALSE)
          rr<-old[old$phase==ph&old$case==B$key&old$arm==6&old$N==n,]
          W<-s7_join(H);s<-n1_hash(list(W$X,W$b,W$z,W$w))
          cat("VERIFY9",ph,B$key,n,s,rr$hash,W$logE,rr$Z,"\n")
          stopifnot(nrow(rr)==1L,rr$hash==s,abs(W$logE-rr$Z)<1e-7)
      }
      draw<-clock_n2()-tm
      ans<-t10_score(B,P,H,F,ph,arm,n,Z,draw,anchor,test)
      if(arm==0)anchor<-ans
   }
 }
 cat("DONE10",ph,B$key,"\n")
}
