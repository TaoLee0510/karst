# Artificial B1 bridge with explicit labels in physical coordinates.
s6_setup<-function(B,ref=2L,fixed=FALSE){
  stopifnot(B$k=="B1",ref%in%1:3)
  B$fixed<-fixed;B$ref<-ref
  B$cfgH<-B$cfg
  B$cfgH[[1]][4]<-5 # frozen evaluator omits the residual factor
  B$ix<-seq_len(B$d)[-B$V$g]
  B$mask<-n5_mask(B,B$A)
  B$cuts<-pnorm(c(n2_box[1],log(c(.0002,.001,.01)),n2_box[2]),r_m,1.5)
  B$hp<-diff(B$cuts)/diff(range(B$cuts))
  B$kp<-c(dbinom(0:2,B$n,.05),pbinom(2,B$n,.05,lower.tail=FALSE))
  B$base<-lapply(if(ref==3)c(list(B$Q),B$A) else list(B$Q),function(q){
    V<-chol2inv(q$U)[B$ix,B$ix,drop=FALSE]
    U<-chol(solve(V))
    list(m=q$x[B$ix],U=U,ld=sum(log(diag(U))))
  })
  B
}
s6_mass<-function(B,k,h) (if(k)B$kp[k] else 1)*(if(h)B$hp[h] else 1)
s6_Z<-function(B,n,h){
  if(B$fixed)return(matrix(B$z,3,n))
  Z<-n4_z(n)
  if(h)Z[3,]<-qnorm(runif(n,B$cuts[h],B$cuts[h+1]),r_m,1.5)
  Z
}
s6_bits<-function(B,n,k){
  if(!k)return(matrix(runif(B$n*n)<.05,B$n,n))
  size<-if(k<4)rep(k-1,n) else sample.int(B$n-2,n,TRUE,dbinom(3:B$n,B$n,.05))+2L
  b<-matrix(FALSE,B$n,n)
  for(j in which(size>0)) b[sample.int(B$n,size[j]),j]<-TRUE
  b
}
s6_scale<-function(B,Z){
  f<-matrix(1,B$d,ncol(Z))
  for(i in 1:2){
    ix<-if(i==1)B$ix1 else B$ix2
    if(length(ix)) f[ix,]<-rep(exp(Z[i,]-B$z[i]),each=length(ix))
  }
  f[B$ix,,drop=FALSE]
}
s6_shared<-function(B,Z,X=NULL){
  n<-ncol(Z);d<-length(B$ix);draw<-is.null(X)
  if(B$ref==1){
    p<-B$cfg[[1]];g<-B$t$coef_group
    mu<-c(B$cfg[[5]],ifelse(g==0,p[12],0),if(p[2])0)
    sd<-matrix(c(B$cfg[[6]],c(p[9],1,1,.01,p[11])[g+1L],if(p[2])p[10]),d,n)
    for(h in 1:2)if(any(g==h))sd[B$n+which(g==h),]<-rep(exp(Z[h,]),each=sum(g==h))
    stopifnot(all(sd>0),length(mu)==d)
    if(draw)return(mu+sd*matrix(rnorm(d*n),d))
    lq<-colSums(dnorm(X,mu,sd,log=TRUE))
  }else{
    f<-s6_scale(B,Z);G<-B$base
    if(draw){
      W<-matrix(rnorm(n*d),d)
      h<-if(length(G)==1)rep(1L,n) else sample.int(length(G),n,TRUE)
      for(i in unique(h)) W[,h==i]<-G[[i]]$m+backsolve(G[[i]]$U,W[,h==i,drop=FALSE])
      return(W*f)
    }
    W<-X/f
    dens<-function(g)g$ld-.5*colSums((g$U%*%(W-g$m))^2)
    logg<-if(length(G)==1)dens(G[[1]]) else n2_rows(vapply(G,dens,numeric(n)))-log(length(G))
    lq<-logg-d*.5*log(2*pi)-colSums(log(f))
  }
  lq+if(B$fixed)0 else colSums(dnorm(Z,r_m,1.5,log=TRUE))-3*B$logbox
}
s6_sd<-function(Z,b)sqrt(sweep(.35^2*b,2,exp(2*Z[3,]),"+"))
s6_eval<-function(B,S,Z,E,b){
  X<-matrix(0,B$d,ncol(S))
  X[B$ix,]<-S
  X[B$V$g,]<-B$D%*%X[B$V$coef,,drop=FALSE]+E
  q<-s6_shared(B,Z,S)
  H<-.Call("n4_level",X,Z,B$cfgH)
  if(!all(is.finite(H-q)))stop("Nonfinite H/q")
  list(X=X,Z=Z,E=E,b=b,q=q,L=H-q)
}
s6_start<-function(B,n,k=0L,h=0L){
  Z<-s6_Z(B,n,h);b<-s6_bits(B,n,k)
  S<-s6_shared(B,Z);E<-s6_sd(Z,b)*matrix(rnorm(n*B$n),B$n)
  s6_eval(B,S,Z,E,b)
}
s6_prior<-function(V)colSums(dnorm(V$E,0,s6_sd(V$Z,V$b),log=TRUE)+ifelse(V$b,log(.05),log(.95)))
s6_k<-function(b)pmin(4L,1L+colSums(b))
s6_sub<-function(V,ix){
  for(i in 1:4)V[[i]]<-V[[i]][,ix,drop=FALSE]
  for(i in 5:6)V[[i]]<-V[[i]][ix]
  V
}
s6_merge<-function(V,W,ok){
  if(!any(ok))return(V)
  for(i in 1:4)V[[i]][,ok]<-W[[i]][,ok,drop=FALSE]
  for(i in 5:6)V[[i]][ok]<-W[[i]][ok]
  V
}
# Temperature-specific likelihood tilt in both curvature and quadrature.
s6_proposal<-function(B,X,Z,j,t){
  s<-exp(Z[3,]);w<-sqrt(s*s+.35^2)
  cur<-rep(0,length(s)); h<-.003
  update<-function(cur,sd){
    a<-t*n5_ll(B,X,Z,j,rbind(cur-h,cur,cur+h))
    grad<-(a[3,]-a[1,])/(2*h)
    c2<-pmax(0,(2*a[2,]-a[3,]-a[1,])/h^2)
    v<-1/(c2+1/sd^2)
    m<-pmin(5*sd,pmax(-5*sd,(grad+cur*c2)*v))
    list(m=m,sd=sqrt(v))
  }
  q0<-update(cur,s);q1<-update(cur,w);q1<-update(q1$m,w)
  integral<-function(q,sd){
    g<-c(-2.8569700138728056,-1.355626179974266,0,1.355626179974266,2.8569700138728056)
    wt<-c(.0112574113277207,.2220759220056126,.5333333333333333,.2220759220056126,.0112574113277207)
    e<-t(q$m+outer(q$sd,g))
    a<-t*n5_ll(B,X,Z,j,e)
    n2_rows(t(a+log(wt)+.5*g^2)+log(q$sd/sd)-.5*(t(e)/sd)^2)
  }
  u<-log(.05/.95)+integral(q1,w)-integral(q0,s)
  list(p=.98*plogis(u)+.01,m0=q0$m,m1=q1$m,h0=q0$sd,h1=q1$sd,s=s,w=w)
}
s6_local<-function(B,V,t,tn,ids){
  n<-ncol(V$X);b<-V$b;E<-V$E;f<-r<-numeric(n);parts<-list()
  for(k in seq_along(ids)){
    j<-ids[[k]];ind<-cbind(j,1:n)
    q<-s6_proposal(B,V$X,V$Z,j,tn)
    b[ind]<-d<-runif(n)<q$p;def<-runif(n)<.05
    mu<-ifelse(def,0,ifelse(d,q$m1,q$m0))
    sd<-ifelse(def,ifelse(d,q$w,q$s),ifelse(d,q$h1,q$h0))
    E[ind]<-v<-rnorm(n,mu,sd)
    f<-f+n5_qlog(q,d,v)
    parts[[k]]<-q
  }
  Y<-s6_eval(B,V$X[B$ix,,drop=FALSE],V$Z,E,b)
  for(k in seq_along(ids)){
    j<-ids[[k]];ind<-cbind(j,1:n)
    qr<-if(t==tn&&length(ids)==1)parts[[k]] else s6_proposal(B,Y$X,Y$Z,j,t)
    r<-r+n5_qlog(qr,V$b[ind],V$E[ind])
  }
  a<-tn*Y$L-t*V$L+s6_prior(Y)-s6_prior(V)+r-f
  stopifnot(all(is.finite(a)))
  list(Y=Y,f=f,r=r,logA=a)
}
