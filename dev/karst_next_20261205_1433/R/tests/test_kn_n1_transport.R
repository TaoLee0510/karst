# Local, generated records only. Never source the production driver or a real lookup.
source("R/kn_boot_guard.R")
source("R/kn_d2d_identity_lib.R")
source("R/kn_d2d_pilot_lib.R")
source("R/tests/test_kn_d2d_preflight.R")
kn_split_guard_start(tables_dir=fixture)
stopifnot(kn_split_guard_active())
pin <- d2d_sha("synthetic")
fields <- c("domain_sha256","train_file_sha256","counts_sha256","nodes_sha256","reference","n_states")
for (k in c(fields,"dataset_sha256","population_sha256","truth_sha256","frame_file_sha256",
            "starts_file_sha256","b7_sha256")) x[[k]] <- pin
s <- d2d_controls(x)
for (k in fields) s[[k]] <- x[[k]][s$chunk]
for (k in c("starts_file_sha256","b7_sha256")) s[[k]] <- ifelse(s$start=="B7b",pin,NA_character_)
s$source_status <- "ok"; s$source_id <- s$row_id; s$source_variant <- s$variant; s$source_seed <- s$seed
s$source_code <- s$source_library <- s$source_sha256 <- s$source_run_sha256 <- pin
p <- d2d_dev(d2d_expand(x,s))
rows <- function(t=p,d=x) d2p_rows(d,t$screens,t$identity,t$logical,t$modes)
y <- rows()

# Import only function declarations and static path lists for local synthetic checks.
kn_run2_assert_guard()
for (e in parse("R/kn_n1_run.R")) {
  if (identical(e[[1]],quote(`<-`)) && is.symbol(e[[2]]) &&
      ((is.call(e[[3]]) && identical(e[[3]][[1]],quote(`function`))) ||
       as.character(e[[2]]) %in% c("helpers","pilot_files","r2b","paths"))) eval(e)
}
reading <- FALSE
KN_OUT <- tempfile("synthetic_")
stopifnot(startsWith(KN_OUT,file.path(KN_STUDY,"log/N1_20261215/tmp/")),
          dir.create(pilot(),recursive=TRUE),dir.create(out("fits")),dir.create(out("screens")))
kn_run2_peak_memory_mb <- function() 12.3
stopifnot(identical(signature(pilot_files),r2b),
          identical(hashes(helpers),c("dcd4b023ed1c58bd2219248ab68eba0ba290c67c5593c573cc86c4c1c0221664",
                                      "92d651bb87884a434b2ac7b7d71fcd8e00a07e47b09731a41825f775c03a05af")))
pilot_pin <- d2d_sha("plan")
health_mark <- d2d_sha("health")
release <- d2d_sha("release")
Sys.setenv(SLURM_JOB_ID="123")
ctl <- which(y$experiment=="Control")
j <- match(y$control_id,y$row_id)
candidate <- setdiff(1:372,ctl)
a <- c(21L,270L,268L,339L,301L,138L,294L)
settings <- c("B2","C1","D2","B1","B1","A4","D2")
pick <- integer()
for(k in seq_along(a)) {
  stopifnot(kn_split_guard_active())
  pick <- c(pick,which(y$setting==settings[k] & !(j %in% j[pick]))[1])
}
ord <- seq_len(372)
ord[a] <- pick
# All rows are synthetic, including the mapping to the seven anchors.
ord[-a] <- setdiff(seq_len(372),pick)
y <- y[ord,]
y$index <- seq_len(nrow(y))
ctl <- which(y$experiment=="Control")
j <- match(y$control_id,y$row_id)
neg <- head(setdiff(ctl,j[a]),7)
warn <- c(neg,head(which(j %in% neg & y$experiment!="Control"),12),
          a,head(setdiff(which(!j %in% neg & y$experiment!="Control"),a),15))
unk <- a[1:3]
stopifnot(length(warn)==41L,!anyNA(warn))
kn_run2_assert_guard()
health <- do.call(rbind,lapply(1:372,function(i) {
  r <- y[i,]
  control <- i %in% ctl
  eig <- if (i %in% unk) .002 else .001
  pg <- if (i %in% unk) .05 else .1
  d <- list(convergence=as.integer(i %in% warn),finite_uncertainty=TRUE,posterior_objective=pi,objective=pi,
            optimisation=list(min_eigen=eig,projected_gradient=pg,restarts=1L,
                    nlminb_message="done with spaces",nlminb_convergence=0L,stage="x",joint_difference=1e-6,
                    objective_difference=0,reasons=if(i %in% warn)"warning" else character()))
  fit <- list(settings=list(history=11L),diagnostics=d,posterior=list(log_scale=0,g=1),
      summary=data.frame(karyotype=c("k1","k2"),major=c(TRUE,FALSE),count_a=1:2,count_b=2:1,
                       relative_fitness=c(i/234,0),relative_sd=c(1,0)))
  a <- list(row=r,calls=1L,status="ok",job="123",memory="32G",warnings=character(),
            screen=if(control)list(ok=TRUE,reason="ok"),plan_sha256=pilot_pin,prior=list(e=1),
            result=list(status="ok",state=list(fit=fit)),seconds=pi,peak_mb=1.23456789e-3)
  f <- if (control) out("screens",paste0(r$row_id,"__screen.rds")) else out("fits",paste0(r$row_id,".rds"))
  saveRDS(a,f)
  h <- d2p_health(a)
  h$sha256 <- sha(f)
  writeLines(h$sha256,paste0(f,".sha256"))
  h
}))
write.table(health,pilot("health.tsv"),quote=FALSE,row.names=FALSE,sep="\t")
health_pin <- sha(pilot("health.tsv"))
x0 <- tab(pilot("health.tsv"),health_pin)
x <- derive(x0)
z <- schedule(x)
stopifnot(all(z$index[1:7]==a),all(z$index[8:14]==j[a]))
bad <- x; bad$split[1] <- "dummy"; reject(d2d_dev(bad))
reject(check(pilot("health.tsv"),"x"))
reject(sha(pilot("fixture_forbidden__fake.rds")))
stopifnot(dir.create(dest()),dir.create(dest("runs")))
hp <- publish(z,dest("schedule.tsv"))
pin <- publish(c("PLAN",release,health_mark,pilot_pin,"372","14",hp),dest("plan.complete"))
planned <- tab(dest("schedule.tsv"),hp)
stopifnot(identical(wire(planned),wire(z)))
xagain <- derive(planned[order(as.integer(planned$index)),seq_len(match("sha256",names(planned))),drop=FALSE])
stopifnot(identical(wire(schedule(xagain)),wire(z)))
n1_check <- function(tables,anchor) stopifnot(nrow(tables$choices)==4)
stub <- setNames(rep(list(data.frame(s=0:3,T=1:4/100)),8),c("history","fixed","paths","choices","contrasts","uncertainty","work","competitors"))
kn_run2_assert_guard()
for(i in seq_len(372)) {
  kn_run2_assert_guard()
  k <- planned[i,]
  fit <- record(as.integer(k$index))
  value <- d2d_dev(list(meta=k,job="123",tier="32G",elapsed=123,cpu=100,peak_mb=200,tables=stub))
  validate(value,i)
  f <- jobfile(i,paths)
  q <- publish(list(meta=k,release=release,pin=pin,trace=list(z=pi)),f[2],TRUE)
  h <- publish(value,f[1],TRUE)
  rc <- publish(mark(i,h,q,sig(rds(f[1],h))),f[3])
  stopifnot(identical(get_unit(i)$receipt[4],rc))
  if(i==1L) smoke <- rc
  if(i %in% c(14,372)) {
    tag <- if(i==14) "anchor" else "all"
    kn_run2_assert_guard()
    pack <- lapply(seq_len(i),get_unit)
    verify_pack(pack,i)
    h <- publish(pack,dest(paste0(tag,".rds")),TRUE)
    receipt <- publish(packmark(tag,h),dest(paste0(tag,".complete")))
    test <- open_pack(tag,receipt)
    if(i==14) {
      review <- receipt; anchor <- test
      bad <- test
      bad[[2]]$payload$tables$fixed$T[1] <- -3
      reject(verify_pack(bad,14))
      reject(verify_pack(test[14:1],14))
      reject(publish(pack,dest("anchor.rds"),TRUE))
    } else stopifnot(identical(anchor,test[1:14]))
    cat("PASS",i,"generated N1 receipts + hashes and replay\n")
  }
}
stopifnot(kn_split_guard_active())
