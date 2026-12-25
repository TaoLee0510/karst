source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
dyn.load(Sys.getenv("KN_N4_SO"))
options(digits=15,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
M <- function(x)Rmpfr::mpfr(x,160L)
dn <- function(x,m,s)exp(-((M(x)-M(m))/M(s))^2/2)/(M(s)*sqrt(2*Rmpfr::Const("pi",160)))
B<-s6_setup(n4_pairs(n4_search(n4_make(3L,"B1"),FALSE)),2L)
counts <- 0:(2^B$n-1)
tab <- sapply(seq_len(B$n),function(j)bitwAnd(counts,bitwShiftL(1L,j-1L))>0)
nn <- rowSums(tab); pk <- do.call(c,lapply(0:3,function(k)
 sum(M(".05")^nn[pmin(nn,3L)==k]*M(".95")^(B$n-nn[pmin(nn,3L)==k]))))
bounds<-log(M(c(".0001",".0002",".001",".01",".5")))
Phi<-function(x)Rmpfr::erfc(-x/sqrt(M(2)))/2
v<-Phi((bounds-log(M(".01")))/M("1.5"))
pz<-diff(v)/(v[5]-v[1])
mass<-outer(as.numeric(pk),as.numeric(pz))
set.seed(229310L)
for(k in 1:4)for(j in 1:4) {
 X<-s6_start(B,12L,k,j)
 stopifnot(all(pmin(colSums(X$b),3L)==k-1L),
  all(X$Z[3,]>=as.numeric(bounds[j])-1e-12),all(X$Z[3,]<=as.numeric(bounds[j+1])+1e-12),
  abs(s6_mass(B,k,j)-mass[k,j])<1e-14)
}
cat("N6_STRATA prior",as.numeric(pk),"bands",as.numeric(pz),"crossSum",sum(mass),"\n")
native <- function(v,z){
 b <- B$C$b; f<-b$X; f[b$u[-B$C$it]]<-v; f[b$z]<-z
 y<-sum(B$t$y1)
 a<-b$env$report(f)$log_intensity1; l<-max(a)+log(sum(exp(a-max(a))))
 f[b$u[B$C$it]]<-f[b$u[B$C$it]]+log(y)-l
 ans<--as.numeric(b$env$f(f,order=0L))-y*log(y)+y+lgamma(y)
 if(!is.finite(ans))return(n3_exact_level(B$C,f))
 ans
}
G<-chol2inv(B$Q$U)[B$ix,B$ix,drop=FALSE]
logq<-function(x,z){
 f<-rep(1,B$d)
 f[B$ix1]<-exp(z[1]-B$z[1]); f[B$ix2]<-exp(z[2]-B$z[2])
 d<-(x/f-B$Q$x)[B$ix]
 -sum(d*solve(G,d))/2-(length(d)*log(2*pi)+as.numeric(determinant(G)$modulus))/2-
 sum(log(f))+sum(dnorm(z,log(.01),1.5,log=TRUE))-
 3*log(diff(pnorm(n2_box,log(.01),1.5)))
}
state<-function(V,i,t){
 z<-V$Z[,i]; x<-V$X[,i]; b<-V$b[,i]; e<-x[B$V$g]-c(B$D%*%x[B$V$coef])
 s<-exp(z[3]);wide<-sqrt(s*s+.35^2); n<-M(".95")*dn(e,0,s); w<-M(".05")*dn(e,0,wide)
 mixture<-sum(log(n+w)); q<-logq(x,z); H<-native(x,z)-as.numeric(mixture)
 label<-sum(log(n[!b]))+sum(log(w[b]))
 stopifnot(abs(q-V$q[i])<1e-7,abs(H-(V$q[i]+V$L[i]))/max(1,abs(H))<1e-7)
 as.numeric(label)+(1-t)*q+t*H
}
guide<-function(V,i,j,t){
 x<-V$X[,i]; z<-V$Z[,i]; s<-exp(z[3]); wide<-sqrt(s*s+.35^2)
 trend<-c(B$D%*%x[B$V$coef])[j]
 # Only this site's residual prior is removed; other factors add a common
 # constant and cancel in the two branch integrals.
 lik<-function(e)vapply(e,function(g){
    x[B$V$g[j]]<-trend+g
    t*(native(x,z)-as.numeric(log(M(".95")*dn(g,0,s)+M(".05")*dn(g,0,wide))))
 },0)
 fit<-function(at,sd){
   h<-.003;y<-lik(at+c(-h,0,h))
   g<-(y[3]-y[1])/(2*h); k<-max(0,(2*y[2]-y[1]-y[3])/h^2)
   v<-1/(k+1/sd^2)
   c(max(-5*sd,min(5*sd,(g+at*k)*v)),sqrt(v))
 }
 n<-fit(0,s);b<-fit(fit(0,wide)[1],wide)
 T<-matrix(0,5,5);k<-1:4;T[cbind(k,k+1)]<-sqrt(k)
 rule<-eigen(T+t(T),symmetric=TRUE)
 I<-function(g,sd){
   at<-g[1]+g[2]*rule$values
   a<-lik(at)
   as.numeric(log(sum(M(rule$vectors[1,]^2)*exp(M(a-max(a)))*dn(at,0,sd)/dn(at,g[1],g[2]))))+max(a)
 }
 list(p=.01+.98*plogis(log(.05/.95)+I(b,wide)-I(n,s)),g=list(n,b),s=c(s,wide))
}
qval<-function(p,z,e){
 j<-1+as.integer(z);s<-p$g[[j]]
 as.numeric(log(if(z)M(p$p) else 1-M(p$p))+log(M(".95")*dn(e,s[1],s[2])+M(".05")*dn(e,0,p$s[j])))
}
set.seed(132763L)
V<-s6_start(B,4L)
j<-c(1L,2L,5L,1L); l<-B$pair[j]
for(ids in list(list(j),list(j,l))){
 for(times in list(c(0,.1),c(.25,.5),c(.9,.99),c(.75,.75),c(.99,1))){
  t<-times[1]; tn<-times[2]
  s<-s6_local(B,V,t,tn,ids); Y<-s$Y; f<-r<-numeric(4)
  for(i in 1:4)for(v in ids){
    k<-v[i]
    f[i]<-f[i]+qval(guide(V,i,k,tn),Y$b[k,i],Y$E[k,i])
    r[i]<-r[i]+qval(guide(Y,i,k,t),V$b[k,i],V$E[k,i])
  }
  direct<-vapply(1:4,function(i)state(Y,i,tn)-state(V,i,t),0)+r-f
  gap<-max(abs(direct-s$logA)/pmax(1,abs(direct)))
  delta<-max(abs(c(f-s$f,r-s$r)))
  cat("N6_AUXILIARY",length(ids),t,tn,"proposal",delta,"scaledWeight",gap,"\n")
  stopifnot(delta<1e-7,gap<1e-7)
 }
}
kn_run2_assert_guard()
