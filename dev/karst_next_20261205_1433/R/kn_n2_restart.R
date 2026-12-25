# N2 pure policy logic. Receives in-memory diagnostics only. No data reader.
# All times are standalone CPU seconds. Probe costs are incremental, exclusive of
# common work. A triggered response carries all further work, including failures.
n2_policies <- function() {
  data.frame(policy=c("R0",paste0(rep(c("R-H","R-HZ","R-HZM"),each=3L),"/",c(1,3,5))),
    level=c(0L,rep(1:3,each=3L)),gap=c(NA_real_,rep(c(1,3,5),3L)))
}
n2_bool <- function(x) is.logical(x) && length(x)==1L && !is.na(x)
n2_paid <- function(x) {
  stopifnot(is.numeric(x),length(x)==1L,is.finite(x),x>=0)
  as.numeric(x)
}
n2_request <- function(index,r0,histories,scales=NULL,modes=NULL) {
  grid <- n2_policies()
  stopifnot(length(index)==1L,index %in% seq_len(nrow(grid)),n2_bool(r0$trigger))
  level <- grid$level[index]
  cost <- n2_paid(r0$cpu)
  why <- if(r0$trigger) "R0" else character()
  if(level>=1L) {
    h <- histories
    cost <- cost+n2_paid(h$cpu)
    x <- h$other
    stopifnot(is.data.frame(x),nrow(x)==h$expected,
              is.numeric(x$delta),is.numeric(x$movement),is.logical(x$flip),
              all(c("delta","movement","flip")%in%names(x)),all(x$movement>=0,na.rm=TRUE))
    if(any(!is.finite(x$delta)|!is.finite(x$movement)|is.na(x$flip))) why<-c(why,"missing history probe")
    if(any(x$delta<grid$gap[index]|x$movement>.01|x$flip,na.rm=TRUE)) why<-c(why,"history")
  }
  if(level>=2L) {
    cost <- cost+n2_paid(scales$cpu)
    y <- scales$displaced
    stopifnot(is.data.frame(y),nrow(y)==6L,identical(sort(y$key),c(-3L,-2L,-1L,1L,2L,3L)),
              all(c("qualified","delta","eigen","boundary","budget","movement")%in%names(y)),
              all(vapply(y[c("qualified","boundary","budget")],is.logical,TRUE)),
              all(vapply(y[c("delta","eigen","movement")],is.numeric,TRUE)),
              all(y$movement>=0,na.rm=TRUE),n2_bool(scales$base_limit))
    if(anyNA(y)||any(!is.finite(y$delta)|!is.finite(y$eigen)|!is.finite(y$movement)))
      why<-c(why,"missing scale probe")
    if(scales$base_limit||any(!y$qualified|y$delta< -.001|y$eigen<.002|y$boundary|y$budget|y$movement>.01,na.rm=TRUE))
      why<-c(why,"scale")
  }
  if(level>=3L) {
    cost <- cost+n2_paid(modes$cpu)
    f <- modes$states
    stopifnot(is.data.frame(f),nrow(f)>0L,all(c("mean","lo","hi")%in%names(f)),
       all(vapply(f[c("mean","lo","hi")],is.numeric,TRUE)),all(f$lo<=f$hi,na.rm=TRUE),
       n2_bool(modes$complete),n2_bool(modes$distinct),n2_bool(modes$sign),n2_bool(modes$rank))
    if(!modes$complete||any(!is.finite(f$lo)|!is.finite(f$hi)|!is.finite(f$mean)))
      why<-c(why,"missing mode probe")
    if(modes$distinct||modes$sign||modes$rank||any(f$lo<=0 & f$hi>=0 & abs(f$mean)>.01,na.rm=TRUE))
      why<-c(why,"mode")
  }
  list(policy=grid$policy[index],trigger=length(why)>0L,reason=why,cpu=cost)
}
# Called after the trigger, before any held-out assessment. Data for checking
# the policy are deliberately absent from the dispatch interface.
n2_dispatch <- function(request,response=NULL,full=NULL) {
  stopifnot(n2_bool(request$trigger),request$policy %in% n2_policies()$policy)
  cost <- n2_paid(request$cpu)
  if(!request$trigger) return(list(method="S0",cpu=cost))
  cost <- cost+n2_paid(response$cpu)
  if(request$policy=="R0")return(list(method="R",cpu=cost))
  flags <- response$flags
  stopifnot(is.logical(flags),identical(names(flags),
     c("failure","weak","boundary","budget","distinct","switched","movement","flip","rank","rival")))
  if(!anyNA(flags) && !any(flags)) return(list(method="two paths",cpu=cost))
  if(is.null(full))return(list(method="unavailable",cpu=cost))
  stopifnot(n2_bool(full$available))
  list(method=if(full$available)"N2-7" else "unavailable",cpu=cost+n2_paid(full$cpu))
}
# Work with one complete grid per physical input and a common dataset fold
# for each shared control and its associated fits. Unverified status remains NA.
n2_choose <- function(x,expected_groups=12L) {
  grid <- n2_policies()$policy
  expected <- c("unit","control","fold","policy","trigger","risk","cpu")
  stopifnot(is.data.frame(x),identical(names(x),expected),is.logical(x$trigger),is.logical(x$risk),
            !anyNA(x[setdiff(expected,"risk")]),all(is.finite(x$cpu)&x$cpu>=0),
            !anyDuplicated(x[c("unit","policy")]),all(x$policy%in%grid),
            all(table(x$unit)==length(grid)),length(unique(x$fold))==expected_groups)
  u <- x[!duplicated(x$unit),]
  stopifnot(all(x$fold==u$fold[match(x$unit,u$unit)]),all(x$control==u$control[match(x$unit,u$unit)]),
            all(x$control%in%u$unit),all(x$fold==u$fold[match(x$control,u$unit)]),
            all(u$control==u$unit[match(u$control,u$unit)]),
            all(u$control==u$control[match(u$control,u$unit)]))
  # Training counts include verified residual errors after action.
  train <- function(a) {
    data.frame(errors=sum(a$risk,na.rm=TRUE),unknown=sum(is.na(a$risk)),cpu=sum(a$cpu))
  }
  test <- function(k) {
    a <- x[x$fold!=k,]
    scores <- do.call(rbind,lapply(grid,function(p)train(a[a$policy==p,])))
    ok <- which(scores$errors==0L)
    hit <- if(length(ok))ok[order(scores$unknown[ok],scores$cpu[ok],ok)[1]] else NA_integer_
    if(is.na(hit)) {
      n <- sum(u$fold==k)
      return(data.frame(fold=k,policy=NA_character_,n=n,nontrigger=NA_integer_,known_miss=0L,
          possible_miss=n,known_error=0L,possible_error=n,unknown=n,cpu=NA_real_))
    }
    y <- x[x$fold==k & x$policy==grid[hit],]
    unknown <- is.na(y$risk)
    err <- y$risk%in%TRUE
    data.frame(fold=k,policy=grid[hit],n=nrow(y),nontrigger=sum(!y$trigger),
      known_miss=sum(!y$trigger & err),possible_miss=sum(!y$trigger & (err|unknown)),
      known_error=sum(err),possible_error=sum(err|unknown),unknown=sum(unknown),cpu=sum(y$cpu))
  }
  do.call(rbind,lapply(sort(unique(u$fold)),test))
}
