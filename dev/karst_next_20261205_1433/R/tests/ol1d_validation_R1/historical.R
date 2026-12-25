source("R/kn_boot_guard.R")
source("R/tests/ol1d_validation_R1/start.R")
kn_split_guard_start()
stopifnot(task=="historical",kn_split_guard_active())
paths <- list(RED=list(base=if(platform=="Linux")"." else "results_hpc/ol1d/ol1d_20261214/storage",
      folder="log/OL1d_20261214/storage_diagnostic.rPpYta4y",
      manifest="6a1e1f0b4077b6ab80c19ae0fb95173b23c2645bf1c2a14ce0337aeb85b25dcd"))
if(platform=="Darwin") paths$Mac <- list(base=".",folder="log/OL1d_20261214/storage_diagnostic.mx3usyCE",
      manifest="798e9d63a829a306dcabde8e0f5638e0bc608f67d0f002b60c140c70f9a1a5e7")
plain <- function(x)as.numeric(x)
sha <- function(p)digest::digest(file=p,algo="sha256")
attr_text <- function(x)paste(deparse(attributes(x),width.cutoff=500),collapse=" ")
for(site in names(paths)) {
  stopifnot(kn_split_guard_active())
  path <- paths[[site]]
  root <- file.path(path$base,path$folder)
  manifest <- file.path(root,"evidence.sha256")
  stopifnot(identical(sha(manifest),path$manifest))
  entries <- strsplit(readLines(manifest),"  ",fixed=TRUE)
  pins <- setNames(vapply(entries,`[[`,"",1L),vapply(entries,`[[`,"",2L))
  files <- c("attributes.tsv","events.tsv","one_ulp_illustration.tsv","predicates.tsv",
             "products.tsv","states.tsv","status.tsv","runtime.log")
  stopifnot(identical(names(pins),file.path(path$folder,files)),
            identical(unname(pins),vapply(file.path(root,files),sha,"",USE.NAMES=FALSE)))
  read_synthetic <- function(name) {
    stopifnot(kn_split_guard_active(),name %in% files)
    x <- read.delim(file.path(root,name),colClasses="character")
    stopifnot(!"split" %in% names(x))
    x
  }
  S <- read_synthetic("states.tsv"); A <- read_synthetic("attributes.tsv")
  F <- read_synthetic("predicates.tsv"); E <- read_synthetic("events.tsv")
  T <- read_synthetic("products.tsv")
  stopifnot(nrow(F)==57L,!anyDuplicated(F$id),nrow(S)==684L,nrow(T)==5472L)
  cases <- states <- list()
  for(j in seq_len(nrow(F))) {
    stopifnot(kn_split_guard_active())
    f <- F[j,]; id <- f$id
    s <- S[S$id==id,]; t <- T[T$id==id,]; aa <- A[A$id==id,]
    orig <- E[E$id==id & E$phase=="original_ol1d_summary",]
    stopifnot(nrow(orig)==1L,identical(s$index,as.character(1:12)),
              !anyDuplicated(s$label),nrow(t)==96L,identical(t$label,rep(s$label,8L)),
              identical(as.integer(t$column),rep(1:8,each=12)))
    label_ok <- identical(s$label,s$summary_label)
    x <- list(labels=s$label,selected=as.logical(s$expected_selected),
       X=matrix(plain(t$x_hex),12,8),g=plain(s$g_hex),b=plain(t$b_hex[seq(1,96,12)]),
       sigma=plain(unique(s$sigma_hex)))
    stopifnot(length(x$sigma)==1L,identical(plain(t$b_hex),rep(x$b,each=12)))
    public_old <- public_new <- stat_ok <- TRUE
    max_pair <- max_q <- 0
    if(any(x$selected)) {
      previous_e <- plain(s$stored_e); machine_e <- plain(s$blas_e)
      stored_sel <- as.logical(s$stored_selected)
      # Recreate the two archived attribute-only plants and check the exact representation.
      if(f$plant=="mask_attribute")names(stored_sel) <- s$label
      if(f$plant=="residual_attribute")names(previous_e) <- s$label
      stopifnot(identical(aa$fingerprint[aa$field=="saved_e"],fingerprint(previous_e)),
                identical(aa$fingerprint[aa$field=="stored_selected"],fingerprint(stored_sel)),
                identical(as.numeric(machine_e),x$g-plain(s$blas_trend)),
                identical(as.numeric(s$tmb_e),x$g-plain(s$tmb_trend)))
      public_old <- label_ok && identical(x$selected,stored_sel) &&
        isTRUE(all.equal(machine_e,previous_e,tolerance=1e-12))
      # q is archived per row. Other two columns are reconstructed from the native
      # density at the archived TMB residual; the helper tests their finiteness.
      stat <- matrix(0,12,3)
      probe <- ns$ol1d_probe(f$setting,as.integer(f$order))
      for(i in which(x$selected)) {
        stopifnot(kn_split_guard_active())
        stat[i,] <- probe$report(c(plain(s$tmb_e[i]),log(x$sigma)))$jet[11:13]
      }
      stat[x$selected,1] <- plain(s$precision_stored[x$selected])
      a <- list(selected=stored_sel,e=previous_e,stat=stat)
      helper <- ns$ol1d_storage_ok(x,a,machine_e)
      public_new <- label_ok && helper
      q <- vapply(seq_len(nrow(s)),function(i) if(x$selected[i])
        reference(f$setting,plain(s$tmb_e[i]),x$sigma)[["q"]] else 1/x$sigma^2,0)
      qe <- scaled(plain(s$precision_stored),q)
      max_q <- max(qe)
      stat_ok <- identical(s$precision_stored,s$precision_rebuilt_tmb) && all(qe<=1e-7)
      pair <- abs(as.numeric(previous_e)-machine_e)
      ub <- 2*plain(s$absolute_budget)
      max_pair <- max(pair/ub)
      states[[id]] <- data.frame(id=id,index=1:12,label=s$label,
        old_target_hex=s$blas_e,saved_hex=s$stored_e,pair_delta=pair,
        pair_budget=ub,within=pair<=ub,relative_precision_error=qe)
    }
    stopifnot(identical(public_old,orig$status=="ok"),
              public_new==(f$plant %in% c("none","stale_precision")),
              if(f$plant=="stale_precision")!stat_ok else TRUE)
    if(f$plant=="none")stopifnot(stat_ok,max_pair<=1,f$locate_status=="ok")
    cases[[id]] <- data.frame(id=id,plant=f$plant,public_old=public_old,
       archived=orig$status,raw_error=orig$error,corrected=public_new,
       labels_exact=label_ok,independent_precision_ok=stat_ok,
       max_pair_budget_fraction=max_pair,max_precision_error=max_q)
  }
  cases <- do.call(rbind,cases)
  valid <- cases$plant=="none"
  recovered <- sum(valid & !cases$public_old & cases$corrected)
  save_table(cases,paste0("archive_",site,"_cases"))
  save_table(do.call(rbind,states),paste0("archive_",site,"_states"))
  cat(site,path$manifest,"records",nrow(cases),"valid",sum(valid),"recovered",recovered,"\n")
  stopifnot(sum(valid)==50L,sum(cases$corrected[valid])==50L,recovered==if(site=="RED")13L else 0L)
}
