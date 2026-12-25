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
M <- function(x) Rmpfr::mpfr(x,192L)
B <- n4_make(3L,"B1"); b <- B$C$b; data <- B$t
joint_tape <- function(v,z) {
 f <- b$X; f[b$u[-B$C$it]]<-v; f[b$z]<-z
 report <- b$env$report(f)
 Y <- sum(data$y1); eta <- report$log_intensity1
 shift <- log(Y)-max(eta)-log(sum(exp(eta-max(eta))))
 f[b$u[B$C$it]]<-f[b$u[B$C$it]]+shift
 -as.numeric(b$env$f(f,order=0L))-Y*log(Y)+Y+lgamma(Y)
}
ids <- 0:(2^B$n-1)
Zbits <- sapply(seq_len(B$n),function(j)bitwAnd(ids,bitwShiftL(1L,j-1L))>0)
Kbin <- pmin(rowSums(Zbits),3L)
pk <- c(dbinom(0:2,B$n,.05),pbinom(2,B$n,.05,lower.tail=FALSE))
logstd <- function(x)-log(2*Rmpfr::Const("pi",192L))/2-x^2/2
for(i in 1:4) {
 v <- B$x+.01*sin(seq_along(B$x)*.7)
 z <- B$z; z[3] <- c(B$z[3],log(.0001),log(.00017),log(.5))[i]
 mu <- c(B$D%*%v[B$V$coef])
 # Use varied standardized residuals and several physical broad outliers.
 e <- exp(z[3])*sin(seq_len(B$n)*.4)
 e[c(2,5)] <- c(.17,-.26)
 v[B$V$g] <- mu+e
 s <- exp(M(z[3])); w <- sqrt(s^2+M(".35")^2)
 nw <- M(".95")*exp(logstd(M(e)/s))/s
 bw <- M(".05")*exp(logstd(M(e)/w))/w
 mix <- sum(log(nw+bw))
 native <- joint_tape(v,z)
 physical <- n4_level(B,matrix(v),matrix(z))
 H <- M(native)-mix
 error <- abs(as.numeric(H)-(physical-as.numeric(mix)))/max(1,abs(as.numeric(H)))
 # Use a different proper reference to test the chart on its own.
 lq <- M(sum(dnorm(v[-B$V$g],0,2,log=TRUE))+sum(dnorm(z,log(.01),1.5,log=TRUE))-
          3*log(diff(pnorm(n2_box,log(.01),1.5))))
 # Build normalized latent-label contributions by changing back to physical e.
 allocation <- M(1)
 for(j in seq_len(B$n)){
   u0 <- M(e[j])/s; u1<-M(e[j])/w
   a0 <- M(".95")*exp(logstd(u0))/s/(nw[j]+bw[j])
   a1 <- M(".05")*exp(logstd(u1))/w/(nw[j]+bw[j])
   allocation <- c(allocation*a0,allocation*a1)
 }
 groups <- do.call(c,lapply(0:3,function(k)sum(allocation[Kbin==k])))
 stopifnot(as.numeric(abs(sum(groups)-1))<1e-40,error<1e-7)
 for(t in c(0,.1,.25,.5,.75,.9,.95,.99,1)){
   truth <- (1-M(t))*lq+M(t)*H+mix
   # Each conditional stratum divides by its exact prior mass. Restore that
   # factor once when recombining. The denominator is known at t=0.
   recombined <- sum(exp(log(groups)-log(M(pk)))*M(pk))
   gap <- as.numeric(abs(log(recombined)))
   stopifnot(gap<1e-40)
   cat("N6_R1_DECOMPOSITION",i,t,"H",as.numeric(H),"physicalBridge",as.numeric(truth),
       "scaledTape",error,"K_mass",as.numeric(groups),"sumGap",gap,"\n")
 }
}
kn_run2_assert_guard()
