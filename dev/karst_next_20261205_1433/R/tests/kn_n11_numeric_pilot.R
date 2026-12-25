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
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_kernel.R")
source("R/kn_n11_train.R")
source("R/kn_n11_founder.R")
kn_run2_assert_guard()
options(digits=16)
B <- e8_case(3L)
env <- new.env(parent=.GlobalEnv)
env$s7_join <- function(D){env$W <- s7_join(D);env$W}
env$saveRDS <- function(object,file){env$P <- object;invisible(NULL)}
train <- a11_train;environment(train) <- env;train(B)
W <- env$W;P <- env$P;n <- ncol(W$X)
base <- B$base[[1]];f <- matrix(1,nrow(W$X),n)
for(j in seq_len(n)){f[B$ix1,j] <- exp(W$z[1,j]-B$z[1]);f[B$ix2,j] <- exp(W$z[2,j]-B$z[2])}
s <- W$X[B$ix,,drop=FALSE]/f[B$ix,,drop=FALSE]
res <- W$X[B$V$g,,drop=FALSE]-B$D%*%W$X[B$V$coef,,drop=FALSE]
sd <- sqrt(exp(2*matrix(W$z[3,],B$n,n,byrow=TRUE))+.35^2*W$b)
u <- rbind(base$U%*%sweep(s,1,base$m,"-"),res/sd)
E <- a11_eval(B,u,W$z,W$b)
delta <- max(abs(W$X-E$X))
g <- e8_regions(B,W)
covErr <- 0;minEig <- Inf
whole <- cov.wt(t(u),wt=W$w,method="ML",cor=TRUE)$cor
for(i in seq_along(which(B$obs))){
 resIdx <- length(B$ix)+which(B$obs)[i]
 cs <- setdiff(length(B$ix)+seq_len(B$n),resIdx)
 top <- head(cs[order(abs(whole[cs,resIdx]),decreasing=TRUE)],2L)
 shared <- head(order(abs(whole[seq_along(B$ix),resIdx]),decreasing=TRUE),4L)
 expect <- list(resIdx,c(resIdx,top),unique(c(shared,length(B$ix)+which(B$obs),resIdx,top)))
 stopifnot(all(vapply(1:3,function(j)identical(as.numeric(P$blocks[[3*i-3+j]]),as.numeric(expect[[j]])),TRUE)))
}
for(j in sort(unique(g))){
 take <- g==j
 C <- cov.wt(t(u[,take,drop=FALSE]),wt=W$w[take],method="ML")$cov
 for(k in seq_along(P$blocks)){
  at <- P$blocks[[k]];D <- .8*C[at,at,drop=FALSE]+.2*diag(length(at))
  actual <- crossprod(P$geom[[j]][[k]]);covErr <- max(covErr,abs(D-actual))
  minEig <- min(minEig,eigen(actual,symmetric=TRUE,only.values=TRUE)$values)
 }
}
# Actual observed-major center and reference innovations from the independently
# replayed native sparse fixture. Reuse the archived soft endpoints only.
ix <- c(27,48,500,742,911,1143,1268,1733,2019)
w <- W$w[ix]/sum(W$w[ix]);ids <- c(1,1,1,4,2,3,3,3,6)
F <- n4_fx(B,W$X[,ix,drop=FALSE]);cut <- P$tailpts
H <- do.call(cbind,lapply(1:ncol(F),function(j){
   v <- max(.001,.05*diff(cut[j,]))
   cbind(.001+.998*plogis((cut[j,1]-F[,j])/v),.001+.998*plogis((F[,j]-cut[j,2])/v))
}))
proxyErr <- max(abs(H-f11_proxy(B,P,E,ix)));resetErr <- 0
tailStat <- function(w,id,H){
 t(sapply(1:ncol(H),function(j){v<-w*H[,j];f<-tapply(v,id,sum)/sum(v)
 c(sum(v),sum(v)^2/sum(v^2),1/sum(f^2),max(f))}))
}
for(correct in c(FALSE,TRUE)){
 set.seed(447);z<-f11_reset(B,P,E,ix,log(w),ids,correct)
 i<-z$pick
 a<-if(correct)w[i]/(length(ix)*z$q[i]) else rep(1/length(ix),length(ix))
 expected<-cbind(tailStat(w,ids,H),tailStat(a/sum(a),ids[i],H[i,,drop=FALSE]))
 resetErr<-max(resetErr,abs(c(z$l-log(sum(a)),exp(z$lw)-a/sum(a),expected-z$stat)))
}
# Replay the same reference draw and check every perturbation branch against
# the realized physical residual displacement inside two disjoint children.
keys <- list(c(1,4),numeric());labels <- 1:2;initErr<-0
for(code in c(1,-1)){
 row <- list(code=code,k=2L,h=2L,J=1)
 set.seed(4100L+code);a<-s9_start(B,256,row,keys)
 set.seed(4100L+code);b<-f11_start(B,256,row,keys,TRUE)
 K <- matrix(0,B$n,256)
 for(i in seq_along(b$branch))if(b$branch[i]>0){
   j <- which(B$obs)[ceiling(b$branch[i]/2)]
   K[j,i] <- if(b$branch[i]%%2==1L)-1.5 else 1.5
 }
 scl<-sqrt(exp(2*matrix(a$Z[3,],B$n,256,byrow=TRUE))+.35^2*a$b)
 mu <- rbind(rep(0,3),diag(3)*1.5,-diag(3)*1.5)
 U <- t(b$V$E[which(B$obs),,drop=FALSE]/scl[which(B$obs),,drop=FALSE]);p<-c(.5,rep(1/12,6))
 ratio<-apply(U,1,function(x){v<-vapply(1:7,function(t)prod(dnorm(x,mu[t,],1)),0);v[1]/sum(v*p)})
 initErr<-max(initErr,abs((b$V$E-a$E)/scl-K),abs(exp(b$logratio)-ratio),
          abs(exp(b$l+ b$lw)*256-ratio))
 stopifnot(identical(a$b,b$V$b),identical(a$Z,b$V$Z),length(unique(b$branch))==7,
  all(if(code<0)!p9_code(a$b)%in%keys[[1]] else p9_code(a$b)==code))
}
cat("NATIVE_PILOT roundtrip",delta,"cov",covErr,"smallest eigenvalue",minEig,"proxy",proxyErr,
 "reset",resetErr,"initial",initErr,"\n")
stopifnot(max(delta,covErr,proxyErr,resetErr,initErr)<1e-8,minEig>=.2-1e-10)
kn_run2_assert_guard()
