source("R/kn_boot_guard.R")
source("R/tests/kn_n6_dense_init.R")
source("R/kn_n6_dense_moves.R")
options(warn=2)
# Independently convolve the powered likelihood using S+tV then multiply
# allocation-count polynomials before placing log-scale integrals in bins.
for(a in d6_cases()) {
  d <- a$d; R <- .05^2*matrix(c(1,a$rho,a$rho,1),2)
  cell <- d6_cells(a,4,256)
  for(t in c(0,d6_times)) {
    bycount <- function(x) {
      p <- 1
      for(i in seq(1,d,2)) {
        y <- a$y[i:(i+1)]
        value <- vapply(0:3,function(code) {
          z <- c(code%%2,code%/%2)
          V <- diag(exp(2*x)+z*.35^2)
          S <- R+t*V
          prior <- prod(ifelse(z==1,.05,.95))
          prior*exp(-.5*(t*(2*log(2*pi)+log(det(R))+sum(y*solve(S,y)))+
                            log(det(S)/det(R))))
        },0)
        p <- c(p,0,0)*value[1]+c(0,p,0)*sum(value[2:3])+c(0,0,p)*value[4]
      }
      p <- p*2.7^t
      vapply(0:min(3,d),function(k)sum(p[pmin(3,0:d)==k]),0)
    }
    if(a$free) {
      kernel <- function(x,k)vapply(x,function(s)bycount(s)[k],0)*
        exp((1-t)*d4_prior(x)+t*d6_mix(a,x))
      mass <- vapply(seq_len(cell$h),function(j) {
        b <- cell$tab$J[j]
        integrate(kernel,d4_breaks[b],d4_breaks[b+1],k=1+cell$tab$K[j],
            abs.tol=1e-14,rel.tol=1e-10)$value
      },0)
    } else mass <- bycount(d4_m)
    ref <- d6_ref(a,t)
    freq <- mass/sum(mass)
    delta <- c(log(sum(mass))-ref$L,c(rowsum(freq,cell$tab$K))-ref$p[d+1:(min(3,d)+1)])
    if(t==0)delta <- c(delta,freq-cell$tab$p)
    if(a$free)delta <- c(delta,c(rowsum(freq,cell$tab$J))-ref$p[d+4+1:4])
    cat("PARTITION",a$id,t,"logCell",log(mass),"p",freq,"gap",max(abs(delta)),"\n")
    stopifnot(max(abs(delta))<1e-7)
  }
}
kn_run2_assert_guard()
