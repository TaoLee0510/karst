# L2D_A4_4.2: build choice, cell rows, places, pairs, stage C rows, counts. Rules: PLAN_L2d_AMENDMENT_4_r4, E1, FC.
suppressPackageStartupMessages({library(digest); library(matrixStats)})
base <- "results_local/l2d_a4_recompute"; out <- file.path(base, "out")
L <- readRDS(file.path(out, "long.rds")); m <- L$mem
FORMS <- c("U1","U2","U3","U4a","U4b"); MEM <- c("K0", FORMS, "Am", "Ad", "N", "T", "P")
# truth validity (own: record flag and truth-invalid cells; coupling: record flag)
tv <- read.delim("results/qualification/truth_invalid_cells.tsv", check.names = FALSE)
tv <- tv[tv$label == "truth-invalid at this design", ]
bad <- paste(tv$condition_id, tv$design_id, tv$generator, tv$measure, tv$rate_set)
hk <- c("11"="forecast_h1","26"="forecast_h2","70"="forecast_h3")
m$valid <- ifelse(m$lset == "own",
  m$scored %in% TRUE & !(paste(m$condition, m$design, m$generator, hk[as.character(m$horizon)], ifelse(m$rate=="r1","r1 control","main")) %in% bad),
  m$truth_valid %in% TRUE)
m$ok <- m$status == "ok" & is.finite(m$ls)
# wide unit table
ukey <- paste(m$dataset_id, m$arm, m$horizon)
u <- m[m$member == "K0", c("label","dataset_id","base","lset","group","level","rate","event","twin","generator","design","condition","seeds","arm","horizon","valid","scored","status")]
ui <- paste(u$dataset_id, u$arm, u$horizon)
for (x in MEM) { s <- m$member == x; j <- match(ui, ukey[s]); stopifnot(!anyNA(j))
  u[[paste0("ls_",x)]] <- m$ls[s][j]; u[[paste0("ok_",x)]] <- m$ok[s][j]; u[[paste0("st_",x)]] <- m$status[s][j]
  stopifnot(identical(u$valid, m$valid[s][j])) }
# ---- seeds, resamples
km_seed <- function(key) { h <- digest(paste0("karst_next|", key), algo = "sha256", serialize = FALSE)
  as.integer((strtoi(substr(h,1,4),16L)*65536 + strtoi(substr(h,5,8),16L)) %% (2^31-1)) }
cache <- new.env()
idx <- function(key, n, R) { k <- paste(key, n, R); if (!is.null(cache[[k]])) return(cache[[k]])
  set.seed(km_seed(key), kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  M <- matrix(sample.int(n, n*R, replace = TRUE), nrow = R); if (R <= 10000) assign(k, M, cache); M }
bsort <- function(v) v[order(names(v), method = "radix")]
boot <- function(v, key, R = 10000L) { v <- bsort(v); M <- idx(key, length(v), R); rowMedians(matrix(v[M], nrow = R)) }
pm <- function(d, b) { x <- tapply(d, b, mean); y <- as.vector(x); names(y) <- names(x); y }
q <- function(x, lev) unname(quantile(x, c((1-lev)/2, 1-(1-lev)/2), type = 7))
# ---- build choice
grp_of <- function(x) ifelse(x$lset == "cpl", "cpl", ifelse(x$rate == "r1", "r1", ifelse(x$group %in% c("bg-G","bg-MG"), x$group, "pool3")))
u$bgroup <- grp_of(u)
fold <- unique(u[, c("bgroup","base","seeds","twin")]); fold <- fold[fold$twin != "yes", c("bgroup","base","seeds")]; fold <- unique(fold)
fold$h <- vapply(paste0("L2A|fold|", fold$bgroup, "|", fold$base), digest, "", algo = "sha256", serialize = FALSE)
fold$sub <- ifelse(fold$bgroup == "cpl", fold$seeds, "all")
fold <- fold[order(fold$bgroup, fold$sub, fold$h, method = "radix"), ]
fold$fold <- ave(seq_len(nrow(fold)), fold$bgroup, fold$sub, FUN = function(i) rep_len(1:2, length(i)))
stopifnot(!anyDuplicated(fold[, c("bgroup","base")]))
builds <- NULL
for (g in c("pool3","r1","bg-G","bg-MG","cpl")) for (a in if (g=="r1") "both" else c("oracle","default")) {
  s <- u[u$bgroup == g & u$twin != "yes" & u$arm == a & u$valid & u$ok_Am & u$ok_Ad, ]
  v <- pm(s$ls_Ad - s$ls_Am, s$base); nu <- table(s$base)
  for (j in 1:2) { other <- fold$base[fold$bgroup == g & fold$fold == 3 - j]; w <- v[names(v) %in% other]
    med <- if (length(w)) median(w) else NA_real_
    b <- if (length(w) < 3 || med == 0) "Ad" else if (med > 0) "Ad" else "Am"
    builds <- rbind(builds, data.frame(group = g, arm = a, fold = j, n_bases_judged = sum(fold$bgroup == g & fold$fold == j), build = b,
      other_fold_median = med, other_fold_bases = length(w), other_fold_units = sum(nu[names(nu) %in% other]))) }
}
write.table(builds, file.path(out, "builds_mine.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write.table(fold[, c("bgroup","base","seeds","fold")], file.path(out, "folds_mine.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
# chosen build per unit
u$fold <- fold$fold[match(paste(u$bgroup, u$base), paste(fold$bgroup, fold$base))]; stopifnot(!anyNA(u$fold))
u$chosen <- builds$build[match(paste(u$bgroup, u$arm, u$fold), paste(builds$group, builds$arm, builds$fold))]; stopifnot(!anyNA(u$chosen))
saveRDS(list(u = u, fold = fold, builds = builds), file.path(out, "units.rds"))
# ---- cells and readings
LV <- c("str","m0p50","m0p25","p0p00","p0p25","hng")
CELLS <- c("own_pool3","own_lit1","own_lit2","own_lit3","own_r1","own_bg-G","own_bg-MG","own_iso","own_chr","own_ctx", paste0("cpl_", LV))
MAIN6 <- c("own_pool3", paste0("cpl_", LV[1:5]))
READ <- c("main","day11","day26","day70","default_arm","sim_abm_karst","sim_abm_alfak","build_Am","build_Ad","event_free","event_with","new10","old15")
in_cell <- function(cell) { if (startsWith(cell, "cpl_")) return(u$lset == "cpl" & u$level %in% sub("cpl_","",cell))
  s <- sub("own_","",cell)
  u$lset == "own" & switch(s, pool3 = u$bgroup == "pool3", lit1 = , lit2 = , lit3 = u$bgroup == "pool3" & u$rate == s,
    r1 = u$rate == "r1", "bg-G" = u$bgroup == "bg-G", "bg-MG" = u$bgroup == "bg-MG", u$bgroup == "pool3" & u$group == s) }
in_read <- function(x, r) { a <- if (r == "default_arm") c("default","both") else c("oracle","both")
  s <- x$arm %in% a
  if (grepl("^day", r)) s <- s & x$horizon == as.integer(sub("day","",r))
  if (grepl("^sim_", r)) s <- s & x$generator == sub("sim_","",r)
  if (r == "event_free") s <- s & x$event == "no"
  if (r == "event_with") s <- s & x$event == "yes"
  if (r == "new10") s <- s & x$seeds == "new"
  if (r == "old15") s <- s & x$seeds == "old"
  s }
astar <- function(x, r, col) { b <- if (r == "build_Am") rep("Am", nrow(x)) else if (r == "build_Ad") rep("Ad", nrow(x)) else x$chosen
  ifelse(b == "Am", x[[paste0(col,"_Am")]], x[[paste0(col,"_Ad")]]) }
# a table with scores A (chosen build) added, restricted to a list
mklist <- function(x, r, list, form = NULL) {
  x$ls_A <- astar(x, r, "ls"); x$ok_A <- astar(x, r, "ok")
  x <- x[x$valid, ]
  if (list == "main") x <- x[x$ok_K0 & x$ok_U1 & x$ok_U2 & x$ok_U3 & x$ok_U4a & x$ok_U4b & x$ok_A & x$ok_T, ]
  if (list == "fc53") x <- x[x[[paste0("ok_",form)]] & x$ok_K0 & x$ok_T, ]
  if (list == "second") { stopifnot(all(x$ok_P)); for (y in c("K0",FORMS,"Am","Ad","A","N","T")) { k <- !x[[paste0("ok_",y)]]; x[[paste0("ls_",y)]][k] <- x$ls_P[k] } }
  x }
wordf <- function(D, lo, hi, G, Glo, nb, minb) { if (nb < minb) return("not read")
  mg <- 0.10*G
  if (Glo > 0 && D > mg && lo > 0) "better" else if (Glo > 0 && D < -mg && hi < 0) "worse" else if (Glo > 0 && lo >= -mg && hi <= mg) "no difference" else if (lo > 0) "ahead, size open" else if (hi < 0) "behind, size open" else "not decided" }
marks <- read.delim("results_local/l2d_a4_dev/l2d_a4_start_marks.tsv")
dagger <- function(cell, form) startsWith(cell, "cpl_") && any(marks$form == form & marks$level == sub("cpl_","",cell))
rows <- list(); places <- list(); pairs <- list(); perbase <- list(); k <- 0L; kp <- 0L; kq <- 0L; kb <- 0L
PAIRS <- list(c("U1","U2"),c("U1","U3"),c("U1","U4a"),c("U1","U4b"),c("U3","U2"),c("U4a","U2"),c("U4b","U2"),c("U4a","U3"),c("U4b","U3"),c("U4b","U4a"))
for (cell in CELLS) { uc <- u[in_cell(cell), ]
 for (r in READ) { x0 <- uc[in_read(uc, r), ]; if (!nrow(x0)) next
  key <- paste("L2A|boot", cell, r, sep = "|")
  # form missing shares
  v0 <- x0[x0$valid & x0$ok_K0, ]
  share <- sapply(FORMS, function(f) if (nrow(v0)) mean(!v0[[paste0("ok_",f)]]) else NA_real_)
  for (ls_ in c("main","second","fc53")) for (q_ in c("A","B","C")) for (f in if (q_=="A") "K0" else FORMS) {
    if (ls_ == "fc53" && q_ != "C") next
    x <- mklist(x0, r, ls_, f); if (!nrow(x)) next
    X <- x[[paste0("ls_", f)]]; Y <- if (q_ == "C") x$ls_K0 else x$ls_A
    d <- pm(X - Y, x$base); g <- pm(x$ls_T - Y, x$base); gk <- pm(x$ls_T - x$ls_K0, x$base)
    nb <- length(d); D <- median(d); G <- median(g); GK <- median(gk)
    bd <- boot(d, key); bg <- boot(g, key); bk <- boot(gk, key)
    lev <- if (q_ == "C") 0.95 else 0.99; minb <- if (q_ == "C") 6 else 8
    ci <- q(bd, lev); gci <- q(bg, lev); c95 <- q(bd, 0.95); g95 <- q(bg, 0.95); kci <- q(bk, lev)
    w <- wordf(D, ci[1], ci[2], G, gci[1], nb, minb); w95 <- wordf(D, c95[1], c95[2], G, g95[1], nb, 6)
    wk <- wordf(D, ci[1], ci[2], GK, kci[1], nb, minb)
    sh <- if (q_ == "A") NA_real_ else share[[f]]
    if (q_ == "C" && !is.na(sh) && sh > 0.05) { w <- "fail"; w95 <- "fail"; wk <- "fail" }
    w2 <- NA_character_; D2lo <- D2hi <- G2lo <- G2hi <- NA_real_; dep <- NA
    if (cell %in% MAIN6 && r == "main" && ls_ == "main") { k2 <- paste0(key, "|200k")
      c2 <- q(boot(d, k2, 200000L), lev); h2 <- q(boot(g, k2, 200000L), lev)
      w2 <- wordf(D, c2[1], c2[2], G, h2[1], nb, minb); if (w == "fail") w2 <- "fail"
      D2lo <- c2[1]; D2hi <- c2[2]; G2lo <- h2[1]; G2hi <- h2[2]; dep <- w2 != w }
    k <- k + 1L
    rows[[k]] <- data.frame(cell = cell, reading = r, question = q_, list = ls_, form = f, key = key, n_units = nrow(x), n_base = nb,
      D = D, D_low = ci[1], D_high = ci[2], gamma = G, gamma_low = gci[1], gamma_high = gci[2], margin = 0.10*G, pct = 100*D/G,
      D_low95 = c95[1], D_high95 = c95[2], gamma_low95 = g95[1], gamma_high95 = g95[2], word = w, word95 = w95, share_no_form = sh,
      gamma_K = GK, gamma_K_low = kci[1], gamma_K_high = kci[2], word_K = wk, D_low_200k = D2lo, D_high_200k = D2hi, gamma_low_200k = G2lo,
      gamma_high_200k = G2hi, word_200k = w2, depends = dep, dagger = if (f == "K0") FALSE else dagger(cell, f),
      fewer10 = nb < 10)
    kb <- kb + 1L; t_ <- table(x$base); perbase[[kb]] <- data.frame(cell = cell, reading = r, question = q_, list = ls_, form = f, base = names(t_), units = as.vector(t_))
  }
  # places against N and P
  for (ls_ in c("main","second")) { x <- mklist(x0, r, ls_); if (!nrow(x)) next
    for (mb in c("K0",FORMS,"A","Am","Ad","T")) { if (mb %in% c("Am","Ad")) s <- x[[paste0("ok_",mb)]] else s <- rep(TRUE, nrow(x))
      for (ref in c("N","P")) { y <- x[s & (ls_ == "second" | x[[paste0("ok_",ref)]]), ]; if (!nrow(y)) next
        d <- pm(y[[paste0("ls_",mb)]] - y[[paste0("ls_",ref)]], y$base); ci <- q(boot(d, key), 0.95); kp <- kp + 1L
        places[[kp]] <- data.frame(cell = cell, reading = r, list = ls_, member = mb, ref = ref, n_units = nrow(y), n_base = length(d),
          n_lost = sum(s) - nrow(y), D = median(d), low = ci[1], high = ci[2], place = if (ci[1] > 0) "above" else if (ci[2] < 0) "below" else "not shown to differ") } } }
  # pairs of forms
  x <- mklist(x0, r, "main")
  if (nrow(x)) for (p in PAIRS) { d <- pm(x[[paste0("ls_",p[1])]] - x[[paste0("ls_",p[2])]], x$base); ci <- q(boot(d, key), 0.95); kq <- kq + 1L
    pairs[[kq]] <- data.frame(cell = cell, reading = r, x = p[1], y = p[2], n_units = nrow(x), n_base = length(d), D = median(d), low = ci[1], high = ci[2],
      sign = if (ci[1] > 0) "higher" else if (ci[2] < 0) "lower" else "no difference shown") }
 }
 cat(cell, "done", format(Sys.time()), "\n")
}
wt <- function(x, f) write.table(x, file.path(out, f), sep = "\t", quote = FALSE, row.names = FALSE)
wt(do.call(rbind, rows), "cells_mine.tsv"); wt(do.call(rbind, places), "place_mine.tsv"); wt(do.call(rbind, pairs), "pairs_mine.tsv"); wt(do.call(rbind, perbase), "units_per_base_mine.tsv")
