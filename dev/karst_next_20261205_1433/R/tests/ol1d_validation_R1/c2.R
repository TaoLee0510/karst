source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
stopifnot(task=="c2",kn_split_guard_active())
# Write each intermediate separately; even an interrupted job retains its latest
# completed component. All inputs are the versioned toy fixture and frozen keys.
dir <- file.path(out,"c2_detail")
stopifnot(!file.exists(dir),dir.create(dir))
holds <- list()
save_object <- function(name,x) {
  path <- file.path(dir,paste0(name,".txt"))
  stopifnot(!file.exists(path))
  dput(x,file=path,control=c("keepNA","keepInteger","showAttributes","hexNumeric"))
}
gate <- function(id,test,ok,detail="") {
  path <- file.path(dir,"decisions.tsv")
  write.table(data.frame(id=id,test=test,ok=ok,detail=detail),path,sep="\t",row.names=FALSE,
              append=file.exists(path),col.names=!file.exists(path))
  if(!isTRUE(ok)) holds[[paste(id,test)]] <<- detail
}
capture_phase <- function(id,phase,fn) {
  tryCatch(fn(),error=function(e) {
    if(inherits(e,c("kn_sealed_split_read","kn_sealed_read","kn_outside_allowed_read")))stop(e)
    gate(id,phase,FALSE,conditionMessage(e))
    NULL
  })
}
fixed <- function(f,n) {
  z <- f;z$settings$ol1d$order <- n
  r <- ns$sparse_joint_rebuild(z)
  E <- r$objective$env; u <- E$par
  H <- as.matrix(E$spHess(u,random=TRUE))
  eig <- eigen(H,symmetric=TRUE)
  J <- as.numeric(E$f(u,order=0L))
  ld <- if(min(eig$values)>0)sum(log(diag(chol(H)))) else NA_real_
  list(u=u,free_scales=f$posterior$log_scale,grad=as.numeric(E$f(u,order=1L)),H=H,
       eigen=eig$values,flattest=eig$vectors[,length(u)],J=J,half_logdet=ld,
       L=J+ld-length(u)*log(2*pi)/2,positive=min(eig$values)>0)
}
profile <- function(f,point,from) {
  p <- ns$sparse_joint_problem(f$data,f$settings)
  z <- f$posterior$log_scale[!is.na(p$map$log_scale)]
  o <- MakeADFun(p$tmb_data,p$parameters,map=p$map,random=p$random,DLL="karst",silent=TRUE,
                 inner.control=f$settings$inner_control)
  en <- o$env
  if(from=="stored")ns$sparse_joint_fix_inner_start(en,point$u) else ns$sparse_joint_fix_inner_start(en)
  L <- as.numeric(o$fn(z)); u <- en$last.par
  J <- as.numeric(en$f(u,order=0L));H <- as.matrix(en$spHess(u,random=TRUE))
  eig <- eigen(H,symmetric=TRUE,only.values=TRUE)$values
  v <- u[en$random]; nj <- length(v)
  inner <- as.numeric(en$f(u,order=1L))[en$random]
  reconstructed <- if(min(eig)>0)J+sum(log(diag(chol(H))))-nj*log(2*pi)/2 else NA_real_
  ns$sparse_joint_fix_inner_start(en,v)
  gr <- as.numeric(o$gr(z))
  list(start=from,z=z,mode=v,J=J,H=H,eigen=eig,inner_gradient=inner,
       laplace_reported=L,laplace_from_H=reconstructed,outer_gradient=gr,
       max_latent_displacement=max(abs(v-point$u)),
       delta_from_stored_L=L-point$L,delta_from_optimizer=L-f$diagnostics$objective)
}
for(key_case in c("validation","warning")) {
  stopifnot(kn_split_guard_active())
  for(n in c(8L,16L,24L)) {
    stopifnot(kn_split_guard_active())
    id <- paste0(key_case,"_",n)
    key <- if(key_case=="validation") new_key(TRUE) else "karst_next|OL1d|synthetic|C2|TRUE|FALSE"
    seed <- if(key_case=="validation")kn_run2_seed(key) else
      strtoi(substr(digest(key,algo="sha256",serialize=FALSE),1,7),16L)
    set.seed(seed)
    warnings <- character()
    f <- capture_phase(id,"fit",function()withCallingHandlers(do.call(karst::fit_sparse_joint,
      c(list(Y,dt=11,beta=beta),arguments(TRUE,"C2","singleton",n))),warning=function(w){
        warnings <<- c(warnings,conditionMessage(w));invokeRestart("muffleWarning")}))
    if(is.null(f))next
    # Persist optimizer reasons verbatim, both objectives, all history candidates,
    # exact coordinates and gradients before attempting any dense factorization.
    diag <- f$diagnostics
    save_object(paste0(id,"_optimizer"),list(key=key,seed=seed,order=n,history=f$settings$history,
      warnings=warnings,posterior=f$posterior,diagnostics=diag))
    reasons <- diag$optimisation$reasons
    gate(id,"original warning signature",setequal(reasons,c("near-singular inner Hessian","gradient not small")) &&
      length(reasons)==2L && identical(as.integer(diag$convergence),1L) && f$settings$history==11,
      paste(c(warnings,reasons),collapse=" | "))
    points <- list()
    for(ord in unique(c(n,16L,24L))) {
      stopifnot(kn_split_guard_active())
      at <- capture_phase(id,paste0("fixed_",ord),function()fixed(f,ord))
      if(is.null(at))next
      save_object(paste0(id,"_fixed_",ord),at)
      gate(id,paste0("positive finite fixed_",ord),at$positive &&
        all(is.finite(c(at$J,at$L,at$grad,at$H,at$u))))
      points[[as.character(ord)]]<-at
    }
    at <- points[[as.character(n)]]
    if(!is.null(at)) {
      gate(id,"reported stored Laplace vs explicit",scaled(diag$posterior_objective,at$L)<=1e-7,
        paste("signed delta",format(diag$posterior_objective-at$L,digits=17)))
      gate(id,"optimizer vs stored native reproduction tolerance",
           abs(diag$objective-at$L)<=ns$sparse_joint_convergence_tolerance[["objective"]],
           paste("signed delta",format(diag$objective-at$L,digits=17)))
      for(from in c("stored","initial")) {
        stopifnot(kn_split_guard_active())
        v <- capture_phase(id,paste0("refit_from_",from),function()profile(f,at,from))
        if(is.null(v))next
        save_object(paste0(id,"_reoptimized_",from),v)
        gate(id,paste0("refit_assembly_",from),all(is.finite(c(v$J,v$laplace_reported,
               v$laplace_from_H,v$outer_gradient))) && scaled(v$laplace_reported,v$laplace_from_H)<=1e-7)
      }
    }
    aa <- points[["16"]];bb <- points[["24"]]
    if(!is.null(aa)&&!is.null(bb)) for(field in c("J","L","grad","H","u")) {
      stopifnot(kn_split_guard_active())
      discrepancy <- max(scaled(aa[[field]],bb[[field]]))
      gate(id,paste0("same fixed 16/24 ",field),is.finite(discrepancy)&&discrepancy<=1e-7,
           format(discrepancy,digits=17))
    }
    dense <- capture_phase(id,"independent_dense",function()
      dense_check(f,"C2",1L,key,term=if(n==8L)coarse_rule else reference))
    if(!is.null(dense)) {
      save_object(paste0(id,"_independent"),dense)
      gate(id,"direct fixed reference",all(is.finite(dense$checks))&&max(dense$checks)<=1e-7,
           paste(names(which.max(dense$checks)),format(max(dense$checks),digits=17)))
    }
    interior_check <- capture_phase(id,"interior",function()interior(f))
    if(!is.null(interior_check)) {
      save_object(paste0(id,"_interior"),interior_check)
      q <- interior_check$rows
      gate(id,"interior step-halved derivatives",all(is.finite(unlist(q)))&&max(q$error)<=1e-4 &&
           max(q$laplace_assembly_error)<=1e-7 && max(q$max_mode_shift)<1e-3)
    }
    peaks <- capture_phase(id,"peaks",function(){
      ctx <- mm_setup(f)
      init <- mm_starts(ctx,km_seed("OL1d|starts|synthetic-tie|oracle"))$starts
      ends <- lapply(init,function(s)mm_search(ctx,s$u))
      clustered <- mm_modes(ctx,ends)
      list(stored=ctx$stored,ends=ends,clusters=clustered)
    })
    if(!is.null(peaks))save_object(paste0(id,"_mode_endpoints"),peaks)
  }
}
cat("C2 explicit HOLD findings:",length(holds),"\n")
if(length(holds)){print(holds);quit(save="no",status=42L)}
