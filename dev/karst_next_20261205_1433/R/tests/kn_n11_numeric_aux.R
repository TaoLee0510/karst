source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
source("R/kn_n7_path.R")
source("R/kn_n11_dense_model.R")
source("R/kn_n11_founder.R")
kn_run2_assert_guard()
options(digits=16)
M <- function(x)mpfr(x,160L)
w <- c(.72,.23,.045,.005);id <- c(301L,301L,13L,705L)
H <- matrix(c(.002,.004,.90,.57,.991,.08,.02,.002,.018,.86,.245,.004),nrow=4)
# Enumerate every ordered iid offspring array, using the exact probability
# of each array. The unnormalized event expectation includes the realized
# normalizer and makes no assumption that it equals one for each draw.
exact <- function(q,func){
  n <- length(q);g <- expand.grid(rep(list(seq_len(n)),n));rows <- t(as.matrix(g))
  unit <- val <- 0;span <- c(Inf,-Inf);fdiff <- 0
  for(j in seq_len(ncol(rows))){
    ix <- rows[,j];prob <- prod(q[ix]);s <- func(ix)
    atom <- w[ix]/q[ix]/n
    fdiff <- max(fdiff,abs(s$W*exp(s$l)-atom))
    unit <- unit+prob*exp(s$l);val <- val+prob*exp(s$l)*sum(s$W*H[ix,1])
    span <- range(c(span[is.finite(span)],exp(s$l)))
  }
  c(error=max(fdiff,abs(unit-1),abs(val-sum(w*H[,1]))),span)
}
h <- sweep(H,1,w,"*")
fq <- rowMeans(sapply(1:ncol(h),function(j){
 f <- tapply(h[,j],id,sum)
 z <- vapply(1:length(id),function(i)h[i,j]/sqrt(f[as.character(id[i])]),0)
 z/sum(z)
}))
sparse <- f11_q(w,id,H)
dense <- d11_q(w,id)
denseQ <- vapply(seq_along(id),function(i).5*w[i]+.5*w[i]/sum(w[id==id[i]])/length(unique(id)),0)
qerr <- max(abs(sparse-(.5*w+.05/4+.45*fq)),abs(dense-denseQ))
rs <- exact(sparse,function(i){s<-f11_corr(log(w),sparse,i);list(W=exp(s$lw),l=s$l)})
rd <- exact(dense,function(i){s<-d11_weights(w,dense,i);list(W=s$W,l=s$dL)})
# Tiny positive weights can underflow in the proposal computation but the
# returned sparse offspring log correction remains finite on such ancestors.
lw <- c(-1200,-700,-10,log1p(-exp(-10)-exp(-700)));q <- f11_q(exp(lw),id,H)
v <- f11_corr(lw,q,c(1L,1L,1L,1L))
stopifnot(min(q)>=.05/length(lw)-1e-14,is.finite(v$l),max(abs(exp(v$lw)-.25))<1e-12)
# Evaluate all seven proposal densities directly at each innovation. Includes
# extreme log densities several hundred thousand units below their modes.
X <- rbind(c(0,0,0),c(-1.5,1.5,0),c(2.7,-9,.03),c(750,-690,200),c(-12,-3,13))
means <- rbind(rep(0,3),1.5*diag(3),-1.5*diag(3));p <- M(c(.5,rep(1/12,6)))
lr <- apply(X,1,function(x){
 l <- do.call(c,lapply(1:7,function(i)-sum((M(x)-M(means[i,]))^2)/2))
 un <- max(l);as.numeric(l[1]-un-log(sum(p*exp(l-un))))
})
rerr <- max(abs(lr-f11_ratio(X))/pmax(1,abs(lr)))
# For the standard-normal reference tilted only in coordinate one, the
# corrected branch expectation is the standard-normal MGF. Integrate all
# three coordinates using standard-normal quadrature in their generating
# branch. Node refinement separates quadrature error from the density test.
quad <- function(n){
 m <- matrix(0,n,n);m[cbind(1:(n-1),2:n)] <- sqrt(1:(n-1))
 e <- eigen(m+t(m),symmetric=TRUE);ix <- as.matrix(expand.grid(rep(list(1:n),3)))
 u <- matrix(e$values[ix],ncol=3);wq <- apply(matrix(e$vectors[1,ix]^2,ncol=3),1,prod)
 val <- numeric(2)
 for(j in 1:7){xx <- sweep(u,2,means[j,],"+");rat <- exp(f11_ratio(xx))
   val <- val+as.numeric(p[j])*c(sum(wq*rat),sum(wq*rat*exp(.73*xx[,1])))
 }
 val
}
v1 <- quad(21);v2 <- quad(33)
qint <- max(abs(v2-c(1,exp(.73^2/2))))
a <- list(prior=c(.21,.014,.036,.74));priorErr <- 0
for(ids in list(1:4,c(1,3,4),c(2,4),2L))for(priority in list(c(0,3,.02,.007),rep(0,4))){
 s <- d11_law(a,ids,priority);ne <- a$prior[ids]/sum(a$prior[ids])
 priorErr <- max(priorErr,abs(s$q*s$ratio-ne),abs(s$mass-sum(a$prior[ids])))
}
cat("AUX qerror",qerr,"sparse",rs,"dense",rd,"density",rerr,"quadrature",qint,
    "refinement",max(abs(v1-v2)),"dense prior",priorErr,"\n")
stopifnot(max(qerr,rs[1],rd[1],rerr,priorErr)<1e-10,qint<1e-8)
kn_run2_assert_guard()
