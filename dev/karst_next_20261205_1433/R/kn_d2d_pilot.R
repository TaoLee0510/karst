# O-L1d R2b initial pilot only. Reuse R2a's audited provenance checks.
source("R/kn_boot_guard.R")
args <- commandArgs(TRUE)
mode <- args[[1]]
release <- args[[2]]
identity_gate <- args[[3]]
freeze <- "0a17cc87b3606fec42ece900439d503f19f7c0f3b5e132d0c1854aca52ca7324"
r2a <- "cc6e66d93330b4156540f55ec5a39526a2eed0f3877abd8690f1a7124a65224c"
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
run <- mode %in% c("smoke","remaining")
late <- mode %in% c("remaining","health")
stopifnot(mode %in% c("plan","smoke","smoke_health","remaining","health"),
          length(args)==switch(mode,plan=3L,smoke=5L,smoke_health=4L,remaining=6L,health=5L),
          nzchar(Sys.getenv("SLURM_JOB_ID")),Sys.getenv("KN_SUPERSEDE")!="1",
          identical(KN_OUT,file.path(KN_STUDY,"results")),identical(getwd(),KN_STUDY),
          basename(KN_STUDY)=="karst_next_20261205_1433_main",as.character(getRversion())=="4.4.2")
if (run) stopifnot(task %in% (if (late) 7:372 else 1:6),tail(args,1) %in% c("32G","128G","256G","512G","1000G"))
libs <- c(base="lib_d2_base",oracle="lib_d2_oracle",l1r1="lib_d2d_l1r1")
which_lib <- "l1r1"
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
source("R/kn_d2d_pilot_lib.R")
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())
root <- file.path(KN_OUT,"run2")
out <- function(...) file.path(root,"ol1d_20261214",...)
dest <- function(...) out("pilot_initial",...)
ident <- function(...) out("identity",...)
plan_file <- dest("plan.rds")
stopifnot(d2i_hex(args[2:(length(args)-as.integer(run))]),!file.exists(dest("health.complete")))
directories <- out(c("identity","screens","fits",if(mode!="plan") "pilot_initial"))
stopifnot(all(normalizePath(directories,mustWork=TRUE)==directories),all(!nzchar(Sys.readlink(directories))))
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
  stopifnot(!file.exists(f),!isTRUE(nzchar(Sys.readlink(f),keepNA=TRUE)),dirname(f) %in% out(c("pilot_initial","fits","screens")))
  lock <- paste0(f,".writing")
  tmp <- paste0(f,".partial")
  stopifnot(dir.create(lock,showWarnings=FALSE),!file.exists(tmp),!file.exists(f),
            !isTRUE(nzchar(Sys.readlink(tmp),keepNA=TRUE)))
  if (endsWith(f,".rds")) saveRDS(x,tmp) else if (endsWith(f,".tsv"))
    utils::write.table(x,tmp,sep="\t",quote=FALSE,row.names=FALSE) else writeLines(x,tmp)
  stopifnot(!file.exists(f),file.rename(tmp,f),unlink(lock,recursive=TRUE)==0L)
  sha(f)
}
pilot_files <- c("R/kn_d2d_pilot_lib.R","R/kn_d2d_pilot.R","R/tests/test_kn_d2d_pilot.R","hpc/d2d_pilot.sh")
signature <- function(files) digest(paste0(hashes(files),"  ",files,"\n",collapse=""),algo="sha256",serialize=FALSE)
release_files <- c("R/kn_d2d_identity_lib.R","R/kn_d2d_identity.R","R/tests/test_kn_d2d_identity.R","hpc/d2d_identity.sh")
stopifnot(identical(signature(pilot_files),release),identical(signature(release_files),r2a))
lines <- function(f,pin) { check(f,pin); readLines(f) }
pass <- lines(ident("identity.pass"),identity_gate)
stopifnot(identical(identity_gate,"6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9"),
          length(pass)==6L,identical(pass[1:3],c("PASS",freeze,r2a)),d2i_hex(pass[-1]),
          identical(pass[4],"99d885966ecfa5c7c6b774ceba263b2e83d5b5de677dad45cf70514665aeadcd"),
          identical(pass[5],"c7defd3167f8e8de633a63809fc6b039b1a49e752ca40a549db1f1352d5d74f4"))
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
idx <- !run | pm$role=="code"
stopifnot(identical(hashes(pm$file[idx]),pm$sha256[idx]))
if (!run) stopifnot(identical(hashes(manifest$file),manifest$sha256))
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
prior <- list(release=r2a,freeze=freeze,files=setNames(hashes(inputs),inputs),builds=builds,
                evidence=evidence,gate=build$gate,sif=sif)
p <- rds(ident("identity_plan.rds"),pass[4])
d2i_same(prior,p$lineage,"identity lineage")
stopifnot(identical(pass[6],builds[["l1r1"]]))
checked <- tab(ident("identity_checks.tsv"),pass[5])
stopifnot(nrow(checked)==114L,identical(checked$index,as.character(1:114)),
          all(checked$status=="ok"),all(checked$same=="TRUE"),d2i_hex(checked$receipt_sha256))
d2d_match(checked,p$rows,c("split","row_id","task","dataset_id","seed","role","library","build_sha256",
                            "source_status","source_sha256","source_run_sha256","arm","start","rate_id","trial"))
if (!run) {
  kn_run2_assert_guard()
  replay <- lapply(1:114,function(i) {
    f <- ident(paste0(checked$row_id[i],"__",checked$role[i],".rds"))
    a <- rds(f,checked$receipt_sha256[i])
    d2i_same(a$hash,setNames(unlist(checked[i,d2i_parts],use.names=FALSE),d2i_parts),"identity evidence")
    a
  })
  d2i_compare(replay,p$rows,pass[4])
}
lineage <- list(identity_gate=identity_gate,identity=prior,release=release,files=setNames(hashes(pilot_files),pilot_files))
item <- function(r,k) out(k,paste0(r$dataset_id,"__",k,".rds"))
physical <- function(r) if (r$experiment=="Control") out("screens",paste0(r$row_id,"__screen.rds")) else
  out("fits",paste0(r$row_id,".rds"))
source_path <- function(r) file.path(root,"fits","karst",r$rate_id,paste0(r$control_id,".rds"))
node_path <- function(r) file.path(root,"truths/truth",r$rate_id,paste0(r$dataset_id,"__nodes.tsv"))
verify_source <- function(r) {
  kn_run2_assert_guard()
  f <- source_path(r)
  rec <- paste0(f,".run.tsv")
  kn_assert_dev_path(c(f,rec))
  if (r$source_status=="missing") {
    stopifnot(!file.exists(f) || !file.exists(rec),is.na(r$source_sha256),is.na(r$source_run_sha256))
  } else {
    code <- build$codes[[r$source_variant]]
    stopifnot(identical(r$source_code,code$combined),identical(r$source_library,code$library))
    check(f,r$source_sha256)
    check(rec,r$source_run_sha256)
  }
}
reconstruct <- function() {
  x <- read_r1("inventory.rds")
  s <- read_r1("screens.rds")
  keys <- read_r1("identity.rds")
  stopifnot(identical(x$plan_sha256,rep(pins[["plan.rds"]],2160L)),
            all(tolower(c(x$dataset_id,x$population_id)) %in% .ksg_lookup()$dev_ids))
  d2i_same(d2i_schedule(d2i_keys(x,s,keys),builds),p$rows,"R2a keys")
  y <- d2p_rows(x,s,keys,read_r1("logical.rds"),read_r1("modes.rds"))
  z <- x[x$pilot,c("split","dataset_id","w_sha256","oracle_file_sha256","n_wide","reference_wide")]
  stopifnot(nrow(z)==12L,!anyDuplicated(z$dataset_id),all(z$n_wide>0))
  kn_run2_assert_guard()
  for (i in which(y$experiment=="Control")) {
    r <- y[i,]
    verify_source(r)
    check(item(r,"train"),r$train_file_sha256)
    check(item(r,"frames"),r$frame_file_sha256)
    if (r$start=="B7b") check(item(r,"starts"),r$starts_file_sha256)
    check(node_path(r),r$nodes_sha256)
    check(item(r,"oracle"),z$oracle_file_sha256[match(r$dataset_id,z$dataset_id)])
  }
  list(rows=y,oracle=d2i_key_table(z))
}
if (mode=="plan") {
  t <- reconstruct()
  stopifnot(!length(list.files(out("fits"),all.files=TRUE,no..=TRUE)),
            !length(list.files(out("screens"),all.files=TRUE,no..=TRUE)),dir.create(dest()))
  oracle_pin <- publish(t$oracle,dest("oracle_links.rds"))
  pin <- publish(list(lineage=lineage,rows=t$rows,oracle_pin=oracle_pin),plan_file)
  cat("Initial pilot plan PASS. 12 IDs, 240 Oracle, 99 Adaptive and 33 screens. Plan SHA-256",pin,"\n")
  quit(save="no",status=0)
}
pin <- args[[4]]
plan <- rds(plan_file,pin)
d2i_same(plan$lineage,lineage,"pilot lineage")
y <- plan$rows
stopifnot(nrow(y)==372L,identical(y$index,1:372))
if (late) {
  smoke <- lines(dest("smoke.complete"),args[[5]])
  stopifnot(length(smoke)==5L,identical(smoke[1:4],c("COMPLETE",identity_gate,release,pin)))
  check(dest("smoke.tsv"),smoke[5])
} else stopifnot(!file.exists(dest("smoke.complete")))
prepare <- function(r) {
  kn_run2_assert_guard()
  verify_source(r)
  ct <- rds(item(r,"train"),r$train_file_sha256)
  b7 <- if (r$start=="B7b") rds(item(r,"starts"),r$starts_file_sha256) else NULL
  stopifnot(identical(d2d_sha(ct),r$counts_sha256),diff(ct$times)==r$interval_days,
            identical(kn_d2_frame_sha256(b7),r$b7_sha256))
  dom <- kn_d2_domain(ct$counts,diff(ct$times),r$beta_fit)
  stopifnot(identical(d2d_sha(dom$labels),r$domain_sha256),dom$reference==which.max(dom$total),
            identical(dom$labels[[dom$reference]],r$reference),length(dom$labels)==r$n_states)
  W <- NULL
  if (r$experiment=="Oracle") {
    z <- rds(dest("oracle_links.rds"),plan$oracle_pin)
    w <- d2d_one(z[z$dataset_id==r$dataset_id,])
    W <- rds(item(r,"oracle"),w$oracle_file_sha256)
    stopifnot(identical(kn_d2_frame_sha256(W),w$w_sha256),length(W)==w$n_wide,
              all(W %in% dom$labels),identical(r$reference %in% W,w$reference_wide))
  }
  option <- d2p_option(r$experiment,r$setting,W)
  list(call=d2p_input(ct,b7,r$beta_fit,r$seed,r$seed_key,option),dom=dom)
}
# Call only after targeting. Recheck the entire matched historical record and
# its run log. A failed screen may keep the control but cannot select a list.
verify_replay <- function(r,u,z,s,nodes) {
  if (r$source_status=="missing") return(invisible(NULL))
  a <- rds(source_path(r),r$source_sha256)
  record <- tab(paste0(source_path(r),".run.tsv"),r$source_run_sha256)
  stopifnot(identical(d2d_field(record,"result_sha256"),r$source_sha256),identical(a$status,r$source_status))
  d2d_fit(a,r,record,c(dataset=r$dataset_sha256,nodes=r$nodes_sha256),build$codes,id,sif,u$dom,r$b7_sha256)
  if (a$status=="ok") {
    if (!s$ok && s$reason=="nonfinite_residual") {
      # In this fallback alone the latent state itself can be nonfinite.
      d2d_fields(a,c("map_status","convergence","minobs"),c("map","no_map_reason"))
      for (k in c("status","prediction","domain","convergence","map","minobs")) d2i_same(a[[k]],z[[k]],k)
      d2i_same(a$map_status,if (is.null(z$map)) "none" else "ok","map status")
      d2i_same(a$no_map_reason,if (is.null(z$map)) z[["no_map_reason"]] else NA_character_,"map reason")
      d2d_fields(a$extra,c("nboot","n0","nb","as_alfak_seed_arg"))
      for (k in c("fit_seed","as_alfak_seed","as_alfak_seed_arg","nboot","n0","nb","rng"))
        d2i_same(a$extra[[k]],z$extra[[k]],k)
      if (r$start=="B7b") {
        d2i_same(a$extra[["oracle_arguments"]],"initial_prior_override","B7b only")
        d2i_same(a$extra[["option_diagnostics"]],z$state$fit$diagnostics["initial_prior_override"],"B7b diagnostics")
        d2i_same(a$extra[["scales"]],z$state$fit$trend$scales,"scales")
        d2i_same(a$extra[["history"]],z$state$fit$diagnostics$history,"history")
      }
    } else d2i_evidence(r,z,a,nodes)
  }
  invisible(TRUE)
}
read_nodes <- function(r) {
  t <- tab(node_path(r),r$nodes_sha256)
  stopifnot(is.character(t$karyotype),nrow(t)>0,!anyNA(t$karyotype),!anyDuplicated(t$karyotype))
  sort(t$karyotype)
}
verify <- function(a,r,u) {
  d2d_fields(a,c("plan_sha256","status","calls","job","memory","seconds","peak_mb"),
             c("row","call","result","screen","prior","warnings"))
  d2i_same(d2i_key_table(a$row),d2i_key_table(r),"pilot key")
  d2i_same(a$call,u$call,"exact inputs")
  control <- r$experiment=="Control"
  skip <- control && r$source_status!="ok"
  stopifnot(identical(a$plan_sha256,pin),identical(a$calls,as.integer(!skip)),
            identical(a$result$status,a$status),is.character(a$warnings),
            a$memory %in% c("32G","128G","256G","512G","1000G"),
            is.finite(a$seconds),a$seconds>=0,is.finite(a$peak_mb),a$peak_mb>0)
  if (control) stopifnot(identical(a$status,if (skip) paste0("source_",r$source_status) else "ok"))
  else stopifnot(a$status %in% c("ok","error"),is.null(a$screen))
  nodes <- NULL
  if (a$status=="ok") {
    nodes <- read_nodes(r)
    d2d_fields(a$result,character(),"prediction")
    pr <- a$result[["prediction"]]
    kn_run2_check_prediction(pr,nodes)
    stopifnot(identical(names(pr),c("karyotype","fitness","sd","sd_model","in_domain")),
              is.numeric(pr$sd),is.numeric(pr$sd_model),is.logical(pr$in_domain))
    d2i_same(d2p_fitted(a$result,a$call,r,u$dom),a$prior,"stored prior")
    d2p_outputs(a$result,r,nodes,a$screen)
  } else {
    d2d_fields(a$result,c("status","message"))
    if (!skip) {
      d2d_fields(a$result,c("stage","condition"))
      stopifnot(identical(names(a$result),c("status","stage","condition","message")),
                d2p_known(a$result$stage,a$result$condition,a$result$message))
    }
    stopifnot(is.null(a$screen),is.null(a$prior),is.null(a$result$prediction))
  }
  if (control) verify_replay(r,u,a$result,a$screen,nodes)
  invisible(TRUE)
}
existing <- function(r,u) {
  f <- physical(r)
  side <- paste0(f,".sha256")
  kn_run2_assert_guard()
  kn_assert_dev_path(side)
  stopifnot(!nzchar(Sys.readlink(side)))
  h <- readLines(side)
  a <- rds(f,h)
  verify(a,r,u)
  health <- d2p_health(a)
  health$sha256 <- h
  health
}
execute <- function(r) {
  t0 <- proc.time()[["elapsed"]]
  u <- prepare(r)
  f <- physical(r)
  stopifnot(!file.exists(paste0(f,".error.rds")))
  if (file.exists(f) || file.exists(paste0(f,".sha256"))) {
    existing(r,u)
    cat("Verified existing pilot record",r$index,"\n")
    return(invisible(NULL))
  }
  control <- r$experiment=="Control"
  skip <- control && r$source_status!="ok"
  prior <- screen <- NULL
  warnings <- character()
  capture <- function(expr) withCallingHandlers(expr,warning=function(w) {
    warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")
  })
  if (skip) z <- list(status=paste0("source_",r$source_status),message="Frozen control unavailable. No replacement.")
  else {
    z <- capture(d2p_method(d2p_call(u$call),"fit"))
    if (z$status=="ok") {
      prior <- capture(d2p_fitted(z,u$call,r,u$dom))
      if (control) screen <- capture(d2p_screen(z$state$fit))
      nodes <- read_nodes(r)
      z$prediction <- capture(d2p_method(kn_e2_predict_karst(z$state,nodes),"prediction"))
    }
  }
  kn_run2_assert_guard()
  rec <- list(plan_sha256=pin,row=r,call=u$call,result=z,status=z$status,prior=prior,screen=screen,
              warnings=warnings,calls=as.integer(!skip),job=Sys.getenv("SLURM_JOB_ID"),memory=tail(args,1),
              seconds=proc.time()[["elapsed"]]-t0,peak_mb=kn_run2_peak_memory_mb())
  if (control && !skip && z$status!="ok") {
    publish(rec,paste0(f,".error.rds"))
    stop("Recorded replay failed on a successful historical control. Identity held.")
  }
  verify(rec,r,u)
  h <- publish(rec,f)
  publish(h,paste0(f,".sha256"))
  cat("Initial pilot record",r$index,z$status,"receipt",h,"\n")
}
collect <- function() {
  t <- reconstruct()
  d2i_same(y,t$rows,"reconstructed pilot schedule")
  d2i_same(rds(dest("oracle_links.rds"),plan$oracle_pin),t$oracle,"oracle links")
  indices <- if (late) 1:372 else 1:6
  files <- vapply(indices,function(i) physical(y[i,]),"")
  kn_run2_assert_guard()
  observed <- unlist(lapply(out(c("screens","fits")),list.files,full.names=TRUE,all.files=TRUE,no..=TRUE))
  stopifnot(!anyDuplicated(files),setequal(observed,c(files,paste0(files,".sha256"))))
  kn_run2_assert_guard()
  health <- do.call(rbind,lapply(indices,function(i) {
    r <- y[i,]
    existing(r,prepare(r))
  }))
  stopifnot(identical(health$index,indices))
  if (late) {
    small <- tab(dest("smoke.tsv"),smoke[5])
    d2d_match(small,health[1:6,],c("index","row_id","sha256"))
  }
  tag <- if (late) "health" else "smoke"
  h <- publish(health,dest(paste0(tag,".tsv")))
  mark <- publish(c("COMPLETE",identity_gate,release,pin,h),dest(paste0(tag,".complete")))
  cat(tag,"records",nrow(health),"calls",sum(health$physical_calls),"method errors",sum(health$status=="error"),
      "source errors",sum(health$status=="source_error"),"source missing",sum(health$status=="source_missing"),
      "screen fallback",sum(!health$screen_ok,na.rm=TRUE),"completion SHA-256",mark,"\n")
}
if (run) execute(y[task,]) else collect()
