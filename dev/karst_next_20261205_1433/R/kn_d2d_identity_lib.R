# O-L1d R2a. Pure helpers. Each role runs in its own single-library process.
d2i_hex <- function(x) is.character(x) && length(x)>0L && !anyNA(x) && all(grepl("^[0-9a-f]{64}$",x))
d2i_same <- function(a,b,field) {
  if (!identical(a,b,num.eq=FALSE,single.NA=FALSE)) stop("Identity mismatch in ",field,call.=FALSE)
}
# kn_dev_rows resets R row names on every read. Compare every real field,
# including the ordered task/index, on that same representation.
d2i_key_table <- function(x) {
  stopifnot(is.data.frame(x),"split" %in% names(x),all(x$split=="development"),!anyDuplicated(names(x)))
  rownames(x) <- NULL
  x
}
d2i_keys <- function(x,s,keys) {
  stopifnot(!anyDuplicated(names(x)),!anyDuplicated(names(s)),all(x$split=="development"),identical(x$chunk,seq_len(nrow(x))),
            all(x$beta_own==KR2$beta_levels[x$rate_id]),all(x$n_tp==2L))
  d2i_same(d2d_allocate(x)$identity_case,x$identity_case,"radix allocation")
  expected <- d2d_controls(x)
  for (k in names(expected)) d2i_same(expected[[k]],s[[k]],k)
  for (k in c("trial","identity_case","interval_days","train_file_sha256","counts_sha256",
              "domain_sha256","nodes_sha256","reference","n_states"))
    d2i_same(x[[k]][s$chunk],s[[k]],k)
  for (k in c("b7_sha256","starts_file_sha256"))
    d2i_same(ifelse(s$start=="B7b",x[[k]][s$chunk],NA_character_),s[[k]],k)
  sub <- s[s$identity_case,]
  sub$task <- seq_len(nrow(sub))
  r <- d2i_key_table(keys)
  d2i_same(d2i_key_table(sub),r,"identity vs screens")
  stopifnot(nrow(r)==57L,!anyDuplicated(names(r)),!anyDuplicated(r$row_id),
            sum(r$trial=="iso")==44L,sum(r$trial=="null")==13L,
            identical(r$start,rep(c("plain","B7b"),c(37L,20L))),
            all(r$rate_id!="lit4" | r$start=="plain"),identical(r[["source_status"]],rep("ok",57L)))
  for (pair in list(c("control_id","row_id"),c("control_key","seed_key"),c("control_variant","variant"),
                    c("control_seed","seed"),c("source_id","row_id"),c("source_variant","variant"),c("source_seed","seed")))
    d2i_same(r[[pair[1]]],r[[pair[2]]],pair[1])
  r$dataset_sha256 <- x$dataset_sha256[r$chunk]
  for (k in c("source_sha256","source_run_sha256","source_code","source_library","train_file_sha256",
              "counts_sha256","domain_sha256","nodes_sha256","dataset_sha256"))
    stopifnot(d2i_hex(r[[k]]),length(r[[k]])==57L)
  for (k in c("b7_sha256","starts_file_sha256")) stopifnot(d2i_hex(r[[k]][r$start=="B7b"]))
  r
}
d2i_schedule <- function(r,builds) {
  stopifnot(nrow(r)==57L,identical(r$task,1:57),identical(r[["source_status"]],rep("ok",57L)))
  y <- r[rep(1:57,2),]
  y$index <- 1:114
  y$role <- rep(c("source","off"),each=57L)
  y$library <- rep(c("base","oracle","l1r1"),c(37L,20L,57L))
  y$build_sha256 <- unname(builds[y$library])
  stopifnot(d2i_hex(y$build_sha256),length(unique(y$build_sha256))==3L,
            all(y$library==ifelse(y$role=="off","l1r1",ifelse(y$start=="plain","base","oracle"))))
  d2i_key_table(y)
}
d2i_call <- function(ct,b7,beta,key,seed) {
  stopifnot(identical(names(ct),c("counts","times")),identical(ct,kn_e2_counts_times(ct)),
            is.double(ct$counts),ncol(ct$counts)==2L,ct$times[1L]==0,diff(ct$times)>0,
            identical(kn_run2_seed(key),seed),length(beta)==1L,is.finite(beta),beta>0)
  input <- list(train=list(counts=ct$counts),beta=beta,seed_key=key,seed=seed)
  if (is.null(b7)) kn_e2_run_karst(input,NULL) else
    kn_d2_e2_karst(input,NULL,oracle_args=list(initial_prior_override=b7))
}
# Source records discard state. Check every stored common numerical field on
# both replays, then fingerprint all state (only wall time is removed).
d2i_parts <- c("fit","mode","objective","scales","prediction","uncertainty","map","domain","convergence","seeds")
d2i_evidence <- function(r,z,a,nodes) {
  d2d_fields(a,c("status","seed_key","seed","beta_given","convergence","map_status","minobs"),
             c("map","no_map_reason","domain","prediction","extra"))
  d2d_fields(z,c("status","convergence","minobs"),c("map","state","domain","prediction","extra"))
  stopifnot(identical(r$source_status,"ok"),identical(a$status,"ok"),identical(z$status,"ok"),
            identical(r$seed_key,a$seed_key),identical(r$seed,a$seed),identical(a$beta_given,r$beta_fit),
            identical(kn_run2_seed(a$seed_key),a$seed),length(nodes)>0L,!anyNA(nodes),!anyDuplicated(nodes))
  kn_run2_check_fit_result(z,"karst")
  kn_run2_check_prediction(z$prediction,nodes)
  f <- z$state$fit
  d <- f$diagnostics
  d2d_fields(d,c("objective","posterior_objective","convergence","history","n_states","seconds"))
  d2d_fields(f$posterior,"theta1",c("zeta","g","coef","log_scale"))
  valid <- function(v) is.numeric(v) && length(v)>0L && all(is.finite(v))
  stopifnot(valid(d$objective),valid(d$posterior_objective),valid(f$trend$scales),
            all(vapply(f$posterior,valid,logical(1))),length(f$posterior$g)==r$n_states,
            identical(as.integer(d$convergence),z$convergence),d$n_states==r$n_states,
            identical(f$data$beta,r$beta_fit),!any(c("ol1d","residual_wide","neighbourhood_scale",
              "driver_chromosomes","parent_shift") %in% names(f$settings)))
  cross <- r$start=="B7b"
  stopifnot(identical("initial_prior_override" %in% names(f$settings),cross),
            identical(kn_d2_frame_sha256(f$settings[["initial_prior_override"]]),r$b7_sha256))
  labels <- as.character(f$summary$karyotype)
  dom <- list(labels=labels,reference=which.max(f$summary$count_t0+f$summary$count_t1))
  stopifnot(length(labels)==r$n_states,!anyDuplicated(labels),identical(d2d_sha(labels),r$domain_sha256),
            identical(labels[[dom$reference]],r$reference),setequal(labels,z$domain))
  for (k in c("fitness","sd","sd_model")) {
    v <- z$prediction[[k]]
    stopifnot(is.numeric(v),length(v)==length(nodes),any(is.finite(v)))
  }
  for (k in c("status","prediction","domain","convergence","map","minobs")) d2i_same(a[[k]],z[[k]],k)
  d2i_same(a$map_status,if (is.null(z$map)) "none" else "ok","map status")
  d2i_same(a$no_map_reason,if (is.null(z$map)) z[["no_map_reason"]] else NA_character_,"map reason")
  seeds <- list(fit_seed=r$seed,as_alfak_seed=kn_e2_subseed(r$seed_key,"as_alfak"))
  for (k in names(seeds)) {
    d2i_same(a$extra[[k]],seeds[[k]],k)
    d2i_same(z$extra[[k]],seeds[[k]],k)
  }
  d2d_fields(a$extra,c("nboot","n0","nb","as_alfak_seed_arg"))
  for (k in c("nboot","n0","nb","as_alfak_seed_arg","rng"))
    d2i_same(a$extra[[k]],z$extra[[k]],k)
  if (cross) {
    d2i_same(a$extra[["scales"]],f$trend$scales,"stored scales")
    d2i_same(a$extra[["history"]],d$history,"stored history")
    d2i_same(a$extra[["oracle_arguments"]],"initial_prior_override","B7b only")
    d2i_same(a$extra[["option_diagnostics"]],d["initial_prior_override"],"B7b diagnostics")
  }
  f$diagnostics$seconds <- NULL
  parts <- list(fit=f,mode=f$posterior,objective=d[c("objective","posterior_objective")],scales=f$trend$scales,
                prediction=z$prediction,uncertainty=z$prediction[c("sd","sd_model")],map=list(z$map,a$no_map_reason),
                domain=z$domain,convergence=z$convergence,seeds=seeds)
  stopifnot(identical(names(parts),d2i_parts))
  list(dom=dom,hash=vapply(parts,d2d_sha,""))
}
d2i_verify <- function(a,r,pin) {
  d2d_fields(a,c("plan_sha256","status","job","memory","seconds","peak_mb"),c("row","hash","warnings"))
  d2i_same(d2i_key_table(a$row),d2i_key_table(r),"entire scheduled key and build")
  stopifnot(identical(a$plan_sha256,pin),identical(a$status,"ok"),identical(r$source_status,"ok"),
            identical(names(a$hash),d2i_parts),d2i_hex(a$hash),is.character(a$warnings),
            a$memory %in% c("32G","128G","256G","512G","1000G"),is.finite(a$seconds),a$seconds>=0,is.finite(a$peak_mb),a$peak_mb>0)
  a
}
d2i_compare <- function(receipts,y,pin) {
  stopifnot(nrow(y)==114L,length(receipts)==114L,identical(y$index,1:114),
            identical(y$role,rep(c("source","off"),each=57L)),
            identical(y$library,rep(c("base","oracle","l1r1"),c(37L,20L,57L))))
  checks <- lapply(1:114,function(i) d2i_verify(receipts[[i]],y[i,],pin))
  for (i in 1:57) {
    a <- checks[[i]]; b <- checks[[57L+i]]
    fields <- setdiff(names(y),c("index","role","library","build_sha256"))
    for (k in fields) d2i_same(a$row[[k]],b$row[[k]],k)
    stopifnot(a$row$build_sha256!=b$row$build_sha256)
    for (k in d2i_parts) d2i_same(a$hash[[k]],b$hash[[k]],paste("key",i,k))
  }
  invisible(TRUE)
}
