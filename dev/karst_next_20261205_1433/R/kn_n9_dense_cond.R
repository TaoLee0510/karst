d9_cond <- function(a,s,t,arm,rb=TRUE) {
  g <- s$g
  if(is.null(s$groups)&&rb)return(d8_cond(a,s,t,if(arm==0)0 else 6))
  if(rb) {
    odds <- log(.05/.95)+dnorm(g$e,0,sqrt(.01^2+.35^2),log=TRUE)-dnorm(g$e,0,.01,log=TRUE)
    block <- t(vapply(s$groups,function(ids)seq_len(a$nc)%in%ids,logical(a$nc)))
    U <- odds%*%t(a$bits)
    U[!block[s$sub,,drop=FALSE]] <- -Inf
    M <- exp(U-U[cbind(seq_len(nrow(U)),max.col(U,ties.method="first"))])
    M <- M/rowSums(M)
    stopifnot(all(block[cbind(s$sub,d7_codes(g$z))]))
  } else M <- outer(d7_codes(g$z),seq_len(a$nc),"==")
  stopifnot(max(abs(rowSums(M)-1))<1e-10)
  W <- s$W*M
  A <- colSums(W)
  list(L=s$L,P=d7_tab(a$K+1,A,a$H),A=A,W=W,x=g$x,b=rep(4,length(s$W)))
}
d9_aux <- function(a,g,W) {
  t(vapply(seq_len(a$d),function(i) {
    j <- if(i%%2)i+1 else i-1
    y <- a$y[i]+a$rho*(g$e[,j]-a$y[j])
    R <- .05^2*(1-a$rho^2)
    V <- 1/(1/(.01^2+.35^2*(0:1))+1/R)
    wt <- vapply(0:1,function(k)rowSums(W[,a$bits[,i]==k,drop=FALSE]),numeric(nrow(W)))
    d5_obs(c(wt),c(outer(y/R,V)),rep(sqrt(V),each=nrow(W)))
  },numeric(5)))
}
d9_split <- function(a,g,h,q,ker,arm,n) {
  # Diagnostic substitutions never enter the estimator.
  if(any(h$A<=0))return(c(massOnly=NA,assignmentOnly=NA,shapeOnly=NA,fullAux=NA,interaction=NA))
  K <- a$K+1
  W <- cbind(base=q$A,mass=q$A*h$P[K]/q$P[K],assignment=h$A*q$P[K]/h$P[K],both=h$A)
  stopifnot(max(abs(colSums(W)-1))<1e-9)
  z <- lapply(1:4,function(j)d9_law(ker,W[,j])[,4:5])
  other <- lapply(1:4,function(j)
    d9_aux(a,g,sweep(h$W,2,W[,j]/h$A,"*"))[,4:5])
  values <- do.call(cbind,lapply(c(z,other),function(x)c(x-z[[1]])))
  colnames(values) <- c("truth","mass","assignment","both","shape","massShape","assignmentShape","all")
  interactions <- values[,"all"]-rowSums(values[,c("mass","assignment","shape")])
  cat("FACTORS",a$id,arm,n,c(values),interactions,"\n")
  e <- apply(abs(values),2,max)
  setNames(c(e[c("mass","assignment","shape","all")],max(abs(interactions))),
           c("massOnly","assignmentOnly","shapeOnly","fullAux","interaction"))
}
d9_anchor <- function(a,s,r,q,obs) {
  c0 <- d8_ess(a,r,q,s$root)
  tail <- d8_tail(a,r,obs)
  te <- min(vapply(tail,function(t)d4_ess(t$w),0))
  tf <- min(vapply(tail,function(t)d7_ancestor(t$w,s$root)[1],0))
  bias <- max(vapply(tail,function(t)abs(t$delta)/t$density,0))
  anc <- d7_ancestor(s$W,s$root)
  u <- c(ess=d4_ess(s$W),top=max(s$W),ce=c0$ce,cf=c0$founder,te=te,tf=tf,
         anc=anc[1],largest=anc[2],pop=max(s$island),integration=bias)
  list(stats=u,label=c0$label)
}
