# D1c sections 2-4. Pure table functions. The caller installs both guards.
dc_r <- paste0("r_large_", c("all","obs","unobs"))
dc_rm <- paste0("rmse_d",0:2)
dc_shift <- c("ref_contrast","ref_abs","ref_rms","centred_xref_d0","pair_rms")
dc_values <- c(dc_r,dc_rm,dc_shift)
dc_fields <- c(d2c_metrics,dc_shift,"reference_in_d0","rms_check")
dc_variants <- c(KD4B$reused,KD4B$variants,d2c_variants)
dc_mf <- c("mapping.rds","mapping.tsv","tasks.tsv","pilot.tsv","remaining.tsv","identity.tsv")
dc_hash <- function(x) !is.na(x) & grepl("^[0-9a-f]{64}$",x)

dc_equal <- function(x,y,fields,tol=0) {
  stopifnot(nrow(x)==nrow(y),all(fields %in% names(x)),all(fields %in% names(y)))
  for (k in fields) {
    a <- x[[k]]; b <- y[[k]]
    if (is.numeric(a) && is.numeric(b)) {
      ok <- identical(is.na(a),is.na(b)) &&
        all(abs(a[!is.na(a)] - b[!is.na(b)]) <= tol * pmax(1,abs(b[!is.na(b)])))
    } else ok <- identical(as.character(a),as.character(b))
    if (!isTRUE(ok)) stop("D4c mismatch in ",k,call.=FALSE)
  }
}
dc_order <- function(x,id,ref) {
  stopifnot(!anyNA(id), !anyDuplicated(id), length(id)==length(ref), setequal(id,ref))
  x[match(ref,id),,drop=FALSE]
}
dc_manifest <- function(x,role,expected) {
  stopifnot(identical(names(x),c("role","file","sha256")))
  z <- x[x$role==role,]
  y <- dc_order(z,basename(z$file),names(expected))
  stopifnot(all(dc_hash(y$sha256)),all(y$sha256==unname(expected)))
}
dc_design <- function(m,p,code,plan_sha) {
  stopifnot(nrow(m)==1800L,nrow(p)==3600L,!anyDuplicated(m$source_fit_id),
            all(m$code==code),all(p$code==code),all(m$plan_sha256==plan_sha))
  a <- m[m$variant=="O-L1c",]
  stopifnot(nrow(a)==900L,!anyDuplicated(a$dataset_id),setequal(a$chunk,1:900),
            all(kn_run2_id_ok(a$dataset_id)),all(kn_run2_id_ok(a$population_id)),
            all(km_group_of(a$condition_id)=="iso"),length(unique(a$condition_id))==4L,
            setequal(a$generator,c("abm_karst","abm_alfak")),all(a$effect==kl1d_effect(a$condition_id)),
            all(table(factor(a$rate_id,levels=c("lit1","lit2","lit3","r1")))==c(198,162,180,360)),
            length(unique(a$base_seed[a$rate_id!="r1"]))==23L,length(unique(a$base_seed[a$rate_id=="r1"]))==30L,
            all(table(factor(a$frame_group,levels=LETTERS[1:3]))==c(492,136,272)),
            all(a$arm==ifelse(a$rate_id=="r1","both","oracle")),all(a$beta_fit==KR2$beta_levels[a$rate_id]),
            all(a$beta_fit==a$beta_own),all(as.character(a$base_seed)==as.character(a$base_id)),
            all(a$n_tp==2),all(a$split=="development"),all(a$method=="karst"),all(a$kind=="fit"),
            !anyNA(a$truth_valid), !anyNA(a$truth_valid_object),all(!a$truth_valid | a$truth_valid_object),
            !anyNA(a$reference),all(nzchar(a$reference)),all(a$n_wide>=0 & a$n_wide==floor(a$n_wide)),
            all(a$n_effective==a$n_wide-a$reference_wide),all(a$n_effective>=0),
            all(a$acts==(a$n_effective>0)),all(a$frame_group==ifelse(!a$reference_wide,"A",ifelse(a$acts,"C","B"))))
  for (k in c("old_sha256","effective_sha256","b7_sha256","dataset_sha256","nodes_sha256","population_sha256"))
    stopifnot(all(dc_hash(a[[k]])))
  empty <- kn_d2_frame_sha256(character(0))
  stopifnot(all((a$old_sha256==empty)==(a$n_wide==0)),
            all((a$effective_sha256==empty)==!a$acts),
            all((a$old_sha256==a$effective_sha256)==!a$reference_wide))
  ids <- c(KR2$id_fields,"chunk","arm","beta_fit","beta_own","method","kind","n_tp","base_id",
           "effect","truth_valid","truth_valid_object")
  dc_equal(m,d2c_allocate(m),c("pilot","identity_case"))
  stopifnot(sum(m$pilot)==24L,sum(m$identity_case)==32L)
  dc_equal(m,a[match(m$dataset_id,a$dataset_id),],
           c(ids,"reference","reference_wide","n_effective","n_wide","acts","frame_group","old_sha256",
             "effective_sha256","b7_sha256","dataset_sha256","nodes_sha256","population_sha256","pilot","identity_case"))
  dc_equal(p,a[match(p$dataset_id,a$dataset_id),],ids)
  for (x in list(m,p)) stopifnot(!anyDuplicated(x$row_id),all(x$row_id==kn_run2_fit_id(x$dataset_id,"karst",x$arm,x$variant)),
                                  all(x$seed_key==kn_run2_fit_seed_key(x$dataset_id,"karst",x$variant)))
  stopifnot(all(m$variant %in% d2c_variants),all(p$variant %in% dc_variants[1:4]),
            all(p$status %in% c("ok","error")),all(dc_hash(p$input_fit_sha256)),all(dc_hash(p$input_truth_sha256)))
  j <- match(m$variant,d2c_variants)
  old <- p[match(m$old_id,p$row_id),]; ctrl <- p[match(m$control_id,p$row_id),]
  stopifnot(all(old$variant==KD4B$variants[j]),all(ctrl$variant==KD4B$reused[j]),
            all(old$dataset_id==m$dataset_id),all(ctrl$dataset_id==m$dataset_id),
            all(old$l1b_n_wide==m$n_wide),all(old$l1b_reference_wide==m$reference_wide),
            all(old$acts_O_L1b==(m$n_wide>0)),
            all(ifelse(is.na(old$l1b_frame_sha256),m$n_wide==0,old$l1b_frame_sha256==m$old_sha256)),
            all(old$fit_frame_sha256[j==2]==m$b7_sha256[j==2]),all(ctrl$fit_frame_sha256[j==2]==m$b7_sha256[j==2]),
            all(old$input_truth_sha256==ctrl$input_truth_sha256),
            all(ctrl$input_truth_sha256==ctrl$input_truth_sha256[match(ctrl$dataset_id,ctrl$dataset_id)]))
  src <- ifelse(m$frame_group=="A",m$old_id,ifelse(m$frame_group=="B",m$control_id,m$row_id))
  i <- match(src,p$row_id)
  stopifnot(all(src==m$source_fit_id),all(is.na(i)==(m$frame_group=="C")),
            all(m$source_variant==ifelse(is.na(i),m$variant,p$variant[i])),
            all(m$source_seed==kn_run2_seed(kn_run2_fit_seed_key(m$dataset_id,"karst",m$source_variant))),
            identical(as.character(m$source_status),as.character(p$status[i])),
            identical(as.character(m$source_sha256),as.character(p$input_fit_sha256[i])))
  tasks <- m[m$frame_group=="C",]
  tasks <- tasks[order(!tasks$pilot,tasks$rate_id,tasks$dataset_id,tasks$variant,method="radix"),]
  tasks$task <- seq_len(nrow(tasks))
  stopifnot(identical(which(tasks$pilot),1:24))
  tasks
}

dc_inventory <- function(s,m,p,h,old_code) {
  stopifnot(nrow(s)==5400L,!anyDuplicated(s$fit_id),all(s$variant %in% dc_variants),
            all(s$group=="iso"),all(s$fit_id==kn_run2_fit_id(s$dataset_id,"karst",s$arm,s$variant)),
            all(s$status %in% c("ok","error","missing")),all(s$record_present==(s$status!="missing")),
            all(s$source_seed==kn_run2_seed(kn_run2_fit_seed_key(s$dataset_id,"karst",s$source_variant))))
  d <- m[match(s$dataset_id,m$dataset_id),]
  dc_equal(s,d,c(setdiff(KR2$id_fields,"cutoff_day"),"method","arm","beta_fit","chunk","base_id","effect","truth_valid",
                 "truth_valid_object","frame_group","reference","reference_wide","n_wide","n_effective","old_sha256",
                 "effective_sha256","b7_sha256","pilot"))
  prior <- dc_order(s[s$variant %in% dc_variants[1:4],],s$fit_id[s$variant %in% dc_variants[1:4]],p$row_id)
  cur <- dc_order(s[s$variant %in% d2c_variants,],s$fit_id[s$variant %in% d2c_variants],m$row_id)
  dc_equal(cur,m,c("source_fit_id","source_variant","source_seed","acts"))
  dc_equal(prior,p,c("status","convergence",d2c_metrics))
  oracle <- unique(p$fit_library_hash[p$variant!="default"])
  ref <- unique(p$fit_library_hash[p$variant=="default"])
  b <- prior$variant %in% KD4B$variants
  stopifnot(length(oracle)==1L,length(ref)==1L,oracle!=ref,all(dc_hash(c(oracle,ref))),
            all(prior$source_code[b]==old_code), all(prior$source_code==p$fit_code_hash),
            all(prior$source_library==p$fit_library_hash), all(prior$source_sha256==p$input_fit_sha256),
            all(prior$source_fit_id==prior$fit_id),all(prior$source_variant==prior$variant),
            all(prior$acts[b]==(prior$n_wide[b]>0)),all(is.na(prior$acts[!b])),
            all(prior$reused),all(cur$reused==(m$frame_group!="C")))
  reuse <- cur[cur$reused,]
  dc_equal(reuse,prior[match(reuse$source_fit_id,prior$fit_id),],
           c("record_present","status","convergence","seconds","peak_memory","source_sha256","source_code","source_library",dc_fields))
  # Source equality for A and B is separate from non-acting identity.
  for (arm in list(KD4B$variants,d2c_variants)) {
    idle <- s[s$variant %in% arm & s$acts %in% FALSE,]
    ctrl_id <- kn_run2_fit_id(idle$dataset_id,"karst",idle$arm,KD4B$reused[match(idle$variant,arm)])
    ctrl <- prior[match(ctrl_id,prior$fit_id),]
    dc_equal(idle,ctrl,c("status",dc_fields))
    ok <- idle$status=="ok"
    dc_equal(idle[ok,],ctrl[ok,],"convergence")
  }
  new <- cur[!cur$reused,]
  h <- dc_order(h,h$row_id,new$fit_id)
  dc_equal(new,h,c("dataset_id","rate_id","arm","method","variant","pilot","status","n_effective"))
  h$peak_memory <- h$peak_memory_mb; h$source_sha256 <- h$sha256
  dc_equal(new,h,c("source_sha256","seconds","peak_memory"),1e-12)
  x <- new$record_present
  stopifnot(all(new$source_code[x]==unique(m$code)),all(new$source_library[x]==oracle),
            all(is.na(new$source_sha256[!x])),all(is.na(new$source_code[!x])),all(is.na(new$source_library[!x])),
            all(is.na(new$seconds[!x])),all(is.na(new$peak_memory[!x])),all(is.na(new$convergence[!x])),
            all(dc_hash(s$source_sha256[s$record_present])),all(dc_hash(s$source_code[s$record_present])))
  s$rate_level <- s$rate_id
  s$acts_level <- s$acts
  s$acts_O_L1b <- s$acts & (s$variant %in% KD4B$variants)
  ms <- kd4_missing_shares(s,s$fit_id[!s$record_present])
  stopifnot(nrow(ms)==24L,all(ms$share_missing<=KD4T$missing_share))
  list(rows=s,missing=ms)
}

dc_measure_check <- function(s) {
  stopifnot(all(c(dc_fields,"status") %in% names(s)),!anyNA(s$reference_in_d0))
  ok <- s$status=="ok"
  for (k in setdiff(dc_fields,"reference_in_d0")) {
    v <- s[[k]]
    stopifnot(all(is.na(v[!ok])),all(is.na(v) | is.finite(v)))
    if (!k %in% c("ref_contrast",dc_r)) stopifnot(all(v[is.finite(v)]>=0))
  }
  for (k in c(dc_r,dc_rm)) {
    n <- s[[sub("^rmse","n_nodes",sub("^r_large","n_large",k))]]
    stopifnot(all(is.finite(n[ok])),all(n[ok]==floor(n[ok])),all(is.finite(s[[k]])==(ok & n>=5)))
  }
  n <- s$n_nodes_d0
  elig <- ok & n>=5
  j <- elig & n>=6 & s$reference_in_d0
  stopifnot(all(s$n_large_all[ok]==s$n_large_obs[ok]+s$n_large_unobs[ok]),
            all(is.finite(s$pair_rms)==elig),all(is.finite(s$rms_check)==elig),
            all(abs(s$rmse_d0[elig]-s$rms_check[elig])<=1e-10))
  for (k in setdiff(dc_shift,"pair_rms")) stopifnot(all(is.finite(s[[k]])==j))
  # Two identities from the split into one reference and n-1 remaining errors.
  q <- s[j,]; N <- n[j]
  stopifnot(all(q$ref_abs==abs(q$ref_contrast)),
            all(abs(q$ref_rms-sqrt(q$ref_abs^2+q$centred_xref_d0^2))<=1e-10),
            all(abs(q$pair_rms-sqrt(2*(q$centred_xref_d0^2+q$ref_abs^2/N)))<=1e-10))
  invisible(TRUE)
}

dc_exclusions <- function(z) {
  reasons <- c("missing_both","truth_invalid","missing_a","missing_b","error_a","error_b","value_na")
  stopifnot(all(z$reason %in% c("",reasons)),all(z$evaluable==(z$reason=="")),all(is.finite(z$paired[z$evaluable])))
  ans <- as.data.frame(as.list(setNames(as.integer(table(factor(z$reason,levels=reasons))),reasons)))
  stopifnot(sum(ans)==sum(!z$evaluable))
  ans
}
dc_gate <- function(s) {
  rows <- list(); bases <- list(); pairs <- list()
  for (rate in KD4BT$rate_sets) {
    plan <- if (rate=="lit1-3") km_judged_rows(s) else km_beside_rows(s,rate)
    actual <- plan[plan$record_present,]
    for (i in seq_len(nrow(KD4BT$items))) {
      it <- KD4BT$items[i,]
      a <- sub("O-L1b","O-L1c",it$variant_a,fixed=TRUE)
      b <- it$variant_b
      p <- plan[plan$variant==a,]
      ratio <- it$kind=="ratio"
      z <- km_pair(actual,a,b,if (ratio) "rmse_d0" else "r_large_all",
                   if (ratio) "rmse_gain" else "difference",planned=p[,c("dataset_id","base_id")])
      p <- dc_order(p,p$dataset_id,z$dataset_id)
      z$planned_acting <- p$acts
      z$present_a <- p$record_present
      known_missing <- sum(p$acts & !p$record_present)
      if (it$acting) z <- z[z$present_a & z$planned_acting,]
      key <- paste("d1","level_rule","L1c","iso",it$route,it$item,rate,sep="|")
      check <- NA_real_
      if (ratio) {
        r <- kd4b_ratio_cell(z,key,it$threshold)
        cell <- r$cell; check <- r$g_check
        if (is.finite(cell$median)) stopifnot(is.finite(check),check<=1e-12)
      } else cell <- km_criterion_cell(z,it$kind,key)
      z$statistic <- if (ratio) ifelse(z$evaluable,z$value_a/z$value_b,NA_real_) else z$paired
      lm <- km_landscape_means(z$base_id,z$statistic)
      stopifnot(cell$n_datasets==sum(z$evaluable),cell$n_base==nrow(lm),cell$threshold==it$threshold)
      idx <- length(rows)+1L
      rows[[idx]] <- data.frame(level="L1c",group="iso",route=it$route,item=it$item,rate_set=rate,
                                variant_a=a,variant_b=b,value=it$value,judged_group=TRUE,
                                decides=rate=="lit1-3" && it$item %in% c("item1","item2","item3","item3_act"),
                                cell,n_a_not_acting=sum(z$evaluable & !z$planned_acting),
                                n_manifest_acting=sum(p$acts),n_missing_planned_acting=known_missing,
                                seed=km_seed(key),g_check=check,dc_exclusions(z))
      bases[[idx]] <- data.frame(key=rep(key,nrow(lm)),lm)
      pairs[[idx]] <- data.frame(key=rep(key,nrow(z)),z)
    }
  }
  cells <- do.call(rbind,rows)
  stopifnot(sum(cells$decides)==4L,!anyDuplicated(cells$key))
  verdict <- kd4b_gb1_verdict(cells,reading="B")
  verdict <- verdict[verdict$group=="iso",seq_len(match("passes",names(verdict)))]
  verdict$rule <- "D1c"; verdict$level <- "L1c"
  verdict$passes <- all(cells$status[cells$decides]=="pass")
  stopifnot(verdict$passes==verdict$passes_B)
  verdict$result <- if (verdict$passes) "PASS" else "FAIL"
  list(cells=cells,verdict=verdict,gate_pairs=do.call(rbind,pairs),gate_base_means=do.call(rbind,bases))
}
dc_original <- function(s,archive) {
  plan <- s[s$variant %in% dc_variants[1:4],]
  z <- kd4b_gb1_cells(plan[plan$record_present,],plan,reading="B")
  z <- z[z$group=="iso",]
  ref <- archive[archive$group=="iso",]
  ref <- dc_order(ref,ref$key,z$key)
  stopifnot(nrow(z)==23L)
  dc_equal(z,ref,names(z),1e-12)
  z$seed <- vapply(z$key,km_seed,1L)
  z$archive_match <- TRUE
  z
}
