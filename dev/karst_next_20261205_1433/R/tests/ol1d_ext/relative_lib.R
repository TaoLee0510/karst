# Matched-point relative fitness and conditional expected-information uncertainty.
# The original object is never altered. Only a temporary copy feeds the fixed-mode solver.
d2dx_point <- function(f,p,who) {
  pr <- ns$sparse_joint_problem(f$data,f$settings)
  at <- which(!is.na(pr$map$log_scale))
  u <- p$u
  index <- rep(pr$random,vapply(f$posterior[pr$random],length,1L))
  stopifnot(all(is.finite(c(u,p$z))),length(u)==length(index),length(at)==length(p$z),
            is.null(names(u)) || identical(index,unname(names(u))),
            all(pr$map$log_scale[at]==seq_along(at)))
  for(nm in pr$random) f$posterior[[nm]][] <- u[index==nm]
  f$posterior$log_scale[at] <- p$z
  f$diagnostics$posterior_objective <- NA_real_
  rb <- ns$sparse_joint_rebuild(f)
  solver <- rb$solver
  E <- rb$objective$env
  stopifnot(identical(names(E$par),index),identical(unname(E$par),unname(u)),
            identical(unname(solver$mode),unname(u)),identical(names(E$par),solver$names))
  H <- as.matrix(E$spHess(E$par,random=TRUE))
  ev <- min(eigen(H,symmetric=TRUE,only.values=TRUE)$values)
  J <- as.numeric(E$f(E$par,order=0L))
  L <- if(ev>0)J+sum(log(diag(chol(H))))-length(u)*log(2*pi)/2 else NA_real_
  g <- which(index=="g")
  fitness <- (2*exp(pr$kernel$log_self)-1)*exp(u[g])
  major <- seq_along(g)<=pr$domain$n_major
  observed <- rowSums(pr$used)>0
  weight <- ifelse(major,rowSums(pr$domain$y),0)
  stopifnot(sum(weight)>0,identical(pr$domain$labels,f$summary$karyotype))
  rg <- ns$sparse_joint_relative(solver,g,fitness,sqrt(solver$variance(g)),weight)
  sd_cal <- ns$sparse_joint_calibrate(rg$sd,rg$mean,f$summary$shell,
                  f$settings$birth_rate,f$settings$calibration,observed=observed)
  # Full delta-method check with nuisance coordinates retained in the inverse.
  V <- as.matrix(solver$solve(diag(length(u))))[g,g,drop=FALSE]
  G <- (diag(length(g))-matrix(weight/sum(weight),length(g),length(g),byrow=TRUE))%*%diag(fitness)
  check_sd <- sqrt(pmax(0,diag(G%*%V%*%t(G))))
  stopifnot(all(is.finite(c(fitness,rg$mean,rg$sd,sd_cal))),all(sd_cal>0),
            max(abs(check_sd-rg$sd))<1e-7,
            abs(sum(weight*rg$mean)/sum(weight))<1e-10)
  if(who=="stored")stopifnot(max(abs(f$summary$relative_fitness-rg$mean))<1e-12,
                   max(abs(f$summary$relative_sd_model-rg$sd))<1e-7,
                   max(abs(f$summary$relative_sd-sd_cal))<1e-7)
  data.frame(point=who,label=pr$domain$labels,major=major,observed=observed,
             weight=weight/sum(weight),g=unname(u[g]),fitness=unname(fitness),
             relative=rg$mean,sd_model=rg$sd,sd_cal=sd_cal,J=J,L=L,min_eigen=ev,
             max_gradient=max(abs(E$f(E$par,order=1L))))
}
d2dx_compare <- function(a,b) {
  stopifnot(identical(a$label,b$label),identical(a$observed,b$observed),
            identical(a$weight,b$weight),identical(a$major,b$major),!anyDuplicated(a$label))
  rms <- function(x)sqrt(mean(x^2))
  do.call(rbind,lapply(c("domain","observed","major","unobserved"),function(scope) {
    idx <- switch(scope,domain=seq_len(nrow(a)),observed=which(a$observed),
                  major=which(a$major),unobserved=which(!a$observed))
    stopifnot(length(idx)>0L)
    x <- a$relative[idx]; y <- b$relative[idx]
    delta <- y-x
    pairs <- combn(length(idx),2L)
    dp <- delta[pairs[1,]]-delta[pairs[2,]]
    # Conditional bound over a common in-domain D1 large-step edge set.
    # No true rates or large-edge labels are present in this toy example.
    cn <- do.call(rbind,lapply(strsplit(a$label[idx],".",fixed=TRUE),as.integer))
    step <- as.matrix(dist(cn,method="manhattan"))[t(pairs)]==1 &
              (a$observed[idx][pairs[1,]]|a$observed[idx][pairs[2,]])
    # Cauchy-Schwarz and ||true steps|| >= 0.005*sqrt(m), m >= 5.
    bound <- if(sum(step)>=5)sqrt(mean(head(sort(dp[step]^2,decreasing=TRUE),5)))/0.005 else NA_real_
    rho <- suppressWarnings(cor(x,y,method="spearman"))
    data.frame(reference=a$point[1L],candidate=b$point[1L],scope=scope,n=length(idx),pairs=ncol(pairs),
      relative_rmse=rms(delta),pair_rmse=rms(dp),mean_shift=mean(delta),
      max_drelative=max(abs(delta)),max_pair_change=max(abs(dp)),
      one_step_pairs=sum(step),R_large_change_upper_if_eligible=bound,
      moved_0p01=sum(abs(delta)>0.01),spearman=rho,
      mean_sd_reference=mean(a$sd_cal[idx]),mean_sd_candidate=mean(b$sd_cal[idx]),
      max_sd_change=max(abs(a$sd_cal[idx]-b$sd_cal[idx])),
      max_model_sd_change=max(abs(a$sd_model[idx]-b$sd_model[idx])),
      max_shift_in_sd=max(abs(delta)/a$sd_cal[idx]),R_large=NA_real_,
      R_large_reason="no_generating_truth")
  }))
}

d2dx_fixed <- function(f,initial) {
  pr <- ns$sparse_joint_problem(f$data,f$settings)
  stopifnot(is.null(pr$scale_bounds),!isTRUE(getOption("karst.convergence_restarts",FALSE)))
  obj <- TMB::MakeADFun(pr$tmb_data,pr$parameters,map=pr$map,random=pr$random,
             DLL="karst",silent=TRUE,inner.control=f$settings$inner_control)
  e <- obj$env
  ns$sparse_joint_fix_inner_start(e,unname(initial))
  opt <- ns$sparse_joint_optimise_scales(obj,control=list(eval.max=200,iter.max=100))
  # The native diagnostic uses its own start for finite differences and
  # restores the random.start expression but not its temporary binding.
  # Reinstall the declared starting vector before re-evaluating the optimum.
  ns$sparse_joint_fix_inner_start(e,unname(initial))
  stopifnot(identical(e$random.start,expression(.karst_inner_start)),
            identical(unname(initial),e$.karst_inner_start))
  value <- as.numeric(obj$fn(opt$par))
  if(!is.finite(value))return(list(error="Nonfinite fixed-start replay",opt=opt,recheck=value))
  par <- e$last.par.ok
  if(!all(is.finite(par)))return(list(error="Nonfinite replay coordinates",opt=opt,recheck=value))
  stopifnot(identical(unname(par[-e$random]),unname(opt$par)))
  A <- d2dx_detach(e$spHess(par,random=TRUE))
  H <- as.matrix(A)
  J <- as.numeric(e$f(par,order=0L))
  stopifnot(identical(isTRUE(e$LaplaceNonZeroGradient),FALSE))
  fac <- tryCatch(Matrix::Cholesky(A,perm=TRUE,LDL=FALSE,super=TRUE),
                  warning=function(w)NULL)
  sparse_L <- if(is.null(fac))NA_real_ else J+as.numeric(determinant(fac,sqrt=TRUE,logarithm=TRUE)$modulus)-nrow(H)*log(2*pi)/2
  factors <- if(is.null(fac)) NULL else {
    expanded <- Matrix::expand(fac)
    Lt <- as.matrix(t(expanded$P)%*%expanded$L)
    list(sparse=Lt, dense=tryCatch(t(chol(H)),error=function(e)NULL))
  }
  list(pt=list(u=par[e$random],z=opt$par),opt=opt,recheck=value,factors=factors,
       sparse_L=sparse_L,H=H,J=J,error=NULL)
}
