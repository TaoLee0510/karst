# L2D_A4_4.2: counts in the groupings of the stored count tables, computed from my own unit table and the unit records.
base <- "results_local/l2d_a4_recompute"; out <- file.path(base,"out"); S_ <- file.path(base,"input/score_s2")
rd <- function(f) read.delim(file.path(S_,f), quote="", check.names=FALSE)
wt <- function(x, f) write.table(x, file.path(out,f), sep="\t", quote=FALSE, row.names=FALSE)
L <- readRDS(file.path(out,"long.rds")); m <- L$mem; chk <- L$chk; U <- readRDS(file.path(out,"units.rds"))$u
U$g2 <- ifelse(U$lset=="cpl", U$level, U$group)
MEM <- c("K0","U1","U2","U3","U4a","U4b","Am","Ad","N","T")
# units per base (main list, main reading)
pb <- read.delim(file.path(out,"units_per_base_mine.tsv")); pb <- pb[pb$reading=="main"&pb$question=="A"&pb$list=="main",]
s <- rd("a4_units_per_base.tsv"); j <- match(paste(s$cell,s$base), paste(pb$cell,pb$base))
cat("units_per_base rows", nrow(s), "mine same cells", sum(pb$cell %in% s$cell), "unmatched", sum(is.na(j)), "disagree", sum(pb$units[j]!=s$n_units, na.rm=TRUE), "\n")
# missing by cause
v <- U[U$valid,]
miss <- sapply(MEM[1:8], function(x) !v[[paste0("ok_",x)]])
cause <- sapply(MEM[1:8], function(x) ifelse(v[[paste0("ok_",x)]], NA, paste("outcome:", sub(":.*","",v[[paste0("st_",x)]]))))
kk <- rowSums(miss[,1:6])>0; am <- miss[,7]; ad <- miss[,8]
v$category <- ifelse(!kk&!am&!ad,"none", ifelse(kk&am&ad,"all", ifelse(kk&!am&!ad,"only KARST", ifelse(!kk&am&!ad,"only Am", ifelse(!kk&!am&ad,"only Ad", ifelse(!kk&am&ad,"Am and Ad", ifelse(kk&am,"KARST and Am","KARST and Ad")))))))
v$cause <- apply(cause,1,function(z) paste(sort(unique(z[!is.na(z)])), collapse=" | "))
v$n <- 1; v$tm <- as.integer(!v$ok_T)
a <- aggregate(cbind(n_units=n, T_missing=tm) ~ lset+g2+rate+arm+category+cause, v, sum)
names(a)[1:2] <- c("landscape_set","group")
wt(a, "missing_stored_layout_mine.tsv")
s <- rd("a4_missing.tsv"); s$cause[is.na(s$cause)] <- ""
k <- function(x) paste(x$landscape_set,x$group,x$rate,x$arm,x$category,x$cause,sep="/")
j <- match(k(s),k(a)); cat("missing rows stored", nrow(s), "mine", nrow(a), "unmatched stored", sum(is.na(j)), "mine", sum(!k(a) %in% k(s)), "n_units disagree", sum(a$n_units[j]!=s$n_units,na.rm=TRUE), "T_missing disagree", sum(a$T_missing[j]!=s$T_missing,na.rm=TRUE), "\n")
if (any(is.na(j))) { print(head(s[is.na(j),])); print(head(a[!k(a) %in% k(s),])) }
# alfak without a map
ds <- unique(U[,c("dataset_id","arm","lset","g2","rate")]); c2 <- merge(chk[chk$member %in% c("Am","Ad"),], ds, by=c("dataset_id","arm"))
c2$no <- !(c2$has_map %in% TRUE)
a <- aggregate(cbind(n_datasets=1, n_without=as.integer(c2$no)) ~ lset+g2+rate+arm+member, cbind(c2, one=1), sum)
a <- aggregate(list(n_datasets=rep(1,nrow(c2)), n_without=as.integer(c2$no)), list(landscape_set=c2$lset, group=c2$g2, rate=c2$rate, arm=c2$arm, build=c2$member), sum)
s <- rd("a4_alfak_nomap.tsv"); k <- function(x) paste(x$landscape_set,x$group,x$rate,x$arm,x$build); j <- match(k(s),k(a))
cat("alfak_nomap rows", nrow(s), "mine", nrow(a), "unmatched", sum(is.na(j)), "n_datasets disagree", sum(a$n_datasets[j]!=s$n_datasets), "n_without disagree", sum(a$n_without[j]!=s$n_without), "\n")
if (any(a$n_without[j]!=s$n_without)) print(head(cbind(s, mine=a$n_without[j])[a$n_without[j]!=s$n_without,]))
wt(a, "alfak_nomap_mine.tsv")
# failure shares
c3 <- merge(chk, unique(U[,c("dataset_id","arm","lset")]), by=c("dataset_id","arm"))
c3 <- c3[c3$member!="P",]; c3$member[c3$member=="K0"] <- "K0"
f <- aggregate(list(n_rows=rep(1,nrow(c3)), n_completed=as.integer(c3$done), n_engine_error=as.integer(c3$engine_error), n_outside_Rd=as.integer(c3$map_outside_Rd %in% 1 | (!is.na(c3$map_outside_Rd) & c3$map_outside_Rd>0)), n_fail_c=as.integer(c3$id_c %in% FALSE)), list(landscape_set=c3$lset, member=c3$member), sum)
s <- rd("a4_failshare.tsv"); k <- function(x) paste(x$landscape_set,x$member); j <- match(k(s),k(f))
cat("failshare rows", nrow(s), "mine", nrow(f), "unmatched", sum(is.na(j)))
for (v_ in c("n_rows","n_completed","n_engine_error","n_outside_Rd","n_fail_c")) cat(";", v_, "disagree", sum(f[[v_]][j]!=s[[v_]]))
cat("; share_engine disagree", sum(abs(f$n_engine_error[j]/f$n_rows[j]-s$share_engine)>1e-9), "; n_final = rows-completed disagree", sum(f$n_rows[j]-f$n_completed[j]!=s$n_final), "\n")
wt(f, "failshare_mine.tsv")
# item S and D from the records
fs <- list.files(file.path(base,"input"), "\\.rds$", recursive=TRUE, full.names=TRUE)
S <- list(); D <- c(0,0); n <- 0
for (fl in fs) { x <- readRDS(fl); for (r in x$records) { D <- D + c(r$item_d$n_compared, r$item_d$n_equal)
  if (!is.null(r$item_s) && nrow(r$item_s)) { n <- n+1; z <- r$item_s; S[[n]] <- data.frame(lset=r$id$landscape_set, ds=r$id$dataset_id, arm=r$arm, member=z$member, horizon=z$horizon, compared=z$compared, d=z$abs_diff) } } }
z <- do.call(rbind,S)
key <- paste(z$lset,z$member,z$ds,z$arm,z$horizon)
g <- data.frame(lset=z$lset, member=z$member)[!duplicated(key),]
cm <- tapply(z$compared, key, all); mx <- tapply(z$d, key, max, na.rm=TRUE)
g$compared <- cm[key[!duplicated(key)]]; g$max <- mx[key[!duplicated(key)]]
it <- aggregate(list(n_units_compared=as.integer(g$compared), max_abs=g$max), list(landscape_set=g$lset, member=g$member), function(x) if (is.integer(x)) sum(x) else max(x))
s <- rd("a4_items.tsv"); j <- match(paste(s$landscape_set,s$member), paste(it$landscape_set,it$member))
cat("items rows", nrow(s), "mine", nrow(it), "n_units_compared disagree", sum(it$n_units_compared[j]!=s$n_units_compared), "max_abs disagree", sum(abs(it$max_abs[j]-s$max_abs)>1e-12), "; item D pairs/equal", D[1], D[2], "\n")
wt(it, "items_mine.tsv")
# stored main lists against the scorer's unit table are not needed; near-bound list
print(read.delim(file.path(out,"near_bound_mine.tsv")))
