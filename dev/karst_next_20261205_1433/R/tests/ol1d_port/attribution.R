# Site-local continuation of pinned synthetic diagnostics. Preserve the failed joint match.
source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
source("R/tests/ol1d_ext/trace_calls.R")
source("R/tests/ol1d_ext/trace_geometry.R")
stopifnot(task=="c2",kn_split_guard_active(),!isTRUE(getOption("karst.convergence_restarts")))
red <- platform=="Linux"
stopifnot(identical(hash,if(red)"8601093a7841bcf1dfe67d94de9500667df22014e296f6bb12f10136dca0e971" else
    "dae5498b36cca6f8434ed6a222b76d20a597ea4159043c5834d35c83d514b37e"))
root <- file.path("log/OL1d_20261215",if(red)"extension.AczkwBsO" else "extension.NyBmVoAU")
bm <- file.path(root,"binary.sha256")
stopifnot(digest(file=bm,algo="sha256")==if(red)
 "cd449a9473c1f767d23378996f2b3664be3e8cacea6a7aea7a51bffbfd9a4095" else
 "db11f0cb4f6d6a9ce288e7f67f2fca043d5793c72cde594da98f73af310d63f1")
pins <- readLines(bm)
stopifnot(length(pins)==16L,!anyDuplicated(substring(pins,67)))
ids <- c("validation_16","validation_24","warning_16","warning_24")
no_split <- function(x) {
  if(is.list(x)) {
    stopifnot(!"split"%in%names(x))
    invisible(lapply(x,no_split))
  }
  invisible(NULL)
}
get_toy <- function(id,kind) {
  stopifnot(kn_split_guard_active(),id%in%ids,kind%in%c("histories","endpoints"))
  p <- file.path(root,"trace",id,paste0(kind,".rds"))
  stopifnot(identical(normalizePath(p,mustWork=TRUE),file.path(normalizePath("."),p)),
    paste0(digest(file=p,algo="sha256"),"  ",p)%in%pins)
  x <- readRDS(p)
  no_split(x)
  x
}
eq <- tr_same_num
port <- function(b) {
  i <- 0L
  ans <- function(z,k) {
    i <<- i+1L
    r <- b$calls[[i]]
    stopifnot(k==r$kind,eq(z,r$z))
    tr_copy(r$result)
  }
  opt <- suppressWarnings(stats::nlminb(b$start,function(x)ans(x,"fn"),function(x)ans(x,"gr"),
    scale=b$scale,lower=b$lower,upper=b$upper,control=b$control))
  stopifnot(i==length(b$calls),identical(opt,b$optimum,num.eq=FALSE))
  opt
}
pairs <- evidence <- shifts <- list()
for(id in ids){
  stopifnot(kn_split_guard_active())
  ep <- get_toy(id,"endpoints")
  h <- get_toy(id,"histories")
  stopifnot(ep$schema==1L,identical(id,paste0(ep$role,"_",ep$order)),
            ep$fit$settings$history==11,ep$fit$diagnostics$convergence==1,
            ep$scientific_status=="HOLD",length(h)==6L,
            length(unique(vapply(h,function(k)fingerprint(k[names(k)!="history"]),"")))==1L)
  b <- h[[which(vapply(h,function(x)x$history==11,TRUE))]]
  opt <- port(b)
  stopifnot(eq(opt$objective,ep$fit$diagnostics$objective))
  fn <- which(vapply(b$calls,function(x)x$kind=="fn" && tr_finite_result(x$result),TRUE))
  ic <- fn[vapply(b$calls[fn],function(x)eq(x$result,opt$objective),TRUE)]
  iz <- fn[vapply(b$calls[fn],function(x)eq(x$z,opt$par),TRUE)]
  simultaneous <- intersect(ic,iz)
  split_return <- red && ep$order==16
  stopifnot(identical(!ep$trace_ok,split_return),identical(!length(simultaneous),split_return),
            length(ic)>0,length(iz)>0)
  if(split_return) {
    stopifnot(identical(unname(ic),73L),identical(unname(iz),81:82),opt$convergence==1L,
      grepl("false convergence",opt$message),eq(opt$objective,0x1.405146d131714p+4),
      all(vapply(b$calls[iz],function(x)eq(x$result,0x1.61e0fc2aa6fe6p+4) &&
                    eq(x$after$ok[b$random],ep$points$stored$u),TRUE)))
    point_name <- "closest_value"
    vi <- ic
  } else {
    point_name <- "optimizer"
    vi <- simultaneous[1]
  }
  a <- b$calls[[vi]]
  v <- ep$points[[point_name]]
  w <- ep$points$stored
  stopifnot(eq(v$z,a$z),eq(v$u,a$after$ok[b$random]),eq(w$z,opt$par),
            tr_delta(opt$objective,v$geometry$L)<=1e-7,
            tr_delta(ep$fit$diagnostics$posterior_objective,w$geometry$L)<=1e-7)
  pr <- ns$sparse_joint_problem(ep$fit$data,ep$fit$settings)
  inner <- ep$fit$settings$inner_control
  # Isolate the effect of scale differences from the effect of inner starts.
  other <- b$calls[[tail(iz,1)]]
  for(p in c("value","returned"))for(q in c("value","returned")){
    stopifnot(kn_split_guard_active())
    src <- if(p=="value")a else other
    at <- if(q=="value")a$z else opt$par
    obj <- tr_replay(pr,inner,at,src$before$input)
    stopifnot(obj$finite)
    if(p==q) stopifnot(eq(obj$result,src$result),eq(obj$u,src$after$ok[b$random]))
    geom <- tr_geometry(pr,inner,tr_point(at,obj$u,"crossed"))
    stopifnot(tr_delta(obj$result,geom$L)<=1e-7)
    shifts[[paste(id,p,q)]] <- data.frame(id=id,input=p,scales=q,J=geom$J,
      L=as.numeric(obj$result),eigen=geom$min_eigen,gradient=geom$max_joint_slope,
      to_value=max(abs(obj$u-v$u)),to_stored=max(abs(obj$u-w$u)))
  }
  evidence[[id]] <- data.frame(id=id,calls=length(b$calls),code=opt$convergence,message=opt$message,
    value_call=vi,scale_calls=paste(iz,collapse=","),simultaneous=length(simultaneous)>0,
    delta_scale=max(abs(v$z-w$z)),delta_u=max(abs(v$u-w$u)),optimizer=as.numeric(opt$objective),
    stored=w$geometry$L,delta_L=v$geometry$L-w$geometry$L,delta_J=v$geometry$J-w$geometry$J,
    weakest=log(v$geometry$min_eigen/w$geometry$min_eigen)/2)
  # Name the point by its exact scalar provenance. Retain trace_ok as recorded.
  names(ep$points)[names(ep$points)==point_name] <- "objective_call"
  ep$port_reproduced <- TRUE
  pairs[[id]] <- ep
}
save_table(do.call(rbind,evidence),"port_attribution")
save_table(do.call(rbind,shifts),"port_crossed")
print(do.call(rbind,evidence))
print(do.call(rbind,shifts))
stopifnot(kn_split_guard_active())
source("R/tests/ol1d_port/comparison.R")
