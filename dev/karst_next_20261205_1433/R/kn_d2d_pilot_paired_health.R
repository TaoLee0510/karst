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
# This local diagnostic never reads scores, latent vectors or selections.
stopifnot(n==372L,all(ok),all(x$physical_calls==1),all(x$source_status=="ok"),
          identical(argv[2],"b9efc02f3249860480a9999bdb5d0c6809fb0709798f9da3c41b6a3f4821879e"),
          identical(argv[3],"ad0f1e739d55f53d073c5a3f04beb2829ed66c09c2c3b0374172ea5d9c48cfd2"),
          identical(mark[5],"6f499addea584c74ff928a1710ac6648b3312b7ad1f6ae4de4a5f7305e9e719b"))
pair_cols <- c("dataset_id","arm","start","rate_id")
stopifnot(!anyNA(x[pair_cols]))
c0 <- x[x$experiment=="Control",,drop=FALSE]
cand <- x[x$experiment!="Control",,drop=FALSE]
key <- function(t)do.call(paste,c(t[pair_cols],sep="|"))
ref <- key(c0)
stopifnot(!anyDuplicated(ref),nrow(c0)==33L,all(c0$setting=="control"),
          !anyDuplicated(cand[c(pair_cols,"experiment","setting")]))
j <- match(key(cand),ref)
stopifnot(!anyNA(j),all(vapply(pair_cols,function(k)identical(cand[[k]],c0[[k]][j]),TRUE)))
cand$ref_code <- c0$convergence[j]
cand$pair <- j
cand$primary <- cand$setting%in%c("A2","B1","C1","D2")
stopifnot(length(unique(j))==33L,all(table(j[cand$experiment=="Adaptive"])==3),
          length(unique(j[cand$experiment=="Oracle"]))==24L,
          all(table(j[cand$experiment=="Oracle"])==10L),
          all(cand$arm[cand$experiment=="Oracle"]!="default"))
stats <- function(d) {
  stopifnot(kn_split_guard_active())
  a <- d$convergence==1L; b <- d$ref_code==1L
  data.frame(N=nrow(d),n_fit_1=sum(a),n_ref_1=sum(b),both_1=sum(a&b),
             fit_only=sum(a&!b),ref_only=sum(!a&b),both_0=sum(!a&!b),
             fit_only_pairs=length(unique(d$pair[a&!b])),
             fit_only_ids=length(unique(d$dataset_id[a&!b])))
}
options(width=200)
for(k in list("experiment",c("experiment","setting"),c("experiment","rate_id"),
              c("experiment","start"),c("experiment","arm"))){
  stopifnot(kn_split_guard_active())
  print(do.call(rbind,lapply(split(cand,interaction(cand[k],drop=TRUE)),stats)))
}
cat("All candidate calls, counting a shared reference once per comparison\n")
print(stats(cand))
cat("Primary settings only\n")
print(stats(cand[cand$primary,]))
cat("All 372, one row per physical call\n")
print(table(x$convergence,x$min_eigen<.002,x$projected_gradient>.05,useNA="ifany"))
print(table(x$convergence,x$boundary,useNA="ifany"))
print(table(x$convergence,x$warnings>0,useNA="ifany"))
print(c(unique_controls_code1=sum(c0$convergence==1),
   unique_ids_with_code1=length(unique(x$dataset_id[x$convergence==1])),
   unique_controls_with_any_new=length(unique(j[cand$convergence==1&cand$ref_code==0])),
   nonfinite_gradient=sum(!is.finite(x$projected_gradient)),nonfinite_eigen=sum(!is.finite(x$min_eigen))))
stopifnot(kn_split_guard_active())
