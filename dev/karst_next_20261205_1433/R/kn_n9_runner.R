# Sparse evaluator with paired parent normalizer substitutions.
s9_fit<-function(B,D,W,regional,key,P=NULL,verify=FALSE){
 tic<-clock_n2();A<-e8_weights(B,D,W,regional);M<-A$M
 idx<-unlist(lapply(D,"[[","G"))
 S<-p9_weights(A$J,idx,M[,1:4,drop=FALSE],W$w)
 # Paired stream CDFs and three single-factor perturbations.
 M<-cbind(M[,1:4,drop=FALSE],S$mass,S$assign,S$shape,W$w)
 G<-ncol(M);n<-length(D[[1]]$w);J<-A$J;m<-length(A$p0)
 ii<-split(seq_along(J),rep(1:4,each=n))
 s<-0L;res<-list();sites<-which(B$obs);audit<-0
 for(j in sites){
   s<-s+1L;mask<-p9_allow(W$b,j,J,D[[1]]$sub)
   y<-W$F[,s]
   at<-if(is.null(P))numeric() else P$tailpts[s,]
   h<-n8_curve(B,W$X,W$z,j,M,mask,at)
   gap<-NA_real_
   if(verify||n==4096L){
      tic2<-clock_n2()
      hi<-n8_curve(B,W$X,W$z,j,M,mask,at,2L)
      gap<-max(abs(h[[1]][c(1,3,4,6),]-hi[[1]][c(1,3,4,6),]))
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
        m1<-h[[1]][c(4,6),4+i];m2<-h[[1]][c(4,6),8+i];m3<-h[[1]][c(4,6),12+i]
        q0<-h[[1]][c(4,6),G]
        interaction<-q[c(4,6)]-m1-m2-m3+2*q0
        cat("SUB9",key,j,i,m1,m2,m3,interaction,"\n")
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

s9_score<-function(B,P,H,F,ph,arm,n,Z,draw,verify=FALSE){
 tic<-clock_n2()
 key<-paste(ph,B$key,arm,n,sep=":")
 D<-lapply(1:4,function(i){
    p<-s9_apply(B,H[[i]],paste(key,i,sep=":"),if(is.null(Z))NULL else Z[[i]])
    p$anchor<-H[[i]]$key
    p
 })
 W<-s7_join(D)
 e8_labels(B,D,W,key,"conditional")
 if(!verify)s9_labels(B,P,D,W,key)
 if(B$fixed)e8_fixed(B,D,F,key)
 result<-s9_fit(B,D,W,TRUE,key,P,verify)
 # No forked archives of the full physical state. Store recombination inputs and hashes.
 storage<-list(id=W$id,w=W$w,start=lapply(D,"[[","C"),code=p9_code(W$b),
              J=result$weights$J,G=unlist(lapply(D,"[[","G")),curves=result$curves)
 file<-file.path(Sys.getenv("KN9_DIR"),paste0(gsub(":","_",key),".rds"))
 stopifnot(!file.exists(file))
 saveRDS(storage,file)
 sig<-n1_hash(list(W$X,W$b,W$z,W$w))
 cpu<-clock_n2()-tic-result$audit
 cat("CHECKCDF9",key,result$audit,"\n")
 extra<-if(is.null(Z))0 else sum(vapply(Z,"[[",0,"cost"))
 cat("TIME9",key,draw,extra,cpu,result$cost,sig,"\n")
}
s9_task<-function(B,P,F,ph,base,n,Z,test=FALSE){
 t<-clock_n2()
 a<-if(base%in%c(2L,5L))3L else 0L
 b<-base%in%c(3L,5L)
 Design<-s9_design(B,P,n,a,b)
 H<-lapply(1:4,function(i){
    key<-paste(if(test)"check" else ph,B$key,base,n,i,sep=":")
    if(base==1L)s9_anchor(B,P,n,i,ph) else s9_run(B,P,Design,key,b)
 })
 if(base==1L){
    old<-read.delim("log/N8_20261216/final/sparse.tsv",stringsAsFactors=FALSE)
    r<-old[old$phase==ph&old$case==B$key&old$arm==6&old$N==n,]
    W<-s7_join(H)
    s<-n1_hash(list(W$X,W$b,W$z,W$w))
    cat("VERIFY9",ph,B$key,n,s,r$hash,W$logE,r$Z,"\n")
    stopifnot(nrow(r)==1L,r$hash==s,abs(W$logE-r$Z)<1e-7)
 }
 elapsed<-clock_n2()-t
 s9_score(B,P,H,F,ph,base,n,NULL,elapsed,test)
 if(!is.null(Z)&&base!=2L)s9_score(B,P,H,F,ph,if(base==1L)4L else if(base==3L)6L else 7L,n,Z,elapsed,test)
}
s9_job<-function(x,loc,arms,ns,tag,test=FALSE){
 t<-clock_n2()
 ph<-if(loc==0L)"main" else paste0("fixed",loc)
 B<-e8_case(x,loc);P<-readRDS(s9_file(B));stopifnot(P$key==e8_key(B))
 F<-if(B$fixed)e8_challenge(B) else NULL
 cat("BEGIN9",ph,B$key,n1_hash(P),clock_n2()-t,P$cost,P$pilot9,"\n")
 for(n in ns){
   Z<-if(test)NULL else lapply(1:4,function(i)readRDS(file.path("log/N9_20261216",tag,paste0(P$key,"_",n,"_",i,".rds"))))
   if(!is.null(Z))for(i in 1:4)stopifnot(Z[[i]]$key==paste("temp9","score",P$key,"refined",n,i,sep=":"))
   for(base in arms)s9_task(B,P,F,ph,base,n,Z,test)
 }
 cat("DONE9",ph,B$key,"\n")
}
