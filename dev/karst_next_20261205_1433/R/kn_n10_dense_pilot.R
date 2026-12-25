# Localize fixed SD in all N8 routines that instantiate a reference or move.
# The corrected physical proposal bank remains anchored at the N8 width .01.
d10_old <- function(a) {
  e <- list2env(list(d4_m=log(a$sigma)),parent=environment(d8_one))
  for(k in c("d8_train","d8_one","d6_move","d6_pairdraw","d6_start","d8_tail")) {
    f <- get(k,envir=environment(d8_one))
    environment(f) <- e
    e[[k]] <- f
  }
  e
}
d10_cond <- function(a,s) {
  g <- s$g; v <- a$sigma^2
  stopifnot(all(abs(g$x-log(a$sigma))<1e-12))
  odds <- log(.05/.95)+dnorm(g$e,0,sqrt(v+.35^2),log=TRUE)-dnorm(g$e,0,a$sigma,log=TRUE)
  U <- odds%*%t(a$bits)
  if(is.null(s$groups)) {
    allow <- outer(pmin(3,rowSums(g$z)),a$K,"==")
  } else {
    set <- t(vapply(s$groups,function(ids)seq_len(a$nc)%in%ids,logical(a$nc)))
    allow <- set[s$sub,,drop=FALSE]
  }
  stopifnot(all(allow[cbind(seq_len(nrow(U)),d7_codes(g$z))]))
  U[!allow] <- -Inf
  M <- exp(U-U[cbind(seq_len(nrow(U)),max.col(U,ties.method="first"))])
  W <- s$W*M/rowSums(M); A <- colSums(W)
  stopifnot(abs(sum(A)-1)<1e-9)
  list(L=s$L,P=d7_tab(a$K+1,A,a$H),A=A,W=W,x=g$x,b=rep(a$band,length(s$W)))
}
d10_train <- function(a) {
  E <- d10_old(a)
  tr <- E$d8_train(a)
  t0 <- d4_clock()
  cells <- lapply(seq_len(a$H),function(k) {
    pop <- lapply(1:4,function(j)E$d8_one(a,"N10pilot",k,64,j,1,tr$grid[[k]],swap=TRUE)$levels[[8]])
    p <- d7_merge(pop); v <- vapply(pop,"[[",0,"L"); w <- exp(v-max(v))
    p$cv <- sd(w)/mean(w)
    p
  })
  z <- d7_pool(vapply(cells,"[[",0,"L"))
  W <- do.call(rbind,Map(function(h,p)d10_cond(a,h)$W*p,cells,z$w))
  ker <- d10_kernel(a)
  A <- colSums(W)
  Q <- d9_law(ker,A)
  parts <- d9_parts(ker,Q)
  T <- parts*A/.025
  stopifnot(max(abs(colSums(T)-1))<1e-6)
  tau <- apply(T,1,max); ce <- apply(W,2,d4_ess)
  tr$mass <- A; tr$parts <- T; tr$W <- W
  tr$pick <- A>=.01|tau>=.01|(A>=.001 & ce<50)
  tr$priority <- tau+.01*A
  risk <- t(vapply(seq_len(a$H),function(k) {
    P <- cells[[k]]
    V <- d10_cond(a,P)$W%*%parts
    q <- colSums(V)*z$w[k]/.025
    F <- vapply(seq_len(ncol(V)),function(i) {
      if(sum(V[,i])==0)return(c(Inf,0))
      d10_stats(V[,i],P$root)
    },numeric(2))
    f <- pmax(sqrt(10/F[1,]),4*F[2,])
    cat("PILTAIL",a$id,k,z$w[k],P$cv,"shares",q,"rootESS",F[1,],"max",F[2,],"\n")
    c(contribution=max(q),founder=max(q*f),joint=sqrt(sum((q*f)^2)+(z$w[k]*P$cv/.05)^2))
  },numeric(3)))
  unit <- function(v)if(sum(v)>0)v/sum(v) else rep(1/length(v),length(v))
  baseline <- unit(tr$v[,"joint"])
  tr$alloc <- cbind(baseline,unit(risk[,1]),unit(risk[,2]),.75*baseline+
                     .25*unit(risk[,3]/sqrt(lengths(tr$grid)-1)))
  cat("TRAIN",a$id,"mass",A,"maxTail",tau,"ESS",ce,"pick",tr$pick,"alloc",tr$alloc,"\n")
  tr$extra <- d4_clock()-t0
  tr
}
d10_blocks <- function(n,risk,floor) {
  stopifnot(n>=sum(floor),all(risk>=0))
  if(sum(risk)==0)risk[] <- 1
  x <- (n-sum(floor))*risk/sum(risk)
  u <- floor(x)
  j <- head(order(x-u,decreasing=TRUE),n-sum(floor)-sum(u))
  u[j] <- u[j]+1
  u+floor
}
d10_layout <- function(a,tr,n,A=0,B=0,m=2) {
  # Count in particles per population. Every path has at least two.
  base <- d8_equip(n,tr$alloc[,1])/m
  if(A==0 && m==2)N <- base else {
    N <- d10_blocks(n/m,tr$alloc[,A+1],rep(max(2,floor(n/(4*m*a$H))),a$H))
  }
  tab <- list()
  add <- function(k,ids,u,weight,path,rem=FALSE,floor=0) {
    tab[[length(tab)+1]] <<- list(k=k,ids=ids,u=u,lambda=weight,path=path,
          rem=rem,floor=floor,p=sum(a$prior[ids]))
  }
  for(k in seq_len(a$H)) {
    ids <- which(a$K==k-1)
    u <- N[k]; w <- 1
    if(B%in%c(5,6)) {
      fraction <- if(B==5).75 else .5
      if(u<6) {
        add(k,ids,u,1,"fallback")
        next
      }
      n0 <- max(2,min(u-4,round(u*fraction)))
      add(k,ids,n0,fraction,"whole")
      u <- u-n0; w <- 1-fraction
    }
    if(!B || length(ids)==1) {
      add(k,ids,u,w,"direct")
      next
    }
    chosen <- ids[tr$pick[ids]]
    if(B!=1 && length(chosen)==length(ids))chosen <- setdiff(chosen,ids[which.max(tr$mass[ids])])
    chosen <- chosen[order(tr$priority[chosen],decreasing=TRUE)]
    repeat {
      rest <- setdiff(ids,chosen)
      f <- 0
      if(B%in%2:4&&length(rest)) {
        total <- colSums(tr$parts[ids,,drop=FALSE])
        T <- colSums(tr$parts[rest,,drop=FALSE])/pmax(total,1e-300)
        mass <- sum(tr$mass[rest])/max(sum(tr$mass[ids]),1e-300)
        ess <- d4_ess(rowSums(tr$W[,rest,drop=FALSE]))
        f <- c(.70,.85,.70+.20*min(1,max(mass,T,1-ess/50)))[B-1]
      }
      reserve <- if(length(rest))max(2,ceiling(f*u-1e-12)) else 0
      if(2*length(chosen)+reserve<=u)break
      chosen <- head(chosen,-1)
    }
    groups <- c(as.list(chosen),if(length(rest))list(rest))
    p <- vapply(groups,function(g)sum(tr$mass[g]),0)
    minN <- rep(2,length(groups))
    if(length(rest))minN[length(groups)] <- reserve
    size <- d10_blocks(u,p,minN)
    for(j in seq_along(groups))add(k,groups[[j]],size[j],w,"split",
        length(rest)>0 && j==length(groups),f)
  }
  size <- vapply(tab,"[[",0,"u")
  cover <- Reduce("+",lapply(tab,function(z)z$lambda*(seq_len(a$nc)%in%z$ids)))
  stopifnot(all(size>=2),sum(size)*m==n,max(abs(cover-1))<1e-12,
    abs(sum(vapply(tab,function(z)z$p*z$lambda,0))-1)<1e-12)
  list(tab=tab,m=m,N=N)
}
