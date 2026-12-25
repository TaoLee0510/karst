# Pilot comparison. Costs are measured over four independent outer streams.
s11_screen<-function(B,stage){
 P<-readRDS(file.path("log/N11_20261216/train11",paste0(e8_key(B),".rds")))
 n<-if(stage==4L)4096L else 1024L
 for(j in switch(stage-1L,0:3,0:8,0:4)){
    A<-if(stage==2L)j else 0L;F<-if(stage==3L)j else 0L;Cw<-if(stage==4L)j else 0L
    tm<-clock_n2();D<-c11_design(B,P,n,Cw)
    L<-lapply(1:4,function(i){
       key<-paste("screen11",P$key,stage,j,i,sep=":")
       V<-s9_apply(B,s11_run(B,P,D,key,A,F),key)
       stopifnot(length(V$w)==n,max(V$id)<=n,length(unique(V$pop))==2L)
       h<-s7_alloc(B,V);lab<-h$labs;ix<-which(lab[,2]>=.0001|lab[,1]%in%P$labels$code)
       for(k in ix)cat("PCODE11",key,lab[k,1],lab[k,2],lab[k,2]^2/max(lab[k,3],1e-300),"\n")
       cat("PILOT11",key,n,V$logE,h$rb[6],e8_ess(V$w),max(V$w),V$regional,"\n")
       V
    })
    W<-s7_join(L);weights<-e8_weights(B,L,W,TRUE)
    M<-weights$M[,c(1:8,13)]
    for(site in which(B$obs)){
       mask<-p9_allow(W$b,site,weights$J,D$keys)
       h<-n8_curve(B,W$X,W$z,site,M,mask)
       for(i in 1:4)for(l in 1:2){
          v<-L[[i]];ii<-(i-1L)*n+seq_len(n);x<-h[[5]][ii,l];x[v$w==0]<-0
          x<-v$w*x;stopifnot(abs(sum(x)-.025)<1e-7)
          cat("PILOTTAIL11",v$key,site,l,h[[1]][c(4,6)[l],i],h[[1]][c(4,6)[l],4+i],
             e8_ess(x),s7_anc(x,v$id)[3:4],s7_anc(x,v$pop)[4],"\n")
       }
    }
    cat("PRICE11",P$key,stage,j,clock_n2()-tm,"\n")
 }
}
