# The pair template uses the default optimizer bounds when no explicit bounds are supplied.
at_scale_bound <- function(free,bounds=NULL) {
  if(is.null(bounds)) bounds <- list(lower=log(1e-4),upper=log(.5))
  stopifnot(length(bounds$lower) %in% c(1L,length(free)),length(bounds$upper) %in% c(1L,length(free)),
            all(is.finite(free)),all(is.finite(bounds$lower)),all(is.finite(bounds$upper)))
  abs(free-bounds$lower)<1e-8 | abs(free-bounds$upper)<1e-8
}
# Dense Gaussian reference for all unchanged TMB terms. Replace every fixed
# unit-SD residual by the independently integrated scalar log density, score,
# curvature or expected precision, at its actual residual.
dense_check <- function(f,k,selected,key,term=reference) {
  r <- ns$sparse_joint_rebuild(f)
  p <- r$problem
  E <- r$objective$env
  u <- E$par
  H <- as.matrix(E$spHess(u,random=TRUE))
  a <- matrix(0,nrow(p$tmb_data$design),length(u))
  a[,names(u)=="g"] <- diag(nrow(a))
  a[,names(u)=="coef"] <- -p$tmb_data$design
  e <- as.numeric(a%*%u)
  sig <- unname(f$trend$scales["residual"])
  moments <- vapply(seq_along(e),function(i)
    if(i %in% selected) term(k,e[i],sig) else mix(e[i],sig,sig^2,1),numeric(11))
  dd <- p$tmb_data
  dd$residual_scale_mode[] <- 1L
  dd$residual_scale_value[] <- 1
  pars <- p$parameters
  pars[names(f$posterior)] <- f$posterior
  map <- p$map
  map$log_scale <- factor(rep(NA,4))
  model <- function(dat) MakeADFun(dat,pars,map=map,random=p$random,DLL="karst",silent=TRUE)$env
  fixed <- model(dd)
  stopifnot(identical(names(fixed$par),names(u)))
  J <- drop(fixed$f(u,order=0L))+sum(dnorm(e,log=TRUE)-moments[1,])
  G <- as.numeric(fixed$f(u,order=1L))+drop(crossprod(a,-moments[2,]-e))
  curvature <- function(baseline,delta) as.matrix(baseline)+crossprod(a,delta*a)
  Href <- curvature(fixed$spHess(u,random=TRUE),-moments[4,]-1)
  rr <- r$objective$report(u)
  dd$y0 <- exp(u[names(u)=="zeta"])
  dd$y1 <- exp(as.numeric(rr$log_intensity1))
  dd$balance_offset <- as.numeric(rr$balance_residual)
  I <- curvature(model(dd)$spHess(u,random=TRUE),moments[11,]-1)
  V <- solve(I)
  vr <- diag(a%*%V%*%t(a))
  ss <- r$solver
  vd <- ss$solve(diag(length(u)))
  set.seed(km_seed(paste0(key,"|cov-draw")))
  z <- matrix(rnorm(length(u)*5L),length(u),5L)
  set.seed(km_seed(paste0(key,"|cov-draw")))
  draws <- ss$draw(5L)
  # A square-root draw has exactly the normal Gram matrix in the precision
  # metric, even though the sparse and dense factorizations differ.
  err <- function(x,y) max(scaled(x,y))
  stat <- ns$ol1d_summary(f)
  L <- J+sum(log(diag(chol(Href))))-length(u)*log(2*pi)/2
  checks <- c(joint=err(drop(E$f(u,order=0L)),J),gradient=err(as.numeric(E$f(u,order=1L)),G),
   H=err(H,Href),L=err(f$diagnostics$posterior_objective,L),q=err(stat$q,moments[11,]),
   e=err(stat$e,e),sigma=err(stat$sigma,sig),dense_inverse=err(vd,V),
   log_birth_sd=err(f$summary$log_birth_sd,sqrt(diag(V)[names(u)=="g"])),
   residual_var=err(diag(a%*%vd%*%t(a)),vr),draw=err(crossprod(draws,I%*%draws),crossprod(z)))
  if(!length(selected)) {
    scr <- ns$ol1d_screen(f,Inf,block=2)
    Z <- abs(e)/sqrt(vr)
    stopifnot(scr$ok,identical(scr$states$karyotype,dom$labels),length(scr$labels)==0L,
       !length(ns$ol1d_screen(f,scr$M,block=2)$labels),
       identical(ns$ol1d_screen(f,0,block=1)$labels,dom$labels[Z>0]))
    checks <- c(checks,screen_var=err(scr$states$variance,vr),screen_Z=err(scr$states$Z,Z),
                screen_M=err(scr$M,max(Z)))
    broken <- f
    broken$posterior$g[1] <- Inf
    fallback <- ns$ol1d_screen(broken)
    stopifnot(identical(fallback$ok,FALSE),is.na(fallback$M),length(fallback$labels)==0)
    broken <- f
    broken$summary$karyotype <- rev(dom$labels)
    stopifnot(inherits(tryCatch(ns$ol1d_screen(broken),error=identity),"error"))
  } else {
    stopifnot(identical(which(stat$selected),as.integer(selected)),
              inherits(tryCatch(ns$ol1d_screen(f),error=identity),"error"))
  }
  bounds <- p$scale_bounds
  free <- f$posterior$log_scale[!is.na(p$map$log_scale)]
  boundary <- at_scale_bound(free,bounds)
  list(Href=Href,checks=checks,free=free,boundary=boundary,J=J,L=L,u=u,H=H,g=G,q=stat$q,v=vr,sd=sqrt(diag(V)),
       emin=min(eigen(H,symmetric=TRUE,only.values=TRUE)$values),e=e,sig=sig)
}
interior <- function(f) {
  p <- ns$sparse_joint_problem(f$data,f$settings)
  o <- MakeADFun(p$tmb_data,p$parameters,map=p$map,random=p$random,DLL="karst",
    silent=TRUE,inner.control=f$settings$inner_control)
  z <- c(-4.5,-4.3,-2.9)
  L <- as.numeric(o$fn(z)); E <- o$env
  u <- E$last.par[E$random]
  ns$sparse_joint_fix_inner_start(E,u)
  gr <- as.numeric(o$gr(z))
  H <- as.matrix(E$spHess(E$last.par,random=TRUE))
  detterm <- sum(log(diag(chol(H))))-length(u)*log(2*pi)/2
  lp <- as.numeric(E$f(E$last.par,order=0L))+detterm
  result <- do.call(rbind,lapply(c(2e-4,1e-4),function(h) {
    delta <- diag(h,length(z))
    vals <- apply(cbind(delta,-delta),2,function(d) {
       v <- as.numeric(o$fn(z+d))
       c(v,max(abs(E$last.par[E$random]-u)))
    })
    fd <- (vals[1,1:3]-vals[1,4:6])/(2*h)
    data.frame(step=h,coord=1:3,reference=fd,gradient=gr,error=scaled(gr,fd),
      max_mode_shift=pmax(vals[2,1:3],vals[2,4:6]),laplace_assembly_error=scaled(lp,L))
  }))
  list(rows=result,L=L,u=u,g=gr)
}
mode_check <- function(f,id,arm) {
  s <- mm_setup(f)
  key <- paste0("OL1d|starts|synthetic-tie|",arm)
  seed <- km_seed(key)
  # km_seed prepends karst_next|. Confirm the exact hashed text independently.
  hashed_key <- paste0("karst_next|",key)
  h <- digest(hashed_key,algo="sha256",serialize=FALSE)
  seed_check <- (strtoi(substr(h,1,4),16L)*65536+strtoi(substr(h,5,8),16L)) %% 2147483647
  stopifnot(seed==seed_check)
  starts <- mm_starts(s,seed)$starts
  ends <- lapply(starts,function(z)mm_search(s,z$u))
  clusters <- mm_modes(s,ends)
  self <- ends[[1]]
  ret <- is.finite(self$value) && max(abs(self$u-s$u0))<1e-3
  base <- if(ret) self$value else s$posterior_objective
  J <- mm_joint(s,s$stored)
  st <- data.frame(id=id,start=seq_along(ends),seed=seed,key=hashed_key,
     type=vapply(starts,'[[',"","type"),value=vapply(ends,'[[',0,"value"),
     grad=vapply(ends,'[[',0,"grad"),min_eigen=vapply(ends,'[[',0,"min_eigen"),
     is_mode=clusters$ok,cluster=clusters$cluster)
  reps <- do.call(rbind,lapply(seq_along(clusters$reps),function(i) {
     cmp <- mm_compare(s,clusters$reps[[i]],base,J)
     data.frame(id=id,mode=i,hits=sum(clusters$cluster==i,na.rm=TRUE),
                as.data.frame(cmp[setdiff(names(cmp),"top")]))
  }))
  stat <- list(id=id,n_latent=length(s$latent),n_states=s$n,n_major=s$n_major,
    stored=list(grad=mm_grad(s,s$stored),min_eigen=ns$sparse_joint_inner_min_eigen(s$env,s$stored),
       self_return=ret,L0_source=if(ret)"search" else "fit"),starts=st,modes=reps,
    mode_u=lapply(clusters$reps,'[[',"u"),self=s$self,weight=s$weight,cells=s$y,g_index=s$g_index)
  list(starts=st,reps=reps,summary=kn_d5_modes_class(stat))
}
