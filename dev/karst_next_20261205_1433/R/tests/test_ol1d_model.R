# Stage 3a author tests, synthetic inputs only. No study data readers.
# Run via bash build/d2d/test_local.sh from STUDY.
source("R/kn_boot_guard.R")
task <- commandArgs(TRUE)[1]
stopifnot(task %in% c("oracle","off","test"))
lib <- if (task=="oracle") "build/d2/lib_d2_oracle" else "build/d2d/lib_d2d_l1"
.libPaths(c(normalizePath(lib), .libPaths()))
library(karst, lib.loc=lib)
library(TMB)
library(Matrix)
library(digest)
source("R/kn_d2_lib.R")
source("R/kn_d2_oracle.R")
source("R/copied/multimode/mm_engine.R")
source("R/kn_split_guard.R")
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))
ns <- asNamespace("karst")
stopifnot(identical(normalizePath(getLoadedDLLs()[["karst"]][["path"]]),
                    normalizePath(file.path(lib,"karst/libs/karst.so"))))
if (task=="oracle") stopifnot(utils::packageDescription("karst")$KnD2Build=="oracle")
if (task!="oracle") stopifnot(utils::packageDescription("karst")$KnD2dBuild=="l1")

toy <- cbind(c(55,45,0),c(45,55,1))
dimnames(toy) <- list(c("2.2.2","3.2.2","2.1.2"),c("0","11"))
dom <- kn_d2_domain(toy,11,.00049)
stopifnot(dom$reference==1L, dom$total[1]==dom$total[2], length(dom$labels)==12L)
start <- kn_d2_frame_B7b(dom, c("2.2.2"=5500,"3.2.2"=4500), 100)$frame
sha <- function(x) digest(x,algo="sha256",serializeVersion=2L)
seed <- function(id) strtoi(substr(digest(paste0("karst_next|OL1d|synthetic|",id),
                                         algo="sha256",serialize=FALSE),1,7),16L)
draws <- function(f,key) {
  out <- as_alfak(f, minobs=10, nboot=500, n0=5e4, nb=2e6, correct_efflux=TRUE,
                  first_time=0, xval=FALSE, seed=seed(paste0(key,"|draws")))
  list(landscape=out$landscape, boot=out$bootstrap_res,
       prediction=predict(f,c(dom$labels,"3.3.3")))
}
fit_one <- function(key, crossed, ...) {
  set.seed(seed(key))
  fit_sparse_joint(toy,dt=11,beta=.00049,initial_prior_override=if (crossed) start,...)
}
if (task != "test") {
  for (cross in c(FALSE,TRUE)) {
    key <- paste0("off|",cross)
    f <- fit_one(key,cross)
    f$diagnostics$seconds <- NULL
    cat(key,sha(f),sha(draws(f,key)),"\n")
  }
  quit(save="no")
}
close <- function(x,y,tol=1e-7) {
  err <- max(abs(x-y)/pmax(1,abs(y)))
  if (!is.finite(err) || err > tol) stop("Scaled error ",err," > ",tol)
  err
}
fails <- function(expr) inherits(tryCatch(force(expr),error=identity),"error")
stopifnot(fails(ns$ol1d_validate(list(setting="B3",labels=TRUE))),
          fails(ns$ol1d_validate(list(setting="C1",labels=TRUE,order=32L))),
          fails(fit_one("invalid",FALSE,ol1d=list(setting="A2",labels=TRUE),residual_wide="2.2.2")),
          fails(fit_one("bad",FALSE,ol1d=list(setting="A2",labels="7.7.7"))))

# Probe the objective and AD tape at changing arguments. Integrate on the
# sinh scale to span both the narrow core and heavy tails.
for (k in ns$ol1d_settings) {
  o <- ns$ol1d_probe(k)
  worst <- 0
  mass <- function(s) {
    ff <- function(x) vapply(x,function(t)
      2*s*cosh(t)*exp(-o$fn(c(s*sinh(t), log(s)))),0)
    integrate(ff,0,36,rel.tol=1e-10,abs.tol=1e-10,subdivisions=300L)$value
  }
  mass_err <- max(abs(vapply(c(1e-4,.01,.5),mass,0)-1))
  stopifnot(mass_err <= 1e-8)
  for (e in c(-25,-.03,0,.001,.15,10)) for (s in c(1e-4,.01,.5)) {
    z <- c(e,log(s))
    jet <- o$report(z)$jet
    stopifnot(all(is.finite(jet)),jet[11]>0)
    worst <- max(worst,close(c(o$fn(z), o$gr(z), o$he(z)[c(1,2,4)]),-jet[1:6]),
                 close(o$fn(c(-e,log(s))),o$fn(z)))
    if (substr(k,1,1)=="A") {
      tau <- c(A1=.1,A2=.2,A3=.35,A4=.5)[[k]]
      close(jet[1],dnorm(e,0,sqrt(s*s+tau*tau),log=TRUE))
    }
    if (substr(k,1,1)=="D") close(jet[1],dt(e/s,if(k=="D1")4 else 6,log=TRUE)-log(s))
  }
  z <- c(.018,log(.02))
  for (j in 1:2) {
    d <- diag(c(1e-7,1e-6))[,j]
    third <- (o$he(z+d)-o$he(z-d))/(2*d[j])
    close(third[c(1,2,4)],-o$report(z)$jet[5+j+1:3],1e-4)
  }
  cat(k,"mass error",mass_err,"probe error",worst,"\n")
}

# Solve against dense expected information, with every nuisance coordinate.
dense <- function(fit, rb, tab) {
  p <- rb$problem
  s <- rb$solver
  dd <- rb$tmb_data
  u <- rb$objective$env$par
  report <- rb$objective$report(u)
  dd$y0 <- exp(fit$posterior$zeta)
  dd$y1 <- exp(report$log_intensity1)
  dd$balance_offset <- as.numeric(report$balance_residual)
  dd$residual_scale_mode[] <- 1L
  dd$residual_scale_value <- 1/sqrt(tab$q)
  par <- p$parameters
  par[names(fit$posterior)] <- fit$posterior
  map <- p$map
  map$log_scale <- factor(rep(NA,4L))
  expected <- MakeADFun(dd,par,map=map,random=p$random,DLL="karst",silent=TRUE)
  H <- as.matrix(expected$env$spHess(u,random=TRUE))
  V <- solve(H)
  close(s$solve(diag(nrow(H))),V)
  gi <- which(s$names=="g")
  bi <- which(s$names=="coef")
  close(sqrt(diag(V)[gi]),fit$summary$log_birth_sd)
  A <- matrix(0,length(gi),nrow(H))
  A[,gi] <- diag(length(gi))
  A[,bi] <- -dd$design
  diag(A %*% V %*% t(A))
}

for (cross in c(FALSE,TRUE)) {
  key <- paste0("off|",cross)
  f <- fit_one(key,cross)
  empty <- fit_one(key,cross,ol1d=list(setting="C2",labels=character()))
  f$diagnostics$seconds <- empty$diagnostics$seconds <- NULL
  stopifnot(identical(f,empty,num.eq=FALSE), !is.null(f$diagnostics$history_profile))
  screen <- ns$ol1d_screen(f,block=2L)
  stopifnot(screen$ok, !length(screen$labels), identical(screen$states$karyotype,dom$labels))
  v <- dense(f,ns$sparse_joint_rebuild(f),ns$ol1d_summary(f))
  close(screen$states$variance,v)
  close(screen$states$Z,abs(screen$states$e)/sqrt(v))
  stopifnot(!length(ns$ol1d_screen(f,screen$M,block=2L)$labels))
  stopifnot(identical(ns$ol1d_screen(f,0,block=2L)$labels,dom$labels[screen$states$Z>0]))
  damaged <- f
  damaged$summary$karyotype <- rev(dom$labels)
  stopifnot(fails(ns$ol1d_screen(damaged)))
  damaged <- f
  damaged$posterior$g[1] <- Inf
  stopifnot(!ns$ol1d_screen(damaged)$ok)
  cat("screen",cross,"M",screen$M,"dense and empty PASS\n")
}
for (k in ns$ol1d_settings) for (cross in c(FALSE,TRUE)) for (all_states in c(FALSE,TRUE)) {
  key <- paste(k,cross,all_states,sep="|")
  arg <- list(setting=k,labels=if(all_states) TRUE else dom$labels[1])
  f <- fit_one(key,cross,ol1d=arg)
  tab <- ns$ol1d_summary(f)
  stopifnot(identical(tab$karyotype,dom$labels),all(tab$q>0),tab$selected[1],
            sum(tab$selected)==if(all_states)nrow(tab) else 1L,
            !is.null(f$diagnostics$history_profile),fails(ns$ol1d_screen(f)))
  if (!all_states) close(tab$relative_q[-1],rep(1,nrow(tab)-1L))
  pred <- draws(f,key)
  stopifnot(nrow(pred$landscape)>0,length(pred$boot)>0L)
  S <- mm_setup(f)
  stopifnot(identical(S$labels,dom$labels), identical(S$u0[S$g_index],unname(tab$g)))
  rb <- S$rb
  p <- rb$problem
  dense(f,rb,tab)
  close(rb$solver$ol1d$stat,f$diagnostics$ol1d$stat)
  u <- S$stored
  min_eig <- min(eigen(as.matrix(S$env$spHess(u,random=TRUE)),symmetric=TRUE,only.values=TRUE)$values)
  stopifnot(is.finite(min_eig))
  q <- ns$ol1d_probe(k)
  for (i in which(tab$selected)) close(q$report(c(tab$e[i],log(tab$sigma[i])))$jet[11],tab$q[i])
  err <- NA_real_
  if (all_states && !cross) {
    obj <- MakeADFun(p$tmb_data,p$parameters,map=p$map,random=p$random,DLL="karst",
                     silent=TRUE,inner.control=f$settings$inner_control)
    z <- c(-4.5,-4.3,-2.9)
    stopifnot(is.finite(obj$fn(z)))
    g <- as.numeric(obj$gr(z))
    err <- max(vapply(c(2e-4,1e-4),function(h) {
      fd <- apply(diag(h,3L),2L,function(v) (obj$fn(z+v)-obj$fn(z-v))/(2*h))
      close(g,fd,1e-4)
    },0))
  }
  cat(key,"sigma",tab$sigma[1],"conv",f$diagnostics$convergence,
      "restart",!is.null(f$diagnostics$posterior_restart),"max|e|",max(abs(tab$e)),
      "minH",min_eig,"Laplace FD",err,"\n")
}
cat("PASS O-L1d model author checks\n")
