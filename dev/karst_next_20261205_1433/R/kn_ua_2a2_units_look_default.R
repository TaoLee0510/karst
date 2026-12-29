# kn_ua_2a2_units_look_default.R -- line UA, step 2A.13b: completeness of the unit records of the scoring default. Counts only; no score, distance or verdict is printed. Main, 2026-12-26.
# counts only: no score, no distance and no verdict is printed
d <- "results_hpc/ua/ua_s2a2_20261226/units_u1_default"
f <- list.files(d, "__ua_s2a2_units\\.rds$", recursive = TRUE, full.names = TRUE)
cat("records", length(f), "\n")
L <- lapply(f, readRDS)
m <- do.call(rbind, lapply(L, function(r) cbind(set = r$pilot_set, land = r$land_valid, r$members[, c("arm","engine","fit","scored","status","fm_ok","log_score","d_true","d_all","d_own","d_still","d_true_own","d_score","d_error","n_live","n_draw")])))
cat("member rows", nrow(m), "\n"); print(table(m$status, m$scored, useNA = "ifany"))
cat("fm_ok FALSE", sum(m$fm_ok %in% FALSE), "\n")
ok <- is.finite(m$log_score)
bad <- ok & !(is.finite(m$d_true) & is.finite(m$d_all) & is.finite(m$d_own) & is.finite(m$d_still) & is.finite(m$d_true_own) & is.finite(m$d_score))
cat("score without a distance", sum(bad), "; distance errors", sum(!is.na(m$d_error)), "\n")
cat("draws without population", sum(m$n_live < m$n_draw, na.rm = TRUE), "of", sum(!is.na(m$n_draw)), "\n")
s <- do.call(rbind, lapply(L, function(r) r$state)); print(table(s$run_status, s$completed, useNA = "ifany")); print(table(s$arm, s$engine))
cat("land_valid\n"); print(table(vapply(L, function(r) r$pilot_set, ""), vapply(L, function(r) isTRUE(r$land_valid), NA)))
