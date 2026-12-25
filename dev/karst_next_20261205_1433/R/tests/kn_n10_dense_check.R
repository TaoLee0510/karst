source("R/tests/kn_n10_dense_init.R")
source("R/kn_n10_dense_pilot.R")
source("R/kn_n10_dense_paths.R")
source("R/kn_n10_dense_score.R")
for(a in d10_cases()[c(1,4)]) {
  a <- d10_fit(a); R <- tail(d10_refs(a),8)
  tr <- d10_train(a)
  for(arm in 0:8) {
    h <- d10_scored(a,tr,R,arm,256,"engineering")
    if(arm==0)base <- h
    stopifnot(length(h$err)==9,length(h$spread)==9,all(is.finite(h$est$L)),
          h$metrics["integration"]<1e-7)
    cat("CHECK",a$id,arm,h$eligible,d10_loss(h,base,R[[8]],a$id,arm,256),h$metrics,"\n")
  }
}
kn_run2_assert_guard()
