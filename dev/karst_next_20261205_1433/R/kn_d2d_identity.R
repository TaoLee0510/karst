# O-L1d R2a. RED compute only. No score, selector, target or pilot.
source("R/kn_boot_guard.R")
args <- commandArgs(TRUE)
mode <- args[[1]]
release <- args[[2]]
freeze <- args[[3]]
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
stopifnot(mode %in% c("plan","run","compare"),length(args)==switch(mode,plan=3L,run=5L,compare=4L),
          nzchar(Sys.getenv("SLURM_JOB_ID")),Sys.getenv("KN_SUPERSEDE")!="1",
          identical(KN_OUT,file.path(KN_STUDY,"results")),identical(getwd(),KN_STUDY),
          basename(KN_STUDY)=="karst_next_20261205_1433_main",as.character(getRversion())=="4.4.2")
if (mode=="run") stopifnot(task %in% 1:114,args[5] %in% c("32G","128G","256G","512G","1000G"))
libs <- c(base="lib_d2_base",oracle="lib_d2_oracle",l1r1="lib_d2d_l1r1")
which_lib <- if (mode!="run" || task>57L) "l1r1" else if (task>37L) "oracle" else "base"
lib <- file.path(KN_STUDY,libs[[which_lib]])
.libPaths(c(lib,.libPaths()))
suppressPackageStartupMessages({
  library(digest)
  library(karst,lib.loc=lib)
  library(TMB)
  library(Matrix)
})
src <- paste0("R/kn_",c("split_guard","run2_lib","measures","run2_truth_lib","e2_lib","e2_fit",
                       "d2_lib","d2_oracle","d2_fit","d2b_oracle","d2c_lib","l1dec_lib",
                       "d2d_index","d2d_sources","d2d_identity_lib"),".R")
for (f in src) source(f)
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())
root <- file.path(KN_OUT,"run2")
out <- function(...) file.path(root,"ol1d_20261214",...)
dest <- function(...) out("identity",...)
plan_file <- dest("identity_plan.rds")
stopifnot(d2i_hex(args[2:(if(mode=="plan") 3L else 4L)]),!file.exists(dest("identity.pass")),
          normalizePath(dest(),mustWork=TRUE)==dest(),!nzchar(Sys.readlink(dest())))
sha <- function(f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  stopifnot(length(f)==1L,!is.na(f),file.exists(f),!nzchar(Sys.readlink(f)))
  kn_run2_sha256(f)
}
hashes <- function(paths) {
  kn_run2_assert_guard()
  vapply(unname(paths),sha,"",USE.NAMES=FALSE)
}
check <- function(f,pin) {
  stopifnot(length(pin)==1L,d2i_hex(pin),identical(sha(f),unname(pin)))
  kn_run2_assert_guard()
}
rds <- function(f,pin) {
  check(f,pin)
  d2d_dev(readRDS(f))
}
tab <- function(f,pin) {
  check(f,pin)
  d2d_dev(utils::read.delim(f,quote="",comment.char="",colClasses="character",stringsAsFactors=FALSE))
}
# Exclusive publication. The temporary file and lock keep the same per-row prefix.
publish <- function(x,f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  stopifnot(!file.exists(f),!isTRUE(nzchar(Sys.readlink(f),keepNA=TRUE)),dirname(f)==dest())
  lock <- paste0(f,".writing")
  tmp <- paste0(f,".partial")
  stopifnot(dir.create(lock,showWarnings=FALSE),!file.exists(tmp),!file.exists(f),
            !isTRUE(nzchar(Sys.readlink(tmp),keepNA=TRUE)))
  if (endsWith(f,".rds")) saveRDS(x,tmp) else if (endsWith(f,".tsv"))
    utils::write.table(x,tmp,sep="\t",quote=FALSE,row.names=FALSE) else writeLines(x,tmp)
  stopifnot(!file.exists(f),file.rename(tmp,f),unlink(lock,recursive=TRUE)==0L)
  sha(f)
}
release_files <- c("R/kn_d2d_identity_lib.R","R/kn_d2d_identity.R","R/tests/test_kn_d2d_identity.R","hpc/d2d_identity.sh")
stopifnot(identical(release,digest(paste0(hashes(release_files),"  ",release_files,"\n",collapse=""),
                                  algo="sha256",serialize=FALSE)))
# R1 manifest pins all references. Recheck all files at both gates, and the
# code, plan manifest, build and every consumed input in individual jobs.
manifest <- tab(out("manifest.tsv"),freeze)
files <- c("plan_manifest.tsv","plan.rds",paste0(c("inventory","folds","historical","build",
                                                   "screens","identity","logical","modes"),".rds"))
stopifnot(identical(names(manifest),c("role","file","sha256")),identical(manifest$file,out(files)),
          identical(manifest$role,rep(c("input","output"),c(2,8))),d2i_hex(manifest$sha256))
pins <- setNames(manifest$sha256,files)
read_r1 <- function(name) rds(out(name),pins[[name]])
pm <- tab(out(files[1]),pins[1])
stopifnot(identical(names(pm),names(manifest)),!anyDuplicated(pm$file),d2i_hex(pm$sha256),
          all(pm$role %in% c("input","code","output")),sum(pm$role=="input")==9L,
          identical(pm$file[pm$role=="output"],out("plan.rds")),
          identical(pm$sha256[pm$role=="output"],pins[["plan.rds"]]),
          all(c("R/kn_d2d_preflight.R","R/kn_d2d_index.R","R/kn_d2d_sources.R",KD2$gate) %in% pm$file[pm$role=="code"]))
idx <- mode!="run" | pm$role=="code"
stopifnot(identical(hashes(pm$file[idx]),pm$sha256[idx]))
if (mode!="run") stopifnot(identical(hashes(manifest$file),manifest$sha256))
build <- read_r1("build.rds")
sif <- "efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9"
builds <- c(base=build$reference,oracle="60a7f35f1f04be466a03c39cd57f9fa80653a081dd1b13af4f5342f7da100738",
            l1r1="8601093a7841bcf1dfe67d94de9500667df22014e296f6bb12f10136dca0e971")
kn_run2_assert_guard()
stopifnot(identical(build$sif,sif),identical(Sys.getenv("KN_SIF_SHA256"),sif),
          identical(build$oracle,builds[["oracle"]]),as.character(packageVersion("TMB"))=="1.9.19",
          identical(vapply(libs,function(p) kn_d2_build_sha256(file.path(p,"karst")),""),builds),
          identical(normalizePath(system.file(package="karst")),file.path(lib,"karst")),
          identical(normalizePath(getLoadedDLLs()[["karst"]][["path"]]),file.path(lib,"karst/libs/karst.so")),
          identical(kn_d2_build_sha256(),builds[[which_lib]]),
          identical("ol1d" %in% names(formals(karst::fit_sparse_joint)),which_lib=="l1r1"))
kn_run2_assert_guard()
gate <- kn_d2_gate_check(KD2$gate,build$oracle)
ord <- kn_d2_order(KN_STUDY)
id <- list(gate=gate,patches=setNames(ord$sha256,ord$file),build_sha256=build$oracle,order_sha256=attr(ord,"order_sha256"))
stopifnot(all(ord$ok),identical(id$patches,build$patches),identical(id$gate$gate_sha256,build$gate),
          identical(gate$reference_build_sha256,build$reference),
          identical(gate$reference_library_hash_e2,kn_d2_library_hash_e2("lib_d2_base/karst")))
codes <- list(default=kn_e2_fit_plugin("karst"),B7b=kn_d2_fit_plugin())
codes$default$library_hash <- function() gate$reference_library_hash_e2
codes$B7b$library_hash <- function() build$oracle
kn_run2_assert_guard()
for (v in names(codes)) {
  tag <- if (v=="default") "e2" else "d2"
  live <- kn_run2_code_hashes(codes[[v]],paste0("R/kn_",tag,"_plugins.R"),KN_STUDY)
  d2i_same(live,build$codes[[v]],paste(v,"source code"))
}
evidence <- c(
  "lib_d2d_l1r1/karst/libs/karst.so"="259509b033f138091fc28878d6f21ef4f5c6c7286530de542067c4cdb6552d9a",
  "patches/d2d/ORDER_D2D_R1.tsv"="9ebc24f67f3613768f41807eb1a2cf56386277b3eddfe22f92b26be733baa7b4",
  "patches/d2d/09_d2d_OL1d.patch"="2f08ec432bd3b3f832889b9e85fa61ee9781b467e79b4d4abe91a78051fa4630",
  "patches/d2d/10_d2d_storage_R1.patch"="de46c71e5fe1bfafea1935fecff64974dddba96370768b2129451bd95422a4ea",
  "log/OL1d_20261214/r1_validation_run.fnvoGasO/evidence.sha256"="44e242179fd34f4ad274fab2920eb48800d77a188b236b183d3e17bbd19204b3",
  "log/OL1d_20261215/extension.AczkwBsO/evidence.sha256"="b26bdb7e08dc6f6a656e14f12ac241e6c7e2c39d302239c2fb5faece88088ad0",
  "log/OL1d_20261215/extension.rzD8DnR5/evidence.sha256"="b9a994d63e7736c35a1fa33d7e23f65488b375e04930eca1822772306c768107")
stopifnot(identical(hashes(names(evidence)),unname(evidence)))
inputs <- unique(c(src,release_files,"R/kn_boot_guard.R","R/kn_guard.R","hpc/env.sh","hpc/study_path.sh"))
lineage <- list(release=release,freeze=freeze,files=setNames(hashes(inputs),inputs),builds=builds,
                evidence=evidence,gate=build$gate,sif=sif)
load_keys <- function() {
  x <- read_r1("inventory.rds")
  stopifnot(identical(x$plan_sha256,rep(pins[["plan.rds"]],2160L)),
            all(tolower(c(x$dataset_id,x$population_id)) %in% .ksg_lookup()$dev_ids))
  keys <- d2i_keys(x,read_r1("screens.rds"),read_r1("identity.rds"))
  kn_run2_assert_guard()
  for (i in seq_len(nrow(keys))) {
    r <- keys[i,]
    stopifnot(identical(r$source_code,build$codes[[r$variant]]$combined),
              identical(r$source_library,build$codes[[r$variant]]$library))
    paths <- material(r)
    stopifnot(identical(hashes(paths),unname(unlist(r[names(paths)],use.names=FALSE))))
  }
  d2i_schedule(keys,builds)
}
material <- function(r) {
  k <- r$dataset_id
  h <- kn_run2_out_file(root,r)
  c(source_sha256=h,source_run_sha256=paste0(h,".run.tsv"),
    nodes_sha256=file.path(root,"truths/truth",r$rate_id,paste0(k,"__nodes.tsv")),
    train_file_sha256=out("train",paste0(k,"__train.rds")),
    if (r$start=="B7b") c(starts_file_sha256=out("starts",paste0(k,"__starts.rds"))))
}
if (mode=="plan") {
  stopifnot(!length(list.files(dest(),all.files=TRUE,no..=TRUE)))
  pin <- publish(list(lineage=lineage,rows=load_keys()),plan_file)
  cat("Identity plan PASS. 57 ok source keys, 114 independent calls. Plan SHA-256",pin,"\n")
  quit(save="no",status=0)
}
pin <- args[[4]]
plan <- rds(plan_file,pin)
d2i_same(plan$lineage,lineage,"plan lineage")
y <- plan$rows
stopifnot(nrow(y)==114L,identical(y$index,1:114),all(y$source_status=="ok"))
receipt <- function(r) dest(paste0(r$row_id,"__",r$role,".rds"))
get_receipt <- function(r) {
  kn_run2_assert_guard()
  f <- receipt(r)
  s <- paste0(f,".sha256")
  kn_assert_dev_path(s)
  stopifnot(!nzchar(Sys.readlink(s)))
  h <- readLines(s)
  d2i_verify(rds(f,h),r,pin)
}
replay <- function(r) {
  kn_run2_assert_guard()
  stopifnot(identical(r$library,which_lib),identical(r$build_sha256,builds[[which_lib]]))
  f <- receipt(r)
  paths <- material(r)
  stopifnot(!file.exists(paste0(f,".error.rds")))
  if (file.exists(f) || file.exists(paste0(f,".sha256"))) {
    get_receipt(r)
    stopifnot(identical(hashes(paths),unname(unlist(r[names(paths)],use.names=FALSE))))
    cat("Existing verified receipt",task,"\n")
    return(invisible(NULL))
  }
  ct <- rds(paths[["train_file_sha256"]],r$train_file_sha256)
  b7 <- if (r$start=="B7b") rds(paths[["starts_file_sha256"]],r$starts_file_sha256) else NULL
  stopifnot(identical(d2d_sha(ct),r$counts_sha256),diff(ct$times)==r$interval_days,
            identical(kn_d2_frame_sha256(b7),r$b7_sha256))
  start <- proc.time()[["elapsed"]]
  warnings <- character()
  capture <- function(expr) tryCatch(withCallingHandlers(expr,warning=function(w) {
    warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")
  }),error=function(e) {
    if (kn_run2_fatal_error(e)) stop(e)
    publish(list(plan_sha256=pin,row=r,status="error",message=conditionMessage(e),warnings=warnings,
                 job=Sys.getenv("SLURM_JOB_ID"),memory=args[[5]],seconds=proc.time()[["elapsed"]]-start),
            paste0(f,".error.rds"))
    stop("Recorded method error. Identity held.")
  })
  # Neither prediction nodes nor the saved source result enter the fit.
  z <- capture(d2i_call(ct,b7,r$beta_fit,r$seed_key,r$seed))
  nodes <- sort(tab(paths[["nodes_sha256"]],r$nodes_sha256)$karyotype)
  z$prediction <- capture(kn_e2_predict_karst(z$state,nodes))
  a <- rds(paths[["source_sha256"]],r$source_sha256)
  logrow <- tab(paths[["source_run_sha256"]],r$source_run_sha256)
  stopifnot(identical(d2d_field(logrow,"result_sha256"),r$source_sha256))
  v <- d2i_evidence(r,z,a,nodes)
  d2d_fit(a,r,logrow,c(dataset=r$dataset_sha256,nodes=r$nodes_sha256),build$codes,id,sif,v$dom,r$b7_sha256)
  kn_run2_assert_guard()
  rec <- list(plan_sha256=pin,row=r,hash=v$hash,status=z$status,warnings=warnings,job=Sys.getenv("SLURM_JOB_ID"),
              memory=args[[5]],seconds=proc.time()[["elapsed"]]-start,peak_mb=kn_run2_peak_memory_mb())
  digest <- publish(d2i_verify(rec,r,pin),f)
  publish(digest,paste0(f,".sha256"))
  cat("Historical numerical identity PASS",task,"receipt",digest,"\n")
}
compare <- function() {
  d2i_same(load_keys(),y,"reconstructed plan")
  f <- receipt(y)
  stopifnot(!anyDuplicated(f),setequal(list.files(dest(),all.files=TRUE,no..=TRUE),
                                      basename(c(plan_file,f,paste0(f,".sha256")))))
  kn_run2_assert_guard()
  records <- lapply(1:114,function(i) get_receipt(y[i,]))
  d2i_compare(records,y,pin)
  checks <- do.call(rbind,lapply(records,function(a)
    data.frame(a$row[c("split","index","task","dataset_id","row_id","role","library","build_sha256","seed",
                       "source_status","source_sha256","source_run_sha256","arm","start","rate_id","trial")],
               status=a$status,job=a$job,memory=a$memory,seconds=a$seconds,peak_mb=a$peak_mb,
               warnings=length(a$warnings),as.list(a$hash),same=TRUE)))
  checks$receipt_sha256 <- hashes(f)
  h <- publish(checks,dest("identity_checks.tsv"))
  pass <- publish(c("PASS",freeze,release,pin,h,builds[["l1r1"]]),dest("identity.pass"))
  cat("Identity PASS. 57 source and off pairs, 114 historical checks. Gate SHA-256",pass,"\n")
}
if (mode=="run") replay(y[task,]) else compare()
