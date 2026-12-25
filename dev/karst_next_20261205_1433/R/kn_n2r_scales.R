# Numerical kernels for local artificial conditional-integration checks.
# Requires n2_legendre, n2_lse, n2_box and n2_normal.
r_m <- log(.01)
r_prior <- function(z) dnorm(z,r_m,1.5,log=TRUE)
r_norm <- function(z,n,Q) r_prior(z)-n*(z+.5*log(2*pi))-.5*Q*exp(-2*z)
r_rule <- function(n,a=n2_box[1],b=n2_box[2]) {
  g<-n2_legendre(n)
  list(z=a+(b-a)*g$u,w=g$w*(b-a))
}
r_adapt <- function(f,tol=1e-10) {
  # Scan for local maxima, split at every grid peak and the global maximizer.
  x<-seq(n2_box[1],n2_box[2],length.out=65)
  y<-f(x)
  peak<-which(diff(sign(diff(y)))<0)+1L
  pts<-vapply(peak,function(i)optimize(f,x[c(i-1,i+1)],maximum=TRUE,tol=1e-10)$maximum,0)
  ends<-sort(unique(c(n2_box,x[peak],pts)))
  base<-max(y,f(ends))
  area<-sum(vapply(seq_len(length(ends)-1L),function(j)
    integrate(function(t) exp(f(t)-base),ends[j],ends[j+1L],
              abs.tol=tol*1e-3,rel.tol=tol,subdivisions=350L)$value,0))
  stopifnot(is.finite(area),area>0)
  base+log(area)
}
r_direct <- function(n,Q) r_adapt(function(z)r_norm(z,n,Q))
r_tab <- function(n,limit=.25,knots=513L) {
  # Tabulate log integral in log(1 + Q / 1e-8). Validate interpolation independently.
  v<-seq(0,log1p(limit/1e-8),length.out=knots)
  y<-vapply(expm1(v)*1e-8,function(q)r_direct(n,q),0)
  pred<-splinefun(v,y,method="fmm")
  fn<-function(q) {
    stopifnot(all(q>=0),all(is.finite(q)))
    inside<-q<=limit
    val<-numeric(length(q))
    val[inside]<-pred(log1p(q[inside]/1e-8))
    if(any(!inside))val[!inside]<-vapply(q[!inside],function(a)r_direct(n,a),0)
    val
  }
  q<-1e-8*expm1(v[-length(v)]+diff(v)*.467)
  q<-c(q,0,1e-16,limit*(1-1e-7),limit,limit+.001)
  direct<-vapply(q,function(a)r_direct(n,a),0)
  err<-max(abs(fn(q)-direct))
  list(f=fn,max_error=err,checked=length(q),limit=limit,n=n,knots=knots)
}
r_t9 <- list(c(.01,-.02),c(.003,.01,-.015),c(.02,-.01,0,.04))
r_Q <- function(r,x) sum(r[-1]^2)+(r[1]+.01*x)^2
r_zbar <- function(v,Q,g) {
  z<-g$z
  lw<-r_norm(z,length(v),Q)+log(g$w)
  sum(z*exp(lw-n2_lse(lw)))
}
r_gauss_weights <- function(x) {
  # Return normalized weights plus log integral.
  L<-n2_lse(x)
  list(w=exp(x-L),logF=L)
}
r_vector <- function(w,x) {
  z<-cumsum(w[order(x)])
  xs<-sort(x)
  u<-sum(w*x)
  c(mean=u,var=sum(w*(x-u)^2),positive=sum(w*(x>0)),lo=xs[which(z>=.025)[1]],hi=xs[which(z>=.975)[1]])
}
r_cond <- function(x,tables=NULL) {
  v<-lapply(seq_along(r_t9),function(j){
    r<-r_t9[[j]]; q<-r_Q(r,x)
    if(j<3 && !is.null(tables)) return(tables[[j]]$f(q))
    vapply(q,function(b)r_direct(length(r),b),0)
  })
  Reduce("+",v)+r_prior(r_m)
}
r_xyz <- function(n) {
  # Independent product cubature with x integrated analytically.
  g<-r_rule(n)
  i<-expand.grid(a=1:n,b=1:n,c=1:n)
  P<-lapply(i,function(j) exp(-2*g$z[j]))
  logd<-Reduce("+",Map(function(r,j) {
    z<-g$z
    ll<-r_prior(z)+log(g$w)
    for(a in r) ll<-ll+dnorm(a,0,exp(z),log=TRUE)
    ll[j]
  },r_t9,i))+r_prior(r_m)
  A<-1+.0001*Reduce("+",P)
  B<--.01*Reduce("+",Map(function(r,p)r[1]*p,r_t9,P))
  fixed<-n2_lse(logd)
  a<-r_gauss_weights(logd+B*B/(2*A)-.5*log(A))
  bar<-B/A
  c(fixed=fixed,logF=a$logF,n2_normal(a$w,bar,1/sqrt(A)),
    within=sum(a$w/A),mode=0,scale=sum(a$w*(bar-sum(a$w*bar))^2),history=0,
    vapply(i,function(j)sum(a$w*g$z[j]),0))
}
r_t6 <- function(n) {
  # After x is integrated out, the three scales are independent.
  # Integrate the sum of the first two using the conditional difference law.
  h<-c(1,4,16); factor<-c(1,2,.5)
  centers<-rbind(rep(-4,3),c(-5,-3,-2),c(-4,-4,0))
  a<-n2_box[1]; b<-n2_box[2]
  g<-r_rule(n)
  u<-c(a+g$z,b+g$z)
  rad<-pmin(u-2*a,2*b-u)
  ix<-expand.grid(i=seq_along(u),j=seq_along(g$z))
  banks<-lapply(1:3,function(j){
    m<-centers[j,]
    sd<-.6*sqrt(2); d<-m[1]-m[2]
    w12<-rep(g$w,2)*dnorm(u,sum(m[1:2]),sd)*(pnorm(rad,d,sd)-pnorm(-rad,d,sd))
    w3<-g$w*dnorm(g$z,m[3],.6)
    w<-w12[ix$i]*w3[ix$j]
    y<-log(h[j])+(u[ix$i]+g$z[ix$j])/3
    list(E=2.7*factor[j]*sum(w),w=w/sum(w),y=y,
         exact=log(2.7*factor[j])+sum(log(n2_boxprob(m,.6))))
  })
  E<-vapply(banks,"[[",0,"E")
  y<-unlist(lapply(banks,"[[","y"))
  K<-c("H0","H1","H2")
  summary<-unlist(lapply(K,function(k){
    p<-n2_history(h,log(E),k)$p
    w<-unlist(Map(function(t,v)t$w*v,banks,p))
    c(p,n2_normal(w,y,rep(.5,length(y))))
  }))
  c(log(E),summary,max(abs(log(E)-vapply(banks,"[[",0,"exact"))))
}
