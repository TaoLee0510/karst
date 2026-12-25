# N4 local, artificial fixtures only. All reference calculations are separate
# from discovery, bridge construction, and transitions.
d4_clock <- function() sum(proc.time()[1:2])
d4_seed <- function(...) n2_seed("N4","dense",...)
d4_breaks <- log(c(.0001,.0002,.001,.01,.5))
d4_m <- log(.01)
d4_F <- pnorm(d4_breaks,d4_m,1.5)
d4_u <- (d4_F-d4_F[1])/diff(range(d4_F))
d4_z <- function(u) qnorm(d4_F[1]+u*diff(range(d4_F)),d4_m,1.5)
d4_prior <- function(z) dnorm(z,d4_m,1.5,log=TRUE)-log(diff(range(d4_F)))
d4_add <- function(x,y)pmax(x,y)+log1p(exp(-abs(x-y)))
d4_cases <- function(held=FALSE) {
  make <- function(type,d,p=0) data.frame(id=paste0("T",type,"_",if(held)"held" else
    seq_len(max(length(d),length(p)))),type=type,d=d,p=p,held=held)
  if(held)rbind(make(15,48,.82),make(16,20),make(17,6),make(18,2,.075)) else
    rbind(make(15,c(16,32,64,128),.7),make(16,c(4,12,32)),make(17,c(4,8,12)),
          make(18,2,c(.001,.01,.05,.10,.25)))
}
d4_obs <- function(a)rep(c(.12,-.14,.16,-.18),length.out=a$d)*if(a$held)1.07 else 1
d4_sd <- c(.01,sqrt(.01^2+.35^2))
d4_broad <- function(e)plogis(log(.05/.95)+dnorm(e,0,d4_sd[2],log=TRUE)-
                                 dnorm(e,0,d4_sd[1],log=TRUE))
d4_b1 <- function(e,y) {
  d4_add(log(.95)+dnorm(e,0,d4_sd[1],log=TRUE),
         log(.05)+dnorm(e,0,d4_sd[2],log=TRUE))+dnorm(e,y,.05,log=TRUE)
}
d4_bfun <- function(y) {
  force(y)
  function(x) {
    r <- d4_broad(x)
    h <- 1/d4_sd^2
    H <- sum(c(1-r,r)*h)
    list(J=-d4_b1(x,y),g=x*H+(x-y)/.05^2,
         H=matrix(H+1/.05^2-r*(1-r)*x^2*diff(h)^2))
  }
}
d4_normal <- function(m,s) c(mean=m,variance=s^2,positive=pnorm(m/s),
                        lo=qnorm(.025,m,s),hi=qnorm(.975,m,s))
d4_ar <- function(a) {
  d <- a$d; rho <- a$p
  L <- diag(c(1,rep(sqrt(1-rho^2),d-1)))
  for(i in 2:d)L[i,] <- L[i,]+rho*L[i-1,]
  list(L=L,mu=seq(-.4,.5,length.out=d))
}
d4_ref <- function(a) {
  d <- a$d
  if(a$type==15) {
    ar <- d4_ar(a)
    V <- a$p^abs(outer(seq_len(d),seq_len(d),"-"))
    stopifnot(max(abs(tcrossprod(ar$L)-V))<1e-10)
    obs <- rbind(t(vapply(ar$mu,d4_normal,numeric(5),s=1)),
                 d4_normal(ar$mu[1]-ar$mu[d],sqrt(2-2*V[1,d])))
    return(list(logF=log(2.7),obs=obs,p=1))
  }
  if(a$type==17) {
    y <- d4_obs(a)
    alloc <- as.matrix(expand.grid(rep(list(0:1),d)))
    lp <- cbind(log(.95)+dnorm(y,0,sqrt(.05^2+d4_sd[1]^2),log=TRUE),
                log(.05)+dnorm(y,0,sqrt(.05^2+d4_sd[2]^2),log=TRUE))
    logmass <- Reduce("+",lapply(1:d,function(j)lp[j,1+alloc[,j]]))
    L <- n2_lse(logmass)
    w <- exp(logmass-L)
    marg <- c(crossprod(w,alloc))
    v <- 1/(1/.05^2+1/d4_sd^2)
    m <- outer(y/.05^2,v)
    obs <- t(vapply(1:d,function(i)n2_normal(c(1-marg[i],marg[i]),m[i,],sqrt(v)),numeric(5)))
    pair <- alloc[,1:2]
    contrast <- n2_normal(w,m[1,1+pair[,1]]-m[2,1+pair[,2]],sqrt(v[1+pair[,1]]+v[1+pair[,2]]))
    # Product check independent of enumeration, plus direct scalar integrals.
    split <- c(-1,-.10,-.035,0,.035,.10,1)
    integral <- function(y,fn)sum(vapply(1:(length(split)-1),function(i)
      integrate(function(x)exp(d4_b1(x,y))*fn(x),split[i],split[i+1],rel.tol=1e-11,abs.tol=1e-13)$value,0))
    for(i in 1:d) {
      Z <- integral(y[i],function(x)1)
      stopifnot(abs(log(Z)-n2_lse(lp[i,]))<1e-9,
                abs(integral(y[i],d4_broad)/Z-marg[i])<1e-9,
                abs(integral(y[i],identity)/Z-obs[i,1])<1e-9)
    }
    stopifnot(abs(sum(apply(lp,1,n2_lse))-L)<1e-10)
    relevant <- w>=.01
    cat("ENUM",a$id,nrow(alloc),"mass",sum(w),"relevant",sum(relevant),
        "omitted_from_individual_scores",sum(w[!relevant]),"broad",marg,
        "digest",digest::digest(list(alloc,logmass),algo="sha256"),"\n")
    return(list(logF=log(2.7)+L,obs=rbind(obs,contrast),
        p=c(marg,sum(w*pair[,1]*pair[,2]),w[relevant]),
        alloc=alloc[relevant,,drop=FALSE],w=w,all=alloc))
  }
  p <- diff(d4_u)
  if(a$type==18)p <- c(a$p,(1-a$p)*p[-1]/sum(p[-1]))
  reference <- function(n) {
    g <- n2_legendre(n)
    z <- c(outer(g$u,diff(d4_breaks))+rep(d4_breaks[1:4],each=n))
    w <- c(outer(g$w,diff(d4_breaks)))*exp(d4_prior(z))*rep(p/diff(d4_u),each=n)
    stopifnot(max(abs(colSums(matrix(w,n))-p))<1e-10)
    inv <- function(prob) {
      j <- which(cumsum(p)>=prob)[1]
      d4_z(d4_u[j]+(prob-c(0,cumsum(p))[j])/p[j]*diff(d4_u)[j])
    }
    zobs <- c(sum(w*z),sum(w*(z-sum(w*z))^2),0,inv(.025),inv(.975))
    if(a$type==16) {
      first <- n2_normal(w,rep(0,length(z)),exp(z)/.01)
      second <- n2_normal(w,rep(0,length(z)),exp(z)/.01/sqrt(d))
    } else {
      first <- n2_normal(c(a$p,1-a$p),c(3,0),c(1,1))
      second <- d4_normal(0,1)
    }
    rbind(first,second,zobs)
  }
  obs <- reference(96)
  stopifnot(max(abs(obs-reference(48)))<1e-7)
  list(logF=log(2.7),obs=obs,p=p)
}

d4_verify <- function(a) {
  kn_run2_assert_guard()
  r <- d4_ref(a); d <- a$d
  gap <- 0
  for(alpha in c(0,.5,1)) for(z in unique(c(d4_breaks,d4_m+.3))) {
    v <- sin(seq_len(d))+.1
    if(a$type==15) {
      ar <- d4_ar(a)
      A <- alpha*ar$L+(1-alpha)*diag(d)
      x <- ar$mu+c(A%*%v)
      back <- solve(A,x-ar$mu)
      V <- a$p^abs(outer(1:d,1:d,"-"))
      t <- x-ar$mu
      left <- -.5*(d*log(2*pi)+as.numeric(determinant(V)$modulus)+sum(t*solve(V,t)))+
               sum(log(diag(A)))
      B <- solve(A,ar$L)
      right <- sum(dnorm(solve(B,v),log=TRUE))-sum(log(diag(B)))
    } else {
      logsd <- if(a$type==17)d4_m else z
      factor <- exp(alpha*logsd)
      x <- factor*v
      back <- x/factor
      if(a$type==17) {
        y <- d4_obs(a)
        left <- sum(d4_b1(x,y))+d*log(factor)
        right <- sum(d4_add(log(.95)+dnorm(v,0,d4_sd[1]/factor,log=TRUE),
                     log(.05)+dnorm(v,0,d4_sd[2]/factor,log=TRUE))+dnorm(factor*v,y,.05,log=TRUE))
      } else {
        m <- rep(0,d)
        if(a$type==18 && z<d4_breaks[2])m[1] <- 3
        left <- sum(dnorm(x,exp(z)*m,exp(z),log=TRUE))+d*log(factor)+d4_prior(z)
        right <- sum(dnorm(v,exp(z)*m/factor,exp(z)/factor,log=TRUE))+d4_prior(z)
        if(a$type==18) {
          k <- if(z<d4_breaks[2])a$p/d4_u[2] else (1-a$p)/(1-d4_u[2])
          left <- left+log(k);right <- right+log(k)
        }
      }
    }
    gap <- max(gap,max(abs(v-back)),abs(left-right)/max(1,abs(left)))
  }
  stopifnot(gap<1e-7)
  cat("REFERENCE",a$id,d,"alpha 0 .5 1 gap",gap,"logF",r$logF,"p",r$p,
      "obs",r$obs,"\n")
  invisible(r)
}

# Scalar R3-D reductions on separable factors. The reference roots are
# evaluated only after the A/B and challenge banks have been built.
d4_bank <- function(fn,key,unit,limits) {
  starts <- lapply(c("A","B","C"),function(id) {
    seed <- d4_seed(key,"restart",id)
    signed <- c(outer(sample(c(-1,1)),c(.5,1,2,4,8,16)))
    random <- function(r)sample(c(-1,1),length(r),TRUE)*r
    x <- unit*c(-3,3,0,.5,random(c(.5,1,2,4)),signed[1:8],signed[9:12],
                random(rep(c(.5,1,2,4,8,16),2)),rnorm(8),
                random(rep(c(4,8,16),length.out=20)),rnorm(20))
    stopifnot(length(x)==80)
    use <- unique(x)
    runs <- lapply(use,function(y)n2_start(fn,y))
    cat("START",key,id,seed,length(use),sum(!lengths(runs)),digest::digest(x,algo="sha256"),"\n")
    runs[match(x,use)]
  })
  pool <- function(r) {
    r <- r[lengths(r)>0]
    k <- vapply(r,function(v)v$x,0)
    n2_bank(fn,r[!duplicated(k)])
  }
  for(n in c(4,8,16,40,80)) {
    ab <- pool(c(starts[[1]][1:n],starts[[2]][1:n]))
    ch <- pool(starts[[3]][1:n])
    cat("HITS",key,n,"AB",vapply(ab$modes,function(m)m$x,0),
        "C",vapply(ch$modes,function(m)m$x,0),"\n")
  }
  stopifnot(ab$available)
  x <- seq(-limits,limits,length.out=1601)
  g <- vapply(x,function(y)fn(y)$g,0)
  ix <- which(g[-length(g)]<=0 & g[-1]>0)
  roots <- vapply(ix,function(i)uniroot(function(z)fn(z)$g,x[c(i,i+1)],tol=1e-12)$root,0)
  hit <- function(b) vapply(roots,function(v)any(abs(v-vapply(b$modes,function(m)m$x,0))<.001),TRUE)
  cat("ROOTS",key,roots,"miss",!hit(ab),"extra",!hit(ab)&hit(ch),"\n")
  stopifnot(length(roots)>0,all(hit(ab)))
  m <- vapply(ab$modes,function(m)m$x,0)
  s <- vapply(ab$modes,function(m) {
    if(m$lambda>=.002)return(1/sqrt(m$H[1,1]))
    radii <- c()
    for(sign in c(-1,1))for(r in c(.5,2,4.5)) {
      f <- function(t)fn(m$x+sign*t)$J-m$J-r
      up <- 1
      while(f(up)<0 && up<2^20)up <- 2*up
      radii <- c(radii,uniroot(f,c(0,up),tol=1e-10)$root/sqrt(2*r))
    }
    median(radii)
  },0)
  list(m=m,s=s,p=.8*ab$p+.2/length(m))
}
d4_mixdraw <- function(b,n) {
  k <- sample.int(length(b$m),n,TRUE,b$p)
  tail <- runif(n)<.1
  r <- rnorm(n); r[tail] <- rt(sum(tail),7)
  b$m[k]+b$s[k]*r
}
d4_mixlog <- function(b,x) {
  out <- rep(-Inf,length(x))
  for(j in seq_along(b$m)) {
    t <- (x-b$m[j])/b$s[j]
    out <- d4_add(out,log(b$p[j]/b$s[j])+d4_add(log(.9)+dnorm(t,log=TRUE),
                   log(.1)+dt(t,7,log=TRUE)))
  }
  out
}
d4_fit <- function(a) {
  d <- a$d
  if(a$type==15)return(list(ar=d4_ar(a)))
  if(a$type==17) {
    y <- d4_obs(a)
    groups <- lapply(1:4,function(i)d4_bank(d4_bfun(y[i]),paste(a$id,i),.01,.4))
    b <- rep(groups,length.out=d)
    return(list(m=vapply(b,function(g)g$m[1],0),s=vapply(b,function(g)g$s[1],0),b=b,y=y))
  }
  if(a$type<15)return(a$fit)
  # At the zero latent anchor compute the scale CDF by separate integration
  # on each interval. Its normalizer is used only for location selection.
  density <- function(z) {
    g <- d4_prior(z)-d*(z-d4_breaks[1])
    if(a$type==18)g <- g+ifelse(z<d4_breaks[2],log(a$p/d4_u[2])-4.5,
                                  log((1-a$p)/(1-d4_u[2])))
    exp(g)
  }
  integratez <- function(j,t) integrate(density,d4_breaks[j],t,abs.tol=1e-14,rel.tol=1e-10)$value
  area <- vapply(1:4,function(j)integratez(j,d4_breaks[j+1]),0)
  quant <- function(p) {
    j <- which(cumsum(area)>=p*sum(area))[1]
    uniroot(function(t)(integratez(j,t)+c(0,cumsum(area))[j])/sum(area)-p,
            d4_breaks[c(j,j+1)],tol=1e-11)$root
  }
  loc <- unique(c(d4_m,vapply(c(.05,.25,.5,.75,.95),quant,0)))
  # Every conditional is a single quadratic. Its mode and observed scale
  # follow from a Newton step. Recheck both branches by actual replay.
  quadratic <- function(shift)function(x)list(J=(x-shift)^2/2,g=x-shift,H=matrix(1))
  common <- d4_bank(quadratic(0),paste(a$id,"common"),1,8)
  rare <- if(a$type==18)d4_bank(quadratic(3),paste(a$id,"rare"),1,8) else common
  cat("LOCATIONS",a$id,loc,"\n")
  list(loc=loc,rare=rare$m[1],common=common$m[1])
}

# State U contains standard Gaussian innovations followed, where applicable,
# by one uniform variate for the truncated-normal scale. The reference density
# and Jacobian are accounted for in these log target to reference ratios.
d4_scale <- function(a) a$type %in% c(16,18)
d4_init <- function(a,n) {
  u <- matrix(rnorm(n*a$d),n,a$d)
  if(d4_scale(a)) u <- cbind(u,runif(n))
  u
}
d4_e <- function(u,b)sweep(sweep(u,2,b$s,"*"),2,b$m,"+")
d4_ell <- function(u,a,b,alpha) {
  d <- a$d; n <- nrow(u)
  if(a$type==15)return(rep(log(2.7),n))
  if(d4_scale(a)) {
    z <- d4_z(u[,d+1])
    r <- exp((1-alpha)*(d4_m-z))
    y <- u[,1:d,drop=FALSE]
    v <- log(2.7)+d*log(r)+.5*(1-r^2)*rowSums(y^2)
    if(a$type==18) {
      rare <- z<d4_breaks[2]
      v <- v+ifelse(rare,log(a$p/d4_u[2])+3*r*y[,1]-4.5,log((1-a$p)/(1-d4_u[2])))
    }
    return(v)
  }
  e <- d4_e(u,b)
  if(a$type==17) return(log(2.7)+rowSums(d4_b1(e,rep(b$y,each=n))-
                dnorm(u,log=TRUE))+sum(log(b$s)))
  a$logtarget(e[,1])+log(b$s[1])-dnorm(u[,1],log=TRUE)
}
d4_features <- function(u,a,b,alpha) {
  d <- a$d
  if(a$type==15) {
    x <- u
    for(i in 2:d)x[,i] <- a$p*x[,i-1]+sqrt(1-a$p^2)*u[,i]
    x <- sweep(x,2,b$ar$mu,"+")
    return(cbind(x,x[,1]-x[,d]))
  }
  if(d4_scale(a)) {
    z <- d4_z(u[,d+1]); x <- u[,1:d,drop=FALSE]*exp(alpha*(z-d4_m))
    if(a$type==16)return(cbind(x[,1],rowMeans(x),z))
    return(cbind(x*exp(d4_m-z),z))
  }
  e <- d4_e(u,b)
  if(a$type==17)cbind(e,e[,1]-e[,2]) else e
}

# The independent switches below return log h/q0 for the complete proposal.
d4_switch <- function(a,b,u=NULL,n=NULL,base=FALSE) {
  d <- a$d
  if(!is.null(n)) {
    if(d4_scale(a)) {
      if(base) {
        z <- sample(b$loc,n,TRUE)
        u <- matrix(rnorm(n*d),n,d)
        flag <- matrix(runif(n*d)<.1,n,d)
        u[flag] <- rt(sum(flag),7)
        u[,1] <- u[,1]+ifelse(z<d4_breaks[2],b$rare,b$common)
        return(cbind(u*exp(z-d4_m),runif(n)))
      }
      j <- sample.int(4,n,TRUE)
      v <- d4_u[j]+runif(n)*diff(d4_u)[j]
      u <- matrix(rnorm(n*d),n,d)
      u[,1] <- u[,1]+ifelse(j==1,b$rare,b$common)
      return(cbind(u,v))
    }
    if(a$type==15) {
      x <- d4_init(a,n)
      if(base) {
        heavy <- runif(n)<.1
        x[heavy,] <- x[heavy,,drop=FALSE]/sqrt(rchisq(sum(heavy),7)/7)
      }
      return(x)
    }
    x <- vapply(b$b,d4_mixdraw,numeric(n),n=n)
    return(sweep(sweep(matrix(x,n,d),2,b$m),2,b$s,"/"))
  }
  if(d4_scale(a)) {
    if(!base) {
      j <- findInterval(u[,d+1],d4_u)
      m <- ifelse(j==1,b$rare,b$common)
      return(log(.25/diff(d4_u)[j])+m*u[,1]-.5*m^2)
    }
    x <- u[,1:d,drop=FALSE]
    out <- rep(-Inf,nrow(x))
    for(z in b$loc) {
      v <- x*exp(d4_m-z)
      v[,1] <- v[,1]-if(z<d4_breaks[2])b$rare else b$common
      logk <- rowSums(d4_add(log(.9)+dnorm(v,log=TRUE),log(.1)+dt(v,7,log=TRUE)))-
                      d*(z-d4_m)
      out <- d4_add(out,logk)
    }
    return(out-log(length(b$loc))-rowSums(dnorm(x,log=TRUE)))
  }
  if(a$type==15) {
    if(!base)return(numeric(nrow(u)))
    r <- rowSums(u*u)
    return(d4_add(log(.9),log(.1)+lgamma((7+d)/2)-lgamma(3.5)+
               .5*d*log(2/7)+r/2-(7+d)/2*log1p(r/7)))
  }
  e <- d4_e(u,b)
  v <- numeric(nrow(u))
  for(i in 1:d)v <- v+d4_mixlog(b$b[[i]],e[,i])+log(b$s[i])-dnorm(u[,i],log=TRUE)
  v
}
