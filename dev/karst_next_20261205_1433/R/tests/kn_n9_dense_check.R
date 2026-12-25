source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_evidence.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_paths.R")
source("R/kn_n9_dense_cond.R")
source("R/kn_n9_dense_run.R")
source("R/kn_n9_dense_power.R")
source("R/kn_n9_dense_score.R")
# Verify all arm interfaces before freezing. Disjoint from scored paths.
for(a in d9_cases()[c(2,4)]) {
  a <- d6_fit(a)
  R <- tail(d9_refs(a),8)
  tr <- d9_train(a)
  tr$C <- d9_clocks(a,tr)
  for(arm in 0:8) {
    h <- d9_scored(a,tr,R,arm,256,"engineering")
    stopifnot(length(h$err)==9,length(h$spread)==9,all(is.finite(h$est$L)),
              h$metrics["integration"]<.001,h$cpu>=0)
    cat("CHECK",a$id,arm,h$eligible,h$cpu,"inputs",h$metrics,"\n")
  }
}
kn_run2_assert_guard()
