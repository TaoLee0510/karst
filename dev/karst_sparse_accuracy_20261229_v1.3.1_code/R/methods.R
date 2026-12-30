# methods.R -- the frozen comparators of the plan (2.5, amendment A2), behind one form of record. Input is the blind record only; the calls are those of the stored records (files of OLD, by hash).
#   U0   the unmodified KARST fit                 K0  its map as as_alfak() exports it          R2  U0 with the repaired map (no level lost, all starting cells kept)
#   UAC  line UA's candidate, a comparator only: KARST with the other trend, repaired map; two time points only          AD, AM  alfak-dev and alfak-main, their own fits
#   NC   no change          N0  every division rate 1          Nmatch  the constant that matches R2 at the start, on R2's own graph          N, T  informed references made from the truth

UA_ACC_FIT_OLD <- c("R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R")
UA_ACC_FC_OLD <- c("R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R")
UA_ACC_FITS <- c(U0 = "RUN/build/baseline/lib", UAC = "OLD/lib_l2d_form3", AD = "OLD/lib_alfak_dev_f93b2d2", AM = "OLD/lib_alfak_main_4ad82b0")
UA_ACC_FLOOR <- 0.05

ua_acc_read_blind <- function(blind) {
  if (!grepl("^[0-9a-f]{16}$", blind)) ua_acc_stop("not a blind id", "guard"); f <- file.path(Sys.getenv("RUN"), "blind", paste0(blind, ".rds")); if (!file.exists(f)) ua_acc_stop("the blind record is missing", "missing_input")
  b <- readRDS(f)$value; if (!identical(names(b), c("format", "counts", "beta", "seeds", "nodes", "domain", "major"))) ua_acc_stop("the blind record holds other fields than a method may see", "guard"); b
}
ua_acc_start <- function(b) { x <- b$counts[, ncol(b$counts)]; x[x > 0] }
# Errors of the environment stop the task; an error of the method is its recorded failure.
ua_acc_try_method <- function(expr) {
  w <- character(0); r <- withCallingHandlers(tryCatch(expr, error = function(e) e), warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") })
  if (inherits(r, "error") && (inherits(r, c("kn_run2_fail", "ua_acc_error", "kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read")) || grepl("cannot allocate|out of memory|std::bad_alloc", conditionMessage(r), ignore.case = TRUE))) stop(r)
  list(result = r, warnings = unique(w), n_warnings = length(w))
}

# The values of one KARST fit at any karyotypes. b_native: division rate at the posterior mode, inside the domain exp(log_birth_mean), outside the model's own rule (its net rate over 2 P_kk - 1, which has no floor).
# b_fc: the repaired export, (relative fitness + level of the fit) / max(2 P_kk - 1, 0.05).
ua_acc_karst_nodes <- function(fit, keys, counts) {
  p <- stats::predict(fit, keys); if (!identical(as.character(p$karyotype), keys)) ua_acc_stop("predict() returns other labels than asked")
  s <- fit$summary; i <- match(keys, s$karyotype); self <- unname(karst:::sparse_joint_self_probability(karst:::parse_karyotypes(keys), fit$data$beta)); net <- 2 * self - 1
  b <- ifelse(is.na(i), ifelse(abs(net) >= UA_ACC_FLOOR, p$fitness_mean / net, NA_real_), exp(s$log_birth_mean[i])); inside <- !is.na(i)
  if (any(abs(b[inside] * net[inside] - p$fitness_mean[inside]) > 1e-9 * abs(p$fitness_mean[inside]))) ua_acc_stop("the division rate and the net rate of the fit do not agree")
  j <- match(keys, rownames(counts)); seen <- !is.na(j) & rowSums(counts)[j] > 0
  data.frame(karyotype = keys, b_native = b, log_birth = log(b), P_self = self, net_native = p$fitness_mean, H = p$relative_fitness, sd = p$relative_sd, sd_model = p$relative_sd_model, b_fc = (p$relative_fitness + fit$trend$reference$fitness) / pmax(net, UA_ACC_FLOOR),
             floor_flag = net < UA_ACC_FLOOR, observed = seen %in% TRUE, in_domain = inside, major = keys %in% s$karyotype[s$major %in% TRUE], dropped = (seen %in% TRUE) & !inside, shell = p$shell, stringsAsFactors = FALSE)
}
# The graph of the repaired map: R_d in the order of the exported map, then the starting karyotypes outside it in byte order. NULL where the original export gives no map.
ua_acc_r2_map <- function(fit, k0, b) {
  if (is.null(k0)) return(NULL); keys <- c(as.character(k0$k), sort(setdiff(names(ua_acc_start(b)), as.character(k0$k)), method = "radix")); n <- ua_acc_karst_nodes(fit, keys, b$counts)
  data.frame(k = keys, mean = n$b_fc, in_domain = n$in_domain, floor_flag = n$floor_flag, stringsAsFactors = FALSE)
}

# One fit. arm: D (the default rate is supplied) or O (the true one). Returns the record; `reason` is empty or one of the words of UA_ACC_SCIENTIFIC / UA_ACC_TECHNICAL.
ua_acc_fit <- function(method, b, arm, dir) {
  beta <- b$beta[[arm]]; y <- b$counts; seeds <- b$seeds$fit; assign("kn_e2_subseed", function(seed_key, tag) unname(seeds[[paste(seed_key, tag, sep = "|")]]), envir = globalenv())
  old <- c(U0 = "karst", UAC = "karst", AD = "alfak-dev", AM = "alfak-main")[[method]]; input <- list(train = list(counts = y), seed = unname(seeds[[old]]), seed_key = old, beta = beta)
  rec <- list(format = "acc131_fit_1", method = method, arm = arm, beta = beta, reason = "", message = "", nodes = NULL, maps = list(), extra = list())
  if (method == "UAC" && ncol(y) != 2L) { rec$reason <- "unsupported_K"; return(rec) }
  if (method %in% c("U0", "UAC")) {
    if (method == "UAC") { if (!"trend_form" %in% names(formals(karst::fit_sparse_joint))) ua_acc_stop("this karst has no other trend", "defect") }
    x <- ua_acc_try_method(if (method == "U0") kn_e2_run_karst(input, NULL) else ua_acc_run_u3(input))
    rec$warnings <- x$warnings; if (inherits(x$result, "error")) { rec$reason <- "fit failed"; rec$message <- conditionMessage(x$result); return(rec) }
    z <- x$result; fit <- z$state$fit; rec$fit <- fit; rec$extra <- c(z$extra, list(convergence = z$convergence, domain = z$domain)); if (is.null(z$map)) rec$no_map_reason <- z$no_map_reason
    keys <- unique(c(b$nodes, names(ua_acc_start(b)), kn_e2_Rd(y))); n <- ua_acc_karst_nodes(fit, keys, y); k0 <- z$map; if (method == "U0") rec$maps$K0 <- k0; rec$maps[[if (method == "U0") "R2" else "UAC"]] <- m <- ua_acc_r2_map(fit, k0, b)
    n$benchmark <- n$karyotype %in% b$nodes; n$delivered <- n$karyotype %in% m$k; n$K0 <- if (is.null(k0)) NA_real_ else k0$mean[match(n$karyotype, k0$k)]; rec$nodes <- n
    if (is.null(k0)) rec$message <- "no karyotype with 10 cells: the original export gives no map"
  } else {
    x <- ua_acc_try_method(kn_e2_run_alfak(old, input, list(tmp = dir))); rec$warnings <- x$warnings
    if (inherits(x$result, "error")) { rec$reason <- "fit failed"; rec$message <- conditionMessage(x$result); return(rec) }
    z <- x$result; rec$maps[[method]] <- z$map; rec$extra <- z$extra; rec$table <- z$state$landscape; q <- ua_acc_try_method(kn_e2_predict_alfak(z$state, b$nodes)); if (inherits(q$result, "error")) { rec$message <- paste("no value outside the table:", conditionMessage(q$result)); i <- match(b$nodes, z$map$k)
      q$result <- data.frame(karyotype = b$nodes, fitness = z$map$mean[i], sd = NA_real_, source = ifelse(is.na(i), NA, "table"), stringsAsFactors = FALSE) }
    rec$warnings <- unique(c(rec$warnings, q$warnings)); rec$nodes <- data.frame(karyotype = q$result$karyotype, b_fc = q$result$fitness, sd = q$result$sd, prediction_source = ifelse(is.na(q$result$source), "unavailable", q$result$source), stringsAsFactors = FALSE)
    if (!any(is.finite(z$map$mean))) { rec$reason <- "map empty or not finite" }
  }
  rec
}
# The comparator of line UA: the calls of its plug-in (form U3, no start given), with the export of the stored fits.
ua_acc_run_u3 <- function(input) {
  ct <- kn_e2_counts_times(input$train); sub <- kn_e2_subseed(input$seed_key, "as_alfak"); set.seed(input$seed)
  fit <- karst::fit_sparse_joint(ct$counts, dt = diff(ct$times), beta = input$beta, trend_form = "U3")
  o <- tryCatch(karst::as_alfak(fit, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE, first_time = ct$times[1L], xval = FALSE, seed = sub), error = function(e) e)
  if (inherits(o, "error") && !grepl("no frequent karyotypes", conditionMessage(o), fixed = TRUE)) stop(o); s <- fit$summary; dom <- as.character(s$karyotype); cv <- fit$diagnostics$convergence
  list(map = if (inherits(o, "error")) NULL else data.frame(k = as.character(o$landscape$k), mean = as.numeric(o$landscape$mean), stringsAsFactors = FALSE), no_map_reason = if (inherits(o, "error")) conditionMessage(o), state = list(fit = fit),
       domain = c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)]), convergence = if (is.numeric(cv) && length(cv) == 1L) as.integer(cv) else NA_integer_, extra = list(build = kn_e2_build_info("karst"), form = "U3"))
}

# ---- forecasts: one engine for all (alfak-dev's), the same five seeds, the rate of the arm ---------------------------------------------------------------
ua_acc_status <- function(s) ifelse(s == "ok", "ok", ifelse(grepl("every replicate extinct", s), "extinct", s))
ua_acc_forecast <- function(map, b, arm) {
  P <- ua_acc_start(b); r <- kn_e2_engine(map, P, b$beta[[arm]], c(11, 26, 70), b$seeds$forecast, NULL)
  list(status = ua_acc_status(r$status), q = r$q, replicates = r$replicates, start_share = r$start_share, x0 = r$x0[r$x0 > 0], n_map = nrow(map), map_sha256 = ua_acc_map_sha(map), abm_seeds = r$engine$abm_seeds, build = r$engine$build$build_id)
}
ua_acc_map_sha <- function(map) if (is.null(map)) NA_character_ else ua_acc_sha256_text(paste(map$k, sprintf("%a", map$mean), sep = "\t"))
ua_acc_no_forecast <- function(reason) list(status = stats::setNames(rep(reason, 3L), c("11", "26", "70")), q = NULL, replicates = NULL, start_share = NA_real_, n_map = 0L)
# Constant maps. N0: rate 1 on R_d and the starting karyotypes. Nmatch: R2's graph in its order, with the mean of its rates over the starting cells.
ua_acc_n0_map <- function(b) { P <- ua_acc_start(b); r <- kn_e2_Rd(b$counts); data.frame(k = c(r, sort(setdiff(names(P), r), method = "radix")), mean = 1, stringsAsFactors = FALSE) }
ua_acc_nmatch_map <- function(map, b) { if (is.null(map)) return(NULL); P <- ua_acc_start(b); w <- P[map$k]; w[is.na(w)] <- 0; m <- sum(w * map$mean) / sum(w); structure(data.frame(k = map$k, mean = m, stringsAsFactors = FALSE), level = m) }
# All forecasts of one fit record (source U0, UAC, AD, AM) or of none (source N0, which also returns the no-change forecast).
ua_acc_forecasts <- function(source, b, arm, fit = NULL) {
  if (source == "N0") { P <- ua_acc_start(b); q <- P / sum(P); n <- c("11", "26", "70"); return(list(N0 = ua_acc_forecast(ua_acc_n0_map(b), b, arm), NC = list(status = stats::setNames(rep("ok", 3L), n), q = stats::setNames(list(q, q, q), n), start_share = 1, n_map = length(P)))) }
  one <- function(m) if (nzchar(fit$reason)) ua_acc_no_forecast(fit$reason) else if (is.null(fit$maps[[m]])) ua_acc_no_forecast("no map") else ua_acc_forecast(fit$maps[[m]], b, arm)
  if (source != "U0") return(stats::setNames(list(one(source)), source)); o <- list(K0 = one("K0"), R2 = one("R2")); m <- if (nzchar(fit$reason)) NULL else ua_acc_nmatch_map(fit$maps$R2, b)
  o$Nmatch <- if (is.null(m)) one("R2") else if (!is.finite(attr(m, "level")) || attr(m, "level") <= 0) ua_acc_no_forecast("start mean fitness not positive") else c(ua_acc_forecast(m, b, arm), level = attr(m, "level")); o
}
# The informed references, from the truth record: N = the true mean rate at the start on every viable karyotype of the reference set, T = the true rates there (arm O only).
ua_acc_references <- function(tr, b, arm) {
  r <- tr$reference; ok <- is.finite(r$fitness) & r$viable; o <- list(N = if (!is.finite(tr$f0) || tr$f0 <= 0) ua_acc_no_forecast("start mean fitness not positive") else ua_acc_forecast(data.frame(k = r$karyotype[ok], mean = tr$f0, stringsAsFactors = FALSE), b, arm))
  if (arm == "O") o$T <- ua_acc_forecast(data.frame(k = r$karyotype[ok], mean = r$fitness[ok], stringsAsFactors = FALSE), b, arm); o
}
