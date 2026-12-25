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
M <- function(x)Rmpfr::mpfr(x,192)
B <- n4_pairs(n4_search(n4_make(3L,"B1"),FALSE))
B$mask <- n5_mask(B,B$A)
N <- 4L
X <- B$x+backsolve(B$Q$U,.10*matrix(sin(seq_len(B$d*N)),B$d))
Z <- matrix(B$z,3,N); Z[3,c(2,4)] <- log(.00017)
L <- n4_ratio(B,X,Z,1)
phys <- function(v,z)n4_transform(B,matrix(v),matrix(z),1)$x[,1]
native <- function(v,z){
 b <- B$C$b; u <- b$X
 u[b$u[-B$C$it]]<-v;u[b$z]<-z
 n3_exact_level(B$C,u)
}
logG <- function(v,z) {
 cv <- chol2inv(B$Q$U); d <- v-B$x
 ( -length(d)*log(2*pi)-as.numeric(determinant(cv)$modulus)-sum(d*solve(cv,d)) )/2+
 sum(dnorm(z,log(.01),1.5,log=TRUE))-3*log(diff(pnorm(n2_box,log(.01),1.5)))
}
joint <- function(v,z,t) {
 d <- z-B$z
 jac <- sum(d*c(length(B$ix1),length(B$ix2),B$n))
 (1-t)*logG(v,z)+t*(native(phys(v,z),z)+jac)
}
qnormM <- function(e,mu,sd)exp(-((M(e)-M(mu))/M(sd))^2/2)/M(sd)/sqrt(2*Rmpfr::Const("pi",192))
bits <- function(e,sd,b) {
 a <- M(".95")*qnormM(e,0,sd)
 d <- M(".05")*qnormM(e,0,sqrt(sd^2+.35^2))
 as.numeric(log(if(b)d else a)-log(a+d))
}
# Reconstruct the actual guided proposal using entire physical tape levels.
# Conditional log likelihood differs by a common constant, which cancels in p.
approach <- function(v,z,j) {
 x <- phys(v,z); s <- exp(z[3]); wide <- sqrt(s*s+.35^2)
 trend <- c(B$D%*%x[B$V$coef])[j]
 lk <- function(e)vapply(e,function(a){
   x[B$V$g[j]] <- trend+a
   native(x,z)-as.numeric(log(M(".95")*qnormM(a,0,s)+M(".05")*qnormM(a,0,wide)))
 },0)
 guide <- function(x0,sd){
  h <- .003; y <- lk(x0+c(-h,0,h))
  slope <- diff(y[c(1,3)])/(2*h)
  curv <- max(0,(2*y[2]-y[1]-y[3])/h^2)
  variance <- 1/(curv+1/sd^2)
  c(max(-5*sd,min(5*sd,variance*(slope+x0*curv))),sqrt(variance))
 }
 n <- guide(0,s); b <- guide(guide(0,wide)[1],wide)
 G <- matrix(0,5,5); k<-1:4; G[cbind(k,k+1)]<-sqrt(k)
 rule <- eigen(G+t(G),symmetric=TRUE)
 integ <- function(guide,prior){
  at <- guide[1]+guide[2]*rule$values; lkval<-lk(at)
  v <- sum(M(rule$vectors[1,]^2)*exp(M(lkval-max(lkval)))*
       qnormM(at,0,prior)/qnormM(at,guide[1],guide[2]))
  as.numeric(log(v))+max(lkval)
 }
 p <- .01+.98*plogis(log(.05/.95)+integ(b,wide)-integ(n,s))
 list(p=p,g=list(n,b),sd=c(s,wide))
}
qden <- function(q,b,e) {
 j <- as.integer(b)+1L; a<-q$g[[j]]
 as.numeric(log(if(b)M(q$p) else 1-M(q$p))+
      log(M(".95")*qnormM(e,a[1],a[2])+M(".05")*qnormM(e,0,q$sd[j])))
}
idx <- c(1L,2L,1L,2L)
for(ids in list(list(idx),list(idx,B$pair[idx]))){
 set.seed(4321L+length(ids))
 v<-n5_local(B,X,Z,1,L,ids)
 D<-r<-numeric(N)
 for(j in seq_len(N))for(k in seq_along(ids)) {
   take<-ids[[k]][j]; w<-v$parts[[k]]; z<-Z[,j]; s<-exp(z[3])
   fwd<-approach(X[,j],z,take); rev<-approach(v$y[,j],z,take)
   D[j]<-D[j]+qden(rev,w$b[j],w$e[j])-qden(fwd,w$d[j],w$v[j])
   r[j]<-r[j]+bits(w$v[j],s,w$d[j])-bits(w$e[j],s,w$b[j])
 }
 for(t in c(0,.25,.5,.75,.9,1)){
  set.seed(4321L+length(ids))
  v2<-n5_local(B,X,Z,t,L,ids)
  direct<-vapply(seq_len(N),function(j)joint(v$y[,j],Z[,j],t)-joint(X[,j],Z[,j],t),0)+r+D
  gap<-max(abs(v2$logA-direct)/pmax(1,abs(direct)))
  cat("N5_LOCAL_MH",length(ids),t,"q",max(abs(D-v2$D)),"bit",max(abs(r-v2$rbit)),"scaled",gap,"\n")
  stopifnot(max(abs(v$y-v2$y))==0,gap<1e-7,max(abs(D-v2$D))<1e-7)
 }
}
for(t in c(0,.25,.5,.75,.9,1)){
 set.seed(17211L)
 f<-n5_bank(B,X,Z,t,L)
 rev<-n5_bank(B,f$y,Z,t,f$L,f$ij[,2:1],f$newbits)
 direct<-vapply(seq_len(N),function(j){
   z<-Z[,j]; s<-exp(z[3]); ej<-function(v){xx<-phys(v,z);xx[B$V$g]-c(B$D%*%xx[B$V$coef])}
   ex<-ej(X[,j]);ey<-ej(f$y[,j]); k<-f$ij[j,]
   lab<-sum(vapply(seq_len(B$n),function(i)bits(ey[i],s,f$newbits[i,j])-bits(ex[i],s,f$bits[i,j]),0))
   T<-solve(B$A[[k[2]]]$U,B$A[[k[1]]]$U)
   joint(f$y[,j],z,t)-joint(X[,j],z,t)+lab+as.numeric(determinant(T)$modulus)
 },0)
 gap<-max(abs(direct-f$logA)/pmax(1,abs(direct)))
 cat("N5_BANK_MH",t,"reversal",max(abs(f$logA+rev$logA)),"scaled",gap,"\n")
 stopifnot(gap<1e-7,max(abs(f$logA+rev$logA))<1e-7,
           max(abs(X-rev$y))<1e-7,all(rev$newbits==f$bits))
}
kn_run2_assert_guard()
