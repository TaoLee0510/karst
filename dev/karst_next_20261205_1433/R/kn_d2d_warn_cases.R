# Local-only case-level numerical diagnostics for the completed W2 review.
source("R/kn_boot_guard.R")
stopifnot(identical(commandArgs(TRUE),c("read",
 "048bb61ddebbd752a4938d92dd2d149eb658083f3fd63aaf75766a71804f456a",
 "1e3d8bd0ef273d88182f9a2f255721aa6caca56c5521a0990e6703412524dd10","22",
 "32268e0aaa2c63b7b2bfe37db94923a9da5e0fab838ba3f19fe3aa6b47b10c46",
 "2475dcaa2c7ba1298a0597c496645f6ffa9fbb9cbdd8e1d7f4b7b8c2a50f7264")))
source("R/kn_d2d_warn.R")
stopifnot(kn_split_guard_active(),reading)
# Reuse the exact authenticated read path. The full receipt replay above must pass first.
local({
  stopifnot(kn_split_guard_active())
  done <- lines(dest("probe.complete"),argv[[6]])
  a <- tab(dest("probes.tsv"),done[7])
  p <- kn_dev_rows(a)
  h <- kn_dev_rows(headers)
  r <- kn_dev_rows(relative)
  stopifnot(nrow(a)==nrow(p),nrow(p)==924L,nrow(h)==372L,nrow(r)==339L,
            all(p$new=="TRUE"),!anyNA(p$qualified))
  numeric_fields <- c("case","attempt","cluster","max_latent","delta_L","delta_J",
    "inner_grad","inner_eig","outer_grad","obs_max_abs","obs_max_sd","obs_rho","obs_before","obs_after",
    "obs_cells_max","obs_sd_at_max","obs_flips","obs_pair_max","obs_gt_01","maj_max_abs","maj_flips",
    "uncounted_max_abs","search_code","obs_rmse","obs_gt_sd","obs_n","maj_n","stored_L","stored_J")
  for(k in numeric_fields) {
    stopifnot(kn_split_guard_active())
    z <- as.numeric(p[[k]])
    stopifnot(identical(is.na(z),is.na(p[[k]])))
    p[[k]] <- z
  }
  p$qualified <- as.logical(p$qualified)
  p$group <- match(p$dataset_id,unique(p$dataset_id))
  p$primary <- p$setting%in%c("A2","B1","C1","D2")
  # A case may exhibit more than one mechanism. Count the union by original index.
  p$eligible <- p$qualified & is.finite(p$delta_L) & p$delta_L<3
  p$notice <- p$eligible & p$obs_max_abs>.01
  i <- p$test=="inner"
  o <- p$test=="outer"
  stopifnot(all(i|o),sum(i)==880L,sum(o)==44L,all(is.finite(p$delta_J[p$qualified&i])))
  hit <- p$notice
  info <- function(x) {
    stopifnot(kn_split_guard_active())
    c(probes=nrow(x),cases=length(unique(x$case)),datasets=length(unique(x$group)),
      primary=length(unique(x$case[x$primary])),flips=length(unique(x$case[x$obs_flips>0])),
      major_01=length(unique(x$case[x$maj_max_abs>.01])),
      major_flips=length(unique(x$case[x$maj_flips>0])),
      sd=length(unique(x$case[x$obs_gt_sd>0])))
  }
  cat("\nW2 CASE COUNTS (descriptive only)\n")
  print(rbind(fixed=info(p[hit&i,]),scale=info(p[hit&o,]),either=info(p[hit,]),
    better=info(p[hit&p$delta_L< -0.001,]),both_objectives=info(p[hit&i&p$delta_L< -0.001&p$delta_J< -0.001,]),
    step=info(p[hit&o&p$search_code==0,]),valid_observed=info(p[p$eligible,])))
  stopifnot(kn_split_guard_active())
  cat("W2 NATIVE LABELS\n")
  for(key in c("gradient not small","near-singular inner Hessian","a better inner mode exists",
               "objective not reproduced at the fit's mode")) {
    stopifnot(kn_split_guard_active())
    y <- grepl(key,h$reason,fixed=TRUE)
    cat(key,sum(y),sum(y & h$new=="TRUE"),"in full pilot and new warnings\n")
  }
  peak <- function(x) if(length(x))max(x) else NA_real_
  describe <- function(k) {
    stopifnot(kn_split_guard_active())
    x <- p[p$case==k,]
    u <- x[x$test=="inner",]
    v <- x[x$test=="outer",]
    init <- u[u$kind=="init",]
    ref <- h[h$row_id==x$row_id[1],]
    ctx <- r[r$row_id==x$row_id[1],]
    stopifnot(nrow(u)==40L,nrow(v)==2L,nrow(ref)==1L,nrow(ctx)==1L,nrow(init)==1L)
    data.frame(case=k,idx=ref$index,group=x$group[1],experiment=ref$experiment,method=ref$setting,
      start=ref$start,arm=ref$arm,rate=ref$rate_id,history=ref$history_native,
      n_obs=x$obs_n[1],n_maj=x$maj_n[1],paired=as.numeric(ctx$obs_max_abs),
      qual=sum(u$qualified),n_modes=length(unique(u$cluster[u$qualified])),
      comp=sum(u$eligible),distinct=sum(u$eligible & u$max_latent>=.001),
      fixed=peak(u$obs_max_abs[u$eligible]),major=peak(u$maj_max_abs[u$eligible]),
      outer_ok=sum(v$qualified),outer_comp=sum(v$eligible),outer=peak(v$obs_max_abs[v$eligible]),
      o_major=peak(v$maj_max_abs[v$eligible]),flag=any(x$notice),
      init_delta_J=init$delta_J,init_delta_L=init$delta_L,init_shift=init$obs_max_abs)
  }
  cat("W2 CASE DIGEST\n")
  stopifnot(kn_split_guard_active())
  digest_cases <- do.call(rbind,lapply(1:22,describe))
  emit <- function(x) {
    stopifnot(kn_split_guard_active(),!("split"%in%names(x)),!anyNA(names(x)))
    cat(paste(names(x),collapse="\t"),"\n",sep="")
    cat(paste(do.call(paste,c(unname(as.list(x)),sep="\t")),collapse="\n"),"\n",sep="")
  }
  emit(digest_cases)
  cat("W2 ENDPOINTS\n")
  keep <- hit | (p$unknown=="TRUE" & p$kind=="init")
  cols <- c("case","kind","attempt","qualified","cluster","delta_J","delta_L","inner_grad","inner_eig",
    "outer_grad","search_code","obs_max_abs","maj_max_abs","obs_rmse","obs_pair_max","obs_rho","obs_max_sd",
    "obs_cells_max","obs_before","obs_after","obs_sd_at_max","obs_gt_01","obs_gt_sd","obs_flips","maj_flips","uncounted_max_abs")
  emit(p[keep,cols])
  cat("W2 END\n")
  stopifnot(kn_split_guard_active())
})
