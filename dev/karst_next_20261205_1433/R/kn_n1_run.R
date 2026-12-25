# N1. Frozen pilot only. Add-only, content-pinned execution and transport.
source("R/kn_boot_guard.R")
argv <- commandArgs(TRUE)
mode <- argv[[1]]
release <- argv[[2]]
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
run <- mode %in% c("smoke","anchor","remaining")
reading <- mode=="read"
if (reading) stopifnot(length(argv)==7L,identical(getwd(),KN_STUDY),
                       basename(KN_STUDY)=="karst_next_20261205_1433") else
stopifnot(mode %in% c("plan","smoke","anchor","review","remaining","collect"),
          length(argv)==switch(mode,plan=2L,smoke=4L,anchor=5L,review=4L,remaining=6L,collect=5L),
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
release_files <- c("R/kn_n1_solver.R","R/kn_n1_run.R","hpc/n1.sh")
w2_files <- c("R/kn_d2d_warn_math.R","R/kn_d2d_warn.R","hpc/d2d_warn.sh","R/kn_d2d_warn_engine.R")
pilot_files <- c("R/kn_d2d_pilot_lib.R","R/kn_d2d_pilot.R","R/tests/test_kn_d2d_pilot.R","hpc/d2d_pilot.sh")
for (f in src) source(f)
if (!reading) for (f in c(helpers,w2_files[1])) source(f)
source(release_files[1])
if (reading) source("R/kn_n1_summary.R")
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())

out <- function(...) file.path(KN_OUT,"run2","ol1d_20261214",...)
pilot <- function(...) out("pilot_initial",...)
dest <- function(...) if (reading) file.path(KN_STUDY,"results_hpc/ol1d/ol1d_20261214/n1_r1",...) else
  out("n1_r1",...)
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
publish <- function(a,f,binary=FALSE) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  dir <- dirname(f)
  stopifnot(dir %in% c(dest(),dest("runs")),identical(normalizePath(dir,mustWork=TRUE),dir))
  if(binary) {
    stopifnot(is.list(a))
    a <- d2d_dev(a)
  } else if (is.data.frame(a)) {
    a <- d2d_dev(a)
    stopifnot("split" %in% names(a),nrow(a)>0L,!any(grepl("[\t\r\n]",names(a))),
              !any(vapply(a,function(x) any(grepl("[\t\r\n]",as.character(x))),TRUE)))
  } else stopifnot(is.character(a),!anyNA(a),!any(grepl("[\t\r\n]",a)))
  lock <- paste0(f,".writing")
  tmp <- paste0(f,".partial")
  stopifnot(!any(file.exists(c(f,tmp))),!any(nzchar(Sys.readlink(c(f,tmp)),keepNA=TRUE),na.rm=TRUE),
            dir.create(lock,showWarnings=FALSE),!file.exists(f))
  if(binary) saveRDS(a,tmp,version=3,compress=TRUE) else writeLines(wire(a),tmp)
  stopifnot(!file.exists(f),file.rename(tmp,f),unlink(lock,recursive=TRUE)==0L)
  sha(f)
}

# The health receipt pins both the exact plan and each physical pilot record.
identity_gate <- "6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9"
r2b <- "84a5c06b17d196836e1a1bf00b953f35312f96707104ad9d6e2c8f2088c2eff8"
pilot_pin <- "ad0f1e739d55f53d073c5a3f04beb2829ed66c09c2c3b0374172ea5d9c48cfd2"
health_mark <- "b9efc02f3249860480a9999bdb5d0c6809fb0709798f9da3c41b6a3f4821879e"
health_pin <- "6f499addea584c74ff928a1710ac6648b3312b7ad1f6ae4de4a5f7305e9e719b"
stopifnot(identical(signature(w2_files),"048bb61ddebbd752a4938d92dd2d149eb658083f3fd63aaf75766a71804f456a"),
          d2i_hex(release),identical(signature(release_files),release),identical(signature(pilot_files),r2b),
          identical(hashes(helpers),c("dcd4b023ed1c58bd2219248ab68eba0ba290c67c5593c573cc86c4c1c0221664",
                                      "92d651bb87884a434b2ac7b7d71fcd8e00a07e47b09731a41825f775c03a05af")))
verify_site <- function() {
  stopifnot(identical(lines(pilot("health.complete"),health_mark),c("COMPLETE",identity_gate,r2b,pilot_pin,health_pin)))
  check(out("warnings","probe.complete"),"2475dcaa2c7ba1298a0597c496645f6ffa9fbb9cbdd8e1d7f4b7b8c2a50f7264")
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

# The original order is the primary key. Use the seven specified identities first.
schedule <- function(x) {
  a <- c(21L,270L,268L,339L,301L,138L,294L)
  j <- match(x$control_id[a],x$row_id)
  stopifnot(!anyNA(j),!anyDuplicated(j),all(x$new[a]),
            identical(x$setting[a],c("B2","C1","D2","B1","B1","A4","D2")),
            all(x$experiment[j]=="Control"),all(x$convergence[j]=="0"))
  d2d_match(x[a,],x[j,],c("dataset_id","rate_id","arm","start","probe_seed"))
  k <- c(a,j,setdiff(seq_len(nrow(x)),c(a,j)))
  stopifnot(length(k)==372L,!anyDuplicated(k))
  z <- x[k,]
  z$unit <- seq_len(nrow(z))
  z$anchor <- z$unit<=14L
  d2d_dev(z)
}
if(!reading) {
  y <- verify_site()
  x <- derive(tab(pilot("health.tsv"),health_pin))
  d2d_match(x,y,c("split","index","row_id","dataset_id","arm","start","rate_id","experiment","setting",
                  "source_status","mode_task","seed"))
  stopifnot(all(y$pilot),all(y$trial=="iso"),all(tolower(y$dataset_id) %in% .ksg_lookup()$dev_ids),
            all(y$control_id==ifelse(x$experiment=="Control",x$row_id,x$control_id)),
            !file.exists(dest("all.complete")))
  z <- schedule(x)
}
if (mode=="plan") {
  kn_run2_assert_guard()
  for(i in seq_len(nrow(x))) record(i,load=FALSE)
  stopifnot(dir.create(dest()),dir.create(dest("runs")))
  hp <- publish(z,dest("schedule.tsv"))
  receipt <- publish(c("PLAN",release,health_mark,pilot_pin,"372","14",hp),dest("plan.complete"))
  cat("Verified N1 plan 14 / 372",receipt,"\n")
  quit(save="no",status=0)
}
pin <- argv[[3]]
pm <- lines(dest("plan.complete"),pin)
stopifnot(length(pm)==7L,identical(pm[1:6],c("PLAN",release,health_mark,pilot_pin,"372","14")))
planned <- tab(dest("schedule.tsv"),pm[7])
if(reading) {
  x <- derive(planned[order(as.integer(planned$index)),seq_len(match("sha256",names(planned))),drop=FALSE])
  z <- schedule(x)
}
stopifnot(identical(wire(planned),wire(z)))
jobfile <- function(i,ext) dest("runs",paste0(planned$row_id[i],ext))
paths <- c(".rds",".trace.rds",".complete")
# The manifest signs the source identities, remote trace and a semantic hash of the summary.
sig <- function(d) digest(d,algo="sha256",serializeVersion=2)
mark <- function(i,h,q,s) c("N1",release,pin,as.character(i),planned$row_id[i],planned$sha256[i],h,q,s)
validate <- function(a,i) {
  kn_run2_assert_guard()
  stopifnot(identical(names(a),c("meta","job","tier","elapsed","cpu","peak_mb","tables")),
    is.data.frame(a$meta),nrow(a$meta)==1L,identical(names(planned),names(a$meta)),
    length(a$job)==1L,grepl("^[0-9]+$",a$job),a$tier %in% c("32G","128G","256G","512G","1000G"),
    all(is.finite(c(a$elapsed,a$cpu,a$peak_mb))),a$elapsed>=0,a$cpu>=0,a$peak_mb>0,
    identical(names(a$tables),c("history","fixed","paths","choices","contrasts","uncertainty","work","competitors")))
  d2d_match(a$meta,planned[i,],names(planned))
  for(v in a$tables) stopifnot(is.data.frame(v),!anyDuplicated(names(v)),
       !any(names(v)%in%c("split","row_id","dataset_id","index")),
       all(vapply(v,function(col)is.atomic(col)&&is.null(dim(col))&&!is.raw(col),TRUE)))
  n1_check(a$tables,i<=14)
  invisible(TRUE)
}
get_unit <- function(i) {
  kn_run2_assert_guard()
  f <- jobfile(i,paths)
  h <- sha(f[1]); q <- sha(f[2])
  a <- rds(f[1],h)
  validate(a,i)
  s <- sig(a)
  check(f[3],wire_sha(mark(i,h,q,s)))
  list(payload=a,receipt=c(h,q,s,sha(f[3])))
}
if(mode!="smoke") {
  smoke <- argv[[4]]
  stopifnot(d2i_hex(smoke))
  if(!reading) check(jobfile(1L,paths[3]),smoke)
}
if(mode %in% c("remaining","collect","read")) {
  review <- argv[[5]]
  stopifnot(d2i_hex(review))
  check(dest("anchor.complete"),review)
}
if(run) {
  tier <- tail(argv,1)
  stopifnot(task %in% switch(mode,smoke=1L,anchor=2:14,remaining=15:372),
            tier %in% c("32G","128G","256G","512G","1000G"))
  f <- jobfile(task,paths)
  stopifnot(!any(file.exists(f)))
  k <- planned[task,]
  started <- proc.time()
  idx <- as.integer(k$index)
  fit <- record(idx)
  kn_run2_assert_guard()
  if(k$experiment!="Control") {
    ctrl <- record(match(k$control_id,x$row_id))
    invisible(dw_relative(ctrl,fit))
    stopifnot(identical(ctrl$data,fit$data),identical(ctrl$settings$initial_prior_override,fit$settings$initial_prior_override))
  }
  set.seed(as.integer(k$seed))
  value <- n1_run(fit,as.integer(k$probe_seed),task<=14L,idx)
  kn_run2_assert_guard()
  used <- proc.time()-started
  stopifnot(identical(names(value),c("tables","trace")),length(value$trace)>0L)
  a <- d2d_dev(list(meta=k,job=Sys.getenv("SLURM_JOB_ID"),tier=tier,
    elapsed=unname(used[3]),cpu=sum(used[1:2]),peak_mb=kn_run2_peak_memory_mb(),tables=value$tables))
  validate(a,task)
  q <- publish(list(meta=k,release=release,pin=pin,trace=value$trace),f[2],TRUE)
  h <- publish(a,f[1],TRUE)
  s <- sig(rds(f[1],h))
  rc <- publish(mark(task,h,q,s),f[3])
  stopifnot(identical(get_unit(task)$receipt[4],rc))
  cat("Verified N1 task",task,"index",idx,"receipt",rc,"elapsed",a$elapsed,"cpu",a$cpu,"peak",a$peak_mb,"\n")
  quit(save="no",status=0)
}
verify_pack <- function(rows,n) {
  kn_run2_assert_guard()
  stopifnot(length(rows)==n,identical(rows[[1]]$receipt[4],smoke))
  for(i in seq_len(n)) {
    t <- rows[[i]]
    validate(t$payload,i)
    stopifnot(identical(names(t),c("payload","receipt")),length(t$receipt)==4L,d2i_hex(t$receipt),
              identical(sig(t$payload),t$receipt[3]),
              identical(t$receipt[4],wire_sha(mark(i,t$receipt[1],t$receipt[2],t$receipt[3]))))
  }
  stopifnot(!anyDuplicated(vapply(rows,function(t)t$receipt[1],"")))
  invisible(TRUE)
}
packmark <- function(tag,h) c("COMPLETE",release,pin,smoke,tag,if(tag=="all")review else "first",h)
open_pack <- function(tag,key) {
  m <- lines(dest(paste0(tag,".complete")),key)
  stopifnot(identical(m,packmark(tag,m[7L])))
  rows <- rds(dest(paste0(tag,".rds")),m[7L])
  verify_pack(rows,if(tag=="all")372L else 14L)
  rows
}
if(reading) {
  scope <- argv[[6]]
  stopifnot(scope %in% c("anchor","all"))
  anchor <- open_pack("anchor",review)
  if(scope=="all") {
    pack <- open_pack("all",argv[[7]])
    stopifnot(identical(anchor,pack[1:14]))
  } else {
    stopifnot(identical(argv[[7]],review))
    pack <- anchor
  }
  kn_run2_assert_guard()
  n1_summary(lapply(pack,function(t)t$payload),scope)
  kn_run2_assert_guard()
} else {
  tag <- if(mode=="review") "anchor" else "all"
  n <- if(tag=="anchor")14L else 372L
  kn_run2_assert_guard()
  for(i in seq_len(nrow(x))) record(i,load=FALSE)
  actual <- list.files(dest("runs"),all.files=TRUE,no..=TRUE,full.names=TRUE)
  stopifnot(setequal(actual,unlist(lapply(paths,function(ext)jobfile(seq_len(n),ext)))))
  kn_run2_assert_guard()
  rows <- lapply(seq_len(n),get_unit)
  verify_pack(rows,n)
  if(tag=="all") stopifnot(identical(open_pack("anchor",review),rows[1:14]))
  h <- publish(rows,dest(paste0(tag,".rds")),TRUE)
  k <- publish(packmark(tag,h),dest(paste0(tag,".complete")))
  invisible(open_pack(tag,k))
  cat("N1 verified",n,"units and source receipts",tag,"SHA-256",k,"\n")
}
