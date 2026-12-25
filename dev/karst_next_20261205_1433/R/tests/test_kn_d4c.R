# In-memory synthetic fixtures only. The runner installs the guards and does
# not call dc_main() when sourced. No development results are read here.
source("R/kn_d4c.R")
stopifnot(kn_split_guard_active(),length(dc_sha_many(c("R/kn_measures.R","R/kn_d4c.R")))==2L)
reject <- function(expr) stopifnot(inherits(try(expr,silent=TRUE),"try-error"))
hash <- function(x) digest::digest(x,algo="sha256",serialize=FALSE)
h <- hash("fixture")
dc_manifest(data.frame(role="output",file="x",sha256=h),"output",c(x=h))
reject(dc_manifest(data.frame(role="output",file="x",sha256=hash("bad")),"output",c(x=h)))
# Independent unordered-pair enumeration includes pairs involving the reference.
e <- c(.31,-.12,.17,.08,-.23,.11)
labs <- LETTERS[1:6]
d <- d2c_diag(labs,e,"A")
stopifnot(abs(d$pair_rms-sqrt(mean(combn(e,2,function(z) diff(z)^2))))<1e-14,
          abs(d$ref_contrast-(e[1]-mean(e[-1])))<1e-14,
          abs(d$ref_rms-sqrt(mean((e[1]-e[-1])^2)))<1e-14,
          abs(d$centred_xref_d0-sqrt(mean((e[-1]-mean(e[-1]))^2)))<1e-14,
          is.na(d2c_diag(labs[-6],e[-6],"A")$ref_rms),is.na(d2c_diag(labs,e,"Z")$ref_abs),
          is.na(d2c_diag(labs[1:4],e[1:4],"A")$pair_rms))
i <- seq_len(900)
rate <- rep(c("lit1","lit2","lit3","r1"),c(198,162,180,360))
base <- ifelse(rate=="r1",1000+i%%30,100+i%%23)
group <- rep(c("A","B","C","A"),c(100,136,272,392))
# Place all four frame classes at every rate and keep the exact inventory.
group <- group[order((i*137)%%901)]
n <- ifelse(group=="A",i%%2,ifelse(group=="B",1,2))
a <- data.frame(dataset_id=sprintf("fake%03d",i),population_id=paste0("synthetic",i),
  condition_id=rep(c("MD-G0p8-iso-x1p3","MD-G0p8-iso-x2","MD-J3P4g-iso-x1p3","MD-J3P4g-iso-x2"),225),
  set=ifelse(rate=="r1","r1","main"),rate_id=rate,base_seed=base,base_id=as.character(base),method="karst",
  kind="fit",chunk=i,split="development",n_tp=2,arm=ifelse(rate=="r1","both","oracle"),beta_fit=KR2$beta_levels[rate],
  beta_own=KR2$beta_levels[rate],generator=rep(c("abm_karst","abm_alfak"),each=3),design_id="test",
  cutoff_day=1,truth_valid=TRUE,truth_valid_object=TRUE,code=h)
a$effect <- kl1d_effect(a$condition_id)
project <- function(x,vars) {
  x <- x[rep(i,each=length(vars)),]
  x$variant <- vars
  x$row_id <- kn_run2_fit_id(x$dataset_id,x$method,x$arm,x$variant)
  x$seed_key <- kn_run2_fit_seed_key(x$dataset_id,x$method,x$variant)
  x
}
p <- project(a,dc_variants[1:4])
a$reference <- "A"; a$reference_wide <- group!="A"; a$n_wide <- n; a$n_effective <- n-a$reference_wide
a$acts <- a$n_effective>0; a$frame_group <- group
a$effective_sha256 <- ifelse(a$acts,hash("B"),hash(""))
a$old_sha256 <- ifelse(group=="A",a$effective_sha256,ifelse(group=="B",hash("A"),hash("A\nB")))
a$b7_sha256 <- a$dataset_sha256 <- a$population_sha256 <- a$nodes_sha256 <- a$plan_sha256 <- h
m <- project(a,d2c_variants)
m$task <- seq_len(nrow(m))
m$control_id <- p$row_id[p$variant %in% dc_variants[1:2]]
m$old_id <- p$row_id[p$variant %in% dc_variants[3:4]]
m$source_fit_id <- ifelse(m$frame_group=="A",m$old_id,ifelse(m$frame_group=="B",m$control_id,m$row_id))
m$source_variant <- ifelse(m$frame_group=="A",rep(dc_variants[3:4],900),
                           ifelse(m$frame_group=="B",rep(dc_variants[1:2],900),m$variant))
m$source_seed <- kn_run2_seed(kn_run2_fit_seed_key(m$dataset_id,"karst",m$source_variant))
m$source_sha256 <- ifelse(m$frame_group=="C",NA_character_,h)
m$source_status <- ifelse(m$frame_group=="C",NA_character_,"ok")
m <- d2c_allocate(m)
p$input_truth_sha256 <- p$input_fit_sha256 <- p$fit_code_hash <- p$fit_frame_sha256 <- h
p$fit_library_hash <- ifelse(p$variant=="default",hash("ref"),h)
p$l1b_n_wide <- a$n_wide[p$chunk]
p$l1b_reference_wide <- a$reference_wide[p$chunk]
p$l1b_frame_sha256 <- a$old_sha256[p$chunk]
p$l1b_frame_sha256[p$l1b_n_wide==0] <- NA_character_
p$acts_O_L1b <- p$l1b_n_wide>0
p$status <- "ok"; p$convergence <- 1
tasks <- dc_design(m,p,h,h)
reject(dc_design(transform(m,source_seed=1L),p,h,h))
reject(dc_design(transform(m,n_effective=n_effective+1L),p,h,h))
reject(dc_design(m,transform(p,base_seed=7),h,h))
s <- project(a,dc_variants)
s$pilot <- m$pilot[match(s$dataset_id,m$dataset_id)]
s$group <- "iso"; s$fit_id <- s$row_id
cfit <- s$variant %in% d2c_variants
at <- match(s$fit_id,m$row_id)
s$source_variant <- ifelse(cfit,m$source_variant[at],s$variant)
s$source_fit_id <- ifelse(cfit,m$source_fit_id[at],s$fit_id)
s$source_seed <- kn_run2_seed(kn_run2_fit_seed_key(s$dataset_id,"karst",s$source_variant))
s$source_sha256 <- s$source_code <- h
s$source_library <- ifelse(s$source_variant=="default",hash("ref"),h)
s$reused <- !cfit | s$frame_group!="C"
s$record_present <- TRUE; s$seconds <- 2; s$peak_memory <- 100
s$acts <- ifelse(cfit,s$acts,ifelse(s$variant %in% KD4B$variants,s$n_wide>0,NA))
s$status <- "ok"; s$convergence <- 1
s$r_large_all <- s$r_large_obs <- s$r_large_unobs <- .95+.3*(s$source_variant %in% dc_variants[3:6] & s$n_wide>0)
s$n_large_all <- 10L; s$n_large_obs <- s$n_large_unobs <- 5L
s$n_nodes_d0 <- s$n_nodes_d1 <- s$n_nodes_d2 <- 6L
for (k in names(d)) s[[k]] <- d[[k]]
s$rmse_d0 <- s$rmse_d1 <- s$rmse_d2 <- s$rms_check
p[d2c_metrics] <- s[match(p$row_id,s$fit_id),d2c_metrics]
h0 <- transform(tasks,status="ok",seconds=2,peak_memory_mb=100,sha256=h)
d2c_check_health(h0,h0[h0$pilot,])
s <- dc_inventory(s,m,p,h0,h)$rows
reject(dc_inventory(transform(s,seconds=3),m,p,h0,h))
reject(dc_inventory(transform(s,source_library=h),m,p,h0,h))
dc_measure_check(s)
reject(dc_measure_check(transform(s,ref_rms=3)))
reject(dc_measure_check(transform(s,n_nodes_d0=5)))
# Exact frozen bootstrap for all C cells. Compare one key to km_cell and
# compare b with the unmodified D4b function using the same input.
g <- dc_gate(s)
stopifnot(nrow(g$cells)==35L,g$verdict$passes,g$verdict$reading=="B",all(g$cells$g_check[!is.na(g$cells$g_check)]<1e-12))
key <- "d1|level_rule|L1c|iso|rlarge|item1|lit1-3"
z <- g$gate_pairs[g$gate_pairs$key==key,]
z1 <- km_cell(z$base_id,z$statistic,key)
dc_equal(g$cells[g$cells$key==key,],z1,names(z1))
arch <- kd4b_gb1_cells(s,s)
stopifnot(nrow(dc_original(s,arch))==23L)
reject(dc_original(s,transform(arch,n_base=0L)))
# First reasons, missing acting flags, and zero control.
mask <- which(s$variant=="O-L1c" & s$frame_group=="C" & !s$pilot & s$rate_id!="r1")
z <- s
z$status[mask[1]] <- "missing"; z$record_present[mask[1]] <- FALSE
z$status[mask[2]] <- "error"; z$truth_valid[z$dataset_id==z$dataset_id[mask[3]]] <- FALSE
z$rmse_d0[z$dataset_id==z$dataset_id[mask[4]] & z$variant=="default"] <- 0
z$rmse_d0[mask[5]] <- 1.5*z$rmse_d0[mask[5]]
z$rmse_d0[mask[6]] <- 1.6*z$rmse_d0[mask[6]]
z$r_large_obs[mask[7]] <- NA_real_
g2 <- dc_gate(z)$cells
w <- g2[g2$rate_set=="lit1-3" & g2$item=="item3",]
wa <- g2[g2$rate_set=="lit1-3" & g2$item=="item3_act",]
stopifnot(w$missing_a==1,w$error_a==1,w$value_na==1,w$truth_invalid==1,w$n_datasets==536,
          wa$n_pairs_planned==wa$n_manifest_acting-1,wa$n_missing_planned_acting==1,wa$missing_a==0)
small <- z[z$base_id %in% unique(z$base_id)[1:4],]
stopifnot(!dc_gate(small)$verdict$passes)
health <- dc_health(z)
stopifnot(sum(health$cost$n_planned)==1800,sum(health$cost$new_seconds)==1086,
          nrow(health$health)==24L,all(health$health$share_code1==1))
grid <- dc_grid[c(1,2,3,7,25,48),]
g3 <- dc_diagnostics(z,grid)
y <- g3$diagnostics
tail <- y[y$measure=="rmse_d0" & y$scope=="own" & y$contrast=="c_over_control" & y$rate_set=="lit1-3" &
            y$frame_group=="pooled" & y$effect=="pooled" & y$comparison=="plain",]
stopifnot(nrow(tail)==1L,tail$n_finite==536,tail$n_event==2L,tail$share==2/536)
os <- y[y$measure=="r_large_obs" & y$scope=="own" & y$contrast=="c" & y$rate_set=="lit1-3" &
            y$frame_group=="pooled" & y$effect=="pooled" & y$comparison=="plain",]
stopifnot(nrow(os)==1L,os$n_finite==536,os$n_event==sum(z$r_large_obs[z$variant=="O-L1c" &
            z$rate_id!="r1" & z$status=="ok" & z$truth_valid]>1,na.rm=TRUE))
empty <- dc_diagnostics(z[FALSE,],dc_grid[1,])$diagnostics
stopifnot(all(empty$n_base==0),all(is.na(empty$median)),all(is.na(empty$share)))
# Independently exercise each count threshold. Ten bases, 19 pairs fails.
# A lower limit of exactly zero fails item 1 even with a positive median.
twenty <- data.frame(base_id=rep(1:10,each=2),paired=.1,evaluable=TRUE,reason="")
crit <- function(p) km_criterion_cell(p,"item1",key)
stopifnot(crit(twenty)$status=="pass",crit(twenty[-1,])$status=="not evaluable",
          crit(transform(twenty,base_id=base_id%%9))$status=="not evaluable",
          crit(transform(twenty,base_id=base_id%%9))$few,
          is.na(crit(transform(twenty,base_id=base_id%%4))$median))
near <- crit(transform(twenty,paired=ifelse(base_id<=4,0,.2)))
stopifnot(near$ci_low==0,near$median>=.1,near$status=="fail")
ratio <- transform(twenty,value_a=1.02,value_b=1,paired=1-1.02)
stopifnot(kd4b_ratio_cell(ratio,key)$cell$status=="pass",
          kd4b_ratio_cell(transform(ratio,value_a=1.0200001),key)$cell$status=="fail")
rs <- data.frame(dataset_id=rep(as.character(1:7),each=2),base_id=1,variant=c("a","b"),
                 status="ok",truth_valid=TRUE,x=1)
rs$truth_valid[3:4] <- FALSE
rs$status[9:12] <- c("error","error","ok","error")
rs$x[14] <- 0
zz <- km_pair(rs[-c(1,2,3,5,8),],"a","b","x","rmse_gain",planned=rs[seq(1,13,2),1:2])
stopifnot(all(dc_exclusions(zz)==1))
cat("D4c synthetic PASS. Frozen seeds, 35 C and 23 b cells, 5400 planned rows, 544 new fits, 128 replays by design.\n")
