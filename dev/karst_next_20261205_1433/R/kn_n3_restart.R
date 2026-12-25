# Local T11-T14 only. Construction receives joint evaluations and model
# conditionals. Independent roots and marginal reference summaries stay separate.
n3_cpu <- function() sum(proc.time()[1:2])
n3_seed <- function(...) n2_seed("N3","dense",...)
n3_cases <- function(held=FALSE) {
  rows <- function(type,a,p=0,d=1L)
    data.frame(id=paste0("T",type,"_",if(held)"reserved" else seq_along(a)),type,a,p,d)
  if(held) rbind(rows(11,4),rows(12,8,.02),rows(13,3),rows(14,4.5,d=12L)) else
    rbind(rows(11,c(1,3,6)),rows(12,c(6,9,12),c(.1,.03,.01)),rows(13,c(1,2,4)),
          rows(14,c(1,3,6),d=c(4L,8L,16L)))
}
n3_model <- function(row) {
  a <- row$a; type <- row$type; p <- row$p; d <- row$d
  # Vectorized conditional log density, valid also for joint scale quadrature.
  logg <- function(x,z) {
    if(type %in% c(11,14)) return(dnorm(x,a*z,1,log=TRUE))
    if(type==12) {
      l <- log1p(-p)+dnorm(x,log=TRUE)
      r <- log(p)+dnorm(x,a+z,.6,log=TRUE)
    } else {
      l <- dnorm(x,-a*(1+z),1,log=TRUE)-log(2)
      r <- dnorm(x,a*(1+z),1,log=TRUE)-log(2)
    }
    pmax(l,r)+log1p(exp(-abs(l-r)))
  }
  objective <- function(z) {
    stopifnot(length(z)==1,abs(z)<=1)
    if(type %in% c(11,14)) return(function(x)
      list(J=-log(1.35)-dnorm(x,a*z,1,log=TRUE),g=x-a*z,H=matrix(1)))
    mu <- if(type==12) c(0,a+z) else c(-1,1)*a*(1+z)
    s <- if(type==12) c(1,.6) else c(1,1)
    lp <- if(type==12) log(c(1-p,p)) else log(c(.5,.5))
    function(x) {
      v <- lp+dnorm(x,mu,s,log=TRUE)
      L <- n2_lse(v)
      w <- exp(v-L); g <- (x-mu)/s^2
      list(J=-log(1.35)-L,g=sum(w*g),
           H=matrix(sum(w/s^2)-w[1]*w[2]*diff(g)^2))
    }
  }
  model <- list(id=row$id,logg=logg,objective=objective,d=d,
                prior=function(n)rnorm(n))
  if(d>1) model$y <- function(x,i) (-1)^i*x/2+.15/sqrt(d-1)*(x^2-1)
  model
}

# N2 original bank, dimension-normalized radial, weak-axis, innovation and hybrid.
# After the exact T14 reduction all search vectors have dimension one.
n3_starts <- function(model,z,rule,bank) {
  seed <- n3_seed(model$id,sprintf("%.16g",z),rule,bank,"start")
  base <- c(-3,3,0,.5,rnorm(36),rnorm(40)*rep(c(1,3),20))
  rad <- c(.5,1,2,4,8,16)
  axis <- as.vector(outer(sample(c(-1,1)),rad))
  # Use a local curvature scale only after replay. A missing or singular
  # central mode falls back to the standardized innovation axis.
  center <- n2_start(model$objective(z),0)
  width <- if(is.null(center))1 else 1/sqrt(center$H[1,1])
  origin <- if(is.null(center))0 else center$x
  prior <- model$prior(80L)
  random <- function(r) origin+width*r*sample(c(-1,1),length(r),replace=TRUE)
  starts <- switch(rule,
    "0"=base,
    A=random(rep(rad,length.out=80)),
    B=origin+width*rep(axis,length.out=80),
    C=prior,
    D=c(base[1:4],random(c(.5,1,2,4)),origin+width*axis[1:8],
        origin+width*axis[9:12],random(rep(rad,2)),prior[1:8],
        random(rep(c(4,8,16),length.out=20)),prior[9:28]))
  stopifnot(length(starts)==80L)
  list(x=starts,seed=seed)
}

n3_bank <- function(fn,x) {
  # Pool only exact repeated inputs to Newton. Never use hit counts as mass.
  ii <- !duplicated(x)
  runs <- lapply(x[ii],function(t)n2_start(fn,t))
  hits <- runs[match(x,x[ii])]
  list(runs=hits,distinct=sum(ii),fail=sum(!lengths(hits)))
}
n3_pool <- function(fn,runs) {
  ids <- which(lengths(runs)>0)
  if(!length(ids)) return(n2_bank(fn,runs))
  # Exact replay duplicates have identical objectives and a zero barrier.
  use <- !duplicated(vapply(runs[ids],function(g)g$x,0))
  b <- n2_bank(fn,runs[ids[use]])
  b$fail <- length(runs)-length(ids)
  b
}
n3_labels <- function(b) if(isTRUE(b$available))vapply(b$modes,function(u)u$x,0) else numeric()
n3_map <- function(from,to,fn) {
  vapply(n3_labels(from),function(x) {
    g <- n2_start(fn,x)
    if(is.null(g)) return(NA_integer_)
    ix <- which(vapply(to$modes,function(u)as.logical(n2_match(g,u)["merge"]),TRUE))
    if(length(ix)==1) ix else NA_integer_
  },integer(1))
}
n3_track <- function(model,z,b) {
  ord <- order(z)
  for(j in seq_along(ord)[-1]) {
    i <- ord[j-1]; k <- ord[j]
    f <- n3_map(b[[i]],b[[k]],model$objective(z[k]))
    g <- n3_map(b[[k]],b[[i]],model$objective(z[i]))
    ok <- length(f)>0 && length(f)==length(g) && !anyNA(c(f,g)) &&
          all(g[f]==seq_along(f)) && all(f[g]==seq_along(g))
    cat("TRACK",model$id,z[i],z[k],"forward",f,"back",g,"mutual",ok,"\n")
  }
}

# Independent scoring. Derivative sign changes bracket the three stationary
# points of T12. T13 splits at m=1. No root is passed to start generation.
n3_roots <- function(row,z) {
  a <- row$a
  if(row$type==12) {
    b <- a+z
    deriv <- function(x) (1-row$p)*x*dnorm(x)+row$p*(x-b)*dnorm(x,b,.6)/.36
    grid <- seq(0,b,length.out=501)
    s <- sign(deriv(grid))
    ids <- which(diff(s)>0)
    stopifnot(length(ids)==2)
    return(vapply(ids,function(i)uniroot(deriv,grid[c(i,i+1)],tol=1e-13)$root,0))
  }
  if(row$type==13) {
    m <- a*(1+z)
    if(m<=1) return(0)
    root <- uniroot(function(x)x-m*tanh(m*x),c(1e-9,m+1),tol=1e-13)$root
    return(c(-root,root))
  }
  a*z
}
n3_coverage <- function(row,z,b) {
  if(row$type==13 && abs(row$a*(1+z)-1)<1e-12)
    return(list(found=FALSE,singular=TRUE,mask=FALSE))
  roots <- n3_roots(row,z)
  mask <- vapply(roots,function(r) any(abs(n3_labels(b)-r)<.001),TRUE)
  list(found=all(mask),singular=FALSE,mask=mask)
}

n3_probe <- function(model,z,rule,n,ids=c("A","B")) {
  fn <- model$objective(z)
  v <- lapply(ids,function(id)n3_starts(model,z,rule,id))
  r <- n3_bank(fn,unlist(lapply(v,function(u)u$x[seq_len(n)])))
  b <- n3_pool(fn,r$runs)
  cat("PROBE",model$id,z,rule,n,paste(ids,collapse=""),"seeds",
      vapply(v,function(u)u$seed,0),"unique",r$distinct,"failed",r$fail,
      "centers",n3_labels(b),"paths",length(b$paths),"\n")
  b
}

n3_restarts <- function(row) {
  model <- n3_model(row)
  key <- model$id
  z <- c(-.75,0,.75)
  allres <- list()
  for(rule in c("0","A","B","C","D")) {
    banks <- list()
    for(i in seq_along(z)) {
      t <- z[i]; fn <- model$objective(t)
      begin <- n3_cpu()
      runs <- lapply(c("A","B","C"),function(id) {
        starts <- n3_starts(model,t,rule,id)
        b <- n3_bank(fn,starts$x)
        cat("START",key,t,rule,id,starts$seed,b$distinct,b$fail,starts$x,"\n")
        b$runs
      })
      m <- n3_partition_mass(row,model,t)
      for(n in c(4,8,16,40,80)) {
        one <- lapply(runs,function(r)n3_pool(fn,r[seq_len(n)]))
        ab <- n3_pool(fn,c(runs[[1]][1:n],runs[[2]][1:n]))
        abc <- n3_pool(fn,c(runs[[1]][1:n],runs[[2]][1:n],runs[[3]][1:n]))
        checks <- lapply(c(one,list(ab,abc)),function(b)n3_coverage(row,t,b))
        ids <- vapply(checks,function(v)v$found,TRUE)
        # Integrate the common partition at the actual evaluation scale.
        abmask <- checks[[4]]$mask; cmask <- checks[[3]]$mask
        missing <- if(checks[[4]]$singular)NA_real_ else sum(m$p[!abmask])
        cmass <- if(checks[[4]]$singular)NA_real_ else sum(m$p[cmask & !abmask])
        movement <- if(cmass>0 && !is.na(cmass)) n3_movement(m,abmask,cmask) else
          if(is.na(cmass)) rep(NA_real_,4) else rep(0,4)
        cat("RESTART",key,t,rule,n,"A B C AB ABC",as.integer(ids),
            "missing",missing,"Cmass",cmass,"movement",movement,
            "fail",vapply(one,function(a)a$fail,0),"\n")
        allres[[length(allres)+1]] <- data.frame(id=key,z=t,rule=rule,n=n,
            singular=checks[[4]]$singular,A=ids[1],B=ids[2],C=ids[3],
            AB=ids[4],ABC=ids[5],miss=missing,extra=cmass,mu=movement[1],
            sign=movement[2],lo=movement[3],hi=movement[4])
      }
      banks[[i]] <- ab
      for(path in ab$paths) if(!path$checks["merge"])
        cat("PATH",key,t,rule,path$checks,path$barrier,path$dest,"\n")
      cat("RCPU",key,t,rule,n3_cpu()-begin,"\n")
    }
    n3_track(model,z,banks)
  }
  if(row$type==12) {
    # A separate deterministic collapsed bank, scored on the original target.
    b <- n3_pool(model$objective(0),rep(list(n2_start(model$objective(0),0)),80))
    m <- n3_partition_mass(row,model,0)
    mask <- n3_coverage(row,0,b)$mask
    cat("OMIT",key,"known",row$p,"soft",sum(m$p[!mask]),
        "movement",n3_movement(m,mask,!mask),"\n")
  }
  do.call(rbind,allres)
}

n3_partition_mass <- function(row,model,z) {
  roots <- n3_roots(row,z)
  if(length(roots)==1) return(list(p=1))
  info <- lapply(roots,model$objective(z))
  prec <- vapply(info,function(v)v$H[1,1],0)
  lp <- -vapply(info,function(v)v$J,0)-log(prec)/2
  second <- function(x) {
    v <- dnorm(x,roots[2],1/sqrt(prec[2]),log=TRUE)+lp[2]-
         dnorm(x,roots[1],1/sqrt(prec[1]),log=TRUE)-lp[1]
    plogis(v)
  }
  I <- function(mask,fun=function(x)1,t=32) {
    cuts <- sort(unique(c(seq(-32,32,2),t)))
    cuts <- cuts[cuts<=t]
    sum(vapply(seq_len(length(cuts)-1),function(i) integrate(function(x) {
      r <- second(x)
      exp(model$logg(x,z))*((1-r)*mask[1]+r*mask[2])*fun(x)
    },cuts[i],cuts[i+1],rel.tol=1e-10,abs.tol=1e-13)$value,0))
  }
  p <- c(I(c(TRUE,FALSE)),I(c(FALSE,TRUE)))
  stopifnot(abs(sum(p)-1)<1e-9)
  list(p=p,I=I)
}
n3_movement <- function(m,ab,cc) {
  if(!any(ab) || is.null(m$I)) return(rep(NA_real_,4))
  stat <- function(mask) {
    mass <- sum(m$p[mask])
    q <- function(p)uniroot(function(x)m$I(mask,t=x)/mass-p,c(-32,32),tol=1e-9)$root
    c(m$I(mask,identity)/mass,1-m$I(mask,t=0)/mass,q(.025),q(.975))
  }
  stat(ab|cc)-stat(ab)
}

n3_restart_driver <- function(held=FALSE) {
  cases <- n3_cases(held)
  results <- do.call(rbind,lapply(seq_len(nrow(cases)),function(i) {
    kn_run2_assert_guard()
    n3_restarts(cases[i,])
  }))
  regular <- subset(results,!singular)
  regular$missC <- regular$extra>.01
  regular$anyC <- regular$extra>0
  regular$shift <- apply(abs(regular[,c("mu","sign","lo","hi")]),1,max)>.01
  print(aggregate(cbind(A,B,C,AB,ABC,missC,anyC,shift)~rule+n,regular,sum,na.action=na.pass))
  cat("CHALLENGE_ROWS\n")
  print(subset(regular,anyC))
  cat("CAP_MISSING\n")
  print(subset(regular,n==80 & !AB))
  cat("SINGULAR_PER_RULE_DOSE",sum(results$singular)/25,"total",nrow(results)/25,"\n")
  kn_run2_assert_guard()
}
