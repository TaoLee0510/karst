# L2D_A4_4.2: lines, overall answers, single answer, first lines, stage C rows, counts.
suppressPackageStartupMessages({library(digest); library(matrixStats)})
base <- "results_local/l2d_a4_recompute"; out <- file.path(base, "out")
wt <- function(x, f) write.table(x, file.path(out, f), sep = "\t", quote = FALSE, row.names = FALSE)
C <- read.delim(file.path(out,"cells_mine.tsv"), check.names = FALSE); P <- read.delim(file.path(out,"place_mine.tsv"), check.names = FALSE)
FORMS <- c("U1","U2","U3","U4a","U4b"); LV <- c("str","m0p50","m0p25","p0p00","p0p25")
MAIN6 <- c("own_pool3", paste0("cpl_", LV))
g <- function(cell, r, q_, f, ls_ = "main") { s <- C[C$cell==cell & C$reading==r & C$question==q_ & C$form==f & C$list==ls_, ]; if (nrow(s)) s else NULL }
# ---- lines
phr <- c("better"="forecasts better than","worse"="forecasts worse than","no difference"="forecasts no differently from","ahead, size open"="is ahead of","behind, size open"="is behind","not decided"="is not decided against")
part <- function(who, w, against, nb, sh) { if (w == "fail") return(sprintf("The form has no forecast on %.1f%% of the data where the default has one, so the two are not compared.", 100*sh))
  if (w == "not read") return(sprintf("%s is not read against %s: too few base landscapes (%d).", who, against, nb))
  s <- paste(who, phr[[w]], against); if (w %in% c("ahead, size open","behind, size open")) s <- paste0(s, ", size open")
  if (w == "no difference") s <- paste(s, "(to within 10% of the possible gain)"); paste0(s, ".") }
reason <- function(b, a, c_) { if (b != "better") return("")
  if (a %in% c("better","ahead, size open")) "The advantage is not the form's alone: the default has one too." else
  if (c_ == "better" && a %in% c("no difference","worse","behind, size open")) "The form makes the difference." else
  if (c_ == "better") "The form adds to the forecast; how much of the lead over alfak is the default's own is not known." else "The form is not shown to make the difference." }
np <- function(cell, r, ls_, mb) { s <- P[P$cell==cell & P$reading==r & P$list==ls_ & P$member==mb & P$ref=="N", ]; if (!nrow(s)) return("")
  c(above="and it is above the neutral forecast", below="but it is worse than assuming equal fitness", "not shown to differ"="but it is not shown to be better than assuming equal fitness")[[s$place]] }
B <- C[C$question=="B" & C$list %in% c("main","second"), ]; lines <- vector("list", nrow(B))
for (i in seq_len(nrow(B))) { b <- B[i, ]; a <- g(b$cell,b$reading,"A","K0",b$list); cc <- g(b$cell,b$reading,"C",b$form,b$list)
  pb <- part("With this form KARST", b$word, "alfak", b$n_base, b$share_no_form)
  pa <- part("The default", a$word, "alfak", a$n_base, NA); pc <- part("The form", cc$word, "the default", cc$n_base, cc$share_no_form)
  rs <- reason(b$word, a$word, cc$word); lead <- c("better","ahead, size open")
  nb_ <- if (b$word %in% lead) np(b$cell,b$reading,b$list,b$form) else ""; na_ <- if (a$word %in% lead) np(b$cell,b$reading,b$list,"K0") else ""
  txt <- if (b$word == "not read") pb else trimws(paste(pb, pa, pc, rs))
  lines[[i]] <- data.frame(cell=b$cell, reading=b$reading, list=b$list, form=b$form, word_B=b$word, word_A=a$word, word_C=cc$word, reason=rs,
    neutral_form=nb_, neutral_default=na_, dagger=b$dagger, line=txt) }
wt(do.call(rbind, lines), "lines_mine.tsv")
# ---- overall
ans <- function(w) { K <- sum(w != "not read"); b <- sum(w=="better"); wn <- sum(w %in% c("worse","behind, size open")); uu <- sum(w %in% c("ahead, size open","not decided"))
  a <- if (K==0) "No answer" else if (b==6) "Yes" else if (b>=1 && wn>=1) "It depends on the landscape" else if (b>=1) "In part" else if (uu>=1 || K<6) "Not shown" else "No"
  data.frame(K=K, better=b, worse_or_behind=wn, ahead_or_not_decided=uu, answer=a) }
over <- NULL
words <- function(q_, f) sapply(MAIN6, function(c_) g(c_,"main",q_,f)$word)
daggered <- function(f) sapply(MAIN6, function(c_) g(c_,"main","B",f)$dagger)
for (q_ in c("B","A","C")) for (f in if (q_=="A") "K0" else FORMS) { w <- words(q_,f)
  keep <- if (q_=="A") rep(TRUE,6) else !daggered(f)
  for (v in c("all","without_marked")) { ww <- if (v=="all") w else w[keep]; if (!length(ww)) ww <- "not read"
    over <- rbind(over, data.frame(question=q_, form=f, set=v, ans(ww), better_cells=paste(names(ww)[ww=="better"],collapse=";"),
      not_read_cells=paste(names(ww)[ww=="not read"],collapse=";"), marked_cells=paste(MAIN6[!keep],collapse=";"))) } }
wt(over, "overall_mine.tsv")
ord <- c("Yes","In part","It depends on the landscape","Not shown","No","No answer")
single <- NULL
for (v in c("all","without_marked")) { s <- over[over$question=="B" & over$set==v, ]; best <- ord[min(match(s$answer, ord))]
  single <- rbind(single, data.frame(set=v, answer=best, forms=paste(s$form[s$answer==best],collapse=";"), others=paste(paste0(s$form,"=",s$answer)[s$answer!=best],collapse=";"))) }
wt(single, "single_mine.tsv")
# ---- first lines
fl <- NULL; add <- function(kind, cell, q_, f, mainv, other) fl <<- rbind(fl, data.frame(kind=kind, cell=cell, question=q_, form=f, main=mainv, other=other))
for (c_ in MAIN6) for (q_ in c("A","B","C")) for (f in if (q_=="A") "K0" else FORMS) { m0 <- g(c_,"main",q_,f)
  for (r in c("default_arm","event_free","sim_abm_karst","build_Am","build_Ad")) { s <- g(c_,r,q_,f); if (!is.null(s) && s$word != m0$word) add(r,c_,q_,f,m0$word,s$word) }
  s <- g(c_,"main",q_,f,"second"); if (s$word != m0$word) add("second_list",c_,q_,f,m0$word,s$word)
  s <- g(c_,"new10",q_,f); if (!is.null(s) && sign(s$D) != sign(m0$D)) add("new10_sign",c_,q_,f,sign(m0$D),sign(s$D))
  if (isTRUE(as.logical(m0$depends))) add("depends_on_draw",c_,q_,f,m0$word,m0$word_200k) }
wt(fl, "firstlines_mine.tsv")
# ---- near bounds (main cells, main list; bounds 0, -m, +m)
nr <- C[C$cell %in% MAIN6 & C$reading=="main" & C$list=="main", ]
near <- do.call(rbind, lapply(seq_len(nrow(nr)), function(i) { r <- nr[i,]; ends <- c(r$D_low, r$D_high); bnd <- c(0, -r$margin, r$margin)
  d <- min(abs(outer(ends, bnd, "-"))); dg <- abs(r$gamma_low)
  if (d < 0.005 || dg < 0.005) data.frame(cell=r$cell, question=r$question, form=r$form, word=r$word, word_200k=r$word_200k) }))
if (!is.null(near)) wt(near, "near_bound_mine.tsv")
cat("near", NROW(near), "firstlines", NROW(fl), "lines", length(lines), "\n")
# ---- stage C's 20 rows
U <- readRDS(file.path(out,"units.rds"))$u
km_seed <- function(key) { h <- digest(paste0("karst_next|", key), algo="sha256", serialize=FALSE)
  as.integer((strtoi(substr(h,1,4),16L)*65536 + strtoi(substr(h,5,8),16L)) %% (2^31-1)) }
sc <- NULL
for (f in c("U2","U3","U4a","U4b")) for (lv in LV) {
  x0 <- U[U$lset=="cpl" & U$level==lv & U$seeds=="old" & U$event=="no" & U$arm=="oracle" & U$valid, ]
  sh <- mean(!x0[[paste0("ok_",f)]][x0$ok_K0])
  x <- x0[x0[[paste0("ok_",f)]] & x0$ok_K0 & x0$ok_T, ]
  m1 <- function(v) { a <- tapply(v, x$base, mean); a[order(names(a), method="radix")] }
  d <- m1(x[[paste0("ls_",f)]] - x$ls_K0); gm <- m1(x$ls_T - x$ls_K0); n <- length(d)
  set.seed(km_seed(paste0("L2F|boot|",f,"-U0|l2d_cpl|",lv,"|oracle|lit2|none|all|log_score")), kind="Mersenne-Twister", normal.kind="Inversion", sample.kind="Rejection")
  M <- matrix(sample.int(n, n*10000, replace=TRUE), nrow=10000)
  ci <- unname(quantile(rowMedians(matrix(as.vector(d)[M],10000)), c(.025,.975), type=7)); gi <- unname(quantile(rowMedians(matrix(as.vector(gm)[M],10000)), c(.025,.975), type=7))
  D <- median(d); G <- median(gm); mg <- 0.1*G
  w <- if (gi[1] > 0 && D < -mg && ci[2] < 0) "cost" else if (gi[1] > 0 && D > mg && ci[1] > 0) "help" else if (gi[1] > 0 && ci[1] >= -mg && ci[2] <= mg) "none" else "open"
  row <- if (sh > 0.05) "fail" else if (n < 6) "open (counts)" else w
  sc <- rbind(sc, data.frame(form=f, level=lv, n_units=nrow(x), n_base=n, fewer_than_10_bases=n<10, D=D, D_low=ci[1], D_high=ci[2], gamma=G, gamma_low=gi[1], gamma_high=gi[2], margin=mg, ratio=D/G, word=w, row=row, share=sh)) }
wt(sc, "stagec_mine.tsv")
# ---- counts
u <- U; u$bk <- ifelse(u$lset=="cpl", paste0("cpl_",u$level), u$bgroup)
karst_missing <- !(u$ok_K0 & u$ok_U1 & u$ok_U2 & u$ok_U3 & u$ok_U4a & u$ok_U4b)
u$pattern <- paste0("karst", as.integer(karst_missing), "_am", as.integer(!u$ok_Am), "_ad", as.integer(!u$ok_Ad))
wt(as.data.frame(table(cell=u$bk[u$valid], arm=u$arm[u$valid], pattern=u$pattern[u$valid])), "missing_mine.tsv")
L <- readRDS(file.path(out,"long.rds")); k <- L$chk; mm <- L$mem
id <- unique(u[, c("label","dataset_id","bk","arm")]); k <- merge(k, id, by=c("label","dataset_id","arm"))
wt(as.data.frame(table(cell=k$bk, arm=k$arm, member=k$member, has_map=k$has_map, engine_error=k$engine_error, useNA="ifany")), "checks_counts_mine.tsv")
ds <- unique(mm[mm$member %in% c("Am","Ad","K0") , c("label","dataset_id","arm","member","status")])
ds$cause <- sub(":.*","",ds$status); wt(as.data.frame(table(label=ds$label, arm=ds$arm, member=ds$member, cause=ds$cause)), "status_counts_mine.tsv")
