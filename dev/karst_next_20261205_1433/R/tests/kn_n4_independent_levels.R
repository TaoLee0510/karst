source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
# Assemble the chart as a block matrix independently of the residual implementation.
for (size in c(3L,8L)) for (kind in if(size==3L)c("control","A2","B1","C1","D2") else c("control","B1")) {
  B <- n4_make(size,kind)
  b <- B$C$b
  y <- B$x + .004*cos(seq_along(B$x))
  errors <- matrix(0,0,5)
  for (alpha in c(0,.5,1)) for(j in 1:4) {
    z <- list(B$z,rep(n2_box[1],3L),rep(n2_box[2],3L),log(c(.0003,.04,.00017)))[[j]]
    factor <- exp(alpha*(z[1:2]-B$z[1:2]))
    add <- switch(kind,A2=.20^2,C1=sum(B$C$rule$w*B$C$rule$add),0)
    r <- ((exp(2*z[3])+add)/(exp(2*B$z[3])+add))^(alpha/2)
    grouped <- c(1,factor,1,1)[1L+B$t$coef_group]
    A <- diag(B$d)
    diag(A)[B$V$coef] <- grouped
    diag(A)[B$V$g] <- r
    A[B$V$g,B$V$coef] <- sweep(B$D,2,grouped-r,"*")
    orig <- c(A%*%y)
    jac <- as.numeric(determinant(A,logarithm=TRUE)$modulus)
    reported <- n4_transform(B,matrix(y),matrix(z),alpha)
    full <- b$X
    full[b$z] <- z
    full[b$u[-B$C$it]] <- orig
    N <- sum(B$t$y1)
    l <- b$env$report(full)$log_intensity1
    depth <- log(N)-max(l)-log(sum(exp(l-max(l))))
    full[b$u[B$C$it]] <- full[b$u[B$C$it]]+depth
    original <- -as.numeric(b$env$f(full,order=0L))-N*log(N)+N+lgamma(N)
    # Gaussian quadratic via covariance; normalize each z over its own box.
    G <- chol2inv(B$Q$U)
    v <- y-B$x
    lq <- -(B$d*log(2*pi)+as.numeric(determinant(G)$modulus)+sum(v*solve(G,v)))/2 +
      sum(dnorm(z,log(.01),1.5,log=TRUE))-3*log(diff(pnorm(n2_box,log(.01),1.5)))
    native <- n4_level(B,matrix(orig),matrix(z))
    observed <- n4_ratio(B,matrix(y),matrix(z),alpha)
    errors <- rbind(errors,c(max(abs(orig-reported$x)),abs(jac-reported$J),
                  abs(n4_logq(B,matrix(y),matrix(z))-lq),
                  abs(original-native)/max(1,abs(original)),
                  abs(original+jac-lq-observed)/max(1,abs(original+jac-lq))))
  }
  out <- apply(errors,2,max)
  cat("INDEPENDENT_CHART",B$key,nrow(errors),out,"\n")
  stopifnot(all(is.finite(out)),max(out)<1e-7)
}
kn_run2_assert_guard()
