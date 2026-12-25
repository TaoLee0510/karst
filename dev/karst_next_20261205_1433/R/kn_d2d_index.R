# O-L1d R1. Pure planning and verification on guarded development rows.
d2d_settings <- c("A1","A2","A3","A4","B1","B2","C1","C2","D1","D2")
d2d_primary <- c("A2","B1","C1","D2")
d2d_rates <- c("lit1","lit2","lit3","lit4","r1")
d2d_class <- c("A-empty","A-acting","B","C")
d2d_sha <- function(x) digest::digest(x, algo="sha256", serializeVersion=2L)
d2d_key_hash <- function(kind, key) vapply(paste0("karst_next|OL1d|",kind,"|",key),
  digest::digest, "", algo="sha256", serialize=FALSE, USE.NAMES=FALSE)
d2d_one <- function(x) { stopifnot(is.data.frame(x),nrow(x)==1L); x }
d2d_match <- function(a,b,cols) {
  for (k in cols) if (is.null(a[[k]]) || !identical(as.character(a[[k]]),as.character(b[[k]])))
    stop("O-L1d key mismatch in ",k,call.=FALSE)
}
d2d_n <- function(rate,n) {
  stopifnot(sum(n)==length(rate), all(table(factor(rate,levels=d2d_rates))==n))
}
d2d_folds <- function(x) {
  b <- unique(x[c("split","block_id","base_seed")])
  stopifnot(nrow(b)==90L,!anyNA(b),!anyDuplicated(b$base_seed),all(table(b$block_id)==15L))
  b$fold_hash <- d2d_key_hash("fold",b$base_seed)
  b <- b[order(b$block_id,b$fold_hash,as.character(b$base_seed),method="radix"),]
  b$fold <- rep(1:5,18)
  stopifnot(all(table(b$fold)==18L),all(table(b$block_id,b$fold)==3L))
  rownames(b) <- NULL
  b
}
d2d_design <- function(ds,pops) {
  ds <- kn_run2_join_rates(ds,pops)
  ds$group <- km_group_of(ds$condition_id)
  x <- ds[ds$n_tp==2L & (ds$group %in% c("ctrl","flat") |
          (ds$group %in% "iso" & ds$rate_id!="lit4")),]
  # Three representative smoke indices: 1 iso, 901 null, 1918 lit4 null.
  x <- x[order(x$group!="iso",x$rate_id=="lit4",x$dataset_id,method="radix"),]
  p <- pops[match(x$population_id,pops$population_id),]
  d2d_match(x,p,c("population_id","base_seed","condition_id","generator","rate_id","set","split","t0"))
  stopifnot(!anyDuplicated(pops$population_id),!anyDuplicated(x$dataset_id),
            all(x$population_task==p$task),all(x$beta_own==KR2$beta_levels[x$rate_id]),
            all(x$split=="development"),all(kn_run2_id_ok(x$dataset_id)),all(kn_run2_id_ok(p$population_id)),
            all(x$dataset_id==paste(x$population_id,x$design_id,sep="__")),
            all(x$population_id==paste(x$generator,p$landscape_id,x$rate_id,sep="__")),
            all(p$landscape_id==sprintf("%s__S%d",x$condition_id,x$base_seed)))
  x$block_id <- p$block_id
  x$base_id <- x$base_seed
  x$pop_seed <- p$pop_seed
  x$effect <- kl1d_effect(x$condition_id)
  x$trial <- ifelse(x$group=="iso","iso","null")
  x$chunk <- seq_len(nrow(x))
  stopifnot(x$trial[1]=="iso",x$trial[901]=="null",x$rate_id[1918]=="lit4")
  iso <- x[x$trial=="iso",]; null <- x[x$trial=="null",]
  d2d_n(iso$rate_id,c(198,162,180,0,360))
  d2d_n(null$rate_id,c(234,225,198,243,360))
  stopifnot(length(unique(iso$base_seed[iso$rate_id!="r1"]))==23L,
            length(unique(iso$base_seed[iso$rate_id=="r1"]))==30L,
            length(unique(iso$condition_id))==4L,setequal(iso$effect,c("x1.3","x2")),
            setequal(null$group,c("ctrl","flat")),setequal(iso$generator,c("abm_karst","abm_alfak")),
            all(table(factor(null$interval_days,levels=c(11,26,70)))==420L),
            all(table(factor(iso$interval_days,levels=c(11,26,70)))==300L),
            length(intersect(unique(iso$base_seed),unique(null$base_seed)))==15L)
  b <- d2d_folds(x)
  x$fold <- b$fold[match(x$base_seed,b$base_seed)]
  stopifnot(!anyNA(x$fold))
  x
}
# Two-level factors. No optimal triple needs the fourth or later ID with
# the same factor pattern. Exhaust the remaining triples in radix order.
d2d_triple <- function(x) {
  x <- x[order(x$dataset_id,method="radix"),]
  cols <- c("generator","effect","reference_wide")
  stopifnot(nrow(x)>=3L,!anyNA(x[cols]),!anyDuplicated(x$dataset_id),all(x$n_wide>0L))
  ix <- split(seq_len(nrow(x)),x[cols],drop=TRUE)
  pool <- sort(unlist(lapply(ix,utils::head,3L),use.names=FALSE))
  triples <- combn(pool,3L)
  quality <- apply(triples,2L,function(i) sum(vapply(x[i,cols],function(v) length(unique(v)),0L)))
  x$dataset_id[triples[,which.max(quality)]]
}
d2d_allocate <- function(x) {
  iso <- x$trial=="iso"
  required <- c(286,206,136,272)
  stopifnot(nrow(x)==2160L,!anyDuplicated(x$dataset_id),sum(iso)==900L,
            all(table(factor(x$frame_class[iso],levels=d2d_class))==required),
            sum(iso & x$n_wide>0 & x$rate_id!="r1")==438L,
            all(x$frame_class[iso]==ifelse(x$n_wide[iso]==0,"A-empty",
              ifelse(!x$reference_wide[iso],"A-acting",ifelse(x$n_wide[iso]==1,"B","C")))),
            all(!x$reference_wide | x$n_wide>0L),all(x$n_wide[!iso]==0L))
  y <- x[iso & x$n_wide>0,]
  keys <- unlist(lapply(split(y,y$rate_id),d2d_triple),use.names=FALSE)
  x$pilot <- x$dataset_id %in% keys
  z <- x[order(x$dataset_id,method="radix"),]
  ids <- z$dataset_id[!duplicated(paste(z$rate_id,z$trial,z$frame_class))]
  x$identity_case <- x$dataset_id %in% ids
  x$mode_hash <- d2d_key_hash("modes",x$dataset_id)
  x$mode_case <- FALSE
  cells <- split(seq_len(nrow(x)),x[c("trial","rate_id","interval_days")],drop=TRUE)
  for (i in cells) {
    j <- i[1L]
    n <- if (iso[j]) 6L else (if (x$rate_id[j]=="lit4") 9L else 3L) + (x$interval_days[j]==11L)
    stopifnot(length(i)>=n)
    x$mode_case[i[order(x$mode_hash[i],x$dataset_id[i],method="radix")[seq_len(n)]]] <- TRUE
  }
  stopifnot(sum(x$pilot)==12L,sum(iso & x$identity_case)==16L,sum(!iso & x$identity_case)==5L,
            sum(x$mode_case & iso)==72L,sum(x$mode_case)==140L)
  d2d_n(x$rate_id[x$mode_case],rep(28,5))
  x
}
d2d_controls <- function(x) {
  row <- function(t,arm,v) {
    z <- kn_run2_rows(t,"fit",if (v=="default") "E2" else "D4","karst",arm,v)
    z$chunk <- t$chunk
    z
  }
  z <- rbind(row(x,"oracle","default"),row(x[x$rate_id!="r1",],"default","default"),
             row(x[x$rate_id!="lit4",],"oracle","B7b"))
  z$task <- seq_len(nrow(z))
  z$seed <- kn_run2_seed(z$seed_key)
  z$start <- ifelse(z$variant=="B7b","B7b","plain")
  z$cal_group <- paste(z$start,ifelse(z$arm=="both","r1",z$arm),sep="_")
  stopifnot(nrow(z)==5517L,!anyDuplicated(z$row_id),length(unique(z$cal_group))==5L)
  z
}
d2d_project <- function(z,v) {
  z$variant <- v
  z$row_id <- kn_run2_fit_id(z$dataset_id,"karst",z$arm,v)
  z$seed_key <- kn_run2_fit_seed_key(z$dataset_id,"karst",v)
  z$seed <- kn_run2_seed(z$seed_key)
  z
}
d2d_expand <- function(x,s) {
  stopifnot(identical(x$chunk,seq_len(nrow(x))),all(s$dataset_id==x$dataset_id[s$chunk]),
            nrow(s)==5517L,!anyDuplicated(s$row_id))
  for (k in c("trial","group","interval_days","fold","pilot","identity_case","mode_case"))
    s[[k]] <- x[[k]][s$chunk]
  s$control_id <- s$row_id
  s$control_seed <- s$seed
  s$control_variant <- s$variant
  s$control_key <- s$seed_key
  iso <- s$trial=="iso"
  d2d_n(s$rate_id[iso],c(594,486,540,0,720))
  d2d_n(s$rate_id[!iso],c(702,675,594,486,720))
  id <- s[s$identity_case,]
  stopifnot(sum(id$trial=="iso")==44L,sum(id$trial=="null")==13L,sum(s$pilot)==33L)
  id$task <- seq_len(nrow(id))
  expand <- function(z,experiment,settings) {
    z <- z[rep(seq_len(nrow(z)),each=length(settings)),]
    z$experiment <- experiment
    z$setting <- rep(settings,length.out=nrow(z))
    z$purpose <- "O-L1d"
    z <- d2d_project(z,paste0("L1d-",experiment,"-",z$setting,ifelse(z$start=="B7b","+B7b","")))
    z$action <- if (experiment=="Oracle") ifelse(x$n_wide[z$chunk]==0L,"alias","fit") else
                ifelse(z$setting=="A2","screen_required","fit")
    z
  }
  o <- expand(s[iso & s$arm!="default",],"Oracle",d2d_settings)
  a <- expand(s[iso | s$start=="plain",],"Adaptive",d2d_primary)
  v <- rbind(o,a)
  stopifnot(nrow(o)==18000L,sum(o$action=="fit")==12280L,sum(o$pilot)==240L,
            nrow(a)==18000L,sum(a$trial=="iso")==9360L,sum(a$pilot & a$action=="fit")==99L,
            sum(a$action=="screen_required")==4500L,sum(a$pilot & a$action=="screen_required")==33L,
            all(o$action[o$pilot]=="fit"),!anyDuplicated(v$row_id),all(kn_run2_id_ok(v$row_id)))
  v$task <- seq_len(nrow(v))
  # The source_* columns on logical and mode tasks always identify the control.
  # The physical result of a new fit is linked by row_id after collection.
  controls <- transform(s,experiment="Control",setting="control",action="replay")
  m <- rbind(controls[,names(v)],v)
  m <- m[m$mode_case & (m$trial=="iso" | m$start=="plain") &
           (m$experiment!="Oracle" | m$setting %in% c(d2d_primary,"D1")),]
  m$task <- seq_len(nrow(m))
  m$mode_set <- ifelse(m$experiment=="Oracle" | m$start=="B7b","extra","ordinary")
  m$start_key <- paste("karst_next","OL1d","starts",m$dataset_id,m$arm,sep="|")
  m$start_seed <- vapply(m$start_key,km_seed,integer(1),USE.NAMES=FALSE)
  stopifnot(sum(m$mode_set=="ordinary")==1260L,sum(m$mode_set=="extra")==1080L,!anyDuplicated(m$row_id))
  d2d_n(m$rate_id,c(550,550,550,280,410))
  list(screens=s,identity=id,logical=v,modes=m)
}
