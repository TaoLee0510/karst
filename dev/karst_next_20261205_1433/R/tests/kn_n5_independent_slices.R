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
# Integrate the complete physical target on fixed g slices. All other
# physical free coordinates retain their values. No sparse N5 evaluator is used.
one_slice <- function(B,X,Z,i,n) {
 t <- B$t; b <- B$C$b; idx <- B$V$g[i]
 trend <- c(B$D%*%X[B$V$coef])[i]
 s <- exp(Z[3]); sds <- if(B$k=="B1")c(s,sqrt(.35^2+s^2)) else s
 pr <- if(B$k=="B1")c(.95,.05) else 1
 prior <- function(g)sum(pr*dnorm(g,trend,sds))
 Y <- sum(t$y1)
 joint <- function(g) vapply(g,function(u){
   full <- b$X; full[b$u[-B$C$it]] <- X
   full[b$u[-B$C$it][idx]] <- u
   full[b$z] <- Z
   report <- b$env$report(full)
   l <- report$log_intensity1
   total <- max(l)+log(sum(exp(l-max(l))))
   full[b$u[B$C$it]] <- full[b$u[B$C$it]]+log(Y)-total
   # Guard the double-native count implementation in its known tail.
   if(min(l-total+log(Y)) < -640)return(n3_exact_level(B$C,full))
   out <- -as.numeric(b$env$f(full,order=0L)) -Y*log(Y)+Y+lgamma(Y)
   stopifnot(is.finite(out))
   out
 },0)
 anchor <- joint(trend)
 # Rigorous upper bound on the variable part after removing the one prior.
 full <- b$X; full[b$u[-B$C$it]]<-X; full[b$u[-B$C$it][idx]]<-trend; full[b$z]<-Z
 native <- b$env$report(full); l <- native$log_intensity1
 l <- l-max(l)-log(sum(exp(l-max(l))))
 active <- t$y1>0
 gain <- sum(t$y1[active]*(log(t$y1[active]/Y)-l[active]))
 fed <- as.logical(B$cfg[[12]])
 if(any(fed))gain <- gain+sum(((native$balance_residual[fed]-t$balance_offset[fed])/t$balance_sd)^2)/2
 logupper <- anchor-log(prior(trend))+gain
 panel_scales <- if(length(sds)==2L)exp(seq(log(sds[1]),log(sds[2]),length.out=5L)) else sds
 cut <- sort(unique(trend+c(outer(c(-32,-20,-14,-10,-7,-4,-2,-1,0,1,2,4,7,10,14,20,32),panel_scales))))
 # Integrate Gauss nodes directly, with absence of any dependence on B1 labels.
 j <- 1:(n-1); jac <- matrix(0,n,n)
 jac[cbind(j,j+1)] <- j/sqrt(4*j*j-1)
 eig <- eigen(jac+t(jac),symmetric=TRUE)
 u <- (eig$values+1)/2; w <- eig$vectors[1,]^2
 panel <- function(lo,hi,m=0L) {
  x <- lo+(hi-lo)*u
  (hi-lo)*sum(w*exp(joint(x)-anchor+m*x))
 }
 raw <- vapply(seq_len(length(cut)-1),function(j){
  x <- cut[j]+diff(cut)[j]*u
  rw <- w*diff(cut)[j]*exp(joint(x)-anchor)
  broad <- if(B$k=="B1") plogis(log(.05/.95)+dnorm(x,trend,sds[2],log=TRUE)-dnorm(x,trend,s,log=TRUE)) else 0
  c(sum(rw),sum(rw*exp(x)),sum(rw*exp(2*x)),sum(rw*broad))
 },numeric(4))
 mass <- sum(raw[1,]); logZ<-log(mass)+anchor
 tailbound <- exp(logupper-logZ+log(2)+pnorm(-32,log.p=TRUE))
 stopifnot(is.finite(tailbound),tailbound<1e-9)
 empcdf <- c(0,cumsum(raw[1,]))/mass
 invert <- function(q) {
   j <- which(empcdf[-1]>=q)[1]
   uniroot(function(x)empcdf[j]+panel(cut[j],x)/mass-q,cut[c(j,j+1)],tol=3e-13)$root
 }
 cdf <- function(v) {
  if(v<=cut[1])return(0); if(v>=tail(cut,1))return(1)
  j <- findInterval(v,cut)
  empcdf[j]+panel(cut[j],v)/mass
 }
 counts <- rowSums(b$S$y)*(seq_len(B$n)<=t$n_major)
 W <- counts/sum(counts); c0 <- 2*exp(t$log_self)-1
 A <- (1-W[i])*c0[i]; C0 <- sum((W*c0*exp(X[B$V$g]))[-i])
 intercept <- -C0
 sign <- if(A==0)as.numeric(intercept>0) else if(C0/A<=0)as.numeric(A>0) else
     if(A>0)1-cdf(log(C0/A)) else cdf(log(C0/A))
 qu <- if(A==0)rep(intercept,2) else {
  gg <- vapply(if(A>0)c(.025,.975) else c(.975,.025),invert,0)
  A*exp(gg)+intercept
 }
 avg <- sum(raw[2,])/mass
 c(logZ=logZ,mean=A*avg+intercept,var=A*A*(sum(raw[3,])/mass-avg^2),
   sign=sign,lo=qu[1],hi=qu[2],gAt=trend,cdfAt=cdf(trend),tailbound=tailbound,broad=sum(raw[4,])/mass)
}
for(kind in c("control","B1")){
 B <- n4_make(3L,kind)
 for(j in 1:3){
   X <- B$x; Z <- B$z; if(j==2)Z[3] <- log(.00017); if(j==3)Z[3] <- n2_box[1]
   i <- which(B$obs)[j]
   low <- one_slice(B,X,Z,i,20L)
   high <- one_slice(B,X,Z,i,32L)
   gap <- max(abs(high-low)/pmax(1,abs(high)))
   cat("N5SPARSE_REF",kind,i,Z[3],high,"gap",gap,"\n")
   stopifnot(gap<=1e-7)
 }
}
kn_run2_assert_guard()
