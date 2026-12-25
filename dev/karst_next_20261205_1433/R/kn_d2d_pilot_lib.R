# O-L1d R2b. Initial pilot only. No file access or evaluation.
d2p_rows <- function(x,s,keys,v,m) {
  d2i_keys(x,s,keys)
  for (k in c("pilot","mode_case","fold")) d2i_same(s[[k]],x[[k]][s$chunk],k)
  a <- d2d_allocate(x)
  d2i_same(a$pilot,x$pilot,"three per rate")
  d2i_same(a$mode_case,x$mode_case,"mode allocation")
  stopifnot(all(x$fold==with(d2d_folds(x),fold[match(x$base_seed,base_seed)])))
  ref <- d2d_expand(x,s)
  d2i_same(d2i_key_table(ref$logical),d2i_key_table(v),"logical schedule")
  d2i_same(d2i_key_table(ref$modes),d2i_key_table(m),"mode schedule")
  ctr <- transform(s[s$pilot,],experiment="Control",setting="control",action="replay")
  y <- rbind(v[v$pilot & v$action=="fit",],ctr[,names(v)])
  o <- y$experiment=="Oracle"; ad <- y$experiment=="Adaptive"; sc <- y$experiment=="Control"
  stopifnot(nrow(y)==372L,sum(o)==240L,sum(ad)==99L,sum(sc)==33L,
            all(y$trial=="iso"),all(x$n_wide[y$chunk]>0L),all(y$source_status %in% c("ok","error","missing")),
            all(y$source_id==y$control_id),all(y$source_variant==y$control_variant),
            all(y$source_seed==y$control_seed),!anyDuplicated(y$row_id),all(kn_run2_id_ok(y$row_id)),
            all(table(y$setting[o])==24L),setequal(y$setting[ad],c("B1","C1","D2")),
            all(table(y$setting[ad])==33L),all(y$arm[o]!="default"),
            all(y$seed==kn_run2_seed(y$seed_key)),all(y$control_seed==kn_run2_seed(y$control_key)),
            all(y$control_id %in% y$row_id[sc]),all(y$rate_id!="lit4"))
  for (k in c("dataset_sha256","population_sha256","truth_sha256","frame_file_sha256")) {
    y[[k]] <- x[[k]][y$chunk]
    stopifnot(d2i_hex(y[[k]]))
  }
  y$mode_task <- m$task[match(y$row_id,m$row_id)]
  # Retain six smoke jobs at the front. Never order by fit status or outcomes.
  first <- function(i) which(i)[[1L]]
  smoke <- c(first(o & y$setting=="A1" & y$start=="plain"),first(o & y$setting=="D1" & y$start=="B7b"),
             first(ad & y$setting=="C1" & y$arm=="default"),first(ad & y$setting=="B1" & y$start=="B7b"),
             first(sc & y$arm=="default"),first(sc & y$start=="B7b"))
  y <- y[c(smoke,setdiff(seq_len(nrow(y)),smoke)),]
  y$index <- seq_len(nrow(y))
  d2i_key_table(y)
}
d2p_option <- function(experiment,setting,W=NULL) {
  if (experiment=="Control") {
    stopifnot(identical(setting,"control"),is.null(W))
    return(NULL)
  }
  if (experiment=="Oracle") {
    stopifnot(setting %in% d2d_settings,is.character(W),length(W)>0L,!anyNA(W),
              !anyDuplicated(W),all(nzchar(W)))
    labels <- unname(W)
  } else {
    stopifnot(identical(experiment,"Adaptive"),setting %in% c("B1","C1","D2"),is.null(W))
    labels <- TRUE
  }
  list(setting=setting,labels=labels,order=16L)
}
d2p_input <- function(ct,b7,beta,seed,key,option) {
  stopifnot(identical(names(ct),c("counts","times")),identical(ct,kn_e2_counts_times(ct)),
            length(ct$times)==2L,ct$times[1]==0,diff(ct$times)>0,identical(seed,kn_run2_seed(key)))
  args <- if (is.null(b7)) list() else list(initial_prior_override=b7)
  if (!is.null(option)) args$ol1d <- option
  list(input=list(train=list(counts=ct$counts),beta=beta,seed=seed,seed_key=key),oracle_args=args)
}
d2p_call <- function(call) {
  if (length(call$oracle_args)) kn_d2_e2_karst(call$input,NULL,oracle_args=call$oracle_args)
  else kn_e2_run_karst(call$input,NULL)
}
# No threshold or selection in this release. Inf requests the whole diagnostic
# without flags. Do not call a pre-calibration screen "uncalibratable".
d2p_screen <- function(fit) {
  s <- asNamespace("karst")$ol1d_screen(fit,threshold=Inf)
  stopifnot(identical(s$threshold,Inf),identical(s$labels,character()))
  if (s$ok) s$reason <- "pending_calibration"
  s[c("ok","reason","M","states")]
}
d2p_screen_check <- function(s,labels) {
  d2d_fields(s,c("ok","reason"),c("M","states"))
  stopifnot(identical(names(s),c("ok","reason","M","states")),is.logical(s$ok))
  if (!s$ok) {
    stopifnot(is.null(s$states),identical(s$M,NA_real_),
              grepl("^(nonfinite_(residual|solve|variance|Z)$|nonpositive_variance$|(solve|factor): .+)",s$reason))
    return(invisible(TRUE))
  }
  t <- s$states
  stopifnot(is.data.frame(t),identical(names(t),c("karyotype","e","variance","Z")),
            identical(t$karyotype,labels),all(is.finite(t$e)),all(is.finite(t$variance)),all(t$variance>0),
            all(is.finite(t$Z)),identical(abs(t$e)/sqrt(t$variance),t$Z),identical(s$M,max(t$Z)),
            identical(s$reason,"pending_calibration"))
  invisible(TRUE)
}
d2p_fitted <- function(z,call,r,dom) {
  kn_run2_check_fit_result(z,"karst")
  d2d_fields(z,c("status","convergence","minobs"),c("map","state","domain","extra"))
  d2d_fields(z[["extra"]],c("fit_seed","as_alfak_seed","as_alfak_seed_arg"))
  f <- z$state$fit
  d2i_same(f$data,karst::prepare_karst_data(call$input$train$counts,
           dt=as.numeric(r$interval_days),beta=call$input$beta),"stored observations")
  d <- f$diagnostics
  d2d_fields(d,c("convergence","n_states","history","finite_uncertainty"),c("objective","posterior_objective","optimisation"))
  d2d_fields(d[["optimisation"]],"restarts",c("min_eigen","projected_gradient"))
  stopifnot(identical(z$status,"ok"),identical(z$extra$fit_seed,r$seed),
            identical(z$extra$as_alfak_seed,kn_e2_subseed(r$seed_key,"as_alfak")),
            identical(z$convergence,as.integer(d$convergence)),d$n_states==r$n_states,
            identical(f$data$beta,r$beta_fit),identical(f$data$dt,as.numeric(r$interval_days)),
            identical(f$summary$karyotype,dom$labels),setequal(z$domain,dom$labels),
            identical(f$settings[["ol1d"]],call$oracle_args[["ol1d"]]),
            identical(kn_d2_frame_sha256(f$settings[["initial_prior_override"]]),r$b7_sha256))
  if (r$experiment=="Control") return(NULL)
  s <- asNamespace("karst")$ol1d_summary(f)
  selected <- call$oracle_args$ol1d$labels
  mask <- if (isTRUE(selected)) rep(TRUE,r$n_states) else dom$labels %in% selected
  stopifnot(identical(s$karyotype,dom$labels),identical(s$selected,mask),all(is.finite(s$q)),all(s$q>0),
            all(is.finite(s$e)),all(s$sigma==f$trend$scales[["residual"]]))
  s
}
# The pinned pair predictor has no registered numerical error condition.
# Catch only KARST's typed fit failures and its specific history/efflux stops.
d2p_known <- function(stage,kind,msg) {
  if (!identical(stage,"fit")) return(FALSE)
  if (kind %in% c("karst_inner_failure","karst_domain_coverage_error")) return(TRUE)
  if (!identical(kind,"simpleError")) return(FALSE)
  if (identical(msg,"The level of the efflux correction (alfak's constant k) could not be solved for.")) return(TRUE)
  prefix <- "^No candidate history [(][0-9.,+eE -]+[)] "
  grepl(paste0(prefix,"has a finite marginal likelihood: the scale optimisation failed at each[.] ",
               "Give `history` to fit one of them[.]$"),msg) ||
    grepl(paste0(prefix,"could be used: the posterior mode at the fitted scales could not be found at [0-9]+, ",
                 "and the scale optimisation failed at the others[.] Give `history` to fit one of the others[.]$"),msg)
}
d2p_method <- function(expr,stage="fit") {
  stopifnot(stage %in% c("fit","prediction"))
  tryCatch(expr,error=function(e) {
    kind <- class(e)[[1]]
    msg <- conditionMessage(e)
    if (kn_run2_fatal_error(e) || !d2p_known(stage,kind,msg)) stop(e)
    list(status="error",stage=stage,condition=kind,message=msg)
  })
}
d2p_outputs <- function(z,r,nodes,screen) {
  d2d_fields(z,c("minobs","minobs_source"),c("prediction","map","state","extra"))
  d2d_fields(z$state,"method","fit")
  e <- z$extra
  d2d_fields(e,c("n0","nb","nboot","n_domain","fit_seed","as_alfak_seed","as_alfak_seed_arg"))
  f <- z$state$fit
  seed <- kn_e2_subseed(r$seed_key,"as_alfak")
  stopifnot(identical(r$method,"karst"),identical(z$state$method,r$method),inherits(f,"karst_sparse_joint_fit"),
            identical(z$minobs,KE2$minobs),identical(e$nboot,KE2$nboot_karst),
            identical(e$n0,KE2$n0),identical(e$nb,KE2$nb),identical(e$n_domain,length(z$domain)),
            identical(e$fit_seed,r$seed),identical(e$as_alfak_seed,seed),identical(e$as_alfak_seed_arg,TRUE),
            "seed" %in% names(formals(karst::as_alfak)))
  d2i_same(z$prediction,kn_e2_predict_karst(z$state,nodes),"stored node predictions and uncertainty")
  if (r$experiment=="Control") {
    d2p_screen_check(screen,f$summary$karyotype)
    d2i_same(screen,d2p_screen(f),"screen rebuilt from stored fit")
  } else stopifnot(is.null(screen))
  no_map <- !any(rowSums(f$data$counts)>=KE2$minobs)
  reason <- sprintf("no frequent karyotypes detected for minobs = %s; frequent karyotypes require rowSums(x) >= minobs",
                    format(KE2$minobs,trim=TRUE))
  if (no_map) {
    d2d_fields(z,"no_map_reason")
    stopifnot(is.null(z$map),identical(z$no_map_reason,reason),identical(e[["no_map"]],TRUE),is.null(e[["rng"]]),
              identical(z$minobs_source,sprintf("fixed %d (as_alfak minobs; no karyotype reached it: no map)",KE2$minobs)))
  } else {
    d2d_fields(e,c("n_map","map_outside_Rd"),"rng")
    stopifnot(is.null(z[["no_map_reason"]]),is.null(e[["no_map"]]),identical(e$n_map,nrow(z$map)),
              e$map_outside_Rd==0,identical(z$minobs_source,
                sprintf("fixed %d (as_alfak minobs; one value for map and prediction)",KE2$minobs)))
    d2i_same(e$rng,list(seed=seed,kind=c("Mersenne-Twister","Inversion","Rejection"),xval_seed=NA_integer_),
             "posterior draw RNG")
  }
  # A verified numerical screen failure may make the latent solver unusable.
  # Its map and RNG still have to match the independent historical record.
  if (!is.null(screen) && !screen$ok && !no_map) return(invisible(TRUE))
  map <- tryCatch(karst::as_alfak(f,minobs=KE2$minobs,nboot=KE2$nboot_karst,n0=KE2$n0,nb=KE2$nb,
                                 correct_efflux=TRUE,first_time=0,xval=FALSE,seed=seed),
                  error=function(err) {
                    if (kn_run2_fatal_error(err) || !no_map || !identical(conditionMessage(err),reason)) stop(err)
                    NULL
                  })
  stopifnot(identical(is.null(map),no_map))
  if (!no_map) {
    d2i_same(e$rng,map$rng[c("seed","kind","xval_seed")],"regenerated RNG")
    land <- map$landscape
    pr <- stats::predict(f,as.character(land$k))
    fresh <- data.frame(k=as.character(land$k),mean=as.numeric(land$mean),
                        in_domain=as.logical(pr$in_domain)[match(land$k,pr$karyotype)])
    d2i_same(z$map,fresh,"regenerated map")
  }
  invisible(TRUE)
}
d2p_health <- function(a) {
  r <- a$row
  f <- a$result$state$fit
  d <- f$diagnostics; h <- d$optimisation
  val <- function(x) if (is.null(x)) NA_real_ else { stopifnot(length(x)==1L); as.numeric(x) }
  extreme <- function(x) if (length(x)) max(abs(x)) else NA_real_
  logscale <- f$posterior$log_scale
  data.frame(r[c("split","index","row_id","dataset_id","arm","start","rate_id","experiment","setting",
                 "source_status","mode_task","seed")],status=a$status,physical_calls=a$calls,
    error_stage=if(a$status=="error") a$result$stage else NA_character_,
    job=a$job,memory=a$memory,seconds=a$seconds,peak_mb=a$peak_mb,warnings=length(a$warnings),
    convergence=val(d$convergence),finite_uncertainty=if(is.null(d)) NA else d$finite_uncertainty,
    boundary=if (length(logscale)) any(abs(logscale-log(1e-4))<1e-8 | abs(logscale-log(.5))<1e-8) else NA,
    min_eigen=val(h$min_eigen),projected_gradient=val(h$projected_gradient),
    outer_restarts=val(h$restarts),posterior_restart=if(is.null(d)) NA else !is.null(d$posterior_restart),
    max_abs_g=extreme(f$posterior$g),max_abs_e=extreme(a$prior$e),
    screen_ok=if (is.null(a$screen)) NA else a$screen$ok,
    screen_reason=if (is.null(a$screen)) NA_character_ else sub(":.*","",a$screen$reason))
}
