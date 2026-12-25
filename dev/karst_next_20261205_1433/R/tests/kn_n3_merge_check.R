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
# Audit only. Replay sparse union decisions without changing any labels or estimates.
original_join<-n3_join
n3_join<-function(modes){
  out<-original_join(modes)
  for(v in modes){
    for(h in out){
      if(identical(v$u,h$u))next
      d<-n3_equal(v,h)
      if(d["inf"]<.001||d["D2"]<=16){
        stopifnot(max(abs(v$z-h$z))<1e-9)
        line<-function(r){
          x<-C$b$X;x[C$b$z]<-h$z;x[C$b$u]<-r*v$u+(1-r)*h$u
          as.numeric(C$b$env$f(x,order=0L))
        }
        barrier<-max(vapply(c(.25,.5,.75),line,0))-max(v$J,h$J)
        mid<-n3_fit(C,h$z,(v$u+h$u)/2,TRUE)
        match<-!is.null(mid)&&n3_equal(mid,h)[1]==1
        cat("CROSS3",C$b$key,d,barrier,match,"\n")
        if(d[1])stopifnot(match,barrier<=.001)
      }
    }
  }
  out
}
for(p in c(3L,8L))for(k in c("control","B1",if(p==3L)c("A2","D2","C1"))){
  C<-n3_context(r_sparse_fit(p,k))
  C$a<-n3_qual(C,n3_fit(C,C$z,C$b$S$u0))
  Z<-n3_scales(C,list(C$a))$B[1:7,]
  many<-list(n3_discover(C,C$a))
  for(i in 2:7){
    s<-n3_track(C,list(C$a),Z[i,],paste0("single",i))
    u<-n3_track(C,many[[i-1L]],Z[i,],paste0("multi",i))
    many[[i]]<-n3_join(c(u,n3_discover(C,s[[1]])))
    for(v in many[[i]]){
      ret<-n3_track(C,list(v),Z[i-1L,],paste0("reverse",i))
      invisible(n3_join(c(many[[i-1L]],ret)))
    }
  }
  for(i in 1:7)n3_audit(C,many[[i]])
  cat("RECHECK",p,k,lengths(many),"\n")
}
kn_run2_assert_guard()
cat("MERGE CHECK DONE\n")
