# O-L1d N1. Only pure numerical routines and schema checks. No input or output.
n1_methods <- c("S0","S1","S2","S3","R")
n1_groups <- c("all","obs","maj","uncounted")
n1_order <- c(1L,2L,3L,27L,15L,28L,35L,36L,4L,16L,29L,30L,37L,38L,5L,17L)
n1_order <- c(n1_order,setdiff(1:40,n1_order))

# Zero-row typed frames are the release contract, including unavailable records.
n1_schema <- function() {
  cols <- function(...) {
    a <- list(...)
    out <- list()
    for(i in seq_along(a)) {
      typ <- switch(names(a)[i],i=integer(),d=numeric(),s=character(),b=logical())
      for(k in strsplit(a[[i]]," +")[[1]]) {
        stopifnot(!k %in% names(out))
        out[[k]] <- typ
      }
    }
    out
  }
  frame <- function(...) {
    a <- c(...)
    stopifnot(!anyDuplicated(names(a)))
    as.data.frame(a,stringsAsFactors=FALSE)
  }
  id <- cols(i="h",s="strategy",i="root")
  state <- cols(b="available verified native_pass inner flat curvature indeterminate switched budget ambiguous",
    s="reason native_reason z z_hash u_hash proposal_hash",
    i="boundary",d="reported posterior J half_logdet L gradient eigen smallest det_gap replay_J replay_half replay_grad replay_eigen replay_det_gap gap distance projected native_joint native_obj")
  risk <- cols(b="material rank_flag")
  delta <- cols(i="n",d="max_abs rmse pair_max pair_rms rho max_sd",i="zero_sd gt_01 gt_sd flips",d="cells_max before after sd_at_max")
  dw <- do.call(c,lapply(n1_groups,function(k)setNames(delta,paste0(k,"_",names(delta)))))
  calls <- cols(i="points inner verification reuse",d="cpu elapsed")
  list(
    history=frame(id,cols(d="history profile_reported profile_posterior profile_code",
      b="inner_failure s0_same profile_same chosen qualified_chosen eligible",i="convergence",
      d="posterior_gap native_joint_diff native_obj_diff native_grad native_eig posterior_restart",
      s="stage_native port_message reason_native",i="port_code",d="lower_unverified"),state),
    fixed=frame(cols(i="h",s="target",i="root cap prefix slot winner n_ok n_failed n_clusters",
      b="self_return lower_J comparable distinct late extra unresolved discordant",
      s="status start_hash",d="J L half_logdet det_gap smallest delta_half delta_smallest"),risk,
      cols(s="test",i="attempt",s="kind",b="qualified",i="cluster",
        d="stored_J stored_L stored_grad stored_eig inner_grad inner_eig max_latent delta_L delta_J outer_grad max_logscale",
        s="recheck",i="search_code evals bad_value bad_curvature rejected",d="refit_gap return_gap"),dw),
    paths=frame(id,cols(i="cap evals overshoot accepts rejected bad_value bad_curvature search_code lost merged switches new_clusters failed_transport challenges",
      b="duplicate reused w2_pass self_return lower_J picked picked_R coincident",
      s="start_z start_hash",d="max_logscale delta_J delta_L delta_half delta_smallest change_L change_z obs_max_abs maj_max_abs"),risk,state),
    choices=frame(id,cols(s="scope",d="history",b="complete trigger history_changed continuity neighbor_failure derivative_flag branch_flag",
      s="trigger_reason",d="projected_half projected_change neighbor_distance lower_unverified"),state),
    contrasts=frame(cols(s="baseline comparison scope group",b="available verified",d="delta_L scale_distance"),delta,risk),
    uncertainty=frame(id,cols(b="control valid changed",s="reason",i="argmax reference_state",
      d="M delta_M g_error coef_error relative_error sd_model_error sd_error reference_error residual_error screen_error variance_error original_error solve_error delta_sd delta_model delta_g delta_coef delta_reference")),
    work=frame(id,cols(s="phase",i="cap dose",s="reason charge"),calls),
    competitors=frame(id,cols(s="scope",i="cap ref_h ref_root ref_cap",
      b="selected available ref_available verified ref_verified switched ref_switched missing same_z lower_J comparable material rank_flag material_rival ambiguous",
      d="delta_L delta_J obs_max_abs maj_max_abs",i="obs_flips maj_flips",d="obs_rho maj_rho")))
}
n1_types <- n1_schema()
n1_row <- function(table,...) {
  a <- c(...)
  frame <- n1_types[[table]]
  stopifnot(!is.null(frame),!anyDuplicated(names(a)),all(names(a) %in% names(frame)))
  for(k in names(a)) {
    v <- a[[k]]
    stopifnot(length(v)==1L,is.atomic(v))
    a[[k]] <- switch(typeof(frame[[k]]),integer=as.integer(v),double=as.numeric(v),
                     character=as.character(v),logical=as.logical(v))
  }
  z <- frame[NA_integer_,,drop=FALSE]
  z[names(a)] <- a
  rownames(z) <- NULL
  z
}
n1_hash <- function(x) digest::digest(x,algo="sha256",serializeVersion=2)
n1_z <- function(x) if(length(x)) paste(sprintf("%.17g",x),collapse=",") else NA_character_
n1_is <- function(x) length(x)==1L && is.finite(x)
n1_max <- function(x) if(length(x)) max(abs(x)) else NA_real_
n1_or <- function(x,y) if(is.null(x)) y else x
n1_message <- function(x) if(length(x)) gsub("[\t\r\n]"," ",paste(x,collapse=" | ")) else "none"
n1_first <- function(x) if(length(x)) x[[1L]] else NA_integer_
n1_min <- function(x) if(any(is.finite(x))) min(x[is.finite(x)]) else NA_real_
n1_risk <- function(d) {
  a <- unlist(d[c("obs_max_abs","maj_max_abs","obs_flips","maj_flips")])
  rho <- unlist(d[c("obs_rho","maj_rho")])
  list(material=any(a>.01),rank_flag=any(rho<.99,na.rm=TRUE))
}


# No implicit global counter. A physical interval belongs to exactly one work row.
n1_clock <- function() {
  a <- proc.time()
  c(cpu=unname(sum(a[1:2])),elapsed=unname(a[3]))
}
n1_time <- function(C,phase,strategy,h,expr,root=0L,cap=0L,dose=0L,charge=character(),reason="ok",reuse=0L) {
  force(h);force(root);force(cap);force(dose);force(charge)
  t <- n1_clock()
  before <- C$count
  value <- force(expr)
  d <- C$count-before
  row <- list(h=h,strategy=strategy,root=root,phase=phase,cap=cap,dose=dose,charge=paste(charge,collapse=","),
              reason=reason,reuse=reuse)
  C$work[[length(C$work)+1L]] <- c(row,as.list(d),as.list(n1_clock()-t))
  value
}
n1_count <- function(C,k) C$count[[k]] <- C$count[[k]]+1L
n1_plain_fit <- function(f) { f$diagnostics$seconds <- NULL; f }

# Copy only the recursive entry point into a private child of the installed namespace.
# Observe the *existing* calls. No extra function evaluations on R1's objective.
n1_s0 <- function(fit,C) {
  ns <- asNamespace("karst")
  E <- new.env(parent=ns)
  f <- ns$fit_sparse_joint
  environment(f) <- E
  replay <- events <- warnings <- list()
  h <- 1L
  wrap <- function(obj,stage) {
    wrap_one <- function(fun,key) {
      force(fun);force(key)
      function(par,...) {
        n1_count(C,"inner")
        if(key=="fn" && stage=="outer") n1_count(C,"points")
        ret <- NULL
        on.exit({
          w <- obj$env$last.par
          ok <- length(ret)>0 && all(is.finite(ret)) && all(is.finite(w))
          events[[h]][[length(events[[h]])+1L]] <<- list(stage=stage,kind=key,z=unname(par),value=ret,
            u=if(ok) unname(w[obj$env$random]))
        })
        ret <- fun(par,...)
        ret
      }
    }
    obj$fn <- wrap_one(obj$fn,"fn")
    obj$gr <- wrap_one(obj$gr,"gr")
    obj
  }
  E$sparse_joint_optimise_scales <- function(objective,...) {
    events[[h]] <<- list()
    ns$sparse_joint_optimise_scales(wrap(objective,"outer"),...)
  }
  E$sparse_joint_posterior <- function(objective,...) ns$sparse_joint_posterior(wrap(objective,"posterior"),...)
  capture <- function(...) {
    h <<- length(replay)+1L
    value <- tryCatch(withCallingHandlers(f(...),warning=function(w) {
      warnings[[length(warnings)+1L]] <<- list(h=h,message=conditionMessage(w))
    }),karst_inner_failure=function(e)e)
    if(inherits(value,"karst_inner_failure")) {
      replay[h] <<- list(NULL)
      stop(value)
    }
    replay[[h]] <<- value
    value
  }
  E$fit_sparse_joint <- capture
  profile <- fit$diagnostics$history_profile
  settings <- fit$settings
  if(!is.null(profile)) settings$history <- NULL
  result <- withCallingHandlers(do.call(if(is.null(profile)) capture else f,c(list(counts=fit$data),settings)),
     warning=function(w)invokeRestart("muffleWarning"))
  stopifnot(identical(n1_plain_fit(result),n1_plain_fit(fit),num.eq=FALSE,single.NA=FALSE),
            identical(profile,result$diagnostics$history_profile,num.eq=FALSE,single.NA=FALSE))
  if(is.null(profile)) profile <- with(fit$diagnostics,
    data.frame(history=history,objective=objective,posterior_objective=posterior_objective,convergence=convergence))
  else stopifnot(identical(profile$history,ns$sparse_joint_history_candidates(fit$data$dt,settings$birth_rate)))
  chosen <- match(fit$settings$history,profile$history)
  stopifnot(length(replay)==nrow(profile),!is.na(chosen),!anyDuplicated(profile$history))
  for(i in seq_along(replay)) {
    a <- replay[[i]]
    if(is.null(a)) stopifnot(isTRUE(profile$inner_failure[i]))
    else for(k in c("history","objective","posterior_objective","convergence"))
      stopifnot(identical(as.numeric(a$diagnostics[[k]]),as.numeric(profile[[k]][i])))
  }
  list(fits=replay,chosen=chosen,profile=profile,warnings=warnings,events=events)
}
n1_tape <- function(P) {
  p <- P$p
  a <- TMB::MakeADFun(p$tmb_data,p$parameters,map=p$map,random=p$random,
                       DLL="karst",silent=TRUE,inner.control=P$settings$inner_control)
  stopifnot(all(names(a$par)=="log_scale"),length(a$par)==length(P$init_z),
            identical(names(a$env$par)[a$env$random],P$names),
            identical(unname(a$env$par[a$env$random]),unname(P$init_u)),
            identical(unname(a$par),P$init_z))
  a
}
n1_problem <- function(fit,scalar,history,seed) {
  settings <- fit$settings
  settings$history <- history
  ns <- asNamespace("karst")
  if(!is.null(scalar)) {
    S <- mm_setup(scalar)
    bank <- mm_starts(S,seed)
    p <- S$rb$problem
    stopifnot(length(bank$starts)==40L,identical(S$labels,fit$summary$karyotype),
              identical(scalar$data,fit$data),identical(settings,scalar$settings),
              n1_max(mm_relative(S,S$u0)-scalar$summary$relative_fitness)<1e-10)
    init_u <- S$start_init
    nm <- S$names
  } else {
    S <- bank <- NULL
    p <- ns$sparse_joint_problem(fit$data,settings)
    a <- TMB::MakeADFun(p$tmb_data,p$parameters,map=p$map,random=p$random,
                         DLL="karst",silent=TRUE,inner.control=settings$inner_control)
    nm <- names(a$env$par)[a$env$random]
    init_u <- unname(a$env$par[a$env$random])
  }
  free <- !is.na(p$map$log_scale)
  init_z <- unname(p$parameters$log_scale[free])
  stopifnot(length(init_z)>0L,identical(as.integer(p$map$log_scale[free]),seq_along(init_z)),
            identical(p$domain$labels,fit$summary$karyotype))
  lo <- rep_len(n1_or(p$scale_bounds$lower,log(1e-4)),length(init_z))
  hi <- rep_len(n1_or(p$scale_bounds$upper,log(.5)),length(init_z))
  P <- list(p=p,tab=fit$summary,settings=settings,S=S,bank=bank,init_z=init_z,init_u=init_u,names=nm,
            g_index=which(nm=="g"),self=2*exp(p$kernel$log_self)-1,
            weight=ifelse(fit$summary$major,rowSums(p$domain$y),0),free=free,lo=lo,hi=hi,
            fit_z=if(!is.null(S))unname(scalar$posterior$log_scale[free]))
  P$weight <- P$weight/sum(P$weight)
  P
}
n1_roots <- function(P) list(
  if(length(P$fit_z)) list(z=P$fit_z,u=P$S$u0),
  list(z=P$init_z,u=P$init_u),
  list(z=pmax(P$lo,pmin(P$hi,P$init_z-log(2))),u=P$init_u),
  list(z=pmax(P$lo,pmin(P$hi,P$init_z+log(2))),u=P$init_u))
n1_num_error <- function(e) {
  text <- conditionMessage(e)
  if(!inherits(e,"simpleError") || grepl("guard|memory|allocat|dimension|index|subscript|sealed",text,ignore.case=TRUE) ||
      !grepl("Newton failed to find|non-finite value supplied by optim|Hessian is not positive definite",
             text,ignore.case=TRUE)) stop(e)
  NA_real_
}
n1_chol <- function(H,shift=0) {
  if(is.null(H) || any(!is.finite(H@x))) return(NULL)
  A <- if(shift==0) d2dx_detach(H) else H-shift*Matrix::Diagonal(nrow(H))
  A@factors <- list()
  bad <- function(e) {
    if(!grepl("not positive definite|not positive-definite|not pos.def",conditionMessage(e),ignore.case=TRUE)) stop(e)
    NULL
  }
  tryCatch(Matrix::Cholesky(A,LDL=FALSE),warning=bad,error=bad)
}
n1_eval <- function(C,obj,z,u,verify=FALSE) {
  n1_count(C,"inner")
  if(verify) n1_count(C,"verification")
  e <- obj$env
  ns <- asNamespace("karst")
  ns$sparse_joint_fix_inner_start(e,u)
  v <- suppressWarnings(tryCatch(as.numeric(obj$fn(z)),error=n1_num_error))
  stopifnot(length(v)==1L)
  if(!is.finite(v)) return(NULL)
  w <- e$last.par
  if(any(!is.finite(w))) return(NULL)
  stopifnot(length(w[e$random])==length(u),length(w[-e$random])==length(z),
            !length(z) || n1_max(w[-e$random]-z)<1e-10)
  list(w=w,L=v)
}
n1_blank <- function(reason,z=numeric(),runs=0L) list(
  z=z,u=NULL,J=NA_real_,L=NA_real_,grad=NA_real_,eig=NA_real_,half=NA_real_,smallest=NA_real_,
  det_gap=NA_real_,pd=FALSE,guard=FALSE,inner=FALSE,indeterminate=FALSE,flat=FALSE,runs=runs,reason=reason)
# Explicit unshifted Cholesky reconstruction. Shifted Cholesky certifies the threshold separately.
n1_point <- function(obj,z,w,L,full=TRUE,runs=1L) {
  e <- obj$env
  u <- unname(w[e$random])
  J <- as.numeric(e$f(w,order=0L))
  grad <- n1_max(as.numeric(e$f(w,order=1L))[e$random])
  H <- d2dx_detach(e$spHess(w,random=TRUE))
  stopifnot(!is.null(H),nrow(H)==length(u))
  fac <- n1_chol(H)
  pd <- !is.null(fac)
  half <- if(pd) as.numeric(Matrix::determinant(fac,logarithm=TRUE,sqrt=TRUE)$modulus) else NA_real_
  gap <- J+half-length(u)*log(2*pi)/2-L
  eig <- if(full && all(is.finite(H@x))) suppressWarnings(d2dx_eigen(H)) else NA_real_
  guard <- pd && !is.null(n1_chol(H,.002))
  uncertain <- full && pd && (!is.finite(eig) || abs(eig-.002)<=2e-8 || guard!=(eig>=.002))
  ok <- isTRUE(pd && all(is.finite(c(u,J,L,grad))) && grad<1e-6 && (!full || (is.finite(eig)&&eig>0)))
  list(z=z,u=u,J=J,L=L,grad=grad,eig=eig,half=half,smallest=if(isTRUE(eig>0))log(eig)/2 else NA_real_,
       det_gap=gap,pd=pd,guard=guard,inner=ok,indeterminate=uncertain,flat=isTRUE(eig<1e-6),runs=runs,
       reason=if(ok)"ok" else if(!pd)"nonpositive" else "inner check")
}
n1_search <- function(C,obj,z,u,polish=TRUE,full=TRUE,fixed=FALSE,verify=FALSE) {
  for(i in seq_len(if(polish)4L else 1L)) {
    result <- n1_eval(C,obj,if(fixed) numeric() else z,u,verify)
    if(is.null(result)) return(n1_blank("nonfinite inner",z,i))
    if(!polish || i==4L) break
    e <- obj$env
    grad <- n1_max(as.numeric(e$f(result$w,order=1L))[e$random])
    if(!is.finite(grad) || grad<=1e-6) break
    u <- result$w[e$random]
  }
  n1_point(obj,z,result$w,result$L,full,i)
}
n1_restore <- function(obj,a) {
  if(!length(a$u)) return(a)
  w <- obj$env$par
  w[obj$env$random] <- a$u
  w[-obj$env$random] <- a$z
  n1_point(obj,a$z,w,a$L,TRUE,a$runs)
}


n1_missing <- function(reason) {
  a <- n1_blank(reason)
  list(point=a,replay=a,actual=a,reported=NA_real_,posterior=NA_real_,verified=FALSE,available=FALSE,
       native_pass=FALSE,native_reason=reason,reason=reason,projected=NA_real_,native_joint=NA_real_,
       native_obj=NA_real_,switched=FALSE,gap=NA_real_,distance=NA_real_,w2_pass=FALSE,
       budget=FALSE,ambiguous=TRUE,boundary=NA_integer_,root=0L,lower_unverified=NA_real_)
}
n1_verify <- function(C,P,a,original=NULL) {
  if(!length(a$u)) return(n1_missing(a$reason))
  ns <- asNamespace("karst")
  obj <- n1_tape(P)
  fn <- obj$fn
  calls <- list()
  fault <- NULL
  obj$fn <- function(par,...) {
    n1_count(C,"inner")
    n1_count(C,"verification")
    v <- tryCatch(tryCatch(fn(par,...),error=n1_num_error),error=function(e) {fault <<- e; NA_real_})
    valid <- is.finite(v) && all(is.finite(obj$env$last.par))
    calls[[length(calls)+1L]] <<- list(z=par,L=v,valid=valid,
      u=if(valid) unname(obj$env$last.par[obj$env$random]))
    v
  }
  ns$sparse_joint_fix_inner_start(obj$env,a$u)
  qa <- suppressWarnings(ns$sparse_joint_check_scales(obj,a$z,a$L,P$lo,P$hi,ns$sparse_joint_convergence_tolerance))
  if(!is.null(fault)) stop(fault)
  # An independent, unpolished call on a new tape. In particular, the fitted scale
  # and posterior-mode objective remain separate when the replay changes mode.
  b <- n1_search(C,n1_tape(P),a$z,a$u,FALSE,verify=TRUE)
  gap <- b$L-a$L
  distance <- if(length(b$u)) n1_max(b$u-a$u) else NA_real_
  returned <- isTRUE(distance<.001)
  w2 <- isTRUE(qa$pass && b$eig>=.002 && b$grad<1e-6 && abs(gap)<=.001 && returned)
  s0 <- !is.null(original)
  reported <- if(s0) original$objective else a$L
  actual <- if(s0) a else b
  checks <- c(native=qa$pass,diagnostics=all(is.finite(c(qa$objective_difference,qa$joint_difference,
                  qa$projected_gradient,qa$min_eigen))) && length(calls)==2+2*length(a$z) &&
                  all(vapply(calls,'[[',TRUE,"valid")),
              latent=a$inner && b$inner,curvature=a$guard && b$guard &&
                !a$indeterminate && !b$indeterminate,gradient=isTRUE(qa$projected_gradient<=.05),
              return_mode=returned,replay=isTRUE(abs(gap)<=.001),
              determinant=isTRUE(max(abs(c(a$det_gap,b$det_gap)))<=.001),
              original=!s0 || isTRUE(original$convergence==0 && abs(a$L-reported)<=.001))
  ok <- all(checks)
  list(point=a,replay=b,actual=actual,reported=reported,posterior=actual$L,
       available=all(is.finite(c(reported,actual$L))) && length(actual$u)>0L,verified=ok,
       native_pass=qa$pass,native_reason=n1_message(qa$reasons),native=qa,calls=calls,
       reason=if(ok)"ok" else n1_message(names(checks)[!checks]),projected=qa$projected_gradient,
       native_joint=qa$joint_difference,native_obj=qa$objective_difference,
       switched=isTRUE(distance>=.001),gap=gap,distance=distance,w2_pass=w2,
       budget=FALSE,ambiguous=!returned || a$indeterminate || b$indeterminate,
       boundary=sum(abs(a$z-P$lo)<=1e-8 | abs(a$z-P$hi)<=1e-8),root=0L,lower_unverified=NA_real_)
}
n1_state <- function(v) {
  a <- v$point; b <- v$replay
  key <- function(u) if(length(u)) n1_hash(unname(u)) else NA_character_
  c(v[c("available","verified","native_pass","switched","budget","ambiguous","reason","native_reason",
        "reported","posterior","gap","distance","projected","native_joint","native_obj","boundary")],
    list(inner=a$inner,flat=a$flat,curvature=a$guard,indeterminate=a$indeterminate||b$indeterminate,
      z=n1_z(a$z),z_hash=key(a$z),u_hash=key(v$actual$u),proposal_hash=key(a$u),
      J=a$J,half_logdet=a$half,L=a$L,gradient=a$grad,eigen=a$eig,smallest=a$smallest,
      det_gap=a$det_gap,replay_J=b$J,replay_half=b$half,replay_grad=b$grad,
      replay_eigen=b$eig,replay_det_gap=b$det_gap))
}
n1_continuity <- function(C,P,a) {
  ns <- asNamespace("karst")
  if(!length(a$u)) return(list(continuity=FALSE,neighbor_failure=TRUE,derivative_flag=NA,
      branch_flag=NA,projected_half=NA_real_,projected_change=NA_real_,neighbor_distance=NA_real_))
  obj <- n1_tape(P)
  z <- a$z
  visits <- list()
  sample_point <- function(x) {
    r <- n1_eval(C,obj,x,a$u,TRUE)
    u <- if(!is.null(r)) unname(r$w[obj$env$random])
    back <- if(length(u)) n1_eval(C,obj,z,u,TRUE)
    dist <- if(!is.null(back)) n1_max(back$w[obj$env$random]-a$u) else NA_real_
    visits[[length(visits)+1L]] <<- list(x=x,L=n1_or(r$L,NA_real_),distance=dist,
                                     return_L=n1_or(back$L,NA_real_))
    n1_or(r$L,NA_real_)
  }
  g <- lapply(c(.001,.0005),function(step) {
    v <- ns$sparse_joint_fd_gradient(sample_point,z,P$lo,P$hi,step)
    ns$sparse_joint_projected_gradient(v,z,P$lo,P$hi)
  })
  gap <- n1_max(g[[1]]-g[[2]])
  dist <- vapply(visits,'[[',0,"distance")
  failed <- !all(is.finite(c(dist,unlist(g))))
  issue <- isTRUE(gap>.05) || xor(isTRUE(n1_max(g[[1]])<=.05),isTRUE(n1_max(g[[2]])<=.05))
  branch <- any(dist>=.001,na.rm=TRUE)
  list(continuity=!failed && !issue && !branch,neighbor_failure=failed,derivative_flag=issue,
       branch_flag=branch,projected_half=n1_max(g[[2]]),projected_change=gap,
       neighbor_distance=n1_max(dist),vectors=g,neighbors=visits)
}
# First representatives under the strict W2 distance, minimum J in input order.
n1_cluster <- function(ends) {
  ok <- vapply(ends,'[[',TRUE,"inner")
  label <- rep(NA_integer_,length(ends))
  first <- integer()
  for(i in which(ok)) {
    k <- 1L
    for(j in first) {
      if(n1_max(ends[[i]]$u-ends[[j]]$u)<.001) break
      k <- k+1L
    }
    if(k>length(first)) first <- c(first,i)
    label[i] <- k
  }
  ordered <- which(ok)
  ordered <- ordered[order(vapply(ends[ordered],'[[',0,"J"),ordered)]
  best <- n1_first(ordered)
  list(ok=ok,label=label,first=first,best=best,second=n1_first(ordered[label[ordered]!=label[best]]))
}
n1_judge <- function(v,which_roots=seq_along(v),P=NULL) {
  pool <- which_roots[vapply(v[which_roots],function(u)length(u$point$u)>0L && is.finite(u$point$L),TRUE)]
  distinct <- integer()
  while(length(pool)) {
    z <- v[[pool[1]]]$point$z
    g <- pool[vapply(v[pool],function(q)identical(q$point$z,z,num.eq=FALSE),TRUE)]
    good <- g[vapply(v[g],function(q)q$point$inner,TRUE)]
    if(length(good)) {
      j <- vapply(v[good],function(q)q$point$J,0)
      distinct <- c(distinct,good[which.min(j)])
    } else {
      L <- vapply(v[g],function(q)q$posterior,0)
      if(any(is.finite(L))) distinct <- c(distinct,g[which.min(ifelse(is.finite(L),L,Inf))])
    }
    pool <- setdiff(pool,g)
  }
  use <- sort(distinct[vapply(v[distinct],function(q)q$available,TRUE)])
  if(!length(use)) return(n1_missing("no eligible path"))
  ok <- vapply(v[use],'[[',TRUE,"verified")
  L <- vapply(v[use],'[[',0,"posterior")
  i <- use[order(!ok,L,use)[1L]]
  result <- v[[i]]
  result$lower_unverified <- n1_min(L[!ok])
  result$ambiguous <- result$ambiguous || isTRUE(result$lower_unverified<result$posterior) ||
    any(vapply(v[setdiff(which_roots,i)],function(q)!q$available || q$switched || (q$posterior-result$posterior<3 &&
       !is.null(P) && n1_max((mm_relative(P,q$actual$u)-mm_relative(P,result$actual$u))[
         rowSums(P$p$domain$y)>0 | P$tab$major])>.01),TRUE))
  result
}


n1_start_path <- function(P,k,m) {
  roots <- n1_roots(P)
  r <- roots[[k]]
  duplicate <- any(vapply(roots[seq_len(k-1L)],identical,TRUE,r))
  list(m=m,k=k,seed=r,duplicate=duplicate,step=.25,obj=n1_tape(P),best=NULL,second=NULL,
       trace=list(),totals=c(evals=0L,accepts=0L,rejected=0L,bad_value=0L,bad_curvature=0L,
         lost=0L,merged=0L,switches=0L,new_clusters=0L,failed_transport=0L,challenges=0L))
}
n1_advance <- function(C,P,path,cap) {
  obj <- path$obj
  current <- path$best
  secondary <- path$second
  totals <- path$totals
  logbook <- path$trace
  step <- path$step
  initial <- path$initial
  tracking <- path$m=="S3"
  first <- lapply(P$bank$starts[n1_order[1:4]],function(s)s$u)
  trial <- function(z) {
    n1_count(C,"points")
    root <- is.null(current)
    u <- if(root) path$seed$u else current$u
    starts <- if(is.null(secondary)) list(u) else list(u,secondary$u)
    run <- function(x) n1_search(C,obj,z,x,tracking,FALSE)
    ends <- lapply(starts,run)
    ok <- vapply(ends,'[[',TRUE,"inner")
    challenge <- tracking && (root || !any(ok) ||
      any(vapply(ends[ok],function(q)q$L<current$L-1e-10,TRUE)))
    if(challenge) ends <- c(ends,lapply(first,run))
    groups <- n1_cluster(ends)
    # S2 accepts finite, shifted-positive ordinary solutions without polishing.
    winner <- if(tracking) groups$best else 1L
    a <- if(is.na(winner)) n1_blank("no qualified mode",z) else ends[[winner]]
    test <- !tracking || challenge
    finite <- is.finite(a$L)
    valid <- test && finite && a$guard
    accepted <- valid && (root || a$L<current$L-1e-10)
    cl <- groups$label[seq_along(starts)]
    carriers <- unique(cl[!is.na(cl)])
    fail <- if(root || !tracking) 0L else sum(!ok)
    merge <- !root && tracking && length(cl)==2L && all(ok) && cl[1]==cl[2]
    switch <- tracking && !root && accepted && ok[1] && cl[1]!=groups$label[winner]
    extra <- if(challenge) length(setdiff(unique(na.omit(groups$label)),carriers)) else 0L
    d <- c(evals=1L,accepts=accepted,rejected=test && !valid,bad_value=test && !finite,
           bad_curvature=test && finite && !a$guard,lost=fail+as.integer(merge),
           merged=merge,switches=switch,new_clusters=extra,failed_transport=fail,challenges=challenge)
    totals <<- totals+d
    # The seed and last accepted carriers fully define subsequent starts.
    item <- list(z=z,step=step,origin=if(root)"root" else "carriers",challenged=challenge,
                 bank=if(challenge)n1_order[1:4],cluster=groups$label,winner=winner,
                 accepted=accepted,transitions=d,
                 ends=lapply(ends,function(b)b[setdiff(names(b),c("u","z"))]))
    if(!length(logbook)) initial <<- list(a=a,second=if(!is.na(groups$second)) ends[[groups$second]])
    if(accepted) {
      current <<- a
      secondary <<- if(tracking && !is.na(groups$second)) ends[[groups$second]] else NULL
      item$primary <- current$u
      item$secondary <- secondary$u
      item$runner_up <- groups$second
    }
    logbook[[length(logbook)+1L]] <<- item
    accepted
  }
  if(!length(logbook)) trial(path$seed$z)
  while(step>=.001 && totals[["evals"]]<cap) {
    improved <- FALSE
    for(i in seq_along(P$init_z)) for(direction in c(-1,1)) {
      z <- if(is.null(current)) path$seed$z else current$z
      change <- min(max(z[i]+direction*step,P$lo[i]),P$hi[i])
      if(change==z[i]) next
      z[i] <- change
      if(trial(z)) improved <- TRUE
    }
    if(!improved) step <- step/2
  }
  path$initial <- initial
  path$step <- step
  path$totals <- totals
  path$trace <- logbook
  path["best"] <- list(current)
  path["second"] <- list(secondary)
  path
}
n1_cap <- function(C,P,path) {
  a <- if(is.null(path$best)) n1_blank("no eligible endpoint") else n1_restore(n1_tape(P),path$best)
  v <- n1_verify(C,P,a)
  v$budget <- path$step>=.001
  v$root <- path$k
  v$totals <- path$totals
  v$start_z <- n1_z(path$seed$z)
  v$start_hash <- n1_hash(path$seed$u)
  v$duplicate <- path$duplicate
  v$max_logscale <- if(length(P$fit_z)&&length(a$u)) n1_max(a$z-P$fit_z) else NA_real_
  v$second <- path$second
  v$self_return <- v$lower_J <- NA
  if(path$m=="S3" && length(a$u)) {
    q <- n1_challenge(C,P,a,path$second,4L)
    v$self_return <- q$self
    v$lower_J <- q$lower
    v$ambiguous <- v$ambiguous || !q$self || q$lower || q$failed || q$material ||
      any(path$totals[c("failed_transport","switches")]>0)
    v$checkpoint <- q
  }
  v
}
n1_challenge <- function(C,P,a,second,dose,previous=NULL,extra=NULL,s1=FALSE) {
  starts <- if(s1) list() else list(list(type="primary",u=a$u))
  if(!is.null(second)) starts <- c(starts,list(list(type="secondary",u=second$u)))
  nc <- length(starts)
  b <- c(starts,P$bank$starts[n1_order[seq_len(min(dose,40L))]],extra)
  n0 <- length(previous$ends)
  stopifnot(length(b)==nc+dose,n0<length(b))
  obj <- n1_tape(P)
  ends <- c(previous$ends,lapply(b[seq.int(n0+1L,length(b))],function(s)
    n1_search(C,obj,a$z,s$u,verify=!s1)))
  g <- n1_cluster(ends)
  best <- g$best
  self <- g$ok[1] && n1_max(ends[[1]]$u-a$u)<.001
  failed <- !all(g$ok[seq_len(nc)])
  lower <- !is.na(best) && ends[[best]]$J-a$J< -.001
  distinct <- vapply(ends,function(z)z$inner && n1_max(z$u-a$u)>=.001,TRUE)
  cmp <- vapply(ends,function(z)z$inner && z$L-a$L<3,TRUE)
  bad <- vapply(ends,function(z) {
    if(!z$inner) return(FALSE)
    d <- abs(mm_relative(P,z$u)-mm_relative(P,a$u))
    any(d[rowSums(P$p$domain$y)>0 | P$tab$major]>.01)
  },TRUE)
  fresh <- which(seq_along(b)>n0 & g$ok & !g$label %in% g$label[seq_len(n0)] & distinct & cmp)
  changed <- !is.null(previous) && !identical(g$label[best],g$label[previous$g$best])
  more <- is.na(best) || changed || length(fresh)>0L ||
    abs(ends[[best]]$J-a$J)>.001 || isTRUE(bad[best])
  list(ends=ends,g=g,types=vapply(b,'[[',"","type"),hashes=vapply(b,function(z)n1_hash(z$u),""),
       dose=dose,nc=nc,self=self,lower=lower,failed=failed,distinct=distinct,cmp=cmp,
       fresh=fresh,changed=changed,more=more,material=any(bad & (cmp |
       vapply(ends,function(z)z$inner && z$J<a$J-.001,TRUE))))
}
n1_shift <- function(tab,P,a,b) {
  if(length(a$u)) tab$relative_fitness <- mm_relative(P,a$u)
  y <- if(length(a$u) && length(b$u)) mm_relative(P,b$u) else rep(NA_real_,nrow(tab))
  as.list(dw_delta(tab,y))
}
n1_path_row <- function(P,h,m,k,cap,v,prev,all,selected,short,ref) {
  if(is.null(v$totals)) return(n1_row("paths",list(h=h,strategy=m,root=k,cap=cap,
    picked=FALSE,picked_R=FALSE,reused=FALSE),n1_state(v)))
  a <- v$point
  prev_a <- prev$actual
  d <- if(length(prev_a$u) && length(v$actual$u)) n1_shift(P$tab,P,prev_a,v$actual)
  same <- length(a$u)>0L && any(vapply(all[-k],function(u)identical(a$z,u$point$z,num.eq=FALSE),TRUE))
  diff <- function(i,j) if(length(i)&&length(j)) i-j else NA_real_
  n1_row("paths",list(h=h,strategy=m,root=k,cap=cap),as.list(v$totals),
    list(overshoot=max(0L,v$totals[["evals"]]-cap),search_code=as.integer(v$budget),duplicate=v$duplicate,
      reused=!is.null(prev)&&!prev$budget,w2_pass=v$w2_pass,self_return=v$self_return,
      lower_J=v$lower_J,picked=k==selected$root,picked_R=k==short$root,coincident=same,
      start_z=v$start_z,start_hash=v$start_hash,max_logscale=v$max_logscale,
      delta_J=diff(a$J,ref$J),delta_L=diff(a$L,ref$L),delta_half=diff(a$half,ref$half),
      delta_smallest=diff(a$smallest,ref$smallest),change_L=diff(v$posterior,prev$posterior),
      change_z=if(length(prev_a$z)&&length(v$actual$z)) n1_max(v$actual$z-prev_a$z) else NA_real_,
      obs_max_abs=n1_or(d$obs_max_abs,NA_real_),maj_max_abs=n1_or(d$maj_max_abs,NA_real_)),
      if(length(d)) n1_risk(d) else list(),n1_state(v))
}


# Reconstruct R1's conditional covariance at the *actual* chosen mode. A second
# tape assembles expected information at that same point with the free-scale map.
n1_err <- function(x,y) {
  stopifnot(length(x)==length(y),length(x)>0L)
  if(any(!is.finite(c(x,y)))) return(Inf)
  max(abs(x-y)/(1+abs(y)))
}
n1_cov <- function(fit,P,v,control,original) {
  ns <- asNamespace("karst")
  a <- v$actual
  p <- P$p
  f <- fit
  f$settings <- P$settings
  f$posterior <- ns$sparse_joint_fill_latent(p$parameters,p$map,a$u,P$names,p$random)
  log_scale <- p$parameters$log_scale
  log_scale[P$free] <- a$z
  f$posterior$log_scale <- log_scale
  f$diagnostics$posterior_objective <- a$L
  f$diagnostics$history <- P$settings$history
  f$summary$log_birth_mean <- f$posterior$g
  f$trend$coefficients <- f$posterior$coef
  f$trend$scales[] <- exp(log_scale)
  rb <- ns$sparse_joint_rebuild(f)
  s <- rb$solver
  gi <- P$g_index
  bi <- which(P$names=="coef")
  n <- length(gi)
  m <- length(a$u)
  stopifnot(isTRUE(s$stored),identical(s$names,P$names),identical(s$mode,a$u),
            identical(rb$problem$domain$labels,fit$summary$karyotype),
            identical(p$tmb_data,rb$tmb_data),n==nrow(f$summary))
  vg <- s$variance(gi)
  Vbb <- ns$sparse_joint_coef_covariance(s)
  absfit <- P$self*exp(a$u[gi])
  rel <- ns$sparse_joint_relative(s,gi,absfit,sqrt(vg),ifelse(f$summary$major,p$total,0))
  obs <- rowSums(p$used)>0
  cal <- P$settings$calibration
  sd <- ns$sparse_joint_calibrate(rel$sd,rel$mean,f$summary$shell,P$settings$birth_rate,cal,obs)
  t <- n1_tape(P)
  w <- t$env$par
  w[t$env$random] <- a$u
  w[-t$env$random] <- a$z
  report <- t$report(w)
  expected <- p$tmb_data
  X <- expected$design
  expected$y0 <- exp(a$u[P$names=="zeta"])
  expected$y1 <- exp(as.numeric(report$log_intensity1))
  expected$balance_offset <- as.numeric(report$balance_residual)
  index <- which(expected$residual_scale_mode>=3L)
  if(length(index)) {
    q <- report$ol1d_stat[index,1]
    stopifnot(!control,all(is.finite(q)),all(q>0),identical(q,s$ol1d$stat[index,1]))
    expected$residual_scale_mode[index] <- 1L
    expected$residual_scale_value[index] <- 1/sqrt(q)
  }
  t2 <- TMB::MakeADFun(expected,p$parameters,map=p$map,random=p$random,DLL="karst",
                        silent=TRUE,inner.control=P$settings$inner_control)
  stopifnot(identical(t2$env$random,t$env$random),identical(names(t2$env$par),names(w)))
  H <- d2dx_detach(t2$env$spHess(w,random=TRUE))
  A <- n1_chol(H)
  if(is.null(A)) return(list(valid=FALSE,reason="expected information not positive definite"))
  solve_error <- 0
  solve_full <- function(rhs) {
    x <- as.matrix(Matrix::solve(A,rhs))
    stopifnot(identical(dim(x),dim(rhs)))
    solve_error <<- max(solve_error,n1_err(as.matrix(H%*%x),rhs))
    x
  }
  B <- matrix(0,m,length(bi))
  B[cbind(bi,seq_along(bi))] <- 1
  coeff <- solve_full(B)
  b <- coeff[bi,,drop=FALSE]
  x <- matrix(0,m,1L)
  x[gi,1] <- P$weight*absfit
  vx <- as.numeric(solve_full(x))
  ref <- sum(x*vx)
  vgg <- vrel <- d2 <- numeric(n)
  for(ii in split(seq_len(n),ceiling(seq_len(n)/128))) {
    G <- matrix(0,m,length(ii))
    ix <- cbind(gi[ii],seq_along(ii))
    G[ix] <- 1
    vgg[ii] <- solve_full(G)[ix]
    G[ix] <- absfit[ii]
    D <- G-as.numeric(x)
    vrel[ii] <- colSums(D*solve_full(D))
    if(control) {
      G[ix] <- 1
      G[bi,] <- -t(X[ii,,drop=FALSE])
      d2[ii] <- colSums(G*solve_full(G))
    }
  }
  err <- list(g_error=n1_err(vg,vgg),coef_error=n1_err(Vbb,b),relative_error=n1_err(rel$mean,mm_relative(P,a$u)),
    sd_model_error=n1_err(rel$sd,sqrt(pmax(0,vrel))),
    reference_error=max(n1_err(rel$covariance,vx),n1_err(rel$reference$variance,ref),
                         n1_err(rel$reference$coef_covariance,vx[bi]),n1_err(rel$reference$fitness,sum(x))),
    solve_error=solve_error,original_error=NA_real_,residual_error=NA_real_,variance_error=NA_real_,screen_error=NA_real_)
  deficit <- ifelse(obs,cal[["deficit"]],n1_or(cal[["deficit_unobserved"]],cal[["deficit"]]))
  direct <- sqrt(pmax(0,vrel)+(deficit*mm_relative(P,a$u))^2+
                   (cal[["floor"]]*P$settings$birth_rate*(1+f$summary$shell))^2)
  err$sd_error <- n1_err(sd,direct)
  s0 <- fit$summary
  if(original) {
    err$original_error <- max(n1_err(vg,s0$log_birth_sd^2),n1_err(Vbb,fit$trend$covariance),
       n1_err(rel$mean,s0$relative_fitness),n1_err(rel$sd,s0$relative_sd_model),n1_err(sd,s0$relative_sd),
       n1_err(rel$reference$variance,fit$trend$reference$variance),
       n1_err(rel$reference$coef_covariance,fit$trend$reference$coef_covariance))
  }
  err$solve_error <- max(solve_error,n1_err(s$expected,cbind(expected$y0,expected$y1)))
  screen <- NULL
  M <- NA_real_
  argmax <- NA_integer_
  issue <- character()
  if(control) {
    screen <- d2p_screen(f)
    if(original) stopifnot(identical(d2p_screen(fit),screen))
    residual <- a$u[gi]-as.numeric(X%*%a$u[bi])
    variance <- vgg+rowSums((X%*%b)*X)-2*rowSums(coeff[gi,,drop=FALSE]*X)
    err$variance_error <- n1_err(variance,d2)
    if(!screen$ok) issue <- screen$reason
    else if(!all(is.finite(c(d2,variance))) || any(d2<=0 | variance<=0)) issue <- "invalid residual variance"
    else {
      stopifnot(identical(screen$states$karyotype,s0$karyotype))
      Z <- abs(residual)/sqrt(d2)
      alt <- abs(residual)/sqrt(variance)
      M <- screen$M
      argmax <- which.max(screen$states$Z)
      err$residual_error <- n1_err(screen$states$e,residual)
      err$screen_error <- max(n1_err(screen$states$variance,d2),n1_err(screen$states$Z,Z),n1_err(M,max(Z)),
                              n1_err(alt,Z),n1_err(M,max(alt)))
    }
  }
  checked <- setdiff(names(err),c(if(!original)"original_error",if(!control)c("residual_error","screen_error","variance_error")))
  failures <- vapply(err[checked],function(x)!isTRUE(x<=1e-7),TRUE)
  issue <- c(issue,names(failures)[failures])
  field <- c(err,list(M=M,argmax=argmax,reference_state=which.max(rowSums(p$domain$y)),
         delta_sd=n1_max(sd-s0$relative_sd),delta_model=n1_max(rel$sd-s0$relative_sd_model),
         delta_g=n1_max(vg-s0$log_birth_sd^2),delta_coef=n1_max(Vbb-fit$trend$covariance),
         delta_reference=ref-fit$trend$reference$variance))
  list(valid=!length(issue),reason=if(length(issue))n1_message(issue) else "ok",field=field,
       sd=sd,model=rel$sd,vg=vg,coef=Vbb,reference=rel$reference,screen=screen)
}
n1_cov_safe <- function(...) tryCatch(n1_cov(...),error=function(e) {
  msg <- conditionMessage(e)
  if(inherits(e,c("kn_sealed_split_read","kn_sealed_read")) ||
     grepl("memory|allocat|dimension|index|subscript|guard|sealed",msg,ignore.case=TRUE) ||
     !grepl("not positive.definite|factorization failed|computationally singular",msg,ignore.case=TRUE)) stop(e)
  list(valid=FALSE,reason=n1_message(msg))
})


# Each prefix lists all its starts, plus a summary at slot zero. No start is rerun to print a row.
# At reestimated scales the difference baseline is always that frozen incumbent.
n1_fixed <- function(P,h,target,k,cap,a,q,unresolved=FALSE) {
  if(is.null(q)) return(n1_row("fixed",list(h=h,target=target,root=k,cap=cap,prefix=4L,slot=0L,
     status="no incumbent",unresolved=TRUE,qualified=FALSE)))
  g <- q$g
  win <- g$best
  status <- if(is.na(win)) "no qualified winner" else "ok"
  slots <- 0:length(q$ends)
  other <- which(g$ok)
  reverse <- !is.na(win) && any(vapply(q$ends[other],function(z)z$L<q$ends[[win]]$L,TRUE))
  rows <- lapply(slots,function(slot) {
    i <- if(slot==0L) win else slot
    b <- if(is.na(i)) n1_blank(status) else q$ends[[i]]
    d <- n1_shift(P$S$fit$summary,P,a,b)
    n1_row("fixed",list(h=h,target=target,root=k,cap=cap,prefix=q$dose,slot=slot,winner=win,
       n_ok=sum(g$ok),n_failed=sum(!g$ok),n_clusters=length(g$first),
       self_return=q$self,lower_J=if(slot==0L)q$lower else b$inner && b$J<a$J-.001,
       comparable=isTRUE(q$cmp[i]),distinct=isTRUE(q$distinct[i]),late=if(slot==0L)
         q$dose>=40L && (q$changed || length(q$fresh)>0L) else i %in% q$fresh && q$dose>=40L,
       extra=q$dose>40L,unresolved=unresolved || is.na(win) || !q$self || q$failed || q$lower || q$material,
       discordant=reverse,status=if(slot==0L)status else b$reason,start_hash=q$hashes[i],J=b$J,L=b$L,
       half_logdet=b$half,det_gap=b$det_gap,smallest=b$smallest,delta_half=b$half-a$half,
       delta_smallest=b$smallest-a$smallest,test="inner",attempt=i,kind=q$types[i],
       qualified=b$inner,cluster=g$label[i],stored_J=a$J,stored_L=a$L,stored_grad=a$grad,stored_eig=a$eig,
       inner_grad=b$grad,inner_eig=b$eig,max_latent=if(length(b$u))n1_max(b$u-a$u) else NA_real_,
       delta_L=b$L-a$L,delta_J=b$J-a$J,max_logscale=0,recheck="fixed scales",evals=b$runs),
       d,n1_risk(d))
  })
  do.call(rbind,rows)
}
n1_w2_records <- function(C,P,h,paths) {
  S <- P$S
  a <- n1_point(S$objective,P$fit_z,S$stored,S$posterior_objective)
  # Original W2 order and fixed tape, never consume a stale last.par on failure.
  inside <- lapply(P$bank$starts,function(s)n1_search(C,S$objective,P$fit_z,s$u,fixed=TRUE))
  g <- n1_cluster(inside)
  rows <- lapply(1:42,function(slot) {
    inner <- slot<=40L
    i <- if(inner)slot else slot-40L
    if(inner) {
      b <- inside[[i]]
      pass <- g$ok[i]; kind <- P$bank$starts[[i]]$type
      ext <- list(cluster=g$label[i],max_logscale=0,recheck="fixed scales",evals=b$runs,
                  delta_J=b$J-a$J,start_hash=n1_hash(P$bank$starts[[i]]$u))
    } else {
      v <- paths[[i]]
      b <- v$replay
      pass <- v$w2_pass; kind <- c("warm","initial")[i]
      ext <- c(list(outer_grad=v$projected,max_logscale=v$max_logscale,
                 recheck=if(!length(v$point$u))"no eligible endpoint" else if(!length(b$u))
                   "nonfinite replay" else v$native_reason,search_code=as.integer(v$budget),
                 refit_gap=v$gap,return_gap=v$distance,start_hash=v$start_hash),
               as.list(v$totals[c("evals","rejected","bad_value","bad_curvature")]))
    }
    d <- n1_shift(S$fit$summary,P,a,b)
    n1_row("fixed",list(h=h,target="W2",root=if(inner)0L else i,cap=if(inner)0L else 150L,
      prefix=40L,slot=slot,status=if(pass)"ok" else "not qualified",test=if(inner)"inner" else "outer",
      attempt=i,kind=kind,qualified=pass,stored_J=a$J,stored_L=a$L,stored_grad=a$grad,stored_eig=a$eig,
      inner_grad=b$grad,inner_eig=b$eig,max_latent=if(length(b$u))n1_max(b$u-a$u) else NA_real_,
      delta_L=b$L-a$L,J=b$J,L=b$L,half_logdet=b$half,det_gap=b$det_gap,smallest=b$smallest,
      delta_half=b$half-a$half,delta_smallest=b$smallest-a$smallest),ext,d,n1_risk(d))
  })
  list(table=do.call(rbind,rows),ends=inside)
}
n1_extra <- function(P,h,seed) {
  extra <- km_seed(paste("karst_next","OL1d","N1","extra",seed,h,sep="|"))
  set.seed(extra)
  draw <- P$S$rb$solver$draw
  z <- cbind(draw(4L),3*draw(4L))
  list(seed=extra,starts=lapply(1:8,function(i)list(type=if(i<=4L)"extra_x1" else "extra_x3",
                                                   u=P$S$u0+z[,i])))
}
n1_extend <- function(C,P,h,target,k,cap,a,second,q,s1=FALSE,include=TRUE) {
  tab <- list()
  if(include) tab[[1L]] <- n1_fixed(P,h,target,k,cap,a,q)
  if(!is.null(q)) {
    for(dose in c(8L,16L,40L,48L)) {
      if(dose==48L && !q$more) break
      extra <- NULL
      if(dose==48L) {
        if(is.null(C$extra[[h]])) C$extra[[h]] <- n1_extra(P,h,C$seed)
        extra <- C$extra[[h]]$starts
      }
      q <- n1_challenge(C,P,a,second,dose,q,extra,s1)
      tab[[length(tab)+1L]] <- n1_fixed(P,h,target,k,cap,a,q,
                                         dose>=40L && q$more)
    }
  }
  list(rows=do.call(rbind,tab),trace=q)
}


n1_trigger <- function(P,a,b,q,warn) {
  d <- n1_shift(P$tab,P,a$actual,b$actual)
  risk <- n1_risk(d)
  tests <- c(warn=warn,S0=!a$verified,S1=!b$verified,start=!all(q$g$ok),
      cluster=length(q$g$first)>1L,J=q$lower,movement=isTRUE(risk$material),rank=isTRUE(risk$rank_flag))
  names(tests)[tests]
}
n1_compares <- function() {
  out <- list()
  for(scope in c("fixed","full")) for(b in if(scope=="full") c("S0","S3","self") else "S0")
    for(m in setdiff(n1_methods,b)) out[[length(out)+1L]] <- list(baseline=b,comparison=m,scope=scope)
  out
}
n1_contrasts <- function(P,choices) {
  nested <- lapply(n1_compares(),function(id) {
    a <- if(id$baseline=="self") choices[[id$comparison]]$fixed else choices[[id$baseline]][[id$scope]]
    b <- choices[[id$comparison]][[id$scope]]
    ok <- a$available && b$available
    d <- n1_shift(P$tab,P,a$actual,if(ok)b$actual else NULL)
    do.call(rbind,lapply(n1_groups,function(k) {
      prefix <- paste0(k,"_")
      z <- d[startsWith(names(d),prefix)]
      names(z) <- substring(names(z),nchar(prefix)+1L)
      n1_row("contrasts",id,list(group=k,available=ok,verified=a$verified&&b$verified,
         delta_L=if(ok)b$posterior-a$posterior else NA_real_,
         scale_distance=if(ok)n1_max(b$actual$z-a$actual$z) else NA_real_,
         material=isTRUE(z$max_abs>.01) || isTRUE(z$flips>0),rank_flag=isTRUE(z$rho<.99)),z)
    }))
  })
  do.call(rbind,nested)
}
n1_capset <- function(C,P,h,m,cap,prior,history_a,trigger) {
  reach <- vector("list",4L)
  chain <- prior$chain
  v <- prior$paths
  if(is.null(chain)) chain <- vector("list",4L)
  for(k in 1:4) {
    charge <- if(cap==150L)c(m,if(m=="S3" && trigger && k<3L)"R") else character()
    run <- function() {
      a <- if(cap==150L) n1_start_path(P,k,m) else chain[[k]]
      n1_advance(C,P,a,cap)
    }
    if(!length(P$fit_z) && (m=="S3" || k==1L)) {
      reach[[k]] <- n1_time(C,"path",m,h,n1_missing("S0 missing"),k,cap,charge=charge,reason="S0 missing")
    } else if(cap>150L && !v[[k]]$budget) {
      reach[[k]] <- n1_time(C,"path",m,h,v[[k]],k,cap,reuse=1L,reason="terminated")
    } else {
      chain[[k]] <- n1_time(C,"path",m,h,run(),k,cap,charge=charge)
      reach[[k]] <- n1_time(C,"verify",m,h,n1_cap(C,P,chain[[k]]),k,cap,charge=charge)
    }
  }
  selected <- n1_judge(reach,P=P)
  short <- if(m=="S3" && cap==150L && trigger) n1_judge(reach,1:2,P) else n1_missing("not applied")
  frame <- do.call(rbind,lapply(1:4,function(k)n1_path_row(P,h,m,k,cap,reach[[k]],v[[k]],
                                              reach,selected,short,history_a)))
  list(chain=chain,paths=reach,selected=selected,short=short,rows=frame)
}
n1_selection <- function(C,repro,methods,problems,trigger) {
  ns <- asNamespace("karst")
  history <- choices <- continuity <- output <- list()
  p <- repro$profile
  for(m in n1_methods) {
    v <- methods[[m]]
    ok <- vapply(v,'[[',TRUE,"available")
    checks <- vapply(v,'[[',TRUE,"verified")
    code <- if(m=="S0" || (m=="R" && !length(trigger))) p$convergence else ifelse(ok,as.integer(!checks),NA_integer_)
    post <- vapply(v,'[[',0,"posterior")
    choose <- function(i) ns$sparse_joint_choose_candidate(ifelse(i,post,NA_real_),code)
    pick <- c(fixed=repro$chosen,full=choose(ok),qualified=choose(ok & checks))
    if(m=="S0") stopifnot(pick[["full"]]==repro$chosen)
    for(h in seq_along(v)) {
      fit <- repro$fits[[h]]
      native <- if(!is.null(fit)) {
        d <- fit$diagnostics
        o <- d$optimisation
        list(posterior_gap=d$posterior_objective-d$objective,native_joint_diff=o$joint_difference,
          native_obj_diff=o$objective_difference,native_grad=o$projected_gradient,native_eig=o$min_eigen,
          posterior_restart=n1_or(d$posterior_restart,NA_real_),stage_native=o$stage,port_code=o$nlminb_convergence,
          port_message=n1_message(o$nlminb_message),reason_native=n1_message(o$reasons))
      } else list(reason_native="inner failure")
      history[[length(history)+1L]] <- n1_row("history",list(h=h,strategy=m,root=v[[h]]$root,history=p$history[h],
         profile_reported=p$objective[h],profile_posterior=p$posterior_objective[h],profile_code=p$convergence[h],
         inner_failure=is.null(fit),s0_same=TRUE,profile_same=TRUE,chosen=isTRUE(pick[["full"]]==h),
         qualified_chosen=isTRUE(pick[["qualified"]]==h),eligible=ok[h],convergence=code[h],
         lower_unverified=v[[h]]$lower_unverified),native,n1_state(v[[h]]))
    }
    for(scope in c("full","fixed","qualified")) {
      h <- pick[[scope]]
      b <- if(is.na(h)) n1_missing("no eligible history") else v[[h]]
      key <- paste(m,h)
      if(is.null(continuity[[key]])) continuity[[key]] <- n1_time(C,"continuity",m,h,
          n1_continuity(C,if(!is.na(h)) problems[[h]],b$actual),b$root,
          charge=if(scope=="full")m else character())
      diag <- continuity[[key]]
      b$ambiguous <- b$ambiguous || !diag$continuity
      b$h <- h
      output[[m]][[scope]] <- b
      choices[[length(choices)+1L]] <- n1_row("choices",list(h=h,strategy=m,root=b$root,scope=scope,
        history=p$history[h],complete=all(ok) && !any(vapply(repro$fits,is.null,TRUE)),trigger=length(trigger)>0L,trigger_reason=n1_message(trigger),
        history_changed=h!=repro$chosen,lower_unverified=b$lower_unverified),diag[1:7],n1_state(b))
    }
  }
  list(history=do.call(rbind,history),choices=do.call(rbind,choices),values=output,continuity=continuity)
}

# Reconstruct the comparison ledger exclusively from frozen selections.
# A zero root means no path was available, or a non-path method. History
# comparisons use cap zero. Cap comparisons follow the winner between caps.
n1_comp_links <- function(history,paths,choices) {
  pair <- function(a,r,scope,selected) {
    stopifnot(nrow(a)==nrow(r),all(a$strategy==r$strategy))
    missing <- !a$available | !r$available
    same_h <- !is.na(r$h) & a$h==r$h
    same_z <- same_h & !is.na(a$z_hash) & !is.na(r$z_hash) & a$z_hash==r$z_hash
    stopifnot(!anyNA(same_z),all(a$z[same_z]==r$z[same_z]))
    dJ <- ifelse(same_z & is.finite(a$J) & is.finite(r$J),a$J-r$J,NA_real_)
    dL <- ifelse(missing,NA_real_,a$posterior-r$posterior)
    data.frame(h=a$h,strategy=a$strategy,root=a$root,scope=scope,cap=n1_or(a$cap,0L),
      ref_h=r$h,ref_root=r$root,ref_cap=n1_or(r$cap,0L),selected=selected,
      available=a$available,ref_available=r$available,verified=a$verified,ref_verified=r$verified,
      switched=a$switched,ref_switched=r$switched,missing=missing,same_z=same_z,
      lower_J=is.finite(dJ)&dJ< -.001,comparable=!missing&dL<3,delta_L=dL,delta_J=dJ)
  }
  full <- choices[choices$scope=="full",]
  rows <- list(pair(history,full[match(history$strategy,full$strategy),],"history",history$chosen))
  winner <- function(a,cap,restricted=FALSE) {
    pool <- paths[if(restricted) paths$picked_R else paths$picked,]
    key <- function(h,m,b) paste(h,m,b)
    j <- match(key(a$h,a$strategy,cap),key(pool$h,pool$strategy,pool$cap))
    r <- pool[j,]
    r$h <- a$h; r$strategy <- a$strategy; r$cap <- cap
    r$root[is.na(j)] <- 0L
    for(k in c("available","verified","switched")) r[[k]][is.na(j)] <- FALSE
    r
  }
  rows[[2L]] <- pair(paths,winner(paths,paths$cap),"root",paths$picked)
  if(isTRUE(full$trigger[1L])) {
    short <- paths[paths$strategy=="S3" & paths$cap==150L & paths$root<=2L,]
    ref <- winner(short,short$cap,TRUE)
    short$strategy <- ref$strategy <- "R"
    rows[[3L]] <- pair(short,ref,"root",short$picked_R)
  }
  later <- paths[paths$cap>150L & paths$root==1L,]
  if(nrow(later)) rows[[length(rows)+1L]] <- pair(winner(later,later$cap),
      winner(later,later$cap %/% 2L),"cap",FALSE)
  d <- do.call(rbind,rows)
  rownames(d) <- NULL
  d
}
n1_comp_flags <- function(d) {
  d$material <- !d$missing & (d$obs_max_abs>.01 | d$maj_max_abs>.01 | d$obs_flips>0L | d$maj_flips>0L)
  d$rank_flag <- !d$missing & ((is.finite(d$obs_rho)&d$obs_rho<.99) |
                             (is.finite(d$maj_rho)&d$maj_rho<.99))
  d$material_rival <- !d$selected & (d$comparable | d$lower_J) & d$material
  d$ambiguous <- d$missing | d$switched | d$ref_switched | !d$ref_verified |
    d$material_rival | d$lower_J | (!d$verified & d$comparable)
  d[names(n1_types$competitors)]
}
n1_competitors <- function(P,history,paths,choices,methods,caps) {
  d <- n1_comp_links(history,paths,choices)
  d$obs_max_abs <- d$maj_max_abs <- d$obs_rho <- d$maj_rho <- NA_real_
  d$obs_flips <- d$maj_flips <- NA_integer_
  for(i in which(!d$missing)) {
    m <- d$strategy[i]
    find <- function(h,k,cap) {
      if(cap==0L) methods[[m]][[h]] else caps[[paste(h,if(m=="R")"S3" else m,cap)]][[k]]
    }
    a <- find(d$h[i],d$root[i],d$cap[i])
    r <- find(d$ref_h[i],d$ref_root[i],d$ref_cap[i])
    stopifnot(a$available,r$available,a$root==d$root[i],r$root==d$ref_root[i],
      d$same_z[i]==(d$h[i]==d$ref_h[i] && identical(a$point$z,r$point$z,num.eq=FALSE)),
      identical(a$actual$L-r$actual$L,d$delta_L[i]))
    x <- mm_relative(P[[d$ref_h[i]]],r$actual$u)
    y <- mm_relative(P[[d$h[i]]],a$actual$u)
    stopifnot(length(x)==length(y),all(is.finite(c(x,y))))
    z <- P[[d$h[i]]]
    for(group in c("obs","maj")) {
      j <- if(group=="obs")rowSums(z$p$domain$y)>0 else z$tab$major
      delta <- y[j]-x[j]
      stopifnot(length(delta)>0L)
      d[[paste0(group,"_max_abs")]][i] <- n1_max(delta)
      d[[paste0(group,"_flips")]][i] <- sum(x[j]*y[j]<0 & abs(delta)>.01)
      if(diff(range(x[j]))>0 && diff(range(y[j]))>0)
        d[[paste0(group,"_rho")]][i] <- stats::cor(x[j],y[j],method="spearman")
    }
  }
  n1_comp_flags(d)
}
n1_comp_check <- function(r,h,p,y,d) {
  expected <- n1_comp_links(h,p,y)
  fields <- names(expected)
  stopifnot(!anyDuplicated(r[c("strategy","scope","h","root","cap")]),
            identical(r[fields],expected,num.eq=FALSE,single.NA=FALSE),
            identical(n1_comp_flags(r),r),all(r$ambiguous[r$missing|r$switched|r$ref_switched]),
            all(is.finite(r$delta_L)==!r$missing),all(is.na(r$delta_J[!r$same_z])))
  for(g in c("obs","maj")) {
    counts <- unique(d$n[d$group==g])
    stopifnot(length(counts)==1L,counts>0L)
    delta <- r[[paste0(g,"_max_abs")]]
    flips <- r[[paste0(g,"_flips")]]
    rho <- r[[paste0(g,"_rho")]]
    ok <- !r$missing
    stopifnot(identical(is.na(delta),r$missing),identical(is.na(flips),r$missing),
      all(is.finite(delta[ok])),all(delta[ok]>=0),all(flips[ok]>=0L & flips[ok]<=counts),
      all(delta[ok & flips>0L]>.01),all(is.na(rho[!ok])),!any(is.nan(rho)),
      all(abs(rho)<=1+1e-12,na.rm=TRUE),all(delta[r$selected]==0),
      all(is.na(rho[r$selected]) | abs(rho[r$selected]-1)<1e-12))
    if(counts==1L) stopifnot(all(is.na(rho)))
  }
  invisible(TRUE)
}

n1_work <- function(C,trigger) {
  w <- do.call(rbind,lapply(C$work,function(z)n1_row("work",z)))
  if(trigger) {
    i <- w$phase=="bank" & !grepl("R",w$charge)
    w$charge[i] <- paste0(w$charge[i],",R")
  }
  overhead <- pmax(n1_clock()-C$begin-c(cpu=sum(w$cpu),elapsed=sum(w$elapsed)),0)
  w <- rbind(w,n1_row("work",list(strategy="all",phase="overhead",reason="tables and dispatch",charge="",
      root=0L,h=0L,cap=0L,dose=0L,points=0L,inner=0L,verification=0L,reuse=0L),
      as.list(overhead)))
  total <- function(i,m,phase) n1_row("work",list(strategy=m,h=0L,root=0L,phase=phase,cap=0L,dose=0L,
     charge="",reason="sum"),as.list(colSums(w[i,c("points","inner","verification","reuse","cpu","elapsed")])))
  totals <- lapply(n1_methods,function(m) total(vapply(strsplit(w$charge,",",fixed=TRUE),function(k)m%in%k,TRUE),m,"total"))
  do.call(rbind,c(list(w),totals,list(total(!nzchar(w$charge),"all","diagnostic"),total(rep(TRUE,nrow(w)),"all","physical"))))
}


n1_run <- function(fit,seed,anchor,index) {
  stopifnot(kn_split_guard_active(),is.logical(anchor),length(anchor)==1L,!is.na(anchor),
    length(seed)==1L,is.integer(seed),is.finite(seed),seed>=0L,length(index)==1L,index%in%1:372,
    !isTRUE(getOption("karst.choose_accepted")),!isTRUE(getOption("karst.convergence_restarts")),
    ncol(fit$data$counts)==2L)
  C <- new.env(parent=emptyenv())
  C$begin <- n1_clock()
  C$count <- c(points=0L,inner=0L,verification=0L)
  C$work <- list()
  C$seed <- seed
  repro <- n1_time(C,"native","S0",0L,n1_s0(fit,C),charge=n1_methods)
  origin <- repro$chosen
  H <- seq_along(repro$fits)
  C$extra <- vector("list",length(H))
  control <- is.null(fit$settings[["ol1d"]])
  methods <- setNames(lapply(n1_methods,function(k)vector("list",length(H))),n1_methods)
  P <- common <- bank <- vector("list",length(H))
  fixed <- paths <- traces <- checkpoints <- dose <- list()
  for(h in H) {
    scalar <- repro$fits[[h]]
    policy <- if(h==origin) "R" else character()
    P[[h]] <- n1_time(C,"bank","S1",h,n1_problem(fit,scalar,repro$profile$history[h],seed),
                      dose=40L,charge=c("S1","S3",policy),reason=if(is.null(scalar))"no fitted bank" else "ok")
    z <- P[[h]]
    bank[[h]] <- list(bank=z$bank,settings=z$settings,problem_hash=n1_hash(z$p),
                      order=n1_order,seed=seed,init_u=z$init_u,init_z=z$init_z,
                      labels=z$p$domain$labels,names=z$names,bounds=list(z$lo,z$hi))
    if(is.null(scalar)) {
      methods$S0[[h]] <- methods$S1[[h]] <- n1_missing("S0 inner failure")
    } else {
      a <- n1_point(z$S$objective,z$fit_z,z$S$stored,z$S$posterior_objective)
      s0 <- n1_time(C,"verify","S0",h,n1_verify(C,z,a,scalar$diagnostics),charge=if(h==origin)c("S0",policy) else character())
      s0$budget <- isTRUE(scalar$diagnostics$optimisation$nlminb_convergence==1L) &&
        grepl("limit",scalar$diagnostics$optimisation$nlminb_message,ignore.case=TRUE)
      methods$S0[[h]] <- s0
      q <- n1_time(C,"inner","S1",h,n1_challenge(C,z,a,NULL,4L,s1=TRUE),dose=4L,charge=c("S1",policy))
      common[[h]] <- q
      if(is.na(q$g$best)) s1 <- n1_missing("no qualified fixed winner")
      else s1 <- n1_time(C,"verify","S1",h,n1_verify(C,z,q$ends[[q$g$best]]),charge=c("S1",policy))
      s1$budget <- s0$budget
      s1$ambiguous <- s1$ambiguous || q$material || !all(q$g$ok) || length(q$g$first)>1L
      methods$S1[[h]] <- s1
    }
    fixed[[length(fixed)+1L]] <- n1_fixed(z,h,"S1",0L,0L,methods$S0[[h]]$point,common[[h]])
  }
  trigger <- n1_trigger(P[[origin]],methods$S0[[origin]],methods$S1[[origin]],common[[origin]],fit$diagnostics$convergence==1)
  live <- list()
  save_cap <- function(a,h,m,cap) {
    key <- paste(h,m,cap)
    checkpoints[[key]] <<- a$paths
    paths[[key]] <<- a$rows
    traces[[paste(h,m)]] <<- lapply(a$chain,function(p)p$trace)
  }
  for(h in H) for(m in c("S2","S3")) {
    x <- n1_capset(C,P[[h]],h,m,150L,NULL,methods$S0[[h]]$point,length(trigger)>0L)
    methods[[m]][[h]] <- x$selected
    if(m=="S3") methods$R[[h]] <- if(length(trigger)) x$short else methods$S0[[h]]
    save_cap(x,h,m,150L)
    if(h==origin) live[[m]] <- x
  }
  # All common decisions are frozen before any later cap or additional draw.
  dec <- n1_selection(C,repro,methods,P,trigger)
  uncertainty <- cov <- list()
  for(m in n1_methods) {
    b <- dec$values[[m]]$full
    u <- if(!b$available) list(valid=FALSE,reason=b$reason) else n1_time(C,"uncertainty",m,b$h,
      n1_cov_safe(fit,P[[b$h]],b,control,m=="S0"),root=b$root,charge=m)
    cov[[m]] <- u
    ref <- cov[["S0"]]$field
    present <- control && n1_is(u$field$M) && n1_is(ref$M)
    uncertainty[[m]] <- n1_row("uncertainty",list(h=b$h,strategy=m,root=b$root,control=control,
       valid=u$valid,reason=u$reason,changed=if(present)u$field$argmax!=ref$argmax else NA,
       delta_M=if(present)u$field$M-ref$M else NA_real_),u$field)
  }
  contrasts <- n1_contrasts(P[[origin]],dec$values)
  diagnostic <- function(h,target,k,cap,a,b,q,s1=FALSE,include=TRUE) {
    key <- paste(h,target,k,cap)
    r <- n1_time(C,"dose",if(s1)"S1" else "S3",h,
        n1_extend(C,P[[h]],h,target,k,cap,a,b,q,s1,include),k,cap,dose=40L,
        reuse=as.integer(!is.null(q)),reason=if(is.null(q))"no incumbent" else target)
    fixed[[key]] <<- r$rows
    dose[key] <<- list(r$trace)
  }
  diagnostic(origin,"S1",0L,0L,methods$S0[[origin]]$point,NULL,common[[origin]],TRUE,FALSE)
  b <- dec$values$S3$full
  if(b$available) diagnostic(b$h,"S3_full",0L,150L,b$point,b$second,b$checkpoint)
  else diagnostic(origin,"S3_full",0L,150L,NULL,NULL,NULL)
  w2 <- root_audit <- list()
  if(anchor) {
    z <- P[[origin]]
    w2 <- n1_time(C,"W2","S0",origin,n1_w2_records(C,z,origin,live$S2$paths),dose=40L,reuse=2L)
    fixed[["W2"]] <- w2$table
    for(k in 1:4) {
      initial <- live$S3$chain[[k]]$initial
      a <- n1_restore(n1_tape(z),initial$a)
      root_audit[[k]] <- n1_time(C,"root","S3",origin,{
        v <- n1_verify(C,z,a)
        if(length(a$u)) v$checkpoint <- n1_challenge(C,z,a,initial$second,4L)
        v
      },k,dose=4L)
      diagnostic(origin,"S3_root",k,0L,a,initial$second,root_audit[[k]]$checkpoint)
    }
    for(cap in c(150L,300L,600L)) {
      if(cap>150L) for(m in c("S2","S3")) {
        live[[m]] <- n1_capset(C,z,origin,m,cap,live[[m]],methods$S0[[origin]]$point,FALSE)
        save_cap(live[[m]],origin,m,cap)
      }
      for(k in 1:4) {
        b <- live$S3$paths[[k]]
        diagnostic(origin,"S3_cap",k,cap,b$point,b$second,b$checkpoint)
      }
    }
  }
  # This read-only comparison includes collapsed and unverified alternatives.
  # It cannot affect selection, restart decisions, or the common cost totals.
  paths <- do.call(rbind,paths)
  competitors <- n1_time(C,"competitors","all",0L,
      n1_competitors(P,dec$history,paths,dec$choices,methods,checkpoints))
  tables <- list(history=dec$history,fixed=do.call(rbind,fixed),paths=paths,choices=dec$choices,
      contrasts=contrasts,uncertainty=do.call(rbind,uncertainty),work=n1_work(C,length(trigger)>0L),
      competitors=competitors)
  tables <- lapply(tables,function(z) {rownames(z) <- NULL; z})
  trace <- list(pilot=index,anchor=anchor,seed=seed,input_hash=n1_hash(n1_plain_fit(fit)),profile=repro$profile,
      native=repro$events,diagnostics=lapply(repro$fits,function(f)f$diagnostics),warnings=repro$warnings,banks=bank,common=common,
      paths=traces,caps=checkpoints,methods=methods,trigger=trigger,continuity=dec$continuity,
      dose=dose,extra=C$extra,w2=w2$ends,roots=root_audit,covariance=cov,accounting=tables$work)
  n1_check(tables,anchor)
  stopifnot(kn_split_guard_active())
  list(tables=tables,trace=trace)
}


# The same structural verification runs after transfer. It needs only the atomic
# summaries. Invalid or missing numerical endpoints remain visible as such.
n1_check <- function(tables,anchor) {
  stopifnot(identical(names(tables),names(n1_types)),is.logical(anchor),length(anchor)==1L,!is.na(anchor))
  for(nm in names(n1_types)) {
    a <- tables[[nm]]
    need <- n1_types[[nm]]
    stopifnot(identical(class(a),"data.frame"),identical(names(a),names(need)),nrow(a)>0,
      identical(vapply(a,typeof,""),vapply(need,typeof,"")),
      all(vapply(a,function(v)is.null(dim(v)) && is.null(attr(v,"class")),TRUE)))
  }
  h <- tables$history
  f <- tables$fixed
  p <- tables$paths
  y <- tables$choices
  d <- tables$contrasts
  u <- tables$uncertainty
  w <- tables$work
  base <- h[h$strategy=="S0",]
  H <- seq_len(nrow(base))
  origin <- which(base$chosen)
  text <- function(v) !anyNA(v) && all(nzchar(v))
  hex <- function(v) text(v) && all(grepl("^[a-f0-9]{64}$",v))
  same <- function(a,b,fields) {
    for(k in fields) if(!identical(a[[k]],b[[k]],num.eq=FALSE,single.NA=FALSE)) stop("N1 mismatch in ",k)
    invisible(TRUE)
  }
  stopifnot(length(H)%in%1:6,identical(base$h,H),all(is.finite(base$history)),all(base$history>0),
    !is.unsorted(base$history,strictly=TRUE),length(origin)==1L,all(h$s0_same),all(h$profile_same),
    nrow(h)==5L*length(H),all(h$eligible==h$available),!anyNA(h$inner_failure),
    identical(base$reported,base$profile_reported),identical(base$posterior,base$profile_posterior),
    identical(as.numeric(base$convergence),base$profile_code),all(base$profile_code[!base$inner_failure]%in%0:1),
    all(!base$available[base$inner_failure]),all(is.na(base$profile_code[base$inner_failure])),
    nrow(y)==15L,!anyDuplicated(y[c("strategy","scope")]),length(unique(y$trigger))==1L,!anyNA(y$trigger),
    length(unique(y$trigger_reason))==1L,text(y$trigger_reason),all(y$trigger==(y$trigger_reason!="none")))
  trigger <- y$trigger[1L]
  for(t in list(h,y,p)) {
    stopifnot(text(t$reason),text(t$native_reason),!anyNA(t[c("verified","available","budget","inner","ambiguous")]),
      all(t$verified==(t$reason=="ok")),all(t$available==(is.finite(t$reported)&is.finite(t$posterior))))
    a <- t[t$available,]
    b <- t[t$verified,]
    stopifnot(hex(a$z_hash),hex(a$u_hash),hex(a$proposal_hash),text(a$z),all(a$boundary>=0L),
      all(b$available & b$native_pass & b$inner & b$curvature & !b$indeterminate & !b$switched),
      all(b$eigen>=.002 & b$replay_eigen>=.002),all(b$gradient<1e-6 & b$replay_grad<1e-6),
      all(abs(b$gap)<=.001 & b$distance<.001 & b$projected<=.05),
      all(abs(b$replay_det_gap)<=.001 & abs(b$det_gap)<=.001),
      all(is.finite(as.matrix(b[c("J","L","replay_J","replay_half","native_joint","native_obj")]))))
  }
  common <- c("root","available","verified","reason","reported","posterior","z_hash","u_hash",
              "budget","native_pass","proposal_hash","J","L","gap","distance","projected")
  for(m in n1_methods) {
    b <- h[h$strategy==m,]
    a <- y[y$strategy==m,]
    same(b,base,c("h","history","profile_reported","profile_posterior","profile_code","inner_failure"))
    stopifnot(setequal(a$scope,c("fixed","full","qualified")),all(a$complete==(all(b$available)&&!any(base$inner_failure))))
    for(s in c("full","qualified","fixed")) {
      c0 <- a[a$scope==s,]
      eligible <- which(b$available & (s!="qualified" | b$verified))
      target <- if(s=="fixed") origin else n1_first(eligible[order(b$posterior[eligible],eligible)])
      stopifnot(identical(c0$h,target),identical(c0$history,b$history[target]))
      if(s!="fixed") stopifnot(identical(if(s=="full")b$chosen else b$qualified_chosen,H%in%target))
      if(!is.na(target)) same(c0,b[target,],common)
      else stopifnot(!c0$available,c0$reason=="no eligible history")
    }
    full <- a[a$scope=="full",]
    row <- u[u$strategy==m,]
    same(full,row,c("h","root"))
    stopifnot(!row$valid || full$available)
  }
  if(!trigger) same(h[h$strategy=="R",],base,common)
  stopifnot(nrow(p)==length(H)*8L+if(anchor)16L else 0L,
    !anyDuplicated(p[c("h","strategy","root","cap")]),all(p$h%in%H),all(p$root%in%1:4),
    all(p$strategy%in%c("S2","S3")),all(p$cap==150L | (anchor & p$h==origin & p$cap%in%c(300L,600L))),
    !anyNA(p[c("picked","picked_R","reused")]))
  # Independent root-order collapse of exactly coincident scale vectors.
  pick <- function(z) {
    winners <- integer()
    for(key in unique(z$z_hash[!is.na(z$proposal_hash)])) {
      i <- which(z$z_hash==key)
      good <- i[z$inner[i]]
      if(length(good)) i <- good[which.min(z$J[good])]
      else {
        i <- i[z$available[i]]
        i <- i[which.min(z$posterior[i])]
      }
      winners <- c(winners,i[z$available[i]])
    }
    if(!length(winners)) return(0L)
    i <- winners[order(!z$verified[winners],z$posterior[winners],z$root[winners])[1]]
    z$root[i]
  }
  for(group in split(p,interaction(p$h,p$strategy,p$cap,drop=TRUE))) {
    z <- group[order(group$root),]
    i <- z$h[1]; m <- z$strategy[1]; cap <- z$cap[1]
    stopifnot(identical(z$root,1:4))
    chosen <- pick(z)
    brief <- if(m=="S3" && trigger && cap==150L)pick(z[1:2,]) else 0L
    stopifnot(identical(z$picked,z$root==chosen),identical(z$picked_R,z$root==brief))
    if(cap==150L) for(s in c(m,if(trigger && m=="S3")"R")) {
      a <- h[h$h==i & h$strategy==s,]
      stopifnot(a$root==if(s=="R")brief else chosen)
      if(a$root>0L) same(a,z[z$root==a$root,],common)
      else stopifnot(!a$available)
    }
    skip <- base$inner_failure[i] & (m=="S3" | z$root==1L)
    stopifnot(all(is.na(z$evals)==skip),all(!z$available[skip]),all(z$reason[skip]=="S0 missing"))
    b <- z[!skip,]
    stopifnot(all(b$evals>=1L & b$evals<=cap+7L),all(b$overshoot==pmax(0L,b$evals-cap)),
      all(b$rejected==b$bad_value+b$bad_curvature),all(b$rejected+b$accepts<=b$evals),
      all(b$rejected>=0L & b$accepts>=0L),all(b$search_code==as.integer(b$budget)),
      all(!b$budget | b$evals>=cap),all(!b$available | b$accepts>0L),hex(b$start_hash))
    if(cap>150L) {
      prev <- p[p$h==i & p$strategy==m & p$cap==cap/2L,]
      prev <- prev[order(prev$root),]
      stopifnot(all(z$evals>=prev$evals),all(z$reused==!prev$budget))
      same(z[z$reused,],prev[z$reused,],c(common,"evals","accepts","rejected"))
    } else stopifnot(!any(z$reused))
  }
  stopifnot(all(f$h %in% H),text(f$status),!anyDuplicated(f[c("h","target","root","cap","prefix","slot")]),
    all(f$target %in% c("S1","S3_full",if(anchor)c("W2","S3_root","S3_cap"))))
  a <- f[f$target=="W2",]
  stopifnot(nrow(a)==if(anchor)42L else 0L)
  if(anchor) stopifnot(all(a$h==origin),identical(a$slot,1:42),identical(a$test,rep(c("inner","outer"),c(40,2))),
     identical(a$attempt,c(1:40,1:2)),identical(a$kind[c(1,2,41,42)],c("stored","init","warm","initial")),
     all(a$evals[1:40]%in%1:4),all(a$qualified[1:40]==!is.na(a$cluster[1:40])),
     all(a$qualified[41:42]==p$w2_pass[p$h==origin & p$strategy=="S2" & p$cap==150L & p$root<=2]),
     !anyNA(a$qualified),hex(a$start_hash))
  if(anchor) {
    ww <- p[p$h==origin & p$strategy=="S2" & p$cap==150L & p$root<=2L,]
    same(a[41:42,],ww,c("evals","search_code","bad_value","bad_curvature","rejected","start_hash"))
  }
  z <- f[f$target!="W2",]
  key <- z[z$slot==0L & z$prefix==4L,]
  stopifnot(nrow(key)==length(H)+1L+if(anchor)16L else 0L,
      identical(sort(key$h[key$target=="S1"]),H),sum(key$target=="S3_full")==1L,
      all(z$prefix%in%c(4L,8L,16L,40L,48L)),all(z$slot>=0L))
  if(anchor) stopifnot(all(key$h[key$target%in%c("S3_root","S3_cap")]==origin),
                        identical(sort(key$root[key$target=="S3_root"]),1:4),
                        all(table(key$root[key$target=="S3_cap"],key$cap[key$target=="S3_cap"])==1L))
  for(t in split(z,interaction(z$h,z$target,z$root,z$cap,drop=TRUE))) {
    head4 <- t[t$prefix==4L & t$slot==0L,]
    stopifnot(nrow(head4)==1L)
    if(head4$status=="no incumbent") {
      stopifnot(nrow(t)==1L,!t$qualified,t$unresolved)
      next
    }
    dose <- sort(unique(t$prefix))
    if(t$target[1]!="S1" || t$h[1]==origin) stopifnot(all(c(4L,8L,16L,40L)%in%dose))
    else stopifnot(identical(dose,4L))
    if(40L%in%dose) {
      win <- t[t$prefix==40L & t$slot==0L,]
      need <- is.na(win$winner) || win$late || abs(win$delta_J)>.001 || isTRUE(win$material)
      stopifnot(identical(need,48L%in%dose))
    }
    old <- NULL
    for(k in dose) {
      b <- t[t$prefix==k,]
      win <- b[b$slot==0L,]; starts <- b[b$slot>0L,]
      r <- nrow(starts)
      stopifnot(nrow(win)==1L,identical(starts$slot,seq_len(r)),hex(starts$start_hash),
        if(t$target[1]=="S1") r==k else (r-k) %in% 1:2,
        win$n_ok==sum(starts$qualified),win$n_failed==sum(!starts$qualified),
        win$n_clusters==length(unique(na.omit(starts$cluster))),all(starts$qualified==!is.na(starts$cluster)))
      if(!is.null(old)) same(old,starts[seq_len(nrow(old)),],c("start_hash","J","L","qualified","cluster"))
      old <- starts
      good <- which(starts$qualified)
      j <- n1_first(good[order(starts$J[good],good)])
      stopifnot(identical(j,win$winner),win$qualified==(length(good)>0L))
      if(!is.na(j)) same(win,starts[j,],c("start_hash","J","L","cluster","delta_J","delta_L"))
    }
  }
  for(i in H) {
    e <- z[z$h==i & z$prefix==48L & z$slot>0L & z$kind%in%c("extra_x1","extra_x3"),]
    if(nrow(e)) {
      first <- e$start_hash[1:8]
      stopifnot(nrow(e)==8L*sum(z$h==i & z$prefix==48L & z$slot==0L),
        identical(e$start_hash,rep_len(first,nrow(e))),
        identical(e$kind,rep_len(rep(c("extra_x1","extra_x3"),each=4L),nrow(e))))
    }
  }
  # Verify restart logic using the frozen first four and the actual S1 replay,
  # never an extended winner. Check the bank order against W2 on anchors.
  four <- z[z$target=="S1" & z$h==origin & z$prefix==4L,]
  s1 <- h[h$strategy=="S1"&h$h==origin,]
  stopifnot(nrow(four)==5L,identical(four$kind[2:3],c("stored","init")))
  if(anchor) {
    bank <- z[z$target=="S1" & z$h==origin & z$prefix==40L & z$slot>0L,]
    same(bank,a[n1_order,],c("kind","start_hash"))
  }
  movement <- d[d$baseline=="S0" & d$comparison=="S1" & d$scope=="fixed" & d$group%in%c("obs","maj"),]
  flags <- c(warn=base$profile_code[origin]==1,S0=!base$verified[origin],S1=!s1$verified,
       start=four$n_failed[1]>0,cluster=four$n_clusters[1]>1,J=four$lower_J[1],
       movement=any(movement$material),rank=any(movement$rank_flag))
  stopifnot(identical(trigger,any(flags)),all(y$trigger_reason==n1_message(names(flags)[flags])))
  dkeys <- do.call(rbind,lapply(n1_compares(),function(a)data.frame(a,group=n1_groups)))
  same(d,dkeys,names(dkeys))
  ok <- d$available & d$n>0L
  stopifnot(!anyNA(d[c("available","verified","n")]),all(!d$verified|d$available),
    all(d$n>=0L),all(is.finite(d$max_abs[ok])),all(d$max_abs[ok]>=0),all(d$rmse[ok]>=0),
    all(is.na(d$max_abs[!ok])),all(is.na(d$pair_max[d$n<2L])),all(is.na(d$pair_rms[d$n<2L])),
    all(abs(d$rho)<=1+1e-12,na.rm=TRUE),all(d$flips[ok]<=d$gt_01[ok]),all(d$gt_01[ok]<=d$n[ok]))
  stopifnot(nrow(u)==5L,text(u$reason),all(u$valid==(u$reason=="ok")),length(unique(u$control))==1L,
     !anyNA(u$control),all(is.na(u$M[!u$control])),all(is.finite(u$M[u$control & u$valid])))
  required <- c("g_error","coef_error","relative_error","sd_model_error","sd_error","reference_error","solve_error",
                if(u$control[1])c("residual_error","screen_error","variance_error"))
  err <- as.matrix(u[u$valid,required])
  stopifnot(all(is.finite(err)),all(err>=0 & err<=1e-7),all(u$original_error[u$valid & u$strategy=="S0"]<=1e-7))
  if(u$control[1] && is.finite(u$M[1])) {
    k <- is.finite(u$M)
    stopifnot(all(u$M[k]>=0),all(u$argmax[k]>=1L),
       all(u$delta_M[k]==u$M[k]-u$M[1]),all(u$changed[k]==(u$argmax[k]!=u$argmax[1])))
  }
  n1_comp_check(tables$competitors,h,p,y,d)
  stopifnot(sum(w$phase=="competitors")==1L,identical(w$charge[w$phase=="competitors"],""))
  totals <- c("points","inner","verification","reuse","cpu","elapsed")
  sums <- as.matrix(w[totals])
  stopifnot(text(w$phase),text(w$reason),all(is.finite(sums)),all(sums>=0),all(w$inner>=w$verification))
  physical <- w[!w$phase %in% c("total","physical","diagnostic"),]
  check_sum <- function(target,rows) {
    stopifnot(nrow(target)==1L,all(abs(as.numeric(target[totals])-colSums(physical[rows,totals]))<1e-7))
  }
  check_sum(w[w$phase=="physical",],rep(TRUE,nrow(physical)))
  check_sum(w[w$phase=="diagnostic",],!nzchar(physical$charge))
  stopifnot(sum(w$phase=="total")==5L)
  for(m in n1_methods)check_sum(w[w$phase=="total"&w$strategy==m,],
     vapply(strsplit(physical$charge,",",fixed=TRUE),function(a)m%in%a,TRUE))
  stopifnot(sum(physical$points[physical$phase=="path"])==
      sum(p$evals[p$cap==(if(anchor)600L else 150L) & p$h==origin],na.rm=TRUE)+sum(p$evals[p$h!=origin],na.rm=TRUE))
  invisible(TRUE)
}
