# Author tests on invented inputs. See build/d2d/test_local_R1.sh.
source("R/kn_boot_guard.R")
role <- commandArgs(TRUE)[1]
stopifnot(role %in% c("oracle","original","revision","negative"))
lib <- switch(role, oracle="build/d2/lib_d2_oracle",original="build/d2d/lib_d2d_l1",
              "build/d2d/lib_d2d_l1r1")
.libPaths(c(normalizePath(lib), .libPaths()))
library(karst,lib.loc=lib)
library(TMB)
library(digest)
source("R/kn_d2_lib.R")
source("R/kn_d2_oracle.R")
source("R/kn_split_guard.R")
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))
ns <- asNamespace("karst")
desc <- utils::packageDescription("karst",lib.loc=lib)
dll <- normalizePath(getLoadedDLLs()[["karst"]][["path"]])
stopifnot(identical(dll, normalizePath(file.path(lib,"karst/libs/karst.so"))))
if (role=="oracle") {
  stopifnot(desc$KnD2Build=="oracle")
} else {
  stopifnot(desc$KnD2dBuild==if (role=="original") "l1" else "l1r1")
  if (role!="original") {
    stopifnot(desc$KnD2dOrderSha256=="9ebc24f67f3613768f41807eb1a2cf56386277b3eddfe22f92b26be733baa7b4",
              desc$KnD2dSourceTreeSha256=="e777f9ac3290f6bbd7147bd4b6c5536bef826a958d5e779c761cc03b3c044d11")
  }
}
message(role," build ",kn_d2_build_sha256()," DLL ",digest(file=dll,algo="sha256"))
toy <- cbind(c(55,45,0),c(45,55,1))
dimnames(toy) <- list(c("2.2.2","3.2.2","2.1.2"),c("0","11"))
dom <- kn_d2_domain(toy,11,.00049)
start <- kn_d2_frame_B7b(dom,c("2.2.2"=5500,"3.2.2"=4500),100)$frame
seed <- function(key) strtoi(substr(digest(paste0("karst_next|OL1d|R1|",key),
                                           algo="sha256",serialize=FALSE),1,7),16L)
sha <- function(x) digest(x,algo="sha256",serializeVersion=2L)
one <- function(key,cross,arg) {
  set.seed(seed(key))
  extra <- if (is.null(arg)) list() else list(ol1d=arg)
  f <- do.call(fit_sparse_joint,c(list(counts=toy,dt=11,beta=.00049,history=11,
               initial_prior_override=if (cross) start),extra))
  f$diagnostics$seconds <- NULL
  f
}
if (role!="negative") {
  check <- function(key,f) {
    pred <- predict(f,c(dom$labels,"3.3.3"))
    out <- as_alfak(f,minobs=10,nboot=20,first_time=0,xval=FALSE,seed=seed(paste0(key,"|draw")))
    rb <- ns$sparse_joint_rebuild(f)
    s <- rb$solver
    active <- f$diagnostics$ol1d
    reports <- NULL
    if (!is.null(active)) {
      stopifnot(identical(active,s$ol1d,num.eq=FALSE))
      tab <- ns$ol1d_summary(f)
      sel <- active$selected
      stopifnot(identical(tab$e,active$e,num.eq=FALSE),
                identical(tab$q[sel],active$stat[sel,1L],num.eq=FALSE))
      if (startsWith(f$settings$ol1d$setting,"B"))
        stopifnot(identical(tab$slab_prob[sel],active$stat[sel,2],num.eq=FALSE))
      if (startsWith(f$settings$ol1d$setting,"C"))
        stopifnot(identical(tab$mean_added_variance[sel],active$stat[sel,3],num.eq=FALSE))
      reports <- tab
    }
    cat(key,sha(f),sha(list(active,reports)),sha(list(pred,out$landscape,out$bootstrap_res)),
        sha(list(s$mode,s$solve(diag(length(s$mode))),s$expected,s$value)),"\n")
  }
  for (cross in c(FALSE,TRUE)) {
    key <- paste0("off|",cross)
    f <- one(key,cross,NULL)
    check(key,f)
    if (role!="oracle") {
      empty <- one(key,cross,list(setting="A2",labels=character()))
      stopifnot(identical(f,empty,num.eq=FALSE))
    }
  }
  if (role!="oracle") for (k in ns$ol1d_settings) for (cross in c(FALSE,TRUE))
    for (all_states in c(FALSE,TRUE)) {
      key <- paste(k,cross,all_states,sep="|")
      check(key,one(key,cross,list(setting=k,labels=if (all_states) TRUE else dom$labels[1])))
    }
  quit(save="no")
}
ok <- ns$ol1d_storage_ok
# A coordinate with exact cancellation among rows of unrelated magnitudes.
n <- 4096L
i <- 2047L
x <- list(labels=as.character(seq_len(n)),selected=seq_len(n)==1L,
          X=matrix(1,n,1),g=rep(1,n),b=1,sigma=.01)
x$g[-i] <- 2^20
e <- x$g-as.numeric(x$X %*% x$b)
a <- list(e=e,selected=x$selected,stat=matrix(0,n,3))
a$stat[1,1] <- 1
u <- 2^-53
gamma <- 3*u/(1-3*u)
bound <- 4*gamma*(1+4*gamma)
stopifnot(ok(x,a,e))
for (sign in c(-1,1)) {
  for (factor in c(.5,1,1+2^-50,2)) {
    planted <- a
    planted$e[i] <- sign*factor*bound
    stopifnot(identical(ok(x,planted,e),factor <= 1))
  }
}
# Tiny residual and independent rounding. The old relative test rejects it.
tiny <- x
tiny$g[i] <- 1+2^-22
small <- tiny$g-as.numeric(tiny$X%*%tiny$b)
planted <- a
planted$e <- small
planted$e[i] <- small[i]+u
stopifnot(!isTRUE(all.equal(small,planted$e,tolerance=1e-12)),ok(tiny,planted,small))
zero <- x
zero$g[i] <- zero$X[i,1] <- 0
stopifnot(ok(zero,a,e))
bad <- a
bad$e[i] <- .Machine$double.xmin
stopifnot(!ok(zero,bad,e))
# Overflow, nonfinite inputs or intermediates, subnormal budget and product underflow.
for (v in c(NA_real_,NaN,Inf,-Inf)) {
  bad <- a
  bad$stat[i,3] <- v
  stopifnot(!ok(x,bad,e))
  bad <- a
  bad$e[i] <- v
  stopifnot(!ok(x,bad,e),!ok(x,a,bad$e))
  for (name in c("g","b","sigma","X")) {
    bx <- x
    bx[[name]][1] <- v
    stopifnot(!ok(bx,a,e))
  }
}
for (v in c(0,-1,.Machine$double.xmax,.Machine$double.xmin)) {
  bx <- x
  bx$sigma <- v
  stopifnot(!ok(bx,a,e))
}
bx <- x
bx$b <- .Machine$double.xmax
bx$X[i,1] <- 2
stopifnot(!ok(bx,a,e))
bx <- x
bx$b <- .Machine$double.xmin
bx$X[i,1] <- .Machine$double.xmin
stopifnot(!ok(bx,a,e))
bx <- zero
bx$g[i] <- .Machine$double.xmin
stopifnot(!ok(bx,a,e))
bx <- x
bx$g[i] <- bx$X[i,1] <- .Machine$double.xmax
stopifnot(!ok(bx,a,e))
bad <- a
bad$e[i] <- .Machine$double.xmax
badR <- e
badR[i] <- -.Machine$double.xmax
stopifnot(!ok(x,bad,badR))
cat("PASS signed per-coordinate boundary, cancellation, zero and invalid arithmetic\n")

f <- one("plant",FALSE,list(setting="A1",labels=dom$labels[1]))
reject <- function(z) inherits(tryCatch(ns$ol1d_summary(z),error=identity),"error")
stopifnot(!reject(f))
z <- f
z$summary$karyotype <- rev(z$summary$karyotype)
stopifnot(reject(z))
z <- f
z$posterior$g[1] <- z$posterior$g[1]+1e-6
stopifnot(reject(z))
z$summary$log_birth_mean <- z$posterior$g
stopifnot(reject(z))
z <- f
z$posterior$coef[1] <- z$posterior$coef[1]+1e-6
stopifnot(reject(z))
z$trend$coefficients <- z$posterior$coef
stopifnot(reject(z))
d <- f$diagnostics$ol1d
for (value in list(d$e[-1],as.integer(d$e),matrix(d$e),structure(d$e,note="unexpected"),
                   rev(d$e),replace(d$e,2,NaN),replace(d$e,4,d$e[4]+1e-7))) {
  z <- f
  z$diagnostics$ol1d$e <- value
  stopifnot(reject(z))
}
for (value in list(d$selected[-1],as.numeric(d$selected),!d$selected,
                   structure(d$selected,note="unexpected"),rev(d$selected))) {
  z <- f
  z$diagnostics$ol1d$selected <- value
  stopifnot(reject(z))
}
for (value in list(t(d$stat),d$stat[-2,],replace(d$stat,1,0),replace(d$stat,1,-1),
                   replace(d$stat,2,Inf),replace(d$stat,1,NaN))) {
  z <- f
  z$diagnostics$ol1d$stat <- value
  stopifnot(reject(z))
}
# Stale positive precision is not identifiable by checking e. Test it separately.
exact <- ns$sparse_joint_rebuild(f)$solver$ol1d$stat
q <- 1/(f$trend$scales[["residual"]]^2 + .1^2)
consistent <- function(stat) identical(stat,exact,num.eq=FALSE) && abs(stat[1,1]/q-1)<1e-12
stopifnot(consistent(d$stat))
stale <- d$stat
stale[1,1] <- stale[1,1]*1.1
stopifnot(!consistent(stale), abs(stale[1,1]/q-1)>.09)
cat("PASS label, stale mode and residual, type, shape, attribute, mask, q and stat controls\n")
