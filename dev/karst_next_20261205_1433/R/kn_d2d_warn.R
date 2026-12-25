# O-L1d. Development pilot only. No new model fits, scores, truth or replacement records.
source("R/kn_boot_guard.R")
argv <- commandArgs(TRUE)
mode <- argv[[1]]
release <- argv[[2]]
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
run <- mode %in% c("smoke","remaining")
reading <- mode=="read"
if (reading) stopifnot(length(argv)==6L,identical(getwd(),KN_STUDY),
                       basename(KN_STUDY)=="karst_next_20261205_1433") else
stopifnot(mode %in% c("plan","smoke","remaining","collect"),
          length(argv)==switch(mode,plan=2L,smoke=5L,remaining=6L,collect=5L),
          nzchar(Sys.getenv("SLURM_JOB_ID")),Sys.getenv("KN_SUPERSEDE")!="1",
          identical(KN_OUT,file.path(KN_STUDY,"results")),identical(getwd(),KN_STUDY),
          basename(KN_STUDY)=="karst_next_20261205_1433_main",as.character(getRversion())=="4.4.2")
libs <- c(base="lib_d2_base",oracle="lib_d2_oracle",l1r1="lib_d2d_l1r1")
lib <- file.path(KN_STUDY,libs[["l1r1"]])
if (!reading) .libPaths(c(lib,.libPaths()))
suppressPackageStartupMessages({
  library(digest)
  if (!reading) {
    library(karst,lib.loc=lib)
    library(TMB)
    library(Matrix)
  }
})
src <- paste0("R/kn_",c("split_guard","run2_lib","measures","d2_lib","d2d_index",
                         "d2d_sources","d2d_identity_lib","d2d_pilot_lib"),".R")
helpers <- c("R/kn_d2d_warn_engine.R","R/kn_d2d_modes_fresh.R")
release_files <- c("R/kn_d2d_warn_math.R","R/kn_d2d_warn.R","hpc/d2d_warn.sh","R/kn_d2d_warn_engine.R")
pilot_files <- c("R/kn_d2d_pilot_lib.R","R/kn_d2d_pilot.R","R/tests/test_kn_d2d_pilot.R","hpc/d2d_pilot.sh")
for (f in src) source(f)
if (reading) source("R/kn_d2d_warn_summary.R") else for (f in c(helpers,release_files[1])) source(f)
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())

out <- function(...) file.path(KN_OUT,"run2","ol1d_20261214",...)
pilot <- function(...) out("pilot_initial",...)
dest <- function(...) if (reading) file.path(KN_STUDY,"results_hpc/ol1d/ol1d_20261214/warnings",...) else
  out("warnings",...)
sha <- function(f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  abs <- if (startsWith(f,"/")) f else file.path(KN_STUDY,f)
  stopifnot(identical(normalizePath(f,mustWork=TRUE),abs),!nzchar(Sys.readlink(f)))
  kn_run2_sha256(f)
}
hashes <- function(files) {
  kn_run2_assert_guard()
  vapply(unname(files),sha,"",USE.NAMES=FALSE)
}
signature <- function(files) digest(paste0(hashes(files),"  ",files,"\n",collapse=""),algo="sha256",serialize=FALSE)
check <- function(f,pin) {
  stopifnot(length(pin)==1L,d2i_hex(pin),identical(sha(f),unname(pin)))
  kn_run2_assert_guard()
}
lines <- function(f,pin) { check(f,pin); readLines(f) }
rds <- function(f,pin) { check(f,pin); d2d_dev(readRDS(f)) }
tab <- function(f,pin) {
  check(f,pin)
  a <- d2d_dev(read.delim(f,quote="",comment.char="",check.names=FALSE,
                          stringsAsFactors=FALSE,colClasses="character",fill=FALSE))
  stopifnot("split" %in% names(a),nrow(a)>0L)
  a
}
# Preserve the original health fields as text, including decimal precision and NA.
wire <- function(a) if (is.data.frame(a))
  c(paste(names(a),collapse="\t"),do.call(paste,c(unname(as.list(a)),sep="\t"))) else a
wire_sha <- function(a) digest(paste0(wire(a),"\n",collapse=""),algo="sha256",serialize=FALSE)
# Single writer per destination. A partial publication requires review.
publish <- function(a,f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  dir <- dirname(f)
  stopifnot(dir %in% c(dest(),dest("probes")),identical(normalizePath(dir,mustWork=TRUE),dir))
  if (is.data.frame(a)) {
    a <- d2d_dev(a)
    stopifnot("split" %in% names(a),nrow(a)>0L,!any(grepl("[\t\r\n]",names(a))),
              !any(vapply(a,function(x) any(grepl("[\t\r\n]",as.character(x))),TRUE)))
  } else stopifnot(is.character(a),!anyNA(a),!any(grepl("[\t\r\n]",a)))
  lock <- paste0(f,".writing")
  tmp <- paste0(f,".partial")
  stopifnot(!any(file.exists(c(f,tmp))),!any(nzchar(Sys.readlink(c(f,tmp)),keepNA=TRUE),na.rm=TRUE),
            dir.create(lock,showWarnings=FALSE),!file.exists(f))
  writeLines(wire(a),tmp)
  stopifnot(!file.exists(f),file.rename(tmp,f),unlink(lock,recursive=TRUE)==0L)
  sha(f)
}

# The health receipt pins both the exact plan and each physical pilot record.
identity_gate <- "6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9"
r2b <- "84a5c06b17d196836e1a1bf00b953f35312f96707104ad9d6e2c8f2088c2eff8"
pilot_pin <- "ad0f1e739d55f53d073c5a3f04beb2829ed66c09c2c3b0374172ea5d9c48cfd2"
health_mark <- "b9efc02f3249860480a9999bdb5d0c6809fb0709798f9da3c41b6a3f4821879e"
health_pin <- "6f499addea584c74ff928a1710ac6648b3312b7ad1f6ae4de4a5f7305e9e719b"
stopifnot(d2i_hex(release),identical(signature(release_files),release),identical(signature(pilot_files),r2b),
          identical(hashes(helpers),c("dcd4b023ed1c58bd2219248ab68eba0ba290c67c5593c573cc86c4c1c0221664",
                                      "92d651bb87884a434b2ac7b7d71fcd8e00a07e47b09731a41825f775c03a05af")))
verify_site <- function() {
  stopifnot(identical(lines(pilot("health.complete"),health_mark),c("COMPLETE",identity_gate,r2b,pilot_pin,health_pin)))
  plan <- rds(pilot("plan.rds"),pilot_pin)
  prior <- plan$lineage$identity
  stopifnot(identical(plan$lineage,list(identity_gate=identity_gate,identity=prior,release=r2b,
                                        files=setNames(hashes(pilot_files),pilot_files))),
            identical(prior$release,"cc6e66d93330b4156540f55ec5a39526a2eed0f3877abd8690f1a7124a65224c"),
            identical(prior$freeze,"0a17cc87b3606fec42ece900439d503f19f7c0f3b5e132d0c1854aca52ca7324"),
            all(setdiff(src,pilot_files) %in% names(prior$files)))
  check(out("identity","identity.pass"),identity_gate)
  check(out("manifest.tsv"),prior$freeze)
  check(KD2$gate,prior$gate)
  kn_run2_assert_guard()
  for (pins in list(prior$files,prior$evidence)) stopifnot(identical(hashes(names(pins)),unname(pins)))
  kn_run2_assert_guard()
  stopifnot(identical(prior$sif,Sys.getenv("KN_SIF_SHA256")),as.character(packageVersion("TMB"))=="1.9.19",
            identical(vapply(libs,function(p) kn_d2_build_sha256(file.path(p,"karst")),""),prior$builds),
            identical(kn_d2_build_sha256(),"8601093a7841bcf1dfe67d94de9500667df22014e296f6bb12f10136dca0e971"),
            identical(normalizePath(system.file(package="karst")),file.path(lib,"karst")),
            identical(normalizePath(getLoadedDLLs()[["karst"]][["path"]]),file.path(lib,"karst/libs/karst.so")))
  check(file.path(lib,"karst/libs/karst.so"),"259509b033f138091fc28878d6f21ef4f5c6c7286530de542067c4cdb6552d9a")
  plan$rows
}

# Same pairing as kn_d2d_pilot_paired_health.R. A control has no contrast.
derive <- function(x) {
  stopifnot(identical(wire_sha(x),health_pin),identical(x$index,as.character(1:372)),
            !anyDuplicated(x$row_id),all(kn_run2_id_ok(x$row_id)),d2i_hex(x$sha256),!anyDuplicated(x$sha256),
            length(unique(x$dataset_id))==12L,all(table(unique(x[c("dataset_id","rate_id")])$rate_id)==3L),
            all(x$physical_calls=="1"),all(x$status=="ok"),all(x$source_status=="ok"),
            all(x$convergence %in% c("0","1")),sum(x$convergence=="1")==41L)
  keys <- c("dataset_id","arm","start","rate_id")
  key <- function(z) do.call(paste,c(z[keys],sep="|"))
  ctl <- x$experiment=="Control"
  a <- x$experiment=="Adaptive"; o <- x$experiment=="Oracle"
  j <- which(ctl)[match(key(x),key(x[ctl,]))]
  stopifnot(sum(a)==99L,sum(o)==240L,sum(ctl)==33L,!anyNA(x[keys]),
            !anyDuplicated(key(x[ctl,])),all(x$setting[ctl]=="control"),
            !anyDuplicated(x[!ctl,c(keys,"experiment","setting")]),!anyNA(j),
            length(unique(j[a]))==33L,all(table(j[a])==3L),
            length(unique(j[o]))==24L,all(table(j[o])==10L),all(x$arm[o]!="default"))
  d2d_match(x,x[j,],keys)
  x$control_id <- ifelse(ctl,NA_character_,x$row_id[j])
  x$ref_code <- ifelse(ctl,NA_character_,x$convergence[j])
  warn <- x$convergence=="1"
  x$unknown <- warn & as.numeric(x$min_eigen)>=.002 & as.numeric(x$projected_gradient)<=.05
  x$new <- !ctl & warn & x$ref_code=="0"
  stopifnot(sum(x$unknown)==3L,sum(x$new)==22L)
  x$case <- match(seq_len(nrow(x)),which(x$unknown | x$new))
  key <- paste("karst_next","OL1d","starts",x$dataset_id,x$arm,sep="|")
  x$probe_seed <- vapply(key,km_seed,integer(1),USE.NAMES=FALSE)
  d2d_dev(x)
}
# The authenticated plan, health table and separate receipt must all agree.
record <- function(i,load=TRUE) {
  kn_run2_assert_guard()
  r <- y[i,]
  f <- if (r$experiment=="Control") out("screens",paste0(r$row_id,"__screen.rds")) else
    out("fits",paste0(r$row_id,".rds"))
  side <- paste0(f,".sha256")
  check(side,wire_sha(x$sha256[i]))
  if (!load) return(check(f,x$sha256[i]))
  a <- rds(f,x$sha256[i])
  d2i_same(d2i_key_table(a$row),d2i_key_table(r),"pilot key")
  stopifnot(identical(a$plan_sha256,pilot_pin),identical(a$calls,1L),identical(a$status,"ok"),
            identical(a$result$status,"ok"),!is.null(a$result$state$fit))
  d2d_match(d2p_health(a),x[i,],c("row_id","status","physical_calls","job","memory","warnings","convergence"))
  a$result$state$fit
}
validate_tables <- function(headers,relative,cases,x) {
  d2d_match(headers,x,names(x))
  d2d_match(relative,x[x$experiment!="Control",],names(x))
  d2d_match(cases,x[!is.na(x$case),],names(x))
  stopifnot(identical(names(cases),names(x)),
            all(c("reason","port_message","port_code","stage_native","native_joint_diff","native_obj_diff",
                  "posterior_gap","native_grad","native_eig","history_native") %in% names(headers)),
            all(c("all_n","all_max_abs","all_max_sd","all_rmse","obs_n","maj_n") %in% names(relative)))
}
annotate <- function(meta,detail) {
  stopifnot(is.data.frame(detail),!any(names(detail) %in% names(meta)),nrow(detail)==nrow(meta),
            !any(vapply(detail,function(v) is.list(v) || !is.null(dim(v)),TRUE)))
  d2d_dev(cbind(meta,detail))
}
prepare <- function() {
  h <- rel <- vector("list",nrow(x))
  kn_run2_assert_guard()
  for (j in which(x$experiment=="Control")) {
    f0 <- record(j)
    h[[j]] <- annotate(x[j,],dw_header(f0))
    kn_run2_assert_guard()
    for (i in which(x$control_id==x$row_id[j])) {
      f1 <- record(i)
      h[[i]] <- annotate(x[i,],dw_header(f1))
      rel[[i]] <- annotate(x[i,],dw_relative(f0,f1))
    }
  }
  headers <- do.call(rbind,h)
  relative <- do.call(rbind,rel)
  cases <- x[!is.na(x$case),]
  validate_tables(headers,relative,cases,x)
  stopifnot(dir.create(dest()),dir.create(dest("probes")))
  pins <- c(publish(headers,dest("headers.tsv")),publish(relative,dest("relative.tsv")),
            publish(cases,dest("cases.tsv")))
  mark <- publish(c("PLAN",release,health_mark,nrow(cases),pins),dest("plan.complete"))
  cat("Warnings plan cases",nrow(cases),"SHA-256",mark,"\n")
}

probe_path <- function(i) dest("probes",paste0(cases$row_id[i],"__warn.tsv"))
probe_mark <- function(i,h) c("COMPLETE",release,pin,i,cases$row_id[i],h)
validate_probe <- function(p,i) {
  stopifnot(nrow(p)==42L,all(c("kind","qualified","delta_L","all_n","obs_n","maj_n") %in% names(p)),
            identical(p$test,rep(c("inner","outer"),c(40,2))),
            identical(as.character(p$attempt),as.character(c(1:40,1:2))),
            identical(p$kind[c(1,2,41,42)],c("stored","init","warm","initial")),
            all(as.character(p$qualified) %in% c("TRUE","FALSE")))
  d2d_match(p,cases[rep(i,42L),],names(cases))
  invisible(TRUE)
}
read_probe <- function(i) {
  f <- probe_path(i)
  h <- sha(f)
  check(paste0(f,".sha256"),wire_sha(probe_mark(i,h)))
  p <- tab(f,h)
  validate_probe(p,i)
  p
}
execute <- function(i) {
  f <- probe_path(i)
  side <- paste0(f,".sha256")
  if (file.exists(f) || file.exists(side)) {
    read_probe(i)
  } else {
    t0 <- proc.time()[["elapsed"]]
    r <- cases[i,]
    details <- dw_probe(record(as.integer(r$index)),as.integer(r$probe_seed))
    details$probe_job <- Sys.getenv("SLURM_JOB_ID")
    details$probe_tier <- tail(argv,1)
    details$probe_seconds <- proc.time()[["elapsed"]]-t0
    details$probe_peak_mb <- kn_run2_peak_memory_mb()
    p <- annotate(r[rep(1,nrow(details)),],details)
    validate_probe(p,i)
    h <- publish(p,f)
    publish(probe_mark(i,h),side)
    read_probe(i)
  }
  cat("Verified warning case",i,"receipt SHA-256",sha(side),"\n")
}
receipts_for <- function(probes) {
  stopifnot(nrow(probes)==42L*n,identical(as.character(probes$case),rep(as.character(seq_len(n)),each=42)))
  rows <- lapply(seq_len(n),function(i) {
    p <- probes[probes$case==i,]
    validate_probe(p,i)
    h <- wire_sha(p)
    data.frame(payload_sha256=h,receipt_sha256=wire_sha(probe_mark(i,h)))
  })
  receipts <- annotate(cases,do.call(rbind,rows))
  stopifnot(identical(receipts$receipt_sha256[1],smoke))
  receipts
}
collect <- function() {
  kn_run2_assert_guard()
  for (i in seq_len(nrow(x))) record(i,load=FALSE)
  files <- probe_path(seq_len(n))
  stopifnot(setequal(list.files(dest("probes"),all.files=TRUE,no..=TRUE,full.names=TRUE),c(files,paste0(files,".sha256"))))
  kn_run2_assert_guard()
  probes <- do.call(rbind,lapply(seq_len(n),read_probe))
  receipts <- receipts_for(probes)
  stopifnot(identical(hashes(files),receipts$payload_sha256),
            identical(hashes(paste0(files,".sha256")),receipts$receipt_sha256))
  hashes_out <- c(publish(receipts,dest("receipts.tsv")),publish(probes,dest("probes.tsv")))
  mark <- publish(c("COMPLETE",release,pin,n,smoke,hashes_out),dest("probe.complete"))
  cat("Verified cases",n,"tests",nrow(probes),"completion SHA-256",mark,"\n")
}
report <- function() {
  mark <- lines(dest("probe.complete"),argv[[6]])
  stopifnot(length(mark)==7L,identical(mark[1:5],c("COMPLETE",release,pin,n,smoke)))
  receipts <- tab(dest("receipts.tsv"),mark[6])
  probes <- tab(dest("probes.tsv"),mark[7])
  d2i_same(receipts,receipts_for(probes),"case receipts")
  typed <- function(d) {
    keep <- c("row_id","dataset_id","control_id","job","probe_job","sha256","reason","port_message","recheck")
    for (k in setdiff(names(d),keep)) d[[k]] <- type.convert(d[[k]],as.is=TRUE)
    d2d_dev(d)
  }
  kn_run2_assert_guard()
  dw_summary(typed(headers),typed(relative),typed(cases),typed(probes))
  kn_run2_assert_guard()
}
if (!reading) {
  y <- verify_site()
  x <- derive(tab(pilot("health.tsv"),health_pin))
  d2d_match(x,y,c("split","index","row_id","dataset_id","arm","start","rate_id","experiment","setting",
                  "source_status","mode_task","seed"))
  stopifnot(all(y$pilot),all(y$trial=="iso"),all(tolower(y$dataset_id) %in% .ksg_lookup()$dev_ids),
            all(y$control_id==ifelse(x$experiment=="Control",x$row_id,x$control_id)),
            !file.exists(dest("probe.complete")))
}
if (mode=="plan") {
  prepare()
  quit(save="no",status=0)
}
pin <- argv[[3]]
n <- as.integer(argv[[4]])
pm <- lines(dest("plan.complete"),pin)
stopifnot(n %in% 22:25,identical(as.character(n),argv[[4]]),length(pm)==7L,
          identical(pm[1:4],c("PLAN",release,health_mark,n)))
headers <- tab(dest("headers.tsv"),pm[5])
relative <- tab(dest("relative.tsv"),pm[6])
cases <- tab(dest("cases.tsv"),pm[7])
if (reading) x <- derive(headers[seq_len(match("sha256",names(headers)))])
validate_tables(headers,relative,cases,x)
stopifnot(nrow(cases)==n)
if (mode!="smoke") {
  smoke <- argv[[5]]
  stopifnot(d2i_hex(smoke))
  if (!reading) {
    check(paste0(probe_path(1),".sha256"),smoke)
    invisible(read_probe(1))
  }
}
if (run) {
  stopifnot(task %in% (if (mode=="smoke") 1L else 2:n),tail(argv,1) %in% c("32G","128G","256G","512G","1000G"))
  execute(task)
} else if (reading) report() else collect()
