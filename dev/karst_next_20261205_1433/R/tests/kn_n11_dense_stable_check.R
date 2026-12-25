source("R/tests/kn_n11_dense_init.R")
source("R/kn_n11_dense_stable.R")
source("R/kn_n11_dense_pilot.R")
source("R/kn_n11_dense_moves.R")
source("R/kn_n11_dense_screen.R")
source("R/kn_n11_dense_score.R")
for(a in d11_cases()[c(1,4)]) {
  a <- d10_fit(a)
  R <- tail(d10_refs(a),8); tr <- d11_train(a)
  choice <- list(A=3,B="B4",C=3)
  current <- vector("list",9)
  for(arm in c(0,7,8)) {
    h <- d11_score(a,tr,R,arm,256,"engineering",choice)
    stopifnot(all(is.finite(c(h$shape,h$fixed,h$pooled,h$est$L))),
              h$metrics["integration"]<1e-7)
    current[[arm+1]] <- h
    cat("CHECK",a$id,arm,h$eligible,h$fixed,h$pooled,h$metrics,"\n")
  }
  union <- d11_union(a,tr,R,current[1:8])
  stopifnot(all(union[tr$pick]),all(union[R[[8]]$A>=.01]))
  d11_loss(current[[8]],current[[1]],union,a$id,7,256)
  # Verify whole mass and support in every combination including large budgets.
  for(n in c(256,1024,4096,16384))for(B in c("B0","B31","B4"))for(C in 0:4) {
    tab <- d11_layout(a,tr,n,B,C)
    stopifnot(abs(sum(vapply(tab,function(o)o$lambda*sum(a$prior[o$ids]),0))-1)<1e-10)
  }
}
kn_run2_assert_guard()
