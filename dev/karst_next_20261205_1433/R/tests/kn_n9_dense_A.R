source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_paths.R")
source("R/kn_n9_dense_cond.R")
source("R/kn_n9_dense_run.R")
A_screen <- function(a) {
  a <- d6_fit(a); q <- d8_ref(a,1); ker <- d9_kernel(a); tr <- d9_train(a)
  do.call(rbind,lapply(0:3,function(v) {
    do.call(rbind,lapply(1:4,function(r) {
      start <- d4_clock()
      h <- d9_stream(a,tr,10+v,256,r,"A",v,FALSE)[[8]]
      y <- d9_cond(a,h,1,6)
      obs <- d9_law(ker,y$A)
      J <- d9_anchor(a,h,y,q,obs)
      data.frame(id=a$id,v,r,logZ=h$L,err=h$L-q$L,mass=max(abs(y$A-q$A)),
        Q=max(abs(obs[,4:5]-q$obs[,4:5])),as.list(J$stats),cpu=d4_clock()-start,
        pilot=tr$full+if(v==3)tr$extra else 0)
    }))
  }))
}
d8_write(do.call(rbind,lapply(d9_cases(),A_screen)),"A.tsv")
kn_run2_assert_guard()
