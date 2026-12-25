d11_fixed <- function(a,H,P,ker) {
  stopifnot(abs(sum(P)-1)<1e-8,all(P>=0),all(H$P>0))
  w <- H$A*(P/H$P)[a$K+1]
  stopifnot(abs(sum(w)-1)<1e-8)
  c(d9_law(ker,w)[,4:5])
}
d11_range <- function(x)max(apply(x,2,function(y)diff(range(y))))
d11_select <- function(type) {
  keys <- switch(type,A=paste0("A",0:3),B=c("B0","B11","B12","B13","B2","B31","B32","B33","B4"),C=paste0("C",0:4))
  all <- lapply(d11_cases(),function(a) {
    a <- d10_fit(a); tr <- d11_train(a)
    stopifnot(all(tr$P>0))
    union <- tr$pick
    data <- lapply(seq_along(keys),function(i) {
      A <- if(type=="A")i-1 else 0; B <- if(type=="B")keys[i] else "B0"
      C <- if(type=="C")i-1 else 0
      start <- d4_clock()
      draws <- lapply(1:4,function(r) {
        S <- d11_stream(a,tr,paste0("pilot",type),i-1,1024,r,A,B,C)
        h <- S[[8]]; y <- d10_cond(a,h); obs <- d9_law(tr$ker,y$A)
        J <- d10_tail(a,h,y,obs,tr$ker)
        ee <- apply(y$W,2,d4_ess)
        pick <- d11_screened(y$A,ee,d9_parts(tr$ker,obs)*y$A/.025)
        fixed <- d11_fixed(a,y,tr$P,tr$ker)
        cat("SCREEN",a$id,keys[i],r,"K",y$P,"A",y$A,"ce",ee,
             "fixed",fixed,"raw",obs,"tails",c(t(J$tail)),"\n")
        list(V=c(h$L,d4_ess(h$W),max(h$W),J$stats,attr(S,"diag")),
             Q=c(obs[,4:5]),F=fixed,ce=ee,pick=pick)
      })
      time <- d4_clock()-start
      mat <- function(v)do.call(rbind,lapply(draws,"[[",v))
      union <<- union|apply(mat("pick"),2,any)
      list(V=mat("V"),Q=mat("Q"),F=mat("F"),ce=mat("ce"),time=time)
    })
    base <- data[[1]]
    do.call(rbind,lapply(seq_along(keys),function(i) {
      d <- data[[i]]; x <- d$V; w <- d$ce[,union,drop=FALSE]
      b <- base$ce[,union,drop=FALSE]
      loss <- sum(w<50 & b>=50); weak <- sum(b<50 & w<.8*b)
      particle <- sum(x[,2]<100|x[,3]>.01)
      comp <- sum(apply(w,1,min)<50)
      tail <- sum(x[,4]<50)
      ancestry <- sum(x[,5]<10|x[,6]>.25|x[,7]>.75)
      f <- d11_range(d$F); q <- d11_range(d$Q); z <- diff(range(x[,1]))
      score <- particle+comp+tail+ancestry+loss+weak+
        log1p(z/.005)+log1p(f/.01)+log1p(q/.01)+log1p(d$time/base$time)
      data.frame(id=a$id,variant=keys[i],score,particle,comp,tail,ancestry,loss,weak,
          nUnion=sum(union),shape=f,endpoints=q,spread=z,minCE=min(w),minTE=min(x[,4]),
          minTF=min(x[,5]),maxF=max(x[,6]),maxP=max(x[,7]),reset=sum(x[,9]),
          preMoves=sum(x[,10]),up=sum(x[,11]),down=sum(x[,12]),returns=sum(x[,13]),
          rate=sum(x[,2])/d$time,cpu=d$time,training=tr$full+tr$extra)
    }))
  })
  D <- do.call(rbind,all)
  y <- vapply(keys,function(k)sum(D$score[D$variant==k]),0)
  stopifnot(all(is.finite(y)),all(D$cpu>0))
  winner <- keys[1+which.min(y[-1])]
  cat("RANK",type,keys,y,"SELECT",winner,"\n")
  D$selected <- D$variant==winner
  d8_write(D,paste0(type,".tsv"))
  kn_run2_assert_guard()
}
