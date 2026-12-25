source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("R/kn_n2_moments.R")
kn_run2_assert_guard()
# Four independent symmetric sources of variance. Same local labels recur by history.
q<-expand.grid(h=c(-1,1),z=c(-1,1),k=c(-1,1),j=c(-1,1))
x<-with(q,h*4+z*3+k*2+j)
a<-n2_moment_check(cbind(x,-x),matrix(.5,nrow(q),2),rep(1,nrow(q)),q$h,q$z,q$k,TRUE)
stopifnot(a$ok,all(a$mean==0),all(a$variance==30.5),max(abs(a$parts-c(1.5,4,9,16)))<1e-12)
# An opposing residual cancels. A different state becomes the maximizer.
# Conditional components are uncalibrated. Retain the covariance term in each.
X <- matrix(c(1,2),2,1)
A <- cbind(diag(2),-X)
V <- matrix(c(1,.2,.25,.2,1,.2,.25,.2,.5),3)
stopifnot(min(eigen(V,symmetric=TRUE)$values)>0)
d <- diag(A%*%V%*%t(A))
stopifnot(max(abs(d-c(1,2.2)))<1e-12)
means <- rbind(c(-2,.5),c(2,.5))
v <- rbind(d,d)
test <- function(mass=c(.5,.5),var=v,complete=TRUE) {
  n2_residual_screen(means,var,mass,c(1,1),c(1,1),1:2,complete)
}
s <- test()
stopifnot(s$ok,s$argmax==2L,abs(s$M-.5/sqrt(2.2))<1e-12,all(s$variance==c(5,2.2)),
   test(c(1,0))$M==2,test(c(0,1))$M==2,!test(complete=FALSE)$ok,
   !test(var=v*0)$ok,!test(var=v-3)$ok)
f <- n2_relative_draws(log(rbind(c(1,3,4),c(2,1,5))),c(0,0,0),c(TRUE,TRUE,FALSE),c(1,3,0))
stopifnot(max(abs(f-rbind(c(-1.5,.5,1.5),c(.75,-.25,3.75))))<1e-12,
  max(abs(f%*%c(1,3,0)))<1e-12)
kn_run2_assert_guard()
cat("PASS exact four-part variance, conditional cross-covariance, missingness, invalid variance and draw-wise centering.\n")
cat("Synthetic average of maxima 2. Correct mixture M",s$M,"argmax",s$argmax,"\n")
