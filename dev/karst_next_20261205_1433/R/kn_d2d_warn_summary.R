# Local guarded descriptive diagnostics, only on authenticated pilot summaries.
dw_summary <- function(headers,relative,cases,probes) {
  stopifnot(kn_split_guard_active())
  safe <- function(x) {
    stopifnot(kn_split_guard_active())
    if("split"%in%names(x)) {
      d <- kn_dev_rows(x)
      stopifnot(nrow(d)==nrow(x))
      x <- d
    }
    stopifnot(!anyDuplicated(names(x)))
    x
  }
  h <- safe(headers)
  r <- safe(relative)
  c0 <- safe(cases)
  p <- safe(probes)
  options(width=245,digits=7)
  flags <- function(x) {
    stopifnot(kn_split_guard_active())
    for(y in c("unknown","new")) {
      stopifnot(all(x[[y]]%in%c(TRUE,FALSE,1L,0L)))
      x[[y]] <- as.logical(x[[y]])
    }
    x
  }
  h <- flags(h)
  r <- flags(r)
  c0 <- flags(c0)
  p <- flags(p)
  p$qualified <- as.logical(p$qualified)
  un <- h$convergence==1 & h$native_grad<=.05 & h$native_eig>=.002
  cand <- h$experiment!="Control"
  j <- match(h$control_id,h$row_id)
  stopifnot(nrow(h)==372L,sum(h$convergence)==41L,sum(h$unknown)==3L,sum(h$new)==22L,
    sum(cand)==339L,all(h$unknown==un),!anyNA(j[cand]),all(!cand[j[cand]]),
    all(h$new==(cand & h$convergence==1 & h$convergence[j]==0)),
    all(h$reason!="none" | h$convergence==0),all(h$reason=="none" | h$convergence==1),
    max(abs(h$projected_gradient-h$native_grad)/(1+abs(h$native_grad)))<1e-10,
    max(abs(h$min_eigen-h$native_eig))<1e-10,
    !anyDuplicated(h$row_id),!anyDuplicated(r$row_id),!anyDuplicated(c0$row_id),
    setequal(r$row_id,h$row_id[cand]),setequal(c0$row_id,h$row_id[h$unknown|h$new]),
    setequal(p$row_id,c0$row_id),!anyNA(p$qualified),!anyDuplicated(p[c("row_id","test","attempt")]),
    all(table(p$row_id,p$test)[,"inner"]==40),all(table(p$row_id,p$test)[,"outer"]==2),
    all(p$test%in%c("inner","outer")),all(is.finite(p$delta_L[p$qualified])),
    all(is.finite(p$obs_max_abs[p$qualified])),all(is.finite(p$maj_max_abs[p$qualified])))
  for(t in list(r,c0,p)) {
    stopifnot(kn_split_guard_active())
    k <- match(t$row_id,h$row_id)
    for(b in c("case","index","new","unknown","setting","experiment","dataset_id","control_id","ref_code"))
      stopifnot(identical(as.character(t[[b]]),as.character(h[[b]][k])))
  }
  cat("Physical calls by native reason and PORT message\n")
  print(as.data.frame(table(h$reason[h$convergence==1])))
  print(table(h$port_message,h$convergence,useNA="ifany"))
  print(c(unexplained=sum(h$unknown),added=sum(h$new),overlap=sum(h$unknown & h$new),
          cases=nrow(c0),datasets=length(unique(c0$dataset_id)),physical=sum(h$convergence)))
  cat("Native reasons by case (pilot index only)\n")
  show <- function(x,cols) print(x[,cols,drop=FALSE],row.names=FALSE)
  show(h[!is.na(h$case),],c("case","index","experiment","setting","rate_id","start","arm","unknown","new",
       "reason","port_code","native_joint_diff","native_obj_diff","posterior_gap","native_grad","native_eig"))
  cat("Unexplained in prior health report\n")
  show(h[h$unknown,],c("case","stage_native","history_native","port_message","reason","posterior_gap","native_joint_diff"))
  minf <- function(x) if(any(is.finite(x)))min(x[is.finite(x)]) else NA_real_
  med <- function(x) if(any(is.finite(x)))median(x[is.finite(x)]) else NA_real_
  maxf <- function(x) if(any(is.finite(x)))max(x[is.finite(x)]) else NA_real_
  stats <- function(x) {
    stopifnot(kn_split_guard_active())
    a <- x$obs_max_abs
    data.frame(rows=nrow(x),cases=length(unique(x$row_id)),finite=sum(is.finite(a)),
      med=med(a),peak=maxf(a),maj_peak=maxf(x$maj_max_abs),all_peak=maxf(x$all_max_abs),
      uncounted=maxf(x$uncounted_max_abs),uncounted_n01=length(unique(x$row_id[which(x$uncounted_max_abs>.01)])),
      rms=maxf(x$obs_rmse),pair=maxf(x$obs_pair_max),pair_rms=maxf(x$obs_pair_rms),
      rho_min=minf(x$obs_rho),sd_max=maxf(x$obs_max_sd),n01=length(unique(x$row_id[which(a>.01)])),
      nSD=length(unique(x$row_id[which(x$obs_gt_sd>0)])),flips=length(unique(x$row_id[which(x$obs_flips>0)])))
  }
  r$primary <- r$setting%in%c("A2","B1","C1","D2")
  cat("Context only. Matched changes of prior by candidate / control warning and primary\n")
  print(do.call(rbind,lapply(split(r,interaction(r$convergence,r$ref_code,r$primary,drop=TRUE)),stats)))
  print(do.call(rbind,lapply(list(all_new=r[r$new,],new_primary=r[r$new&r$primary,],
      unknown_candidate=r[r$unknown,],neither=r[r$convergence==0&r$ref_code==0,]),stats)))
  show(r[r$new | r$unknown,],c("case","index","setting","all_max_abs","obs_max_abs","obs_rmse",
       "maj_max_abs","obs_max_sd","obs_pair_max","obs_rho","obs_cells_max"))
  a <- p[p$test=="inner",]
  b <- p[p$test=="outer",]
  m <- a[a$qualified,]
  u <- b[b$qualified,]
  d <- m[m$max_latent>=.001,]
  q <- m[m$delta_L<3,]
  v <- u[u$delta_L<3,]
  stopifnot(all(is.finite(m$delta_J)),all(m$inner_grad<1e-6 & m$inner_eig>0),
      all(u$inner_grad<1e-6 & u$inner_eig>=.002 & u$outer_grad<=.05 &
          abs(u$refit_gap)<=.001 & u$return_gap<.001),all(is.finite(p$stored_grad)),
      all(is.finite(p$stored_J)),all(is.finite(p$stored_L)),
      all(p$obs_n+p$uncounted_n==p$all_n),all(r$obs_n+r$uncounted_n==r$all_n))
  stopifnot(all(b$bad_value+b$bad_curvature==b$rejected),all(b$rejected<=b$evals),
            all(b$search_code%in%0:1))
  for(k in c("stored_J","stored_L","stored_grad","stored_eig","all_n","obs_n","maj_n","uncounted_n")) {
    stopifnot(kn_split_guard_active(),all(p[[k]]==p[[k]][match(p$row_id,p$row_id)]))
  }
  cat("Same-prior diagnostics. Values are per probe with case count shown. Observation metrics unless labeled.\n")
  groups <- list(stored=a[a$kind=="stored",],initial=a[a$kind=="init",],modes=m,distinct=d,comparable=q,
         flat=m[m$inner_eig<1e-6,],distinct_light=d[d$delta_L<3,],
         better_L=m[m$delta_L< -0.001,],better_J=m[m$delta_J< -0.001,],inner_failed=a[!a$qualified,],
         reopt=u,reopt_comp=v,reopt_better=u[u$delta_L< -0.001,],rejected=b[!b$qualified,])
  print(do.call(rbind,lapply(groups,stats)))
  print(table(b$qualified,b$recheck,useNA="ifany"))
  cat("Scale search termination. Code 0 step tolerance, code 1 evaluation budget\n")
  print(table(b$qualified,b$search_code,useNA="ifany"))
  zero <- function(x) {
    i <- !duplicated(x$row_id)
    colSums(x[i,c("all_n","obs_n","maj_n","uncounted_n","all_zero_sd","obs_zero_sd","maj_zero_sd","uncounted_zero_sd")])
  }
  cat("State denominators and zero SD by distinct original fit or repeated matched reference per candidate\n")
  print(rbind(same_prior=zero(p),by_candidate=zero(r)))
  show(a[a$kind=="stored",],c("case","stored_J","stored_L","obs_n","maj_n","uncounted_n","all_zero_sd","obs_zero_sd","maj_zero_sd","uncounted_zero_sd"))
  show(b,c("case","kind","qualified","recheck","search_code","evals","rejected","bad_value","bad_curvature","refit_gap","return_gap"))
  for(w in c("unknown","new","primary")) {
    stopifnot(kn_split_guard_active())
    g <- if(w=="primary") h$row_id[h$setting%in%c("A2","B1","C1","D2")] else h$row_id[h[[w]]]
    cat("Within",w,"\n")
    print(do.call(rbind,lapply(groups[c("comparable","better_J","reopt_comp","rejected")],
                                function(z)stats(z[z$row_id%in%g,]))))
  }
  cat("Per-case evidence at fixed priors. Maxima for comparable qualified probes, separate rejected scale results.\n")
  per <- do.call(rbind,lapply(c0$case,function(i) {
    stopifnot(kn_split_guard_active())
    ai <- a[a$case==i,]
    original <- ai[ai$kind=="stored",]
    mi <- m[m$case==i,]
    qi <- q[q$case==i,]
    vi <- v[v$case==i,]
    ui <- u[u$case==i,]
    bi <- b[b$case==i & !b$qualified,]
    ji <- mi[mi$delta_J< -0.001,]
    data.frame(case=i,grad=original$stored_grad,eig=original$stored_eig,
      self=original$qualified && original$max_latent<.001,self_L=original$delta_L,
      self_obs=original$obs_max_abs,ok=nrow(mi),modes=length(unique(mi$cluster)),
      min_L=minf(mi$delta_L),min_J=minf(mi$delta_J),betterJ=maxf(ji$obs_max_abs),
      comp=nrow(qi),inner=maxf(qi$obs_max_abs),major=maxf(qi$maj_max_abs),rho=minf(qi$obs_rho),
      reopt=nrow(ui),min_reL=minf(ui$delta_L),comp_re=nrow(vi),outer=maxf(vi$obs_max_abs),
      reject=maxf(bi$obs_max_abs))
  }))
  print(per,row.names=FALSE)
  print(c(self_returns=sum(per$self),stored_large_grad=sum(per$grad>=1e-6),ok40=sum(per$ok==40),
          multi=sum(per$modes>1),no_valid_outer=sum(per$reopt==0),no_comp_outer=sum(per$comp_re==0),
          no_comp_inner=sum(per$comp==0),zeros=sum(r$obs_zero_sd)))
  cols <- c("case","kind","attempt","qualified","delta_L","delta_J","inner_grad","inner_eig",
            "outer_grad","max_logscale","obs_max_abs","maj_max_abs","all_max_abs","obs_max_sd",
            "uncounted_max_abs","obs_cells_max","obs_before","obs_after","obs_sd_at_max","obs_pair_max","obs_rho","obs_flips")
  cat("Outer probes, including rejected endpoints\n")
  show(b,cols)
  cat("Largest observed shift per case at fixed scales, comparable or better joint\n")
  x <- m[m$delta_L<3 | m$delta_J< -0.001,]
  x <- x[order(x$case,-x$obs_max_abs),]
  show(x[!duplicated(x$case),],cols)
  cat("Uncertainty and contrasts for comparable endpoints by setting\n")
  y <- rbind(q,v)
  if(nrow(y)) print(do.call(rbind,lapply(split(y,interaction(y$experiment,y$setting,y$test,drop=TRUE)),stats)))
  stopifnot(kn_split_guard_active())
  invisible(per)
}
