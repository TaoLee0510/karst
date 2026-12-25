# Isolated synthetic pricing of a single-mode M2 block on R1.
# Uses no panel records, no observed data, no N1 timing values and no scheduler.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
kn_run2_assert_guard()
stopifnot(endsWith(normalizePath(find.package("karst")),"/build/d2d/lib_d2d_l1r1/karst"))
clock_n2 <- function() sum(proc.time()[1:2])
r_sparse_fit <- function(p,kind) {
  kn_run2_assert_guard()
  label <- function(i=0L) {
    v<-rep(2L,p)
    if (i>0) v[i]<-3L
    if (i<0) v[-i]<-1L
    paste(v,collapse=".")
  }
  Y<-matrix(c(55L,45L,0L,45L,55L,1L),3,2,dimnames=list(c(label(),label(1L),label(-2L)),c("0","11")))
  if(p==22L) {
    Y <- cbind(rep(110L,8L),c(104L,rep(111L,6L),110L))
    dimnames(Y)<-list(vapply(0:7,label,""),c("0","11"))
  }
  key<-paste("karst_next","OL1d","N2R","sparse",p,kind,sep="|")
  seed<-km_seed(key)
  set.seed(seed)
  args<-list(counts=Y,dt=11,beta=.00049,history=11)
  if (kind!="control") args$ol1d<-list(setting=kind,labels=TRUE)
  fit<-do.call(karst::fit_sparse_joint,args)
  S <- mm_setup(fit)
  pr<-S$rb$problem
  free<-!is.na(pr$map$log_scale)
  a<-TMB::MakeADFun(S$rb$tmb_data,pr$parameters,map=pr$map,random=pr$random,
                  DLL="karst",silent=TRUE,inner.control=fit$settings$inner_control)
  u<-a$env$random
  z<-setdiff(seq_along(a$env$par),u)
  x<-a$env$par
  x[u]<-S$u0
  x[z]<-unname(fit$posterior$log_scale[free])
  stopifnot(identical(which(unname(free)),c(1L,2L,4L)),identical(names(x)[u],S$names),
            abs(a$env$f(x,order=0L)-mm_joint(S,S$stored))<1e-7)
  list(S=S,X=x,u=u,z=z,pr=pr,env=a$env,seed=seed,kind=kind,key=key)
}

# Independent normalized residual densities for the selected synthetic settings.
r_C1 <- function(order) {
  g<-n2_legendre(order)
  cut<-c(0,.001,.004,.016,.064,.256,pi/4)
  a<-c(outer(g$u,diff(cut)) + matrix(cut[-7],order,6,byrow=TRUE))
  a<-c(a,pi/2-a)
  w<-rep(c(outer(g$w,diff(cut))),2)
  list(w=w/sum(w),add=.35^2*(.05*sin(a))^2/((.05*sin(a))^2+(.35*cos(a))^2))
}
r_resid <- function(z,r,kind,rule=NULL){
  m<-length(r); q<-sum(r^2)
  if(kind=="control")return(r_norm(z,m,q))
  if(kind=="A2")return(r_prior(z)+r_norm(log(sqrt(exp(2*z)+.2^2)),m,q)-r_prior(log(sqrt(exp(2*z)+.2^2))))
  v<-exp(2*z)
  a<-r_prior(z)
  for(x in r){
    if(kind=="B1"){
      hi<-dnorm(x,0,sqrt(v+.35^2),log=TRUE)+log(.05)
      lo<-dnorm(x,0,sqrt(v),log=TRUE)+log(.95)
      a<-a+pmax(lo,hi)+log1p(exp(-abs(hi-lo)))
    }else if(kind=="D2"){
      a<-a+dt(x/exp(z),6,log=TRUE)-z
    }else if(kind=="C1"){
      vv<-outer(v,rule$add,"+")
      a<-a+log(c((exp(-.5*x^2/vv)/sqrt(2*pi*vv))%*%rule$w))
    }else stop("unsupported setting")
  }
  a
}
r_T10_check<-function(b){
  e<-b$env; t<-b$S$rb$tmb_data; x<-b$X
  kind<-b$kind
  rule<-if(kind=="C1")r_C1(t$residual_scale_value[1])
  m<-t$residual_scale_mode
  stopifnot(abs(b$pr$parameters$log_scale[3]-r_m)<1e-12,all(t$weight==1),all(t$residual_parent<0),
    all(t$log_scale_prior_mean==r_m),all(t$log_scale_prior_sd==1.5),
    all(m==c(control=0L,A2=4L,B1=7L,C1=9L,D2=12L)[kind]))
  cat("T10",kind,"states",b$S$n,"latent",length(b$u),"seed",b$seed,
      "dt/history",t$dt,t$history,"totals",sum(t$y0),sum(t$y1),
      "nonzero",sum(t$y0>0),sum(t$y1>0),"majors",t$n_major,"ref0",t$reference,
      "b7b",sum(t$zeta_override),"codes",unique(m),"order",unique(t$residual_scale_value),
      "labels",n1_hash(b$S$labels),"map",n1_hash(b$pr$map),"\n")
  f<-function(x) -as.numeric(e$f(x,order=0L))
  gaps<-list()
  for(step in 0:1){
    y<-x
    y[b$u]<-y[b$u]+step*.003*cos(seq_along(b$u))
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
    const<-prior+sum(dpois(t$y0,exp(eta),log=TRUE))+sum(dpois(t$y1,exp(report$log_intensity1),log=TRUE))
    L<-list(function(z) r_norm(z,sum(grp==1),sum(coef[grp==1]^2)),
            function(z) r_norm(z,sum(grp==2),sum(coef[grp==2]^2)),
            function(z) r_resid(z,r,kind,rule))
    logz<-function(z)sum(unlist(Map(function(l,a)l(a),L,z)))
    joint<-function(z){a<-y;a[b$z]<-z;f(a)}
    step_z<-c(.31,-.44,.16)
    out<-(z0+step_z<n2_box[1]|z0+step_z>n2_box[2])
    step_z[out]<--step_z[out]
    z1<-z0+step_z
    stopifnot(all(z1>n2_box[1] & z1<n2_box[2]))
    va<-joint(z1)
    axes<-vapply(1:3,function(j){z<-z0;z[j]<-z1[j];joint(z)},0)
    pairs<-combn(1:3,2,function(p){
      z<-z0; z[p]<-z1[p]
      joint(z)-sum(axes[p])+joint(z0)
    })
    single<-vapply(1:3,function(j)axes[j]-joint(z0)-(L[[j]](z1[j])-L[[j]](z0[j])),0)
    mixed<-max(abs(c(va-sum(axes)+2*joint(z0),pairs,single)))
    level<-max(abs(c(joint(z0)-const-logz(z0),va-const-logz(z1))))
    y1<-y; y1[b$z]<-z1
    grad<-abs(as.numeric(e$f(y1,order=1L))[b$z]+vapply(1:3,function(j){
        d<-1e-5
        (L[[j]](z1[j]+d)-L[[j]](z1[j]-d))/(2*d)},0))
    t1<-which(names(y)=="theta1"); N<-sum(t$y1)
    logdepth<-function(y) {
      a<-e$report(y)$log_intensity1
      rate<-sum(exp(a-y[t1]))
      lp<-dgamma(exp(y[t1]),shape=N,rate=rate,log=TRUE)+y[t1]
      ref<-lgamma(N)+sum(t$y1*(a-log(sum(exp(a))))-lgamma(t$y1+1))
      stopifnot(abs(sum(dpois(t$y1,exp(a),log=TRUE))-lp-ref)<1e-7)
      f(y)-lp
    }
    yy<-y; yy[t1]<-yy[t1]+.4
    depth<-abs(logdepth(yy)-logdepth(y))
    # Check Z2-A via direct calls to the unmodified TMB tape along each axis.
    ints<-vapply(L,r_adapt,0)
    check<-vapply(1:3,function(j){
      anchor<-L[[j]](z0[j])-joint(z0)
      r_adapt(function(z)vapply(z,function(v){w<-z0;w[j]<-v;joint(w)+anchor},0))
    },0)
    stopifnot(max(abs(ints-check))<1e-7)
    gaps[[step+1]]<-c(level=level,mixed=mixed,gradient=max(grad/pmax(1,abs(e$f(y1,order=1L)[b$z]))),
                       depth=depth,integral=max(abs(ints-check)))
  }
  H<-d2dx_detach(e$spHess(x,random=TRUE))
  fct<-Matrix::Cholesky(H,LDL=FALSE,super=FALSE,perm=TRUE)
  cz<-Matrix::expand(fct)
  P<-cz$P; L<-cz$L
  u<-cos(seq_along(b$u))
  err<-max(abs(H%*%Matrix::solve(fct,u)-u))
  ld<-sum(log(Matrix::diag(L)))
  cat("SPARSE",kind,b$S$n,"nnz(H,L)",Matrix::nnzero(H),Matrix::nnzero(L),
       "selected",sum(m!=0L),"indices",n1_hash(which(m!=0L)),"\n")
  if(b$S$n==12)stopifnot(abs(ld-as.numeric(determinant(as.matrix(H),logarithm=TRUE)$modulus)/2)<1e-7)
  stopifnot(abs(-f(x)+ld-length(u)*log(2*pi)/2-b$S$posterior_objective)<.001)
  g<-apply(do.call(rbind,gaps),2,max)
  cat("IDENTITY",kind,b$S$n,"level rectangle gradient depth integral solve",g,err,"\n")
  stopifnot(max(g,err)<1e-7)
  invisible(list(H=H,P=P,L=L,ld=ld))
}
