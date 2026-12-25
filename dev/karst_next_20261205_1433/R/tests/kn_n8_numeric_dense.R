source("R/kn_boot_guard.R")
source("R/tests/kn_n6_independent_dense.R")
kn_run2_assert_guard()
options(digits=16)
# Integrate in log SD on every named scale band, subdividing into panels.
grid8<-function(n){
 i<-seq_len(n-1L);J<-matrix(0,n,n);J[cbind(i,i+1)]<-i/sqrt(4*i^2-1)
 g<-eigen(J+t(J),symmetric=TRUE);x<-w<-list();band<-integer()
 for(b in 1:4){
   k<-ceiling(as.numeric(diff(bounds)[b])/.45)
   rad<-diff(bounds)[b]/(2*k)
   x[[b]]<-do.call(c,lapply(1:k,function(j)bounds[b]+rad*(2*j-1+M(g$values))))
   w[[b]]<-do.call(c,rep(list(2*rad*M(g$vectors[1,]^2)),k));band<-c(band,rep(b,n*k))
 }
 list(x=do.call(c,x),w=do.call(c,w),b=band)
}
cases<-list(T31=list(y=c(".09","-.11",".12","-.13"),r=".2"),
 T32=list(y=c(".20","-.22",".24","-.26"),r=".35"),
 T33=list(y=c(".09","-.05"),r="0"),T34=list(y=c(".10","-.14"),r=".3"))
control<-function(id,n=20,emit=TRUE){
 a<-cases[[id]];y<-M(a$y);rho<-M(a$r);d<-length(y)
 if(id=="T34"){
   g<-grid8(n); s<-exp(g$x)
   q<-truncnorm(g$x,log(M(".01")),M("1.5"))
   f<-M(".45")*truncnorm(g$x,log(M(".00015")),M(".42"))+M(".55")*truncnorm(g$x,log(M(".02")),M(".62"))
 }else{g<-list(b=4L,w=M(1));s<-M(".01");q<-f<-M(1)}
 codes<-0:(2^d-1);B<-sapply(1:d,function(j)floor(codes/2^(j-1))%%2)
 K<-pmin(rowSums(B),3L);half<-seq(1,d,2)
 ids<-sapply(half,function(j)1+B[,j]+2*B[,j+1])
 ans<-list()
 for(tt in c(0,.1,.25,.5,.75,.9,.95,.99,1)){
   t<-M(as.character(tt))
   gg<-lapply(half,function(j){
     if(tt>0)return(pair(y[j:(j+1)],s,rho,t))
     list(w=lapply(c(".9025",".0475",".0475",".0025"),function(w)s*0+M(w)))
   })
   wt<-lapply(seq_along(codes),function(i){
     product<-M(1)
     for(j in seq_along(half))product<-product*gg[[j]]$w[[ids[i,j]]]
     product*g$w*q*(f/q)^t*M("2.7")^t
   })
   total<-sum(do.call(c,wt));bands<-sort(unique(g$b))
   report<-function(k,b){
    inc<-if(k<0)rep(TRUE,length(K)) else K==k
    keep<-if(b==0)rep(TRUE,length(s)) else g$b==b
    pieces<-lapply(seq_along(codes),function(i)wt[[i]][keep]*as.integer(inc[i]))
    mass<-do.call(c,lapply(pieces,sum));Z<-sum(mass)
    if(Z==0)return(NULL)
    if(emit)cat("CELL8",id,tt,k,b,"L",as.numeric(log(Z)),"P",as.numeric(Z/total),
      "A",as.numeric(mass/Z),"\n")
    if(tt==1&&emit){
     obs<-do.call(rbind,lapply(1:d,function(j){
      jj<-(j+1L)%/%2L;site<-1+(j-1L)%%2
      items<-which(inc);g0<-gg[[jj]]
      m<-do.call(c,lapply(items,function(i)g0$mu[[site]][[ids[i,jj]]][keep]))
      v<-do.call(c,lapply(items,function(i)g0$s2[[site]][[ids[i,jj]]][keep]))
      mixobs(do.call(c,pieces[items]),m,v)
     }))
     cat("FIT8",id,k,b,as.numeric(obs),"\n")
    }
    as.numeric(c(log(Z),Z/total,mass/Z))
   }
   ans[[length(ans)+1]]<-report(-1,0)
   for(b in bands)for(k in 0:3)ans[[length(ans)+1]]<-report(k,b)
 }
 unlist(ans)
}
for(id in names(cases)) {
 fine<-control(id,20,TRUE)
 if(id=="T34"){coarse<-control(id,12,FALSE);delta<-max(abs(coarse-fine))
 cat("T34_REFINE",delta,"\n");stopifnot(delta<1e-9)}
}
kn_run2_assert_guard()
