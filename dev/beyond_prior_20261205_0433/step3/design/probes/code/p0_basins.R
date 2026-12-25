# W3.1, exploratory, no fit: where the stored default fits (A0, HPC) put a driver's step: in the trend or in
# the residuals. "Residual type": residual scale at least 0.05 and at least twice the dosage scale.
#   Rscript step3/design/probes/code/p0_basins.R > step3/design/probes/out/p0_basins.txt
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
fits <- utils::read.delim(file.path(out_dir, "p0_fits.tsv"), stringsAsFactors = FALSE)
v <- utils::read.delim(file.path(study, "results/step1/analysis/all/values.tsv"), stringsAsFactors = FALSE)
v <- v[v$label %in% c("A0", "A1") & v$measure %in% c("m1_all", "major_recovery"), c("dataset_id", "label", "measure", "value")]
a0 <- fits[fits$label == "A0" & fits$set == "TB-D" & fits$role == "driver", ]
a1 <- fits[fits$label == "A1", c("dataset_id", "sigma_dosage", "sigma_curvature", "sigma_residual", "convergence")]
names(a1)[-1] <- paste0(names(a1)[-1], "_A1")
d <- merge(a0, a1, by = "dataset_id")
get <- function(lab, m) { s <- v[v$label == lab & v$measure == m, ]; stats::setNames(s$value, s$dataset_id) }
d$m1_A0 <- get("A0", "m1_all")[d$dataset_id]; d$m1_A1 <- get("A1", "m1_all")[d$dataset_id]
d$rtype <- d$sigma_residual >= 0.05 & d$sigma_residual >= 2 * d$sigma_dosage
d$rtype_A1 <- d$sigma_residual_A1 >= 0.05 & d$sigma_residual_A1 >= 2 * d$sigma_dosage_A1
med <- function(x) round(stats::median(x, na.rm = TRUE), 3)
cat("TB-D driver data sets, stored A0 and A1 fits; 'residual type' = residual scale >= 0.05 and >= 2 x dosage scale\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- d[d$test == te & d$timing == ti & d$effect == ef, ]
  r <- s[s$rtype, ]; o <- s[!s$rtype, ]
  cat(sprintf("%s %s x%.1f n=%2d | A0 residual type: %2d (code 1 in %2d) | M1_all A0 / A1, gain: residual type %s / %s, %s ; others %s / %s, %s | A1 residual type: %d\n",
              te, ti, ef, nrow(s), nrow(r), sum(r$convergence == 1), med(r$m1_A0), med(r$m1_A1), med(r$m1_A1 - r$m1_A0), med(o$m1_A0), med(o$m1_A1), med(o$m1_A1 - o$m1_A0), sum(s$rtype_A1)))
}
pa <- d[d$test == "P-A" & d$effect %in% c(1.3, 2), ]
for (ti in c("a", "b")) { s <- pa[pa$timing == ti, ]
  cat(sprintf("P-A x1.3 and x2, timing %s: %d data sets, %d residual type; sum of (M1_all A1 - A0) carried by them: %.2f of %.2f; code-1 share of A0: residual type %.2f, others %.2f\n", ti, nrow(s), sum(s$rtype),
              sum((s$m1_A1 - s$m1_A0)[s$rtype], na.rm = TRUE), sum(s$m1_A1 - s$m1_A0, na.rm = TRUE), mean(s$convergence[s$rtype] == 1), mean(s$convergence[!s$rtype] == 1))) }
ctl <- fits[fits$label == "A0" & ((fits$set == "TB-D" & fits$role == "control") | fits$set == "TB-O"), ]
ctl$rtype <- ctl$sigma_residual >= 0.05 & ctl$sigma_residual >= 2 * ctl$sigma_dosage
cat(sprintf("Data without a driver: residual type in %d of %d TB-D controls and %d of %d TB-O data sets\n", sum(ctl$rtype[ctl$set == "TB-D"]), sum(ctl$set == "TB-D"), sum(ctl$rtype[ctl$set == "TB-O"]), sum(ctl$set == "TB-O")))

# Upper case for a form that only moves "residual type" default fits to the oracle's value (appended 03:2x):
# paired gain in M1_all, landscape mean then median over landscapes, per primary test.
cat("\nUpper case for a form that changes only the residual-type default fits (their A1 value in place of A0's):\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- d[d$test == te & d$timing == ti & d$effect == ef, ]
  g <- ifelse(s$rtype, s$m1_A1 - s$m1_A0, 0)
  per <- tapply(g, s$landscape_id, mean, na.rm = TRUE); full <- tapply(s$m1_A1 - s$m1_A0, s$landscape_id, mean, na.rm = TRUE)
  cat(sprintf("%s %s x%.1f: landscapes %2d, with a residual-type data set %2d | median gain %.3f (oracle on every data set: %.3f) | sorted landscape gains: %s\n", te, ti, ef, length(per),
              length(unique(s$landscape_id[s$rtype])), stats::median(per), stats::median(full), paste(sprintf("%.2f", sort(per)), collapse = " ")))
}
