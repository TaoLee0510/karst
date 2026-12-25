# Terminal B1 only. The input is the complete recombined physical population.
# No label restriction survives this pooling. This file never changes a path.
z7_rule<-local({
 cache<-new.env(parent=emptyenv())
 function(n){
  id<-as.character(n)
  if(!is.null(cache[[id]]))return(cache[[id]])
  a<-seq_len(n-1L);J<-matrix(0,n,n);J[cbind(a,a+1L)]<-sqrt(a)
  x<-eigen(J+t(J),symmetric=TRUE)$values
  # Christoffel weights, avoiding eigenvector tails rounded to zero.
  h<-rep(1,n);k<-x;w<-1+x*x
  for(i in 2:(n-1L)){b<-(x*k-sqrt(i-1)*h)/sqrt(i);h<-k;k<-b;w<-w+b*b}
  stopifnot(abs(sum(1/w)-1)<1e-11)
  l<-.5*x*x-log(w)
  cache[[id]]<-list(x=rep(x,n),y=rep(x,each=n),l=c(outer(l,l,"+")))
 }
})
z7_joint<-function(B,X,Z,loc){
 n<-ncol(X);rr<-B$V$g[loc];m<-B$D[loc,,drop=FALSE]%*%X[B$V$coef,,drop=FALSE]
 s<-exp(Z[3,]);d<-sqrt(s*s+.35^2)
 u<-c(s,d,s,d);v<-c(s,s,d,d);ix<-rep(seq_len(n),4L)
 calls<-0
 H<-function(idx,a,b){
    col<-ix[idx];Q<-X[,col,drop=FALSE]
    Q[rr[1],]<-m[1,col]+u[idx]*a;Q[rr[2],]<-m[2,col]+v[idx]*b
    h<-.Call("n4_level",Q,Z[,col,drop=FALSE],B$cfgH)
    calls<<-calls+length(h);stopifnot(all(is.finite(h)));h
 }
 # Optimise the numerical change of variables only. Every node below uses
 # the original H and the exact Jacobian, including near a scale boundary.
 A<-B2<-rep(0,4*n);ii<-seq_along(A);da<-.0002/u;db<-.0002/v
 for(iter in 1:6){
  f<-function(a,b)H(ii,A+a*da,B2+b*db)
  f0<-f(0,0);am<-f(-1,0);ap<-f(1,0);bm<-f(0,-1);bp<-f(0,1)
  p<-1+(2*f0-ap-am)/da^2;r<-1+(2*f0-bp-bm)/db^2
  q<-(f(-1,1)+f(1,-1)-f(1,1)-f(-1,-1))/(4*da*db)
  add<-pmax(0,.5*(1-p-r+sqrt((p-r)^2+4*q*q)))
  p<-p+add;r<-r+add;det<-p*r-q*q
  stopifnot(all(det>0))
  if(iter==6)break
  h<-(ap-am)/(2*da)-A;k<-(bp-bm)/(2*db)-B2
  x<-(r*h-q*k)/det;y<-(p*k-q*h)/det
  step<-pmax(1,abs(x),abs(y))
  A<-A+x/step;B2<-B2+y/step
 }
 # The conditional log mass uses standard-normal nodes with posterior
 # centering, triangular whitening and an exact density ratio.
 quad<-function(order,idx){
   g<-z7_rule(order);L<-length(g$x)
   batch<-max(1L,as.integer(4096/L))
   ret<-numeric(length(idx))
   for(start in seq.int(1L,length(idx),by=batch)){
     a<-start:min(start+batch-1L,length(idx));i<-rep(idx[a],each=L)
     h<-sqrt(r[i]/det[i])*g$x
     x<-A[i]+h;y<-B2[i]-q[i]/r[i]*h+g$y/sqrt(r[i])
     ell<-matrix(H(i,x,y)-.5*(x*x+y*y)+g$l,L)
     top<-apply(ell,2,max)
     ret[a]<-top+log(colSums(exp(ell-rep(top,each=L))))-.5*log(det[idx[a]])
   }
   ret
 }
 mass<-quad(8L,ii);gap<-rep(Inf,length(ii));order<-8L
 for(order in c(14L,22L,34L,52L,80L)){
   ix2<-which(gap>2e-8)
   hi<-quad(order,ix2);gap[ix2]<-abs(hi-mass[ix2]);mass[ix2]<-hi
   if(max(gap)<=2e-8)break
 }
 L<-matrix(mass,n)+rep(log(c(.95*.95,.05*.95,.95*.05,.05*.05)),each=n)
 L<-L-apply(L,1,max);P<-exp(L)/rowSums(exp(L))
 list(P=P,gap=max(gap),calls=calls,order=order,failed=sum(gap>1e-7))
}
z7_local<-function(B,V){
 tm<-clock_n2()
 i<-1L;j<-B$pair[i];n<-ncol(V$X);w<-as.double(V$w)
 stopifnot(B$k=="B1",j!=i,n>0,length(w)==n,all(w>=0),abs(sum(w)-1)<1e-8,
           ncol(V$z)==n,ncol(V$b)==n,nrow(V$b)==B$n)
 w<-w/sum(w);R<-n4_resp(B,V$X,V$z);b<-V$b
 zero<-apply(1-R[-c(i,j),,drop=FALSE],2,prod)
 D<-n5_curve(B,V$X,V$z,i,w,1L)
 T<-n5_curve(B,V$X,V$z,i,w,2L);p<-T[[2]][4,]
 d1gap<-max(abs(D[[2]][4:5,,drop=FALSE]-T[[2]][4:5,,drop=FALSE]))
 A<-z7_joint(B,V$X,V$z,c(i,j));P<-A$P
 av<-function(y)sum(w*y)
 c(site=i,mate=j,N=n,
   raw_i=av(b[i,]),raw_j=av(b[j,]),raw_11=av(b[i,]&b[j,]),raw_K0=av(colSums(b)==0),
   rb_i=av(R[i,]),rb_j=av(R[j,]),rb_11=av(R[i,]*R[j,]),rb_K0=av(zero*(1-R[i,])*(1-R[j,])),
   d1_i=av(p),d1_K0=av(zero*(1-R[j,])*(1-p)),
   d2_i=av(P[,2]+P[,4]),d2_j=av(P[,3]+P[,4]),d2_11=av(P[,4]),d2_K0=av(zero*P[,1]),
   d1_gap=d1gap,d2_gap=A$gap,norm_gap=max(abs(rowSums(P)-1)),
   calls=A$calls+D[[1]][8,1]+T[[1]][8,1],cpu=clock_n2()-tm,
   order=A$order,failed=A$failed)
}
