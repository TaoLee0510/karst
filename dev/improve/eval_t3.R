#!/usr/bin/env Rscript
# Item 3 of dev/improve/PLAN.md (trust grade), local, from collect/sim.rds and
# collect/real.rds. Fits the model on the development half (e and C2 together),
# judges it once on the confirmation half, e and C2 each.
#   Rscript dev/improve/eval_t3.R
# Writes DEV_RESULTS/improve/eval_t3.rds and prints the tables.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
S <- readRDS(imp_path("collect", "sim.rds"))
feat <- c("log2_SB", "high_share", "log_n0", "log_n1", "kpc0", "kpc1", "shared_share", "tvd", "log_dt", "coverage_min",
          "log_majors", "log_sd0")
S$log2_SB <- log2(S$S_B)
S$grade_class <- ifelse(S$status1 == "ok", "graded", ifelse(S$status1 == "domain error", "not estimable", "excluded"))
cat("datasets by class:\n"); print(table(S$grade_class, S$family, S$half))
d <- S[S$grade_class == "graded" & is.finite(S$R), ]
d$bad <- as.integer(d$R >= 1)
dev <- d[d$half == "dev", ]
med <- vapply(feat, function(f) stats::median(dev[[f]], na.rm = TRUE), 0)
prep <- function(x) {
  for (f in feat) { v <- x[[f]]; v[!is.finite(v)] <- med[[f]]; x[[f]] <- v }
  x
}
dev <- prep(dev)
mu <- vapply(feat, function(f) mean(dev[[f]]), 0); sdv <- vapply(feat, function(f) stats::sd(dev[[f]]), 0)
z <- function(x) { x <- prep(x); for (f in feat) x[[f]] <- (x[[f]] - mu[[f]]) / sdv[[f]]; x }
model <- stats::glm(stats::reformulate(feat, "bad"), family = stats::binomial(), data = z(dev))
cat("\n== model (development half, n =", nrow(dev), ", bad share", round(mean(dev$bad), 3), ") ==\n")
print(round(summary(model)$coefficients, 3))
grade_of <- function(p) ifelse(p < 0.2, "high", ifelse(p <= 0.5, "medium", "low"))
auc <- function(s, y) { r <- rank(s); n1 <- sum(y == 1); n0 <- sum(y == 0); (sum(r[y == 1]) - n1 * (n1 + 1) / 2) / (n0 * n1) }
assess <- function(x) {
  p <- stats::predict(model, newdata = z(x), type = "response"); g <- grade_of(p)
  tab <- do.call(rbind, lapply(c("high", "medium", "low"), function(k) data.frame(grade = k, datasets = sum(g == k),
                                                                                  bad_share = if (any(g == k)) mean(x$bad[g == k]) else NA)))
  list(auc = auc(p, x$bad), table = tab, high_share = mean(g == "high"),
       pass = c(`3a` = auc(p, x$bad) >= 0.75,
                `3b` = isTRUE(tab$bad_share[1] <= 0.15) && isTRUE(tab$bad_share[3] >= 0.50),
                `3c` = mean(g == "high") >= 0.20),
       p = p, grade = g)
}
cat("\n== development half (in-sample) ==\n"); a_dev <- assess(dev); print(a_dev$table); cat("AUC", round(a_dev$auc, 3), "\n")
conf <- d[d$half == "confirm", ]
res <- lapply(c(e = "e", c2 = "c2"), function(fm) assess(conf[conf$family == fm, ]))
for (fm in names(res)) {
  cat("\n== confirmation half,", fm, "==\n"); print(res[[fm]]$table, digits = 3, row.names = FALSE)
  cat(sprintf("AUC %.3f, high-trust share %.3f\n", res[[fm]]$auc, res[[fm]]$high_share)); print(res[[fm]]$pass)
}
nonest <- S[S$half == "confirm" & S$grade_class == "not estimable", ]
cat("\nconfirmation half not estimable: e", sum(nonest$family == "e"), " C2", sum(nonest$family == "c2"),
    "; excluded (other failures):", sum(S$half == "confirm" & S$grade_class == "excluded"), "\n")
verdict <- if (all(res$e$pass) && all(res$c2$pass)) "item 3 passed" else "item 3 failed on the confirmation half"
out <- list(model = model, medians = med, mu = mu, sd = sdv, confirm = lapply(res, function(r) r[c("auc", "table", "high_share", "pass")]),
            verdict = verdict)
## report only
for (fm in c("e", "c2")) {
  x <- conf[conf$family == fm, ]; x$grade <- res[[fm]]$grade
  cat("\nreport only,", fm, "confirmation: grade shares by design and true multiple\n")
  print(round(prop.table(table(paste(x$design, x$truth_multiple), factor(x$grade, c("high", "medium", "low"))), 1), 2))
  cat("by wavelength:\n"); print(round(prop.table(table(x$wavelength, factor(x$grade, c("high", "medium", "low"))), 1), 2))
}
R <- readRDS(imp_path("collect", "real.rds"))$features
R$log2_SB <- log2(R$S_B)
ok <- R$status1 == "ok"
R$p <- NA_real_; R$grade <- ifelse(R$status1 == "domain error", "not estimable", ifelse(ok, NA, "excluded"))
if (any(ok)) { R$p[ok] <- stats::predict(model, newdata = z(R[ok, ]), type = "response"); R$grade[ok] <- grade_of(R$p[ok]) }
lineage <- utils::read.delim(file.path(dev_repo, "dev", "realdata", "beta", "decomp", "tasks", "fit_ext.tsv"), stringsAsFactors = FALSE)
R$group <- ifelse(R$kind == "salehi", lineage$line[match(R$dataset_id, lineage$id)],
                  ifelse(R$kind == "numbat", sub("/.*$", "", R$dataset_id), paste0("paper x", R$truth_multiple)))
cat("\nreport only, grades of the real data and the paper simulations:\n")
print(table(R$group, factor(R$grade, c("high", "medium", "low", "not estimable", "excluded"))))
B <- readRDS(file.path(dev_results, "realdata", "B", "evaluation.rds"))$horizon
B <- B[B$design == "ends" & B$method == "karst" & B$minobs == 10 & B$days <= 60 & is.finite(B$gain), ]
gain <- tapply(B$gain, B$id, mean)
sal <- R[R$kind == "salehi" & !is.na(R$p), ]; sal$gain <- gain[sal$dataset_id]
sal <- sal[is.finite(sal$gain), ]
cat(sprintf("\nreport only, Salehi: %d trajectories with a stage-B gain; Spearman(P(bad), gain) = %.3f\n", nrow(sal),
            stats::cor(sal$p, sal$gain, method = "spearman")))
print(tapply(sal$gain, factor(sal$grade, c("high", "medium", "low")), function(v) sprintf("%.3f (%d)", mean(v), length(v))))
out$real <- R
cat("\nVERDICT:", verdict, "\n")
dev_save_rds(out, imp_path("eval_t3.rds"))
