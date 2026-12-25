d8_cases <- function(held=FALSE) {
  one <- function(i,y,rho,h=0) {
    d <- length(y)
    a <- list(id=paste0("T",i,if(held)"_held" else ""),d=d,y=y,rho=rho,free=i==34,
              tiny=h,held=held,tilt=0)
    a$tab <- d6_cells(a,4,256)$tab
    a$tab$b <- if(a$free)a$tab$J else 4
    a$bits <- outer(0:(2^d-1),2^(0:(d-1)),function(x,y)x%/%y%%2)
    a$K <- pmin(3,rowSums(a$bits))
    a$H <- nrow(a$tab)
    a
  }
  if(held)list(one(31,c(.105,-.118,.109,-.145),-.15),one(32,c(.19,-.235,.23,-.25),.28),
     one(33,c(.093,-.048),0),one(34,c(.112,-.135),-.25,.39)) else
    list(one(31,c(.09,-.11,.12,-.13),.2),one(32,c(.20,-.22,.24,-.26),.35),
         one(33,c(.09,-.05),0),one(34,c(.10,-.14),.3,.45))
}
d8_file <- function(name)file.path(Sys.getenv("KN8_DIR"),name)
d8_write <- function(x,name)write.table(x,d8_file(name),sep="\t",quote=FALSE,row.names=FALSE)
d8_region <- function(a,K,b)1+K+if(a$free)3*(b-1) else 0
d8_law <- function(a,x,W) {
  # W is particle by assignment. Integrate physical pairs conditional on z and x.
  H <- vector("list",a$d)
  for(i in seq(1,a$d,2)) {
    h <- d6_pair(a,i,1,x)$h
    code <- 1+a$bits[,i]+2*a$bits[,i+1]
    p <- vapply(1:4,function(k)rowSums(W[,code==k,drop=FALSE]),numeric(nrow(W)))
    take <- function(k)matrix(unlist(lapply(h,"[[",k)),ncol=4)
    for(j in 1:2)H[[i+j-1]] <- list(p=matrix(p,ncol=4),m=take(paste0("m",j)),s=sqrt(take(paste0("v",j))))
  }
  H
}
d8_obs <- function(law) t(vapply(law,function(h)d5_obs(c(h$p),c(h$m),c(h$s)),numeric(5)))
d8_reweight <- function(law,f)lapply(law,function(h) {h$p <- f*h$p;h})
d8_flat <- function(a,W,b) {
  A <- colSums(W)
  cell <- numeric(a$H)
  for(j in unique(b)) {
    C <- colSums(W[b==j,,drop=FALSE])
    cell[d8_region(a,0:min(a$d,3),j)] <- d7_tab(a$K+1,C,min(a$d,3)+1)
  }
  list(A=A,P=cell)
}
d8_ref <- function(a,t,n=64) {
  x <- d4_m; lw <- 0; b <- 4
  if(a$free) {
    g <- n2_legendre(n)
    x <- c(outer(g$u,diff(d4_breaks))+rep(d4_breaks[1:4],each=n))
    lw <- log(c(outer(g$w,diff(d4_breaks))))+(1-t)*d4_prior(x)+t*d6_mix(a,x)
    b <- rep(1:4,each=n)
  }
  L <- matrix(lw+t*log(2.7),length(x),2^a$d)
  for(i in seq(1,a$d,2)) {
    h <- d6_pair(a,i,t,x)$h
    code <- 1+a$bits[,i]+2*a$bits[,i+1]
    L <- L+matrix(unlist(lapply(h,"[[","lp")),ncol=4)[,code,drop=FALSE]
  }
  pool <- n2_lse(c(L)); W <- exp(L-pool); r <- d8_flat(a,W,b)
  r$L <- pool; r$W <- W; r$x <- x; r$b <- b
  if(t==1) {
    r$law <- d8_law(a,x,W)
    r$obs <- d8_obs(r$law)
  }
  r
}
d8_export <- function(a,t,r) {
  do.call(rbind,lapply(0:a$H,function(k) {
    K <- b <- -1; W <- r$W; P <- 1
    if(k) {
      K <- a$tab$K[k]; b <- a$tab$b[k]
      P <- r$P[k]; W[r$b!=b,] <- 0; W[,a$K!=K] <- 0; W <- W/P
    }
    A <- c(colSums(W),rep(0,16-ncol(W))); names(A) <- paste0("c",0:15)
    obs <- rep(NA_real_,20)
    if(t==1)obs[seq_len(5*a$d)] <- c(t(d8_obs(d8_law(a,r$x,W))))
    names(obs) <- paste0("obs",rep(1:4,each=5),"_",c("mean","var","sign","lo","hi"))
    data.frame(id=a$id,t,K,b,L=r$L+log(P),P,as.list(A),as.list(obs))
  }))
}
d8_refs <- function(a) {
  refs <- lapply(c(0,d6_times),function(t) {
    r <- d8_ref(a,t)
    h <- d6_ref(a,t,n=128)
    err <- max(abs(c(h$L-r$L,h$alloc-r$A,h$obs-r$obs)))
    v <- d8_export(a,t,r)
    if(a$free) {
      u <- d8_export(a,t,d8_ref(a,t,128))
      err <- max(err,abs(as.matrix(v[,-1])-as.matrix(u[,-1])),na.rm=TRUE)
    }
    if(t==0)err <- max(err,abs(r$P-a$tab$p),abs(r$L))
    cat("REF",a$id,t,"error",err,"L",r$L,"P",r$P,"obs",r$obs,"\n")
    stopifnot(err<1e-7,all(r$P>0),abs(sum(r$P)-1)<1e-10)
    r$out <- v
    r
  })
  refs
}
