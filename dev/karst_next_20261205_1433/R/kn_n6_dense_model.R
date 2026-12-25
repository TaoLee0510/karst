# All physical levels include normalized likelihood constants.
d6_times <- c(.1,.25,.5,.75,.9,.95,.99,1)
d6_schedule <- c(.0025,.01,.025,.05,d6_times)
d6_cases <- function(held=FALSE) {
  make <- function(type,d,y,rho)lapply(seq_along(d),function(i)
    list(id=paste0("T",type,"_",if(held)"held" else i),d=d[i],y=rep(y,length.out=d[i]),
         rho=rho,free=type==25,tiny=if(held).35 else .5,held=held))
  if(held)c(make(23,2,c(.105,-.125),.12),make(24,6,c(.12,-.14,.16,-.18)*.91,-.22),
     make(25,2,c(.115,-.15),.18),make(26,14,c(.158,-.162),.08)) else
    c(make(23,2,c(.09,-.14),0),make(24,c(4,8,12,16),c(.12,-.14,.16,-.18),.35),
      make(25,2,c(.12,-.14),-.25),make(26,16,c(.16,-.16),0))
}
d6_bound <- range(d4_breaks)
d6_tn <- function(x,m,s)dnorm(x,m,s,log=TRUE)-log(diff(pnorm(d6_bound,m,s)))
d6_mix <- function(a,x) {
  d4_add(log(a$tiny)+d6_tn(x,log(.00015),.42),log1p(-a$tiny)+d6_tn(x,log(.02),.62))
}
d6_fit <- function(a) {
  # Scalar working proposals only. The challenge never enters the bank.
  yy <- unique(a$y)
  bank <- lapply(yy,function(y)d4_bank(d4_bfun(y),paste("N6",a$id,y),.01,.5))
  a$bank <- bank[match(a$y,yy)]
  a$m <- vapply(a$bank,function(b)b$m[1],0)
  a$s <- vapply(a$bank,function(b)b$s[1],0)
  if(a$free) {
    fn <- function(x) {
      u <- c(log(.00015),log(.02)); s <- c(.42,.62)
      r <- exp(log(a$tiny)+d6_tn(x,u[1],s[1])-d6_mix(a,x))
      g <- (x-u)/s^2
      list(J=-d6_mix(a,x),g=sum(c(r,1-r)*g),
        H=matrix(sum(c(r,1-r)/s^2)-r*(1-r)*diff(g)^2))
    }
    a$sb <- d4_bank(fn,paste("N6",a$id,"scale"),1,12)
    stopifnot(length(a$sb$m)==2,all(a$sb$m>min(d6_bound)),all(a$sb$m<max(d6_bound)))
  }
  a
}
d6_q <- function(a,x,A) {
  if(A==1)return(d4_prior(x))
  h <- a$sb
  val <- d6_tn(x,h$m[1],h$s[1])
  if(A==2)return(val)
  d4_add(log(.2)+d4_prior(x),log(.8)+d4_add(log(h$p[1])+val,
     log(h$p[2])+d6_tn(x,h$m[2],h$s[2])))
}
# Conditional integral of an adjacent pair, including both priors on z.
# The product of powers of physical q and prior densities contributes both
# determinant terms. The common shift from 2.7 and log scale stays outside.
d6_pair <- function(a,i,t,x,base=FALSE) {
  j <- i+1
  r <- a$rho; h <- 1/(.05^2*(1-r*r)); c12 <- -t*r*h
  y <- a$y[i]; v <- a$y[j]
  bh <- t*h*(y-r*v); bv <- t*h*(v-r*y)
  constant <- -.5*t*(2*log(2*pi*.05^2)+log1p(-r^2)+h*(y*y+v*v-2*r*y*v))
  if(base) {
    constant <- constant-(1-t)*(log(a$s[i]*a$s[j])+
      .5*((a$m[i]/a$s[i])^2+(a$m[j]/a$s[j])^2))
    bh <- bh+(1-t)*a$m[i]/a$s[i]^2
    bv <- bv+(1-t)*a$m[j]/a$s[j]^2
  }
  out <- lapply(0:3,function(k) {
    z1 <- k%%2; z2 <- k%/%2
    D1 <- exp(2*x)+.35^2*z1; D2 <- exp(2*x)+.35^2*z2
    l <- if(base)t else 1
    p <- t*h+l/D1; q <- t*h+l/D2
    if(base) { p <- p+(1-t)/a$s[i]^2; q <- q+(1-t)/a$s[j]^2 }
    det <- p*q-c12^2
    m1 <- (q*bh-c12*bv)/det; m2 <- (p*bv-c12*bh)/det
    lp <- log(if(z1).05 else .95)+log(if(z2).05 else .95)+constant+
      .5*(m1*bh+m2*bv-log(det)-l*log(D1*D2))
    list(lp=lp,m1=m1,m2=m2,v1=q/det,v2=p/det,cov=-c12/det)
  })
  L <- Reduce(d4_add,lapply(out,"[[","lp"))
  list(L=L,h=out,p=lapply(out,function(h)exp(h$lp-L)))
}
d6_ref <- function(a,t,base=FALSE,A=1,n=64,print=FALSE) {
  d <- a$d; x <- d4_m; lw <- 0
  if(a$free) {
    g <- n2_legendre(n)
    x <- c(outer(g$u,diff(d4_breaks))+rep(d4_breaks[1:4],each=n))
    lw <- log(c(outer(g$w,diff(d4_breaks))))+(1-t)*d6_q(a,x,A)+t*d6_mix(a,x)
  }
  pair <- lapply(seq(1,d,2),function(i)d6_pair(a,i,t,x,base))
  logz <- d4_norm(lw+Reduce("+",lapply(pair,"[[","L"))+t*log(2.7))
  w <- logz$w
  codes <- 0:(2^d-1L)
  alloc <- rep(1,length(codes)); count <- 0
  broad <- numeric(d); obs <- NULL
  if(t==1)obs <- matrix(0,d,5)
  for(j in seq_along(pair)) {
    g <- pair[[j]]
    # Only T25 has a shared scale. It has exactly one pair.
    pp <- vapply(g$p,function(p)sum(w*p),0)
    bits <- codes%/%4^(j-1)%%4
    alloc <- alloc*pp[1+bits]
    count <- count+bits%%2+bits%/%2
    b <- 2*j-1
    broad[b:(b+1)] <- pp[c(2,3)]+pp[4]
    if(t==1)for(k in 1:2) {
      take <- function(field)unlist(lapply(g$h,"[[",paste0(field,k)))
      obs[b+k-1,] <- d5_obs(w*unlist(g$p),take("m"),sqrt(take("v")))
    }
  }
  stopifnot(abs(sum(alloc)-1)<1e-9,abs(sum(w)-1)<1e-9)
  K <- vapply(0:3,function(j)sum(alloc[pmin(count,3)==j]),0)
  reg <- if(a$free)colSums(matrix(w,n))
  active <- which(alloc>=.01)
  rem <- sum(alloc[alloc<.01])
  p <- c(broad,K,reg,alloc[active],rem)
  if(print) {
    cat(if(base || A!=1)"ALT" else "REF",a$id,t,"logZ",logz$log,"p",p,"obs",obs,"\n")
    cat("ENUM",a$id,t,"base",base,"A",A,length(alloc),length(active),max(alloc),rem,
        "codes",active-1L,"sha256",digest::digest(alloc,algo="sha256"),"\n")
  }
  list(L=logz$log,p=p,obs=obs,alloc=alloc,idx=active)
}
d6_refs <- function(a,base=FALSE,A=1)lapply(d6_times,function(t) {
  r <- d6_ref(a,t,base,A,print=TRUE)
  if(a$free) {
    b <- d6_ref(a,t,base,A,n=128)
    gap <- max(abs(c(r$L-b$L,r$alloc-b$alloc,r$p-b$p,r$obs-b$obs)))
    cat("REFINE",t,base,A,gap,"\n");stopifnot(gap<1e-7)
  }
  r
})
