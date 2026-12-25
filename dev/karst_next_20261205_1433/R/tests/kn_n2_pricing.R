# Isolated synthetic pricing of a single-mode M2 block on R1.
# Uses no panel records, no observed data, no N1 timing values and no scheduler.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
kn_run2_assert_guard()
stopifnot(endsWith(normalizePath(find.package("karst")),"/build/d2d/lib_d2d_l1r1/karst"))
clock_n2 <- function() sum(proc.time()[1:2])
n2_price <- function(p,kind) {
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
  key<-paste("karst_next","OL1d","N2","price",p,kind,sep="|")
  seed<-km_seed(key)
  set.seed(seed)
  args<-list(counts=Y,dt=11,beta=.00049,history=11)
  if (kind!="control") args$ol1d<-list(setting=kind,labels=TRUE)
  fit<-do.call(karst::fit_sparse_joint,args)
  S <- mm_setup(fit)
  e <- S$env
  x <- S$stored
  o <- e$random
  h <- d2dx_detach(e$spHess(x,random=TRUE))
  d <- length(o)
  stopifnot(nrow(h)==d)
  # Simplicial CHOLMOD, with explicit row permutation. H = P' L L' P.
  fac <- Matrix::Cholesky(h,LDL=FALSE,super=FALSE,perm=TRUE)
  z <- Matrix::expand(fac)
  L <- z$L
  P <- z$P
  half <- sum(log(Matrix::diag(L)))
  stopifnot(max(abs(h-Matrix::crossprod(Matrix::t(L)%*%P)))<1e-6*max(abs(h)))
  J0<-as.numeric(e$f(x,order=0L))
  lp<-J0+half-d/2*log(2*pi)
  stopifnot(is.finite(lp),abs(lp-S$posterior_objective)<.001)
  # Exact removal of the common log-depth factor at this point.
  yy<-as.numeric(Y[,2])
  YY<-as.numeric(S$y[,2])
  stopifnot(sum(yy)==sum(YY),all(S$rb$problem$tmb_data$weight==1))
  it<-o[which(names(x)[o]=="theta1")]
  stopifnot(length(it)==1L)
  collapse <- function(x) {
    eta<-as.numeric(S$objective$report(x)$log_intensity1)
    stopifnot(length(eta)==length(YY))
    log_rate<-log(sum(exp(eta-x[it])))
    logcond<-dgamma(exp(x[it]),shape=sum(YY),rate=exp(log_rate),log=TRUE)+x[it]
    exact<-lgamma(sum(YY))+sum(YY*(eta-log(sum(exp(eta))))-lgamma(YY+1))
    stopifnot(abs(sum(dpois(YY,exp(eta),log=TRUE))-logcond-exact)<1e-8)
    e$f(x,order=0L)+logcond
  }
  xa<-x; xa[it]<-xa[it]+.42
  stopifnot(abs(collapse(x)-collapse(xa))<1e-7)
  draw<-function(n,rep) {
    set.seed(km_seed(paste(key,"M2",n1_hash(fit$posterior$log_scale),rep,sep="|")))
    b<-matrix(rnorm(n*d),d,n)
    tdraw<-runif(n)<.1
    if(any(tdraw)) b[,tdraw]<-sweep(b[,tdraw,drop=FALSE],2,sqrt(rchisq(sum(tdraw),7)/7),"/")
    u<-as.matrix(Matrix::t(P)%*%Matrix::solve(Matrix::t(L),b))
    dist<-colSums(u*as.matrix(h%*%u))
    stopifnot(max(abs(dist-colSums(b*b)))<1e-6*max(dist))
    a<-log(.9)+half-d/2*log(2*pi)-dist/2
    c<-log(.1)+half+lgamma((7+d)/2)-lgamma(7/2)-d/2*log(7*pi)-(7+d)/2*log1p(dist/7)
    k<-pmax(a,c)
    logq<-k+log(exp(a-k)+exp(c-k))
    u<-u+x[o]
    jw<-vapply(seq_len(n),function(i) {
      y<-x; y[o]<-u[,i]; as.numeric(e$f(y,order=0L))
    },0)
    stopifnot(all(is.finite(logq)),all(is.finite(jw)))
    lw<--jw-logq
    w<-exp(lw-max(lw))
    w<-w/sum(w)
    c(log_correction=max(lw)+log(mean(exp(lw-max(lw))))+lp,ess=1/sum(w*w),maxw=max(w))
  }
  invisible(draw(16L,0L))
  n<-256L
  start<-clock_n2()
  res<-vapply(1:4,function(j)draw(n,j),numeric(3))
  cpu<-clock_n2()-start
  # Repeated likelihood-only pricing. The target evaluations are necessary in this implementation.
  start<-clock_n2()
  for (i in 1:4096) invisible(e$f(x,order=0L))
  only<-clock_n2()-start
  cat("SYNTHETIC",kind,"p",p,"states",S$n,"latent",d,"ESS_range",range(res[2,]),"max_weight",max(res[3,]),"correction_range",range(res[1,]),
      "cpu_s_1024",cpu,"us_draw",1e6*cpu/(4*n),"us_target_only",1e6*only/4096,"\n")
}
kn_run2_assert_guard()
for(p in c(3L,8L,18L,22L)) for(kind in c("control","B1")) n2_price(p,kind)
kn_run2_assert_guard()
