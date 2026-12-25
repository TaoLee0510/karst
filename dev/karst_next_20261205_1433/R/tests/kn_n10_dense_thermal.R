source("R/tests/kn_n10_dense_init.R")
source("R/kn_n10_dense_pilot.R")
source("R/kn_n10_dense_paths.R")
source("R/kn_n10_thermal.R")
source("R/kn_n10_dense_thermal.R")
go <- function(a) {
  a <- d10_fit(a)
  ref <- tail(d10_refs(a),1)[[1]]
  do.call(rbind,lapply(seq_len(a$H),function(k) {
    t <- z8_grid(d6_schedule,0)
    seed <- n2_seed("N10",a$id,k,"heat")
    ids <- which(a$K==k-1)
    V <- vapply(t,function(u)var(d7_ell(a,d10_draw(a,d10_kernel(a,u),ids,96))),0)
    fine <- z9_refine(t,V,12L)
    cat("GRID",a$id,k,seed,V,fine,"\n")
    do.call(rbind,lapply(0:2,function(v) {
      start <- d4_clock()
      j <- d10_thermal(a,k,v,if(v==2)fine else t,ref$obs)
      j$cpu <- d4_clock()-start
      j$truth <- ref$L+log(ref$P[k])
      j$mass <- ref$P[k]
      j
    }))
  }))
}
d8_write(do.call(rbind,lapply(d10_cases(),go)),"thermal.tsv")
kn_run2_assert_guard()
