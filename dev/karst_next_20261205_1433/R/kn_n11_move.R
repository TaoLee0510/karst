# Condition on labels, scales and complementary whitened variables.
a11_move<-function(B,V,t,P,J,l,kind,key){
 n<-ncol(V$X);U<-a11_white(B,V$X,V$Z,V$b)
 k<-P$blocks[[l]];d<-length(k);old<-U[k,,drop=FALSE]
 eps<-matrix(rnorm(d*n),d,n)
 if(kind==1L){
    logy<-t*V$L+log(runif(n));theta<-runif(n,0,2*pi)
    lo<-theta-2*pi;hi<-theta;ix<-seq_len(n);calls<-0L;iters<-0L
    W<-V
    while(length(ix)){
       iters<-iters+1L;stopifnot(iters<500L)
       u<-U[,ix,drop=FALSE]
       u[k,]<-sweep(old[,ix,drop=FALSE],2,cos(theta[ix]),"*")+
               sweep(eps[,ix,drop=FALSE],2,sin(theta[ix]),"*")
       y<-a11_eval(B,u,V$Z[,ix,drop=FALSE],V$b[,ix,drop=FALSE])
       calls<-calls+length(ix);good<-t*y$L>=logy[ix]
       if(any(good))W<-e8_put(W,s6_sub(y,which(good)),ix[good])
       ix<-ix[!good]
       neg<-ix[theta[ix]<0];pos<-ix[theta[ix]>=0]
       lo[neg]<-theta[neg];hi[pos]<-theta[pos]
       theta[ix]<-runif(length(ix),lo[ix],hi[ix])
    }
    accept<-n
 }else{
    # Frozen symmetric proposal in coordinates of a standard Gaussian.
    for(j in unique(J)){
       i<-which(J==j)
       eps[,i]<-crossprod(P$geom[[j]][[l]],eps[,i,drop=FALSE])
    }
    u<-U;u[k,]<-old+1.45/sqrt(d)*eps
    y<-a11_eval(B,u,V$Z,V$b)
    ratio<-t*(y$L-V$L)-.5*colSums(u[k,,drop=FALSE]^2-old^2)
    ok<-log(runif(n))<pmin(0,ratio);W<-s6_merge(V,y,ok)
    accept<-sum(ok);calls<-n
 }
 stopifnot(all(W$b==V$b),all(W$Z==V$Z))
 cat("MOVE11",key,t,l,kind,n,calls,accept,sum(colSums(s6_sign(V)!=s6_sign(W))>0),"\n")
 W
}
a11_center<-function(B,V){
 if(length(B$A)==1L)return(rep(1L,ncol(V$X)))
 M<-do.call(cbind,lapply(B$A,"[[","x"))
 score<-crossprod(M,V$X)-.5*colSums(M*M)
 max.col(t(score),ties.method="first")
}
a11_step<-function(B,V,t,P,J,a,key){
 # Cover all three block types. Rotate affected observed positions over powers.
 l<-match(t,e8_stops);blocks<-((c(0L,1L,2L)+l-1L)%%3L)*3L+1:3
 for(kind in if(a==3L)1:2 else a){
    for(k in blocks)V<-a11_move(B,V,t,P,J,k,kind,key)
 }
 V
}
