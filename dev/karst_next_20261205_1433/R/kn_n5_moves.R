# Auxiliary labels are refreshed from r(b | e) on the unchanged N4 bridge.
# All selected states are B1. J2-B/C use physical-coordinate increments.
n5_softplus<-function(x)pmax(0,x)+log1p(exp(-abs(x)))
n5_odds<-function(e,s)log(.05/.95)+log(s/sqrt(s^2+.35^2))+.5*e^2*(1/s^2-1/(s^2+.35^2))
n5_logbit<-function(u,b) -n5_softplus(ifelse(b,-u,u))
n5_resid<-function(B,x,z){
  X<-n4_transform(B,x,z,1)$x
  n5_e(B,X)
}
n5_oddsall<-function(B,x,z){
  s<-exp(z[3,]);t(n5_odds(t(n5_resid(B,x,z)),s))
}
n5_ll<-function(B,X,Z,j,e){
  a<-.Call("n5_cond",X,Z,B$cfg,as.integer(j),e)
  a[seq_len(nrow(e)),,drop=FALSE]
}
# The normal completion provides a proposal, never an evidence estimate.
# Two deterministic local Taylor updates, then normal-expectation quadrature.
n5_proposal<-function(B,X,Z,j){
  s<-exp(Z[3,]); w<-sqrt(s*s+.35^2)
  cur<-rep(0,length(s)); h<-.003
  update<-function(cur,sd){
    a<-n5_ll(B,X,Z,j,rbind(cur-h,cur,cur+h))
    grad<-(a[3,]-a[1,])/(2*h)
    c2<-pmax(0,(2*a[2,]-a[3,]-a[1,])/h^2)
    v<-1/(c2+1/sd^2)
    m<-pmin(5*sd,pmax(-5*sd,(grad+cur*c2)*v))
    list(m=m,sd=sqrt(v))
  }
  q0<-update(cur,s);q1<-update(cur,w)
  q1<-update(q1$m,w)
  integral<-function(q,sd){
    g<-c(-2.8569700138728056,-1.355626179974266,0,1.355626179974266,2.8569700138728056)
    wt<-c(.0112574113277207,.2220759220056126,.5333333333333333,.2220759220056126,.0112574113277207)
    e<-t(q$m+outer(q$sd,g))
    a<-n5_ll(B,X,Z,j,e)
    b<-t(a+log(wt)+.5*g^2)+log(q$sd/sd)-.5*(t(e)/sd)^2
    n2_rows(b)
  }
  u<-log(.05/.95)+integral(q1,w)-integral(q0,s)
  # A defensive allocation floor only in the proposal. Exact MH below.
  list(p=.98*plogis(u)+.01,m0=q0$m,m1=q1$m,h0=q0$sd,h1=q1$sd,s=s,w=w)
}
n5_qlog<-function(q,b,e){
  p<-ifelse(b,q$p,1-q$p)
  m<-ifelse(b,q$m1,q$m0);sd<-ifelse(b,q$h1,q$h0)
  v<-log(.95)+dnorm(e,m,sd,log=TRUE)
  u<-log(.05)+dnorm(e,0,ifelse(b,q$w,q$s),log=TRUE)
  log(p)+pmax(v,u)+log1p(exp(-abs(v-u)))
}
n5_local<-function(B,x,z,t,L,ids){
  n<-ncol(x);y<-x;X<-n4_transform(B,x,z,1)$x;E<-n5_e(B,X)
  mult<-exp(n4_scale(B,z,1)[3,]);s<-exp(z[3,])
  parts<-list();D<-rbit<-numeric(n);nb<-integer(n)
  for(k in seq_along(ids)){
    j<-ids[[k]];ind<-cbind(j,1:n);col<-cbind(B$V$g[j],1:n)
    e<-E[ind];u<-n5_odds(e,s);b<-runif(n)<plogis(u)
    q<-n5_proposal(B,X,z,j);d<-runif(n)<q$p;def<-runif(n)<.05
    mu<-ifelse(def,0,ifelse(d,q$m1,q$m0))
    sd<-ifelse(def,ifelse(d,q$w,q$s),ifelse(d,q$h1,q$h0))
    v<-rnorm(n,mu,sd);y[col]<-x[col]+(v-e)/mult
    D<-D-n5_qlog(q,d,v)
    rbit<-rbit+n5_logbit(n5_odds(v,s),d)-n5_logbit(u,b)
    nb<-nb+(b!=d)
    parts[[k]]<-list(q=q,b=b,d=d,e=e,v=v)
  }
  Y<-n4_transform(B,y,z,1)$x
  for(k in seq_along(ids)){
    w<-parts[[k]]
    rev<-if(length(ids)==1)w$q else n5_proposal(B,Y,z,ids[[k]])
    D<-D+n5_qlog(rev,w$b,w$e)
  }
  NL<-n4_ratio(B,y,z,1)
  # At fixed z physical-to-chart factors cancel between directions.
  dq<-n4_logq(B,y,z)-n4_logq(B,x,z)
  list(y=y,L=NL,logA=dq+t*(NL-L)+rbit+D,labels=nb,D=D,rbit=rbit,parts=parts)
}
n5_mask<-function(B,Q){
  m<-do.call(cbind,lapply(Q,"[[","x"))
  n4_resp(B,m,matrix(B$z,3,ncol(m)))>.5
}
# Symmetric rejection for bank pairs outside the evaluator envelope.
n5_safe<-function(B,X){
  stopifnot(all(is.finite(X)))
  colSums(X[B$V$g,,drop=FALSE]>12)==0 & colSums(X[B$V$zeta,,drop=FALSE]>600)==0
}
n5_bank<-function(B,x,z,t,L,ij=NULL,bits=NULL,tag="audit",wt=rep(1/ncol(x),ncol(x))){
  n<-ncol(x);Q<-B$A;M<-length(Q);stopifnot(M>1)
  if(is.null(ij)){
    i<-sample.int(M,n,TRUE);j<-((i-1L+sample.int(M-1L,n,TRUE))%%M)+1L
  }else{i<-ij[,1];j<-ij[,2]}
  y<-x;white<-x;D<-numeric(n)
  for(k in unique(i)){
    l<-i==k;white[,l]<-Q[[k]]$U%*%(x[,l,drop=FALSE]-Q[[k]]$x);D[l]<-Q[[k]]$ld
  }
  for(k in unique(j)){
    l<-j==k;y[,l]<-Q[[k]]$x+backsolve(Q[[k]]$U,white[,l,drop=FALSE]);D[l]<-D[l]-Q[[k]]$ld
  }
  X<-n4_transform(B,x,z,1)$x;Y<-n4_transform(B,y,z,1)$x
  blocked<- !(n5_safe(B,X)&n5_safe(B,Y))
  if(any(blocked)){
    # Diagnose the original evaluation on excluded proposals only. No contribution to scores.
    l<-which(blocked)
    probe<-.Call("n4_level",Y[,l,drop=FALSE],z[,l,drop=FALSE],B$cfg)
    bad<-which(!is.finite(probe))
    cat("GUARD5",tag,t,length(l),length(bad),sum(wt[l]),max(Y[B$V$g,l]),max(Y[B$V$zeta,l]),"\n")
    show<-if(length(bad))l[bad] else l[1]
    for(q in show)cat("OUTSIDE5",tag,t,q,i[q],j[q],wt[q],z[,q],range(Y[B$V$g,q]),range(Y[B$V$zeta,q]),"\n")
    y[,l]<-x[,l,drop=FALSE]
  }
  u<-n5_oddsall(B,x,z);v<-n5_oddsall(B,y,z)
  b<-if(is.null(bits))matrix(runif(length(u)),nrow(u))<plogis(u) else bits
  m<-B$mask
  d<-xor(b,xor(m[,i,drop=FALSE],m[,j,drop=FALSE]))
  rbit<-colSums(n5_logbit(v,d)-n5_logbit(u,b))
  NL<-n4_ratio(B,y,z,1)
  dq<-n4_logq(B,y,z)-n4_logq(B,x,z)
  ratio<-dq+t*(NL-L)+rbit+D
  ratio[blocked]<- -Inf
  d[,blocked]<-b[,blocked,drop=FALSE]
  list(y=y,L=NL,logA=ratio,labels=colSums(d!=b),D=D,rbit=rbit,ij=cbind(i,j),bits=b,newbits=d,blocked=blocked)
}
