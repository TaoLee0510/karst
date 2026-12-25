# Synthetic only. Run once in each isolated Mac process in order base, oracle, l1r1.
source("R/kn_boot_guard.R")
argv <- commandArgs(TRUE)
role <- match.arg(argv[[1]],c("base","oracle","l1r1"))
lib <- switch(role,base="build/d2/lib_d2_base",oracle="build/d2/lib_d2_oracle",l1r1="build/d2d/lib_d2d_l1r1")
.libPaths(c(normalizePath(lib),.libPaths()))
library(karst,lib.loc=lib)
library(TMB)
source("R/kn_run2_truth_lib.R")
source("R/kn_e2_fit.R")
source("R/kn_d2_fit.R")
source("R/kn_d2_oracle.R")
source("R/kn_d2d_identity_lib.R")
# Installs its generated lookup and guard last. Also supplies the full synthetic design x, s.
source("R/tests/test_kn_d2d_preflight.R")
stopifnot(kn_split_guard_active(),normalizePath(system.file(package="karst"))==normalizePath(file.path(lib,"karst")))
builds <- c(base="81701abdecd77365fb44c7dcd0cb8a45daeba087403bf06149d5f45325990d96",
            oracle="fb7fc7f05abfcd8ea4e750c058130d1f60f31f59fafa2e62e81b8c775014dbbf",
            l1r1="dae5498b36cca6f8434ed6a222b76d20a597ea4159043c5834d35c83d514b37e")
stopifnot(identical(kn_d2_build_sha256(),builds[[role]]))
pin <- d2d_sha("synthetic")
for (k in c("domain_sha256","train_file_sha256","counts_sha256","nodes_sha256","dataset_sha256",
            "starts_file_sha256","b7_sha256","reference","n_states")) x[[k]] <- pin
s <- d2d_controls(x)
for (k in c("domain_sha256","train_file_sha256","counts_sha256","nodes_sha256","reference","n_states"))
  s[[k]] <- x[[k]][s$chunk]
for (k in c("starts_file_sha256","b7_sha256")) s[[k]] <- ifelse(s$start=="B7b",pin,NA_character_)
s$source_status <- "ok"; s$source_id <- s$row_id; s$source_variant <- s$variant; s$source_seed <- s$seed
s$source_code <- s$source_library <- s$source_sha256 <- s$source_run_sha256 <- pin
p <- d2d_expand(x,s)
keys <- d2i_keys(x,p$screens,p$identity)
y <- d2i_schedule(keys,builds)
stopifnot(identical(keys,d2i_keys(d2d_dev(x),d2d_dev(p$screens),d2d_dev(p$identity))),identical(y,d2d_dev(y)))
for (st in c("missing","error",NA_character_)) {
  bad <- p$screens; bad$source_status[which(bad$identity_case)[1]] <- st
  sub <- bad[bad$identity_case,]; sub$task <- 1:57
  reject(d2i_keys(x,bad,sub))
}
for (k in c("arm","seed","seed_key","source_id","source_seed","control_id","beta_fit","start")) {
  bad <- p$screens; bad[[k]][which(bad$identity_case)[1]] <- NA
  sub <- bad[bad$identity_case,]; sub$task <- 1:57
  reject(d2i_keys(x,bad,sub))
}
bad <- p$screens; bad$source_status <- NULL
sub <- bad[bad$identity_case,]; sub$task <- 1:57
reject(d2i_keys(x,bad,sub))
reject(d2i_keys(x,p$screens,p$identity[-1,]))
reject(d2i_keys(x,p$screens,p$identity[c(1,1,3:57),]))
cat("PASS exact allocation and negative keys, source status and arm checks.\n")
Y <- matrix(c(55,45,0,45,55,1),3,2,dimnames=list(c("2.2.2","3.2.2","2.1.2"),c("0","11")))
ct <- kn_e2_counts_times(list(counts=Y))
for (cross in switch(role,base=FALSE,oracle=TRUE,l1r1=c(FALSE,TRUE))) {
  kn_run2_assert_guard()
  r <- keys[which(keys$rate_id=="lit2" & keys$arm=="oracle" & keys$start==if(cross)"B7b" else "plain")[1],]
  b7 <- NULL
  if (cross) b7 <- kn_d2_frame_B7b(kn_d2_domain(Y,11,r$beta_fit),c("2.2.2"=5500,"3.2.2"=4500),100)$frame
  r$b7_sha256 <- kn_d2_frame_sha256(b7)
  z <- d2i_call(ct,b7,r$beta_fit,r$seed_key,r$seed)
  reject(d2i_call(ct,b7,r$beta_fit,r$seed_key,r$seed+1L))
  fit <- z$state$fit
  labels <- as.character(fit$summary$karyotype)
  nodes <- sort(c(labels,"3.3.3"))
  r$n_states <- length(labels); r$domain_sha256 <- d2d_sha(labels); r$reference <- "2.2.2"
  z$prediction <- kn_e2_predict_karst(z$state,nodes)
  a <- z
  a$state <- NULL; a$map_status <- "ok"; a$no_map_reason <- NA_character_
  a$seed <- r$seed; a$seed_key <- r$seed_key; a$beta_given <- r$beta_fit
  if (cross) {
    a$extra$scales <- fit$trend$scales; a$extra$history <- fit$diagnostics$history
    a$extra$oracle_arguments <- "initial_prior_override"
    a$extra$option_diagnostics <- fit$diagnostics["initial_prior_override"]
  }
  h <- d2i_evidence(r,z,a,nodes)$hash
  for (k in c("map","prediction","convergence","seed_key","domain","status","map_status")) {
    bad <- a; bad[[k]] <- NULL
    reject(d2i_evidence(r,z,bad,nodes))
  }
  bad <- a; bad$prediction$sd[1] <- -1; reject(d2i_evidence(r,z,bad,nodes))
  bad <- z; bad$state$fit$diagnostics$objective <- NULL; reject(d2i_evidence(r,bad,a,nodes))
  bad <- z; bad$state$fit$posterior$g <- NULL; reject(d2i_evidence(r,bad,a,nodes))
  bad <- z; bad$state$fit$diagnostics$seconds <- 123
  stopifnot(identical(h,d2i_evidence(r,bad,a,nodes)$hash))
  if (cross) {
    bad <- a; bad$extra$scales[1] <- -1; reject(d2i_evidence(r,z,bad,nodes))
  }
  path <- file.path(argv[[2]],paste0(r$start,".txt"))
  stopifnot(startsWith(normalizePath(dirname(path)),file.path(KN_STUDY,"log/OL1d_20261215/identity/")))
  if (role=="l1r1") {
    kn_run2_assert_guard()
    stopifnot(identical(readLines(path),unname(h)))
  } else {
    stopifnot(!file.exists(path)); writeLines(unname(h),path)
  }
  cat("PASS",role,r$start,"fit",h[["fit"]],"and numerical evidence\n")
}
receipts <- lapply(1:114,function(i) list(plan_sha256=pin,row=y[i,],status="ok",job="dummy",memory="32G",
                                         seconds=1,peak_mb=1,hash=h,warnings=character()))
d2i_compare(receipts,y,pin)
d2i_compare(d2d_dev(receipts),d2d_dev(y),pin)
reject(d2i_compare(receipts[-1],y,pin))
reject(d2i_compare(receipts[c(1,1,3:114)],y,pin))
reject(d2i_compare(receipts,y,d2d_sha("wrong")))
for (k in d2i_parts) {
  bad <- receipts; bad[[58]]$hash[[k]] <- pin
  reject(d2i_compare(bad,y,pin))
  bad <- receipts; bad[[1]]$hash <- bad[[58]]$hash <- h[names(h)!=k]
  reject(d2i_compare(bad,y,pin))
}
bad <- receipts; bad[[3]]$status <- "error"; reject(d2i_compare(bad,y,pin))
bad <- receipts; bad[[57]]$row$build_sha256 <- pin; reject(d2i_compare(bad,y,pin))
stopifnot(kn_split_guard_active())
cat("PASS 114 receipts, negative pairing, completeness, status, plan, build and fingerprint checks.\n")
