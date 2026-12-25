# prints step3/design/probes/out/probe_scores.tsv compactly (exploratory probes)
x <- utils::read.delim("step3/design/probes/out/probe_scores.tsv", stringsAsFactors = FALSE)
a <- commandArgs(TRUE); if (length(a)) x <- x[x$dataset_id %in% a, ]
x$dataset_id <- sub("^drv_", "", x$dataset_id)
f <- function(v, d = 3) formatC(as.numeric(v), digits = d, format = "f")
out <- data.frame(data = x$dataset_id, label = x$label, code = x$convergence, hist = x$history, sec = round(x$seconds), s_dos = f(x$sigma_dosage), s_cur = f(x$sigma_curvature),
                  s_res = f(x$sigma_residual), maj_rec = f(x$major_recovery), m1_all = f(x$m1_all), drv_part = f(x$driver_part), infl = f(x$inflation_primary, 2),
                  d_dos = f(x$driver_dosage), d_cur = f(x$driver_curvature), r0 = f(x$rmse_d0, 2), r1 = f(x$rmse_d1, 2), r2 = f(x$rmse_d2, 2),
                  pool = f(x$pool_level, 2), n_un = x$unseen_majors, un_lev = f(x$unseen_major_mean_log_expected_t0, 2))
op <- options(width = 320); print(out, row.names = FALSE); options(op)
