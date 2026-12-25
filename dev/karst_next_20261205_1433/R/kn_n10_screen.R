t10_screen<-function(B,stage,whicharms=NULL){
 P<-readRDS(file.path("log/N10_20261216/train10",paste0(e8_key(B),".rds")))
 n<-1024L
 if(is.null(whicharms))whicharms<-switch(stage-1L,0:4,0:6,0:3)
 for(j in whicharms){
   A<-if(stage==2)min(3L,j) else 0L
   bb<-if(stage==3)j else 0L
   C<-if(stage==4)j else 0L
   R<-if(stage==2&&j==4)4L else 2L
   start<-clock_n2()
   if(bb<5)D<-t10_design(B,P,n,A,bb,R)
   for(i in 1:4){
     key<-paste("screen10",P$key,stage,j,i,sep=":")
     Z<-if(bb<5)t10_run(B,P,D,key,bb>0,C) else t10_defensive(B,P,n,key,if(j==5).75 else .5)
     V<-s9_apply(B,Z,key)
     stopifnot(length(V$w)==n,length(unique(V$pop))>=2,max(V$id)<=n)
     h<-s7_alloc(B,V)
     for(no in c(16,if(B$n==32)2^26)){
        u<-h$labs[h$labs[,1]==no,]
        cat("REGCODE10",key,no,u[2],u[2]^2/u[3],u[4],"\n")
     }
     for(site in which(B$obs)){
       mask<-t10_mask(V,site)
       f<-n8_curve(B,V$X,V$z,site,matrix(V$w),mask)
       for(l in 1:2){
         x<-V$w*f[[4]][,l]
         stopifnot(abs(sum(x)-.025)<1e-7)
         cat("PILOTTAIL10",key,site,l,f[[1]][c(4,6)[l],1],e8_ess(x),s7_anc(x,V$id)[3:4],s7_anc(x,V$pop)[4],"\n")
       }
     }
     cat("PILOT10",key,n,V$logE,h$rb[6],e8_ess(V$w),max(V$w),V$regional,"\n")
   }
   cat("PPRICE10",P$key,stage,j,clock_n2()-start,"\n")
 }
}
