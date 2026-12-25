# Independent normalized log densities and derivatives in residual and log SD.
# For mixtures, derivatives of the logarithm are written as expectations of
# component log derivatives, covariances and a third central moment. Centering
# before integration avoids subtracting raw tail moments of comparable size.
ol_names <- c("log_density","e","eta","ee","e_eta","eta_eta","eee","ee_eta",
              "e_eta_eta","eta_eta_eta","q")
settings <- c(paste0("A",1:4),"B1","B2","C1","C2","D1","D2")
scales <- c(.0001,.0003,.001,.01,.025,.1,.5)
scaled <- function(x,y) abs(x-y)/pmax(1,abs(y))
residual_grid <- function(s) c(0,
   as.vector(outer(c(1,-1),c(s*c(.01,1,3,10),.001,.01,.1,.2,.5,1,2,5,10,25))))
mix <- function(e,s,v,mass) {
  p <- 1/v
  h <- e^2*p
  a <- s^2*p
  lk <- log(mass)+dnorm(e,0,sqrt(v),log=TRUE)
  mx <- max(lk)
  w <- exp(lk-mx)
  ll <- mx+log(sum(w))
  w <- w/sum(w)
  E <- function(x) sum(w*x)
  de <- -e*p
  dh <- a*(h-1)
  ce <- de-E(de)
  ch <- dh-E(dh)
  ee <- -p
  eh <- 2*e*p*a
  hh <- 2*a*(1-a)*(h-1)-2*a^2*h
  out <- c(ll,E(de),E(dh),E(ee+ce^2),E(eh+ce*ch),E(hh+ch^2),
    E(3*(ee-E(ee))*ce+ce^3),
    E(2*p*a+(ee-E(ee))*ch+2*(eh-E(eh))*ce+ce^2*ch),
    E(4*e*p*a*(1-2*a)+2*(eh-E(eh))*ch+(hh-E(hh))*ce+ce*ch^2),
    E(4*a*(1-a)*(1-2*a)*(h-1)-12*a^2*(1-a)*h+4*a^3*h+
      3*(hh-E(hh))*ch+ch^3),E(p))
  setNames(out,ol_names)
}
# A 12-point open rule on the real x=log(lambda) line. Refine all
# subintervals until every normalized integral stabilizes, including third
# derivatives. Reference abscissae and weights are independent of model nodes.
g12 <- local({
  j <- 1:11
  off <- j/sqrt(4*j*j-1)
  m <- matrix(0,12,12)
  m[cbind(j,j+1L)] <- off
  z <- eigen(m+t(m),symmetric=TRUE)
  list(x=z$values,w=2*z$vectors[1,]^2)
})
quadrature <- function(s,tau,width) {
  anchors <- sort(unique(c(-64,log(s/tau),log(.35/tau),0,64)))
  grid <- sort(unique(unlist(lapply(seq_len(length(anchors)-1L),function(i)
     seq(anchors[i],anchors[i+1],length.out=1L+ceiling(diff(anchors[i+(0:1)])/width))))))
  half <- diff(grid)/2
  x <- as.vector(outer(g12$x,half)+rep(head(grid,-1L)+half,each=12L))
  w <- as.vector(outer(g12$w,half))/(pi*cosh(x))
  list(v=s^2+1/(1/.35^2+exp(-2*x)/tau^2),w=w)
}
reference <- function(k,e,s) {
  if (startsWith(k,"D")) {
    nu <- if(k=="D1") 4 else 6
    den <- nu*s*s+e*e
    q <- (nu+1)/den
    u <- nu*s*s/den
    v <- e*e/den
    return(setNames(c(dt(e/s,nu,log=TRUE)-log(s),-e*q,-1+e*e*q,
       q*(2*v-1),2*e*q*u,-2*e*e*q*u,2*e*q/den*(3-4*v),
       2*q*u*(1-4*v),4*e*q*u*(1-2*u),-4*e*e*q*u*(1-2*u),q),ol_names))
  }
  if (startsWith(k,"A")) return(mix(e,s,s^2+c(A1=.1,A2=.2,A3=.35,A4=.5)[[k]]^2,1))
  if (startsWith(k,"B")) {
    p <- if(k=="B1") .05 else .20
    return(mix(e,s,c(s^2,s^2+.35^2),c(1-p,p)))
  }
  tau <- if(k=="C1") .05 else .10
  prev <- rep(Inf,11)
  for (width in c(2,1,.5,.25,.125)) {
    stopifnot(kn_split_guard_active())
    rule <- quadrature(s,tau,width)
    ans <- mix(e,s,rule$v,rule$w)
    if (max(scaled(prev,ans))<1e-10) return(ans)
    prev <- ans
  }
  stop("Independent log-lambda integral did not stabilize at ",k," ",e," ",s)
}

# Alternate exact discrete comparator for the deliberately coarse order-8 fit.
# GL8 standard abscissae and weights (four positive roots, mirrored).
coarse_rule <- function(k,e,s) {
  x <- c(.1834346424956498,.5255324099163290,.7966664774136267,.9602898564975363)
  w <- c(.3626837833783620,.3137066458778873,.2223810344533745,.1012285362903763)
  br <- c(0,.001,.004,.016,.064,.256,pi/4)
  br <- c(br,pi/2-rev(head(br,-1L)))
  h <- diff(br)/2
  u <- as.vector(outer(c(-x,x),h)+rep(head(br,-1L)+h,each=8L))
  ww <- as.vector(outer(rep(w,2),h))
  tau <- if(k=="C1") .05 else .1
  lam <- tan(u)
  mix(e,s,s*s+1/(1/.35^2+1/(tau*lam)^2),ww/sum(ww))
}
