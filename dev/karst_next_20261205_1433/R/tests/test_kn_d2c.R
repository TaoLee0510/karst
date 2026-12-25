# D2c synthetic unit tests only. Run from STUDY with Rscript --vanilla.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_measures.R")
source("R/kn_run2_truth_lib.R")
source("R/kn_d2_lib.R")
source("R/kn_d2_oracle.R")
source("R/kn_d2b_oracle.R")
source("R/kn_l1dec_lib.R")
source("R/kn_d4_score_lib.R")
source("R/kn_d4b_score_lib.R")
source("R/kn_d2c_lib.R")
kn_guard_install(sealed = file.path(KN_STUDY, "isolation/SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())
reject <- function(x) stopifnot(inherits(try(x,silent = TRUE),"try-error"))
labels <- paste0(1:7,".2")
dom <- list(labels = labels, karyotypes = cbind(1:7,rep(2L,7)), n_major = 2L,
            total = c(20,20,8,6,1,1,1), reference = 1L)
for (cross in c(FALSE,TRUE)) for (i in 1:4) {
  mult <- list(c(1,1),c(1,2),c(2,1),c(2,0.5))[[i]]
  a <- kn_d2b_frame_L1b(dom, c(0,rep(0.5,6)), 0.25, c(mult,rep(1,5)))
  a$acts <- a$n_wide > 0; a$wide_sd <- 1
  b <- list(info = list(domain = list(reference = labels[1]), "O-L1b" = a,
                        options = kn_d2b_options(KD2B$variants[1+cross])), domain = dom, args = list())
  if (a$acts) b$args <- list(residual_wide = a$wide, residual_wide_sd = 1)
  if (cross) b$args$initial_prior_override <- data.frame(karyotype = labels, x = 1:7)
  f <- d2c_frame(b)
  stopifnot(f$frame_group == c("A","A","B","C")[i], f$reference_wide == (i >= 3L),
            f$acts == (i %% 2L == 0L), identical(f$wide, if (f$acts) labels[2] else character(0)))
  row <- c(f,list(variant = d2c_variants[1+cross],b7_sha256 = kn_d2_frame_sha256(b$args$initial_prior_override)))
  res <- d2c_filter(b,row)
  restored <- res$info[["O-L1c"]]
  manifest <- as.data.frame(row[setdiff(names(row), "wide")])
  d2c_check_frame(restored,manifest)
  restored$wide_sd <- 0.5
  reject(d2c_check_frame(restored,manifest))
  stopifnot(is.null(names(f$effective_sha256)), is.null(names(f$old_sha256)))
  if (f$acts) d2c_equal(res$frame_sha256[["O-L1c"]],f$effective_sha256,"effective width")
  if (cross) d2c_equal(res$frame_sha256[["B7b"]],row$b7_sha256,"override")
  stopifnot(identical(res$args$initial_prior_override,b$args$initial_prior_override),
            identical(res$info$acts[["O-L1c"]],f$acts))
  if (f$acts) stopifnot(identical(res$args$residual_wide,labels[2]),res$args$residual_wide_sd == 1)
  else stopifnot(!any(startsWith(as.character(names(res$args)),"residual_wide")),
                 f$effective_sha256 == kn_d2_frame_sha256(character(0)))
  row$acts <- !f$acts
  reject(d2c_filter(b,row))
  b$domain$reference <- 2L
  reject(d2c_frame(b))
}
x <- data.frame(dataset_id = letters[6:1], generator = c("k","k","a","a","a","a"),
                effect = c("x2","x1.3","x1.3","x2","x1.3","x1.3"))
stopifnot(identical(d2c_triple(x), c("a","b","f")))
y <- do.call(rbind,lapply(d2c_variants,function(v) transform(x,variant=v,frame_group="C",rate_id="r1",n_wide=2)))
z <- d2c_allocate(y)
stopifnot(sum(z$pilot) == 6L, sum(z$identity_case) == 2L, all(z$identity_case == (z$dataset_id == "a")))
e <- c(-1,2,4,-2,3,2,-1)
d <- d2c_diag(labels,e,labels[1L])
pairs <- combn(e,2, FUN = function(a) a[1L] - a[2L])
stopifnot(abs(d$pair_rms - sqrt(mean(pairs^2))) < 1e-14,
          d$ref_contrast == e[1L] - mean(e[-1L]), d$ref_abs == abs(d$ref_contrast),
          d$ref_rms == sqrt(mean((e[-1L]-e[1L])^2)),
          d$centred_xref_d0 == sqrt(mean((e[-1L]-mean(e[-1L]))^2)),
          is.na(d2c_diag(labels,e,"outside")$ref_abs), is.na(d2c_diag(labels[1:5],e[1:5],labels[1])$ref_rms),
          is.finite(d2c_diag(labels[1:5],e[1:5],labels[1])$pair_rms),
          is.na(d2c_diag(labels[1:4],e[1:4],labels[1])$pair_rms))
nodes <- data.frame(karyotype=labels,distance=0L,count_t0=dom$total,count_t1=0L,in_benchmark=TRUE,
                    partner=FALSE,fitness=exp(e/100),rate=e/100,multiplier=1,dominant=NA_integer_)
r <- list(dataset_id="fixture",base_id="1",condition_id="MD-G0p8-iso-x2",rate_level="r1",generator="abm_alfak",
          design_id="test",truth_valid=TRUE,truth_valid_object=TRUE,reference=labels[1L],arm="both",method="karst",beta_fit=5e-5)
tr <- list(status="ok",truth=c(r,list(component_class=NULL,patches_crossed=NA,nodes=nodes)))
edges <- km_edge_truth(tr$truth)
fit <- c(r,list(fit_id="fixture_id",variant="O-L1c",beta_given=5e-5,status="ok",prediction_on="nodes",
                prediction=data.frame(karyotype=labels,fitness=seq_along(e)/100,sd=0.1)))
for (i in c(0,1,7)) {
  fit$prediction$fitness <- seq_along(e)/100
  if (i) fit$prediction$fitness[i] <- NA_real_
  s <- d2c_score(fit,tr,edges,r)
  stopifnot(is.finite(s$pair_rms), is.finite(s$rmse_d0), abs(s$rmse_d0-s$rms_check) < 1e-10)
  stopifnot(identical(d2c_score(fit,tr,edges,r,s),s))
}
fit$status <- "error"
stopifnot(is.na(d2c_score(fit,tr,edges,r)$rmse_d0),is.na(d2c_score(NULL,tr,edges,r)$ref_abs))
cat("D2c synthetic PASS: both arms, ties and empty frames, pilot and identity order, explicit pairs, D4b and missing predictions.\n")

# Stage-1 nested rows, run-record links and stored truth keys.
design <- data.frame(dataset_id="abm_alfak__MD-G0p8-iso-x2__S12__lit1__T2",
                    population_id="abm_alfak__MD-G0p8-iso-x2__S12__lit1", base_seed=12L, base_id="12",
                    condition_id="MD-G0p8-iso-x2",set="M-D",rate_id="lit1",generator="abm_alfak",
                    design_id="T2",split="development",cutoff_day=41L,n_tp=2L,
                    beta_fit=0.00011,beta_own=0.00011)
design <- kn_dev_rows(design)
ds1 <- list(dataset_id=design$dataset_id,t0=30L,cutoff_day=41L,depth=65L,days=c(30,41),
            counts=matrix(1:4,2),code_hash="dataset_hash",
            row=transform(design[,c(KR2$id_fields,"n_tp")],t0=30L,depth=65L,population_task=7L))
pop1 <- list(code_hash="population_hash",digests=data.frame(day=30L,md5="snapshot_hash"),
             row=transform(design[,c("population_id","base_seed","condition_id","set","rate_id","generator","split")],
                           t0=30L,task=7L,landscape_id="MD-G0p8-iso-x2__S12",beta=0.00011))
dl <- kn_run2_info(task_id=design$dataset_id,`cmp:code_hash`=ds1$code_hash,
                   `cmp:population_content_md5`=digest::digest(pop1$digests,algo="md5"),
                   `cmp:population_code_hash`=pop1$code_hash)
pl <- kn_run2_info(task_id=design$population_id,`cmp:code_hash`=pop1$code_hash)
verify_lineage <- function() d2c_lineage(ds1,pop1,design,dl,pl)
stopifnot(identical(verify_lineage()$ds$row$dataset_id, design$dataset_id))
ds1$row$split <- "calibration"; reject(verify_lineage()); ds1$row$split <- "development"
p0 <- pop1
pop1$row <- rbind(pop1$row,pop1$row); reject(verify_lineage()); pop1 <- p0
pop1$row$split <- "calibration"; reject(verify_lineage()); pop1 <- p0
pop1$row$beta <- 0.1; reject(verify_lineage()); pop1 <- p0
pop1$digests$md5 <- "different"; reject(verify_lineage()); pop1 <- p0
pop1$code_hash <- "other"; reject(verify_lineage()); pop1 <- p0
dl$value[dl$item == "cmp:population_code_hash"] <- "other"; reject(verify_lineage())
tt <- c(as.list(design),list(group="iso",rate_level="lit1",last_training_day=41L))
d2c_validate_truth(tt,design)
tt$base_id <- "13"; reject(d2c_validate_truth(tt,design))
cat("Stage-1 lineage, embedded split and truth fixtures PASS\n")

# Each remaining rate array is judged separately, including boundary equality.
h <- data.frame(task=1:544,row_id=paste0("row",1:544), dataset_id=rep(paste0("set",1:272),each=2),
                split="development",rate_id=rep(c("lit1","lit2","lit3","r1"),c(6,6,6,526)),
                arm="oracle",variant=rep(d2c_variants,272),status="ok",pilot=1:544<=24,sha256=paste0("hash",1:544))
h$rate_id[25:544] <- rep(c("lit1","lit2","lit3","r1"),c(100,100,100,220))
h$arm[h$rate_id=="r1"] <- "both"
h$status[c(1,25:42)] <- "error"
prior <- kn_dev_rows(h[h$pilot, ])
h <- kn_dev_rows(h)
d2c_check_health(h,prior)
ht <- h; ht$sha256[1L] <- "changed"; reject(d2c_check_health(ht,prior))
ht <- h; ht$status[1L] <- "missing"; reject(d2c_check_health(ht,prior))
ht <- h; ht$status[25:544] <- "missing"; reject(d2c_check_health(ht,prior))
h$status[43:47] <- "missing"; d2c_check_health(h,prior)
h$status[48] <- "missing"; reject(d2c_check_health(h,prior))
cat("Health fixtures PASS: method errors, retained pilot hashes, absent production and 5% boundary\n")
