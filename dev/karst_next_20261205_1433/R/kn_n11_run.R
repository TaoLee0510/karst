s11_score<-function(B,P,H,F,ph,arm,n,Z,draw,anchor,verify){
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
 held<-e8_weights(B,D,W,TRUE)$M[,c(5:8,13)]
 result<-t10_fit(B,D,W,key,P,held,verify)
 ratio<-NULL
 if(B$n==32L){
   er<-W$X[B$V$g,,drop=FALSE]-B$D%*%W$X[B$V$coef,,drop=FALSE]
   vv<-exp(2*W$z[3,])
   ratio<-sweep(sweep(er*er,2,.5*(1/vv-1/(vv+.35^2)),"*"),2,log(.05/.95)+.5*log(vv/(vv+.35^2)),"+")
   stopifnot(all(is.finite(ratio)))
 }
 storage<-list(id=W$id,w=W$w,start=lapply(D,"[[","C"),code=p9_code(W$b),
    J=result$weights$J,G=unlist(lapply(D,"[[","G")),pop=unlist(lapply(D,"[[","pop")),
    curves=result$curves,protection=mon,ratio=ratio)
 file<-file.path(Sys.getenv("KN11_DIR"),paste0(gsub(":","_",key),".rds"))
 stopifnot(!file.exists(file))
 saveRDS(storage,file)
 sig<-n1_hash(list(W$X,W$b,W$z,W$w))
 cpu<-clock_n2()-tic-result$audit
 cat("CHECKCDF9",key,result$audit,"\n")
 cat("TIME9",key,draw,0,cpu,result$cost,sig,"\n")
 mon
}
s11_job<-function(B,ph,selected,ns=c(256L,1024L,4096L),arms=0:7,test=FALSE){
 start<-clock_n2()
 P<-readRDS(file.path("log/N11_20261216/extend11",paste0(e8_key(B),".rds")))
 stopifnot(P$key==e8_key(B))
 F<-if(B$fixed)e8_challenge(B) else NULL
 cat("BEGIN9",ph,B$key,n1_hash(P),B$setup11+clock_n2()-start,P$cost,P$pilot9,P$pilot10,P$pilot11,"\n")
 P$labels<-data.frame(code=sort(unique(c(P$labels$code,P$monitor))))
 for(n in ns){
   anchor<-NULL
   for(arm in arms){
      tm<-clock_n2()
      A<-if(arm%in%c(1,4,5,7))selected[1] else 0L
      b<-if(arm%in%c(2,4,6,7))selected[2] else 0L
      C<-if(arm%in%c(3,5,6,7))selected[3] else 0L
      Design<-c11_design(B,P,n,C)
      H<-lapply(1:4,function(i){
          key<-paste(if(test)"eng11" else ph,B$key,arm,n,i,sep=":")
          if(arm==0)s9_anchor(B,P,n,i,ph) else s11_run(B,P,Design,key,A,b)
      })
      if(arm==0){
          old<-read.delim("log/N8_20261216/final/sparse.tsv",stringsAsFactors=FALSE)
          rr<-old[old$phase==ph&old$case==B$key&old$arm==6&old$N==n,]
          W<-s7_join(H);s<-n1_hash(list(W$X,W$b,W$z,W$w))
          cat("VERIFY9",ph,B$key,n,s,rr$hash,W$logE,rr$Z,"\n")
          stopifnot(nrow(rr)==1L,rr$hash==s,abs(W$logE-rr$Z)<1e-7)
      }
      draw<-clock_n2()-tm
      ans<-s11_score(B,P,H,F,ph,arm,n,NULL,draw,anchor,test)
      if(arm==0)anchor<-ans
   }
 }
 cat("DONE11",ph,B$key,"\n")
}

