# p02: the qualification measures of DEFINITION.md section 9 on prototype
# landscapes: single-wavelength controls, the global mixture and patchy mixtures.
# Truth only (fitness of drawn landscapes); nothing is simulated or fitted.
# Base seeds 160001-160015 (the calibration/prototype range, never a design seed).
#
#   Rscript landscape/proto/p02_qualify.R [N_LANDSCAPES]     (cwd: the karst repository)
#
# Writes landscape/proto/out/p02_landscapes.tsv (one row per landscape and
# condition) and p02_summary.tsv (medians per condition).
source("dev/karst_next_20261205_1433/landscape/proto/kn_proto_lib.R")
args <- commandArgs(trailingOnly = TRUE)
n_land <- if (length(args)) as.integer(args[[1L]]) else 12L
out <- "dev/karst_next_20261205_1433/landscape/proto/out"
k0 <- rep(2L, 22L)

measure <- function(cond, S, fit, lo, hi, mx = NULL) {
  key <- function(m) paste("proto|p02", cond, S, m, sep = "|")
  row <- data.frame(condition = cond, S = S, stringsAsFactors = FALSE)
  row$founder_fitness <- fit(matrix(k0, nrow = 1L))
  row$founder_sd <- kn_founder_sd(fit, k0)
  for (r in c(2L, 4L, 8L)) {
    kn_set_seed(key(paste0("patch", r)))
    p <- kn_patchiness(fit, k0, lo, hi, r, M = 400L, m = 4L, W = 16L)
    row[[paste0("vb_r", r)]] <- p[["v_between"]]
    row[[paste0("vw_r", r)]] <- p[["v_within"]]
    row[[paste0("share_r", r)]] <- p[["share"]]
  }
  kn_set_seed(key("tails"))
  t <- kn_tails(fit, k0, lo, hi, n = 200L, W = 16L)
  row$effect_sd <- t[["sd"]]; row$kurtosis <- t[["kurtosis"]]; row$share_3med <- t[["share_3med"]]
  kn_set_seed(key("tails4"))
  t4 <- kn_tails(fit, k0, lo, hi, n = 200L, W = 4L)
  row$kurtosis_w4 <- t4[["kurtosis"]]; row$share_3med_w4 <- t4[["share_3med"]]
  kn_set_seed(key("peaks"))
  p <- kn_peaks(fit, k0, lo, hi, n = 200L, W = 16L)
  row$peaks_distinct <- p$n_distinct; row$peaks_converged <- p$converged
  row$peak_sd_distinct <- p$peak_sd_distinct; row$peak_sd_basin <- p$peak_sd_basin
  row$peak_median_height <- stats::median(p$height[p$distinct]); row$peak_median_steps <- stats::median(p$steps)
  row$chance <- NA_real_; row$attempt <- NA_integer_; row$dead_share <- NA_real_
  for (sv in c(1L, 2L, 3L, 4L, 6L, 8L, 12L, 16L)) row[[paste0("agree_s", sv)]] <- NA_real_
  row$gate_contrast <- NA_real_; row$var_log_rug <- NA_real_
  row$J <- NA_integer_; row$levels <- NA_character_; row$wavelength_span <- NA_real_
  if (!is.null(mx)) {
    row$attempt <- mx$attempt; row$dead_share <- mx$founder_dead_share
    row$J <- length(mx$comp); row$levels <- paste(mx$comp_specs, collapse = ",")
    lv <- vapply(mx$comp, function(cp) as.numeric(cp$level), numeric(1))
    row$wavelength_span <- max(lv) / min(lv)
    if (mx$gate == "softmax") {
      kn_set_seed(key("agree"))
      a <- kn_agreement(mx, n = 400L)
      row$chance <- a$chance
      for (j in seq_along(a$s)) row[[paste0("agree_s", a$s[j])]] <- a$agree[j]
      kn_set_seed(key("contrast"))
      gc <- kn_gate_contrast(mx, n = 300L)
      row$gate_contrast <- gc[["contrast"]]; row$var_log_rug <- gc[["var_log_rug"]]
    }
  }
  row
}

base <- list(gate = "softmax", eta = KN$eta, amp_sd = KN$amp_sd, c = 1)
conds <- list()
for (J in 2:4) for (patch in c(2L, 4L, 8L)) for (b in c("sharp", "gradual"))
  conds[[sprintf("patchy_J%d_p%d_%s", J, patch, b)]] <- utils::modifyList(base, list(J = J, patch = patch, boundary = b))
main <- utils::modifyList(base, list(J = 3L, patch = 4L, boundary = "gradual"))
conds[["global_J3"]] <- utils::modifyList(base, list(J = 3L, gate = "global"))
conds[["global_J3_equal"]] <- utils::modifyList(base, list(J = 3L, gate = "global", eta = 0, amp_sd = 0))
conds[["equal_J3_p4_gradual"]] <- utils::modifyList(main, list(eta = 0, amp_sd = 0))
conds[["heightonly_J3_p4_gradual"]] <- utils::modifyList(main, list(amp_sd = 0))
conds[["amponly_J3_p4_gradual"]] <- utils::modifyList(main, list(eta = 0))
conds[["continuous_J2to6_p4_gradual"]] <- utils::modifyList(base, list(J_set = 2:6, continuous = TRUE, patch = 4L, boundary = "gradual"))
# sensitivity only (not the note's constants): tau 0.5, height wavelength 0.8, height field not divided by sqrt(2)
for (J in 2:4) conds[[sprintf("sens_tau0.5_J%d_p4", J)]] <- utils::modifyList(base, list(J = J, patch = 4L, tau = 0.5))
conds[["sens_lv0.8_J3_p4_gradual"]] <- utils::modifyList(main, list(lambda_v = 0.8))
conds[["sens_heightdiv1_J3_p4_gradual"]] <- utils::modifyList(main, list(height_div = 1))

rows <- list()
lo <- rep(1L, 22L); hi <- rep(8L, 22L)
started <- proc.time()[["elapsed"]]
for (w in KN$grf_levels) for (i in seq_len(15L)) {
  S <- 160000L + i
  cond <- sprintf("control_G%s", w)
  x <- rv_landscape_grf(kn_seed(paste("proto|p02|control", w, S, sep = "|")), w)
  fit <- function(K) kn_grf(K, x$centroids, x$lambda)
  rows[[length(rows) + 1L]] <- measure(cond, S, fit, lo, hi)
}
cat(sprintf("controls done, %.0f s\n", proc.time()[["elapsed"]] - started))
for (cond in names(conds)) {
  for (i in seq_len(n_land)) {
    S <- 160000L + i
    mx <- kn_mix_new(conds[[cond]], S)
    rows[[length(rows) + 1L]] <- measure(cond, S, kn_mix_fit(mx), mx$lo, mx$hi, mx)
  }
  cat(sprintf("%s done, %.0f s\n", cond, proc.time()[["elapsed"]] - started))
}
tab <- do.call(rbind, rows)
num <- vapply(tab, is.double, logical(1))
tab_out <- tab; tab_out[num] <- lapply(tab_out[num], function(v) signif(v, 6))
write.table(tab_out, file.path(out, "p02_landscapes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
med <- function(v) stats::median(v, na.rm = TRUE)
summary_tab <- do.call(rbind, lapply(split(tab, factor(tab$condition, levels = unique(tab$condition))), function(d)
  data.frame(condition = d$condition[1L], n = nrow(d), founder_sd = med(d$founder_sd), effect_sd = med(d$effect_sd),
             vb_r2 = med(d$vb_r2), vb_r4 = med(d$vb_r4), vb_r8 = med(d$vb_r8),
             share_r2 = med(d$share_r2), share_r4 = med(d$share_r4), share_r8 = med(d$share_r8),
             kurtosis = med(d$kurtosis), kurtosis_w4 = med(d$kurtosis_w4), share_3med = med(d$share_3med),
             peaks_distinct = med(d$peaks_distinct), peak_sd_distinct = med(d$peak_sd_distinct),
             peak_sd_basin = med(d$peak_sd_basin), gate_contrast = med(d$gate_contrast),
             half_distance_pooled = {
               sv <- c(1L, 2L, 3L, 4L, 6L, 8L, 12L, 16L)
               a <- vapply(sv, function(x) mean(d[[paste0("agree_s", x)]]), numeric(1))
               if (anyNA(a)) NA_real_ else kn_half_distance(sv, a, mean(1 / d$J))
             },
             rejected_draws = sum(d$attempt, na.rm = TRUE))))
summary_out <- summary_tab; numc <- vapply(summary_out, is.double, logical(1))
summary_out[numc] <- lapply(summary_out[numc], function(v) signif(v, 4))
write.table(summary_out, file.path(out, "p02_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(summary_out, row.names = FALSE)
cat("p02 done\n")
