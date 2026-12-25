# Reweight whole parents only. Conditional states retain their native SMC weights.
s9_apply<-function(B,W,key,thermal=NULL){
 g<-e8_grid(B);d<-B$n
 W$C<-sapply(1:8,function(l){
    z<-W$cp[[l]]
    a<-if(is.null(thermal))z$L else thermal$L[,l]
    total<-n4_lse(a);p<-exp(a-total)
    q<-drop(z$Q%*%p)
    j<-numeric(16);j[g$num]<-p
    H<-matrix(j,nrow=4)
    c(total,rowSums(H),colSums(H),j,q)
 })
 W$key<-key
 W$logE<-W$C[1,8]
 W$regional<-if(is.null(thermal))W$cp[[8]]$L else thermal$L[,8]
 W$w<-W$base*exp(W$regional[W$J]-W$logE)
 W$island<-as.numeric(rowsum(W$w,W$pop))
 stopifnot(max(abs(c(sum(W$w),sum(W$island))-1))<1e-7,all(is.finite(W$w)),min(W$w)>=0,
   max(abs(s6_catmass(W$w,list(Z=W$z,b=W$b))-W$C[2:(25+d),8]))<1e-7)
 W
}
s9_screen<-function(B,stage){
 P<-readRDS(s9_file(B))
 n<-1024L
 L<-if(stage==2)0:3 else 4:6
 for(a in L){
   tm<-clock_n2()
   rule<-if(a<=3)a else 0L
   split<-a%in%c(4,6);extra<-a%in%c(5,6)
   D<-s9_design(B,P,n,rule,split)
   for(i in 1:4){
     key<-paste("pilot9",P$key,a,i,sep=":")
     W<-s9_apply(B,s9_run(B,P,D,key,extra),key)
     h<-s7_alloc(B,W)
     nn<-s7_anc(W$w,W$id)
     maxF<-0;te<-Inf
     for(j in which(B$obs)){
       mask<-p9_allow(W$b,j,W$J,W$sub)
       v<-n8_curve(B,W$X,W$z,j,matrix(W$w,ncol=1),mask)
       tn<-apply(v[[4]],2,function(y)e8_ess(y*W$w))
       te<-min(te,tn)
       cat("PEND9",key,j,v[[1]][c(4,6),1],tn,"\n")
     }
     cat("PILOT9",key,n,W$logE,h$raw[6],h$rb[6],te,nn[3:4],W$regional,"\n")
   }
   cat("PRICEP9",P$key,a,clock_n2()-tm,"\n")
 }
}
