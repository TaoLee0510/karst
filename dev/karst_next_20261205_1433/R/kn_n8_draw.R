# N8 sparse arm and bridge measurements.
e8_policy<-function(arm)switch(as.character(arm),"2"="equal","3"="equal","4"="Z","5"="tail","6"="joint","8"="mass")
e8_combine<-function(B,H,key,G,coarse=NULL){
 m<-nrow(G)
 a<-H[[1]];b<-H[[2]]
 W<-s7_join(list(a$W,b$W))
 W$key<-key
 W$island<-exp(c(a$W$logE,b$W$logE)-W$logE)/2
 le<-vapply(1:m,function(j)n4_lse(c(a$le[j],b$le[j]))-log(2),0)
 stopifnot(abs(n4_lse(le)-W$logE)<1e-8)
 W$C<-sapply(1:8,function(i){
   u<-a$cp[,i];v<-b$cp[,i];l<-n4_lse(c(u[1],v[1]))
   c(l-log(2),(u*exp(u[1]-l)+v*exp(v[1]-l))[2:(29+2*B$n)])
 })
 diag<-matrix(NA_real_,m,12)
 for(j in 1:m){
   stopifnot(identical(a$t[[j]],b$t[[j]]))
   r<-z8_evidence(a$t[[j]],a$L[[j]],b$L[[j]],log(G$m[j]),coarse=if(is.null(coarse))NULL else coarse[[j]])
   stopifnot(abs(tail(r$forward,1)-a$le[j])<1e-7)
   diag[j,]<-r$summary
   cat("BRIDGE8",key,G$num[j],G$m[j],a$le[j],b$le[j],le[j],exp(le[j]-W$logE),r$summary,a$cess[j],b$cess[j],a$ess[j],b$ess[j],"\n")
   cat("CHECKREG8",key,G$num[j],a$cp[29+2*B$n+j,],b$cp[29+2*B$n+j,],"\n")
   if(!isTRUE(r$valid))cat("BADOVERLAP8",key,G$num[j],"\n")
 }
 W$regional<-le;W$diag<-diag
 W
}
e8_draw<-function(B,P,arm,n,i,phase,detail=FALSE){
 if(arm%in%c(0L,1L,7L)){
    aa<-c(3L,5L,7L)[match(arm,c(0L,1L,7L))]
    W<-s7_draw(B,aa,n,i,phase)
    W$anchor<-W$key
    W$key<-paste(phase,B$key,arm,n,i,sep=":")
    return(W)
 }
 key<-paste(phase,B$key,arm,n,i,sep=":")
 g<-e8_grid(B)
 counts<-e8_allocate(P,n,e8_policy(arm))
 grid<-if(arm==2L)rep(list(P$common),nrow(g)) else P$grid
 reps<-if(arm==2L)1L else P$reps
 H<-lapply(1:2,function(j)e8_path(B,counts,paste(key,j,sep=":"),grid=grid,reps=reps,
                   focus=if(arm==6L)P$focus else NULL,detail=detail))
 e8_combine(B,H,key,g)
}
e8_refine<-function(B,P){
 g<-e8_grid(B);m<-nrow(g);counts<-rep(512L%/%m,m)
 for(l in 0:2){
   grid<-lapply(P$grid,z8_grid,refine=l)
   coarse<-if(l>0)lapply(P$grid,z8_grid,refine=l-1L) else NULL
   for(i in 1:4){
    key<-paste("precision",P$key,l,i,sep=":")
    H<-lapply(1:2,function(j)e8_path(B,counts,paste(key,j,sep=":"),grid=grid,reps=P$reps))
    W<-e8_combine(B,H,key,g,coarse)
    V<-e8_path(B,counts*2L,paste0(key,":independent"),grid=grid,reps=1L,ais=TRUE)
    for(j in 1:m)cat("AISREG8",key,g$num[j],V$le[j],V$ess[j],"\n")
    cat("TI8",key,W$logE,n4_lse(W$diag[,3]),n4_lse(W$diag[,4]),V$W$logE,"\n")
   }
 }
}
