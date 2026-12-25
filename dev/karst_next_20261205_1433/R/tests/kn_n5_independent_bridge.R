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
bits <- 192L
M <- function(x) Rmpfr::mpfr(x,bits)
B <- n4_make(3L,"B1")
modes <- n3_discover(B$C,B$C$a)
stopifnot(length(modes)>=2L)
banks <- lapply(modes,n3_kernel,C=B$C)
old <- banks[[1]]; new <- banks[[2]]
A <- solve(new$U,old$U)
x <- old$x + backsolve(old$U,.2*cos(seq_len(B$d)))
y <- new$x+c(A%*%(x-old$x))
back <- old$x+c(solve(A,y-new$x))
logdet <- as.numeric(determinant(A,logarithm=TRUE)$modulus)
stopifnot(max(abs(x-back))<1e-9,abs(logdet-old$ld+new$ld)<1e-9)
# Work with chart densities and exact MPFR Bernoulli probabilities; enumerate
# all labels on both sides. Use the original native tape and independent Gaussian q0.
state <- function(v,z) {
 b <- B$C$b; wx <- n4_transform(B,matrix(v),matrix(z),1)$x
 orig <- b$X; orig[b$u[-B$C$it]] <- wx; orig[b$z] <- z
 l <- b$env$report(orig)$log_intensity1; Y <- sum(B$t$y1)
 orig[b$u[B$C$it]]<-orig[b$u[B$C$it]]+log(Y)-max(l)-log(sum(exp(l-max(l))))
 F <- -as.numeric(b$env$f(orig,order=0L))-Y*log(Y)+Y+lgamma(Y)
 rho <- exp(z-B$z)
 logJ <- c(length(B$ix1),length(B$ix2),B$n)%*%log(rho)
 G <- chol2inv(B$Q$U)
 lq <- -sum((v-B$x)*solve(G,v-B$x))/2 - (B$d*log(2*pi)+as.numeric(determinant(G)$modulus))/2+
   sum(dnorm(z,log(.01),1.5,log=TRUE))-3*log(diff(pnorm(n2_box,log(.01),1.5)))
 e <- M(as.numeric(wx[B$V$g]-B$D%*%wx[B$V$coef]))
 s <- exp(M(z[3]))
 wide <- sqrt(s^2+M(".35")^2)
 a <- M(".95")*exp(-e^2/(2*s*s))/s
 c0 <- M(".05")*exp(-e^2/(2*wide^2))/wide
 p <- c0/(a+c0)
 # Log responsibility computed from each density separately, retaining tails.
 lr0 <- log(a)-log(a+c0); lr1<-log(c0)-log(a+c0)
 all <- M(1)
 for(j in seq_len(B$n))all <- c(all*exp(lr0[j]),all*exp(lr1[j]))
 stopifnot(as.numeric(abs(sum(all)-1))<1e-42)
 list(lq=M(lq),lf=M(as.numeric(F+logJ)),p=p,lr0=lr0,lr1=lr1,
      prod=n4_ratio(B,matrix(v),matrix(z),1),threshold=as.numeric(p)>.5)
}
loglab<-function(s,lab)sum(s$lr1[lab])+sum(s$lr0[!lab])
for(j in 1:2){
 z<-B$z; if(j==2)z[3]<-log(.00017)
 xx<-state(x,z); yy<-state(y,z)
 label<-seq_len(B$n)%%3L==1L
 flip<-xor(state(old$x,z)$threshold,state(new$x,z)$threshold)
 laby<-xor(label,flip)
 stopifnot(identical(xor(laby,flip),label))
 for(t in c(0,.25,.5,.75,.90,1)) {
  tM <- M(t)
  pi0 <- (1-tM)*xx$lq+tM*xx$lf+loglab(xx,label)
  pi1 <- (1-tM)*yy$lq+tM*yy$lf+loglab(yy,laby)
  direct <- pi1-pi0+M(logdet)
  incremental <- yy$lq-xx$lq+tM*(yy$prod-xx$prod)+loglab(yy,laby)-loglab(xx,label)+M(old$ld-new$ld)
  gap <- as.numeric(abs(direct-incremental))/max(1,abs(as.numeric(direct)))
  # Pair selection is uniform and symmetric; reverse transport has opposite log determinant.
  left <- pi0+min(M(0),direct)
  right <- pi1+M(logdet)+min(M(0),-direct)
  flow <- as.numeric(abs(left-right))
  cat("N5_AUGMENTED",j,t,as.numeric(direct),logdet,gap,flow,"\n")
  stopifnot(is.finite(gap),gap<1e-7,flow<1e-35)
 }
}
kn_run2_assert_guard()
