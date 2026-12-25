# Diagnostic continuation on independently attributed site-local toy traces.
source("R/tests/ol1d_ext/relative_lib.R")
source("R/kn_d2d_modes_fresh.R")
stopifnot(kn_split_guard_active(),length(pairs)==4L,all(vapply(pairs,'[[',FALSE,"port_reproduced")))
values <- differences <- list()
for(id in names(pairs)) {
  stopifnot(kn_split_guard_active())
  a <- pairs[[id]]
  stopifnot(all(c("objective_call","stored","initial")%in%names(a$points)))
  values[[id]] <- list()
  for(pt in names(a$points)) {
    stopifnot(kn_split_guard_active())
    point <- a$points[[pt]]
    row <- d2dx_point(a$fit,point,pt)
    stopifnot(abs(row$L[1]-point$geometry$L)<=1e-7*max(1,abs(point$geometry$L)))
    values[[id]][[pt]] <- row
    if(pt!="stored") differences[[paste(id,pt)]] <- data.frame(id=id,candidate_id=id,
                         d2dx_compare(values[[id]]$stored,row))
  }
}
for(role in c("validation","warning")){
  stopifnot(kn_split_guard_active())
  i <- paste0(role,"_16"); j <- paste0(role,"_24")
  for(pt in names(values[[i]]))for(other in names(values[[j]])){
    stopifnot(kn_split_guard_active())
    differences[[paste(i,pt,j,other)]] <- data.frame(id=i,candidate_id=j,
                      d2dx_compare(values[[i]][[pt]],values[[j]][[other]]))
  }
}
rows <- do.call(rbind,lapply(names(values),function(id)data.frame(id=id,do.call(rbind,values[[id]]))))
save_table(rows,"relative_states")
delta <- do.call(rbind,differences)
save_table(delta,"relative_comparison")
print(subset(delta,id=="validation_16" & reference=="stored" & scope=="domain",
       c(candidate_id,candidate,relative_rmse,pair_rmse,max_drelative,max_shift_in_sd,spearman)))
for (n in c(16L,24L)) {
  a <- values[[paste0("validation_",n)]]
  b <- values[[paste0("warning_",n)]]
  stopifnot(identical(a,b,num.eq=FALSE))
}
# Independently refit the outer scales with a fixed latent initial state.
# The two traced seeds produce identical numerical endpoints and start keys.
# Use one set per order for the diagnostic panel. Preserve all attempts.
starts_all <- list()
fixed_values <- fixed_comparisons <- fixed_meta <- list()
for(n in c(16L,24L)) {
  stopifnot(kn_split_guard_active())
  id <- paste0("validation_",n)
  f <- pairs[[id]]$fit
  original <- fingerprint(numeric_fit(f))
  s <- mm_setup(f)
  key <- km_seed("OL1d|starts|synthetic-tie|oracle")
  starts <- mm_starts(s,key)$starts
  stopifnot(length(starts)==40L, starts[[1]]$type=="stored",starts[[2]]$type=="init")
  for(i in seq_along(starts)) {
    stopifnot(kn_split_guard_active())
    start <- starts[[i]]
    nm <- sprintf("fixed_%02d",i)
    y <- paste(id,nm)
    w <- character()
    result <- tryCatch(withCallingHandlers(d2dx_fixed(f,start$u),warning=function(e) {
        w <<- c(w,conditionMessage(e));invokeRestart("muffleWarning")}),
      error=function(e) {
        if(inherits(e,c("kn_sealed_split_read","kn_sealed_read","kn_outside_allowed_read"))) stop(e)
        if(!grepl("^(Newton failed|inner newton failed|non-finite function value|NA/NaN gradient evaluation)",conditionMessage(e)))stop(e)
        e
      })
    stat <- data.frame(id=id,seed=key,n=n,start=i,type=start$type,start_hash=fingerprint(start$u),
       status="ok",native_code=NA_integer_,nlminb=NA_integer_,reasons="",evaluations=NA_integer_,
       opt_L=NA_real_,replayed_L=NA_real_,fixed_L=NA_real_,min_eigen=NA_real_,projected=NA_real_,
       max_gradient=NA_real_,max_scale_change=NA_real_,accepted=FALSE,
       sparse_L=NA_real_,sparse_error=NA_real_,assembly_error=NA_real_,assembly_ok=NA,
       warning=paste(unique(w),collapse=" | "))
    if(!inherits(result,"error") && !is.null(result$error)) {
      stat$status <- "error"
      stat$reasons <- result$error
      stat$opt_L <- result$opt$objective
      stat$replayed_L <- result$recheck
      stat$native_code <- result$opt$convergence
      stat$nlminb <- result$opt$check$nlminb_convergence
      stat$evaluations <- result$opt$check$evaluations
      fixed_meta[[y]] <- list(start=start,result=result)
    } else if(inherits(result,"error")) {
      stat$status <- "error"
      stat$reasons <- conditionMessage(result)
      fixed_meta[[y]] <- list(start=start,error=conditionMessage(result))
    } else {
      opt <- result$opt
      z <- d2dx_point(f,result$pt,nm)
      stat$native_code <- opt$convergence
      stat$nlminb <- opt$check$nlminb_convergence
      stat$reasons <- paste(opt$check$reasons,collapse=" | ")
      stat$evaluations <- opt$check$evaluations
      stat$opt_L <- opt$objective
      stat$replayed_L <- result$recheck
      stat$fixed_L <- z$L[1]
      stat$min_eigen <- z$min_eigen[1]
      stat$sparse_L <- result$sparse_L
      stat$assembly_error <- abs(stat$replayed_L-stat$fixed_L)/max(1,abs(stat$fixed_L))
      stat$sparse_error <- abs(stat$replayed_L-stat$sparse_L)/max(1,abs(stat$sparse_L))
      stat$assembly_ok <- isTRUE(is.finite(stat$assembly_error) && stat$assembly_error<=1e-7 &&
                                  is.finite(stat$sparse_error) && stat$sparse_error<=1e-7)
      stat$projected <- opt$check$projected_gradient
      stat$max_gradient <- z$max_gradient[1]
      stat$max_scale_change <- max(abs(pairs[[id]]$points$stored$z-opt$par))
      stat$accepted <- isTRUE(stat$assembly_ok && opt$convergence==0L && is.finite(stat$fixed_L) &&
        abs(stat$opt_L-stat$fixed_L)<=1e-3 && stat$min_eigen>=.002 &&
        stat$projected<=.05 && stat$max_gradient<1e-6)
      fixed_values[[y]] <- data.frame(id=id,start=i,z)
      fixed_comparisons[[y]] <- data.frame(id=id,start=i,d2dx_compare(values[[id]]$stored,z))
      fixed_meta[[y]] <- list(start=start,pt=result$pt,opt=opt,recheck=result$recheck,
        J=result$J,H=result$H,sparse_L=result$sparse_L,dense_L=stat$fixed_L)
      tr_hex(list(id=id,start=i,pt=result$pt,J=result$J,H=result$H,factors=result$factors,
          replayed=result$recheck,sparse=result$sparse_L,dense=stat$fixed_L),
          file.path(out,sprintf("fixed_%d_%02d.txt",n,i)))
    }
    starts_all[[y]] <- stat
    cat(id,i,stat$status,stat$native_code,stat$accepted,stat$fixed_L,stat$reasons,"\n")
  }
  stopifnot(identical(original,fingerprint(numeric_fit(f))))
}
z <- do.call(rbind,starts_all)
stopifnot(nrow(z)==80L)
save_table(z,"fixed_attempts")
save_table(do.call(rbind,fixed_values),"fixed_states")
save_table(do.call(rbind,fixed_comparisons),"fixed_comparisons")
tr_hex(fixed_meta,file.path(out,"fixed_coordinates.txt"))
# No selection when there is no accepted solution. No diagnostic changes a fit.
res <- do.call(rbind,lapply(split(z,z$n),function(g){
  ok <- g[g$accepted,,drop=FALSE]
  data.frame(order=g$n[1L],attempts=nrow(g),native_success=sum(g$native_code==0,na.rm=TRUE),
      accepted=nrow(ok),errors=sum(g$status=="error"),
      best_accepted_start=if(nrow(ok))ok$start[which.min(ok$fixed_L)] else NA_integer_,
      best_accepted_L=if(nrow(ok))min(ok$fixed_L) else NA_real_)
}))
print(res)
save_table(res,"fixed_summary")

if(any(z$status!="ok") || any(!z$assembly_ok,na.rm=TRUE)){
  cat("Further review required for fixed-start diagnostics. All candidates retained.\n")
  quit(save="no",status=42L)
}

# A failed simultaneous match is never reclassified as a pass.
if(any(!vapply(pairs,`[[`,FALSE,"trace_ok")))quit(save="no",status=42L)
