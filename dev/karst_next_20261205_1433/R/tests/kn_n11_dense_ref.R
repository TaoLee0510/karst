source("R/tests/kn_n11_dense_init.R")
do_ref <- function(a) {
  R <- d10_refs(a)
  q <- tail(R,1)[[1]]
  C <- d9_parts(d10_kernel(a),q$obs)*q$A/.025
  cat("TAIL",a$id,c(C),"\n")
  if(a$id=="T44") {
    # A forced rare-founder resampling with measured offspring counts.
    n <- 512; set <- c(which(a$bits[,1]==1)[1],rep(1,n-1))
    w <- c(.92,rep(.08/(n-1),n-1))
    ell <- d9_parts(d10_kernel(a),q$obs)[set,2]
    seed <- n2_seed("N11",a$id,"forced")
    id <- d7_resample(w,3)
    m <- d10_stats(ell[id],id)
    cat("FORCED",a$id,seed,d4_ess(w),d4_ess(ell[id]),m,sum(id==1),"\n")
    stopifnot(d4_ess(ell[id])>50,m[1]<10,m[2]>.25)
    Q <- d11_q(rep(1/n,n),id)
    stopifnot(abs(sum(Q*(1/n)/Q)-1)<1e-10)
  }
  do.call(rbind,Map(function(t,r)d8_export(a,t,r),d9_times,R))
}
d8_write(do.call(rbind,lapply(d11_cases(),do_ref)),"truth.tsv")
kn_run2_assert_guard()
