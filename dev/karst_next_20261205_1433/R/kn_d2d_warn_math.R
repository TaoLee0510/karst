# Numerical diagnostics only. No file input, selection, scoring or fit replacement.
dw_msg <- function(z) if(length(z)) paste(z,collapse=" | ") else "none"

dw_header <- function(fit) {
  d <- fit$diagnostics
  a <- d$optimisation
  stopifnot(kn_split_guard_active(), length(fit$settings$history)==1L,
            identical(length(a$reasons)>0,as.logical(d$convergence)))
  data.frame(reason=dw_msg(a$reasons),port_message=dw_msg(a$nlminb_message),
    port_code=a$nlminb_convergence,stage_native=a$stage,native_joint_diff=a$joint_difference,
    native_obj_diff=a$objective_difference,posterior_gap=d$posterior_objective-d$objective,
    native_grad=a$projected_gradient,native_eig=a$min_eigen,history_native=fit$settings$history,
    stringsAsFactors=FALSE)
}

dw_delta <- function(tab,other) {
  stopifnot(kn_split_guard_active(),length(other)==nrow(tab),all(is.finite(tab$relative_fitness)),
            all(is.finite(tab$relative_sd)),all(tab$relative_sd>=0),
            all(is.finite(other)) || all(is.na(other)))
  cells <- rowSums(tab[,grep("^count_",names(tab)),drop=FALSE])
  stopifnot(any(tab$major),any(cells>0),!anyNA(cells))
  measure <- function(i,prefix) {
    x <- tab$relative_fitness[i]
    y <- other[i]
    d <- y-x
    n <- length(d)
    ok <- n>0 && all(is.finite(d))
    s <- tab$relative_sd[i]
    pos <- s>0
    j <- if(ok)which.max(abs(d)) else NA_integer_
    rho <- if(ok && n>1 && diff(range(x))>0 && diff(range(y))>0) cor(x,y,method="spearman") else NA_real_
    vals <- list(n=n,max_abs=if(ok) max(abs(d)) else NA_real_,rmse=if(ok)sqrt(mean(d*d)) else NA_real_,pair_max=if(n>1) diff(range(d)) else NA_real_,
      pair_rms=if(n>1) sqrt(2*var(d)) else NA_real_,rho=rho,
      max_sd=if(any(pos)) max(abs(d[pos])/s[pos]) else NA_real_,zero_sd=sum(!pos),
      gt_01=sum(abs(d)>.01),gt_sd=sum(abs(d)>s),flips=sum(x*y<0 & abs(d)>.01),
      cells_max=cells[i][j],before=x[j],after=y[j],sd_at_max=s[j])
    names(vals) <- paste0(prefix,"_",names(vals))
    vals
  }
  out <- c(measure(rep(TRUE,nrow(tab)),"all"),measure(cells>0,"obs"),measure(tab$major,"maj"),
           measure(cells==0,"uncounted"))
  as.data.frame(lapply(out,unname),row.names=NULL)
}

dw_relative <- function(f0,f1) {
  a <- f0$summary
  b <- f1$summary
  keys <- c("karyotype","major",grep("^count_",names(a),value=TRUE))
  stopifnot(length(keys)==4L,!anyDuplicated(a$karyotype),identical(a[keys],b[keys]),
            all(is.finite(b$relative_fitness)))
  dw_delta(a,b$relative_fitness)
}

# Rebuild the exact selected-history problem, including the original free scale map.
dw_outer <- function(S,k) {
  stopifnot(kn_split_guard_active())
  ns <- asNamespace("karst")
  p <- S$rb$problem
  tol <- ns$sparse_joint_convergence_tolerance
  lo <- if(is.null(p$scale_bounds)) log(1e-4) else p$scale_bounds$lower
  hi <- if(is.null(p$scale_bounds)) log(.5) else p$scale_bounds$upper
  free <- !is.na(p$map$log_scale)
  z0 <- unname(S$fit$posterior$log_scale[free])
  tape <- function() {
    a <- TMB::MakeADFun(S$rb$tmb_data,p$parameters,map=p$map,random=p$random,
            DLL="karst",silent=TRUE,inner.control=S$fit$settings$inner_control)
    stopifnot(all(names(a$par)=="log_scale"),length(a$par)==length(z0),
       identical(names(a$env$par)[a$env$random],S$names),
       identical(unname(a$env$par[a$env$random]),unname(S$start_init)),
       identical(as.integer(p$map$log_scale[free]),seq_along(z0)))
    a
  }
  obj <- tape()
  e <- obj$env
  z <- if(k==1) z0 else unname(obj$par)
  u <- if(k==1) S$u0 else S$start_init
  peak <- NULL
  rejected <- 0L
  bad_value <- 0L
  bad_curvature <- 0L
  attempt <- function(z) {
    ns$sparse_joint_fix_inner_start(e,u)
    v <- tryCatch(as.numeric(obj$fn(z)),error=function(e) {
      if(!inherits(e,"simpleError") || !grepl("Newton failed to find|non-finite value supplied by optim|Hessian is not positive definite",
                                                conditionMessage(e),ignore.case=TRUE)) stop(e)
      NA_real_
    })
    stopifnot(length(v)==1L)
    if(!is.finite(v)) return(NULL)
    w <- e$last.par
    if(any(!is.finite(w))) return(NULL)
    stopifnot(length(w)-length(e$random)==length(z),max(abs(w[-e$random]-z))<1e-10)
    A <- d2dx_detach(e$spHess(w,random=TRUE))
    stopifnot(!is.null(A),nrow(A)==length(e$random))
    B <- A-tol[["eigen"]]*Matrix::Diagonal(nrow(A))
    B@factors <- list()
    pd <- tryCatch({Matrix::Cholesky(B,LDL=FALSE); TRUE},warning=function(w) {
      if(!grepl("not positive definite|not positive-definite|not pos.def",conditionMessage(w),ignore.case=TRUE)) stop(w)
      FALSE
    })
    if(!pd) {
      bad_curvature <<- bad_curvature+1L
      return(NULL)
    }
    list(v=v,u=unname(w[e$random]),z=unname(z))
  }
  fn <- function(z) {
    stopifnot(kn_split_guard_active())
    prev <- bad_curvature
    ans <- attempt(z)
    if(is.null(ans)) {
      if(prev==bad_curvature) bad_value <<- bad_value+1L
      rejected <<- rejected+1L
      return(Inf)
    }
    peak <<- ans
    ans$v
  }
  opt <- ns$sparse_joint_compass_search(fn,z,lo,hi,improved_hook=function() {u <<- peak$u})
  stopifnot(bad_value+bad_curvature==rejected)
  a <- list(bad_value=bad_value,bad_curvature=bad_curvature,value=NA_real_,joint=NA_real_,grad=NA_real_,min_eigen=NA_real_,u=NULL,
       outer_grad=NA_real_,max_logscale=NA_real_,pass=FALSE,recheck="no eligible endpoint",
       search_code=opt$convergence,evals=opt$evaluations,rejected=rejected,refit_gap=NA_real_,
       return_gap=NA_real_)
  if(!is.finite(opt$objective)) return(a)
  check <- tape()
  h <- check$env
  ns$sparse_joint_fix_inner_start(h,u)
  qa <- suppressWarnings(ns$sparse_joint_check_scales(check,opt$par,opt$objective,lo,hi,tol))
  a$outer_grad <- qa$projected_gradient
  a$recheck <- dw_msg(qa$reasons)
  a$max_logscale <- max(abs(opt$par-z0))
  replay <- tape()
  h <- replay$env
  ns$sparse_joint_fix_inner_start(h,u)
  L <- suppressWarnings(as.numeric(replay$fn(opt$par)))
  if(!is.finite(L)) {a$recheck <- "nonfinite replay"; return(a)}
  w <- h$last.par
  stopifnot(max(abs(w[-h$random]-opt$par))<1e-10)
  a$u <- unname(w[h$random])
  a$return_gap <- max(abs(a$u-u))
  a$value <- L
  a$refit_gap <- L-opt$objective
  a$min_eigen <- suppressWarnings(d2dx_eigen(h$spHess(w,random=TRUE)))
  a$grad <- max(abs(as.numeric(h$f(w,order=1L))[h$random]))
  a$pass <- isTRUE(qa$pass && a$min_eigen>=tol[["eigen"]] && a$grad<1e-6 &&
       abs(a$refit_gap)<=tol[["objective"]] && a$return_gap<1e-3)
  a
}

dw_probe <- function(fit,seed) {
  stopifnot(kn_split_guard_active())
  S <- mm_setup(fit)
  tab <- fit$summary
  stopifnot(identical(as.character(S$labels),as.character(tab$karyotype)),
            max(abs(mm_relative(S,S$u0)-tab$relative_fitness))<1e-10)
  starts <- mm_starts(S,seed)$starts
  stopifnot(length(starts)==40L)
  g0 <- mm_grad(S,S$stored)
  e0 <- d2dx_at(S,S$stored)
  J0 <- mm_joint(S,S$stored)
  L0 <- S$posterior_objective
  stopifnot(all(is.finite(c(g0,e0,J0,L0))))
  ends <- lapply(starts,function(s) {
    stopifnot(kn_split_guard_active())
    d2dx_search(S,s$u)
  })
  grp <- mm_modes(S,ends)
  describe <- function(a,test,i,kind,pass,cluster=NA_integer_) {
    inner <- test=="inner"
    good <- is.finite(a$value) && length(a$u)==length(S$u0) && all(is.finite(a$u))
    du <- if(good) max(abs(a$u-S$u0)) else NA_real_
    y <- if(good) mm_relative(S,a$u) else rep(NA_real_,S$n)
    stopifnot(!pass || (good && all(is.finite(y))))
    data.frame(test=test,attempt=i,kind=kind,qualified=pass,cluster=cluster,
       stored_J=J0,stored_L=L0,stored_grad=g0,stored_eig=e0,inner_grad=if(good)a$grad else NA_real_,
       inner_eig=if(good)a$min_eigen else NA_real_,max_latent=du,
       delta_L=if(good)a$value-L0 else NA_real_,
       delta_J=if(good && inner)a$joint-J0 else NA_real_,
       outer_grad=if(inner)NA_real_ else a$outer_grad,max_logscale=if(inner)0 else a$max_logscale,
       recheck=if(inner) "fixed scales" else a$recheck,
       search_code=if(inner)NA_integer_ else a$search_code,evals=if(inner)a$runs else a$evals,
       bad_value=if(inner)NA_integer_ else a$bad_value,bad_curvature=if(inner)NA_integer_ else a$bad_curvature,
       rejected=if(inner)NA_integer_ else a$rejected,refit_gap=if(inner)NA_real_ else a$refit_gap,
       return_gap=if(inner)NA_real_ else a$return_gap,
       dw_delta(tab,y),stringsAsFactors=FALSE,row.names=NULL)
  }
  inside <- lapply(seq_along(ends),function(i)
      describe(ends[[i]],"inner",i,starts[[i]]$type,grp$ok[i],grp$cluster[i]))
  outside <- lapply(1:2,function(i) {
      a <- dw_outer(S,i)
      describe(a,"outer",i,c("warm","initial")[i],a$pass)
  })
  do.call(rbind,c(inside,outside))
}
