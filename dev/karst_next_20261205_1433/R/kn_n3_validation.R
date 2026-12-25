# Normalized Gaussian/t mixture, collapsed target and actual relative fitness.
n3_kernel <- function(C,a){
  it<-C$it; H<-a$H
  prec<-H[it,it]
  H<-H[-it,-it]-tcrossprod(H[-it,it])/prec
  U<-chol(H)
  stopifnot(abs(sum(log(diag(U)))-a$half+.5*log(prec))<1e-6)
  # M2-A on the full observed precision, preserving the depth marginal.
  if(a$eig<.002){
    joint<-function(v){
      w<-C$b$X;w[C$b$u]<-v;w[C$b$z]<-a$z
      list(J=as.numeric(C$b$env$f(w,order=0L)))
    }
    p<-nr_profile(joint,list(p=1,modes=list(list(x=a$u,H=a$H,J=a$J))),C$b$key)[[1]]
    V<-tcrossprod(sweep(p$axes,2,p$profile,"*"))
    U<-chol(solve(V[-it,-it]))
  }
  list(x=a$u[-it],U=U,ld=sum(log(diag(U))),logmass=-a$L,z=a$z)
}
n3_draw <- function(Q,p,n,seed,val) {
  set.seed(seed); d<-length(Q[[1]]$x)
  tail<-if(val).25 else .10
  nu<-if(val)5 else 7
  stopifnot(length(p)==length(Q),abs(sum(p)-1)<1e-12,min(p)>0)
  who<-sample.int(length(Q),n,replace=TRUE,prob=p)
  y<-matrix(rnorm(d*n),d,n)
  t<-runif(n)<tail
  if(any(t))y[,t]<-sweep(y[,t,drop=FALSE],2,sqrt(rchisq(sum(t),nu)/nu),"/")
  X<-y
  for(k in unique(who))X[,who==k]<-Q[[k]]$x+backsolve(Q[[k]]$U,y[,who==k,drop=FALSE])
  parts<-vapply(seq_along(Q),function(k){
    h<-Q[[k]]; q<-colSums((h$U%*%(X-h$x))^2)
    j<-which(who==k)
    if(length(j))stopifnot(max(abs(q[j]-colSums(y[,j,drop=FALSE]^2))/pmax(1,q[j]))<1e-7)
    A<-log1p(-tail)-d*log(2*pi)/2-q/2
    B<-log(tail)+lgamma((nu+d)/2)-lgamma(nu/2)-d*log(nu*pi)/2-(nu+d)/2*log1p(q/nu)
    h$ld+log(p[k])+pmax(A,B)+log1p(exp(-abs(A-B)))
  },numeric(n))
  L<-n2_rows(parts)
  resp<-exp(parts-L)
  stopifnot(max(abs(rowSums(resp)-1))<1e-8)
  list(X=X,q=L,r=resp)
}
# C1: validated spline of the normalized residual density for each outer node.
n3_c1 <- function(rule,g) {
  u<-seq(0,asinh(4/1e-4),length.out=4097)
  exact<-function(z,r){
    v<-exp(2*z)+rule$add
    log(c(exp(-outer(r^2,.5/v))%*%(rule$w/sqrt(2*pi*v))))
  }
  spl<-lapply(g$z,function(z){
    fn<-splinefun(u,exact(z,1e-4*sinh(u)))
    q<-u[seq(3,length(u)-1,7)]+.492*diff(u)[1]
    stopifnot(max(abs(fn(q)-exact(z,1e-4*sinh(q))))<1e-7)
    fn
  })
  function(R){
    n<-ncol(R); j<-which(abs(R)>4); t<-asinh(abs(R)/1e-4)
    v<-vapply(seq_along(spl),function(k){
      z<-g$z[k]; x<-spl[[k]](t)
      if(length(j))x[j]<-exact(z,R[j])
      colSums(matrix(x,nrow(R)))+r_prior(z)+log(g$w[k])
    },numeric(n))
    n2_rows(v)
  }
}
n3_z4 <- function(C,R,g){
  k<-C$b$kind
  if(k%in%c("control","B1"))return(r_sparse_z4(R,k,g))
  if(k=="C1")return(C$c1(R))
  z<-g$z; v<-exp(2*z)
  a<-r_prior(z)+log(g$w)
  if(k=="A2"){
    v<-v+.2^2
    mat<-a-.5*nrow(R)*log(2*pi*v)-outer(.5/v,colSums(R^2))
  }else{
    stopifnot(k=="D2")
    mat<-matrix(a+nrow(R)*(dt(0,6,log=TRUE)-z),length(v),ncol(R))
    for(i in seq_len(nrow(R)))mat<-mat-3.5*log1p(outer(1/(6*v),R[i,]^2))
  }
  n2_rows(t(mat))
}
# Log-space collapsed likelihood at fixed scales, including all constants.
# This avoids passing exp(log_intensity) = 0 to the native Poisson function.
n3_exact_level <- function(C,y){
    b<-C$b; t<-b$S$rb$tmb_data; e<-b$env
    report<-e$report(y)
    coef<-y[names(y)=="coef"]; g<-y[names(y)=="g"];eta<-y[names(y)=="zeta"]
    grp<-t$coef_group
    r<-g-c(t$design%*%coef)
    stopifnot(max(abs(report$trend-(g-r)))<1e-9)
    z0<-y[b$z]
    # Rebuild the level independently from likelihood and reported dynamics.
    fed<-(seq_along(g)-1L) %in% t$edge_to[t$edge_from<t$n_major] &
         seq_along(g)>t$n_major & t$zeta_override==0 & t$balance==1
    prior<-sum(dnorm(eta[!fed],t$zeta_prior_mean[!fed],t$zeta_prior_sd[!fed],log=TRUE))+
         sum(dnorm(report$balance_residual[fed]-t$balance_offset[fed],0,t$balance_sd,log=TRUE))
    if(t$balance==1 && t$level_free==1)prior<-prior+dnorm(y[names(y)=="balance_level"],0,t$level_sd,log=TRUE)
    prior<-prior+sum(dnorm(coef[grp==0],t$intercept_mean,t$intercept_sd,log=TRUE))+
      sum(dnorm(coef[grp==4],0,t$shell_sd,log=TRUE))+sum(dnorm(coef[grp==3],0,.01,log=TRUE))+r_prior(r_m)
    A<-report$log_intensity1
    v<-prior+sum(t$y0*eta-exp(eta)-lgamma(t$y0+1))+lgamma(sum(t$y1))+
       sum(t$y1*(A-n2_lse(A))-lgamma(t$y1+1))+
       r_norm(z0[1],sum(grp==1),sum(coef[grp==1]^2))+
       r_norm(z0[2],sum(grp==2),sum(coef[grp==2]^2))+
       r_resid(z0[3],r,b$kind,C$rule)
    stopifnot(is.finite(v))
    v
}
n3_target <- function(C,D) {
  b<-C$b;S<-b$S;t<-S$rb$tmb_data;Y<-sum(t$y1);it<-C$it
  N<-ncol(D$X)
  U<-matrix(S$u0,length(b$u),N)
  U[-it,]<-D$X
  base<-vapply(seq_len(N),function(i){
    x<-b$X;x[b$u]<-U[,i]
    A<-b$env$report(x)$log_intensity1
    l<-n2_lse(A)
    x[b$u[it]]<-x[b$u[it]]+log(Y)-l
    ans<- -as.numeric(b$env$f(x,order=0L))-(Y*log(Y)-Y-lgamma(Y))
    low<-min(A-l+log(Y))
    if(i==1||!is.finite(ans)||low< -650||abs(l-log(Y))>9){
      direct<-n3_exact_level(C,x)
      if(low< -650||!is.finite(ans)){
        alt<-x;alt[b$u[it]]<-alt[b$u[it]]+.3
        cross<-n3_exact_level(C,alt)
        cat("LOGCOUNT3",b$key,i,low,l,ans,direct,cross,"gap",abs(cross-direct),"\n")
        stopifnot(low< -650,abs(cross-direct)/max(1,abs(direct))<1e-10)
        return(direct)
      }
      stopifnot(abs(ans-direct)/max(1,abs(direct))<1e-7)
      x[b$u[it]]<-x[b$u[it]]+.3
      other<- -as.numeric(b$env$f(x,order=0L))-(Y*(log(Y)+.3)-Y*exp(.3)-lgamma(Y))
      stopifnot(is.finite(ans),abs(ans-other)/max(1,abs(ans))<1e-10)
    }
    ans
  },0)
  beta<-U[S$names=="coef",,drop=FALSE]
  G<-U[S$names=="g",,drop=FALSE]
  R<-G-as.matrix(t$design%*%beta)
  z<-C$z
  correction<-numeric(N)
  for(j in 1:2){
    v<-beta[t$coef_group==j,,drop=FALSE]
    q<-colSums(v^2)
    stopifnot(nrow(v)==C$tab$n)
    correction<-correction+C$tab$f(q)-r_norm(z[j],nrow(v),q)
  }
  anchor<-if(b$kind=="C1")C$c1a(R) else n3_z4(C,R,list(z=z[3],w=1))
  val<-unlist(lapply(split(seq_len(N),ceiling(seq_len(N)/512)),function(i)
    n3_z4(C,R[,i,drop=FALSE],C$g)),use.names=FALSE)
  lw<-base-D$q+correction+val-anchor
  test<-unique(c(1L,which.max(lw),which.max(val-anchor)))
  gap<-max(vapply(test,function(i){
    f<-function(z)r_resid(z,R[,i],b$kind,C$rule)
    max(abs(c(val[i]-r_adapt(f),anchor[i]-f(z[3]))))
  },0))
  stopifnot(all(is.finite(lw)))
  if(gap>=1e-7)stop(paste("residual check",b$key,gap))
  F<-n2_relative_draws(t(G),t$log_self,seq_len(S$n)<=S$n_major,rowSums(S$y))
  stopifnot(max(abs(F[1,]-mm_relative(S,U[,1])))<1e-9)
  list(lw=lw,F=F[,rowSums(S$y)>0,drop=FALSE],gap=gap)
}
n3_diag <- function(a) {
  w<-r_gauss_weights(a$lw);p<-w$w
  F<-apply(a$F,2,function(x)r_vector(p,x))
  c(logE=w$logF-log(length(p)),ess=1/sum(p^2),maxw=max(p),gap=max(a$gap),as.vector(F))
}
n3_costed <- function(C,Q,p,id,n,setup,stages=TRUE) {
  D<-vector("list",8L)
  time<-clock_n2()
  old<-0L
  for(step in if(stages)c(256,1024,4096,16384) else n){
    if(step>n)break
    for(i in 1:8){
      seed<-km_seed(n3_key(C$b,id,i,step))
      x<-n3_draw(Q,p,step-old,seed,i>4)
      ans<-n3_target(C,x)
      if(old)ans<-list(lw=c(D[[i]]$lw,ans$lw),F=rbind(D[[i]]$F,ans$F),gap=max(ans$gap,D[[i]]$gap))
      D[[i]]<-ans
      cat("FIT3",C$b$S$n,C$b$kind,id,step,i,seed,n3_diag(ans),"\n")
    }
    M<-do.call(rbind,lapply(D,n3_diag))
    spread<-function(X)apply(X,2,function(v)diff(range(v)))
    fit<-seq(5,ncol(M),5)
    good<-M[,2]>=max(100,.05*step)&M[,3]<=.01
    for(h in 1:2){
      I<-if(h==1)1:4 else 5:8
      pool<-function(x)lapply(D[I],"[[",x)
      V<-n3_diag(list(lw=unlist(pool("lw")),F=do.call(rbind,pool("F")),gap=max(M[,4])))
      cat("POOL3",C$b$S$n,C$b$kind,id,step,h,V,"\n")
    }
    sp<-pmax(spread(M[1:4,]),spread(M[5:8,]))
    cat("COST3",C$b$S$n,C$b$kind,id,step,setup,clock_n2()-time,sum(good),min(M[,2]),max(M[,3]),sp[1],
      max(sp[fit]),max(sp[fit+2L]),max(sp[c(fit+3L,fit+4L)]),"\n")
    old<-step
    if(step==4096&&(!all(good)||sp[1]>.005||max(sp[c(fit,fit+2L,fit+3L,fit+4L)])>.01))break
  }
}
