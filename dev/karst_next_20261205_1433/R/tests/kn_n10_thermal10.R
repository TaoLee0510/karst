source("R/kn_boot_guard.R")
source("R/kn_n2r_cost.R")
source("R/kn_n2_integrals.R")
source("R/kn_n2r_scales.R")
source("R/kn_n2_moments.R")
source("R/kn_n2r_sparse.R")
source("R/kn_n3_multiscale.R")
kn_run2_assert_guard()
options(digits=12,width=220)
stopifnot(!length(commandArgs(TRUE)))
source("R/kn_n2r_sampling.R")
source("R/kn_n3_validation.R")
source("R/kn_n3_cost.R")
source("R/kn_n4_sparse.R")
stopifnot(nzchar(Sys.getenv("KN_N4_SO")))
dyn.load(Sys.getenv("KN_N4_SO"))
source("R/kn_n4_modes.R")
source("R/kn_n4_smc.R")
stopifnot(is.loaded("n5_cond"))
source("R/kn_n5_cdf.R")
source("R/kn_n5_moves.R")
source("R/kn_n5_bridge.R")
source("R/kn_n5_series.R")
source("R/kn_n6_kernel.R")
source("R/kn_n6_smc.R")
source("R/kn_n6_series.R")
source("R/kn_n7_path.R")
source("R/kn_n7_alloc.R")
source("R/kn_n7_integrate.R")
stopifnot(is.loaded("n7_label"))
source("R/kn_n7_series.R")
source("R/kn_n8_cdf.R")
source("R/kn_n8_path.R")
source("R/kn_n8_evidence.R")
options(digits=16,width=260)
source("R/kn_n8_pilot.R")
source("R/kn_n8_draw.R")
source("R/kn_n8_measure.R")
source("R/kn_n8_series.R")
source("R/kn_n9_partition.R")
source("R/kn_n9_evidence.R")
source("R/kn_n9_train.R")
source("R/kn_n10_thermal.R")
lane <- as.integer(Sys.getenv("KN10_LANE"))
base <- Sys.getenv("KN10_DIR")
pilot <- Sys.getenv("KN10_TRAIN")
stopifnot(lane%in%0:3,nzchar(base),nzchar(pilot))
stream <- lane+1L
doses <- c(256L,1024L,4096L)
methods <- c("independent","exchange","refined")
cases <- c("main_12_B1","main_32_B1","fixed2_12_B1","fixed2_32_B1","fixed3_12_B1","fixed3_32_B1")
keys <- expand.grid(case=cases,method=methods,n=doses,stream=1:4,batch=c("A","B"),
                    stringsAsFactors=FALSE)
seeds <- vapply(seq_len(nrow(keys)),function(i)
    km_seed(paste("temp10","score",paste(unlist(keys[i,]),collapse=":"),sep=":")),0)
stopifnot(!anyDuplicated(seeds))
summaries <- list()
diagnostics <- list()
move_rows <- list()
panel_type <- function(a) {
  x <- sub("_.*","",a)
  x[x=="log"] <- "scale"
  x[x%in%c("lower","upper")] <- "tail"
  x[x%in%c("code","remainder")] <- "assignment"
  x
}
size <- 0
for(q in seq_along(cases)) {
  start <- clock_n2()
  B <- e8_case(if(q%%2L)3L else 8L,c(0L,2L,3L)[(q+1L)%/%2L])
  P <- readRDS(file.path(pilot,paste0(e8_key(B),".rds")))
  old <- readRDS(s9_file(B))
  fields <- c("grid","refine","tailpts","focus","policy","key")
  stopifnot(P$key==cases[q],identical(P[fields],old[fields]),
            all(old$labels$code%in%P$labels$code))
  cat("CASE10",P$key,n1_hash(P),n1_hash(old),clock_n2()-start,"\n")
  for(n in doses)for(m in methods) {
    z <- z10_fit(B,P,m,n,stream)
    stopifnot(z$valid,identical(dim(z$L),c(nrow(e8_grid(B)),8L)),
              all(z$seed%in%seeds),all(z$share>=0),max(abs(colSums(z$share)-1))<1e-10)
    for(j in seq_along(z$est)) {
      p <- z$est[[j]]
      stopifnot(all(p$swap<=p$attempt),all(p$attempt==if(m=="independent")0 else z$draws/2),
                all(e8_stops%in%p$nodes$t),abs(p$nodes$logZ[1]-log(e8_grid(B)$m[j]))<1e-10,
                max(abs(p$nodes$mean-vapply(p$diag,function(x)x$A["tilt","mean"],0)))<1e-8)
      for(b in c("A","B")) {
        r <- vapply(p$diag,function(x)x[[b]]["tilt","rhat"],0)
        stopifnot(isTRUE(all.equal(as.vector(r),as.vector(p$nodes[[if(b=="A")"rhat" else "rhat_B"]]))))
      }
      X <- do.call(rbind,lapply(p$diag,function(u)rbind(u$A,u$B)))
      by_kind <- split(seq_len(nrow(X)),panel_type(rownames(X)))
      details <- do.call(rbind,lapply(names(by_kind),function(what) {
        a <- X[by_kind[[what]],,drop=FALSE]
        ok <- is.finite(a[,2])&is.finite(a[,3])
        data.frame(case=P$key,method=m,N=n,stream=stream,parent=j,kind=what,material=z$status$material[j],
            tests=nrow(a),unresolved=sum(!ok),passed=sum(ok & a[,2]<=1.01 & a[,3]>=100),
            rhat=if(any(ok))max(a[ok,2]) else NA_real_,ess=if(any(ok))min(a[ok,3]) else NA_real_,
            up=sum(a[,6]),down=sum(a[,7]),returns=sum(a[,8]))
      }))
      diagnostics[[length(diagnostics)+1L]] <- details
    }
    extra <- t(vapply(z$est,function(p)c(p$mcse[3:4],p$mcse[6:7],min(p$cycles[,3]),
                                 max(abs(p$nodes$logZ-p$nodes$TI))),numeric(6)))
    colnames(extra) <- c("reverse_mcse","TI_mcse","forward_bar_mcse","forward_TI_mcse",
                         "min_returns","max_TI")
    summaries[[z$key]] <- data.frame(case=P$key,method=m,N=n,stream=stream,draws=z$draws,
                         burn=z$burn,cost=z$cost,z$status,extra)
    move_rows[[z$key]] <- data.frame(case=P$key,method=m,N=n,stream=stream,
                         move=rownames(z$moves$A),z$moves$A+z$moves$B)
    path <- file.path(base,paste0(if(m=="refined")"" else paste0(m,"_"),P$key,"_",n,"_",stream,".rds"))
    stopifnot(!file.exists(path))
    saveRDS(z,path)
    size <- size+file.size(path)
    cat("SIZE10",z$key,file.size(path),size,"\n")
    stopifnot(size<60e6)
  }
}
tab <- function(x,kind) {
  path <- file.path(base,paste0(kind,stream,".tsv"))
  stopifnot(!file.exists(path))
  write.table(do.call(rbind,x),path,sep="\t",quote=FALSE,row.names=FALSE)
}
tab(summaries,"parents")
tab(diagnostics,"diagnostics")
tab(move_rows,"moves")
kn_run2_assert_guard()
cat("END10 thermal10",stream,length(summaries),size,"\n")
