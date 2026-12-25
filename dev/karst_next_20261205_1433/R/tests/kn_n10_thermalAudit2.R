source("R/kn_boot_guard.R")
source("log/N2_20261215/independent/init.R")
kn_run2_assert_guard()
options(digits=16)
base <- "log/N10_20261216/thermal10"
out <- Sys.getenv("KN10_DIR")
read_all <- function(kind)do.call(rbind,lapply(1:4,function(r)
  read.delim(file.path(base,paste0(kind,r,".tsv")),stringsAsFactors=FALSE)))
P <- read_all("parents")
D <- read_all("diagnostics")
M <- read_all("moves")
guard <- unlist(lapply(0:3,function(i)
    grep("^GUARD5 ",readLines(file.path(base,paste0("lane",i,".log"))),value=TRUE)))
blocked <- nonfinite <- 0
if(length(guard)) {
  events <- read.table(text=guard,header=FALSE)
  blocked <- sum(events[[4]])
  nonfinite <- sum(events[[5]])
  stopifnot(all(events[[4]]>=events[[5]]),all(events[[3]]==1))
}
stopifnot(blocked==sum(M$veto))
cat("VETO10",length(guard),blocked,nonfinite,"\n")
lme <- function(x)max(x)+log(mean(exp(x-max(x))))
sumlog <- function(x)lme(x)+log(length(x))
span <- function(x)diff(range(x))
cut <- c(.1,.25,.5,.75,.9,.95,.99,1)
stopifnot(nrow(P)==48*3*3*4,all(P$valid))
edge <- ns <- tests <- 0L
err <- diag_err <- 0
seeds <- numeric()
records <- list()
for(case in unique(P$case))for(method in unique(P$method))for(N in c(256L,1024L,4096L)) {
  size <- if(grepl("_12_",case))12L else 32L
  p <- c(dbinom(0:2,size,.05),sum(dbinom(3:size,size,.05)))
  h <- diff(pnorm(log(c(.0001,.0002,.001,.01,.5)),log(.01),1.5))
  if(startsWith(case,"main"))p <- as.vector(p%o%(h/sum(h)))
  keep <- P$case==case & P$method==method & P$N==N
  group <- P[keep,]
  mat <- group[group$material,]
  stopifnot(nrow(group)==4L*length(p),nrow(mat)>0L)
  total <- numeric(4)
  for(r in 1:4) {
    path <- file.path(base,paste0(if(method=="refined")"" else paste0(method,"_"),case,"_",N,"_",r,".rds"))
    archive <- readRDS(path)
    stopifnot(archive$key==paste("temp10","score",case,method,N,r,sep=":"),archive$valid,
              max(abs(archive$L[,8]-group$logZ[group$stream==r]))<1e-10)
    seeds <- c(seeds,archive$seed)
    total[r] <- sumlog(archive$L[,8])
    offset <- 0L
    for(j in seq_along(p)) {
      q <- archive$est[[j]]
      a <- q$nodes$t
      ix <- offset+seq_along(a)
      A <- archive$A_L[ix]
      B <- archive$B_L[ix]
      offset <- length(a)+offset
      delta <- diff(a)
      f <- rev <- ti <- 0
      res <- 0
      for(i in seq_along(delta)) {
        x <- A[[i]]*delta[i]
        y <- B[[i+1L]]*delta[i]
        c0 <- q$nodes$bridge[i+1L]-q$nodes$bridge[i]
        res <- max(res,abs(mean(plogis(x-c0))-mean(plogis(c0-y))))
        f <- c(f,tail(f,1)+lme(x))
        rev <- c(rev,tail(rev,1)-lme(-y))
        ti <- c(ti,tail(ti,1)+delta[i]*(mean(A[[i]])+mean(A[[i+1L]]))/2)
      }
      err <- max(err,res,abs(f+log(p[j])-q$nodes$logZ),
                 abs(rev+log(p[j])-q$nodes$reverse),abs(ti+log(p[j])-q$nodes$TI),
                 abs(archive$L[j,]-log(p[j])-f[match(cut,a)]),
                 abs(archive$bar[j,]-q$nodes$bridge[match(cut,a)]),
                 abs(archive$rev[j,]-log(p[j])-rev[match(cut,a)]),
                 abs(archive$ti[j,]-log(p[j])-ti[match(cut,a)]))
      for(i in seq_along(a)) {
        z <- q$diag[[i]]
        for(b in c("A","B")) {
          Y <- z[[b]]
          u <- if(b=="A")A[[i]] else B[[i]]
          diag_err <- max(diag_err,abs(Y["tilt","mean"]-mean(u)))
          for(mask in c("^mode_","^(code_|remainder)")) {
             d <- grep(mask,rownames(Y))
             if(length(d))diag_err <- max(diag_err,abs(sum(Y[d,"mean"])-1))
          }
          tests <- tests+nrow(Y)
        }
      }
      ns <- ns+length(a)
      edge <- edge+length(delta)
    }
    stopifnot(offset==length(archive$A_L),offset==length(archive$B_L))
  }
  key <- paste(case,method,N)
  records[[key]] <- data.frame(case=case,method=method,N=N,parents=nrow(group),material=nrow(mat),
    mixed_L=sum(mat$mixed),qualified=sum(mat$pass),qualified_all=sum(group$pass),
    node_count=sum(mat$nodes),failed_nodes=sum(mat$failing_nodes),
    forward_range=span(total),material_range=max(vapply(split(group$logZ,group$parent),
                     span,0)[as.character(unique(mat$parent))]),
    terminal_bar=max(abs(mat$logZ-mat$bridge)),terminal_reverse=max(abs(mat$logZ-mat$reverse)),
    terminal_TI=max(abs(mat$logZ-mat$TI)),max_gap=max(abs(mat$gap)),min_overlap=min(mat$overlap),
    min_ess=min(mat$min_ess),max_rhat=max(mat$max_rhat),max_bar=max(mat$max_bar),
    max_spread=max(mat$max_spread),max_mcse=max(mat$mcse),max_contrast_mcse=max(mat$forward_bar_mcse),
    returns=sum(mat$returns),up=sum(mat$up),down=sum(mat$down),
    zero_returns=sum(mat$returns==0),any_ladder_missing=sum(mat$min_returns==0),
    design_no_return=if(method=="independent")NA_integer_ else sum(2*(mat$nodes-1)>mat$draws),
    design_low_ess=sum(4*mat$draws<100),
    acceptance=if(sum(mat$attempts))sum(mat$accepts)/sum(mat$attempts) else NA_real_,
    cpu=sum(group$cost[group$parent==1]))
}
stopifnot(length(seeds)==432L,!anyDuplicated(seeds),err<1e-7,diag_err<1e-7,
          tests==sum(P$tests),tests==sum(D$tests),sum(D$passed)==tests-sum(P$failed),
          sum(D$unresolved)==sum(P$unresolved),ns==sum(P$nodes))
R <- do.call(rbind,records)
export <- function(x,name) {
  path <- file.path(out,paste0(name,".tsv"))
  stopifnot(!file.exists(path))
  write.table(x,path,sep="\t",row.names=FALSE,quote=FALSE)
}
export(R,"cases")
diag <- aggregate(cbind(tests,unresolved,passed,up,down,returns)~method+N+kind,
                  D[D$material,],sum)
export(diag,"panels")
export(aggregate(cbind(attempt,accepted,label,veto)~method+move,M,sum),"moves")
cat("CHECK10",length(records),length(seeds),ns,edge,tests,err,diag_err,sum(P$valid),sum(P$pass),"\n")
cat("CAP10",sum(P$N==4096),sum(P$N==4096 & P$material),
    sum(P$N==4096 & P$material & P$mixed),sum(P$N==4096 & P$material & P$pass),"\n")
kn_run2_assert_guard()
cat("END10 thermalAudit\n")


