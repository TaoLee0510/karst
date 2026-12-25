source("R/tests/kn_n10_dense_init.R")
do_ref <- function(a) {
  R <- d10_refs(a)
  q <- tail(R,1)[[1]]
  C <- d9_parts(d10_kernel(a),q$obs)*q$A/.025
  cat("TAIL",a$id,c(C),"\n")
  if(a$id=="T39") {
    # Duplicate the allocation mixture at equal within-allocation weights.
    # Give one original root to every broad-first tail contribution.
    v <- rep(C[,2]/256,each=256)
    id <- seq_along(v)
    id[rep(a$bits[,1]==1,each=256)] <- 0
    m <- d10_stats(v,id)
    cat("PLANTED",a$id,d4_ess(v),m,"\n")
    stopifnot(d4_ess(v)>50,m[1]<10,m[2]>.25)
  }
  do.call(rbind,Map(function(t,r)d8_export(a,t,r),d9_times,R))
}
d8_write(do.call(rbind,lapply(d10_cases(),do_ref)),"truth.tsv")
kn_run2_assert_guard()
