source("R/kn_boot_guard.R")
source("R/tests/kn_n6_dense_init.R")
for(a in d6_cases()) {
  a <- d6_fit(a)
  for(base in c(FALSE,TRUE)) {
    r <- d6_refs(a,base)
    t0 <- d6_ref(a,0,base)
    stopifnot(abs(t0$L)<1e-9,max(abs(t0$p[1:a$d]-.05))<1e-10)
    if(!a$free) {
      check <- log(2.7)+sum(vapply(seq(1,a$d,2),function(i)
        d5_pair(a$y[i:(i+1)],a$rho)$logF,0))
      stopifnot(abs(check-r[[8]]$L)<1e-9)
    }
    if(!base)prior <- r[[8]] else
      stopifnot(max(abs(c(r[[8]]$L-prior$L,r[[8]]$p-prior$p,r[[8]]$obs-prior$obs)))<1e-9)
  }
  if(a$free)for(A in 2:3)invisible(d6_refs(a,FALSE,A))
}
kn_run2_assert_guard()
