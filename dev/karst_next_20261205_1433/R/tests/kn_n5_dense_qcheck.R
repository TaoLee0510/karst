source("R/kn_boot_guard.R")
source("R/tests/kn_n5_dense_init.R")
source("R/kn_n5_dense_sampler.R")
source("R/kn_n5_dense_score.R")
for(i in c(1,5:8,12:16)) {
  a <- d5_cases()[i,]; f <- d5_fit(a); ref <- d5_ref(a)
  n <- 256
  out <- lapply(1:4,function(r)d5_run(a,f,4,n,r,"Qscreen"))
  for(j in c(0,1)) {
    obj <- d5_score(a,f,ref,j,n,out,0)
    cat("QCHECK",a$id,j,d4_diff(obj$est,ref),"\n")
  }
  if(a$type==22) {
    # Equal stratification with the proposal shift obtained from discovery.
    for(r in 1:4) {
      n2_seed("N5","strata",a$id,r)
      j <- rep(1:4,each=n/4)
      u <- d4_u[j]+runif(n)*diff(d4_u)[j]
      x <- cbind(rnorm(n)+ifelse(j==1,f$b$rare,f$b$common),rnorm(n),u)
      L <- d4_ell(x,f$old,f$b,1)-d4_switch(f$old,f$b,u=x)
      y <- d4_norm(L)
      obj <- d5_summary(a,f,list(w=y$w,anc=n,logF=y$log-log(n),
        x=d4_features(x,f$old,f$b,1)),ref,TRUE)
      cat("STRATA",a$id,r,obj$ok,obj$ce,d4_diff(obj,ref),"\n")
      stopifnot(max(d4_diff(obj,ref))<1e-7)
    }
  }
}
kn_run2_assert_guard()
