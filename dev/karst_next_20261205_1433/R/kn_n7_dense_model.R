d7_cases <- function(held=FALSE) {
  make <- function(j,d,y,rho,tilt=0)lapply(seq_along(d),function(i)list(
    id=paste0("T",j,"_",if(held)"held" else i),d=d[i],y=rep(y,length.out=d[i]),
    rho=rho,tilt=tilt,free=j==30,tiny=if(held).3 else .4,held=held))
  if(held)c(make(27,6,c(.165,-.175,.155,-.185),.44),
            make(28,4,c(.048,-.052,.04,-.058),-.09,19.6),
            make(29,14,c(.156,-.164),.045),make(30,2,c(.115,-.135),.22)) else
    c(make(27,8,c(.16,-.19,.18,-.17),.5),
      make(28,4,c(.045,-.055,.05,-.06),0,19),
      make(29,c(4,8,12,16),c(.16,-.16),.08),make(30,2,c(.10,-.15),-.4))
}
d7_reference <- function(a,t,n=64,show=TRUE) {
  q <- d6_ref(a,t,n=n)
  code <- 0:(length(q$alloc)-1)
  count <- Reduce("+",lapply(0:(a$d-1),function(i)code%/%2^i%%2))
  if(a$tilt>0) {
    w <- q$alloc*exp(a$tilt*t*(count==a$d))
    q$L <- q$L+log(sum(w))
    q$alloc <- w/sum(w)
    q$idx <- which(q$alloc>=.01)
    broad <- vapply(0:(a$d-1),function(i)sum(q$alloc*(code%/%2^i%%2)),0)
    K <- vapply(0:3,function(i)sum(q$alloc[pmin(count,3)==i]),0)
    q$p <- c(broad,K,q$alloc[q$idx],sum(q$alloc[-q$idx]))
    if(t==1)for(i in seq(1,a$d,2)) {
      h <- d6_pair(a,i,1,d4_m)$h
      label <- code%/%2^(i-1)%%4
      at <- function(k)vapply(h,"[[",0,k)[1+label]
      for(j in 1:2)q$obs[i+j-1,] <- d5_obs(q$alloc,at(paste0("m",j)),sqrt(at(paste0("v",j))))
    }
  }
  q$K <- c(rowsum(q$alloc,count))
  stopifnot(abs(sum(q$K)-1)<1e-9,abs(sum(q$alloc)-1)<1e-9)
  if(show) {
    cat("REF",a$id,t,"logZ",q$L,"p",q$p,"obs",q$obs,"\n")
    cat("ENUM",a$id,t,length(code),length(q$idx),max(q$alloc),sum(q$alloc[q$alloc<.01]),
        "K",q$K,"all",tail(q$alloc,1),"sha256",digest::digest(q$alloc,algo="sha256"),"\n")
  }
  q
}
d7_refs <- function(a)lapply(d6_times,function(t) {
  h <- d7_reference(a,t)
  if(a$free) {
    b <- d7_reference(a,t,128,FALSE)
    gap <- max(abs(c(b$L-h$L,b$p-h$p,b$K-h$K,b$obs-h$obs)))
    cat("REFINE",t,gap,"\n");stopifnot(gap<1e-7)
  }
  h
})
d7_ancestor <- function(w,id) {
  if(!length(w)||sum(w)<=0)return(c(0,0,0))
  p <- rowsum(w,id,reorder=FALSE)/sum(w)
  c(1/sum(p*p),max(p),sum(p>0))
}
d7_pool <- function(logZ) {
  L <- n2_lse(logZ)
  list(L=L-log(length(logZ)),w=exp(logZ-L))
}
d7_resample <- function(w,method) {
  n <- length(w)
  stopifnot(all(w>=0),abs(sum(w)-1)<1e-8,method %in% 1:3)
  strat <- function(p,k) {
    a <- cumsum(p); a <- a/a[length(a)]
    findInterval((seq_len(k)-1+runif(k))/k,a)+1L
  }
  if(method==1) {
    j <- sample.int(n)
    return(j[d4_systematic(w[j])])
  }
  if(method==2)return(strat(w,n))
  q <- n*w/sum(w); b <- floor(q)
  k <- n-sum(b)
  c(rep(seq_len(n),b),if(k)strat(q-b,k))
}
