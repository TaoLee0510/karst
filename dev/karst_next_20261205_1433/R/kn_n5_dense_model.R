# Dense, synthetic N5 controls. Physical variables have SD .15 on T19/20.
d5_cases <- function(held=FALSE) {
  make <- function(t,d,p)data.frame(id=paste0("T",t,"_",if(held)"held" else
    seq_len(max(length(d),length(p)))),type=t,d=d,p=p,held=held)
  if(held)rbind(make(19,24,.78),make(20,2,.45),make(21,10,-.3),make(22,2,.035)) else
    rbind(make(19,c(16,32,64,128),.7),make(20,2,c(.8,-.8,0)),
          make(21,c(4,8,12,16),.35),make(22,2,c(.001,.01,.05,.10,.25)))
}
d5_config <- function(a) {
  if(a$type==19)return(list(mu=seq(-.25,.35,length.out=a$d),rho=a$p))
  if(a$type==20)return(list(mu=c(.1,-.08),rho=if(a$held)-.25 else .4,
    co=c(a$p,if(a$held)-.6 else .35),w=if(a$held)c(.4,.6) else c(.75,.25)))
  if(a$type==21)return(list(y=rep(c(.12,-.14,.16,-.18),length.out=a$d)*
    if(a$held).94 else 1,rho=a$p))
  list()
}
d5_obs <- function(w,m,s,A=1,B=-1) {
  # Distribution of A exp(g) + B. B can depend on the conditioning state.
  w <- w/sum(w)
  u <- exp(m+s*s/2)
  mu <- A*u+B; avg <- sum(w*mu)
  v <- sum(w*((mu-avg)^2+(A*u)^2*expm1(s*s)))
  if(!A) {
    B <- rep_len(B,length(w))
    i <- order(B,method="radix")
    q <- function(p)B[i[which(cumsum(w[i])>=p)[1]]]
    return(c(avg,v,sum(w[B>0]),q(.025),q(.975)))
  }
  F <- function(x)sum(w*pnorm(log(pmax((x-B)/A,0)),m,s,lower.tail=A>0))
  limits <- range(A*exp(m-10*s)+B,A*exp(m+10*s)+B)
  q <- function(p)uniroot(function(x)F(x)-p,limits,tol=1e-11)$root
  c(avg,v,1-F(0),q(.025),q(.975))
}
d5_bivar <- function(k,n=0) {
  if(n) {
    h <- n2_legendre(n)
    z <- (h$u-.5)*20; w <- h$w*20*dnorm(z)
    stopifnot(abs(sum(w)-1)<1e-10)
    g <- k$mu[2]+.15*z
    return(t(vapply(1:2,function(i) {
      f <- c(k$w[2],-k$w[1])[i]
      if(!k$co[1])return(d5_obs(1,k$mu[2],.15,-f*k$co[2],0))
      d5_obs(w,k$mu[1]+.15*k$rho*z,.15*sqrt(1-k$rho^2),
             f*k$co[1],-f*k$co[2]*exp(g))
    },numeric(5))))
  }
  t(vapply(c(k$w[2],-k$w[1]),function(f) {
    A <- -f*k$co[2]; C <- f*k$co[1]
    zint <- function(fn) integrate(function(z)dnorm(z)*fn(z),-11,11,
       abs.tol=1e-12,rel.tol=1e-11,subdivisions=400L)$value
    B <- function(z)C*exp(k$mu[1]+.15*z)
    M <- function(z)k$mu[2]+.15*k$rho*z
    s <- .15*sqrt(1-k$rho^2)
    F <- function(x)zint(function(z)pnorm(log(pmax(0,(x-B(z))/A)),M(z),s,lower.tail=A>0))
    u <- function(z)A*exp(M(z)+s*s/2)
    avg <- zint(function(z)u(z)+B(z))
    v <- zint(function(z)(u(z)+B(z)-avg)^2+u(z)^2*expm1(s*s))
    q <- function(p)uniroot(function(x)F(x)-p,c(-10,10),tol=1e-11)$root
    c(avg,v,1-F(0),q(.025),q(.975))
  },numeric(5)))
}
d5_pair <- function(y,rho) {
  S <- .05^2*matrix(c(1,rho,rho,1),2)
  z <- as.matrix(expand.grid(0:1,0:1))
  lp <- numeric(4); m <- s <- matrix(0,4,2); R <- list()
  for(j in 1:4) {
    D <- diag(d4_sd[1+z[j,]]^2)
    V <- D+S; A <- D%*%solve(V)
    m[j,] <- A%*%y
    P <- D-A%*%D
    s[j,] <- sqrt(diag(P))
    R[[j]] <- chol(P)
    lp[j] <- sum(log(c(.95,.05)[1+z[j,]]))-log(2*pi)-
      .5*(log(det(V))+sum(y*solve(V,y)))
    # Independent precision completion and ratio at zero.
    H <- solve(D)+solve(S)
    b <- solve(S,y)
    u <- solve(H,b)
    check <- sum(log(c(.95,.05)[1+z[j,]]))-log(2*pi)-
      .5*(log(det(S)*det(D)*det(H))+sum(b*(y-u)))
    stopifnot(max(abs(c(check-lp[j],u-m[j,],solve(H)-P)))<1e-10)
  }
  list(p=exp(lp-n2_lse(lp)),m=m,s=s,R=R,logF=n2_lse(lp),z=z)
}
d5_ref <- function(a,k=d5_config(a)) {
  d <- a$d; L <- log(2.7); p <- 1; alloc <- NULL
  if(a$type==19) {
    obs <- t(vapply(k$mu,function(m)d5_obs(1,m,.15),numeric(5)))
    V <- a$p^abs(outer(1:d,1:d,"-"))
    U <- d4_ar(a)$L
    stopifnot(max(abs(tcrossprod(U)-V))<1e-10)
  } else if(a$type==20) {
    obs <- d5_bivar(k)
    check <- max(abs(obs-d5_bivar(k,192)))
    cat("BIVARIATE",a$id,check,"\n")
    stopifnot(check<=1e-7)
  } else if(a$type==21) {
    pairs <- lapply(seq(1,d,2),function(i)d5_pair(k$y[i:(i+1)],a$p))
    L <- L+sum(vapply(pairs,"[[",0,"logF"))
    z <- as.matrix(expand.grid(rep(list(0:1),d)))
    w <- rep(1,nrow(z))
    obs <- matrix(0,d,5)
    for(j in seq_along(pairs)) {
      b <- pairs[[j]]
      i <- 2*j-1
      w <- w*b$p[1+z[,i]+2*z[,i+1]]
      for(h in 1:2)obs[i+h-1,] <- d5_obs(b$p,b$m[,h],b$s[,h])
    }
    stopifnot(abs(sum(w)-1)<1e-10)
    ix <- w>=.01
    alloc <- z[ix,,drop=FALSE]
    p <- c(crossprod(w,z),sum(w*z[,1]*z[,2]),w[ix],sum(w[!ix]))
    cat("ENUM",a$id,length(w),sum(w),sum(ix),sum(w[!ix]),"labels",
        apply(alloc,1,paste,collapse=""),"sha256",digest::digest(list(z,w),algo="sha256"),"\n")
  } else {
    v <- diff(d4_u)[-1]
    p <- c(a$p,(1-a$p)*v/sum(v))
    obs <- rbind(d5_obs(c(a$p,1-a$p),c(.48,0),.16),d5_obs(1,0,.16))
  }
  cat("REFERENCE",a$id,"logF",L,"p",p,"obs",obs,"\n")
  list(logF=L,p=p,obs=obs,alloc=alloc)
}

# Q2-B integrates the summed density, Q2-C sums separately integrated terms.
# Use breakpoints around both narrow and broad branches on the full line.
d5_integral <- function(ll,method) {
  base <- function(x,j)dnorm(x,0,d4_sd[j],log=TRUE)+log(c(.95,.05)[j])
  br <- c(-Inf,-1,-.3,-.1,-.04,0,.04,.1,.3,1,Inf)
  grid <- seq(-1,1,length.out=1001)
  level <- max(ll(grid)+d4_add(base(grid,1),base(grid,2)))
  I <- function(x=Inf,power=0) {
    b <- c(br[br<x],x)
    branch <- function(j) {
      integrand <- function(t) {
        prior <- if(!j)d4_add(base(t,1),base(t,2)) else base(t,j)
        exp(ll(t)+prior-level+power*t)
      }
      sum(vapply(seq_len(length(b)-1L),function(h)
        integrate(integrand,b[h],b[h+1],abs.tol=1e-14,rel.tol=1e-11)$value,0))
    }
    if(method=="B")branch(0) else branch(1)+branch(2)
  }
  Z <- I()
  m <- I(power=1)/Z-1
  q <- function(p)expm1(uniroot(function(x)I(x)/Z-p,c(-1,1),tol=1e-11)$root)
  c(log(Z)+level,m,I(power=2)/Z-(1+m)^2,1-I(0)/Z,q(.025),q(.975))
}
d5_single <- function(y,s) {
  lp0 <- log(.95)+dnorm(y,0,sqrt(s^2+d4_sd[1]^2),log=TRUE)
  lp1 <- log(.05)+dnorm(y,0,sqrt(s^2+d4_sd[2]^2),log=TRUE)
  v <- 1/(1/s^2+1/d4_sd^2)
  list(p=plogis(lp1-lp0),v=v,b=v/s^2,L=d4_add(lp0,lp1))
}
d5_verify <- function() {
  kn_run2_assert_guard()
  cases <- d5_cases()
  for(i in seq_len(nrow(cases)))d5_ref(cases[i,])
  stopifnot(all(d5_obs(1,0,1,0,0)==0))
  for(y in c(-.18,.12,.16)) {
    s <- .05*sqrt(1-.35^2)
    k <- d5_single(y,s)
    exact <- c(k$L,d5_obs(c(1-k$p,k$p),k$b*y,sqrt(k$v)))
    for(method in c("B","C")) {
      err <- max(abs(d5_integral(function(x)dnorm(y,x,s,log=TRUE),method)-exact))
      cat("CONDITIONAL",y,method,err,"\n");stopifnot(err<1e-7)
    }
  }
  ll <- function(x)dnorm(.16,x,.05,log=TRUE)-.3*x^4+plogis(4*x,log.p=TRUE)
  b <- d5_integral(ll,"B"); c1 <- d5_integral(ll,"C")
  neg <- function(x)-ll(x)-d4_add(log(.95)+dnorm(x,0,d4_sd[1],log=TRUE),
    log(.05)+dnorm(x,0,d4_sd[2],log=TRUE))
  m <- optimize(neg,c(-.02,.02),tol=1e-12)$minimum
  s <- 1/sqrt(optimHess(m,neg,control=list(ndeps=1e-5))[1,1])
  cat("ARBITRARY A",-neg(m)+log(s*sqrt(2*pi)),d5_obs(1,m,s),"\n")
  cat("ARBITRARY B",b,"\nARBITRARY C",c1,"\n")
  stopifnot(max(abs(b-c1))<1e-7)
  kn_run2_assert_guard()
}
