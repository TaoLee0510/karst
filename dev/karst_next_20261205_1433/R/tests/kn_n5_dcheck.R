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

for(p in 3L)for(k in "D2"){
  B<-n4_make(p,k)
  r_T10_check(B$C$b)
  n4_seed(B,"N5","qcheck");n<-64
  Z<-n4_z(n);Z[3,1:2]<-n2_box
  X<-n4_transform(B,B$x+.6*backsolve(B$Q$U,matrix(rnorm(B$d*n),B$d)),Z,1)$x
  w<-rep(1/n,n)
  for(j in which(B$obs)){
    t<-clock_n2()
    A<-n5_curve(B,X,Z,j,w,1)
    cpu<-clock_n2()-t
    H<-n5_curve(B,X,Z,j,w,2)
    U<-if(k=="B1")n5_curve(B,X,Z,j,w,-2) else H
    q<-max(abs(A[[1]][1:7]-H[[1]][1:7]))
    gap<-max(abs(H[[1]][1:6]-U[[1]][1:6]))
    g2<-max(abs(A[[2]][1:4,]-H[[2]][1:4,]))
    g3<-max(abs(A[[2]][5,]-H[[2]][5,]))
    cat("QCHECK",B$key,j,cpu,A[[1]][8],q,gap,g2,g3,A[[1]][1:7],"\n")
    stopifnot(max(q,gap,g2,g3)<1e-7)
  }
}
kn_run2_assert_guard()
cat("END QCHECK\n")
