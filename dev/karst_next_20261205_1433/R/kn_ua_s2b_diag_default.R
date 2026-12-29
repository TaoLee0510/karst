# kn_ua_s2b_diag_default.R -- line UA, stage 2B, finding on check A5 (main, 2026-12-27): which stored record of default KARST (K0) and of neutral (N) belongs to a row of the pilot's default-rate units
# table: the one of the columns k_*, n_* or the one of def_k_*, def_n_*. Pilot data sets only (label ua_s2a2_20261226). Prints counts and largest differences, no score.
#   Rscript R/kn_ua_s2b_diag_default.R [N]      (one core, seconds; N data sets, first of the table)
Sys.setenv(U3_NO_MAIN = "1", KN_STUDY = normalizePath(getwd()))
sys.source("R/kn_ua_s2b_second_Ver2.R", envir = globalenv())
invisible(u3_setup(normalizePath(getwd())))
study <- normalizePath(getwd()); n <- suppressWarnings(as.integer(commandArgs(TRUE)[1L])); if (is.na(n)) n <- 6L
P <- u3_paths(study, U3$label_pilot, "u1")
td <- u3_tasks(P$tasks[["default"]]); tt <- u3_tasks(P$tasks[["true"]])
cat("rate columns of the default-rate table:", paste(grep("^(def_)?[knt]_(root|id|sha)$", names(td), value = TRUE), collapse = " "), "\n")
j <- match(td$dataset_id, tt$dataset_id)
cat("rows", nrow(td), "; k_sha as in the true-rate table", sum(td$k_sha == tt$k_sha[j]), "; n_sha as in the true-rate table", sum(td$n_sha == tt$n_sha[j]),
    "; def_k_sha equal to k_sha", sum(td$def_k_sha == td$k_sha), "; def_n_sha equal to n_sha", sum(td$def_n_sha == td$n_sha), "\n")
cat("ids of k_*:", paste(sort(unique(sub("^.*__fc", "__fc", td$k_id))), collapse = " | "), "\nids of def_k_*:", paste(sort(unique(sub("^.*__fc", "__fc", td$def_k_id))), collapse = " | "), "\n")
f <- u3_unit_files(P$units[["default"]])
pick <- td$dataset_id[unique(round(seq(1, nrow(td), length.out = n)))]
res <- do.call(rbind, lapply(pick, function(ds) {
  row <- td[td$dataset_id == ds, ]; UR <- u3_read_rec(f[[ds]], need_run = FALSE); m <- as.data.frame(UR$members, stringsAsFactors = FALSE)
  B <- u3_bundle(study, row, c(U3$label_pilot, U3$label1), "default"); b <- u3_map(B, "K0")
  TG <- kus_read_target(study, row$target_root, row$rate_id, ds)$target
  do.call(rbind, lapply(c("k", "def_k", "n", "def_n"), function(cl) {
    arm <- if (grepl("k$", cl)) "K0+default" else "N+default"
    r <- kl2g_read_record(row[[paste0(cl, "_root")]], study, if (grepl("k$", cl)) "karst" else "ref_neutral", row$rate_id, row[[paste0(cl, "_id")]], ds, row[[paste0(cl, "_sha")]])$rec
    x <- m[m$arm == arm & m$engine == "abm5" & m$status == "ok", ]
    d <- vapply(seq_len(nrow(x)), function(i) { h <- as.character(x$horizon[i]); th <- TG$horizons[[h]]; q <- r$q[[h]]; if (is.null(q)) return(NA_real_)
      abs(u3_log_score(th$truth_on_U, q[q > 0] / sum(q[q > 0]), th$S_size, th$truth_out_cells) - x$log_score[i]) }, 0)
    mp <- if (arm == "K0+default" && !is.null(r$map)) { v <- stats::setNames(r$map$mean, as.character(r$map$k)); max(abs(v[names(b)] - b)) } else NA_real_
    data.frame(columns = cl, days = length(d), score_equal = sum(d <= 1e-9, na.rm = TRUE), map_equal = as.integer(isTRUE(mp <= 1e-10)), stringsAsFactors = FALSE)
  }))
}))
print(aggregate(cbind(days, score_equal, map_equal) ~ columns, res, sum), row.names = FALSE)
