# Local D1c table job. Only the coordinator may release the live invocation.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
suppressPackageStartupMessages(library(matrixStats))
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_measures.R")
source("R/kn_d2_lib.R")
source("R/kn_d4_score_lib.R")
source("R/kn_d4_table_lib.R")
source("R/kn_d4b_score_lib.R")
source("R/kn_d4b_table_lib.R")
source("R/kn_l1dec_lib.R")
source("R/kn_d2c_lib.R")
source("R/kn_d4c_lib.R")
source("R/kn_d4c_diagnostics.R")
stopifnot(identical(KN_STUDY,normalizePath(".")),identical(KN_OUT,file.path(KN_STUDY,"results_local")))
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_STUDY,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())

dc_path <- function(f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  stopifnot(length(f)==1L,identical(normalizePath(f,mustWork=TRUE),file.path(KN_STUDY,f)))
  f
}
dc_sha <- function(f) kn_run2_sha256(dc_path(f))
dc_sha_many <- function(files) {
  kn_run2_assert_guard()
  setNames(vapply(files,dc_sha,"",USE.NAMES=FALSE),files)
}
dc_table <- function(f,split=TRUE) {
  f <- dc_path(f)
  x <- if (endsWith(f,".rds")) readRDS(f) else utils::read.delim(f,quote="",comment.char="",stringsAsFactors=FALSE,check.names=FALSE)
  if (split || "split" %in% names(x)) {
    y <- kn_dev_rows(x)
    stopifnot(nrow(y)==nrow(x))
    x <- y
  }
  stopifnot(is.data.frame(x),!anyDuplicated(names(x)))
  x
}
dc_read <- function() {
  root <- "results_hpc/ol1c/ol1c_20261214"
  archive <- "results_hpc/d4b_tables/gb1"
  files <- c("plan.rds","plan_manifest.tsv",dc_mf,"manifest.tsv","identity_checks.tsv","identity.pass",
             "pilot_health.tsv","pilot.pass","production_health.tsv","production.pass","scores.rds","scores_manifest.tsv")
  pin <- setNames(dc_sha_many(file.path(root,files)),files)
  read <- function(k,split=TRUE) dc_table(file.path(root,k),split)
  mf <- read("manifest.tsv",FALSE)
  pm <- read("plan_manifest.tsv",FALSE)
  sm <- read("scores_manifest.tsv",FALSE)
  gb <- dc_table(file.path(archive,"manifest.tsv"),FALSE)
  stats_hash <- "e62f07511cf3579250654f7a0399b7f7bd3654547991458c416a7cebd73458b0"
  old_code <- "7933d08b24e30fbba6ffd04d1661d150413e715fe0c7fc33d43b40abbea2c7bf"
  cells_path <- file.path(archive,"gb1_cells.tsv")
  gb_tag <- function(k) gb$sha256[gb$role=="output" & basename(gb$file)==k]
  stopifnot(nrow(pm)==3L,nrow(mf)==7L,nrow(sm)==901L,
            identical(gb_tag("stats.rds"),stats_hash),identical(gb_tag("gb1_cells.tsv"),dc_sha(cells_path)),
            identical(pm$sha256[pm$role=="input" & basename(pm$file)=="stats.rds"],stats_hash),
            all(dc_hash(pm$sha256)),all(dc_hash(sm$sha256)))
  dc_manifest(pm,"output",pin["plan.rds"])
  dc_manifest(mf,"input",pin["plan.rds"])
  dc_manifest(mf,"output",pin[dc_mf])
  dc_manifest(sm,"output",pin["scores.rds"])
  plan <- read("plan.rds")
  m <- read("mapping.rds")
  stopifnot(all(tolower(c(m$dataset_id,m$population_id)) %in% .ksg_lookup()$dev_ids))
  oracle <- unique(plan$fit_library_hash[plan$variant!="default"])
  stopifnot(length(oracle)==1L,dc_hash(oracle))
  # Reconstruct RUN2 hashes in the exact file order of D2b and D2c.
  fn <- KD4BT$method_files
  new_fn <- c("R/kn_d2c_plugins.R",fn[2:(length(fn)-2L)],fn[1],tail(fn,2L),"R/kn_d2c_lib.R")
  runner <- file.path("R",c("kn_run2_lib.R","kn_run2_task.R","kn_split_guard.R","kn_guard.R","kn_boot_guard.R"))
  code_files <- unique(c(runner,new_fn,"R/kn_d2c.R","R/kn_l1dec_lib.R","R/kn_d4_score_lib.R","R/kn_d4_table_lib.R",
                         "R/kn_d4b_score_lib.R","R/kn_d4b_table_lib.R","R/kn_d4c_lib.R","R/kn_d4c_diagnostics.R","R/kn_d4c.R",
                         "design/D1c_OL1C.md","design/D1c_OL1C_review_rules.md","design/D1b_OL1B.md","design/D1_MEASURES.md"))
  hashes <- dc_sha_many(code_files)
  combined <- function(v) kn_run2_sha_text(c(kn_run2_sha_text(hashes[runner]),kn_run2_sha_text(hashes[v]),oracle))
  stopifnot(identical(combined(fn),old_code))
  code <- combined(new_fn)
  kn_run2_assert_guard()
  for (tag in c("identity","pilot","production")) {
    expected <- c("PASS",pin[["manifest.tsv"]],code,if (tag!="identity") pin[[paste0(tag,"_health.tsv")]])
    stopifnot(identical(readLines(dc_path(file.path(root,paste0(tag,".pass")))),expected))
  }
  tasks <- dc_design(m,plan,code,pin[["plan.rds"]])
  tk <- c("task","split","row_id","dataset_id","variant","arm","method","rate_id","kind","pilot","n_effective")
  tm <- c(tk,"identity_case","code","source_fit_id","source_variant","source_seed","source_sha256",
          "control_id","old_id","frame_group","old_sha256","effective_sha256","b7_sha256","seed_key")
  dc_equal(read("mapping.tsv"),m,tm)
  dc_equal(read("tasks.tsv"),tasks,tm)
  dc_equal(read("pilot.tsv"),tasks[tasks$pilot,],tm)
  dc_equal(read("remaining.tsv"),tasks[!tasks$pilot,],tm)
  cases <- m[m$identity_case,]
  replays <- do.call(rbind,lapply(c("control","old","direct","plugin"),function(v) transform(cases,call_kind=v)))
  replays$task <- seq_len(nrow(replays))
  dc_equal(read("identity.tsv"),replays,c(tm,"call_kind"))
  replay <- read("identity_checks.tsv")
  stopifnot(nrow(replay)==128L,all(replay$same))
  dc_equal(replay,replays,c("row_id","dataset_id","call_kind","split"))
  h <- read("production_health.tsv")
  pilot <- read("pilot_health.tsv")
  dc_equal(h,tasks,tk)
  dc_equal(pilot,tasks[tasks$pilot,],tk)
  d2c_check_health(h,pilot)
  chunks <- basename(sm$file[sm$role=="input"])
  stopifnot(!anyDuplicated(chunks),setequal(chunks,paste0(m$dataset_id,"__scores.rds")))
  inv <- dc_inventory(read("scores.rds"),m,plan,h,old_code)
  dc_measure_check(inv$rows)
  ref <- dc_original(inv$rows,dc_table(cells_path,FALSE))
  stopifnot(identical(pin,setNames(dc_sha_many(file.path(root,files)),files)))
  inputs <- c(setNames(pin,file.path(root,files)),dc_sha_many(c(cells_path,file.path(archive,"manifest.tsv"))),hashes)
  list(s=inv$rows,missing_shares=inv$missing,l1b_check=ref,
       inputs=data.frame(file=names(inputs),sha256=unname(inputs)))
}
dc_main <- function() {
  stopifnot(identical(commandArgs(TRUE),"--released"),!nzchar(Sys.getenv("SLURM_JOB_ID")))
  odir <- "results_local/ol1c_20261214"
  stopifnot(!file.exists(odir),!nzchar(Sys.readlink(dirname(odir))) || !dir.exists(dirname(odir)))
  x <- dc_read()
  s <- x$s
  ans <- c(x[-1],dc_gate(s),dc_health(s),dc_diagnostics(s))
  stopifnot(!anyDuplicated(names(ans)),all(vapply(ans,is.data.frame,NA)))
  stopifnot(dir.create(odir,recursive=TRUE),identical(normalizePath(odir),file.path(KN_STUDY,odir)))
  kn_run2_assert_guard()
  for (k in names(ans)) kn_run2_write_tsv(ans[[k]],file.path(odir,paste0(k,".tsv")))
  # Keep the original doubles for the independent check.
  kn_run2_atomic_rds(ans,file.path(odir,"tables.rds"))
  outputs <- dc_sha_many(file.path(odir,c(paste0(names(ans),".tsv"),"tables.rds")))
  kn_run2_write_tsv(data.frame(file=names(outputs),sha256=unname(outputs)),file.path(odir,"manifest.tsv"))
  cat("D1c tables complete. Independent verification required.\n")
  print(ans$cells[ans$cells$decides,c("item","n_datasets","n_base","median","ci_low","ci_high","status")])
}
if (sys.nframe()==0L) dc_main()
