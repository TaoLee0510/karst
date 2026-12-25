source("R/kn_boot_guard.R")
source("R/tests/kn_n5_dense_init.R")
# Supplement for a 1-D outer normal integral after conditioning in T20.
# Gray-code order and a uniform digital XOR shift (30 bits).
qmc5<-function(n){
  i<-as.integer(0:(n-1L));g<-bitwXor(i,bitwShiftR(i,1L))
  d<-integer(n)
  for(b in 0:29)d<-bitwOr(d,bitwShiftL(bitwAnd(1L,bitwShiftR(g,b)),29L-b))
  s<-sample.int(2^30,1L)-1L
  u<-(bitwXor(d,s)+.5)/2^30
  stopifnot(identical(sort(as.integer(floor(n*u))),0:(n-1L)))
  u
}
cases<-subset(d5_cases(),type==20)
for(l in 1:nrow(cases)){
  a<-cases[l,];k<-d5_config(a);ref<-d5_bivar(k)
  for(i in 1:4)for(n in c(256L,1024L,4096L,16384L))for(type in c("random","sobol")){
    seed<-km_seed(paste("N5","Q3",a$id,i,n,type,sep="|"))
    set.seed(seed)
    tic<-sum(proc.time()[1:2])
    u<-if(type=="random")runif(n) else qmc5(n)
    z<-qnorm(u);g<-k$mu[2]+.15*z
    out<-t(vapply(c(k$w[2],-k$w[1]),function(f)
      d5_obs(rep(1/n,n),k$mu[1]+.15*k$rho*z,.15*sqrt(1-k$rho^2),
      f*k$co[1],-f*k$co[2]*exp(g)),numeric(5)))
    err<-abs(out-ref)
    cat("SOBOL5",a$id,i,n,type,seed,max(err[,1]),max(err[,3]),max(err[,4:5]),sum(proc.time()[1:2])-tic,"\n")
  }
}
kn_run2_assert_guard()
cat("END SOBOL\n")
