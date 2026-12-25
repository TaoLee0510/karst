# Tables of steps 1 and 2 (PLAN.md). Reads scan/, manifest.tsv and results/
# (step 2, if present). Writes report/step1_*.tsv, report/step2_*.tsv.
# Rscript R/analyse.R
wilson <- function(x, n, z = 1.959964) {
  if (n == 0) return(c(NA_real_, NA_real_))
  p <- x / n
  centre <- (p + z^2 / (2 * n)) / (1 + z^2 / n)
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
  c(centre - half, centre + half)
}
share_table <- function(data, by, flag) {
  groups <- split(data, data[by], drop = TRUE)
  do.call(rbind, lapply(groups, function(g) {
    x <- sum(g[[flag]] %in% TRUE)
    ci <- wilson(x, nrow(g))
    cbind(g[1L, by, drop = FALSE], fits = nrow(g), convergence_1 = sum(g$convergence %in% 1),
          failed = x, share = x / nrow(g), ci_low = ci[1], ci_high = ci[2])
  }))
}
dir.create("report", showWarnings = FALSE)

# Step 1: paper round and Kester.
pk <- utils::read.delim("scan/paper_kester.tsv", stringsAsFactors = FALSE)
ok <- pk[pk$status == "ok", , drop = FALSE]
by_method <- share_table(ok, c("part", "source", "method"), "nlminb_failed")
by_design <- share_table(ok, c("part", "source", "method", "design"), "nlminb_failed")
utils::write.table(by_method, "report/step1_by_method.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(by_design, "report/step1_by_design.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
failed_rows <- ok[ok$nlminb_failed %in% TRUE, , drop = FALSE]
utils::write.table(failed_rows, "report/step1_failed_fits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
not_ok <- pk[pk$status != "ok", , drop = FALSE]
if (nrow(not_ok)) {
  errors <- stats::aggregate(list(runs = rep(1L, nrow(not_ok))),
                             not_ok[c("part", "source", "method", "status", "error_class")], sum)
  utils::write.table(errors, "report/step1_run_errors.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
}
cat("Step 1, paper round and Kester (reported fits):\n")
print(by_method, digits = 3, row.names = FALSE)
cat("\nfailed fits: the record agrees with the scales (all at log 0.01):",
    sum(failed_rows$scales_at_start %in% TRUE), "of", nrow(failed_rows), "\n")
cat("fits at log 0.01 that are not marked failed:", sum(ok$scales_at_start %in% TRUE & !(ok$nlminb_failed %in% TRUE)), "\n")
cat("failed fits whose history had another, converged candidate:",
    sum(failed_rows$other_candidate_converged %in% TRUE), "of", nrow(failed_rows), "\n")
cat("nlminb messages of the reported fits:\n")
print(sort(table(ok$nlminb_message), decreasing = TRUE))

# Step 1: own records.
own <- utils::read.delim("scan/own_records.tsv", stringsAsFactors = FALSE)
own_ok <- own[own$status == "ok", , drop = FALSE]
own_conv <- stats::aggregate(list(fits = rep(1L, nrow(own_ok)), convergence_1 = own_ok$convergence %in% 1L,
                                  seconds = own_ok$seconds),
                             own_ok[c("method", "scenario")], sum)
own_conv$share_convergence_1 <- own_conv$convergence_1 / own_conv$fits
utils::write.table(own_conv, "report/step1_own_convergence.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("\nOwn round: records", nrow(own), "ok", nrow(own_ok), "convergence = 1", sum(own_ok$convergence %in% 1L), "\n")

# Step 2: own refits.
files <- if (dir.exists("results")) list.files("results", pattern = "\\.rds$", full.names = TRUE) else character(0)
if (length(files)) {
  manifest <- utils::read.delim("manifest.tsv", stringsAsFactors = FALSE)
  res <- do.call(rbind, lapply(files, function(f) {
    r <- readRDS(f)
    data.frame(dataset_id = r$id, method = r$method, scenario = r$scenario,
               error = if (is.null(r$error)) NA_character_ else r$error,
               convergence = if (is.null(r$convergence)) NA_real_ else r$convergence,
               nlminb_failed = if (is.null(r$nlminb_failed)) NA else r$nlminb_failed,
               scales_at_start = if (is.null(r$scales_at_start)) NA else r$scales_at_start,
               stage = if (is.null(r$optimisation$stage)) NA_character_ else r$optimisation$stage,
               nlminb_message = if (is.null(r$optimisation$nlminb_message)) NA_character_ else r$optimisation$nlminb_message,
               history = if (is.null(r$history)) NA_real_ else r$history,
               other_candidate_converged = if (is.null(r$history_profile)) NA else
                 any(r$history_profile$convergence[abs(r$history_profile$history - r$history) > 1e-9] == 0),
               fit_seconds = if (is.null(r$fit_seconds)) NA_real_ else r$fit_seconds,
               stringsAsFactors = FALSE)
  }))
  utils::write.table(res, "report/step2_refits.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
  done <- res[is.na(res$error), , drop = FALSE]
  cat("\nStep 2: tasks", nrow(manifest), "results", nrow(res), "errors", sum(!is.na(res$error)),
      "convergence = 0 in refit (should be 0):", sum(done$convergence %in% 0), "\n")
  # P(failed) = P(convergence = 1) x P(failed | convergence = 1), per method,
  # stratified by scenario (the sample is proportional within method).
  est <- do.call(rbind, lapply(split(own_conv, own_conv$method), function(m) {
    strata <- lapply(seq_len(nrow(m)), function(i) {
      d <- done[done$method == m$method[i] & done$scenario == m$scenario[i], , drop = FALSE]
      c(N = m$fits[i], C = m$convergence_1[i], n = nrow(d), x = sum(d$nlminb_failed %in% TRUE))
    })
    s <- do.call(rbind, strata)
    p <- ifelse(s[, "n"] > 0, s[, "x"] / s[, "n"], 0)
    estimate <- sum(s[, "C"] * p) / sum(s[, "N"])
    fpc <- ifelse(s[, "C"] > 1, (s[, "C"] - s[, "n"]) / (s[, "C"] - 1), 0)
    variance <- sum((s[, "C"] / sum(s[, "N"]))^2 * ifelse(s[, "n"] > 1, p * (1 - p) / (s[, "n"] - 1), 0) * fpc)
    ci <- wilson(sum(s[, "x"]), sum(s[, "n"]))
    data.frame(method = m$method[1], fits = sum(s[, "N"]), convergence_1 = sum(s[, "C"]),
               refitted = sum(s[, "n"]), failed_in_sample = sum(s[, "x"]),
               share_of_conv1 = sum(s[, "x"]) / sum(s[, "n"]), conv1_ci_low = ci[1], conv1_ci_high = ci[2],
               estimate = estimate, se = sqrt(variance),
               estimated_failed_fits = estimate * sum(s[, "N"]), stringsAsFactors = FALSE)
  }))
  utils::write.table(est, "report/step2_estimate.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
  by_scenario <- share_table(transform(done, convergence = 1), c("method", "scenario"), "nlminb_failed")
  utils::write.table(by_scenario, "report/step2_by_scenario.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
  print(est, digits = 3, row.names = FALSE)
  print(by_scenario, digits = 3, row.names = FALSE)
  cat("failed refits whose history had another, converged candidate:",
      sum(done$other_candidate_converged[done$nlminb_failed %in% TRUE] %in% TRUE), "of",
      sum(done$nlminb_failed %in% TRUE), "\n")
}
