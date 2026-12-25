source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
source("R/kn_n9_evidence.R")
options(digits=16,width=220)
stopifnot(nzchar(Sys.getenv("KN9_DIR")),!length(commandArgs(TRUE)))
failure <- function(expr) inherits(try(force(expr),silent=TRUE),"try-error")
L <- log(4)
tt <- c(0,.5,1)
m <- log(.07)
# Finite two-point law with exact frequencies. A and B represent the law
# independently of the number of replications. Variance tests below use IID.
law <- function(j,copies) {
  u <- rep(c(0,rep(L,j)),copies)
  matrix(u,ncol=2)
}
A <- lapply(c(1,2,4),law,10)
B <- lapply(c(1,2,4),law,16)
v <- z9_est(tt,A,B,m,TRUE)
ref <- m+log((1+4^tt)/2)
absdev <- max(abs(c(v$nodes$logZ-ref,v$nodes$bridge-ref,v$nodes$reverse-ref)))
cat("FINITE",absdev,"summary",v$logZ,v$bridge,v$reverse,v$TI,v$gap,"\n")
print(v$nodes)
print(v$edges)
stopifnot(absdev<1e-11,v$valid,all(v$edges$overlap<=1+1e-12),
          abs(sum(v$edges$TI)+m-v$TI)<1e-13,abs(v$TI-v$TI_coarse-v$gap)<1e-13)
se <- function(x) stats::sd(as.numeric(x))/sqrt(length(x))
tise <- sqrt(sum((c(.25,.5,.25)*vapply(A,se,0))^2))
gapse <- sqrt(sum((c(-.25,.5,-.25)*vapply(A,se,0))^2))
stopifnot(abs(v$TI_mcse-tise)<1e-13,abs(v$gap_mcse-gapse)<1e-13)
for(j in 1:2) {
  x <- exp(.5*A[[j]])
  y <- exp(-.5*B[[j+1L]])
  r <- exp(ref[j+1L]-ref[j])
  h <- x/(r+x)
  k <- r*y/(1+r*y)
  o <- mean(h)+mean(k)
  d1 <- mean(h*(1-h))
  d2 <- mean(k*(1-k))
  den <- d1+d2
  bs <- sqrt(se(h)^2+se(k)^2)/den
  os <- 2*sqrt((se(h)*d2)^2+(se(k)*d1)^2)/den
  stopifnot(abs(v$edges$overlap[j]-o)<1e-11,abs(v$edges$mcse[j]-se(x)/mean(x))<1e-12,
            abs(v$edges$reverse_mcse[j]-se(y)/mean(y))<1e-12,
            abs(v$edges$bridge_mcse[j]-bs)<1e-11,abs(v$edges$overlap_mcse[j]-os)<1e-11)
}
for (d in c(1234,-1500)) {
  a <- lapply(A,function(x)x+d)
  b <- lapply(B,function(x)x+d)
  u <- z9_est(tt,a,b,m,TRUE)
  stopifnot(max(abs(c(u$nodes$logZ-ref,u$nodes$bridge-ref,u$nodes$reverse-ref)-tt*d))<1e-10,
            abs(v$TI+d-u$TI)<1e-11,abs(u$gap-v$gap)<1e-11,
            abs(u$mcse-v$mcse)<1e-12,abs(u$bridge_mcse-v$bridge_mcse)<1e-12)
}
stopifnot(failure(z9_est(tt,A,B,.1)),failure(z9_est(c(0,0,1),A,B,m)),
          failure(z9_est(tt,A[1:2],B,m)),failure(z9_est(tt,list(1,A[[2]],A[[3]]),B,m)),
          failure(z9_est(tt,A,list(matrix(Inf),B[[2]],B[[3]]),m)),
          failure(z9_refine(tt,c(0,1,-1),2)))
f <- function(x) matrix(x,16L,3L)
u <- z9_est(tt,lapply(tt,function(t)f(-4000)),lapply(tt,function(t)f(4000)),m)
cat("SEPARATED",u$valid,u$edges$log_overlap,"\n")
stopifnot(!u$valid,all(u$edges$log_overlap < -1900))
u <- z9_est(c(0,1),list(f(3),f(3)),list(f(3),f(3)),m)
stopifnot(u$valid,!u$mixed,is.na(u$gap),abs(u$logZ-m-3)<1e-12)
a <- replicate(3L,cbind(rep(0,64),rep(1,64)),simplify=FALSE)
u <- z9_est(tt,a,a,m)
cat("STUCK",u$valid,u$mixed,u$min_ess,u$max_rhat,u$mcse,"\n")
stopifnot(!u$mixed,is.infinite(u$max_rhat),u$min_ess<3,u$mcse>0)
# Same empirical marginal, differently ordered records. Adjacent dependence
# must change the estimated precision without changing a ratio.
iid <- matrix(rep(c(-1,1),128),64,4)
slow <- matrix(rep(rep(c(-1,1),each=32),4),64,4)
fast <- rep(list(iid),3)
slower <- rep(list(slow),3)
x <- z9_est(tt,fast,fast,m)
y <- z9_est(tt,slower,slower,m)
cat("ORDER",x$mcse,y$mcse,x$min_ess,y$min_ess,x$max_rhat,y$max_rhat,"\n")
stopifnot(abs(x$logZ-y$logZ)<1e-13,x$mcse<y$mcse,x$min_ess>y$min_ess,!y$mixed)
# Exact normal expectations supplied as deterministic matrices for testing
# quadrature only. No claim of an exact ratio from substituting the mean.
base <- c(0,.1,.25,.5,.75,.90,.95,.99,1)
u <- z9_refine(base,rep(0,length(base)),23L)
stopifnot(all(base%in%u),length(u)==length(base)+23,diff(u)>0)
for (k in c(1e3,1e6)) {
  ref <- m+1-log1p(k)/2
  grid <- base
  for (it in 0:6) {
    if(it>0L) grid <- z9_refine(grid,.5*(k/(1+k*grid))^2,length(grid)-1L)
    mu <- 1-k/(2*(1+k*grid))
    a <- lapply(mu,f)
    w <- z9_est(grid,a,a,m)
    cat("NORMAL_TI",k,it,length(grid),grid[2],w$TI-ref,w$gap,"\n")
    stopifnot(all(base%in%grid),all(diff(grid)>0),abs(w$gap-w$TI+w$TI_coarse)<1e-9)
  }
}
# Distributional check on direct independent draws and known normal tilt.
set.seed(307122101)
k <- 4
target <- m+1-log1p(k)/2
a <- sort(unique(c(base,(0:32/32)^4)))
draw <- function(t) matrix(1-k*rnorm(2000)^2/(2*(1+k*t)),500L,4L)
z <- replicate(64L,{
  u <- z9_est(a,lapply(a,draw),lapply(a,draw),m,TRUE)
  c(u$logZ,u$bridge,u$reverse,u$TI,u$mcse,u$bridge_mcse,u$reverse_mcse,u$TI_mcse)
})
truth <- rep(target,4L)
mu <- 1-k/(2*(1+k*a))
truth[4] <- m+sum((mu[-1]+mu[-length(mu)])*diff(a))/2
sd <- apply(z[1:4,],1L,stats::sd)
se <- sqrt(rowMeans(z[5:8,]^2))
cat("NORMAL_REPEAT",rowMeans(z[1:4,])-truth,"empirical",sd,"predicted",se,"ratio",sd/se,"\n")
stopifnot(max(abs(rowMeans(z[1:4,])-truth))<.005,min(sd/se)>.5,max(sd/se)<1.6)
kn_run2_assert_guard()
cat("END N9 known-model tests\n")
