# Author investigation of the retained C2 singleton/B7b warning in test_ol1d_model.R.
source("R/kn_boot_guard.R")
library(karst,lib.loc="build/d2d/lib_d2d_l1")
library(TMB)
library(digest)
source("R/kn_d2_lib.R")
source("R/kn_d2_oracle.R")
source("R/kn_split_guard.R")
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))
ns <- asNamespace("karst")
toy <- cbind(c(55,45,0),c(45,55,1))
dimnames(toy) <- list(c("2.2.2","3.2.2","2.1.2"),c("0","11"))
dom <- kn_d2_domain(toy,11,.00049)
start <- kn_d2_frame_B7b(dom, c("2.2.2"=5500,"3.2.2"=4500), 100)$frame
orders <- c(8L,16L,24L)
fits <- lapply(orders,function(m) {
  set.seed(strtoi(substr(digest("karst_next|OL1d|synthetic|C2|TRUE|FALSE",algo="sha256",serialize=FALSE),1,7),16L))
  f <- fit_sparse_joint(toy,dt=11,beta=.00049,initial_prior_override=start,
                        ol1d=list(setting="C2",labels=dom$labels[1],order=m))
  rb <- ns$sparse_joint_rebuild(f)
  H <- as.matrix(rb$objective$env$spHess(rb$objective$env$par,random=TRUE))
  cat("Order",m,"history",f$settings$history,"code",f$diagnostics$convergence,
      "L",f$diagnostics$posterior_objective,"sigma",f$trend$scales["residual"],
      "minH",min(eigen(H,symmetric=TRUE,only.values=TRUE)$values),"joint gradient",rb$solver$gradient,"\n")
  print(f$diagnostics$history_profile)
  f
})
for (j in seq_along(orders)) {
  f <- fits[[j]]
  rb <- ns$sparse_joint_rebuild(f)
  u <- rb$objective$env$par
  same <- function(order) {
    f$settings$ol1d$order <- order
    obj <- ns$sparse_joint_rebuild(f)$objective
    c(obj$env$f(u,order=0L),obj$env$f(u,order=1L),as.matrix(obj$env$spHess(u,random=TRUE)))
  }
  a <- same(16L)
  b <- same(24L)
  tab <- ns$ol1d_summary(f)
  jets <- sapply(orders,function(m) ns$ol1d_probe("C2",m)$report(c(tab$e[1],log(tab$sigma[1])))$jet)
  cat("Same mode from",orders[j],"joint, gradient, Hessian scaled max |16-24|",max(abs(a-b)/pmax(1,abs(b))),
      "jet scaled max |16-24|",max(abs(jets[,2]-jets[,3])/pmax(1,abs(jets[,3]))),
      "g max abs difference vs selected order 16",max(abs(f$posterior$g-fits[[2]]$posterior$g)),"\n")
  stopifnot(max(abs(a-b)/pmax(1,abs(b)))<=1e-7)
}
