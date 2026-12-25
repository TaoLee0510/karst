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

# Pricing replay only. Keep the original N3 S3 first four frozen streams.
# Do not charge for the independent second half or tune on this run.
n3_costed<-function(C,Q,p,id,n,setup,stages=TRUE){
  if(id!="11")return(invisible(NULL))
  D<-vector("list",4L)
  time<-clock_n2();old<-0L
  for(step in c(256L,1024L,4096L)){
    for(i in 1:4){
      seed<-km_seed(n3_key(C$b,id,i,step))
      x<-n3_draw(Q,p,step-old,seed,FALSE)
      ans<-n3_target(C,x)
      if(old)ans<-list(lw=c(D[[i]]$lw,ans$lw),F=rbind(D[[i]]$F,ans$F),gap=max(ans$gap,D[[i]]$gap))
      D[[i]]<-ans
      cat("FIT3",C$b$S$n,C$b$kind,id,step,i,seed,n3_diag(ans),"\n")
    }
    pool<-function(x)lapply(D,"[[",x)
    V<-n3_diag(list(lw=unlist(pool("lw")),F=do.call(rbind,pool("F")),gap=max(unlist(pool("gap")))))
    cat("POOL3",C$b$S$n,C$b$kind,id,step,1,V,"\n")
    cat("PRICE4",C$b$S$n,C$b$kind,id,step,setup,clock_n2()-time,"\n")
    old<-step
  }
}
for(p in c(3L,8L))for(k in c("control","B1"))n3_main(n3_build(p,k),FALSE)
for(k in c("A2","C1","D2"))n3_main(n3_build(3L,k),FALSE)
kn_run2_assert_guard()
cat("END PRICE\n")
