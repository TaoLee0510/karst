source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task %in% c("old_active","new_active"),kn_split_guard_active())
rows <- status <- list()
for(cross in c(FALSE,TRUE)) for(k in settings) for(frame in c("singleton","full")) {
  stopifnot(kn_split_guard_active())
  for(n in if(startsWith(k,"C"))c(16L,24L) else 16L) {
    stopifnot(kn_split_guard_active())
    key <- new_key(cross)
    id <- paste(k,frame,cross,n,sep=".")
    f <- direct(cross,arguments(cross,k,frame,n),key)
    a <- f$diagnostics$ol1d
    x <- ns$ol1d_locate(f)
    sel <- x$selected
    stopifnot(identical(a$selected,sel),all(is.finite(a$e)))
    rb <- ns$sparse_joint_rebuild(f)
    u <- rb$objective$env$par
    rr <- rb$objective$report(u)
    stopifnot(identical(a$e,unname(x$g)-as.numeric(rr$trend),num.eq=FALSE),
              identical(a$stat,rr$ol1d_stat,num.eq=FALSE))
    q <- rep(1/x$sigma^2,length(sel))
    q[sel] <- a$stat[sel,1]
    slab <- added <- rep(NA_real_,length(sel))
    if(startsWith(k,"B"))slab[sel] <- a$stat[sel,2]
    if(startsWith(k,"C"))added[sel] <- a$stat[sel,3]
    expected <- data.frame(karyotype=x$labels,g=x$g,e=a$e,sigma=x$sigma,selected=sel,
       q=q,relative_q=q*x$sigma^2,slab_prob=slab,mean_added_variance=added,
       relaxed=q<=1/(2*x$sigma^2),stringsAsFactors=FALSE)
    z <- tryCatch(ns$ol1d_summary(f),error=function(e) {
      if(task!="old_active" || !identical(conditionMessage(e),"O-L1d diagnostics disagree with the stored mode.")) stop(e)
      conditionMessage(e)
    })
    if(is.data.frame(z))stopifnot(identical(z,expected,num.eq=FALSE))
    status[[id]] <- data.frame(id=id,public_ok=is.data.frame(z),message=if(is.character(z))z else "",
                              verified_return=if(is.data.frame(z))fingerprint(z) else NA_character_)
    fp <- outputs(f,key)
    rows[[id]] <- data.frame(id=id,seed=kn_run2_seed(key),fit=fp$fit,summary_expected=fingerprint(expected),
      e_stat=fingerprint(a),prediction=fp$prediction,landscape=fp$map,draws=fp$draws,
      latent=fingerprint(u),solver=fingerprint(rb$solver$solve(diag(length(u)))),
      joint=fingerprint(as.numeric(rb$objective$env$f(u,order=0L))),history=f$settings$history,
      code=f$diagnostics$convergence)
  }
}
save_table(do.call(rbind,rows),paste0(task,"_identity"))
save_table(do.call(rbind,status),paste0(task,"_public"))
stopifnot(length(rows)==48L)
