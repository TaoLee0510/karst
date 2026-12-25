# N2 mixture diagnostics. No external I/O or fitting.
# A component can be a quadrature node, posterior draw or complete conditional fit.
# The caller must establish comparability, completeness and moment existence.
n2_moment_check <- function(means,variances,mass,history,node,mode,complete) {
  stopifnot(is.matrix(means),is.numeric(means),nrow(means)>0L,ncol(means)>0L,
     is.matrix(variances),is.numeric(variances),identical(dim(means),dim(variances)),
     is.numeric(mass),all(is.finite(mass)),all(mass>=0),any(mass>0),
     length(mass)==nrow(means),length(history)==nrow(means),length(node)==nrow(means),
     length(mode)==nrow(means),!anyNA(c(history,node,mode)),
     length(complete)==1L,is.logical(complete),!is.na(complete))
  if(!complete) return(list(ok=FALSE,reason="incomplete distribution"))
  if(any(!is.finite(means))||any(!is.finite(variances))||any(variances<0))
    return(list(ok=FALSE,reason="invalid moments"))
  use<-mass>0
  w<-mass[use]/max(mass)
  w<-w/sum(w)
  u<-means[use,,drop=FALSE]
  v<-variances[use,,drop=FALSE]
  h<-factor(history[use])
  z<-interaction(h,factor(node[use]),drop=TRUE)
  k<-interaction(z,factor(mode[use]),drop=TRUE)
  avg<-function(a)as.vector(crossprod(w,a))
  conditional<-function(g) {
    gid<-as.integer(g)
    p<-as.vector(rowsum(matrix(w,ncol=1L),gid,reorder=TRUE))
    if(any(!is.finite(p)|p<=0))stop("invalid grouped mass")
    (rowsum(u*w,gid,reorder=TRUE)/p)[gid,,drop=FALSE]
  }
  mu<-avg(u)
  atmode<-conditional(k)
  atscale<-conditional(z)
  athistory<-conditional(h)
  parts<-rbind(within=avg(v+(u-atmode)^2),mode=avg((atmode-atscale)^2),
    scale=avg((atscale-athistory)^2),history=avg(sweep(athistory,2L,mu)^2))
  variance<-avg(v+sweep(u,2L,mu)^2)
  if(any(!is.finite(c(mu,variance,parts))))return(list(ok=FALSE,reason="nonfinite aggregate"))
  stopifnot(max(abs(colSums(parts)-variance)/pmax(1,variance))<=1e-7)
  list(ok=TRUE,mean=mu,variance=variance,parts=parts)
}
n2_residual_screen <- function(e,d2,mass,history,node,mode,complete) {
  ans<-n2_moment_check(e,d2,mass,history,node,mode,complete)
  if(!ans$ok) return(ans)
  if(any(ans$variance<=0)) return(list(ok=FALSE,reason="nonpositive residual variance"))
  scores<-abs(ans$mean)/sqrt(ans$variance)
  if(any(!is.finite(scores)))return(list(ok=FALSE,reason="nonfinite residual score"))
  c(ans,list(Z=scores,M=max(scores),argmax=which.max(scores)))
}
n2_relative_draws <- function(g,log_self,major,counts) {
  stopifnot(is.matrix(g),is.numeric(g),is.logical(major),is.numeric(counts),
    all(is.finite(c(g,log_self,counts))),all(counts>=0),!anyNA(major),
    length(log_self)==ncol(g),length(major)==ncol(g),length(counts)==ncol(g),
    sum(counts[major])>0)
  rate<-sweep(exp(g),2L,2*exp(log_self)-1,"*")
  if(any(!is.finite(rate)))stop("cannot establish finite rate")
  sweep(rate,1L,as.vector(rate%*%(counts*major/sum(counts[major]))))
}
