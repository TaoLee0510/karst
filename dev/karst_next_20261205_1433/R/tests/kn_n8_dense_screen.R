source("R/tests/kn_n8_dense_init.R")
source("R/kn_n8_evidence.R")
source("R/kn_n8_dense_paths.R")
source("R/kn_n8_dense_tail.R")
source("R/kn_n8_dense_score.R")
boundary <- function() {
  a <- d8_cases()[[4]]
  g <- list(z=rbind(c(0,0),c(0,1),c(0,0)),x=log(c(.0001,.0001,.5)),
            e=rbind(c(.0025,0),c(.0025,-.0025),c(.001,-.002)))
  old <- d7_law(a,g,1,0)$block*outer(rowSums(g$z),a$K,"==")
  h <- d8_cond(a,list(g=g,W=rep(1/3,3),L=0),1,3)
  cat("BOUNDARY prior method row sums",rowSums(old),"bands",findInterval(g$x,d4_breaks),
     "new bands",h$b,"restricted probabilities",3*h$W,"\n")
  stopifnot(all(h$b==c(1,1,4)),max(abs(3*h$W-rbind(c(1,0,0,0),c(0,.5,.5,0),c(1,0,0,0))))<1e-12)
}
boundary()
source("R/tests/kn_n8_dense_calibration.R")
d8_write(do.call(rbind,lapply(d8_cases(),function(a) d8_calibrate(a,d8_refs(a)[-1]))),"ti.tsv")
screen <- function(a) {
  a <- d6_fit(a)
  R <- d8_refs(a)[-1]
  tr <- d8_train(a)
  do.call(rbind,lapply(c(0:8),function(arm) {
    h <- d8_run(a,R,tr,arm,256,"screen",2)
    cat("PREVIEW",a$id,arm,h$eligible,h$err,h$metrics,h$cpu,"\n")
    data.frame(id=a$id,arm,as.list(h$err),as.list(h$metrics),cpu=h$cpu,train=tr$full)
  }))
}
d8_write(do.call(rbind,lapply(d8_cases(),screen)),"screen.tsv")
kn_run2_assert_guard()
