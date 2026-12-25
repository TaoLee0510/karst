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
source("R/kn_n10_mix.R")
kn_run2_assert_guard()
options(digits=16)
B <- e8_case(3L,2L);n <- 64L;stopifnot(length(B$A)>1)
set.seed(44061L);V <- s6_start(B,n)
k <- s6_k(V$b);h <- rep(0L,n)
keys <- lapply(1:4,function(i){a <- unique(p9_code(V$b[,k==i,drop=FALSE]));if(length(a)>1L)a[1] else numeric()})
info <- list(restricted=TRUE,j=k,keys=keys,idx=p9_child(p9_code(V$b),k,keys))
env <- new.env(parent=.GlobalEnv)
env$n5_bank <- function(...){env$bank <- n5_bank(...);env$bank}
env$runif <- function(...){env$last <- runif(...);env$last}
upd <- s6_update; environment(upd) <- env
outerenv <- new.env(parent=.GlobalEnv);outerenv$s6_update <- upd
run <- t10_mix;environment(run) <- outerenv
state <- function(V,t){
 x <- V$X;s <- exp(V$Z[3,]);sd <- matrix(s,B$n,n,byrow=TRUE)
 l <- dnorm(V$E,0,sd,log=TRUE)+log(.95)
 r <- dnorm(V$E,0,sqrt(sd^2+.35^2),log=TRUE)+log(.05)
 z <- pmax(l,r)
 mix <- colSums(z+log(exp(l-z)+exp(r-z)))
 prior <- colSums(ifelse(V$b,r,l))
 original <- .Call("n4_level",x,V$Z,B$cfg)
 # The shared fixed-scale reference is a single multivariate Gaussian.
 f <- s6_scale(B,V$Z);base <- B$base[[1]]
 u <- base$U%*%(x[B$ix,,drop=FALSE]/f-base$m)
 q <- colSums(dnorm(u,log=TRUE)-log(f))+sum(log(diag(base$U)))
 prior+q+t*(original-mix-q)
}
for(t in c(0,.25,.75,1)){
 W <- run(B,V,t,k,h,info,"BTEST",rep(1/n,n),2L)
 bank <- env$bank
 Y <- n4_transform(B,bank$y,V$Z,1)$x
 Y <- s6_eval(B,Y[B$ix,,drop=FALSE],V$Z,n5_e(B,Y),bank$newbits)
 dets <- vapply(1:n,function(j){
   p <- bank$ij[j,]
   as.numeric(determinant(solve(B$A[[p[2]]]$U,B$A[[p[1]]]$U),logarithm=TRUE)$modulus)
 },0)
 R <- state(Y,t)-state(V,t)+dets
 safe <- !bank$blocked
 mask <- s6_k(Y$b)==k & p9_child(p9_code(Y$b),k,keys)==info$idx
 ok <- safe&mask&log(env$last)<pmin(0,R)
 expected <- s6_merge(V,Y,ok)
 reverse <- n5_bank(B,bank$y,V$Z,t,bank$L,ij=bank$ij[,2:1,drop=FALSE],bits=bank$newbits)
 x <- n4_transform(B,V$X,V$Z,1,TRUE)$x
 err <- max(abs(dets-bank$D),abs(x[,safe,drop=FALSE]-reverse$y[,safe,drop=FALSE]))
 stopifnot(identical(W,expected),err<1e-7,all(reverse$newbits[,safe]==V$b[,safe]))
 cat("BANK",t,"accepted",sum(ok),"changed",sum(colSums(W$X!=V$X)>0),"veto",sum(!safe),"outsideChildOrK",sum(!mask),"determinant/inverse",err,"\n")
}
kn_run2_assert_guard()
