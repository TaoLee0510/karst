#!/usr/bin/env Rscript
# Tables of the wrap-up of own benchmark round 6ae2a24, local (from dev/results/ownround/, made by
# wrapup_task.R). Definitions as doc/report/build/own_benchmark_summary.R: one dataset per landscape and
# design (scoreboard patient); mean over designs, then over the landscapes of a wavelength; error ratio =
# mean RMSE / mean null RMSE; 95% intervals from 2000 bootstrap draws of the landscapes (seed 1).
# Checks the default and alfak values against doc/report/data/own_summary.json and own_coverage.json.
#   Rscript dev/ownround/eval_wrapup.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
p <- function(...) file.path(dev_results, "ownround", ...)
lab <- c(karst_sparse_joint_balance = "default", karst_sparse_joint = "independent", alfak_minobs5 = "alfak5",
         alfak_minobs10 = "alfak10", alfak_minobs20 = "alfak20", zero = "null")
waves <- c("w0.2", "w0.4", "w0.8", "w1.2", "w1.6")
core_designs <- c("very_sparse_50_50_180d", "sparse_200_200_180d", "sparse_200_200_360d", "typical_500_700_360d",
                  "long_500_700_1080d", "bottleneck_500_700_360d", "unbalanced_100_3000_360d", "unbalanced_3000_100_360d")
mean_na <- function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)
f3 <- function(x) formatC(x, format = "f", digits = 3)

## completeness
K <- readRDS(p("check.rds")); ex <- K$expected
ex$complete <- ifelse(ex$board == "main", ex$strata == 3L, ex$strata == 2L)
cat("== completeness ==\n")
print(do.call(rbind, lapply(split(ex, ex[c("board", "method")], drop = TRUE), function(y) data.frame(board = y$board[1],
  method = lab[y$method[1]], expected = nrow(y), files = sum(y$file), scored = sum(y$complete), ok = sum(y$status %in% "ok"),
  failed = sum(!y$status %in% "ok"), median_s = round(stats::median(y$seconds, na.rm = TRUE), 1),
  cpu_h = round(sum(y$seconds, na.rm = TRUE) / 3600, 1)))), row.names = FALSE)
cat("failure reasons:\n"); print(K$reasons, row.names = FALSE)

## comparison with e7e32f8
C <- readRDS(p("compare.rds"))
cat("\n== L01-L15 against e7e32f8 ==\ndatasets identical:", C$datasets_same, " differ:", C$datasets_differ, " missing:", C$datasets_missing, "\n")
s <- C$summary; s$method <- lab[s$method]; print(s, row.names = FALSE)
fd <- C$fits[!is.na(C$fits$fitness_max_diff) & C$fits$fitness_max_diff > 1e-6, c("board", "method", "dataset_id", "fitness_max_diff", "sd_max_diff")]
cat("fits that differ by more than 1e-6:\n"); print(fd, row.names = FALSE)

## numeric (core and stress)
N <- readRDS(p("numeric.rds")); N$m <- lab[N$method]
core <- N[N$role == "core", ]
land <- aggregate(cbind(rmse, rmse_zero, spearman, coverage95) ~ m + wavelength_class + landscape_id + stratum,
                  core, mean_na, na.action = na.pass)
set.seed(1)
boot_ix <- lapply(stats::setNames(waves, waves), function(w) {
  ids <- sort(unique(land$landscape_id[land$wavelength_class == w]))
  lapply(seq_len(2000L), function(b) sample(ids, length(ids), replace = TRUE))
})
pooled <- function(tab, value, ms) do.call(rbind, lapply(ms, function(mm) do.call(rbind, lapply(waves, function(w)
  do.call(rbind, lapply(paste0("d", 0:4), function(st) {
    x <- tab[tab$m == mm & tab$wavelength_class == w & tab$stratum == st, ]
    if (!nrow(x)) return(NULL)
    v <- vapply(boot_ix[[w]], function(ids) value(x[match(ids, x$landscape_id), , drop = FALSE]), 0)
    data.frame(method = mm, wave = w, stratum = st, value = value(x), lo = unname(stats::quantile(v, 0.025, na.rm = TRUE)),
               hi = unname(stats::quantile(v, 0.975, na.rm = TRUE)))
  }))))))
ratio <- pooled(land, function(x) mean(x$rmse, na.rm = TRUE) / mean(x$rmse_zero, na.rm = TRUE), c("default", "independent", "alfak5", "alfak10", "alfak20"))
spear <- pooled(land, function(x) mean(x$spearman, na.rm = TRUE), c("default", "independent", "alfak5", "alfak10", "alfak20"))
cover <- pooled(land[land$m %in% c("default", "independent"), ], function(x) mean(x$coverage95, na.rm = TRUE), c("default", "independent"))

## direction
D <- do.call(rbind, lapply(list.files(p(), pattern = "^direction_[0-9]+[.]csv$", full.names = TRUE), utils::read.csv, stringsAsFactors = FALSE))
idx <- unique(N[c("dataset_id", "landscape_id", "wavelength_class", "scenario", "role")])
D <- merge(D, idx, by = "dataset_id"); names(D)[names(D) == "method"] <- "m"
cat("\ndirection rows:", nrow(D), " datasets:", length(unique(D$dataset_id)), "\n")
dl <- aggregate(direction ~ m + wavelength_class + landscape_id + stratum, D[D$role == "core", ], mean_na)
dirn <- pooled(dl, function(x) mean(x$direction, na.rm = TRUE), c("default", "independent", "alfak5", "alfak10", "alfak20"))

## check against the existing summaries (default and alfak, core)
J <- jsonlite::fromJSON("doc/report/data/own_summary.json")
chk <- function(tab, key) {
  d <- 0
  for (mm in c("default", "alfak5", "alfak10", "alfak20")) for (w in waves) {
    old <- J[[key]][[mm]][[w]]; new <- round(tab$value[tab$method == mm & tab$wave == w][match(paste0("d", 0:4), tab$stratum[tab$method == mm & tab$wave == w])], 3)
    d <- max(d, abs(old - new), na.rm = TRUE)
  }
  d
}
cat("max |difference| to own_summary.json: ratio", chk(ratio, "ratio"), " spearman", chk(spear, "spearman"), " direction", chk(dirn, "direction"), "\n")

wide <- function(tab, mm, digits = 3) {
  x <- tab[tab$method == mm, ]
  out <- do.call(rbind, lapply(waves, function(w) { y <- x[x$wave == w, ]; y <- y[match(paste0("d", 0:4), y$stratum), ]
    data.frame(wave = w, t(sprintf("%s [%s, %s]", f3(y$value), f3(y$lo), f3(y$hi))), check.names = FALSE) }))
  names(out)[-1] <- paste0("d", 0:4); out
}
for (mm in c("default", "independent", "alfak5", "alfak10", "alfak20")) { cat("\n== error ratio,", mm, "==\n"); print(wide(ratio, mm), row.names = FALSE) }
for (mm in c("default", "independent", "alfak5", "alfak10", "alfak20")) { cat("\n== direction,", mm, "==\n"); print(wide(dirn, mm), row.names = FALSE) }
for (mm in c("default", "independent", "alfak10")) { cat("\n== Spearman,", mm, "==\n"); print(wide(spear, mm), row.names = FALSE) }

## by design (core and stress), d0-d2: error ratio and direction per wavelength (pooled over landscapes)
by_design <- function(mm, st) {
  x <- N[N$m == mm & N$stratum == st, ]; y <- D[D$m == mm & D$stratum == st, ]
  do.call(rbind, lapply(unique(c(core_designs, setdiff(unique(N$scenario), core_designs))), function(s) {
    r <- vapply(waves, function(w) { z <- x[x$scenario == s & x$wavelength_class == w, ]
      if (nrow(z)) mean(z$rmse, na.rm = TRUE) / mean(z$rmse_zero, na.rm = TRUE) else NA_real_ }, 0)
    d <- vapply(waves, function(w) { z <- y[y$scenario == s & y$wavelength_class == w, ]; if (nrow(z)) mean(z$direction, na.rm = TRUE) else NA_real_ }, 0)
    data.frame(scenario = s, measure = c("ratio", "direction"), rbind(round(r, 3), round(d, 3)), check.names = FALSE)
  }))
}
for (st in c("d0", "d1", "d2")) { cat("\n== by design, default,", st, "==\n"); print(by_design("default", st), row.names = FALSE) }
cat("\n== by design, alfak10, d1 (core) ==\n"); print(by_design("alfak10", "d1")[1:16, ], row.names = FALSE)

## per dataset: KARST against the null and against the best alfak (core, d0-d2, ratio of RMSE)
pd <- N[N$role == "core" & N$stratum %in% c("d0", "d1", "d2"), ]
pd$ratio <- pd$rmse / pd$rmse_zero
w <- stats::reshape(pd[c("dataset_id", "stratum", "wavelength_class", "m", "ratio")], idvar = c("dataset_id", "stratum", "wavelength_class"),
                    timevar = "m", direction = "wide")
w$best_alfak <- pmin(w$ratio.alfak5, w$ratio.alfak10, w$ratio.alfak20, na.rm = TRUE)
pdt <- do.call(rbind, lapply(split(w, w[c("wavelength_class", "stratum")], drop = TRUE), function(y) data.frame(
  wave = y$wavelength_class[1], stratum = y$stratum[1], cells = nrow(y), default_below_null = mean(y$ratio.default < 1, na.rm = TRUE),
  default_below_best_alfak = mean(y$ratio.default < y$best_alfak, na.rm = TRUE), best_alfak_below_null = mean(y$best_alfak < 1, na.rm = TRUE))))
cat("\n== per dataset (core): share of datasets ==\n"); print(pdt, digits = 3, row.names = FALSE)

## coverage by design, distance and observed (calibrated and model sd), default and independent
V <- do.call(rbind, lapply(list.files(p(), pattern = "^coverage_[0-9]+[.]csv$", full.names = TRUE), utils::read.csv, stringsAsFactors = FALSE))
V <- merge(V, idx, by = "dataset_id")
cat("\ncoverage rows:", nrow(V), " datasets:", length(unique(V$dataset_id)), "\n")
# as own_coverage.R: share per dataset, mean over designs, then landscapes
cv <- function(v, group) {
  v$cal <- v$cal_in / v$n; v$mod <- v$model_in / v$n; v$inn <- v$inner / v$n; v$out <- v$outer / v$n; v$ex0 <- v$excl0 / v$n
  a <- aggregate(cbind(cal, mod, inn, out, ex0) ~ ., v[c(group, "scenario", "landscape_id", "cal", "mod", "inn", "out", "ex0")], mean)
  a <- aggregate(cbind(cal, mod, inn, out, ex0) ~ ., a[setdiff(names(a), "scenario")], mean)
  aggregate(cbind(cal, mod, inn, out, ex0) ~ ., a[setdiff(names(a), "landscape_id")], mean)
}
vc <- V[V$role == "core" & V$method == "default", ]
# per dataset and distance pooled over observed, as own_coverage's by_cell (which pooled observed and unobserved karyotypes)
vcd <- aggregate(cbind(n, cal_in, model_in, inner, outer, excl0) ~ dataset_id + method + distance + landscape_id + wavelength_class + scenario + role, vc, sum)
bc <- cv(vcd, c("wavelength_class", "distance"))
oc <- jsonlite::fromJSON("doc/report/data/own_coverage.json")$by_cell
mm <- merge(bc, oc, by = c("wavelength_class", "distance"))
cat("max |difference| to own_coverage.json (calibrated, model):", max(abs(mm$cal - mm$calibrated)), max(abs(mm$mod - mm$model)), "\n")
cat("\n== coverage, default, core, wavelength x distance ==\n"); print(bc, digits = 3, row.names = FALSE)
vall <- aggregate(cbind(n, cal_in, model_in, inner, outer, excl0) ~ dataset_id + method + distance + landscape_id + wavelength_class + scenario + role, V, sum)
des <- do.call(rbind, lapply(split(vall, vall[c("method", "scenario", "distance")], drop = TRUE), function(y) {
  l <- aggregate(cbind(n, cal_in, model_in, inner, outer) ~ landscape_id + wavelength_class, y, sum)
  l$cal <- l$cal_in / l$n; l$inn <- l$inner / l$n; l$out <- l$outer / l$n; l$mod <- l$model_in / l$n
  data.frame(method = y$method[1], scenario = y$scenario[1], distance = y$distance[1], cal = mean(l$cal), model = mean(l$mod),
             inner = mean(l$inn), outer = mean(l$out), worst_wave_cal = min(tapply(l$cal, l$wavelength_class, mean)))
}))
cat("\n== coverage by design and distance (mean over landscapes; worst wavelength) ==\n")
print(des[order(des$method, des$scenario, des$distance), ], digits = 3, row.names = FALSE)
cat("\nintervals excluding 0 (all designs, default):", sum(V$excl0[V$method == "default"]), "of", sum(V$n[V$method == "default"]), "\n")
ow <- aggregate(cbind(n, cal_in, model_in, inner, outer) ~ observed + method, V[V$role == "core", ], sum)
ow$cal <- ow$cal_in / ow$n; ow$model <- ow$model_in / ow$n; cat("\npooled over karyotypes, core:\n"); print(ow, digits = 3, row.names = FALSE)
dev_save_rds(list(ratio = ratio, spearman = spear, coverage95 = cover, direction = dirn, per_dataset = pdt,
                  coverage_cell = bc, coverage_design = des, completeness = ex, compare = C$summary),
             p("eval_wrapup.rds"))
