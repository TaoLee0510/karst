# Independent deterministic TI discretization and tail-contribution diagnostics.
d8_calibrate <- function(a,R) {
  node <- function(t) {
    r <- d8_ref(a,t)
    x <- r$x
    base <- log(2.7)+if(a$free)d6_mix(a,x)-d4_prior(x) else 0
    ll <- matrix(base,length(x),2^a$d)
    for(i in seq(1,a$d,2)) {
      h <- d6_pair(a,i,t,x)$h
      val <- do.call(cbind,lapply(h,function(p) {
        u <- p$m1-a$y[i]
        v <- p$m2-a$y[i+1]
        -log(2*pi*.05^2)-.5*log1p(-a$rho^2)-
          .5*(u^2+p$v1+v^2+p$v2-2*a$rho*(u*v+p$cov))/(.05^2*(1-a$rho^2))
      }))
      ll <- ll+val[,1+a$bits[,i]+2*a$bits[,i+1],drop=FALSE]
    }
    d8_flat(a,r$W*ll,r$b)$P/r$P
  }
  q <- R[[8]]
  tail <- d8_tail(a,q,q$obs)
  for(i in seq_along(tail))cat("EXACTTAIL",a$id,i,tail[[i]]$density,tail[[i]]$parts,"\n")
  exact <- q$L+log(q$P)
  grid <- z8_grid(d6_schedule,4L)
  value <- t(vapply(grid,node,numeric(a$H)))
  do.call(rbind,lapply(c(0,1,2,4),function(j) {
    t <- z8_grid(d6_schedule,j)
    m <- value[match(t,grid),]
    ti <- log(a$tab$p)+colSums(diff(t)*(m[-1,]+m[-length(t),])/2)
    data.frame(id=a$id,k=seq_len(a$H),j,exact,ti,bias=ti-exact,total=n2_lse(ti)-q$L)
  }))
}
