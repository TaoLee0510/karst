# T08: landscape scoring -- sign flip of G, kernel, centring, edges, identities, flat and missing classes, against the old code and by hand. Needs karst in R_LIBS (kernel only).
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({
  ua_acc_boot(packages = c("digest", "karst"), old = c("R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_measures.R", "R/kn_l2d_m1_score_Ver3.R"), own = "score_landscape.R")
  source(file.path(Sys.getenv("CODE"), "tests", "helper.R")); t_start("T08")
  pij <- utils::getFromNamespace("karst_pij_cpp", "karst"); g <- expand.grid(cn = 0:8, b = c(5e-5, 1.1e-4, 4.9e-4, 2.2e-3, 1e-2, 0.3))
  t_near("kernel_equals_the_package", mapply(ua_acc_stay, g$cn, g$b), mapply(function(n, b) pij(as.integer(n), as.integer(n), b), g$cn, g$b), 1e-14)
  # the sign flip of plan 3.1
  k <- rbind(rep(2L, 22), c(3L, rep(2L, 21))); b <- c(1, 1.002); hist <- diff(log1p(0.1 * b) / 0.1); G <- diff(ua_acc_G(b, ua_acc_v(k, 0.0022, "abm_karst")))
  s <- function(cn) sum(sapply(seq(0, cn, 2), function(m) choose(cn, m) * 0.0022^m * (1 - 0.0022)^(cn - m) * choose(m, m / 2) / 2^m)); byhand <- (log(1 + 0.1 * 1.002 * (2 * s(3) * s(2)^21 - 1)) - log(1 + 0.1 * (2 * s(2)^22 - 1))) / 0.1
  t_near("historical_step_positive", hist, 0.001818, 1e-6); t_near("G_step_negative", G, -0.002184, 1e-6); t_near("G_step_by_hand", G, byhand, 1e-13)
  # a toy data set: counts, benchmark of the old sampler, random fitness
  set.seed(7); obs <- t_keys(40, 11); ct <- cbind(`0` = rpois(length(obs), 3), `26` = rpois(length(obs), 4)); rownames(ct) <- obs; ct <- ct[rowSums(ct) > 0, ]
  nd <- kn_run2_stt_scoring_nodes(ct, 1L, 8L, 300L, 300L, seed = 5L); nd$count <- nd$count_t0 + nd$count_t1; K <- ua_acc_cn(nd$karyotype)
  t_ok("labels_round_trip", identical(ua_acc_label(K), nd$karyotype)); set.seed(8); w <- rnorm(22, 0, 0.05); nd$fitness <- as.numeric(0.9 + (K - 2) %*% w + rnorm(nrow(K), 0, 0.03)); nd$fitness[c(50, 60)] <- c(-0.1, NA)
  beta <- 4.9e-4; pr <- data.frame(karyotype = rev(nd$karyotype), stringsAsFactors = FALSE); pr$b_native <- rev(ifelse(is.na(nd$fitness), 1, nd$fitness)) * 1.05 + rnorm(nrow(nd), 0, 0.02); pr$b_fc <- pr$b_native; pr$H <- pr$b_native - 1
  for (gen in c("abm_karst", "abm_alfak")) { x <- ua_acc_node_table(nd, pr, 5e-5, beta, gen)
    t_near(paste0("true_G_equals_old_net_rate_", gen), x$G_true, kn_l2d_s_true_net_rate(nd$fitness, K, rep(beta, 22), gen), 1e-12) }
  x <- ua_acc_node_table(nd, pr, 5e-5, beta, "abm_karst")
  t_ok("invalid_truth_is_excluded", identical(which(!x$truth_valid), c(50L, 60L)))
  ww <- ua_acc_weights(x); d0 <- x$distance == 0 & x$truth_valid & x$count >= 5; t_near("weights_by_hand", ww[d0], x$count[d0] / sum(x$count[d0]))
  z <- ua_acc_center(x, "G_native"); t_near("centred_on_the_same_keys", c(sum(ww * ifelse(ww > 0, z$t, 0)), sum(ww * ifelse(ww > 0, z$p, 0))), c(0, 0))
  y <- x; y$G_native <- y$G_native + 3; t_near("a_shift_of_the_level_changes_no_score", ua_acc_node_scores(y, "G_native")$rmse, ua_acc_node_scores(x, "G_native")$rmse, 1e-10)
  y <- x; y$G_native[which(ww > 0)[1L]] <- NA; t_ok("missing_reference_is_not_renormalised", ua_acc_center(y, "G_native")$status != "ok" && all(is.na(ua_acc_node_scores(y, "G_native")$rmse)))
  few <- nd; few$count <- pmin(few$count, 4); t_ok("fallback_weights_use_all_observed", sum(ua_acc_weights(ua_acc_node_table(few, pr, 5e-5, beta, "abm_karst")) > 0) == sum(few$distance == 0 & x$truth_valid & few$count > 0))
  # edges against the old edge builder on the same nodes
  old <- km_edges(nd); val <- x$truth_valid; old <- old[val[old$lo] & val[old$hi], ]; e <- ua_acc_edges(x, major = nd$karyotype[1:6], in_domain = nd$karyotype[1:100])
  t_ok("edges_equal_the_old_builder", setequal(paste(old$lo, old$hi, old$chromosome), paste(e$lo, e$hi, e$chromosome)) && nrow(old) == nrow(e), paste(nrow(e), "steps"))
  t_ok("each_pair_once", !anyDuplicated(paste(pmin(e$lo, e$hi), pmax(e$lo, e$hi)))); t_near("theta_equals_the_old_rule", ua_acc_theta(e$t), km_theta(e$t))
  p <- ua_acc_step(e, x, "G_native"); r <- ua_acc_edge_scores(e, p)
  t_near("rmse_by_hand", r[["rmse"]], sqrt(mean((p - e$t)^2))); t_near("recovery_equals_the_old_rule", r[["slope_large"]], km_recovery(p[abs(e$t) >= r[["theta"]]], e$t[abs(e$t) >= r[["theta"]]])[["value"]])
  t_near("BA_by_hand", r[["BA"]], (mean((p > 0)[e$t > 0]) + mean((p < 0)[e$t < 0])) / 2)
  o <- e$n_major == 1; tt <- ifelse(e$major_is_hi, -e$t, e$t); pp <- ifelse(e$major_is_hi, -p, p); t_near("favourable_recall_by_hand", r[["recall_fav"]], mean(pp[o & tt > 0] > 0))
  t_near("favourable_orientation", (x$G_true[ifelse(e$major_is_hi, e$lo, e$hi)] - x$G_true[ifelse(e$major_is_hi, e$hi, e$lo)])[o], tt[o])
  pm <- p; pm[e$t > 0][1:5] <- NA; pm[e$t < 0][1:3] <- 0; m <- ua_acc_edge_scores(e, pm); hit <- !is.na(pm) & pm * e$t > 0
  t_near("missing_and_zero_steps_are_misses", c(m[["hit_pos"]], m[["hit_neg"]], m[["n_pos"]]), c(sum(hit[e$t > 0]), sum(hit[e$t < 0]), sum(e$t > 0)))
  t_ok("wrong_and_zero_kept_apart", m[["wrong_or_zero_large"]] >= m[["wrong_large"]] && m[["wrong_or_zero_large"]] == sum(!hit[abs(e$t) >= m[["theta"]]]))
  for (b0 in c("up", "down")) t_near(paste0("always_", b0, "_scores_one_half"), ua_acc_edge_scores(e, rep(if (b0 == "up") 1 else -1, nrow(e)))[["BA"]], 0.5)
  t_ok("always_zero_scores_zero", ua_acc_edge_scores(e, rep(0, nrow(e)))[["BA"]] == 0)
  sp <- ua_acc_beta_split(e, x); t_near("beta_split_adds_up", sum(sp[1:3]), sum((p - e$t)^2)); t_ok("beta_split_without_mismatch", ua_acc_beta_split(e, ua_acc_node_table(nd, pr, beta, beta, "abm_karst"))[["beta"]] == 0)
  st <- ua_acc_star_shift(e, p); sh <- p; sh[] <- e$t; one <- e$n_major == 1; sh[one] <- e$t[one] + ifelse(e$major_is_hi[one], -0.02, 0.02); two <- e$n_major != 2; t_near("a_pure_shift_is_found", ua_acc_star_shift(e[two, ], sh[two])[["F_shift"]], 1); t_ok("shift_share_in_range", st[["F_shift"]] >= 0 && st[["F_shift"]] <= 1)
  # flat law: constant b is not flat in G, a class can be empty, zero edges give NA
  fl <- nd; fl$fitness <- 1; pf <- pr; pf$b_native <- 1; xf <- ua_acc_node_table(fl, pf, beta, beta, "abm_karst"); ef <- ua_acc_edges(xf); rf <- ua_acc_edge_scores(ef, ua_acc_step(ef, xf, "G_native"))
  t_ok("constant_rate_is_not_flat_in_G", !ua_acc_flat(ef) && max(abs(ef$t)) > 0); t_ok("one_class_only_gives_NA", is.na(ua_acc_edge_scores(e[e$t > 0, ], p[e$t > 0])[["BA"]])); t_ok("constant_rate_has_one_sign_only", all(ef$t < 0) && rf[["recall_neg"]] == 1 && is.na(rf[["BA"]]) && is.na(rf[["recall_pos"]]), sprintf("%d gains, %d losses", sum(ef$t > 0), sum(ef$t < 0))); t_near("perfect_fit_scores_one", ua_acc_edge_scores(e, e$t)[["BA"]], 1)
  e0 <- ef; e0$t <- 0; t_ok("flat_is_recognised", ua_acc_flat(e0) && is.na(ua_acc_edge_scores(e0, rep(0.01, nrow(e0)))[["BA"]]) && ua_acc_edge_scores(e0, rep(0.01, nrow(e0)))[["false_large"]] == 0 + 1 * (0.01 >= 0.005))
  il <- pr; il$b_native[1L] <- -50; t_ok("illegal_rate_is_a_failure_not_a_target_exclusion", { q <- ua_acc_node_table(nd, il, 5e-5, beta, "abm_karst"); sum(q$illegal) == 1L && sum(q$truth_valid) == sum(x$truth_valid) })
  t_stops("duplicate_karyotype", ua_acc_node_table(nd, rbind(pr, pr[1, ]), 5e-5, beta, "abm_karst")); t_stops("unknown_generator", ua_acc_v(K, beta, "abm_other"))
  t_near("rate_per_chromosome", ua_acc_self(K, rep(beta, 22)), ua_acc_self(K, beta))
  t_end()
})
