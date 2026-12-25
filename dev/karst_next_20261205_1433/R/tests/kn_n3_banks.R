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
for(p in c(3L,8L))for(k in c("control","B1")){
  b<-r_sparse_fit(p,k);C<-n3_context(b)
  a<-n3_qual(C,n3_fit(C,C$z,b$S$u0))
  stopifnot(!is.null(a),abs(a$L-b$S$posterior_objective)<.001)
  modes<-list(a)
  for(method in c("0","A","B","C","D")){
    for(bank in c("A","B")){
      o<-n3_search(C,a,method,bank)
      modes<-n3_join(c(modes,o$modes))
    }
    cat("FREEZE3",b$key,method,n1_hash(lapply(modes,function(v)v$u)),"\n")
    c3<-n3_search(C,a,method,"C")
    cat("C3",b$key,method,length(modes),length(n3_join(c(modes,c3$modes))),"\n")
  }
  Z<-n3_scales(C,modes)
  for(m in names(Z))cat("Z3",b$key,m,nrow(Z[[m]]),as.numeric(t(Z[[m]])),"\n")
}
kn_run2_assert_guard()
cat("End banks\n")
