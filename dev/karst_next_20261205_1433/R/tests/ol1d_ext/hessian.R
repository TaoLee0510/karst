source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
source("R/kn_d2d_modes_fresh.R")
source("R/tests/ol1d_ext/relative_lib.R")
stopifnot(task=="c2",kn_split_guard_active())
# A factored positive matrix with changed values must never supply its old factor.
planted <- methods::as(forceSymmetric(Matrix::Diagonal(3,x=c(1,2,3))),"dsCMatrix")
planted_old <- Matrix::Cholesky(planted,LDL=FALSE)
stopifnot(length(planted@factors)>0L)
planted@x[1] <- -1
stopifnot(length(planted@factors)>0L, d2dx_eigen(planted)==0)
planted@x <- c(4,0.02,3)
stopifnot(abs(d2dx_eigen(planted)-0.02)<1e-7)
key <- "karst_next|OL1d|starts|synthetic-tie|oracle"
h <- digest(key,algo="sha256",serialize=FALSE)
seed <- km_seed("OL1d|starts|synthetic-tie|oracle")
stopifnot(seed==(strtoi(substr(h,1,4),16L)*65536+strtoi(substr(h,5,8),16L))%%2147483647)
canonical <- function(e)e[c("value","joint","grad","runs","u")]
fitrows <- endrows <- otherrows <- allstates <- list()
field <- function(x,what)vapply(x,'[[',0,what)
eq <- function(a,b)identical(a,b,num.eq=FALSE)
flag <- function(a,b) (is.na(a)!=is.na(b))|(!is.na(a)&!is.na(b)&a!=b)
# One new tape per arm. The original searches and classification run as shipped.
one <- function(f,id) {
  stopifnot(kn_split_guard_active())
  before <- fingerprint(numeric_fit(f))
  a <- mm_setup(f)
  b <- mm_setup(f)
  ast <- mm_starts(a,seed)$starts
  bst <- mm_starts(b,seed)$starts
  stopifnot(eq(ast,bst),length(ast)==40L,eq(a$stored,b$stored))
  old <- lapply(ast,function(k)mm_search(a,k$u))
  new <- lapply(bst,function(k)d2dx_search(b,k$u))
  stored_old <- ns$sparse_joint_inner_min_eigen(a$env,a$stored)
  stored_new <- d2dx_at(b,b$stored)
  orig <- d2dx_class(a,id,old,stored_old)
  fix <- d2dx_class(b,id,new,stored_new)
  ref <- mode_check(f,id,"oracle")
  stopifnot(eq(orig$summary,ref$summary),eq(ref$starts$min_eigen,orig$starts$min_eigen))
  same <- mapply(function(x,y)eq(canonical(x),canonical(y)),old,new)
  movement <- mapply(function(x,y)max(abs(mm_relative(a,x$u)-mm_relative(b,y$u))),old,new)
  byindex <- seq_along(new)
  tst <- mm_setup(f)
  check <- function(i) {
    u <- tst$stored
    u[tst$latent] <- new[[i]]$u
    M <- as.matrix(tst$env$spHess(u,random=TRUE))
    if(!all(is.finite(M))) return(NA_real_)
    min(eigen(M,symmetric=TRUE,only.values=TRUE)$values)
  }
  # Retain nonfinite searches as failed even when their last coordinates are finite.
  usable <- is.finite(field(new,"value"))
  dense <- detached <- reverse <- rep(NA_real_,40)
  for(i in byindex[usable]) {
    stopifnot(kn_split_guard_active())
    dense[i] <- check(i)
    u <- tst$stored
    u[tst$latent] <- new[[i]]$u
    detached[i] <- d2dx_rayleigh(tst$env$spHess(u,random=TRUE))
  }
  for(i in rev(byindex[usable])) {
    stopifnot(kn_split_guard_active())
    u <- tst$stored
    u[tst$latent] <- new[[i]]$u
    reverse[i] <- d2dx_at(tst,u)
  }
  st_dense <- min(eigen(as.matrix(tst$env$spHess(tst$stored,random=TRUE)),
                          symmetric=TRUE,only.values=TRUE)$values)
  with_dense <- Map(function(r,z){r$min_eigen<-z;r},new,dense)
  exact <- d2dx_class(tst,id,with_dense,st_dense)
  os <- orig$summary; fs <- fix$summary; ds <- exact$summary
  fields <- c("class","stored_flat","self_return","undetermined","other_modes","reference")
  shifts <- function(x,y)sum(flag(x$starts$is_mode,y$starts$is_mode) |
                             flag(x$starts$cluster,y$starts$cluster))
  summary <- data.frame(id=id,seed=seed,convergence=f$diagnostics$convergence,
    fit_hash=before,unchanged_fit=identical(before,fingerprint(numeric_fit(f))),
    original_class=os$class,fresh_class=fs$class,dense_class=ds$class,
    original_flat=os$stored_flat,fresh_flat=fs$stored_flat,dense_flat=ds$stored_flat,
    old_change=!eq(os[,fields],fs[,fields]),dense_change=!eq(fs[,fields],ds[,fields]),
    old_membership=shifts(orig,fix),dense_membership=shifts(fix,exact),
    stored_old=stored_old,stored_fresh=stored_new,stored_dense=st_dense,
    unchanged_search=all(same),n_failed=sum(!usable),n_ineligible=sum(!fix$starts$is_mode),
    max_relative_shift=max(movement[usable]),return_to_stored=fs$self_return)
  endpoints <- data.frame(id=id,start=byindex,type=vapply(ast,'[[',"","type"),
    finite=usable,bitwise_same=same,fitness_change=movement,
    L=field(new,"value"),J=field(new,"joint"),gradient=field(new,"grad"),
    old=field(old,"min_eigen"),detached=detached,fresh=field(new,"min_eigen"),dense=dense,reverse=reverse,
    old_ok=orig$starts$is_mode,fresh_ok=fix$starts$is_mode,dense_ok=exact$starts$is_mode,
    old_cluster=orig$starts$cluster,fresh_cluster=fix$starts$cluster,dense_cluster=exact$starts$cluster)
  # Report every genuinely distinct grouped endpoint, including B and C.
  z <- f$posterior$log_scale[!is.na(b$rb$problem$map$log_scale)]
  ref_point <- d2dx_point(f,list(u=b$stored,z=z),"stored")
  extra <- list(stored=ref_point)
  others <- do.call(rbind,lapply(seq_along(fix$groups$reps),function(k) {
    stopifnot(kn_split_guard_active())
    r <- fix$groups$reps[[k]]
    if(max(abs(b$u0-r$u))<1e-3)return(NULL)
    alt <- d2dx_point(f,list(u=r$u,z=z),paste0("mode_",k))
    extra[[paste0("mode_",k)]] <<- alt
    data.frame(id=id,classification=fs$class,hits=sum(fix$groups$cluster==k,na.rm=TRUE),
      delta_L=r$value-b$posterior_objective,d2dx_compare(ref_point,alt))
  }))
  list(summary=summary,ends=endpoints,other=others,states=data.frame(id=id,do.call(rbind,extra)))
}
for(cross in c(FALSE,TRUE))for(k in c("off",settings)){
  stopifnot(kn_split_guard_active())
  frames <- if(k=="off")"empty" else c("singleton","full")
  for(frame in frames)for(n in if(startsWith(k,"C"))c(16L,24L) else 16L) {
    stopifnot(kn_split_guard_active())
    id <- paste(k,frame,if(cross)"B7b" else "plain",n,sep=".")
    w <- character()
    f <- withCallingHandlers(direct(cross,arguments(cross,if(k=="off")NULL else k,frame,n)),
                  warning=function(v){w<<-c(w,conditionMessage(v));invokeRestart("muffleWarning")})
    test <- one(f,id)
    test$summary$warning <- paste(w,collapse=" | ")
    test$summary$reasons <- paste(f$diagnostics$optimisation$reasons,collapse=" | ")
    fitrows[[id]] <- test$summary
    allstates[[id]] <- test$states
    endrows[[id]] <- test$ends
    otherrows[[id]] <- test$other
    cat(id,test$summary$original_class,test$summary$fresh_class,"failed",test$summary$n_failed,"\n")
  }
}
cases <- do.call(rbind,fitrows)
endpoints <- do.call(rbind,endrows)
save_table(cases,"hessian_cases")
save_table(do.call(rbind,allstates),"mode_states")
save_table(do.call(rbind,otherrows),"mode_fitness")
save_table(endpoints,"hessian_endpoints")
good <- endpoints[endpoints$finite,,drop=FALSE]
cat("Cases",nrow(cases),"finite endpoints",nrow(good),"of",nrow(endpoints),"\n")
print(table(cases$original_class,cases$fresh_class))
print(c(cache_shift_gt_1e_7=sum(abs(good$old-good$detached)>1e-7),detached_gt_1e_7=sum(abs(good$detached-good$dense)>1e-7),old_gt_1e_7=sum(abs(good$old-good$dense)>1e-7),
        fresh_gt_1e_7=sum(abs(good$fresh-good$dense)>1e-7),
        old_max=max(abs(good$old-good$dense)),new_max=max(abs(good$fresh-good$dense)),
        forward_reverse=max(abs(good$fresh-good$reverse))))
stopifnot(nrow(cases)==50,nrow(endpoints)==2000,all(cases$unchanged_fit),
          all(cases$unchanged_search),all(cases$max_relative_shift==0),
          all(cases$dense_membership==0),!any(cases$dense_change),
          all(abs(good$fresh-good$reverse)<1e-7),
          all(abs(good$fresh-pmax(0,good$dense))<1e-7),
          all(abs(cases$stored_fresh-pmax(0,cases$stored_dense))<1e-7))
cat("Independent fresh-factor tests complete. Historical differences retained for review.\n")
