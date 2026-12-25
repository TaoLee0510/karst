source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task %in% c("fit","warning"),kn_split_guard_active())
planted_bounds <- at_scale_bound(log(c(.0001,.01,.5)))
stopifnot(identical(planted_bounds,c(TRUE,FALSE,TRUE)),
          identical(at_scale_bound(c(-8,-2),list(lower=c(-8,-5),upper=c(-2,-1))),c(TRUE,FALSE)))
cat("Planted default lower/interior/upper and coordinate-specific boundary checks passed.\n")
ledger <- health <- starts <- modes <- classes <- fd <- comparison <- list()
add <- function(x,id) data.frame(id=id,x,check.names=FALSE)
with_warning <- function(expr) {
  messages <- character()
  result <- withCallingHandlers(expr,warning=function(w) {
    messages <<- c(messages,conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  list(fit=result,warnings=unique(messages))
}
err <- function(x,y) max(scaled(x,y))
for(cross in if(task=="warning") TRUE else c(FALSE,TRUE)) {
  stopifnot(kn_split_guard_active())
  for(k in if(task=="warning") "C2" else c("off",settings)) {
    stopifnot(kn_split_guard_active())
    frames <- if(task=="warning") "singleton" else if(k=="off") "empty" else c("singleton","full")
    for(frame in frames) {
      stopifnot(kn_split_guard_active())
      keep <- list()
      orders <- if(startsWith(k,"C")) if(task=="warning") c(8L,16L,24L) else c(16L,24L) else 16L
      for(n in orders) {
        stopifnot(kn_split_guard_active())
        id <- paste(k,frame,if(cross)"B7b" else "plain",n,sep=".")
        key <- new_key(cross)
        args <- arguments(cross,if(k=="off") NULL else k,frame,n)
        if(task=="warning") {
          # Reproduce the author/auditor's exact seed on the known warning.
          seed <- strtoi(substr(digest("karst_next|OL1d|synthetic|C2|TRUE|FALSE",
                         algo="sha256",serialize=FALSE),1,7),16L)
          set.seed(seed)
          result <- with_warning(do.call(karst::fit_sparse_joint,c(list(Y,dt=11,beta=beta),args)))
        } else result <- with_warning(direct(cross,args,key))
        f <- result$fit
        selected <- switch(frame,singleton=1L,full=seq_along(dom$labels),empty=integer())
        a <- dense_check(f,k,selected,key)
        if(n==8L) {
          # The continuous integral and explicit 8-point rule answer different
          # questions. Persist both. Order 8 is the registered coarse comparator.
          coarse_continuous <- a$checks
          save_table(data.frame(id=id,quantity=names(coarse_continuous),
                                error=unname(coarse_continuous)),
                     paste0(task,"_order8_continuous"))
          a <- dense_check(f,k,selected,key,term=coarse_rule)
        }
        b <- interior(f)
        if(task=="fit") {
          w <- with_warning(wrapped(cross,args,key))$fit
          outputs_direct <- outputs(f,key)
          stopifnot(identical(outputs_direct$fit,fingerprint(numeric_fit(w$state$fit))),
                    identical(outputs_direct$wrapper_map,w$map,num.eq=FALSE))
        }
        m <- mode_check(f,id,"oracle")
        if(task=="warning") {
          # Replay the separate Stage 4 diagnostic seed in addition to the
          # canonical generating-rate arm seed shared by both matched starts.
          replay <- mode_check(f,id,"oracle_B7b")
          for(nm in names(replay)) {
            stopifnot(kn_split_guard_active())
            save_table(replay[[nm]],paste("warning","stage4_replay",n,nm,sep="_"))
          }
        }
        ledger[[id]] <- data.frame(id=id,quantity=names(a$checks),error=unname(a$checks))
        health[[id]] <- data.frame(id=id,setting=k,frame=frame,cross=cross,order=n,
           history=f$settings$history,code=f$diagnostics$convergence,L=a$L,
           sigma=a$sig,boundary=a$sig<=1e-4*(1+1e-8)||a$sig>=.5*(1-1e-8),
           free_log_scales=paste(format(a$free,digits=17),collapse="|"),
           free_at_bound=paste(as.integer(a$boundary),collapse="|"),minH=a$emin,max_e=max(abs(a$e)),max_g=max(abs(f$posterior$g)),
           max_outer=f$diagnostics$optimisation$projected_gradient,
           max_inner=max(abs(a$g)),restart=!is.null(f$diagnostics$posterior_restart),
           warnings=paste(result$warnings,collapse=" | "))
        starts[[id]] <- m$starts
        modes[[id]] <- m$reps
        classes[[id]] <- m$summary
        fd[[id]] <- add(b$rows,id)
        keep[[as.character(n)]] <- list(a=a,b=b,f=f)
        cat(id,"code",f$diagnostics$convergence,"minH",signif(a$emin,4),"max direct",max(a$checks),
           "FD",max(b$rows$error),"modes",m$summary$class,"\n")
      }
      if(length(orders)>1L) {
        x <- keep[["16"]]; y <- keep[["24"]]
        pair <- function(x,y,where) {
          data.frame(id=id,where=where,quantity=names(x),error=vapply(names(x),
             function(nm)err(x[[nm]],y[[nm]]),0),max_abs=vapply(names(x),
             function(nm)max(abs(x[[nm]]-y[[nm]])),0))
        }
        fields <- function(x) list(L=x$a$L,J=x$a$J,sigma=x$a$sig,all_scales=x$f$posterior$log_scale,
          latent=x$a$u,g=x$f$posterior$g,sd=x$a$sd,residual_var=x$a$v,q=x$a$q,
          joint_gradient=x$a$g,reported_projected_gradient=x$f$diagnostics$optimisation$projected_gradient)
        crows <- list(pair(fields(x),fields(y),"as_selected"),
              pair(x$b[c("L","u","g")],y$b[c("L","u","g")],"same_interior_mode"))
        for(orig in c("16","24")) {
          stopifnot(kn_split_guard_active())
          zz <- keep[[orig]]
          at <- function(n) {
            z <- zz$f
            z$settings$ol1d$order <- n
            r <- ns$sparse_joint_rebuild(z)
            E <- r$objective$env
            u <- E$par
            J <- as.numeric(E$f(u,order=0L)); H <- as.matrix(E$spHess(u,random=TRUE))
            list(L=J+sum(log(diag(chol(H))))-length(u)*log(2*pi)/2,J=J,
                 gradient=as.numeric(E$f(u,order=1L)),H=H,
                 variance=r$solver$variance(seq_along(u)))
          }
          crows[[length(crows)+1L]] <- pair(at(16L),at(24L),paste0("fixed_",orig))
        }
        comparison[[id]] <- do.call(rbind,crows)
      }
    }
  }
}
tables <- list(dense=ledger,health=health,modes_starts=starts,modes_peaks=modes,
               modes_class=classes,finite_difference=fd,orders=comparison)
for(name in names(tables)) {
  stopifnot(kn_split_guard_active())
  save_table(do.call(rbind,tables[[name]]),paste(task,name,sep="_"))
}
direct_errors <- do.call(rbind,ledger)
derivatives <- do.call(rbind,fd)
cc <- do.call(rbind,comparison)
selected_diff <- cc[cc$where=="as_selected" & (!is.finite(cc$error)|cc$error>1e-7),]
save_table(selected_diff,paste0(task,"_selected_exceedance"))
# All selected-solution exceedances are reported, even for the reviewed warning.
# Any newly affected case needs independent numerical review.
hh <- do.call(rbind,health)
warning_case <- hh$setting=="C2" & hh$frame=="singleton" & hh$cross
known <- hh[warning_case & hh$order %in% c(16L,24L),]
known_id <- "C2.singleton.B7b.24"
# Code 1 and the four finite mismatches describe a reviewed local result.
# A different submitted case or different platform outcome requires review.
known_quantities <- c("L","latent","q","reported_projected_gradient")
retained <- selected_diff$id==known_id
tryCatch({
stopifnot(all(is.finite(cc$error)),all(is.finite(cc$max_abs)),
          length(known$order)==2L,identical(sort(known$order),c(16L,24L)),
          all(known$code==1L),all(hh$code[!warning_case]==0L),
          all(hh$code[warning_case]==1L),all(known$history==11),
          all(is.finite(known$minH)),all(known$minH>1e-6 & known$minH<2e-3),
          all(retained),setequal(selected_diff$quantity,known_quantities),
          length(selected_diff$quantity)==length(known_quantities),
          selected_diff$max_abs[selected_diff$quantity=="latent"]<1e-3)
cat("Reviewer action: retained finite selected-order differences at",known_id,
    "with two code-1 fits and the reviewed near-singular mode.\n")
cat("Checks",nrow(direct_errors),"dense max",max(direct_errors$error),
    "FD max",max(derivatives$error),"fixed and interior C max",
    max(cc$error[cc$where!="as_selected"]),"\n")
stopifnot(max(direct_errors$error)<=1e-7,max(derivatives$error)<=1e-4,
    max(derivatives$laplace_assembly_error)<=1e-7,
    max(derivatives$max_mode_shift)<1e-3,
    max(cc$error[cc$where!="as_selected"])<=1e-7)

},error=function(e) {
  cat("HOLD original unmodified numerical assertions:",conditionMessage(e),"\n")
  quit(save="no",status=42L)
})
