# score_forecast.R -- predictive accuracy, support and the flows of failures (plan 3.4). Pure functions. Log scores are natural logs per cell; higher is better.
UA_ACC_EPS <- 0.01

ua_acc_norm <- function(x) { x <- x[is.finite(x) & x > 0]; if (length(x)) x / sum(x) else NULL }
# Forecast from its replicates: every surviving replicate normalised, then the frequencies averaged. All extinct: NULL. Log scores are never averaged over replicates.
ua_acc_mean_replicates <- function(reps) {
  live <- Filter(length, lapply(reps, ua_acc_norm)); if (!length(live)) return(NULL)
  k <- sort(unique(unlist(lapply(live, names))), method = "radix"); m <- numeric(length(k)); names(m) <- k
  for (r in live) m[names(r)] <- m[names(r)] + r
  m / length(live)
}
# S_h = every key any registered map or reference may predict (U_star), the true population and the draw. One set for all methods of a data set and day.
ua_acc_support <- function(U_star, truth, draw) sort(unique(c(U_star, names(truth)[truth > 0], names(draw)[draw > 0])), method = "radix")
ua_acc_check_forecast <- function(q, S) if (length(bad <- setdiff(names(q)[q > 0], S))) ua_acc_stop(sprintf("a forecast has mass on %d karyotype(s) outside the registered support", length(bad)))

# LS = sum p log(0.99 q + 0.01/|S|). `truth`: counts of the whole population (or of the draw).
ua_acc_ls <- function(truth, q, S) {
  p <- ua_acc_norm(truth); q <- ua_acc_norm(q)
  if (is.null(p)) return(list(ls = NA_real_, status = "no true population")); if (is.null(q)) return(list(ls = NA_real_, status = "no forecast"))
  ua_acc_check_forecast(q, S); if (!all(names(p) %in% S)) ua_acc_stop("the target lies outside the registered support")
  qi <- q[names(p)]; qi[is.na(qi)] <- 0
  list(ls = sum(p * log((1 - UA_ACC_EPS) * unname(qi) + UA_ACC_EPS / length(S))), status = "ok")
}
# LS by groups of keys: mass term P_g log Q_g and term within the group. groups: named list of disjoint key sets; the rest of S is added as "rest". The parts add up to LS.
ua_acc_ls_parts <- function(truth, q, S, groups) {
  p <- ua_acc_norm(truth); q <- ua_acc_norm(q); g <- rep("rest", length(S)); names(g) <- S
  for (n in names(groups)) { k <- intersect(groups[[n]], S); if (any(g[k] != "rest")) ua_acc_stop("the key groups overlap"); g[k] <- n }
  P <- Q <- stats::setNames(numeric(length(S)), S); P[names(p)] <- p; Q[names(q)] <- q; Qs <- (1 - UA_ACC_EPS) * Q + UA_ACC_EPS / length(S)
  out <- do.call(rbind, lapply(c(names(groups), "rest"), function(n) { i <- g == n; Pg <- sum(P[i]); Qg <- sum(Qs[i]); on <- i & P > 0
    data.frame(group = n, keys = sum(i), P = Pg, Q = Qg, mass_term = if (Pg > 0) Pg * log(Qg) else 0, within_term = if (any(on)) sum(P[on] * log(Qs[on] / Qg)) else 0, stringsAsFactors = FALSE) }))
  ls <- ua_acc_ls(truth, q, S)$ls
  if (abs(sum(out$mass_term + out$within_term) - ls) > 1e-12 * max(1, abs(ls))) ua_acc_stop("the parts of the log score do not add up")
  out
}
ua_acc_tv <- function(a, b) { a <- ua_acc_norm(a); b <- ua_acc_norm(b); k <- union(names(a), names(b)); x <- a[k]; y <- b[k]; x[is.na(x)] <- 0; y[is.na(y)] <- 0; sum(abs(x - y)) / 2 }
# K_h = log sum w exp(h e) - h sum w e: how much an error e of the rates (per day) distorts a population after h days.
ua_acc_K <- function(e, w, h) { ok <- is.finite(e) & w > 0; if (sum(ok) < 2L) return(NA_real_); w <- w[ok] / sum(w[ok]); x <- h * e[ok] + log(w); m <- max(x); m + log(sum(exp(x - m))) - h * sum(w * e[ok]) }
# Change of the mean karyotype from the start: angle and cosine between the forecast's and the true change, and the ratio of their lengths.
ua_acc_change <- function(start, truth, q) {
  s <- ua_acc_norm(start); t <- ua_acc_norm(truth); q <- ua_acc_norm(q); if (is.null(s) || is.null(t) || is.null(q)) return(c(cosine = NA_real_, angle = NA_real_, length_ratio = NA_real_))
  mean_cn <- function(p) colSums(ua_acc_cn(names(p)) * unname(p)); a <- mean_cn(t) - mean_cn(s); b <- mean_cn(q) - mean_cn(s); zero <- function(l) if (l < 1e-9) 0 else l; la <- zero(sqrt(sum(a^2))); lb <- zero(sqrt(sum(b^2)))   # a forecast of no change has no direction
  co <- if (la > 0 && lb > 0) max(-1, min(1, sum(a * b) / (la * lb))) else NA_real_
  c(cosine = co, angle = 180 * acos(co) / pi, length_ratio = if (la > 0) lb / la else NA_real_)
}
ua_acc_major_error <- function(majors, truth, q) { p <- ua_acc_norm(truth); q <- ua_acc_norm(q); if (!length(majors) || is.null(p) || is.null(q)) return(NA_real_); a <- q[majors]; b <- p[majors]; a[is.na(a)] <- 0; b[is.na(b)] <- 0; mean(abs(a - b)) }

# ---- flows ------------------------------------------------------------------------------------------------
# Reasons that belong to the data (a scientific failure) and may be replaced by a neutral forecast in the flow "use". Everything else is a technical state and never turns into a success.
UA_ACC_SCIENTIFIC <- c("no major column", "no map", "no start cell on the map", "map empty or not finite", "extinct", "start mean fitness not positive", "fit failed", "state cap")
UA_ACC_TECHNICAL <- c("forbidden read", "missing target", "wrong build", "unsupported_K", "software error", "not run")
# One row per method, data set, day: status "ok" or a reason of the two lists. fallback: rows N0 then NC of the same data set and day.
ua_acc_use_flow <- function(scores, methods) {
  known <- c("ok", UA_ACC_SCIENTIFIC, UA_ACC_TECHNICAL); if (length(b <- setdiff(scores$status, known))) ua_acc_stop(paste("unknown status:", b[1L]))
  id <- paste(scores$dataset_id, scores$horizon, sep = "|"); if (anyDuplicated(paste(scores$method, id))) ua_acc_stop("a method has two rows for one data set and day")
  get <- function(m) { x <- scores[scores$method == m, ]; x[match(unique(id), id[scores$method == m]), ] }
  n0 <- get("N0"); nc <- get("NC"); u <- unique(id)
  do.call(rbind, lapply(methods, function(m) { x <- get(m); if (anyNA(x$status)) ua_acc_stop(paste("planned rows without a record:", m))
    sci <- x$status %in% UA_ACC_SCIENTIFIC; src <- ifelse(x$status == "ok", "native", ifelse(sci & n0$status %in% "ok", "N0", ifelse(sci & nc$status %in% "ok", "NC", "none")))
    data.frame(method = m, unit = u, native_status = x$status, source = src, ls = ifelse(src == "native", x$ls, ifelse(src == "N0", n0$ls, ifelse(src == "NC", nc$ls, NA_real_))), stringsAsFactors = FALSE) }))
}
# Data sets on which every method of the list has a native forecast at every day: the membership is fixed from the states, before any score is compared.
ua_acc_common_native <- function(scores, methods, horizons = c(11, 26, 70)) {
  s <- scores[scores$method %in% methods & scores$horizon %in% horizons & scores$status == "ok", ]; n <- table(s$dataset_id); names(n)[n == length(methods) * length(horizons)]
}
