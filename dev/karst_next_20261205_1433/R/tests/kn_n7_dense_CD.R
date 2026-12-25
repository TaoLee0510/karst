source("R/kn_boot_guard.R")
source("R/tests/kn_n7_dense_init.R")
source("R/kn_n7_dense_cond.R")
source("R/kn_n7_dense_moves.R")
for(a in d7_cases()) {
  a <- d6_fit(a)
  refs <- d7_refs(a)
  for(r in 1:4) {
    S <- d7_stream(a,"CD",d7_config(3),256,r)
    for(j in 1:8) {
      s <- S[[j]]; q <- refs[[j]]; t <- d6_times[j]
      for(D in -1:2) {
        x <- d7_measure(a,s$g,s$W,q,t,D)
        code <- 0:(length(q$alloc)-1L)
        count <- Reduce("+",lapply(0:(a$d-1),function(k)code%/%2^k%%2))
        dp <- tail(x$p,a$d+1)
        gap <- max(abs(c(rowsum(x$A,count))-dp))
        cat("CD",a$id,r,t,D,x$gap,x$omitted,gap,dp,"\n")
        stopifnot(gap<1e-9)
      }
    }
    # D3 has independent paths even when the outer populations coincide in size.
    v <- d7_stream(a,"transport",d7_config(5),256,r)[[8]]
    z <- d7_measure(a,v$g,v$W,refs[[8]],1,2)
    cat("TRANSPORT",a$id,r,v$L-refs[[8]]$L,z$gap,z$omitted,"\n")
  }
  if(a$tilt>0 || a$free) {
    # Independently check a restricted rotating increment at fixed exterior.
    cell <- d6_cells(a,3,64)
    g <- d6_start(a,cell,1,FALSE)
    for(t in c(.1,.75,.95)) {
      i <- 1
      h <- d7_block(a,g,cell,i,t)
      ratio <- d7_increment(a,g,cell,t,i)
      direct <- function(u) {
        d <- a$y[1:2]
        R <- .05^2*matrix(c(1,a$rho,a$rho,1),2)
        vapply(1:64,function(j) {
          ext <- sum(g$z[j,-(1:2)])
          p <- vapply(0:3,function(z) {
            bits <- c(z%%2,z%/%2)
            k <- ext+sum(bits)
            if(min(k,3)!=cell$K[j])return(0)
            V <- diag(exp(2*g$x[j])+.35^2*bits)
            H <- R+u*V
            prod(ifelse(bits==1,.05,.95))*exp(u*a$tilt*(k==a$d)-
              .5*(u*(2*log(2*pi)+log(det(R))+sum(d*solve(H,d)))+log(det(H)/det(R))))
          },0)
          log(sum(p))
        },0)
      }
      u <- min(1,t+.1)
      x <- g$e[,1]-a$y[1]; y <- g$e[,2]-a$y[2]
      exterior <- d6_ll(a,g,1,FALSE)-dnorm(x,0,.05,log=TRUE)-
        dnorm(y,a$rho*x,.05*sqrt(1-a$rho^2),log=TRUE)
      gap <- max(abs(c(h$L-direct(t),ratio(t),ratio(u)-direct(u)+direct(t)-(u-t)*exterior)))
      cat("DIDENTITY",a$id,t,gap,"\n");stopifnot(gap<1e-7)
    }
  }
}
kn_run2_assert_guard()
