# O-L1d release 1. RED compute node only. Plans, provenance and allocation, never fits.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_d2c_plugins.R")
source("R/kn_l1dec_lib.R")
source("R/kn_d4_score_lib.R")
source("R/kn_d4_table_lib.R")
source("R/kn_d2d_index.R")
source("R/kn_d2d_sources.R")
for (p in c("karst","TMB")) suppressPackageStartupMessages(loadNamespace(p))
root <- file.path(KN_OUT,"run2")
out <- function(...) file.path(root,"ol1d_20261214",...)
past <- function(...) file.path(root,"ol1c_20261214",...)
mode <- commandArgs(TRUE)[[1L]]
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
sif <- "efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9"
stopifnot(nzchar(Sys.getenv("SLURM_JOB_ID")),Sys.getenv("KN_SUPERSEDE")!="1",
          Sys.getenv("KN_SIF_SHA256")==sif,as.character(getRversion())=="4.4.2",
          identical(KN_OUT,file.path(KN_STUDY,"results")),basename(KN_STUDY)=="karst_next_20261205_1433_main")
id <- d2c_build()
stopifnot(normalizePath(getLoadedDLLs()[["karst"]][["path"]])==
            normalizePath("lib_d2_oracle/karst/libs/karst.so"),
          id$gate$reference_build_sha256==kn_d2_build_sha256("lib_d2_base/karst"),
          id$gate$reference_library_hash_e2==kn_d2_library_hash_e2("lib_d2_base/karst"))
e2 <- kn_e2_fit_plugin("karst")
e2$library_hash <- function() id$gate$reference_library_hash_e2
code_of <- function(p,tag) kn_run2_code_hashes(p,paste0("R/kn_",tag,"_plugins.R"),KN_STUDY)
codes <- list(default=code_of(e2,"e2"),B7b=code_of(kn_d2_fit_plugin(),"d2"),
              b=code_of(kn_d2b_fit_plugin(),"d2b"),c=code_of(d2c_plugin(),"d2c"))
stopifnot(codes$b$combined=="7933d08b24e30fbba6ffd04d1661d150413e715fe0c7fc33d43b40abbea2c7bf")
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())

sha <- function(f) {
  kn_run2_assert_guard()
  stopifnot(length(f)==1L,!is.na(f),!nzchar(Sys.readlink(f)),file.exists(f))
  kn_run2_sha256(f)
}
hashes <- function(f,role) {
  kn_run2_assert_guard()
  data.frame(role=role,file=unname(f),sha256=unname(vapply(f,sha,"")))
}
# Every split table in a saved list passes through kn_dev_rows before use.
# Never silently trim an embedded or supposedly development-only table.
dev <- function(x) d2d_dev(x)
get_rds <- function(f,expected=NULL) {
  kn_run2_assert_guard()
  if (!is.null(expected)) stopifnot(identical(sha(f),unname(expected)))
  dev(readRDS(f))
}
get_tab <- function(f,design=FALSE,chars=FALSE) {
  kn_run2_assert_guard()
  a <- utils::read.delim(f,quote="",comment.char="",stringsAsFactors=FALSE,colClasses=if (chars) "character" else NA)
  if (design) kn_dev_rows(a) else dev(a)
}
save_once <- function(x,f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  stopifnot(!isTRUE(nzchar(Sys.readlink(f),keepNA=TRUE)),!nzchar(Sys.readlink(dirname(f))))
  # A Slurm requeue may encounter a completed component. Never replace it.
  if (file.exists(f) && endsWith(f,".rds")) {
    d2c_equal(dev(x),get_rds(f),"existing preflight component")
    return(invisible(f))
  }
  stopifnot(!file.exists(f))
  if (endsWith(f,".tsv")) kn_run2_write_tsv(x,f) else kn_run2_atomic_rds(x,f)
}
pins <- c(plan.rds="c85175c49a01adce73ab75def580b23ebba968fc0b506b4b715824a8beab8c04",
          mapping.rds="7a8fc7e60cfe0d1cd9c21e2f9d99329b698b130c091a8bd22d916ef0518c04bc",
          manifest.tsv="a78f4c776dc88beabf615fd8dcda64a4abcff217e4322ec5dfa0148a936b73fe",
          identity.pass="6aa46e15a685f22e7fa18b576253edbd8bd8752630ba6f3479371e70c415d6d9",
          production_health.tsv="92b6ddc20a8c3d175aaba0005c2c52fbdeda04bf5b4b61ef11ef37034297da69",
          production.pass="f2663ff773d1694111f3c03d2a43890a278d91a4a4b19fd5a45660fd07b31f29")
inputs <- c("design/tables/datasets.tsv","design/tables/populations.tsv",
            file.path(root,"truth_counts/truthfull/truth_cells.tsv"),past(names(pins)))
dependencies <- unique(c("R/kn_d2d_preflight.R","R/kn_d2d_index.R","R/kn_d2d_sources.R","hpc/d2d_preflight.sh",
  "R/kn_l1dec_lib.R","R/kn_d4_score_lib.R","R/kn_d4_table_lib.R",kn_run2_runner_files("."),e2$code_files,
  d2c_plugin()$code_files,KD2$gate,KD2B$gate,"hpc/env.sh","hpc/study_path.sh","lib_rvsim_kn/rvsim/sources.tsv"))
# This release executes only the historical wrappers. The separate prospective
# identity release must pin its own approved build, code and validation evidence.
build <- list(sif=sif,oracle=id$build_sha256,reference=id$gate$reference_build_sha256,
              gate=id$gate$gate_sha256,patches=id$patches,codes=codes)
code <- hashes(dependencies,"code")
make_plan <- function() {
  files <- hashes(inputs,"input")
  stopifnot(all(tail(files$sha256,length(pins))==pins))
  kn_run2_assert_guard()
  for (tag in c("identity","production")) {
    pass <- readLines(past(paste0(tag,".pass")))
    stopifnot(identical(pass,c("PASS",pins[["manifest.tsv"]],codes$c$combined,
                               if (tag=="production") pins[["production_health.tsv"]])))
  }
  x <- d2d_design(get_tab(inputs[1],TRUE),get_tab(inputs[2],TRUE))
  stopifnot(all(tolower(c(x$dataset_id,x$population_id)) %in% .ksg_lookup()$dev_ids))
  s <- d2d_controls(x)
  prev <- d2d_archive(x,s,get_rds(past("plan.rds")),get_rds(past("mapping.rds")),
                     get_tab(past("production_health.tsv")),codes)
  cells <- get_tab(inputs[3],chars=TRUE)
  tmp <- kd4_join_truth_cells(transform(x,rate_level=rate_id,truth_valid=TRUE),cells)
  x$truth_cell_invalid <- tmp$truth_cell_invalid
  stopifnot(dir.create(out()))
  for (d in c("frames","train","starts","oracle","screens","fits","identity","modes"))
    stopifnot(dir.create(out(d)))
  save_once(list(x=x,s=s,prev=prev,build=build),out("plan.rds"))
  save_once(rbind(files,code,hashes(out("plan.rds"),"output")),out("plan_manifest.tsv"))
  cat("Plan PASS. 2160 development IDs, 5517 control keys, 3600 historical b/c keys.\n")
}
load_plan <- function() {
  z <- get_tab(out("plan_manifest.tsv"))
  stopifnot(identical(z$file,c(inputs,dependencies,out("plan.rds"))),
            identical(z$sha256[z$role=="code"],code$sha256))
  if (mode=="freeze") stopifnot(identical(z$sha256[z$role=="input"],hashes(inputs,"input")$sha256))
  p <- get_rds(out("plan.rds"),z$sha256[z$role=="output"])
  stopifnot(identical(build,p$build),nrow(p$x)==2160L,nrow(p$s)==5517L,
            all(tolower(c(p$x$dataset_id,p$x$population_id)) %in% .ksg_lookup()$dev_ids))
  p
}
record <- function(f,expected=NULL) {
  kn_run2_assert_guard()
  logpath <- paste0(f,".run.tsv")
  log <- get_tab(logpath,chars=TRUE)
  field <- function(k) d2d_field(log,k)
  h <- sha(f)
  if (!is.null(expected)) stopifnot(identical(h,unname(expected)))
  stopifnot(h==field("result_sha256"))
  a <- get_rds(f)
  d2d_fields(a,c("code_hash","status","row_id","dataset_id"))
  stopifnot(grepl("^[a-f0-9]{64}$",a[["code_hash"]]),
            identical(a$status,field("status")),a$status %in% c("ok","error"),
            identical(a$row_id,field("row_id")),identical(a$code_hash,field("cmp:code_hash")))
  list(a=a,log=log,sha=h,run_sha=sha(logpath))
}
item <- function(k,dir) out(dir,paste0(k,"__",dir,".rds"))
preflight <- function(p) {
  r <- d2d_one(p$x[p$x$chunk==task,])
  r$beta_fit <- r$beta_own
  k <- r$dataset_id
  s <- p$s[p$s$chunk==task,]
  own <- s[s$arm!="default",]
  iso <- r$trial=="iso"
  paths <- d2c_paths(r)
  paths <- c(paths,dataset_run=paste0(paths[["dataset"]],".run.tsv"),population_run=paste0(paths[["population"]],".run.tsv"))
  kn_run2_assert_guard()
  h <- vapply(paths,sha,"")
  u <- d2d_stage1(get_rds(paths[["dataset"]]),get_rds(paths[["population"]]),r,
                  get_tab(paths[["dataset_run"]],chars=TRUE),get_tab(paths[["population_run"]],chars=TRUE),sif)
  tr <- record(kd4_truth_file(root,r))
  t <- tr$a$truth
  nodes <- get_tab(paths[["nodes"]],chars=TRUE)$karyotype
  stopifnot(tr$a$status=="ok",tr$a$dataset_id==k,tr$a$row_id==paste0(k,"__truth"),
            d2d_field(tr$log,"cmp:input_sha256:dataset")==h[["dataset"]],
            d2d_field(tr$log,"cmp:input_sha256:population_record")==h[["population_run"]],
            d2d_field(tr$log,"extra_outputs")==paste0(basename(paths[["nodes"]]),"=",h[["nodes"]]))
  d2d_truth(t,r,u$ds,nodes)
  ct <- u$ct
  dom <- kn_d2_domain(ct$counts,diff(ct$times),r$beta_own)
  stopifnot(identical(dom$reference,which.max(dom$total)),!anyDuplicated(dom$labels),dom$total[dom$reference]>0)
  if (r$rate_id!="r1") d2c_equal(dom,kn_d2_domain(ct$counts,diff(ct$times),KR2$beta_default),"domain by arm")
  b7 <- NULL
  if (r$rate_id!="lit4") {
    snap <- u$pop$snapshots[[format(u$ds$days[1L],scientific=FALSE,trim=TRUE)]]
    b7 <- kn_d2_frame_B7b(dom,snap,dom$depth0)$frame
  }
  bh <- kn_d2_frame_sha256(b7)
  w <- character()
  if (iso) {
    old <- p$prev$old[p$prev$old$dataset_id==k,]
    m <- p$prev$mapping[p$prev$mapping$dataset_id==k,]
    b <- kn_d2b_oracle("O-L1b+B7b",ct$counts,diff(ct$times),r$beta_own,t,u$pop$landscape,
                       r$generator,r$beta_own,r$condition_id,snap)
    f <- d2c_frame(b)
    w <- b$info[["O-L1b"]]$wide
    d2c_equal(b$domain,dom,"D2b domain")
    d2c_equal(b$args$initial_prior_override,b7,"B7b frame")
    stopifnot(nrow(old)==4L,nrow(m)==2L,all(m$b7_sha256==bh),all(old$input_truth_sha256==tr$sha),
              all(old$truth_valid_object==t$truth_valid),all(old$truth_valid==(t$truth_valid && !r$truth_cell_invalid)))
    for (field in c("dataset","population","nodes")) stopifnot(all(m[[paste0(field,"_sha256")]]==h[[field]]))
  } else {
    stopifnot(kn_d2b_mark_kind(u$pop$landscape)=="none",all(t$nodes$multiplier==1))
  }
  physical <- list()
  fetch <- function(y,expected=NULL) {
    kn_run2_assert_guard()
    key <- y$row_id
    rec <- physical[[key]]
    if (is.null(rec)) {
      file <- kn_run2_out_file(root,y)
      if (!file.exists(file) || !file.exists(paste0(file,".run.tsv"))) {
        if (!is.null(expected)) stop("A pinned physical source is absent")
        return(NULL)
      }
      rec <- record(file,expected)
      d2d_fit(rec$a,y,rec$log,h,codes,id,sif,dom,bh)
      stopifnot(identical(rec$a$scored_fit,u$ds$scored_fit))
      if (rec$a$status=="ok") kn_run2_check_prediction(rec$a$prediction,nodes)
      physical[[key]] <<- rec
    }
    if (!is.null(expected)) stopifnot(identical(rec$sha,unname(expected)))
    rec
  }
  entry <- function(y,rec) {
    present <- !is.null(rec)
    data.frame(y,source_id=y$row_id,source_variant=y$variant,source_seed=y$seed,
               source_status=if (present) rec$a$status else "missing",
               source_sha256=if (present) rec$sha else NA_character_,
               source_run_sha256=if (present) rec$run_sha else NA_character_,
               source_code=if (present) rec$a$code_hash else NA_character_,
               source_library=if (present) rec$a$library_hash else NA_character_)
  }
  kn_run2_assert_guard()
  ctrl <- lapply(seq_len(nrow(s)),function(i) {
    y <- s[i,]
    entry(y,fetch(y))
  })
  history <- list()
  if (iso) {
    kn_run2_assert_guard()
    for (i in 1:2) {
      y <- own[i,]
      a <- d2d_one(m[m$control_id==y$row_id,])
      d2c_check_frame(f,a)
      cross <- y$start=="B7b"
      z <- d2d_project(y,if (cross) "O-L1b+B7b" else "O-L1b")
      for (j in list(y,z)) {
        e <- d2d_one(old[old$row_id==j$row_id,])
        rec <- fetch(j,e$input_fit_sha256)
        stopifnot(rec$a$status==e$status,rec$a$code_hash==e$fit_code_hash,rec$a$library_hash==e$fit_library_hash)
        if (cross) stopifnot(e$fit_frame_sha256==bh)
      }
      ab <- rec$a
      d2d_width(ab,w,"O-L1b",cross)
      d2c_equal(ab$extra$oracle[["O-L1b"]],b$info[["O-L1b"]],"D2b counts and labels")
      stopifnot(e$l1b_n_wide==length(w),e$l1b_reference_wide==f$reference_wide,e$acts_O_L1b==(length(w)>0L))
      if (length(w)) stopifnot(e$l1b_frame_sha256==f$old_sha256) else d2d_noop(ab,physical[[y$row_id]]$a)
      history[[i]] <- entry(z,rec)
      yc <- d2d_project(y,a$variant)
      src <- d2d_project(y,a$source_variant)
      rec <- fetch(src,a$source_sha256)
      stopifnot(rec$a$status==a$source_status,src$seed==a$source_seed,src$row_id==a$source_fit_id)
      if (f$frame_group=="C") {
        d2d_width(rec$a,f$wide,"O-L1c",cross)
        d2c_check_frame(rec$a$extra$oracle[["O-L1c"]],a)
      }
      if (!f$acts) d2d_noop(rec$a,physical[[y$row_id]]$a)
      e <- entry(src,rec)
      e[names(yc)] <- yc
      history[[i+2L]] <- e
    }
  }
  cls <- if (!iso) "null" else if (!length(w)) "A-empty" else if (f$frame_group=="A") "A-acting" else f$frame_group
  frame <- data.frame(dataset_id=k,split=r$split,chunk=r$chunk,plan_sha256=sha(out("plan.rds")),
    reference=dom$labels[[dom$reference]],n_states=length(dom$labels),domain_sha256=d2d_sha(dom$labels),
    n_wide=length(w),reference_wide=dom$labels[[dom$reference]] %in% w,frame_class=cls,
    w_sha256=kn_d2_frame_sha256(w),b7_sha256=bh,counts_sha256=d2d_sha(ct),
    truth_valid_object=t$truth_valid,truth_valid=t$truth_valid && !r$truth_cell_invalid,
    truth_sha256=tr$sha,truth_run_sha256=tr$run_sha,truth_code=tr$a$code_hash,
    dataset_code=u$ds$code_hash,population_code=u$pop$code_hash)
  for (nm in names(h)) frame[[paste0(nm,"_sha256")]] <- h[[nm]]
  save_once(ct,item(k,"train"))
  if (!is.null(b7)) save_once(b7,item(k,"starts"))
  if (iso) save_once(w,item(k,"oracle"))
  frame$train_file_sha256 <- sha(item(k,"train"))
  frame$starts_file_sha256 <- if (!is.null(b7)) sha(item(k,"starts")) else NA_character_
  frame$oracle_file_sha256 <- if (iso) sha(item(k,"oracle")) else NA_character_
  save_once(list(frame=frame,controls=do.call(rbind,ctrl),history=do.call(rbind,history)),item(k,"frames"))
  cat("Preflight PASS. Index",task,"\n")
}
freeze <- function(p) {
  plan_sha <- sha(out("plan.rds"))
  keys <- p$x$dataset_id
  kn_run2_assert_guard()
  items <- lapply(seq_along(keys),function(i) {
    kn_run2_assert_guard()
    k <- keys[i]
    z <- get_rds(item(k,"frames"))
    r <- d2d_one(z$frame)
    stopifnot(r$dataset_id==k,r$chunk==i,r$plan_sha256==plan_sha,
              nrow(z$controls)==sum(p$s$chunk==i),all(z$controls$dataset_id==k),
              identical(r$train_file_sha256,sha(item(k,"train"))))
    if (p$x$rate_id[i]!="lit4") stopifnot(identical(r$starts_file_sha256,sha(item(k,"starts"))))
    if (p$x$trial[i]=="iso") stopifnot(nrow(z$history)==4L,all(z$history$dataset_id==k),
                                     identical(r$oracle_file_sha256,sha(item(k,"oracle"))))
    z
  })
  bind <- function(nm) do.call(rbind,lapply(items,"[[",nm))
  f <- bind("frame")
  f$frame_file_sha256 <- hashes(item(keys,"frames"),"frame")$sha256
  x <- d2d_allocate(cbind(p$x,f[setdiff(names(f),names(p$x))]))
  ctrl <- bind("controls")
  ctrl <- ctrl[order(ctrl$task),]
  d2d_match(ctrl,p$s,names(p$s))
  hist <- bind("history")
  stopifnot(length(unique(x$truth_code))==1L,all(grepl("^[a-f0-9]{64}$",x$truth_code)))
  stopifnot(nrow(hist)==3600L,!anyDuplicated(hist$row_id),all(hist$source_status %in% c("ok","error")),
            all(ctrl$source_status %in% c("ok","error","missing")),
            all(ctrl$source_id==ctrl$row_id),all(ctrl$source_seed==ctrl$seed))
  hist$task <- seq_len(nrow(hist))
  for (nm in c("train_file_sha256","domain_sha256","counts_sha256","nodes_sha256","reference","n_states"))
    ctrl[[nm]] <- x[[nm]][ctrl$chunk]
  for (nm in c("b7_sha256","starts_file_sha256"))
    ctrl[[nm]] <- ifelse(ctrl$start=="B7b",x[[nm]][ctrl$chunk],NA_character_)
  t <- d2d_expand(x,ctrl)
  folds <- d2d_folds(x)
  stopifnot(all(x$fold==folds$fold[match(x$base_seed,folds$base_seed)]))
  outputs <- c(list(inventory=x,folds=folds,historical=hist,build=build),t)
  files <- out(paste0(names(outputs),".rds"))
  kn_run2_assert_guard()
  for (i in seq_along(files)) save_once(outputs[[i]],files[i])
  save_once(rbind(hashes(out(c("plan_manifest.tsv","plan.rds")),"input"),hashes(files,"output")),out("manifest.tsv"))
  cat("Freeze PASS. 2160 frames, 90 bases, 57 identity keys, 5517 controls, 36000 logical and 2340 mode rows.\n")
}
if (mode=="plan") make_plan() else if (mode=="preflight") preflight(load_plan()) else if (mode=="freeze") freeze(load_plan()) else stop("Bad stage")
