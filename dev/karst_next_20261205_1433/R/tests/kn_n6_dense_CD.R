source("R/kn_boot_guard.R")
source("R/tests/kn_n6_dense_init.R")
source("R/kn_n6_dense_moves.R")
source("R/kn_n6_dense_sample.R")
# Independent expanded joint / conditional densities for the D identity.
joint <- function(a,g,t) {
  SD <- sqrt(exp(2*g$x)+.35^2*g$z)
  lp <- rowSums(log(ifelse(g$z==1,.05,.95))+dnorm(g$e,0,SD,log=TRUE))
  innov <- rowSums(log(ifelse(g$z==1,.05,.95))+dnorm(g$e/SD,log=TRUE)-log(SD))
  stopifnot(max(abs(lp-innov))<1e-8)
  lp+t*d6_ll(a,g,1,FALSE)
}
conditional <- function(a,g,t,i,single) {
  out <- numeric(nrow(g$e))
  for(r in seq_along(out)) {
    j <- if(single)i else i:(i+1)
    y <- a$y[j]
    S <- .05^2*matrix(c(1,a$rho,a$rho,1),2)
    if(single) {
      y <- y+a$rho*(g$e[r,i+1]-a$y[i+1]);S <- matrix(.05^2*(1-a$rho^2))
    }
    x <- g$e[r,j]
    lk <- vapply(0:(2^length(j)-1),function(code) {
      z <- code%/%2^(seq_along(j)-1)%%2
      V <- diag(exp(2*g$x[r])+.35^2*z,nrow=length(j))
      R <- S+t*V
      sum(log(ifelse(z==1,.05,.95)))-.5*(log(det(R)/det(S))+t*sum(y*solve(R,y)))
    },0)
    z <- g$z[r,j]; code <- 1+sum(z*2^(seq_along(j)-1))
    V <- diag(exp(2*g$x[r])+.35^2*z,nrow=length(j))
    P <- solve(V)+t*solve(S); m <- t*solve(P,solve(S,y))
    out[r] <- lk[code]-n2_lse(lk)+.5*(log(det(P))-length(j)*log(2*pi)-sum((x-m)*(P%*%(x-m))))
  }
  out
}
for(a in d6_cases()[c(2,6)]) {
  a <- d6_fit(a)
  ref <- d6_refs(a)
  for(arm in 3:5)for(D in if(arm==5)1:3 else 0)for(r in 1:4) {
    o <- d6_sample(a,ref,"screen",arm,256,r,1,3,D)
    h <- o$levels[[8]]
    cat("CD",a$id,arm,D,r,o$valid,h$L-ref[[8]]$L,max(abs(h$p-ref[[8]]$p)),h$omitted,"\n")
  }
  n2_seed("N6","dense","identity",a$id)
  g <- d6_start(a,d6_cells(a,5,16),1,FALSE)
  for(t in c(0,.25,.9))for(u in c(t,1))for(D in 1:3) {
    m <- d6_D(a,g,t,u,d6_ll(a,g,1,FALSE),D,2)
    i <- if(D==3 && a$d>2)3 else 1
    ratio <- joint(a,m$g,u)-joint(a,g,t)+conditional(a,g,t,i,D==1)-conditional(a,m$g,u,i,D==1)
    err <- max(abs(ratio-m$inc))
    cat("IDENTITY",a$id,t,u,D,err,"\n");stopifnot(err<1e-7)
  }
}
# A shifted, full-support normalized Gaussian proposal requires its actual
# density in the forward kernel. Test on standardized conditional coordinates.
for(delta in c(-.8,0,.7)) {
  I <- function(f)integrate(function(x)dnorm(x,delta)*
    exp(-delta*x+.5*delta^2)*f(x),-12,12,rel.tol=1e-12)$value
  v <- c(I(function(x)1),I(identity),I(function(x)x*x))
  cat("DISPLACED",delta,v,"uncorrectedMean",delta,"\n")
  stopifnot(max(abs(v-c(1,0,1)))<1e-10)
}
kn_run2_assert_guard()
