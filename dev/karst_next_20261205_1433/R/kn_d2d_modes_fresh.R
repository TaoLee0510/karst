# O-L1d repeated-mode diagnostic. Never attach a Matrix factor to a TMB-owned matrix.
# The TMB sparsity pattern is constant. Its values can change in place.
d2dx_detach <- function(H) {
  if(is.null(H)) return(NULL)
  stopifnot(inherits(H,"dsCMatrix"))
  h <- methods::new("dsCMatrix",uplo=H@uplo,Dim=H@Dim,Dimnames=H@Dimnames,
                    i=H@i[],p=H@p[],x=H@x[],factors=list())
  stopifnot(!length(h@factors))
  h
}

d2dx_rayleigh <- function(H) {
  snapshot <- d2dx_detach(H)
  ns <- asNamespace("karst")
  ns$sparse_joint_inner_min_eigen(list(spHess=function(...)snapshot), numeric(0))
}

# The original finite inverse iteration supplies a Rayleigh upper estimate.
# Verify the lower endpoint by Cholesky of H - t I. Bisect ONLY when
# the quotient is too loose (for example, nearly repeated eigenvalues).
# Diagnostic only. No change to the fitted objective, solution or restart rules.
d2dx_eigen <- function(H) {
  A <- d2dx_detach(H)
  if(is.null(A)) return(NA_real_)
  hi <- d2dx_rayleigh(A)
  if(!is.finite(hi) || hi<=0) return(hi)
  I <- Matrix::Diagonal(nrow(A))
  pd <- function(t) {
    M <- A - t*I
    M@factors <- list()
    tryCatch({Matrix::Cholesky(M,LDL=FALSE); TRUE},
             warning=function(w)FALSE,error=function(e)stop(e))
  }
  # Check the absolute error budget first. Bracket more tightly near zero.
  tol <- min(2e-8,hi/16)
  if(pd(hi-tol) && !(hi>=1e-6 && hi-tol<1e-6)) return(hi)
  lo <- 0
  if(hi>=1e-6 && hi-tol<1e-6) {
    if(pd(1e-6)) lo <- 1e-6 else hi <- 1e-6
  }
  for(i in seq_len(64L)) {
    mid <- (lo+hi)/2
    if(pd(mid)) lo <- mid else hi <- mid
    if(hi-lo<=min(2e-8,hi/16) && !(lo<1e-6 && hi>1e-6)) break
  }
  (lo+hi)/2
}

d2dx_at <- function(S,par) {
  H <- tryCatch(S$env$spHess(par,random=TRUE),error=function(e)NULL)
  if(is.null(H)) return(NA_real_)
  suppressWarnings(d2dx_eigen(H))
}

# Same search, polishing and tolerances as mm_engine.R (6630b2e4).
# Use an independent Hessian snapshot solely for the endpoint diagnostic.
d2dx_search <- function(S,u_start,polish=3L,grad_tol=1e-6) {
  ns <- asNamespace("karst")
  env <- S$env
  started <- proc.time()[["elapsed"]]
  run <- function(u) {
    ns$sparse_joint_fix_inner_start(env,u)
    suppressWarnings(tryCatch(as.numeric(S$objective$fn(numeric(0))),error=function(e)NA_real_))
  }
  value <- run(u_start)
  runs <- 1L
  grad <- mm_grad(S,env$last.par)
  while(is.finite(value) && is.finite(grad) && grad>grad_tol && runs<=polish) {
    value <- run(env$last.par[S$latent])
    runs <- runs+1L
    grad <- mm_grad(S,env$last.par)
  }
  par <- env$last.par
  u <- unname(par[S$latent])
  min_eigen <- d2dx_at(S,par)
  list(value=value,joint=mm_joint(S,par),grad=grad,min_eigen=min_eigen,runs=runs,u=u,
       seconds=proc.time()[["elapsed"]]-started)
}

d2dx_class <- function(S,id,ends,stored_eigen) {
  cls <- mm_modes(S,ends)
  ret <- is.finite(ends[[1L]]$value) && max(abs(ends[[1L]]$u-S$u0))<1e-3
  L0 <- if(ret) ends[[1L]]$value else S$posterior_objective
  J0 <- mm_joint(S,S$stored)
  reps <- do.call(rbind,lapply(seq_along(cls$reps),function(i) {
    z <- mm_compare(S,cls$reps[[i]],L0,J0)
    data.frame(id=id,mode=i,hits=sum(cls$cluster==i,na.rm=TRUE),
               as.data.frame(z[setdiff(names(z),"top")]))
  }))
  st <- data.frame(id=id,start=seq_along(ends),value=vapply(ends,'[[',0,"value"),
       grad=vapply(ends,'[[',0,"grad"),min_eigen=vapply(ends,'[[',0,"min_eigen"),
       is_mode=cls$ok,cluster=cls$cluster)
  r <- list(id=id,n_latent=length(S$latent),n_states=S$n,n_major=S$n_major,
    stored=list(grad=mm_grad(S,S$stored),min_eigen=stored_eigen,self_return=ret,
                L0_source=if(ret)"search" else "fit"),starts=st,modes=reps,
    mode_u=lapply(cls$reps,'[[',"u"),self=S$self,weight=S$weight,cells=S$y,g_index=S$g_index)
  list(starts=st,reps=reps,summary=kn_d5_modes_class(r),groups=cls)
}

d2dx_run_modes <- function(fit,id,seed) {
  S <- mm_setup(fit)
  # Generate the predeclared starts once on a new tape before any repeated evaluation.
  starts <- mm_starts(S,seed)$starts
  stored_eigen <- d2dx_at(S,S$stored)
  ends <- lapply(starts,function(a)d2dx_search(S,a$u))
  ans <- d2dx_class(S,id,ends,stored_eigen)
  ans$starts$type <- vapply(starts,'[[',"","type")
  ans$starts$seed <- seed
  ans
}
