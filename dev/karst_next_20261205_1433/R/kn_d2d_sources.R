# O-L1d R1 validation. No IO. cplan and mapping are the pinned D2c artifacts.
d2d_archive <- function(x,s,cplan,mapping,health,codes) {
  iso <- x$trial=="iso"
  z <- s[iso[s$chunk] & s$arm!="default",]
  b <- d2d_project(z,ifelse(z$start=="plain","O-L1b","O-L1b+B7b"))
  crows <- d2d_project(z,ifelse(z$start=="plain","O-L1c","O-L1c+B7b"))
  keys <- c(KR2$id_fields,"row_id","method","arm","variant","seed_key","n_tp","beta_fit","beta_own")
  check <- function(a,ref) {
    stopifnot(nrow(a)==nrow(ref),!anyDuplicated(ref$row_id))
    ref <- ref[match(a$row_id,ref$row_id),]
    d2d_match(a,ref,keys)
    ref
  }
  old <- check(rbind(z,b),cplan)
  m <- check(crows,mapping)
  stopifnot(nrow(m)==1800L,nrow(old)==3600L,
            all(old$status %in% c("ok","error")),all(old$code==codes$c$combined),
            all(m$control_id==z$row_id),all(m$old_id==b$row_id),all(m$code==codes$c$combined),
            all(m$source_fit_id==ifelse(m$frame_group=="A",b$row_id,ifelse(m$frame_group=="B",z$row_id,m$row_id))),
            all(m$source_fit_id==kn_run2_fit_id(m$dataset_id,"karst",m$arm,m$source_variant)),
            all(m$source_seed==kn_run2_seed(kn_run2_fit_seed_key(m$dataset_id,"karst",m$source_variant))))
  i <- match(m$source_fit_id,old$row_id)
  j <- match(m$source_fit_id,health$row_id)
  stopifnot(nrow(health)==544L,!anyDuplicated(health$row_id),
            all(is.na(i)==(m$frame_group=="C")),all(is.na(j)==!is.na(i)),sum(!is.na(j))==544L,
            all(health$status %in% c("ok","error")))
  k <- which(!is.na(i))
  stopifnot(all(m$source_sha256[k]==old$input_fit_sha256[i[k]]),all(m$source_status[k]==old$status[i[k]]))
  # Carry only identity, frame and validity fields. Never carry scores into scheduling.
  old <- old[c(keys,"status","fit_code_hash","fit_library_hash","input_fit_sha256","input_truth_sha256",
               "fit_frame_sha256","l1b_frame_sha256","l1b_n_wide","l1b_reference_wide","acts_O_L1b",
               "truth_valid_object","truth_valid")]
  m <- m[c(keys,"source_fit_id","source_variant","source_seed","old_id","control_id","reference","reference_wide",
           "n_wide","n_effective","old_sha256","effective_sha256","acts","frame_group","b7_sha256",
           "dataset_sha256","population_sha256","nodes_sha256")]
  m$source_status <- ifelse(is.na(i),health$status[j],old$status[i])
  m$source_sha256 <- ifelse(is.na(i),health$sha256[j],old$input_fit_sha256[i])
  stopifnot(!anyNA(m$source_status),!anyNA(m$source_sha256))
  list(old=old,mapping=m)
}
# Current writers emit flat tables. Reject every list column before filtering
# rows, whether or not the outer table has split. Recurse through ordinary lists.
d2d_dev <- function(x) {
  if (is.data.frame(x)) {
    if (any(vapply(x,is.list,logical(1)))) stop("Unsupported list column in a stored table")
    if ("split" %in% names(x)) {
      kn_run2_assert_guard()
      stopifnot(!anyDuplicated(names(x)))
      y <- kn_dev_rows(x)
      stopifnot(nrow(y)==nrow(x))
      x <- y
    }
    return(x)
  }
  if (is.list(x) && "split" %in% names(x)) {
    d2d_split_record(x,intersect(KR2$id_fields,names(x)))
  }
  if (is.list(x)) for (i in seq_along(x)) if (is.list(x[[i]])) x[i] <- list(d2d_dev(x[[i]]))
  x
}
# Require exact, unique keys. A named NULL, a missing scalar or a vector
# cannot satisfy a scalar comparison. Some record fields are nullable by design.
d2d_fields <- function(a,scalars,other=character()) {
  stopifnot(is.list(a),!is.null(names(a)),!anyNA(names(a)),!anyDuplicated(names(a)),
            all(c(scalars,other) %in% names(a)))
  for (k in scalars) {
    v <- a[[k,exact=TRUE]]
    if (!is.atomic(v) || length(v)!=1L || !is.null(dim(v)) || anyNA(v) ||
        (is.character(v) && !nzchar(v))) stop("Expected nonmissing scalar ",k)
  }
  invisible(TRUE)
}
# RUN2 fit and truth records are lists with scalar split, rather than tables.
# Validate all scalar keys as a one-row table. Nested tables are filtered at read.
d2d_split_record <- function(a,keys) {
  kn_run2_assert_guard()
  d2d_fields(a,keys)
  stopifnot("split" %in% keys)
  d2d_one(kn_dev_rows(as.data.frame(a[keys],stringsAsFactors=FALSE)))
  invisible(TRUE)
}
d2d_field <- function(log,k) {
  stopifnot(is.data.frame(log),!anyDuplicated(names(log)),all(c("item","value") %in% names(log)),
            is.character(log[["item"]]),is.character(log[["value"]]))
  v <- log[["value"]][log[["item"]]==k]
  if (length(v)!=1L || is.na(v) || !nzchar(v)) stop("No unique run-record field ",k)
  v
}
d2d_stage1 <- function(ds,pop,r,dl,pl,sif) {
  v <- d2c_lineage(ds,pop,r,dl,pl)
  ds <- v$ds; pop <- v$pop
  d2d_match(ds$row,r,c("dataset_task","population_task","train_days","depth","depth_max","interval_days","t0"))
  d2d_match(pop$row,r,c("block_id","pop_seed","t0"))
  for (log in list(dl,pl)) {
    f <- startsWith(log$item,"cmp:code_file:")
    stopifnot(sum(f)>1L,!anyDuplicated(log$item[f]),all(grepl("^[a-f0-9]{64}$",log$value[f])),
              d2d_field(log,"sif_sha256")==sif,
              digest::digest(paste(log$value[f],collapse=""),algo="sha256",serialize=FALSE)==d2d_field(log,"cmp:code_hash"))
  }
  ct <- kn_e2_counts_times(ds)
  stopifnot(d2d_field(pl,"seed")==as.character(r$pop_seed),!isTRUE(pop$cond_sealed_only),
            identical(as.numeric(ds$days),as.numeric(strsplit(as.character(r$train_days),";",fixed=TRUE)[[1L]])),
            length(ct$times)==2L,all(ct$times==ds$days_rel),all(ct$times==ds$days-ds$days[1L]),
            diff(ct$times)==r$interval_days,all(colSums(ct$counts)==r$depth),!anyDuplicated(rownames(ct$counts)),
            all(is.finite(ct$counts)),all(ct$counts>=0),all(ct$counts==round(ct$counts)))
  # Recompute the two used snapshot digests by kn_population_task.R digest_of.
  for (day in ds$days) {
    cells <- pop$snapshots[[format(day,scientific=FALSE,trim=TRUE)]]
    o <- order(names(cells))
    h <- digest::digest(paste(names(cells)[o],format(unname(cells)[o],scientific=FALSE,trim=TRUE),collapse="\n"),
                         algo="md5",serialize=FALSE)
    stopifnot(length(cells)>0L,identical(unname(pop$digests$md5[pop$digests$day==day]),h))
  }
  list(ds=ds,pop=pop,ct=ct)
}
d2d_truth <- function(tr,r,ds,nodes) {
  d2d_split_record(tr,setdiff(KR2$id_fields,"cutoff_day"))
  stopifnot(all(c("node_seed_key","last_training_day","rate_level") %in% names(tr)))
  d2c_key(tr,r,c(setdiff(KR2$id_fields,"cutoff_day"),"base_id","beta_own","group"))
  km_check_truth(tr)
  stopifnot(identical(tr$rate_level,r$rate_id),isTRUE(tr$last_training_day==r$cutoff_day),
            identical(tr$truth_valid,isTRUE(ds$scored_fit)),identical(tr$node_seed_key,paste0("nodes|",r$dataset_id)),
            identical(sort(tr$nodes$karyotype),nodes),!anyDuplicated(nodes))
  stopifnot(setequal(rownames(ds$counts),tr$nodes$karyotype[tr$nodes$distance==0]))
  j <- match(rownames(ds$counts),tr$nodes$karyotype)
  stopifnot(!anyNA(j),all(ds$counts[,1L]==tr$nodes$count_t0[j]),all(ds$counts[,2L]==tr$nodes$count_t1[j]))
}
d2d_fit <- function(a,r,log,h,codes,build,sif,dom,b7hash) {
  d2d_split_record(a,KR2$id_fields)
  keys <- c(KR2$id_fields,"row_id","variant","method","arm","n_tp","seed_key")
  hashes <- c("code_hash","runner_hash","method_hash","library_hash")
  d2d_fields(a,c(keys,hashes,"fit_id","beta_given","base_id","rate_level","seed","status",
                 "prediction_on","truth_read","scored_fit"),c("state","domain","prediction","extra"))
  d2c_key(a,r,keys)
  stopifnot(a[["status"]] %in% c("ok","error"),
            a[["variant"]] %in% c("default","B7b",KD2B$variants,d2c_variants))
  role <- if (r$variant=="default") "default" else if (r$variant=="B7b") "B7b" else
          if (r$variant %in% KD2B$variants) "b" else "c"
  want <- codes[[role]]
  field <- function(k) d2d_field(log,k)
  for (k in c("method","arm","variant","seed_key","row_id","status")) stopifnot(identical(field(k),a[[k]]))
  for (k in hashes) stopifnot(identical(field(paste0("cmp:",k)),a[[k]]))
  # RUN2 marks access when the historical plug-in requests the full data
  # set or population. D2, D2b and D2c build frames before a method error.
  reads_truth <- role!="default"
  stopifnot(identical(a[["truth_read"]],reads_truth),identical(field("truth_read"),as.character(reads_truth)),
            identical(a[["fit_id"]],r$row_id),identical(a[["rate_level"]],r$rate_id),
            identical(as.character(a[["base_id"]]),as.character(r$base_seed)),
            identical(a[["beta_given"]],r$beta_fit),isTRUE(as.numeric(field("beta_fit"))==r$beta_fit),
            identical(field("sif_sha256"),sif),identical(a[["seed"]],kn_run2_seed(r$seed_key)),
            identical(field("cmp:seed"),as.character(a[["seed"]])),
            identical(a[["code_hash"]],want$combined),identical(a[["runner_hash"]],want$runner),
            identical(a[["method_hash"]],want$method),identical(a[["library_hash"]],want$library),
            identical(field("cmp:input_sha256:dataset"),h[["dataset"]]),
            identical(field("cmp:input_sha256:nodes"),h[["nodes"]]),is.null(a[["state"]]))
  ex <- a[["extra"]]
  if (a[["status"]]=="ok") {
    d2d_fields(ex,c("fit_seed","as_alfak_seed"))
    stopifnot(identical(a[["prediction_on"]],"nodes"),is.data.frame(a[["prediction"]]),
              !anyDuplicated(a[["domain"]]),setequal(a[["domain"]],dom$labels),
              identical(ex[["fit_seed"]],a[["seed"]]),
              identical(ex[["as_alfak_seed"]],kn_e2_subseed(a[["seed_key"]],"as_alfak")))
  } else {
    stopifnot(identical(a[["prediction_on"]],"none"),is.null(a[["prediction"]]),is.null(a[["domain"]]))
  }
  if (reads_truth) {
    d2d_fields(ex,c("build_sha256","patch_sha256","patch_order_sha256"),c("identity_gate","oracle"))
    d2d_fields(ex[["identity_gate"]],"gate_sha256")
    d2d_fields(ex[["oracle"]],character(),"domain")
    d2d_fields(ex[["oracle"]][["domain"]],"reference")
    patch <- if (role=="B7b") kn_d2_patch_sha256("B7b",build) else {
      val <- kn_d2b_patch_sha256(sub("O-L1c","O-L1b",r$variant,fixed=TRUE),build)
      if (role=="c") sub("O-L1b:","O-L1c:",val,fixed=TRUE) else val
    }
    stopifnot(identical(ex$build_sha256,build$build_sha256),identical(ex$identity_gate$gate_sha256,build$gate$gate_sha256),
              identical(ex$patch_sha256,patch),identical(ex$patch_order_sha256,build$order_sha256),
              identical(ex$oracle$domain$reference,dom$labels[[dom$reference]]))
    if (endsWith(r$variant,"B7b")) {
      d2d_fields(ex,"frame_sha256","oracle_frame_sha256")
      frames <- ex[["oracle_frame_sha256"]]
      stopifnot(!anyDuplicated(names(frames)),identical(ex[["frame_sha256"]],b7hash),
                identical(frames[["B7b"]],b7hash))
    }
  }
  invisible(TRUE)
}
d2d_noop <- function(a,b) {
  d2c_equal(a$status,b$status,"no-op status")
  if (a$status=="ok") {
    for (k in c("domain","convergence")) d2c_equal(a[[k]],b[[k]],k)
    for (k in c("karyotype","fitness")) d2c_equal(a$prediction[[k]],b$prediction[[k]],k)
  }
}
d2d_width <- function(a,w,v,cross) {
  ex <- a$extra
  args <- c(if (length(w)) c("residual_wide","residual_wide_sd"),if (cross) "initial_prior_override")
  stopifnot(setequal(ex$oracle_arguments,args),isTRUE(ex$oracle$options[[v]]),
            identical(ex$oracle$acts[[v]],length(w)>0L))
  d2c_equal(ex$oracle[[v]]$wide,w,"original labels")
  if (length(w) || v %in% names(ex$oracle_frame_sha256))
    d2c_equal(ex$oracle_frame_sha256[[v]],kn_d2_frame_sha256(w),"original label hash")
}
