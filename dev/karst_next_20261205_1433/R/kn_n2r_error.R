# Evidence and distribution diagnostics for the local dense study.
nr_cond <- function(draws,n) {
  take <- seq_len(n)
  x <- do.call(rbind,lapply(draws,function(d)d$cond$x[take,,drop=FALSE]))
  lw <- unlist(lapply(draws,function(d)d$cond$logw[take]))
  logsum <- n2_lse(lw); w <- exp(lw-logsum)
  values <- cbind(x,x[,1]-x[,2])
  obs <- t(vapply(1:3,function(i) {
    m <- values[,i]; s <- draws[[1]]$cond$sd[i]
    mu <- sum(w*m)
    q <- function(u) {
      if(s==0) {
        ix <- order(m)
        return(m[ix[which(cumsum(w[ix])>=u)[1]]])
      }
      uniroot(function(t)sum(w*pnorm(t,m,s))-u,c(min(m)-10*s,max(m)+10*s),
              tol=1e-10)$root
    }
    c(mean=mu,variance=s^2+sum(w*(m-mu)^2),positive=sum(w*pnorm(m,0,s)),
      lo=q(.025),hi=q(.975))
  },numeric(5)))
  ess <- 1/sum(w^2)
  list(logF=logsum-log(length(w)),p=1,obs=obs,ess=ess,maxw=max(w),
       component=ess,ok=ess>=max(100,.05*length(w)) && max(w)<=.01)
}

nr_diff <- function(a,b) {
  delta <- abs(a$obs-b$obs)
  x <- a$obs[,1]; y <- b$obs[,1]
  rho <- if(length(x)==3 && length(unique(x[1:2]))>1 && length(unique(y[1:2]))>1)
    cor(x[1:2],y[1:2],method="spearman") else NA_real_
  c(logF=abs(a$logF-b$logF),mass=max(abs(a$p-b$p)),mean=max(delta[,1]),
    positive=max(delta[,3]),endpoints=max(delta[,4:5]),
    reversals=sum(x*y<0 & delta[,1]>.01),rankFail=as.integer(is.finite(rho) && rho<.99))
}

nr_eval <- function(a,b,qs,rule,key,truth) {
  seeds <- c()
  timing <- proc.time()
  draws <- lapply(1:2,function(e) lapply(1:4,function(r) {
    d <- nr_sample(a,qs[[e]],b,rule,16384,paste(key,rule,e,r))
    seeds <<- c(seeds,d$seed)
    cat("DRAW",key,rule,e,r,d$seed,digest::digest(d,algo="sha256"),
        "logwrange",range(d$logw),"\n")
    d
  }))
  stopifnot(!anyDuplicated(seeds))
  cpu <- function()sum((proc.time()-timing)[1:2])
  drawcpu <- cpu()
  scores <- list()
  for(type in if(a$d==2) c("raw","Q1") else "raw") {
    summarize <- if(type=="raw") n2_draws else nr_cond
    qid <- if(type=="Q1") type else if(rule=="IID") "Q0" else "Q2"
    prev <- NULL
    gate <- c(logF=.005,mass=.01,mean=.01,positive=.01,endpoints=.01,reversals=0,rankFail=0)
    streak <- gate*0
    for(n in c(256,1024,4096,16384)) {
      pooled <- lapply(draws,summarize,n=n)
      streams <- lapply(draws,function(D) lapply(D,function(x)summarize(list(x),n)))
      z <- c(streams[[1]],streams[[2]])
      good <- vapply(z,function(u)u$ok && all(u$component[truth$p>=.01]>=50),TRUE)
      spread <- function(D) apply(combn(4,2,function(i)nr_diff(D[[i[1]]],D[[i[2]]])),1,max)
      pair <- function(y) pmax(nr_diff(pooled[[1]],y[[1]]),nr_diff(pooled[[2]],y[[2]]))
      metrics <- cbind(delta=if(is.null(prev)) gate+Inf else pair(prev),
         primary=spread(streams[[1]]),validation=spread(streams[[2]]),
         cross=nr_diff(pooled[[1]],pooled[[2]]),truth=pair(list(truth,truth)))
      # Require reference accuracy as well as agreement on each of the last two steps.
      streak <- ifelse(all(good) & apply(metrics,1,max)<=gate,streak+1,0)
      for(i in seq_along(z)) {
        v <- z[[i]]
        cat("STREAM",key,rule,qid,n,i,good[i],v$ess,v$maxw,v$component,n2_vector(v),"\n")
      }
      for(i in 1:2) {
        v <- pooled[[i]]
        cat("POOL",key,rule,qid,n,i,v$logF,v$p,v$obs,
            "equal",v$equal,"overlap",v$overlap,"\n")
      }
      cat("GATE",key,rule,qid,n,sum(good),"streak",streak,"delta,A,B,cross,truth",
          c(metrics),"\n")
      prev <- pooled
    }
    worst <- apply(metrics,1,max)
    scores[[qid]] <- data.frame(case=key,rule=rule,q=qid,pass=all(streak>=2),
       nGood=sum(good),logOK=streak[1]>=2,massOK=streak[2]>=2,meanOK=streak[3]>=2,
       signOK=streak[4]>=2,endOK=streak[5]>=2,rankOK=streak[7]>=2,
       logErr=worst[1],pErr=worst[2],muErr=worst[3],signErr=worst[4],
       endErr=worst[5],endTruth=metrics[5,5],rankFail=worst[7],row.names=NULL)
  }
  cat("CPU",key,rule,"generation",drawcpu,"total",cpu(),"\n")
  do.call(rbind,scores)
}

nr_search_check <- function(a,runs,common,truth) {
  # Freeze labels using the blind plus wide bank. Discovery compared both by
  # M1 and by direct importance sampling of the unchanged target.
  summarize <- function(b) {
    label <- vapply(b$modes,function(g) which(vapply(common$modes,function(m)
      as.logical(n2_match(g,m)["merge"]),TRUE)),integer(1))
    p <- numeric(length(common$p)); p[label] <- b$p
    list(logF=b$logF,p=p,obs=rbind(n2_normal(b$p,
       vapply(b$modes,function(g)g$x[1],0),
       vapply(b$modes,function(g)1/sqrt(g$H[1,1]),0))))
  }
  full <- summarize(common)
  for(id in names(runs)) {
    prev <- numeric(length(common$p))
    for(n in c(4,8,16,40,80)) {
      bank <- n2_bank(a$fn,runs[[id]][seq_len(n)])
      v <- summarize(bank)
      cat("BANK",id,n,bank$fail,"newM1",sum(full$p[prev==0 & v$p>0]),
          "missingM1",sum(full$p[v$p==0]),"missingSoft",sum(truth$p[v$p==0]),
          "matched",v$p,"vsUnion",nr_diff(v,full),"signed",v$obs-full$obs,"\n")
      prev <- v$p
      qq <- nr_proposal(bank,nr_profile(a$fn,bank,id),"0",FALSE)
      for(r in 1:4) {
        d <- nr_sample(a,qq,common,"RQ",16384,paste("E3",id,n,r))
        w <- n2_draws(list(d),16384)
        cat("E3",id,n,r,d$seed,"ess,maxw,ce",w$ess,w$maxw,w$component,
            "mass",w$p,"vsTruth",nr_diff(w,truth),"hash",
            digest::digest(d,algo="sha256"),"\n")
      }
    }
  }
}
