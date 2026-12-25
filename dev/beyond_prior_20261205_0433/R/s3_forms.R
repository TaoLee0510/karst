# Step 3: what a task stores beyond step 1's record (W3.4m; fields agreed with W3.4s, 2026-12-06; slot names from W3.2's final list).
# result$forms is a list; an entry appears only for the form that makes it. A slot that is missing or fails is recorded in
# forms$field_errors, never silently dropped.
#
#   forms$k0c_path     list of 4 (S_0..S_3): stage, S (chromosomes, as the stage table gives them), status ("ok", "failed", "not reached"), seconds,
#                      convergence, min_eigen, posterior_objective, history, scales, driver_chromosomes, prediction (every node), extract (full)
#   forms$k0c_stages   one row per CANDIDATE fit of every stage (W3.2: stage, S_before, chromosome, abs_dosage, status, message, convergence,
#                      min_eigen, V, G, eligible, chosen, seconds); forms$k0c_path_table (stage, chromosomes, added, gain, reached, seconds);
#                      forms$k0c_info (threshold, candidates, max, keep_path, constant C, V0, returned_stage, returned_chromosomes)
#   forms$a0s          list(start1, start2, kept, rule, table): a start = row of diagnostics$scale_search (seconds, status, convergence,
#                      min_eigen, accepted, healthy, history, posterior_objective) + prediction (every node) + extract (full)
#   forms$pool         list(level, initial_pool, states = diagnostics$initial_pool_states (karyotype, major, fed, balance_residual))
#   forms$unseen_range the table fit$unseen_range (K1d), forms$unseen_info = diagnostics$unseen_range$scenarios,
#                      forms$reference_weights = diagnostics$unseen_range$reference (karyotype, cells, weight)
#   forms$k1d_status   "ok", "not requested", or "failed: <message>" (a K1d failure never fails the fit record)
#   forms$field_errors character vector

s3_pred_of <- function(fit, karyotypes) {
  standard <- c("karyotype", "relative_fitness", "relative_sd", "relative_sd_model", "shell")
  p <- stats::predict(fit, karyotypes)
  out <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
                    model_sd = p$relative_sd_model, shell = p$shell, stringsAsFactors = FALSE)
  extra <- setdiff(names(p), standard)
  if (length(extra)) { e <- as.data.frame(p[extra], stringsAsFactors = FALSE); names(e) <- paste0("predict_", extra); out <- cbind(out, e) }
  out
}

# One stored fit object (K0c path fit, A0s start): W3.2 stores them WITHOUT $data; the data of the returned fit is attached to predict and extract.
s3_fit_record <- function(f, data, karyotypes) {
  if (is.null(f)) return(list(status = "not reached"))
  f$data <- data
  rec <- list(status = "ok")
  d <- f$diagnostics
  rec$seconds <- if (!is.null(d$seconds)) d$seconds else NA_real_
  rec$convergence <- if (!is.null(d$convergence)) d$convergence else NA
  rec$min_eigen <- tryCatch(d$optimisation$min_eigen, error = function(e) NULL)
  rec$posterior_objective <- d$posterior_objective
  rec$history <- d$history
  rec$driver_chromosomes <- f$settings$driver_chromosomes
  rec$prediction <- tryCatch(s3_pred_of(f, karyotypes), error = function(e) { rec$prediction_error <<- conditionMessage(e); NULL })
  rec$extract <- tryCatch(bp_karst_extract(f), error = function(e) { rec$extract_error <<- conditionMessage(e); NULL })
  rec$scales <- if (!is.null(rec$extract)) rec$extract$scales else NULL
  if (is.null(rec$prediction) || is.null(rec$extract)) rec$status <- "record incomplete"
  rec
}

s3_forms_extract <- function(fit, args, karyotypes) {
  forms <- list(field_errors = character())
  err <- function(...) forms$field_errors <<- c(forms$field_errors, paste0(...))
  tc <- function(expr, what) tryCatch(expr, error = function(e) { err(what, ": ", conditionMessage(e)); NULL })
  d <- fit$diagnostics
  if (!is.null(args$driver_screen)) {                     # K0c
    ds <- d$driver_screen
    if (is.null(ds)) err("K0c: diagnostics$driver_screen missing") else {
      forms$k0c_stages <- ds$stages
      forms$k0c_path_table <- ds$path
      forms$k0c_info <- ds[setdiff(names(ds), c("stages", "path"))]
      pf <- fit$driver_screen_path
      if (is.null(pf)) err("K0c: fit$driver_screen_path missing")
      forms$k0c_path <- lapply(0:3, function(s) {
        f <- if (length(pf) >= s + 1L) pf[[s + 1L]] else NULL
        rec <- tc(s3_fit_record(f, fit$data, karyotypes), paste0("K0c path S_", s)); if (is.null(rec)) rec <- list(status = "failed")
        rec$stage <- s
        pt <- ds$path
        rec$S <- if (is.data.frame(pt) && "stage" %in% names(pt) && any(pt$stage == s)) pt$chromosomes[pt$stage == s][[1L]] else NULL
        rec
      })
    }
  }
  if (!is.null(args$scale_search) && !identical(args$scale_search, "single")) {   # A0s
    tab <- d$scale_search
    sf <- fit$scale_search_fits
    if (is.null(tab) || is.null(sf)) err("A0s: diagnostics$scale_search or fit$scale_search_fits missing") else {
      one <- function(i, f) { r <- tc(s3_fit_record(f, fit$data, karyotypes), paste0("A0s start ", i)); if (is.null(r)) r <- list(status = "failed")
        c(r, list(row = if (is.data.frame(tab) && nrow(tab) >= i) tab[i, , drop = FALSE] else NULL)) }
      forms$a0s <- list(start1 = one(1L, sf[[1L]]), start2 = one(2L, if (length(sf) >= 2L) sf[[2L]] else NULL), table = tab,
                        kept = if (is.data.frame(tab) && "kept" %in% names(tab)) which(tab$kept) else NULL, rule = d$scale_search_rule)
    }
  }
  if (!is.null(args$initial_pool) && !identical(args$initial_pool, "none")) {     # K1a, K1a-wide
    forms$pool <- list(level = fit$posterior$zeta_level, initial_pool = d$initial_pool, states = d$initial_pool_states)
    if (is.null(d$initial_pool)) err("K1a: diagnostics$initial_pool missing")
    if (is.null(d$initial_pool_states)) err("K1a: diagnostics$initial_pool_states missing")
  }
  if (isTRUE(args$unseen_range)) {                        # K1d
    if (is.null(fit$unseen_range)) { forms$k1d_status <- paste0("failed: ", if (!is.null(d$unseen_range$error)) paste(d$unseen_range$error, collapse = " ") else "no table"); err("K1d: fit$unseen_range missing") } else {
      forms$unseen_range <- fit$unseen_range
      forms$unseen_info <- d$unseen_range$scenarios
      forms$reference_weights <- d$unseen_range$reference
      forms$k1d_status <- "ok"
      if (is.null(forms$reference_weights)) err("K1d: diagnostics$unseen_range$reference missing")
    }
  } else forms$k1d_status <- "not requested"
  forms
}

`%||%` <- function(a, b) if (is.null(a)) b else a
