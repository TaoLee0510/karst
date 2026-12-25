# O-L1d R1. Generated records only. No installed karst or study input used.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_measures.R")
source("R/kn_d2_lib.R")
source("R/kn_d2c_lib.R")
source("R/kn_d2b_oracle.R")
source("R/kn_l1dec_lib.R")
source("R/kn_e2_fit.R")
source("R/kn_e2_lib.R")
source("R/kn_d2d_index.R")
source("R/kn_d2d_sources.R")
# Isolate the guard itself on a fresh, generated four-table lookup.
fixture <- tempfile("d2d_test_")
dir.create(fixture)
for (e in .KSG_TABLES) {
  d <- data.frame(split=c("development","dummy"),id=c("fixture","fixture_forbidden"))
  names(d)[2] <- e[["id"]]
  write.table(d,file.path(fixture,e[["file"]]),sep="\t",row.names=FALSE,quote=FALSE)
}
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=c(KN_ALLOWED,fixture),strict=TRUE)
kn_split_guard_start(tables_dir=fixture)
stopifnot(kn_split_guard_active())
reject <- function(expr) stopifnot(inherits(try(force(expr),silent=TRUE),"try-error"))
# The outer frame may itself be a development table or an ordinary prediction.
# Neither shape supports a list column, even with only development children.
flat <- data.frame(karyotype="x",fitness=1)
guarded <- kn_dev_rows(data.frame(split="development",dataset_id="fixture"))
nested <- list(prediction=flat,extra=list(design=guarded,options=list(NULL,"x")))
stopifnot(identical(d2d_dev(nested),nested),identical(d2d_dev(flat),flat))
for (outer in list(flat,guarded)) for (child in list(data.frame(split="dummy"),guarded)) {
  outer$payload <- I(list(child))
  reject(d2d_dev(outer))
  reject(d2d_dev(list(prediction=outer)))
}
reject(d2d_dev(list(extra=list(design=data.frame(split="dummy")))))
cat("PASS list-column rejection with and without outer split, ordinary list recursion and retained flat tables.\n")
generate <- function(counts,iso) {
  n <- sum(counts)
  ids <- seq_len(n)
  rate <- rep(d2d_rates,counts)
  pool <- if (iso) 1:30 else c(1:15,31:90)
  base <- pool[(ids-1L)%%length(pool)+1L]
  if (iso) base[rate!="r1"] <- rep(1:23,length.out=sum(rate!="r1"))
  gen <- rep(c("abm_karst","abm_alfak"),length.out=n)
  cond <- if (iso) rep(c("MD-G0p8-iso-x2","MD-G0p8-iso-x1p3","MD-J3P4g-iso-x2","MD-J3P4g-iso-x1p3"),length.out=n) else
          rep(c("N-flat","G-w0p8"),length.out=n)
  ls <- sprintf("%s__S%d",cond,base)
  pop <- paste(gen,ls,rate,sep="__")
  dd <- paste0("design",ids)
  data.frame(dataset_id=paste(pop,dd,sep="__"),population_id=pop,base_seed=base,
             condition_id=cond,set="fixture",rate_id=rate,generator=gen,design_id=dd,split="development",
             cutoff_day=30+rep(c(11,26,70),length.out=n),interval_days=rep(c(11,26,70),length.out=n),
             t0=30L,n_tp=2L,landscape_id=ls,block_id=1+(base-1)%/%15)
}
a <- generate(c(198,162,180,0,360),TRUE)
n <- generate(c(234,225,198,243,360),FALSE)
ds <- kn_dev_rows(rbind(a,n))
pops <- unique(ds[c("population_id","base_seed","condition_id","set","rate_id","generator","split","t0","landscape_id","block_id")])
pops$task <- pops$pop_seed <- seq_len(nrow(pops))
pops$beta <- unname(KR2$beta_levels[pops$rate_id])
ds$population_task <- match(ds$population_id,pops$population_id)
ds$landscape_id <- ds$block_id <- NULL
x <- d2d_design(ds,pops)
stopifnot(identical(d2d_folds(x),d2d_folds(x[nrow(x):1,])))
bad <- x
bad$base_seed[1] <- 9999L
reject(d2d_folds(bad))
reject(d2d_design(ds[-1,],pops))
bad <- pops
bad$beta[1] <- 0
reject(d2d_design(ds,bad))
# Exercise all frame strata, exactly 438 main active and 176 r1 active.
x$frame_class <- "null"
for (k in 1:2) {
  i <- which(x$trial=="iso" & (x$rate_id=="r1")== (k==2L))
  i <- i[order(x$interval_days[i],x$dataset_id[i],method="radix")]
  vals <- rep(d2d_class,if (k==1L) c(102,146,96,196) else c(184,60,40,76))
  # Spread the four labels over rates by round-robin ordering.
  by_rate <- split(i,x$rate_id[i])
  order_in_rate <- unlist(lapply(by_rate,seq_along),use.names=FALSE)
  i <- unlist(by_rate,use.names=FALSE)[order(order_in_rate)]
  x$frame_class[i] <- vals
}
x$n_wide <- c(0L,1L,1L,2L,0L)[match(x$frame_class,c(d2d_class,"null"))]
x$reference_wide <- x$frame_class %in% c("B","C")
x <- d2d_allocate(x)
x2 <- d2d_allocate(x[nrow(x):1,])
for (k in c("pilot","identity_case","mode_case")) stopifnot(identical(x[[k]],rev(x2[[k]])))
bad <- x; bad$reference_wide[match("A-empty",x$frame_class)] <- TRUE
reject(d2d_allocate(bad))
# Exhaustive comparison, including a tied best triple that excludes the first ID.
set.seed(kn_run2_seed("OL1d|synthetic|triples"))
for (j in 1:40) {
  i <- sample(which(x$n_wide>0),12)
  y <- x[i,]
  y <- y[order(y$dataset_id,method="radix"),]
  cmb <- combn(12,3)
  score <- apply(cmb,2,function(i)
    length(unique(y$generator[i]))+length(unique(y$effect[i]))+length(unique(y$reference_wide[i])))
  stopifnot(identical(d2d_triple(y),y$dataset_id[cmb[,which.max(score)]]))
}
s <- d2d_controls(x)
s$source_status <- rep(c("ok","error","missing"),length.out=nrow(s))
t <- d2d_expand(x,s)
stopifnot(nrow(t$logical)==36000L,nrow(t$modes)==2340L,nrow(t$identity)==57L,
          all(t$screens$source_status==s$source_status),!any(names(t$screens) %in% c("n_wide","truth_valid","effect")),
          sum(t$logical$action=="alias")==5720L,sum(t$logical$action=="fit")==25780L,
          sum(t$logical$action=="screen_required")==4500L,all(t$logical$seed==kn_run2_seed(t$logical$seed_key)),
          all(t$logical$arm[t$logical$rate_id=="r1"]=="both"),
          all(t$logical$beta_fit[t$logical$arm=="default"]==5e-5),
          !any(t$logical$start=="B7b" & t$logical$arm=="default"),
          identical(t$modes$start_seed,kn_run2_seed(t$modes$start_key)))
cat("PASS synthetic design, stratification, 90 bases, pilot triples, 57 identity, 5517 screens, 36000 logical, 2340 modes.\n")

z <- s[x$trial[s$chunk]=="iso" & s$arm!="default",]
b <- d2d_project(z,ifelse(z$start=="plain","O-L1b","O-L1b+B7b"))
m <- d2d_project(z,ifelse(z$start=="plain","O-L1c","O-L1c+B7b"))
old <- rbind(z,b)
old$status <- rep(c("ok","error"),length.out=nrow(old))
old$fit_code_hash <- old$fit_library_hash <- old$input_truth_sha256 <- old$fit_frame_sha256 <- "digest"
old$input_fit_sha256 <- paste0("fit_",old$row_id)
old$l1b_frame_sha256 <- old$l1b_n_wide <- old$l1b_reference_wide <- old$acts_O_L1b <- NA
old$truth_valid <- old$truth_valid_object <- TRUE
m$frame_group <- substr(x$frame_class[m$chunk],1,1)
m$reference <- "ref"
m$reference_wide <- x$reference_wide[m$chunk]
m$n_wide <- x$n_wide[m$chunk]
m$n_effective <- m$n_wide-m$reference_wide
m$acts <- m$n_effective>0
m$old_sha256 <- m$effective_sha256 <- m$b7_sha256 <- m$dataset_sha256 <- m$population_sha256 <- m$nodes_sha256 <- "sha"
old$code <- m$code <- "fixture"
m$control_id <- z$row_id
m$old_id <- b$row_id
m$source_fit_id <- ifelse(m$frame_group=="C",m$row_id,ifelse(m$frame_group=="A",b$row_id,z$row_id))
i <- match(m$source_fit_id,old$row_id)
m$source_variant <- ifelse(is.na(i),m$variant,old$variant[i])
m$source_seed <- kn_run2_seed(kn_run2_fit_seed_key(m$dataset_id,"karst",m$source_variant))
m$source_sha256 <- old$input_fit_sha256[i]
m$source_status <- old$status[i]
health <- data.frame(row_id=m$row_id[is.na(i)],status="ok",sha256="unique")
archive <- function(mapping=m) d2d_archive(x,s,old,mapping,health,list(c=list(combined="fixture")))
stopifnot(nrow(archive()$mapping)==1800L)
for (field in c("source_fit_id","source_seed","control_id","old_id","row_id","source_status","source_sha256")) {
  bad <- m
  bad[[field]][which(!is.na(i))[1L]] <- "altered"
  reject(archive(bad))
}
cat("PASS 3600 historical keys and corrupt alias, status, digest, source, seed, control and key rejection.\n")

r <- x[1,]
r$beta_fit <- r$beta_own
r$dataset_task <- 2L
r$train_days <- paste(r$t0,r$cutoff_day,sep=";")
r$depth <- r$depth_max <- 30L
days <- c(r$t0,r$cutoff_day)
cnt <- matrix(c(10,20,15,15),nrow=2,dimnames=list(c("2.1","2.2"),as.character(days-days[1L])))
f <- rep(d2d_sha("synthetic"),2L)
code <- digest::digest(paste(f,collapse=""),algo="sha256",serialize=FALSE)
ds1 <- list(row=r,days=days,days_rel=days-days[1L],counts=cnt,code_hash=code,dataset_id=r$dataset_id,
            t0=r$t0,cutoff_day=r$cutoff_day,depth=30L)
pop <- list(row=pops[pops$task==r$population_task,],code_hash=code,snapshots=setNames(rep(list(c(k=10)),2),as.character(days)),
            digests=data.frame(day=days,md5=digest::digest("k 10",algo="md5",serialize=FALSE)))
common <- kn_run2_info(`cmp:code_hash`=code,`cmp:code_file:a`=f[1],`cmp:code_file:b`=f[2],sif_sha256="image")
dl <- rbind(common,kn_run2_info(task_id=r$dataset_id,`cmp:population_code_hash`=code,
                                `cmp:population_content_md5`=digest::digest(pop$digests,algo="md5")))
pl <- rbind(common,kn_run2_info(task_id=r$population_id,seed=r$pop_seed))
check <- function(d=ds1,p=pop) d2d_stage1(d,p,r,dl,pl,"image")
stopifnot(identical(check()$ct$counts,cnt))
bad <- ds1; bad$row$split <- "dummy"; reject(check(bad))
bad <- pop; bad$row$split <- "dummy"; reject(check(p=bad))
bad <- pop; bad$snapshots[[1]] <- c(k=11); reject(check(p=bad))
bad <- ds1; bad$days_rel[1] <- 5; reject(check(bad))
bad <- ds1; bad$counts[1,1] <- 5; reject(check(bad))
bad <- ds1; bad$code_hash <- "altered"; reject(check(bad))
bad <- pop; bad$row$beta <- 0.1; reject(check(p=bad))
bad <- ds1; bad$row <- rbind(bad$row,bad$row); reject(check(bad))
d2d_split_record(as.list(r),KR2$id_fields)
bad <- as.list(r); bad$split <- "dummy"; reject(d2d_split_record(bad,KR2$id_fields))
a <- list(status="ok",domain=c("x","y"),convergence=0L,prediction=data.frame(karyotype=c("x","y"),fitness=c(NA_real_,2)))
d2d_noop(a,a)
bad <- a; bad$prediction$fitness[1] <- 0; reject(d2d_noop(a,bad))
bad <- a; bad$status <- "error"; reject(d2d_noop(a,bad))
stopifnot(kn_split_guard_active())
cat("PASS nested guard, stage 1 snapshots, times, counts, beta, code, no-op equality and tamper rejection.\n")

nodes <- data.frame(karyotype=rownames(cnt),distance=0L,count_t0=unname(cnt[,1]),count_t1=unname(cnt[,2]),
                    in_benchmark=TRUE,partner=FALSE,fitness=1,rate=0,multiplier=1,dominant=NA_integer_)
tr <- c(as.list(r),list(nodes=nodes,truth_valid=FALSE,component_class=NULL,patches_crossed=NA,
                        rate_level=r$rate_id,last_training_day=r$cutoff_day,node_seed_key=paste0("nodes|",r$dataset_id)))
d2d_truth(tr,r,ds1,nodes$karyotype)
bad <- tr; bad$nodes$count_t0[1] <- 0; reject(d2d_truth(bad,r,ds1,nodes$karyotype))
bad <- tr; bad$split <- "dummy"; reject(d2d_truth(bad,r,ds1,nodes$karyotype))
bad <- tr; bad$node_seed_key <- "bad"; reject(d2d_truth(bad,r,ds1,nodes$karyotype))
hash <- list(combined="code",runner="runner",method="method",library="library")
codes <- list(default=hash,B7b=hash,b=hash,c=hash)
id <- list(patches=setNames(rep("patch",length(KD2$patch_of)),unname(KD2$patch_of)),
           order_sha256="order",build_sha256="build",gate=list(gate_sha256="gate"))
dom <- list(labels=rownames(cnt),reference=1L)
for (variant in c("default","B7b",KD2B$variants,d2c_variants)) {
  y <- d2d_project(s[1,],variant)
  h <- c(dataset="dataset",nodes="nodes")
  a <- c(as.list(y),list(status="ok",fit_id=y$row_id,base_id=y$base_seed,rate_level=y$rate_id,
    beta_given=y$beta_fit,code_hash="code",runner_hash="runner",method_hash="method",library_hash="library",
    prediction_on="nodes",prediction=data.frame(karyotype=dom$labels,fitness=0,sd=0.1),domain=dom$labels,
    state=NULL,scored_fit=TRUE,truth_read=variant!="default",
    extra=list(fit_seed=y$seed,as_alfak_seed=kn_e2_subseed(y$seed_key,"as_alfak"),as_alfak_seed_arg=TRUE)))
  if (variant!="default") {
    a$extra$oracle <- list(domain=list(reference=dom$labels[[1L]]))
    a$extra$build_sha256 <- id$build_sha256
    a$extra$identity_gate <- id$gate
    a$extra$patch_order_sha256 <- id$order_sha256
    a$extra$patch_sha256 <- if (variant=="B7b") kn_d2_patch_sha256(variant,id) else
             sub("O-L1b",substr(variant,1,5),kn_d2b_patch_sha256(sub("O-L1c","O-L1b",variant),id))
    if (endsWith(variant,"B7b")) {
      a$extra$frame_sha256 <- "start"
      a$extra$oracle_frame_sha256 <- c(B7b="start")
    }
  }
  logrow <- kn_run2_info(truth_read=a$truth_read,method=a$method,arm=a$arm,variant=a$variant,seed_key=a$seed_key,row_id=a$row_id,status=a$status,
    `cmp:code_hash`="code",`cmp:runner_hash`="runner",`cmp:method_hash`="method",`cmp:library_hash`="library",
    beta_fit=a$beta_given,sif_sha256="image",`cmp:seed`=a$seed,`cmp:input_sha256:dataset`="dataset",`cmp:input_sha256:nodes`="nodes")
  verify <- function(z,log=logrow) d2d_fit(z,y,log,h,codes,id,"image",dom,"start")
  check_truth_access <- function(z) {
    bad <- z
    bad$truth_read <- !z$truth_read
    reject(verify(bad))
    badlog <- logrow
    ii <- badlog$item=="truth_read"
    badlog$value[ii] <- as.character(bad$truth_read)
    reject(verify(z,badlog))
    reject(verify(bad,badlog))
    reject(verify(z,logrow[!ii,]))
    reject(verify(z,rbind(logrow,logrow[ii,])))
    bad$truth_read <- NULL
    reject(verify(bad))
    bad["truth_read"] <- list(NULL)
    reject(verify(bad))
    bad$truth_read <- as.character(z$truth_read)
    reject(verify(bad))
  }
  verify(a)
  check_truth_access(a)
  for (nm in c("fit_id","rate_level","beta_given","base_id","method_hash","runner_hash","library_hash",
               "code_hash","prediction_on","status","seed","truth_read","scored_fit")) {
    bad <- a; bad[[nm]] <- NULL; reject(verify(bad))
    for (v in list(NULL,character(),NA,rep(a[[nm]],2L))) {
      bad <- a; bad[nm] <- list(v); reject(verify(bad))
    }
    reject(verify(c(a,a[nm])))
  }
  for (nm in c("as_alfak_seed","fit_seed")) {
    bad <- a; bad$extra[[nm]] <- NULL; reject(verify(bad))
    bad <- a; bad$extra[nm] <- list(NULL); reject(verify(bad))
    bad <- a; bad$extra <- c(a$extra,a$extra[nm]); reject(verify(bad))
  }
  bad <- a; bad$extra$as_alfak_seed_arg <- a$extra[["as_alfak_seed"]]
  bad$extra[["as_alfak_seed"]] <- NULL
  reject(verify(bad))
  bad <- a; bad$prediction_on_alias <- bad$prediction_on; bad[["prediction_on"]] <- NULL
  reject(verify(bad))
  for (nm in c("split","seed","seed_key","method","arm","variant","rate_level","code_hash","library_hash","method_hash","runner_hash")) {
    bad <- a; bad[[nm]] <- "bad"; reject(verify(bad))
  }
  if (endsWith(variant,"B7b")) {
    bad <- a; bad$extra$oracle_frame_sha256[["B7b"]] <- "bad"; reject(verify(bad))
  }
  a$status <- "error"; a[c("prediction","domain")] <- list(NULL,NULL)
  a$prediction_on <- "none"
  if (variant=="default") a["extra"] <- list(NULL)
  logrow$value[logrow$item=="status"] <- "error"
  verify(a)
  check_truth_access(a)
  bad <- a; bad$prediction_on <- "nodes"; reject(verify(bad))
  bad <- a; bad["fit_id"] <- list(NULL); reject(verify(bad))
}
cat("PASS truth node links and seed, six source variants with ok/error records, altered code, image lineage and frame hashes.\n")
stopifnot(kn_split_guard_active())
cat("PASS exact nonmissing scalar keys and seeds, duplicate and partial-name rejection, truth_read in both records on ok/error.\n")
