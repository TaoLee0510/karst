# T10: forecast scoring -- support, outside mass, extinction, flows, parts of the log score, movement; against the old code and by hand.
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({
  ua_acc_boot(packages = "digest", old = c("R/kn_measures.R", "R/kn_forecast_measures.R"), own = c("score_landscape.R", "score_forecast.R"))
  source(file.path(Sys.getenv("CODE"), "tests", "helper.R")); t_start("T10")
  ks <- t_keys(300, 3); set.seed(4); U <- ks[1:180]; Tr <- stats::setNames(rpois(120, 40) + 1, ks[101:220]); Y <- stats::setNames(rep(8, 80), ks[141:220]); q <- stats::setNames(rgamma(150, 0.5), ks[1:150])
  S <- ua_acc_support(U, Tr, Y); t_ok("support_is_the_union", setequal(S, unique(c(U, names(Tr), names(Y)))) && !is.unsorted(S)); a <- ua_acc_ls(Tr, q, S); inU <- names(Tr) %in% U
  t_near("log_score_equals_the_old_code", a$ls, fm_log_score(Tr[inU], q, length(S), sum(Tr[!inU]))); p <- Tr / sum(Tr); qq <- q / sum(q)
  t_near("log_score_by_hand", a$ls, sum(sapply(names(p), function(k) p[[k]] * log(0.99 * (if (k %in% names(qq)) qq[[k]] else 0) + 0.01 / length(S)))))
  t_ok("order_and_scale_do_not_matter", abs(ua_acc_ls(rev(Tr) * 3, rev(q) * 7, S)$ls - a$ls) < 1e-12); t_stops("mass_outside_the_support_stops", ua_acc_ls(Tr, c(q, `9.9` = 1), S)); t_stops("target_outside_the_support_stops", ua_acc_ls(Tr, q, U))
  t_ok("no_forecast_is_a_status", ua_acc_ls(Tr, NULL, S)$status == "no forecast" && ua_acc_ls(Tr[0], q, S)$status == "no true population")
  g <- list(old = ks[1:100], new = ks[101:150]); b <- ua_acc_ls_parts(Tr, q, S, g); t_near("parts_add_up", sum(b$mass_term + b$within_term), a$ls); t_near("parts_cover_the_target", sum(b$P), 1); t_near("parts_cover_the_forecast", sum(b$Q), 1); t_ok("an_empty_group_adds_nothing", { z <- ua_acc_ls_parts(Tr, q, S, list(none = character(0))); z$mass_term[1] == 0 && z$within_term[1] == 0 })
  t_stops("overlapping_groups_stop", ua_acc_ls_parts(Tr, q, S, list(a = ks[1:5], b = ks[5:9])))
  r <- list(q[1:50] * 10, NULL, q[20:90], stats::setNames(numeric(0), character(0))); m <- ua_acc_mean_replicates(r); t_near("replicate_mean_equals_the_old_code", m[order(names(m))], { o <- fm_replicate_mean(list(r[[1]], NULL, r[[3]], NULL)); o[order(names(o))] })
  t_ok("all_extinct_gives_no_forecast", is.null(ua_acc_mean_replicates(list(NULL, numeric(0))))); t_near("tv_by_hand", ua_acc_tv(c(a = 1, b = 1), c(b = 1, c = 1)), 0.5)
  e <- c(0.01, -0.02, 0.03); w <- c(2, 1, 1); t_near("K_by_hand", ua_acc_K(e, w, 70), log(sum(w / 4 * exp(70 * e))) - 70 * sum(w / 4 * e)); t_ok("K_is_zero_for_a_common_error", abs(ua_acc_K(rep(0.05, 3), w, 70)) < 1e-12 && is.na(ua_acc_K(0.1, 1, 70))); t_ok("K_is_stable", is.finite(ua_acc_K(c(20, -20), c(1, 1), 70)))
  P0 <- stats::setNames(rep(1, 60), ks[1:60]); ch <- ua_acc_change(P0, Tr, q); c2 <- fm_centroid(fm_cn(names(Tr)), Tr) - fm_centroid(fm_cn(names(P0)), P0); c3 <- fm_centroid(fm_cn(names(q)), q) - fm_centroid(fm_cn(names(P0)), P0); t_near("angle_equals_the_old_code", ch[["angle"]], fm_angle(c2, c3), 1e-6); t_near("length_ratio", ch[["length_ratio"]], sqrt(sum(c3^2) / sum(c2^2)))
  t_near("error_at_majors_by_hand", ua_acc_major_error(ks[c(110, 290)], Tr, q), mean(c(abs(qq[[ks[110]]] - p[[ks[110]]]), 0)))
  # flows: only a scientific failure is replaced, by N0 then NC; a technical state is not
  sc <- expand.grid(dataset_id = paste0("d", 1:6), horizon = 11, method = c("CAND", "R2", "N0", "NC"), stringsAsFactors = FALSE); sc$status <- "ok"; sc$ls <- seq_len(nrow(sc)) / 100
  set <- function(d, m, s) { i <- sc$dataset_id == d & sc$method == m; sc$status[i] <<- s; sc$ls[i] <<- NA }; set("d1", "CAND", "no map"); set("d2", "CAND", "extinct"); set("d2", "N0", "start mean fitness not positive"); set("d3", "CAND", "wrong build"); set("d4", "R2", "no map"); set("d5", "CAND", "unsupported_K")
  f <- ua_acc_use_flow(sc, c("CAND", "R2")); ca <- f[f$method == "CAND", ]; t_ok("fallback_order", identical(ca$source, c("N0", "NC", "none", "native", "none", "native")), paste(ca$source, collapse = " ")); t_ok("fallback_value", ca$ls[1] == sc$ls[sc$dataset_id == "d1" & sc$method == "N0"] && is.na(ca$ls[3])); t_ok("original_status_is_kept", ca$native_status[1] == "no map")
  t_ok("common_native_membership", setequal(ua_acc_common_native(sc, c("CAND", "R2"), 11), "d6")); set("d6", "R2", "odd"); t_stops("unknown_status_stops", ua_acc_use_flow(sc, "R2")); t_stops("missing_planned_row_stops", ua_acc_use_flow(sc[!(sc$dataset_id == "d2" & sc$method == "R2") & sc$status != "odd", ], "R2")); t_stops("two_rows_stop", ua_acc_use_flow(rbind(sc, sc[1, ]), "CAND"))
  t_end()
})
