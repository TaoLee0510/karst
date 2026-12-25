#!/usr/bin/env Rscript
# Report-only, local: tables of extra_v8.R (user's questions of 2026-11-21).
#   Rscript dev/improve/t2c/extra_eval.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
p <- function(name) file.path(dev_results, "improve", "t2c", name)
E <- readRDS(p("extra_v8.rds")); info <- E$info
cells <- merge(E$cells, info[, c("dataset_id", "family", "design", "wavelength", "truth_multiple")], by = "dataset_id")
share <- function(a, b) if (sum(b) > 0) sum(a) / sum(b) else NA_real_
agg <- function(x, by) do.call(rbind, lapply(split(x, x[by], drop = TRUE), function(y) cbind(y[1, by, drop = FALSE], data.frame(
  calls = sum(y$calls), nodes = sum(y$nodes), call_rate = share(y$calls, y$nodes), wrong = share(y$wrong, y$calls),
  power = share(y$hit, y$effect), mae = share(y$abs_err, y$calls), rmse = sqrt(share(y$sq_err, y$calls)),
  mean_abs_truth = share(y$abs_truth, y$calls), slope = share(y$pt, y$tt)))))

cat("== consistency with collect_v8.rds (Zp, base and robust calls) ==\n")
X <- readRDS(p("collect_v8.rds")); X <- X[X$status1 == "ok", ]
z <- cells[cells$form == "Zp" & cells$rule %in% c("base", "robust"), ]
new <- tapply(z$calls, z$rule, sum); old <- c(base = sum(X$Zp_base_calls), robust = sum(X$Zp_rob_calls))
print(rbind(new = new[c("base", "robust")], old = old))

cat("\n== Q1 fit time (seconds, one CPU per fit), v8 ==\n")
tm <- do.call(rbind, lapply(split(info, info$family), function(y) data.frame(
  family = y$family[1], datasets = nrow(y), x1_median = stats::median(y$sec1, na.rm = TRUE),
  x4_median = stats::median(y$sec4, na.rm = TRUE), x2_median = stats::median(y$sec2, na.rm = TRUE),
  x1_total_h = sum(y$sec1, na.rm = TRUE) / 3600, x4_total_h = sum(y$sec4, na.rm = TRUE) / 3600,
  ratio_total = sum(y$sec1 + y$sec4, na.rm = TRUE) / sum(y$sec1[is.finite(y$sec4)], na.rm = TRUE),
  ratio_median = stats::median((y$sec1 + y$sec4) / y$sec1, na.rm = TRUE),
  x4_over_x1_median = stats::median(y$sec4 / y$sec1, na.rm = TRUE),
  x2_over_x1_median = stats::median(y$sec2 / y$sec1, na.rm = TRUE))))
print(tm, digits = 3, row.names = FALSE)
if (file.exists(p("extra_timing.rds"))) {
  T <- readRDS(p("extra_timing.rds")); T$fam <- ifelse(T$set == "salehi", "salehi", T$family)
  w <- stats::reshape(T[, c("fam", "dataset_id", "multiple", "seconds")], idvar = c("fam", "dataset_id"),
                      timevar = "multiple", direction = "wide")
  cat("\nv7 and Salehi fits: median seconds and median ratio to x1\n")
  print(do.call(rbind, lapply(split(w, w$fam), function(y) data.frame(
    set = y$fam[1], datasets = nrow(y), x1 = stats::median(y$seconds.1, na.rm = TRUE),
    x4 = stats::median(y$seconds.4, na.rm = TRUE), x16 = stats::median(y$seconds.16, na.rm = TRUE),
    x4_over_x1 = stats::median(y$seconds.4 / y$seconds.1, na.rm = TRUE),
    x16_over_x1 = stats::median(y$seconds.16 / y$seconds.1, na.rm = TRUE)))), digits = 3, row.names = FALSE)
}

cat("\n== Q3 and Q5: Zp and Z196, by design and true multiple (in range) ==\n")
ir <- cells[cells$truth_multiple %in% c(1, 2, 4) & cells$rule %in% c("base", "robust"), ]
print(agg(ir, c("form", "rule", "design", "truth_multiple"))[, c("form", "rule", "design", "truth_multiple", "calls", "call_rate", "wrong", "power")],
      digits = 3, row.names = FALSE)
cat("\npower by family (Zp), base and robust, ratio:\n")
fz <- agg(ir[ir$form == "Zp" & ir$design != "e3", ], c("family", "rule", "truth_multiple"))
fw <- stats::reshape(fz[, c("family", "rule", "truth_multiple", "power")], idvar = c("family", "truth_multiple"), timevar = "rule", direction = "wide")
fw$ratio <- fw$power.robust / fw$power.base; print(fw, digits = 3, row.names = FALSE)
cat("\nZ196 calls by distance (all designs, in range):\n")
print(agg(ir[ir$form == "Z196", ], c("rule", "distance"))[, c("rule", "distance", "calls", "nodes", "wrong")], digits = 3, row.names = FALSE)

cat("\n== Q4 numeric error of the called values (x1 fit values; known = the fit at the true rate) ==\n")
nm <- cells[cells$truth_multiple %in% c(1, 2, 4) & cells$design != "e3", ]
print(agg(nm, c("form", "rule", "family", "truth_multiple"))[, c("form", "rule", "family", "truth_multiple", "calls", "mae", "rmse", "mean_abs_truth", "slope")],
      digits = 3, row.names = FALSE)
cat("\nby distance (Zp, e1+e2+C2, in range):\n")
print(agg(nm[nm$form %in% c("none", "Zp"), ], c("form", "rule", "distance"))[, c("form", "rule", "distance", "calls", "mae", "mean_abs_truth", "slope")],
      digits = 3, row.names = FALSE)

cat("\n== Q1 preview: adding the x2 fit (true x2 datasets only; Zp) ==\n")
t2 <- cells[cells$truth_multiple == 2 & cells$form == "Zp" & cells$rule %in% c("base", "robust", "triple", "known"), ]
have <- unique(t2$dataset_id[t2$rule == "triple"]); t2 <- t2[t2$dataset_id %in% have, ]
print(agg(t2, c("rule", "design"))[, c("rule", "design", "calls", "call_rate", "wrong", "power")], digits = 3, row.names = FALSE)
