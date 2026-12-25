# Guarded, development-only compact N1 replay. Never read raw simulations or latent traces.
n1_w2 <- function(rows) {
  kn_run2_assert_guard()
  prior <- function(k) file.path(KN_STUDY,"results_hpc","ol1d","ol1d_20261214","warnings",k)
  end <- lines(prior("probe.complete"),"2475dcaa2c7ba1298a0597c496645f6ffa9fbb9cbdd8e1d7f4b7b8c2a50f7264")
  stopifnot(length(end)==7L,identical(end[1:5],c("COMPLETE",
    "048bb61ddebbd752a4938d92dd2d149eb658083f3fd63aaf75766a71804f456a","1e3d8bd0ef273d88182f9a2f255721aa6caca56c5521a0990e6703412524dd10","22",
    "32268e0aaa2c63b7b2bfe37db94923a9da5e0fab838ba3f19fe3aa6b47b10c46")))
  old <- tab(prior("probes.tsv"),end[7])
  stopifnot(nrow(old)==924L,length(unique(old$row_id))==22L)
  tags <- names(old)[seq.int(match("test",names(old)),match("probe_job",names(old))-1L)]
  stopifnot(length(tags)>70L,all(c("recheck","qualified","delta_L","delta_J","obs_max_abs","all_max_abs","maj_max_abs") %in% tags))
  kn_run2_assert_guard()
  compare <- lapply(rows[1:7],function(t) {
    kn_run2_assert_guard()
    x <- old[old$row_id==t$meta$row_id,]
    keys <- intersect(names(t$meta),names(old))
    d2d_match(t$meta[rep(1,42),],x,keys)
    f <- t$tables$fixed
    y <- f[f$target=="W2",,drop=FALSE]
    stopifnot(nrow(x)==42L,nrow(y)==42L,all(tags %in% names(y)))
    z <- vapply(tags,function(k) {
      a <- x[[k]]; b <- y[[k]]
      if(!identical(is.na(a),is.na(b))) return(Inf)
      if(identical(as.character(a),as.character(b))) return(0)
      if(!is.numeric(b) || k %in% c("attempt","evals","cluster","search_code","rejected","bad_value","bad_curvature")) return(Inf)
      v <- as.numeric(a)
      if(!identical(is.na(v),is.na(b)) || !identical(is.finite(v),is.finite(b))) return(Inf)
      i <- is.finite(v)
      if(!identical(as.character(v[!i]),as.character(b[!i]))) return(Inf)
      max(c(0,abs(v[i]-b[i])/(1+abs(v[i]))))
    },0)
    cat("W2 match",t$meta$index,"rows",nrow(y),"fields",length(z),"exact text",sum(z==0),
        "max scaled gap",max(z),"outliers",paste(names(z)[z>1e-10],collapse=","),"\n")
    z
  })
  stopifnot(max(unlist(compare))<=1e-10)
  invisible(TRUE)
}
n1_summary <- function(rows,scope) {
  kn_run2_assert_guard()
  options(width=300,digits=8)
  n <- if(scope=="all")372L else 14L
  stopifnot(length(rows)==n)
  n1_w2(rows)
  meta <- d2d_dev(do.call(rbind,lapply(rows,function(x)x$meta)))
  stopifnot(nrow(meta)==n,!anyDuplicated(meta$row_id),identical(as.integer(meta$unit),seq_len(n)))
  if(n==372L) stopifnot(sum(meta$convergence=="0")==331L,sum(meta$new=="TRUE")==22L,
    sum(meta$experiment=="Control")==33L,sum(meta$experiment=="Oracle")==240L)
  ids <- as.integer(meta$index)
  labels <- c("S0","S1","S2","S3","R")
  cat("N1 sample",scope,n,"inputs",length(unique(meta$dataset_id)),"datasets\n")
  print(table(meta$experiment,meta$convergence,useNA="ifany"))
  read_table <- function(nm) {
    kn_run2_assert_guard()
    do.call(rbind,lapply(seq_along(rows),function(i) {
      t <- rows[[i]]$tables[[nm]]
      stopifnot(is.data.frame(t),!("split"%in%names(t)),!("pilot_id"%in%names(t)))
      t$pilot_id <- rep(ids[i],nrow(t))
      t
    }))
  }
  history <- read_table("history")
  fixed <- read_table("fixed")
  paths <- read_table("paths")
  choices <- read_table("choices")
  contrasts <- read_table("contrasts")
  uncertainty <- read_table("uncertainty")
  work <- read_table("work")
  ordered <- function(rows) {
    stopifnot(nrow(rows)==n,setequal(rows$pilot_id,ids))
    rows[match(ids,rows$pilot_id),,drop=FALSE]
  }
  pick <- function(s,rule="full") ordered(choices[choices$strategy==s & choices$scope==rule,,drop=FALSE])
  pair <- function(base,s,g="obs",rule="full") {
    z <- contrasts
    ordered(z[z$baseline==base & z$comparison==s & z$group==g & z$scope==rule,,drop=FALSE])
  }
  count <- function(x)sum(x %in% TRUE)
  med <- function(x)if(any(is.finite(x)))median(x[is.finite(x)]) else NA_real_
  high <- function(x)if(any(is.finite(x)))max(x[is.finite(x)]) else NA_real_
  low <- function(x)if(any(is.finite(x)))min(x[is.finite(x)]) else NA_real_
  cat("Resource totals for physical N1 units including diagnostics\n")
  tt <- as.data.frame(t(vapply(rows,function(x)c(elapsed=x$elapsed,cpu=x$cpu,peak=x$peak_mb),numeric(3))))
  print(c(cpu_s=sum(tt$cpu),wall_sum=sum(tt$elapsed),median_time=median(tt$elapsed),
          longest=max(tt$elapsed),peak_mb=max(tt$peak)))
  if(scope=="anchor") print(data.frame(pilot=ids,tt),row.names=FALSE)
  cat("Schema and per-history checks\n")
  print(c(histories=nrow(history)/5,profile_rows=nrow(history),paths=nrow(paths),fixed=nrow(fixed)))
  base <- history[history$strategy=="S0",]
  print(table(base$s0_same,base$profile_same,useNA="ifany"))
  print(table(history$strategy,history$inner_failure,useNA="ifany"))
  print(table(history$strategy,history$verified,useNA="ifany"))
  cat("Full choices and independent checks\n")
  a0 <- pick("S0")
  a3 <- pick("S3")
  kn_run2_assert_guard()
  sumchoices <- do.call(rbind,lapply(labels,function(s) {
    a <- pick(s)
    u <- ordered(uncertainty[uncertainty$strategy==s,])
    qa <- pick(s,"qualified")
    data.frame(strategy=s,n=n,available=count(a$available),verified=count(a$verified),
      changed_h=count(a$h!=a0$h),budget=count(a$budget),ambiguous=count(a$ambiguous),
      verified_h_alt=count(qa$available),changed_if_verified=count(qa$h!=a$h),
      uncertainty_ok=count(u$valid))
  }))
  print(sumchoices,row.names=FALSE)
  cat("Per-strategy workload. Standalone totals include shared prerequisites\n")
  costs <- do.call(rbind,lapply(labels,function(s){
    w <- ordered(work[work$strategy==s & work$phase=="total",])
    data.frame(strategy=s,cpu=sum(w$cpu),elapsed=sum(w$elapsed),median=med(w$cpu),longest=high(w$cpu),
        inner=sum(w$inner),check=sum(w$verification),points=sum(w$points),reuse=sum(w$reuse))
  }))
  costs$relative <- costs$cpu/costs$cpu[1]
  print(costs,row.names=FALSE)
  print(aggregate(cbind(cpu,elapsed)~phase,data=work,FUN=sum))
  cat("Common strategy contrasts. Material means max change >0.01/day in observed or major states. V denotes both choices verified.\n")
  comp <- function(b,s,rule="full") {
    base <- if(b=="self")pick(s,"fixed") else pick(b,rule)
    w <- pick(s,rule)
    o <- pair(b,s,"obs",rule); m <- pair(b,s,"maj",rule); e <- pair(b,s,"uncounted",rule)
    ok <- base$available & w$available & is.finite(o$max_abs) & is.finite(m$max_abs)
    v <- ok & base$verified & w$verified
    changed <- ok & (o$max_abs>.01 | m$max_abs>.01)
    data.frame(pilot=ids,old=meta$convergence,method=meta$setting,exp=meta$experiment,
      rate=meta$rate_id,start=meta$start,arm=meta$arm,baseline=b,strategy=s,scope=rule,
      ok=ok,V=v,changed=changed,flip=ok & o$flips>0,major_flip=ok & m$flips>0,
      rank=ok & is.finite(o$rho) & o$rho<.99,major_rank=ok & is.finite(m$rho) & m$rho<.99,
      major=ok & m$max_abs>.01,obs=o$max_abs,maj=m$max_abs,other=e$max_abs,
      pair=o$pair_max,sd=o$max_sd,rho=o$rho,history=w$h,changed_h=w$h!=base$h,
      available=w$available,verified=w$verified,ambiguous=w$ambiguous,budget=w$budget)
  }
  brief <- function(x)data.frame(n=nrow(x),ok=count(x$ok),V=count(x$V),verified=count(x$verified),
     ambiguity=count(x$ambiguous),budget=count(x$budget),change=count(x$changed),
     major=count(x$major),flip=count(x$flip),majFlip=count(x$major_flip),rank=count(x$rank),major_rank=count(x$major_rank),
     Vchange=count(x$V & x$changed),Vflip=count(x$V & x$flip),hChange=count(x$changed_h),
     median=med(x$obs),obs=high(x$obs),maj=high(x$maj),unobserved=high(x$other),pair=high(x$pair),
     sd=high(x$sd),rho=low(x$rho))
  tree <- function(x,keys) {
    kn_run2_assert_guard()
    if(nrow(x)) print(do.call(rbind,lapply(split(x,interaction(x[keys],drop=TRUE)),brief)))
  }
  kn_run2_assert_guard()
  allcomp <- do.call(rbind,lapply(c("S0","S3","self"),function(b)
      do.call(rbind,lapply(setdiff(labels,b),function(s)comp(b,s)))))
  tree(allcomp,c("baseline","strategy"))
  tree(allcomp[allcomp$baseline=="S0",],c("old","strategy"))
  tree(allcomp[allcomp$baseline=="S3",],c("old","strategy"))
  for(k in list(c("exp","method","strategy"),c("rate","strategy"),c("start","strategy"),c("arm","strategy"))) {
    kn_run2_assert_guard()
    tree(allcomp[allcomp$baseline=="S0",],k)
  }
  cat("Reestimated scales at original history\n")
  tree(do.call(rbind,lapply(labels[-1],function(s)comp("S0",s,"fixed"))),"strategy")
  b <- comp("S0","S3")
  cc <- comp("S3","R")
  aa <- pick("R")
  stopifnot(!anyNA(aa$trigger))
  cc$trigger <- aa$trigger
  cat("R sensitivity relative to S3, including untriggered inputs\n")
  print(table(aa$trigger,meta$convergence,useNA="ifany"))
  print(sort(table(aa$trigger_reason,useNA="ifany"),decreasing=TRUE))
  tree(cc,c("trigger","old"))
  tree(cc,"trigger")
  cat("S3 relative to original, focus inputs and largest changes\n")
  idx <- unique(c(seq_len(14),head(order(b$obs,decreasing=TRUE,na.last=NA),10)))
  print(b[idx,],row.names=FALSE)
  cat("Per-input S3 material changes by availability and verification\n")
  print(table(b$changed,b$V,b$old,useNA="ifany"))
  cat("S3 changes relative to S0 in distinct datasets\n")
  print(c(inputs=count(b$changed),datasets=length(unique(meta$dataset_id[which(b$changed)]))))
  kn_run2_assert_guard()
  cat("Full winners per method, verification, associated uncertainty and trigger\n")
  show <- function(x,k) print(x[,k,drop=FALSE],row.names=FALSE)
  whole <- choices[choices$scope=="full",]
  show(whole[whole$pilot_id %in% ids[1:14],],c("pilot_id","strategy","history","root","verified","available","budget",
       "complete","ambiguous","branch_flag","eigen","projected","posterior","trigger","reason"))
  cat("Full verification issues. Counts overlap\n")
  print(do.call(rbind,lapply(split(whole,whole$strategy),function(x) {
    data.frame(present=count(x$available),complete=count(x$complete),pass=count(x$native_pass),
       bound=count(x$boundary>0),flat=count(x$flat),weak=count(x$eigen<.002),switched=count(x$switched),
       grad=count(x$projected>.05),replay=count(abs(x$gap)>.001),det=count(abs(x$replay_det_gap)>.001),
       indeterminate=count(x$indeterminate),branch=count(x$branch_flag),derivative=count(x$derivative_flag),
       neighbor=count(x$neighbor_failure),continuity=count(x$continuity),max_det=high(abs(x$replay_det_gap)))
  })))
  print(table(whole$strategy,whole$reason,useNA="ifany"))
  cat("All-history dose checks including S1 at each fitted history. Count inputs with at least one event, winners by checkpoint\n")
  z <- fixed[fixed$target!="W2",]
  print(table(z$target,z$prefix,useNA="ifany"))
  dose <- function(t) {
    code <- function(index) length(unique(t$pilot_id[which(index)]))
    one <- t$slot==0
    cmp <- !one & t$qualified & t$comparable & t$distinct
    data.frame(n=length(unique(t$pilot_id)),winners=sum(one),no_winner=code(one & !is.finite(t$winner)),
      lower=code(one & t$lower_J),material=code(one & t$material),
      rank=code(one & t$rank_flag),more=code(t$extra),late=code(t$late),
      unresolved=code(t$unresolved),any_comp=code(cmp),material_comp=code(cmp & t$material),
      flip_comp=code(cmp & t$obs_flips>0),major_comp=code(cmp & t$maj_max_abs>.01),
      max_obs=high(t$obs_max_abs[which(cmp)]),max_maj=high(t$maj_max_abs[which(cmp)]))
  }
  kn_run2_assert_guard()
  print(do.call(rbind,lapply(split(z,interaction(z$target,z$prefix,drop=TRUE)),dose)))
  print(do.call(rbind,lapply(split(z,interaction(z$target,meta$convergence[match(z$pilot_id,ids)],drop=TRUE)),dose)))
  cat("Cap and branch checks. Reused entries are counted explicitly.\n")
  print(do.call(rbind,lapply(split(paths,interaction(paths$strategy,paths$cap,drop=TRUE)),function(x)
      data.frame(records=nrow(x),reuse=count(x$reused),available=count(x$available),qualified=count(x$verified),
        step=count(x$search_code==0),budget=count(x$search_code==1),limit_ok=count(x$verified & x$budget),
        switch=count(x$switches>0),lost=count(x$lost>0),transport_fail=count(x$failed_transport>0),
        lower=count(x$lower_J),max_dL=high(abs(x$change_L)),max_dz=high(abs(x$change_z))))))
  orig <- setNames(a0$h,ids)
  pa <- paths[which(paths$pilot_id%in%ids[1:14] & paths$h==orig[as.character(paths$pilot_id)] & paths$picked%in%TRUE),]
  show(pa,c("pilot_id","h","strategy","root","cap","verified","budget","reused","evals","switches","lower_J",
      "posterior","projected","eigen","change_L","change_z"))
  cat("Same-root cap changes across all four roots at original history, anchors\n")
  beyond <- paths[paths$cap>150 & paths$pilot_id%in%ids[1:14],,drop=FALSE]
  if(nrow(beyond)) {
    gl <- split(beyond,interaction(beyond$strategy,beyond$cap,drop=TRUE))
    print(do.call(rbind,lapply(gl,function(v) {
      ix <- which(v$material%in%TRUE)
      data.frame(paths=nrow(v),finite=sum(is.finite(v$obs_max_abs)),reused=count(v$reused),
        budget=count(v$budget),changed=count(v$material),changes_at_verified=count(v$material & v$verified),
        changed_cases=length(unique(v$pilot_id[ix])),obs=high(v$obs_max_abs),maj=high(v$maj_max_abs))
    })))
    show(beyond[beyond$material %in% TRUE,],c("pilot_id","strategy","h","root","cap","verified","budget",
        "reused","change_L","obs_max_abs","maj_max_abs"))
  }
  cat("Competing solutions after selection. Differences use the actual alternative minus the reference.\n")
  rv <- read_table("competitors")
  rv$old_code <- meta$convergence[match(rv$pilot_id,ids)]
  rv$dual <- rv$verified & rv$ref_verified & !rv$missing
  rv$rank_obs <- is.finite(rv$obs_rho) & rv$obs_rho<.99
  rv$rank_major <- is.finite(rv$maj_rho) & rv$maj_rho<.99
  rv$root_changed <- rv$root!=rv$ref_root & !rv$missing
  rivals <- rv[rv$selected %in% FALSE & rv$scope!="cap",]
  capchange <- rv[rv$scope=="cap",]
  rival_summary <- function(x) {
    ncase <- function(y) length(unique(x$pilot_id[which(y)]))
    out <- x$material_rival%in%TRUE
    data.frame(rows=nrow(x),cases=length(unique(x$pilot_id)),absent=count(x$missing),
      absent_inputs=ncase(x$missing),dual_verified=count(x$dual),
      any_switch=ncase(x$switched | x$ref_switched),unresolved=ncase(x$ambiguous),
      comp=count(x$comparable),lower_J=count(x$lower_J),
      shifted=count(out),shifted_inputs=ncase(out),both_verified=ncase(out & x$dual),
      major=ncase(out & x$maj_max_abs>.01),flip=ncase(out & x$obs_flips>0),
      major_flip=ncase(out & x$maj_flips>0),rho_obs=ncase(x$comparable & x$rank_obs),
      rho_maj=ncase(x$comparable & x$rank_major),peak=high(x$obs_max_abs[out]),
      maj_peak=high(x$maj_max_abs[out]))
  }
  kn_run2_assert_guard()
  print(do.call(rbind,lapply(split(rivals,interaction(rivals$strategy,rivals$scope,rivals$cap,drop=TRUE)),rival_summary)))
  common <- rivals[rivals$cap %in% c(0,150),]
  print(do.call(rbind,lapply(split(common,interaction(common$strategy,common$old_code,drop=TRUE)),rival_summary)))
  cat("Strongest competing movements including coincident proposal points\n")
  top <- common[common$material_rival%in%TRUE,]
  top <- top[order(-top$obs_max_abs,top$pilot_id),]
  top <- top[!duplicated(top[c("pilot_id","strategy","scope")]),]
  show(head(top,20),c("pilot_id","strategy","scope","h","ref_h","root","ref_root","same_z","dual",
       "delta_L","delta_J","obs_max_abs","maj_max_abs","obs_flips","maj_flips","obs_rho","maj_rho"))
  cat("Selected path at successive budgets, including changes in which root was selected.\n")
  if(nrow(capchange)) {
    print(do.call(rbind,lapply(split(capchange,interaction(capchange$strategy,capchange$cap,drop=TRUE)),function(x)
      data.frame(n=nrow(x),absent=count(x$missing),root_changed=count(x$root_changed),
          shift=count(x$material),both_verified=count(x$dual),shift_verified=count(x$material & x$dual),
          max_obs=high(x$obs_max_abs),max_maj=high(x$maj_max_abs),obs_rank=count(x$rank_obs),
          major_rank=count(x$rank_major)))))
    show(capchange[which(capchange$root_changed | capchange$material),],
         c("pilot_id","strategy","cap","root","ref_root","material","delta_L","obs_max_abs","maj_max_abs","dual"))
  }
  cat("Sensitivity to additional fixed starts among original S0 and common S3 selections\n")
  for(what in c("S1","S3_full")) {
    kn_run2_assert_guard()
    cat(if(what=="S1") "S1 at original S0 winning history and fitted scales\n" else
        "S3_full at common S3 winning history and its own reestimated scales\n")
    tt0 <- z[z$target==what,]
    if(what=="S1") tt0 <- tt0[which(tt0$h==a0$h[match(tt0$pilot_id,ids)]),]
    if(nrow(tt0)) {
      print(do.call(rbind,lapply(split(tt0,interaction(tt0$prefix,meta$convergence[match(tt0$pilot_id,ids)],drop=TRUE)),dose)))
      a <- tt0[tt0$pilot_id%in%ids[1:7] & tt0$prefix%in%40L & tt0$slot>0,,drop=FALSE]
      if(nrow(a)) {
        print(do.call(rbind,lapply(split(a,a$pilot_id),dose)))
        a <- a[order(a$pilot_id,-a$obs_max_abs),]
        a <- a[a$qualified%in%TRUE & a$comparable%in%TRUE,]
        show(a[!duplicated(a$pilot_id),],c("pilot_id","target","h","slot","cluster",
          "lower_J","delta_J","delta_L","delta_half","inner_eig","obs_max_abs","maj_max_abs","obs_pair_max",
          "obs_cells_max","obs_before","obs_after","obs_flips","maj_flips"))
      }
    }
  }
  # Keep qualification, rival movements, branch diagnostics and resource flags separate.
  rv3 <- common[common$strategy=="S3",]
  strong <- function(q)ids %in% rv3$pilot_id[which(q)]
  z3 <- z[z$target=="S3_full" & z$prefix%in%c(40L,48L),]
  flagged <- function(q)ids %in% z3$pilot_id[which(q)]
  sensitivity <- data.frame(pilot=ids,rival=strong(rv3$material_rival),
     rival_dual=strong(rv3$material_rival & rv3$dual),rival_missing=strong(rv3$missing),
     rival_ambiguous=strong(rv3$ambiguous),late=flagged(z3$late),unresolved=flagged(z3$unresolved),
     competitor=flagged(z3$slot>0 & z3$distinct & z3$comparable & z3$material))
  print(colSums(sensitivity[-1]))
  cat("Untriggered R inputs with withheld risk indicators\n")
  print(colSums(sensitivity[which(!aa$trigger),-1,drop=FALSE]))
  cat("S0 profile reproduction, control and strategy coverage\n")
  print(table(base$profile_code,base$convergence,useNA="ifany"))
  print(c(controls=sum(meta$experiment=="Control"),s0_eligible=count(base$eligible),
    s0_chosen=count(base$chosen),s0_verified=count(base$verified),max_objective_gap=high(abs(base$posterior_gap))))
  if(any(!is.na(base$s0_same)&!base$s0_same) || any(!is.na(base$profile_same)&!base$profile_same))
    stop("S0 reproduction failure")
  cat("Trigger missed risk for nontriggered original code zeros, including ambiguous or budget endpoints\n")
  k <- aa$trigger%in%FALSE & meta$convergence=="0"
  print(c(not_triggered=sum(k),verified=count(k & cc$V),material=count(k & cc$changed),
        material_V=count(k & cc$changed & cc$V),rank=count(k & cc$rank),
        unavailable=count(k & !cc$ok),unverified=count(k & !cc$V),
        s3_ambiguity=count(k & a3$ambiguous),s3_budget=count(k & a3$budget),
        s3_incomplete=count(k & !a3$complete)))
  if(scope=="anchor") {
    cat("Anchor standalone costs per index, CPU seconds\n")
    wr <- work[work$phase=="total",]
    print(xtabs(cpu~pilot_id+strategy,data=wr))
  }
  cat("Selected conditional covariance and residual screen checks\n")
  err <- grep("_error$",names(uncertainty),value=TRUE)
  kn_run2_assert_guard()
  print(do.call(rbind,lapply(split(uncertainty,uncertainty$strategy),function(x) {
    data.frame(valid=count(x$valid),control=count(x$control),M=count(x$control & is.finite(x$M)),
      moved=count(x$changed & x$control),max_change=high(abs(x$delta_M)),max_sd=high(abs(x$delta_sd)),
      max_coefs=high(abs(x$delta_coef)),as.data.frame(as.list(vapply(x[err],function(y)high(abs(y)),0))))
  })))
  print(table(uncertainty$strategy,uncertainty$reason,useNA="ifany"))
  show(uncertainty[uncertainty$control %in% TRUE,],c("pilot_id","strategy","valid","M","delta_M","argmax","changed","solve_error","original_error"))
  cat("Per-input S3 and R sensitivity evidence. Compact keyed aggregates, no source IDs.\n")
  z0 <- b[c("pilot","old","exp","method","rate","arm","start","V","verified","budget","ambiguous","changed_h",
             "obs","maj","other","pair","sd","rho","flip","major_flip")]
  z0 <- cbind(z0,sensitivity[-1])
  z0$trigger <- aa$trigger
  z0$restart_v <- cc$V
  z0$restart_obs <- cc$obs
  z0$restart_maj <- cc$maj
  z0$restart_flip <- cc$flip
  z0$restart_rank <- cc$rank
  z0$restart_major_rank <- cc$major_rank
  z0$s3_complete <- a3$complete
  cat("BEGIN N1 indexed summary\n")
  cat(paste(names(z0),collapse="\t"),"\n",sep="")
  cat(paste(do.call(paste,c(unname(as.list(z0)),sep="\t")),collapse="\n"),"\n",sep="")
  cat("END N1 indexed summary\n")
  kn_run2_assert_guard()
  invisible(TRUE)
}
