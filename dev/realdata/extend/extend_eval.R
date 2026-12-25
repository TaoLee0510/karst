#!/usr/bin/env Rscript
# X4 of dev/realdata/extend/PLAN.md: the pre-registered verdicts C1-C3 on the
# confirm group (SA906, SA532, SA535, SA1035; dev SA609, SA039 direction only),
# with trajectory-cluster bootstrap intervals (2000), and the report-only
# tables. Only trajectories where both methods have a fit enter.
# Reads realdata/extend/{forecasts,rank}; writes realdata/extend/evaluation.rds.
#   Rscript dev/realdata/extend/extend_eval.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
options(width = 220)
root <- file.path(dev_results, "realdata", "extend")
salehi_a <- readRDS(file.path(dev_results, "realdata", "A", "salehi.rds"))
group_of <- function(line) ifelse(line %in% c("SA609", "SA039"), "dev", "confirm")
set.seed(20261120)
boot_ci <- function(g, ids, reps = 2000L) {
  u <- unique(ids); by_id <- split(g, ids)
  b <- replicate(reps, { s <- sample(u, length(u), replace = TRUE); mean(unlist(by_id[s], use.names = FALSE)) })
  stats::quantile(b, c(0.025, 0.975), names = FALSE)
}
summ <- function(g, ids, groups, label) do.call(rbind, lapply(c("dev", "confirm"), function(gr) {
  i <- groups == gr & is.finite(g)
  if (!any(i)) return(NULL)
  ci <- boot_ci(g[i], ids[i])
  data.frame(what = label, group = gr, passages = sum(i), trajectories = length(unique(ids[i])),
             mean = mean(g[i]), lo = ci[1], hi = ci[2], stringsAsFactors = FALSE)
}))

## ---------- forecasts ----------
files <- list.files(file.path(root, "forecasts"), pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
files <- files[!grepl("/check_", files)]
recs <- lapply(files, readRDS)
st <- vapply(recs, function(x) x$status, character(1))
tags <- basename(dirname(files))
cat("forecast tasks:", length(recs), "\n"); print(table(tags, st))
rows <- do.call(rbind, lapply(recs[st == "ok"], function(x) {
  r <- x$rows; r$method <- x$task$method; r$list <- x$task$list; r$F <- x$task$F; r$n_list <- x$n_list; r
}))
rows$line <- salehi_a$line[match(rows$id, salehi_a$id)]
rows$group <- group_of(rows$line)
rows$key <- paste(rows$id, rows$uid)
fit_ok <- function(m) {
  f <- list.files(file.path(root, "fitness", m), full.names = TRUE)
  ok <- vapply(f, function(p) identical(readRDS(p)$status, "ok"), logical(1))
  sub("[.]rds$", "", basename(f[ok]))
}
both <- intersect(fit_ok("alfak"), fit_ok("karst"))
cat("trajectories with both fits:", length(both), "\n")
rows <- rows[rows$id %in% both, ]
val <- function(method, list, F, col = "ll_E") {
  r <- rows[rows$method == method & rows$list == list & rows$F == F, ]
  stats::setNames(r[[col]], r$key)
}
paired <- function(a, b) { k <- intersect(names(a), names(b)); list(k = k, d = a[k] - b[k]) }
info <- unique(rows[c("key", "id", "group", "line")])

## ---------- C1, C2 ----------
c12 <- list()
for (F in c(1, 16)) {
  p <- paired(val("karst", "ext", F), val("alfak", "ext", F))
  i <- match(p$k, info$key)
  c12[[length(c12) + 1L]] <- cbind(F = F, summ(p$d, info$id[i], info$group[i], "C1 karst - alfak on E"))
  for (m in c("alfak", "karst")) {
    p <- paired(val(m, "ext", F), val(paste0("neutral_", m), "ext", F))
    i <- match(p$k, info$key)
    c12[[length(c12) + 1L]] <- cbind(F = F, summ(p$d, info$id[i], info$group[i], paste("C2", m, "- own neutral on E")))
  }
}
c12 <- do.call(rbind, c12)
cat("\n== C1, C2 (log score per cell, 95% trajectory bootstrap) ==\n"); print(c12, digits = 3, row.names = FALSE)

## ---------- C3 ----------
rk <- lapply(list.files(file.path(root, "rank"), pattern = "[.]rds$", full.names = TRUE), readRDS)
cat("\nrank tasks:", length(rk), "\n"); print(table(vapply(rk, function(x) x$status, character(1))))
rk_rows <- do.call(rbind, lapply(rk[vapply(rk, function(x) identical(x$status, "ok"), logical(1))], function(x) x$rows))
rk_rows <- rk_rows[rk_rows$id %in% both, ]
rk_rows$line <- salehi_a$line[match(rk_rows$id, salehi_a$id)]
rk_rows$group <- group_of(rk_rows$line)
c3 <- do.call(rbind, lapply(c("1", "2", ">2"), function(cl) {
  r <- rk_rows[rk_rows$dist_class == cl, ]
  rbind(cbind(dist_class = cl, summ(r$auc_alfak, r$id, r$group, "C3 AUC alfak")),
        cbind(dist_class = cl, summ(r$auc_karst, r$id, r$group, "C3 AUC karst")),
        cbind(dist_class = cl, summ(r$auc_karst - r$auc_alfak, r$id, r$group, "AUC karst - alfak (report)")))
}))
names(c3)[names(c3) == "passages"] <- "n_traj_with_auc"
cat("\n== C3 ranking of new karyotypes (AUC per trajectory, averaged) ==\n"); print(c3, digits = 3, row.names = FALSE)
cat("\nnew karyotypes per trajectory (median n, median seen later):\n")
print(stats::aggregate(cbind(n, n_pos) ~ dist_class, rk_rows, stats::median))

## ---------- verdicts (confirm group; dev direction) ----------
g <- function(tab, what, gr, F = NULL, cl = NULL) {
  i <- tab$what == what & tab$group == gr
  if (!is.null(F)) i <- i & tab$F == F
  if (!is.null(cl)) i <- i & tab$dist_class == cl
  tab[i, , drop = FALSE]
}
verdict <- list()
for (F in c(1, 16)) {
  x <- g(c12, "C1 karst - alfak on E", "confirm", F); d <- g(c12, "C1 karst - alfak on E", "dev", F)
  verdict[[length(verdict) + 1L]] <- data.frame(criterion = "C1", which = paste0("x", F),
    result = if (x$lo > 0) "KARST better" else if (x$hi < 0) "alfak better" else "no conclusion",
    dev_same_direction = sign(d$mean) == sign(x$mean))
  for (m in c("alfak", "karst")) {
    x <- g(c12, paste("C2", m, "- own neutral on E"), "confirm", F); d <- g(c12, paste("C2", m, "- own neutral on E"), "dev", F)
    verdict[[length(verdict) + 1L]] <- data.frame(criterion = "C2", which = paste0(m, " x", F),
      result = if (x$mean > 0 && x$lo > 0) "pass" else "fail", dev_same_direction = d$mean > 0)
  }
}
for (cl in c("1", "2")) for (m in c("alfak", "karst")) {
  x <- g(c3, paste("C3 AUC", m), "confirm", cl = cl); d <- g(c3, paste("C3 AUC", m), "dev", cl = cl)
  verdict[[length(verdict) + 1L]] <- data.frame(criterion = "C3", which = paste(m, cl, "step"),
    result = if (x$mean > 0.5 && x$lo > 0.5) "pass" else "fail", dev_same_direction = d$mean > 0.5)
}
verdict <- do.call(rbind, verdict)
cat("\n== VERDICTS (confirm group) ==\n"); print(verdict, row.names = FALSE)

## ---------- report only ----------
rep_tab <- list()
for (F in c(1, 16)) for (m in c("alfak", "karst")) {
  p <- paired(val(m, "ext", F), val(m, "orig", F)); i <- match(p$k, info$key)
  rep_tab[[length(rep_tab) + 1L]] <- cbind(F = F, summ(p$d, info$id[i], info$group[i], paste(m, "E list - original list (on E)")))
}
rep_tab <- do.call(rbind, rep_tab)
cat("\n== report: gain of the extended list over the original list, scored on E ==\n"); print(rep_tab, digits = 3, row.names = FALSE)
parts <- stats::aggregate(cbind(ll_E, ll_E_orig_part, ll_E_new_part, ll_orig, cov_orig, cov_E, mass_new) ~ method + list + F + group,
                          rows, mean)
cat("\n== report: partition of the E score, coverage, forecast mass outside the original list ==\n")
print(parts[order(parts$group, parts$F, parts$method, parts$list), ], digits = 3, row.names = FALSE)
by_line <- stats::aggregate(ll_E ~ line + method + list + F, rows, mean)
cat("\n== report: mean log score on E by cell line ==\n")
print(by_line[order(by_line$F, by_line$line, by_line$method, by_line$list), ], digits = 3, row.names = FALSE)
dev_save_rds(list(rows = rows, rank = rk_rows, c12 = c12, c3 = c3, verdict = verdict, report = rep_tab, parts = parts,
                  by_line = by_line, both = both), file.path(root, "evaluation.rds"))
