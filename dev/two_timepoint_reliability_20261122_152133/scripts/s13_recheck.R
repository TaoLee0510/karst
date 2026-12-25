# Step 13: independent recomputation of the final tables (local). Written
# separately from s06_score.R / score_lib.R: it rebuilds rows from
# p1/collect/ and p1/inventory/, recomputes the score formula, the
# denominators, the fold parameters (s, w, pi), the fold aggregation, the
# coverage and fallback counts, W, the D1-D4 conditions, the probability sums
# and the step 08 / 09 headline numbers, and compares each with the delivered
# table. Then hashes every output file.
#   Rscript scripts/s13_recheck.R
# Writes manifest/recheck.tsv and manifest/output_sha256.tsv
suppressPackageStartupMessages(library(jsonlite))
cfg <- fromJSON("manifest/config.json")
out <- list()
chk <- function(part, item, recomputed, delivered, tol = 1e-10, table = NA_character_) {
  rc <- suppressWarnings(as.numeric(recomputed)); dl <- suppressWarnings(as.numeric(delivered))
  pass <- if (!is.na(rc) && !is.na(dl)) abs(rc - dl) <= tol else identical(as.character(recomputed), as.character(delivered))
  out[[length(out) + 1L]] <<- data.frame(part = part, item = item, recomputed = format(recomputed, digits = 12),
                                         delivered = format(delivered, digits = 12), tolerance = tol, pass = pass,
                                         table = table, stringsAsFactors = FALSE)
}
## ---------- rows from the collect files ----------
ft <- read.delim("p1/inventory/future_targets.tsv", stringsAsFactors = FALSE)
cols <- lapply(list.files("p1/collect", pattern = "\\.rds$", full.names = TRUE), readRDS)
names(cols) <- vapply(cols, `[[`, "", "traj_id")
src_of <- setNames(ft$source, ft$traj_id)
logscore <- function(tg, nE, f, pi) {          # per readable cell, natural log
  if (is.null(f)) return(NA_real_)
  QE <- (1 - pi) * (0.99 * f$q + 0.01 / nE); QO <- pi + (1 - pi) * 0.99 * f$u
  (sum(tg$yE * log(QE)) + if (tg$y_other > 0) tg$y_other * log(QO) else 0) / tg$cells
}
getf <- function(tg, m, block = "all") {
  if (m == "P") return(tg$P)
  tg$forecast[[m]][[block]]
}
mixf <- function(a, b, w) if (is.null(a) || is.null(b)) NULL else
  list(q = (1 - w) * a$q + w * b$q, u = (1 - w) * a$u + w * b$u)
tag <- function(s) c("0" = "N", "0.1" = "S0.10", "0.25" = "S0.25", "0.5" = "S0.50", "1" = "K")[[as.character(s)]]
RW <- list(); TG <- list()
for (cc in cols) for (tg in cc$targets) if (tg$kind == "future" && tg$window == "main") {
  k <- paste(cc$traj_id, tg$target_uid, sep = "|")
  TG[[k]] <- c(tg, nE = cc$nE)
  RW[[k]] <- data.frame(key = k, traj = cc$traj_id, source = unname(src_of[cc$traj_id]), uid = tg$target_uid,
                        days = tg$days, cells = tg$cells, y_other = tg$y_other, stringsAsFactors = FALSE)
}
R <- do.call(rbind, RW)
chk("06", "main-window origin x target rows", nrow(R), 440, 0)
chk("06", "main-window targets (source, uid)", nrow(unique(R[, c("source", "uid")])), 62, 0)
lev <- function(df, v) {                        # rows -> targets -> sources -> mean
  df <- df[is.finite(df[[v]]), , drop = FALSE]
  if (!nrow(df)) return(list(mean = NA_real_, src = numeric(0)))
  tm <- tapply(df[[v]], paste(df$source, df$uid, sep = "#"), mean)
  ts <- sub("#.*", "", names(tm))
  sm <- tapply(tm, ts, mean)
  list(mean = mean(sm), src = sm)
}
ok_all <- function(k) all(vapply(c("N", "S0.10", "S0.25", "S0.50", "K"), function(m) !is.null(getf(TG[[k]], m)), TRUE))
R$all_ok <- vapply(R$key, ok_all, TRUE)
R$KN_ok <- vapply(R$key, function(k) !is.null(getf(TG[[k]], "N")) && !is.null(getf(TG[[k]], "K")), TRUE)
pi_rows <- function(df) { df$r <- df$y_other / df$cells; min(max(lev(df, "r")$mean, 0.001), 0.999) }
pick <- function(vals, sc) { v <- vapply(vals, sc, 0); vals[which(v >= max(v) - 1e-12)[1]] }
srcs <- sort(unique(R$source))
F <- list(); T <- list()
for (H in srcs) {
  tr <- R[R$source != H, ]; pi <- pi_rows(tr)
  trs <- tr[tr$all_ok, ]
  s <- pick(cfg$candidate$s_grid, function(s) { trs$x <- vapply(trs$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], tag(s)), pi), 0); lev(trs, "x")$mean })
  trw <- tr[tr$KN_ok, ]
  w <- pick(seq(0, 1, by = cfg$W$w_grid_step), function(w) { trw$x <- vapply(trw$key, function(k)
    logscore(TG[[k]], TG[[k]]$nE, mixf(getf(TG[[k]], "N"), getf(TG[[k]], "K"), w), 0.5), 0); lev(trw, "x")$mean })
  F[[H]] <- c(s = s, w = w, pi = pi)
  te <- R[R$source == H, ]
  for (m in c("N", "K", "P")) te[[m]] <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], m), pi), 0)
  te$S <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], tag(s)), pi), 0)
  te$W <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, mixf(getf(TG[[k]], "N"), getf(TG[[k]], "K"), w), pi), 0)
  te$Sb1 <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], tag(s), "b1"), pi), 0)
  te$Nb1 <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], "N", "b1"), pi), 0)
  te$Sb2 <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], tag(s), "b2"), pi), 0)
  te$Nb2 <- vapply(te$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], "N", "b2"), pi), 0)
  T[[H]] <- te
}
T <- do.call(rbind, T)
T$pair <- is.finite(T$S) & T$KN_ok
fo <- read.delim("p1/scores/folds.tsv", stringsAsFactors = FALSE)
for (H in srcs) for (v in c("s", "w", "pi")) chk("06", paste("fold", H, v), F[[H]][[v]], fo[[v]][fo$source == H], 1e-12, "p1/scores/folds.tsv")
MP <- T[T$pair, ]
dv <- fromJSON("p1/dev_verdict.json")
d <- function(a, b) { x <- MP; x$z <- x[[a]] - x[[b]]; lev(x, "z") }
SN <- d("S", "N"); SK <- d("S", "K"); SP <- d("S", "P"); SW <- d("S", "W"); NP <- d("N", "P"); WN <- d("W", "N"); KN <- d("K", "N")
b1 <- d("Sb1", "Nb1"); b2 <- d("Sb2", "Nb2")
chk("07", "D2 S-N fold mean", SN$mean, dv$conditions$D2_SN$value, 1e-10, "p1/dev_verdict.json")
chk("07", "D2 S-K fold mean", SK$mean, dv$conditions$D2_SK$value, 1e-10, "p1/dev_verdict.json")
chk("07", "D2 S-P fold mean", SP$mean, dv$conditions$D2_SP$value, 1e-10, "p1/dev_verdict.json")
chk("07", "S-W fold mean", SW$mean, dv$SW, 1e-10, "p1/dev_verdict.json")
chk("07", "N-P fold mean", NP$mean, dv$NP, 1e-10, "p1/dev_verdict.json")
chk("07", "W-N fold mean", WN$mean, dv$WN, 1e-10, "p1/dev_verdict.json")
chk("07", "K-N fold mean", KN$mean, dv$KN, 1e-10, "p1/dev_verdict.json")
chk("07", "D3 sources with S-N > 0", sum(SN$src > 0), dv$conditions$D3_majority_SN$value, 0, "p1/dev_verdict.json")
chk("07", "D3 seed block 1 S-N", b1$mean, dv$conditions$D3_seed_block_1$value, 1e-10, "p1/dev_verdict.json")
chk("07", "D3 seed block 2 S-N", b2$mean, dv$conditions$D3_seed_block_2$value, 1e-10, "p1/dev_verdict.json")
den <- unique(ft[ft$window == "main" & ft$target_status == "ok", c("source", "target_uid")])
cov_t <- nrow(merge(den, unique(data.frame(source = MP$source, target_uid = MP$uid)))) / nrow(den)
cv <- read.delim("p1/scores/coverage.tsv", stringsAsFactors = FALSE)
chk("07", "D4 target coverage", cov_t, cv$target_coverage[cv$source == "all"], 1e-12, "p1/scores/coverage.tsv")
chk("07", "D4 target coverage (JSON, 10 digits)", cov_t, dv$conditions$D4_target_coverage$value, 1e-9, "p1/dev_verdict.json")
chk("07", "row coverage", nrow(MP) / nrow(T), cv$row_coverage[cv$source == "all"], 1e-12, "p1/scores/coverage.tsv")
chk("07", "covered rows", nrow(MP), 328, 0)
fb <- T; for (v in c("S", "N", "K", "W")) fb[[v]][!fb$pair] <- fb$P[!fb$pair]
fb$z <- fb$S - fb$N
chk("07", "D4 common-fallback S-N", lev(fb, "z")$mean, dv$conditions$D4_common_fallback_SN$value, 1e-10, "p1/dev_verdict.json")
fs_old <- read.delim("../p1_p2_20261121_2328/p1/fit_summary.tsv", stringsAsFactors = FALSE)
st <- fs_old$status_K[match(T$traj, fs_old$id)]
chk("07", "fallback rows", sum(!T$pair), 112, 0, "p1/scores/fallback_counts.tsv")
chk("07", "fallback rows: fit_failed", sum(!T$pair & st == "fit_failed"), 62, 0, "p1/scores/fallback_counts.tsv")
chk("07", "fallback rows: export_failed", sum(!T$pair & st == "export_failed"), 50, 0, "p1/scores/fallback_counts.tsv")
# final s and w on all sources
pa <- pi_rows(R); Ra <- R[R$all_ok, ]
fs <- pick(cfg$candidate$s_grid, function(s) { Ra$x <- vapply(Ra$key, function(k) logscore(TG[[k]], TG[[k]]$nE, getf(TG[[k]], tag(s)), pa), 0); lev(Ra, "x")$mean })
Rw <- R[R$KN_ok, ]
fw <- pick(seq(0, 1, by = cfg$W$w_grid_step), function(w) { Rw$x <- vapply(Rw$key, function(k)
  logscore(TG[[k]], TG[[k]]$nE, mixf(getf(TG[[k]], "N"), getf(TG[[k]], "K"), w), 0.5), 0); lev(Rw, "x")$mean })
chk("07", "D1 final s", fs, dv$final_s, 1e-12, "p1/dev_verdict.json")
chk("07", "final w", fw, dv$final_w, 1e-12, "p1/dev_verdict.json")
chk("07", "final pi", pa, dv$final_pi, 1e-10, "p1/dev_verdict.json")
pass <- fs > 0 && fs < 1 && SN$mean >= 0.05 && SK$mean >= 0.05 && SP$mean > 0 && sum(SN$src > 0) > length(SN$src) / 2 &&
  b1$mean > 0 && b2$mean > 0 && cov_t >= 0.8 && lev(fb, "z")$mean > 0
chk("07", "verdict all conditions pass", pass, startsWith(dv$verdict, "开发通过"), 0, "p1/dev_verdict.json")
chk("07", "p1/freeze/ exists only when the verdict passes", dir.exists("p1/freeze"), pass, 0)
# OLD benchmark: W-N, W-K, W-P with the fold w (registered values)
chk("07", "OLD W-N (fold)", WN$mean, 0.001004, 5e-7, "registered OLD value")
chk("07", "OLD N-P (fold)", NP$mean, 0.749166, 5e-7, "registered OLD value")
# probability sums of every stored forecast block
mx <- 0; neg <- 0; nb <- 0
for (cc in cols) for (tg in cc$targets) for (m in names(tg$forecast)) for (b in names(tg$forecast[[m]])) {
  f <- tg$forecast[[m]][[b]]; if (is.null(f)) next
  nb <- nb + 1; mx <- max(mx, abs(f$q_low + f$q_high + f$u - 1)); neg <- neg + sum(f$q < 0)
}
chk("05", "max |mass in E_AC + u - 1| over all forecast blocks", mx < 1e-9, TRUE, 0)
chk("05", "negative probabilities", neg, 0, 0)
chk("05", "hand example Q sums to 1", local({ pi <- 0.1; q <- c(0.5, 0.3); u <- 0.2
  sum((1 - pi) * (0.99 * q + 0.01 / 2)) + pi + (1 - pi) * 0.99 * u }), 1, 1e-12)
cat("forecast blocks checked:", nb, "\n")
RECHECK_06 <- list(T = T, F = F, TG = TG, cols = cols, lev = lev, logscore = logscore, getf = getf, mixf = mixf, tag = tag)
if (file.exists("scripts/s13_recheck_0809.R")) source("scripts/s13_recheck_0809.R", local = TRUE)

res <- do.call(rbind, out)
utils::write.table(res, "manifest/recheck.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(sum(res$pass), "of", nrow(res), "checks pass\n"); if (any(!res$pass)) print(res[!res$pass, ])
## ---------- hashes of every output ----------
fl <- c(list.files(c("p1", "p2_design", "p3_p4_inventory", "manifest"), recursive = TRUE, full.names = TRUE),
        list.files(".", pattern = "\\.(md|tsv|json)$", full.names = TRUE))
fl <- fl[!grepl("manifest/output_sha256.tsv$", fl)]
sh <- vapply(fl, function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE)), "")
utils::write.table(data.frame(file = sub("^\\./", "", fl), sha256 = sh, bytes = file.size(fl)), "manifest/output_sha256.tsv",
                   sep = "\t", quote = FALSE, row.names = FALSE)
