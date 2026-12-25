# Favorable independent draws for exact Gaussian conditional fixtures.
d9_ladder <- function(a,ids) {
  t <- z8_grid(d6_schedule,0)
  seed <- n2_seed("N9",a$id,"Cpilot",paste(ids,collapse="-"))
  V <- vapply(t,function(u)var(d7_ell(a,d9_draw(a,d9_kernel(a,u),ids,96))),0)
  h <- z9_refine(t,V,12)
  cat("CLADDER",a$id,seed,"ids",ids-1,"variance",V,"t",h,"\n")
  h
}
d9_clocks <- function(a,tr) {
  timed <- function(b) {
    start <- d4_clock()
    g <- d9_layout(a,tr,256,0,b)$group
    paths <- lapply(g,function(ix)d9_ladder(a,ix))
    list(grid=paths,cpu=d4_clock()-start)
  }
  list(timed(FALSE),timed(TRUE))
}
d9_power <- function(a,key,ids,n,r,m,t,detail=FALSE) {
  H <- lapply(t,function(u)d9_kernel(a,u))
  mass <- log(sum(a$prior[ids]))
  res <- lapply(seq_len(m),function(j) {
    seed <- n2_seed("N9",a$id,key,paste(ids,collapse="-"),r,j,"C")
    L <- mass; X <- list(); S <- list()
    for(i in seq_along(t)) {
      g <- d9_draw(a,H[[i]],ids,n)
      X[[i]] <- d7_ell(a,g)
      if(t[i] %in% d6_times)S[[length(S)+1]] <-
         list(g=g,W=rep(1/n,n),L=L,root=seq_len(n))
      if(i<length(t))L <- L+z9_lmean((t[i+1]-t[i])*X[[i]])
    }
    list(X=X,S=S,L=L,seed=seed)
  })
  batch <- function(ix)lapply(seq_along(t),function(i)
    vapply(res[ix],function(h)h$X[[i]],numeric(n)))
  a0 <- seq_len(m/2)
  h <- z9_est(t,batch(a0),batch(a0+m/2),mass,iid=TRUE)
  V <- vapply(res,"[[",0,"L")
  U <- exp(V-max(V)); mc <- sd(U)/mean(U)/sqrt(m)
  cat("CPOP",a$id,key,ids[1],r,m,n,"seeds",vapply(res,"[[",0,"seed"),
      "L",z9_lmean(V),mc,h$logZ,h$bridge,h$reverse,h$TI,h$gap,h$overlap,h$min_ess,h$valid,"\n")
  if(detail) {
    cat("CNODE",a$id,key,ids[1],r,"t,mean,var,ess,TIweight,contribution,logZ",
      c(t(as.matrix(h$nodes[,c("t","mean","variance","ess","weight","contribution","logZ")]))),"\n")
  }
  list(paths=lapply(res,"[[","S"),stat=h,estimate=z9_lmean(V),se=mc)
}
