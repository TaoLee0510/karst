source("R/tests/kn_n9_dense_init.R")
source("R/kn_n9_evidence.R")
source("R/kn_n9_dense_pilot.R")
source("R/kn_n9_dense_paths.R")
source("R/kn_n9_dense_cond.R")
source("R/kn_n9_dense_run.R")
source("R/kn_n9_dense_power.R")
# Scoring-only expected log likelihood and regional integrals.
point <- function(a,ids,t) {
  h <- d9_kernel(a,t)
  y <- sweep(h$M,2,a$y)
  ll <- log(2.7)-a$d/2*(log(2*pi*.05^2)+.5*log1p(-a$rho^2))
  sq <- rowSums(y*y+h$S*h$S)
  for(i in seq(1,a$d,2))sq <- sq-2*a$rho*(y[,i]*y[,i+1]+h$S[,i]*h$B[[(i+1)/2]])
  ell <- ll-.5*sq/(.05^2*(1-a$rho^2))
  w <- d4_norm(h$L[ids])
  c(mean=sum(w$w*ell[ids]),L=w$log+t*log(2.7))
}
C_screen <- function(a) {
  do.call(rbind,lapply(seq_len(a$H),function(k) {
    ids <- which(a$K==k-1)
    pilot <- d4_clock()
    grids <- list(z8_grid(d6_schedule,0),sort(unique(c(d6_times,(0:16/16)^4))),
                  d9_ladder(a,ids))
    setup <- d4_clock()-pilot
    do.call(rbind,lapply(1:3,function(v) {
      t <- grids[[v]]
      y <- t(vapply(t,function(u)point(a,ids,u),numeric(2)))
      exact <- tail(y[,2],1)
      bias <- y[1,2]+sum(diff(t)*(y[-1,1]+y[-length(t),1])/2)-exact
      near <- which(t<=.01)
      do.call(rbind,lapply(1:4,function(r) {
        start <- d4_clock()
        z <- d9_power(a,paste0("Cscreen",v),ids,32,r,4,t,detail=TRUE)
        cpu <- d4_clock()-start
        h <- z$stat
        cat("DIAG",a$id,k,v,r,"rho",h$nodes$rho1,"between",h$nodes$between,
            "truth",c(y),"MCSE",h$mcse,h$bridge_mcse,h$TI_mcse,"\n")
        stopifnot(h$valid,h$min_ess==64,abs(y[1,2]-log(sum(a$prior[ids])))<1e-10)
        data.frame(id=a$id,k,v,r,steps=length(t)-1,L=exact,product=z$estimate-exact,
          pooled=h$logZ-exact,bridge=h$bridge-exact,reverse=h$reverse-exact,
          TI=h$TI-exact,grid=bias,noise=h$TI-exact-bias,gap=h$gap,
          early=max(abs(h$nodes$logZ[near]-y[near,2])),overlap=h$overlap,
          mcse=z$se,bridgeSE=h$bridge_mcse,rhat=h$max_rhat,cpu,pilot=if(v==3)setup else 0)
      }))
    }))
  }))
}
d8_write(do.call(rbind,lapply(d9_cases(),C_screen)),"C.tsv")
kn_run2_assert_guard()
