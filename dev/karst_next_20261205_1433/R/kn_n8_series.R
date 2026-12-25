# Prespecified evaluator for one arm, using private development inputs.
e8_main<-function(B,P,a,n,ph,F=NULL,verify=FALSE){
 tic<-clock_n2();key<-paste(ph,B$key,a,n,sep=":")
 D<-lapply(1:4,function(i)e8_draw(B,P,a,n,i,ph,n==4096L))
 W<-s7_join(D);paths<-clock_n2()-tic
 hash<-n1_hash(list(W$X,W$b,W$z,W$w))
 hold<-0;status<-"none"
 if(a%in%c(0,1,7)){
    old<-if(a==0)3L else if(a==1)5L else 7L
    ref<-file.path("log/N7_20261216/final/sparse.tsv")
    q<-read.delim(ref,stringsAsFactors=FALSE)
    h<-q[q$phase==ph&q$case==B$key&q$arm==old&q$N==n,]
    stopifnot(nrow(h)==1,hash==h$hash,abs(W$logE-h$logZ)<1e-7)
    if(a==1&&ph=="main"){
      hold<-h$local
      status<-if(h$gap>1e-7)"quarantined" else "replayed"
    }
    cat("ANCHOR8",key,old,hash,W$logE,hold,status,"\n")
 }
 e8_labels(B,D,W,key,if(a==7)"direct" else "conditional")
 if(B$fixed)e8_fixed(B,D,F,key)
 res<-e8_fit(B,D,W,a%in%2:6,key,P,verify)
 # Save physical draws, label and scale states, ancestors, stream and
 # counterfactual weights, regional summaries and every endpoint.
 dst<-file.path(Sys.getenv("KN8_DIR"),paste0("sample_",ph,"_",B$n,"_",a,"_",n,".rds"))
 stopifnot(!file.exists(dst))
 saveRDS(list(key=key,X=W$X,b=W$b,z=W$z,F=W$F,id=W$id,fit=res),dst,compress=FALSE)
 cat("PRICE8",key,paths,res$cost,clock_n2()-tic,hold,status,hash,"\n")
}
e8_series<-function(p,loc,a,doses=c(256L,1024L,4096L)){
 start<-clock_n2();B<-e8_case(p,loc)
 name<-e8_key(B)
 ph<-if(loc)paste0("fixed",loc) else "main"
 F<-if(loc)e8_challenge(B) else NULL
 P<-readRDS(file.path(Sys.getenv("KN8_TRAIN"),paste0(name,".rds")))
 stopifnot(P$key==name)
 cat("SETUP8",name,a,n1_hash(P),P$cost,clock_n2()-start,n1_hash(B$A),"\n")
 for(n in doses)e8_main(B,P,a,n,ph,F)
 cat("END8",name,a,clock_n2()-start,"\n")
}
