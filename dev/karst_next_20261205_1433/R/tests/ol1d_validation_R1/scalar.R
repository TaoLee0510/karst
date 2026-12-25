source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task=="scalar",kn_split_guard_active())
mk <- function(k,n) {
  o <- MakeADFun(list(model="ol1d_probe",key=match(k,settings),order=n),
    list(e=0,eta=log(.01)),type=c("ADFun","Fun","ADGrad"),DLL="karst",silent=TRUE)
  env <- o$env
  # The Hessian tape used by the outer Laplace gradient. Differentiate its
  # three entries once; dense order=2 forward on an atomic is a different API.
  H <- TMB:::MakeADHessObject(env$data,env$parameters,env$reportenv,
                              gf=env$ADGrad$ptr,skip=integer(),DLL="karst")
  stopifnot(identical(as.integer(attr(H$ptr,"i")),c(0L,1L,1L)),identical(as.integer(attr(H$ptr,"j")),c(0L,0L,1L)))
  list(o=o,H=H)
}
eval_probe <- function(obj,e,s) {
  z <- c(e,log(s))
  o <- obj$o
  d3 <- -TMB:::EvalADFunObject(obj$H,z,order=1L)
  tape <- c(-o$fn(z),-o$gr(z),-o$he(z)[c(1,2,4)],d3[1,1],d3[2,1],d3[2,2],
            d3[3,2],o$report(z)$jet[11])
  rep <- o$report(z)$jet[1:11]
  list(tape=tape, report=rep, alternate=c(d3[1,2],d3[3,1]))
}
mass_error <- function(obj,s) {
  # Infinite-range residual integral with a log-scale change of variables.
  # At t=36 the omitted Student-t(4) mass is <1e-57 for this transform.
  integrand <- function(t) vapply(t,function(x)
    2*s*cosh(x)*exp(-obj$o$fn(c(s*sinh(x),log(s)))),0)
  knots <- c(0,1,3,6,12,20,36)
  sum(vapply(seq_len(length(knots)-1L),function(i)
    integrate(integrand,knots[i],knots[i+1L],abs.tol=2e-12,rel.tol=2e-12)$value,0))-1
}
allrows <- masses <- list()
for(k in settings) {
  stopifnot(kn_split_guard_active())
  orders <- if(startsWith(k,"C")) c(8L,16L,24L) else 16L
  objects <- lapply(orders,function(n) mk(k,n))
  for(s in scales) {
    stopifnot(kn_split_guard_active())
    for(j in seq_along(orders)) {
      stopifnot(kn_split_guard_active())
      masses[[length(masses)+1L]] <- data.frame(setting=k,order=orders[j],sigma=s,
                                               error=mass_error(objects[[j]],s))
    }
    for(e in residual_grid(s)) {
      stopifnot(kn_split_guard_active())
      truth <- reference(k,e,s)
      probes <- lapply(objects,eval_probe,e=e,s=s)
      pack <- function(x,y,comparison,order,names=ol_names) {
        data.frame(setting=k,order=order,sigma=s,residual=e,comparison=comparison,
                   quantity=names,reference=unname(y),obtained=unname(x),error=unname(scaled(x,y)))
      }
      for(j in seq_along(orders)) {
        stopifnot(kn_split_guard_active())
        a <- probes[[j]]
        n <- orders[j]
        sym <- objects[[j]]$o$fn(c(-e,log(s)))
        ix <- length(allrows)
        allrows[[ix+1L]] <- pack(a$tape,truth,"independent",n)
        allrows[[ix+2L]] <- pack(a$report,a$tape,"report_vs_tape",n)
        allrows[[ix+3L]] <- pack(a$alternate,a$tape[c(8,9)],"third_permutation",n,ol_names[c(8,9)])
        allrows[[ix+4L]] <- pack(-sym,a$tape[1],"symmetry",n,"log_density")
        if(length(orders)>1 && n!=24)
          allrows[[ix+5L]] <- pack(a$tape,probes[[3]]$tape,"versus_24",n)
      }
    }
  }
  cat("Grid finished",k,"\n")
}
rows <- do.call(rbind,allrows)
mass <- do.call(rbind,masses)
save_table(rows,"scalar_grid")
save_table(mass,"scalar_mass")
maxima <- aggregate(error~setting+order+comparison+quantity,rows,max)
save_table(maxima,"scalar_maxima")
bad <- subset(rows,(!is.finite(error)|error>1e-7) &
  !(order==8 & comparison %in% c("independent","versus_24")))
save_table(bad,"scalar_exceedance")
cat("Scalar rows",nrow(rows),"mass checks",nrow(mass),"max mass error",max(abs(mass$error)),
    "formal scalar exceedances",nrow(bad),"\n")
stopifnot(all(is.finite(mass$error)),max(abs(mass$error))<=1e-8,nrow(bad)==0,kn_split_guard_active())
