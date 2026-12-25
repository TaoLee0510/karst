# Read only the two signed development-only pilot health summaries, without scoring.
source("R/kn_boot_guard.R")
library(digest)
source("R/kn_split_guard.R")
kn_guard_install(sealed=file.path(KN_STUDY,"isolation/SEALED.tsv"),allowed=KN_ALLOWED,strict=TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active())
argv <- commandArgs(TRUE)
stopifnot(length(argv)==3L,argv[1]%in%c("smoke","health"),all(grepl("^[0-9a-f]{64}$",argv[2:3])))
tag <- argv[1]
dst <- file.path(KN_STUDY,"results_hpc/ol1d/ol1d_20261214/pilot_r2b/results/run2/ol1d_20261214/pilot_initial")
checked <- function(ext,pin) {
  stopifnot(kn_split_guard_active())
  p <- file.path(dst,paste0(tag,ext))
  kn_assert_dev_path(p)
  stopifnot(identical(normalizePath(p,mustWork=TRUE),p),identical(digest(file=p,algo="sha256"),pin))
  p
}
mark <- readLines(checked(".complete",argv[2]))
stopifnot(length(mark)==5L,identical(mark[1:4],c("COMPLETE",
 "6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9",
 "84a5c06b17d196836e1a1bf00b953f35312f96707104ad9d6e2c8f2088c2eff8",argv[3])),
 grepl("^[0-9a-f]{64}$",mark[5]))
stopifnot(kn_split_guard_active())
tab <- read.delim(checked(".tsv",mark[5]),quote="",comment.char="",check.names=FALSE,
                 stringsAsFactors=FALSE,colClasses=c(row_id="character",dataset_id="character",sha256="character"))
x <- kn_dev_rows(tab)
n <- if(tag=="smoke")6L else 372L
stopifnot(nrow(tab)==n,nrow(x)==n,!anyDuplicated(names(x)),identical(x$index,seq_len(n)),
   !anyDuplicated(x$row_id),all(nzchar(x$row_id)),all(nzchar(x$dataset_id)),
   !anyNA(x[c("index","dataset_id","row_id","sha256","experiment","rate_id","setting","physical_calls","status")]),
   !anyDuplicated(x$sha256),all(grepl("^[a-f0-9]{64}$",x$sha256)),all(x$physical_calls%in%0:1),
   all(x$status%in%c("ok","source_error","source_missing","error")),
   identical(as.integer(table(factor(x$experiment,levels=c("Oracle","Adaptive","Control")))),
       if(n==6L)c(2L,2L,2L) else c(240L,99L,33L)))
if(n==372L)stopifnot(length(unique(x$dataset_id))==12L,all(table(unique(x[c("dataset_id","rate_id")])$rate_id)==3L))
ok <- x$status=="ok"
stopifnot(all(x$convergence[ok]%in%0:1),all(is.finite(x$seconds[ok])),all(x$seconds[ok]>=0))
summary_rows <- function(g) {
  stopifnot(kn_split_guard_active())
  a <- g$status=="ok"
  d <- g[a,,drop=FALSE]
  data.frame(n=nrow(g),calls=sum(g$physical_calls),ok=sum(a),errors=sum(g$status=="error"),
    missing=sum(g$status=="source_missing"),source_errors=sum(g$status=="source_error"),
    code0=sum(d$convergence==0),code1=sum(d$convergence==1),
    finite_sd=sum(d$finite_uncertainty%in%TRUE),boundary=sum(d$boundary%in%TRUE),
    low_curvature=sum(d$min_eigen<.002,na.rm=TRUE),restarts=sum(d$outer_restarts>0,na.rm=TRUE),
    screen_fallback=sum(!d$screen_ok,na.rm=TRUE),median_seconds=if(nrow(d))median(d$seconds)else NA_real_,
    max_seconds=if(nrow(d))max(d$seconds)else NA_real_,max_mb=if(nrow(d))max(d$peak_mb)else NA_real_)
}
options(width=240)
print(mark)
print(summary_rows(x))
for (k in list("experiment",c("experiment","setting"),c("experiment","setting","rate_id"))){
  stopifnot(kn_split_guard_active())
  print(do.call(rbind,lapply(split(x,interaction(x[k],drop=TRUE)),summary_rows)))
}
stopifnot(kn_split_guard_active())
