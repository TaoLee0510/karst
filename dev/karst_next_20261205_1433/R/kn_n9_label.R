# Pilot-selected exact label diagnostics, including noncyclic triples for d=32.
s9_labels<-function(B,P,D,W,key){
 n<-length(D[[1]]$w);N<-4*n
 M<-matrix(0,N,5)
 for(i in 1:4)M[(i-1L)*n+seq_len(n),i]<-D[[i]]$w
 M[,5]<-W$w
 code<-P$labels$code
 U<-p9_decode(code,B$n)
 x<-W$X;z<-W$z
 r<-x[B$V$g,,drop=FALSE]-B$D%*%x[B$V$coef,,drop=FALSE]
 v<-exp(2*z[3,])
 o<-sweep(sweep(r*r,2,.5*(1/v-1/(v+.35^2)),"*"),2,log(.05/.95)+.5*log(v/(v+.35^2)),"+")
 lp<-crossprod(1*U,plogis(o,log.p=TRUE))+crossprod(1*(!U),plogis(-o,log.p=TRUE))
 stopifnot(max(lp)<=1e-12)
 Q<-exp(lp)
 K<-s7_K(s7_DP(plogis(o)))
 A<-outer(pmin(4L,1L+colSums(U)),1:4,"==")
 R<-K-crossprod(A*1,Q)
 stopifnot(min(R)>= -1e-10)
 R[R<0]<-0
 T<-rbind(Q,R)
 stopifnot(max(abs(colSums(T)-1))<1e-7)
 p<-T%*%M;q<-(T*T)%*%(M*M)
 obs<-p9_code(W$b)
 raw<-vapply(code,function(u)colSums(M[obs==u,,drop=FALSE]),numeric(5))
 for(i in 1:5){
    es<-p[,i]^2/pmax(q[,i],1e-300)
    cat("EXACT9",key,i,min(es[p[,i]>=.01]),sum(p[seq_along(code),i][raw[i,]==0]),"\n")
    for(l in seq_along(code))cat("CODE9",key,i,code[l],p[l,i],es[l],raw[i,l],"\n")
    cat("REST9",key,i,tail(p[,i],4),"\n")
 }
}
