tr_case <- function(dir, role, n) {
  stopifnot(kn_split_guard_active())
  key <- if (role == "validation") new_key(TRUE) else "karst_next|OL1d|synthetic|C2|TRUE|FALSE"
  seed <- if (role == "validation") kn_run2_seed(key) else
    strtoi(substr(digest(key,algo="sha256",serialize=FALSE),1,7),16L)
  stopifnot(seed == c(validation=1282968436L, warning=177696886L)[[role]])
  tr_book$records <- list()
  orig <- tr_capture_fit(n, seed, FALSE)
  tr_raw(orig, file.path(dir,"ordinary.rds"))
  observed <- tr_capture_fit(n, seed, TRUE)
  f <- orig$fit
  d <- f$diagnostics
  hp <- d$history_profile
  os <- if (platform == "Linux") "RED" else "Mac"
  pin <- switch(paste(os,n), "RED 16" = c(0x1.405146d131714p+4,0x1.61e0fc2aa6fe6p+4),
    "RED 24" = rep(0x1.1e207b667c606p+4,2), "Mac 16" = rep(0x1.1510b6f66a742p+4,2),
    "Mac 24" = rep(0x1.1e5a4870a5a5ap+4,2))
  expected_reasons <- c(if (os == "RED" && n == 16L) "objective not reproduced at the fit's mode"
                         else "near-singular inner Hessian", "gradient not small")
  tr_gate(dir, "ordinary fit, warning and RNG exactly match traced run",
          identical(orig, observed, num.eq=FALSE))
  tr_gate(dir, "same optimizer and stored values as site archive",
          tr_same_num(c(d$objective,d$posterior_objective),pin))
  tr_gate(dir, "original warning, code one, first stage, no restart",
    length(orig$warnings)==1L && identical(d$optimisation$reasons,expected_reasons) &&
    d$convergence==1 && d$optimisation$stage=="first" && d$optimisation$restarts==0)
  tr_hex(list(key=key,seed=seed,order=n,ordinary=orig$warnings,traced=observed$warnings,
    convergence=d$convergence,optimisation=d$optimisation,history=hp,selected=f$settings$history,
    fit_hash=c(ordinary=fingerprint(orig$fit),traced=fingerprint(observed$fit)),
    optimizer=d$objective,stored=d$posterior_objective),
    file.path(dir,"fit_record.txt"))
  histories <- lapply(tr_book$records, function(e) as.list(e, sorted=TRUE))
  tr_raw(histories, file.path(dir,"histories.rds"))
  # Save one lossless hex copy of each distinct trajectory, including every
  # before/after state, port return, warnings and original controls.
  h <- vapply(histories, function(x) fingerprint(x[names(x)!="history"]), "")
  history <- vapply(histories,function(x)as.numeric(x$history),0.)
  write.table(data.frame(history,trajectory=h),file.path(dir,"histories.tsv"),
              sep="\t",row.names=FALSE)
  for (i in which(!duplicated(h))) {
    stopifnot(kn_split_guard_active())
    tr_hex(histories[[i]],file.path(dir,paste0("trajectory_",h[i],".txt")))
  }
  tr_gate(dir,"all six actual candidate histories traced",length(h)==6L &&
    tr_same_num(history,hp$history) && f$settings$history==11 && all(hp$convergence==1))
  tr_gate(dir,"candidate objectives match optimizer returns", tr_same_num(hp$objective,
    vapply(histories,function(x)as.numeric(x$optimum$objective),0.)))
  tr_gate(dir,"six histories agree on callbacks, controls and numerical optimizer return",
          length(unique(h))==1L)
  i <- match(f$settings$history,history)
  stopifnot(!is.na(i))
  rec <- histories[[i]]
  z <- rec$optimum$par
  ri <- rec$random
  target <- which(vapply(rec$calls,function(a) a$kind=="fn" && tr_finite_result(a$result) &&
    tr_same_num(a$result,rec$optimum$objective) && tr_same_num(a$z,z),logical(1)))
  tr_gate(dir,"returned optimizer has an exact fn value and scale match",length(target)>0L)
  available <- which(vapply(rec$calls,function(a)a$kind=="fn" &&
                             length(a$result)==1L && is.finite(a$result),logical(1)))
  stopifnot(length(available)>0L)
  candidates <- do.call(rbind,lapply(available,function(i) {
    a <- rec$calls[[i]]
    data.frame(call=i, scale_distance=max(abs(a$z-z)),
      value_delta=as.numeric(a$result)-rec$optimum$objective,
      scale_hex_equal=tr_same_num(a$z,z), value_hex_equal=tr_same_num(a$result,rec$optimum$objective))
  }))
  write.table(candidates,file.path(dir,"optimizer_candidates.tsv"),sep="\t",row.names=FALSE)
  close <- candidates$call[order(abs(candidates$value_delta),candidates$scale_distance)[1L]]
  call <- rec$calls[[if(length(target))target[1L] else close]]
  tr_gate(dir,"every exact optimizer match has the same output vector",length(target)>0L &&
    all(vapply(target,function(i)tr_same_num(rec$calls[[i]]$after$ok,call$after$ok),logical(1))))
  problem <- ns$sparse_joint_problem(f$data,f$settings)
  inner <- f$settings$inner_control
  # The fixed-scale rebuild has only random coordinates. The optimizer tape
  # has both free scales and random coordinates; keep the two maps explicit.
  stored <- mm_setup(f)$u0
  names(stored) <- names(call$after$ok)[ri]
  initial <- tr_replay(problem,inner,z,rec$tape_par[ri])
  pts <- list(stored=tr_point(z,stored,"reported posterior"))
  tr_gate(dir,"finite replay from initial parameters",initial$finite)
  if (initial$finite) pts$initial <- tr_point(z,initial$u,"refit from initial parameters")
  if(length(target)) {
    pts$optimizer <- tr_point(z,call$after$ok[ri],"optimizer returned fn",call$index)
  } else {
    pts$closest_value <- tr_point(call$z,call$after$ok[ri],"nearest finite fn, unresolved attribution",call$index)
  }
  modes <- tr_modes(f,z,problem,inner)
  tr_raw(modes,file.path(dir,"mode_endpoints.rds"))
  for (j in seq_along(modes$clusters$reps)) {
    stopifnot(kn_split_guard_active())
    rep <- modes$clusters$reps[[j]]
    u <- setNames(rep$u,names(stored))
    if (max(abs(u-stored))>=1e-3)
      pts[[paste0("alt_",j)]] <- tr_point(z,u,paste("40-start representative",j))
  }
  # Preserve the final call and best warm start, including a distinct
  # endpoint at the selected scales if the optimizer revisited them.
  final_call <- tail(rec$calls,1L)[[1L]]
  if (tr_finite_result(final_call$result)) for (tag in c("last","best")) {
    stopifnot(kn_split_guard_active())
    v <- final_call$after[[tag]]
    pts[[paste0("final_",tag)]] <- tr_point(v[-ri],v[ri],paste("final optimizer",tag),final_call$index)
  }
  from_final <- tr_replay(problem,inner,z,final_call$after$input)
  if (from_final$finite) pts$post_optimizer <- tr_point(z,from_final$u,"refit from final TMB best at returned scales")
  tr_gate(dir,"post-optimizer warm start reproduces stored point and value",
    from_final$finite && tr_delta(from_final$u,stored)<=1e-7 &&
      tr_delta(from_final$result,d$posterior_objective)<=1e-7,
    if (from_final$finite) paste("latent",max(abs(from_final$u-stored)),"Laplace",
      as.numeric(from_final$result)-d$posterior_objective) else "nonfinite replay")
  tr_hex(list(initial=initial,post_optimizer=from_final),file.path(dir,"endpoint_replays.txt"))
  checks <- tr_check_calls(problem,inner,rec)
  write.table(checks,file.path(dir,"call_reconciliation.tsv"),sep="\t",row.names=FALSE)
  ok <- checks$finite
  both <- ok & checks$replay_finite
  tr_gate(dir,"actual and replayed return status and nonfinite values agree",
    identical(ok,checks$replay_finite) && all(checks$nonfinite_return_equal[!both]))
  va <- checks$value_error[both]
  sl <- checks$laplace_error[ok & checks$kind=="fn"]
  tr_gate(dir,"all finite fn and gr map to their exact scales",all(checks$exact_z[ok]))
  tr_gate(dir,"fresh callback replay from recorded input",all(va<=1e-7) && all(checks$u_error[both]<=1e-7),
          paste("max value and mode error",max(va),max(checks$u_error[both])))
  tr_gate(dir,"actual callback warnings reproduced",all(checks$warnings_equal))
  tr_gate(dir,"all finite fn reconstructed at exact recorded coordinates",all(sl<=1e-7),
          paste("max scaled error",max(sl)))
  tr_gate(dir,"positive curvature for each finite callback",all(checks$min_eigen[ok]>0))
  other <- f$settings
  other$ol1d$order <- if(n==16L)24L else 16L
  other_problem <- ns$sparse_joint_problem(f$data,other)
  for (tag in names(pts)) {
    stopifnot(kn_split_guard_active())
    p <- pts[[tag]]
    geo <- tr_geometry(problem,inner,p,TRUE)
    cross <- tr_geometry(other_problem,inner,p,TRUE)
    p$geometry <- geo
    p$cross_order <- cross
    p$replay <- tr_replay(problem,inner,p$z,p$u)
    p$outer_gradient_reoptimized <- tr_replay(problem,inner,p$z,p$u,"gr")
    p$slopes <- tr_slopes(problem,inner,p,rec$lower,rec$upper)
    pts[[tag]] <- p
    tr_gate(dir,paste(tag,"positive at both orders"),geo$min_eigen>0 && cross$min_eigen>0)
    err <- vapply(c("J","L","joint_gradient","H"),function(k) if (n==16L)
      tr_delta(geo[[k]],cross[[k]]) else tr_delta(cross[[k]],geo[[k]]),0.)
    tr_gate(dir,paste(tag,"same-coordinate cross-order J, L, gradient and Hessian"),
            all(err<=1e-7),paste(err,collapse=","))
  }
  tr_gate(dir,"optimizer fn vs independent dense Laplace",
          length(target)>0L && tr_delta(d$objective,pts$optimizer$geometry$L)<=1e-7)
  tr_gate(dir,"stored posterior vs independent dense Laplace",
          tr_delta(d$posterior_objective,pts$stored$geometry$L)<=1e-7)
  # Separate the determinant's weakest-curvature term from all other
  # eigenvalues, while retaining the exact joint density and native result.
  ref <- pts$stored$geometry
  summary <- do.call(rbind,lapply(names(pts),function(tag) {
    g <- pts[[tag]]$geometry
    vmin <- log(g$min_eigen/ref$min_eigen)/2
    logdet_delta <- g$half_logdet-ref$half_logdet
    data.frame(point=tag, origin=pts[[tag]]$origin, call=pts[[tag]]$call,
      distance_stored=max(abs(pts[[tag]]$u-stored)), scale_distance=max(abs(pts[[tag]]$z-z)),
      J=g$J,L=g$L,min_eigen=g$min_eigen,joint_slope=g$max_joint_slope,flat_slope=g$flat_joint_slope,
      delta_J=g$J-ref$J, delta_L=g$L-ref$L, min_eigen_term=vmin, other_eigen_terms=logdet_delta-vmin,
      delta_from_reported_optimizer=g$L-d$objective,
      replay_finite=pts[[tag]]$replay$finite,
      from_same_endpoint_delta_L=if(pts[[tag]]$replay$finite)as.numeric(pts[[tag]]$replay$result)-g$L else NA_real_,
      from_same_endpoint_shift=if(pts[[tag]]$replay$finite)max(abs(pts[[tag]]$replay$u-pts[[tag]]$u)) else NA_real_)
  }))
  write.table(summary,file.path(dir,"endpoint_summary.tsv"),sep="\t",row.names=FALSE)
  steps <- lapply(rec$calls,tr_branch,ri=ri,z=z,pts=pts)
  write.table(do.call(rbind,steps),file.path(dir,"branch_trajectory.tsv"),sep="\t",row.names=FALSE)
  record <- list(schema=1L,role=role,seed=seed,order=n,fit=f,points=pts,match_calls=target,
   scientific_status="HOLD",trace_ok=!any(startsWith(tr_book$holds,paste0(basename(dir)," "))),
   optimizer_stored_within_original_tolerance=abs(d$objective-d$posterior_objective)<=1e-3)
  path <- file.path(dir,"endpoints.rds")
  tr_raw(record,path)
  writeLines(digest(file=path,algo="sha256"),file.path(dir,"endpoints.sha256"))
  tr_hex(list(role=role,seed=seed,points=pts,match_calls=target,original_warning=orig$warnings),
         file.path(dir,"endpoints_hex.txt"))
  record
}
