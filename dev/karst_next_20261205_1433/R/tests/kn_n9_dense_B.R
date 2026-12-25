source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_paths.R")
source("R/kn_n9_dense_cond.R")
source("R/kn_n9_dense_run.R")
B_screen <- function(a) {
  a <- d6_fit(a); q <- d8_ref(a,1); ker <- d9_kernel(a); tr <- d9_train(a)
  cat("TAILTRUTH",a$id,c(d9_parts(ker,q$obs)*q$A/.025),"\n")
  do.call(rbind,lapply(1:4,function(v) {
    t0 <- tr
    if(v%in%2:3)t0$pick[] <- FALSE
    l <- d9_layout(a,t0,256,0,TRUE)
    # Numerical support, prior and detailed balance of the targeted proposal.
    for(ids in l$group) {
      Q <- d9_target(a,t0,ids)
      target <- exp(seq_along(ids)/3)*a$prior[ids]
      flux <- Q*target
      move <- pmin(flux,t(flux))
      stopifnot(max(abs(rowSums(Q)-1))<1e-12,max(abs(move-t(move)))<1e-12)
      cat("PARTITION",a$id,v,ids-1,"prior",sum(a$prior[ids]),"Q",Q,"\n")
    }
    do.call(rbind,lapply(1:4,function(r) {
      start <- d4_clock()
      h <- d9_stream(a,t0,20+v,256,r,"B",0,TRUE,target=v%in%c(2,4))[[8]]
      y <- d9_cond(a,h,1,6,rb=v>=3)
      obs <- d9_law(ker,y$A)
      J <- d9_anchor(a,h,y,q,obs)
      K <- d9_split(a,h$g,y,q,ker,20+v,256)
      data.frame(id=a$id,v,r,logZ=h$L,err=h$L-q$L,mass=max(abs(y$A-q$A)),
        Q=max(abs(obs[,4:5]-q$obs[,4:5])),as.list(J$stats),as.list(K),cpu=d4_clock()-start,
        pilot=tr$full+tr$extra)
    }))
  }))
}
d8_write(do.call(rbind,lapply(d9_cases(),B_screen)),"B.tsv")
kn_run2_assert_guard()
