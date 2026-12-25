# T9 extra check. Recover conditional-scale marginal distributions in two orders.
source("R/kn_boot_guard.R")
source("log/N1_20261215/independent/init.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
kn_run2_assert_guard()
options(digits=12,width=200)
# The x integral is done by deterministic panels and by completing the square.
# In the reference calculation integrate indicators over the actual subinterval.
r_grid<-function(order,a=n2_box[1],b=n2_box[2]) {
  list(z=a+order$u*(b-a),w=order$w*(b-a))
}
test<-function(n,xn) {
  r<-n2_legendre(n)
  limits<-c(-14,-6,-2,-1,0,1,2,6,14)
  panels<-lapply(1:(length(limits)-1),function(i)r_grid(n2_legendre(xn),limits[i],limits[i+1]))
  x<-unlist(lapply(panels,"[[","z"))
  dx<-unlist(lapply(panels,"[[","w"))
  # Posterior x computed in the scalar order, z_j | x is restored below.
  joint<-dnorm(x,log=TRUE)+log(dx)+r_cond(x)
  wx<-r_gauss_weights(joint)
  res<-numeric()
  for(j in 1:3){
    e<-r_t9[[j]]
    full<-r_grid(r)
    norm<-vapply(r_Q(e,x),function(q)r_direct(length(e),q),0)
    density_x_first<-function(g){
      base<-r_norm(g$z,length(e),0)+log(g$w)
      unnormalized<-base-outer(.5*exp(-2*g$z),r_Q(e,x))
      c(exp(sweep(unnormalized,2,norm,"-"))%*%wx$w)
    }
    # Independent product integral after analytical elimination of x.
    other<-setdiff(1:3,j)
    z<-full$z
    grid0<-expand.grid(i=1:n,k=1:n)
    t1<-r_t9[[other[1]]]; t2<-r_t9[[other[2]]]
    a1<-exp(-2*z[grid0$i]); a2<-exp(-2*z[grid0$k])
    aa<-1+.0001*(a1+a2)
    bb<--.01*(a1*t1[1]+a2*t2[1])
    base<-r_prior(r_m)+log(full$w[grid0$i])+log(full$w[grid0$k])+
      r_norm(z[grid0$i],length(t1),sum(t1^2))+r_norm(z[grid0$k],length(t2),sum(t2^2))
    density_z_first<-function(g){
      vapply(seq_along(g$z),function(i){
        zz<-g$z[i]; a<-aa+.0001*exp(-2*zz); b<-bb-.01*e[1]*exp(-2*zz)
        sum(exp(base+r_norm(zz,length(e),sum(e^2))+log(g$w[i])-.5*log(a)+b*b/(2*a)-wx$logF))
      },0)
    }
    a<-density_x_first(full); b<-density_z_first(full)
    stopifnot(max(abs(c(sum(a)-1,sum(b)-1)))<1e-7)
    cdf<-function(t,fun) sum(fun(r_grid(r,b=t)))
    inv<-function(p) uniroot(function(t)cdf(t,density_x_first)-p,n2_box,tol=1e-11)$root
    cuts<-c(.025,.5,.975)
    q<-vapply(cuts,inv,0)
    rr<-vapply(q,cdf,0,fun=density_z_first)
    zz<-function(w)c(sum(w*z),sum(w*(z-sum(w*z))^2))
    gap<-max(abs(c(zz(a)-zz(b),cuts-rr)))
    cat("Z",c(1,2,4)[j],"order",n,xn,"normalization",sum(a),sum(b),
        "log scale mean variance",zz(a),"quantiles",q,"independent CDF",rr,"gap",gap,"\n")
    stopifnot(gap<1e-7)
    res<-c(res,zz(a),q)
  }
  res
}
a<-test(72,20); b<-test(88,32)
cat("Maximum change",max(abs(a-b)),"\n")
stopifnot(max(abs(a-b))<1e-7)
cat("T9 full conditional marginal checks PASS\n")
kn_run2_assert_guard()
