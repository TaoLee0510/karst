d10_screen <- function(stage) {
  test <- switch(stage,A=data.frame(A=c(0:3,3),B=0,C=FALSE,m=c(2,2,2,2,4)),
     B=data.frame(A=3,B=0:6,C=FALSE,m=2),
     C=data.frame(A=3,B=4,C=c(FALSE,TRUE),m=2))
  cases <- lapply(d10_cases(),function(a) {
    begin <- d4_clock(); a <- d10_fit(a)
    tr <- d10_train(a); setup <- d4_clock()-begin
    R <- tail(d10_refs(a),1)[[1]]
    ker <- d10_kernel(a)
    do.call(rbind,lapply(seq_len(nrow(test)),function(i) {
      v <- test[i,]; variant <- i-1
      do.call(rbind,lapply(1:4,function(r) {
        start <- d4_clock()
        h <- d10_stream(a,tr,paste0("screen",stage),variant,512,r,v$A,v$B,v$C,v$m)[[8]]
        y <- d10_cond(a,h); obs <- d9_law(ker,y$A)
        J <- d10_tail(a,h,y,obs,ker)
        ee <- apply(y$W,2,d4_ess)
        cat("SCREEN",a$id,stage,variant,r,"tails",c(t(J$tail)),"regional",c(t(J$byRegion)),
             "A",y$A,"ce",ee,"\n")
        data.frame(id=a$id,variant,r,logZ=h$L,err=h$L-R$L,mass=max(abs(y$A-R$A)),
          Q=max(abs(obs[,4:5]-R$obs[,4:5])),ess=d4_ess(h$W),ce=min(ee[R$A>=.01|y$A>=.01]),
          as.list(J$stats),cpu=d4_clock()-start,pilot=setup)
      }))
    }))
  })
  d8_write(do.call(rbind,cases),paste0(stage,".tsv"))
  kn_run2_assert_guard()
}
