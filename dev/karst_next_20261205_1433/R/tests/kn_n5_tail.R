source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")

# Explicitly check the exceptional direct-parent configuration, j=1 in R.
B<-n4_make(3L,"D2");r_T10_check(B$C$b)
X<-matrix(B$x,ncol=1);Z<-matrix(B$z,ncol=1)
t<-B$t;y<-t$y1;Y<-sum(y);j<-1L;eta<-X[B$V$zeta,1]
self<-B$cfg[[4]];edges<-which(t$edge_from==0)
fed<-as.logical(B$cfg[[12]])
stopifnot(!fed[1],self[1]>0,abs(B$C$b$S$weight[1]-.5)<1e-12)
lim<-rep(-Inf,B$n);lim[1]<-eta[1]
for(i in unique(t$edge_to[edges]+1L)){
  E<-edges[t$edge_to[edges]+1L==i]
  lim[i]<-eta[1]+log(2/self[1])+n2_lse(t$edge_log_prob[E])
}
active<-y>0;stopifnot(all(is.finite(lim[active])))
bal<-rep(-Inf,B$n)
for(i in which(fed)){
  E<-which(t$edge_to==i-1L&t$edge_from<t$n_major)
  term<-vapply(E,function(h){
    p<-t$edge_from[h]+1L
    if(p==1L)return(log(2)+t$edge_log_prob[h]+eta[1]-log(self[1]))
    g<-X[B$V$g,1];D<-self*exp(g);v<-sqrt(((D[i]-D[p])*t$history)^2+1e-12)
    log(2)+t$edge_log_prob[h]+g[p]+eta[p]+.5*((D[i]-D[p])*t$history+v)+log(t$history)+log(-expm1(-v)/v)
  },0)
  bal[i]<-n2_lse(term)
}
level<-if(t$level_free==1)X[B$V$balance_level,1] else B$cfg[[1]][13]
I<-fed & is.finite(lim)
target<-sum(y[active]*(lim[active]-n2_lse(lim[is.finite(lim)])))-.5*sum(((eta[I]-bal[I]-level-t$balance_offset[I])/t$balance_sd)^2)
points<-c(-500,-128,-64,0,4,6,10,20,40,64,120,300,500)
T<-function(r,Z).Call("n5_cond",X,Z,B$cfg,j,matrix(r,ncol=1))
curve<-T(points,Z)
for(i in seq_along(points))cat("DTAIL",points[i],curve[i],target,curve[i]-target,curve[i+length(points)],"\n")
stopifnot(max(abs(curve[which(points>=40)]-target))<1e-7)
for(s in c(1e-4,.01,.5))for(jj in which(B$obs)){
  Z[3,1]<-log(s)
  v<-n5_curve(B,X,Z,jj,1,1)
  z<-n5_curve(B,X,Z,jj,1,2)
  delta<-max(abs(v[[1]][3:6]-z[[1]][3:6]))
  # Upper bound on omitted t6 probability under the variable conditional.
  e<-matrix(0);ll0<-.Call("n5_cond",X,Z,B$cfg,as.integer(jj),e)[1]
  b<-B$C$b;full<-b$X;full[b$u[-B$C$it]]<-X;full[b$z]<-Z
  full[b$u[-B$C$it][B$V$g[jj]]]<-c(B$D%*%X[B$V$coef])[jj]
  native<-b$env$report(full);l<-native$log_intensity1;l<-l-n2_lse(l)
  gain<-sum(y[active]*(log(y[active]/Y)-l[active]))+sum(((native$balance_residual[fed]-t$balance_offset[fed])/t$balance_sd)^2)/2
  bound<-min(1,exp(ll0+gain-v[[2]][5]+log(2)+pt(-64/s,6,log.p=TRUE)))
  cat("TAILBOUND",s,jj,bound,delta,v[[2]][5],v[[1]][3:6],"\n")
  stopifnot(delta<1e-7)
}
kn_run2_assert_guard()
cat("END TAIL\n")
