# inventory.R -- the 1,014 stored fits of line UA on its 338 pilot sets (plan 4.2, 4.3): 338 sets x 3 settings (default; growth level of the starting cloud free; starting shares free), all at the supplied default rate. Nothing is fitted here.
UA_ACC_SETTINGS <- c("default", "balance_free", "initial_free"); UA_ACC_INV_ROOT <- "results_hpc/ua/ua_s2a2_20261226"
ua_acc_inv_files <- function(r, setting) {
  base <- if (r$root == "results") "results/run2" else r$root; list(bundle = file.path(UA_ACC_INV_ROOT, "maps_default", setting, r$rate_id, paste0(r$dataset_id, "__ua__bundle.rds")), refit = file.path(UA_ACC_INV_ROOT, "fits_default", setting, r$rate_id, paste0(r$dataset_id, "__ua__fit.rds")),
    record = file.path(base, "fits", "karst", r$rate_id, sprintf("%s__fit__karst__%s__%s.rds", r$dataset_id, if (r$rate_id == "r1") "both" else "default", if (r$root == "results") "default" else "L2d-U0"))   # the coupled round filed the unmodified fit under the name L2d-U0
   , truth = file.path(base, "truths", if (r$root == "results") file.path("truth", r$rate_id) else r$generator, paste0(r$dataset_id, "__truth.rds")))
}
# Counts of a set of list D, checked against the hash of the counts in the list (days and cells by karyotype, as the facts were made).
ua_acc_read_counts <- function(r) {
  f <- ua_acc_data_file(r, "datasets"); ua_acc_assert_read(f); if (!file.exists(f)) ua_acc_stop("a data set file is missing", "missing_input"); d <- readRDS(f); y <- d$counts; s <- y[order(rownames(y), method = "radix"), , drop = FALSE]
  if (!identical(d$dataset_id, r$dataset_id) || !identical(ua_acc_sha256_text(c(paste(d$days_rel, collapse = ";"), paste(rownames(s), apply(s, 1L, paste, collapse = ";"), sep = "\t"))), r$counts_sha256)) ua_acc_stop("the counts differ from the hash in the frozen list"); y
}
# The state of a fitted step against the true one: right, wrong, zero or missing.
UA_ACC_STATES <- c("right", "wrong", "zero", "missing")
ua_acc_state <- function(p, t) factor(ifelse(!is.finite(p), "missing", ifelse(p == 0, "zero", ifelse(p * t > 0, "right", "wrong"))), UA_ACC_STATES)
# Pairs around a frequent karyotype m: chromosome c, the neighbours with one copy more and one copy less, exactly one of them with training cells. The case is the step from m to the side without cells.
# One row per case: index of the edge, sign that turns the edge (higher minus lower) into "m to neighbour", and the side with cells. Both neighbours must be benchmark karyotypes with a valid true value.
ua_acc_opposite <- function(edges, nodes) {
  k <- nodes$karyotype; mj <- edges$n_major > 0L; one <- function(m, nb, edge, up) data.frame(m = m, chromosome = edges$chromosome[edge], up = up, edge = edge, seen = nodes$count[nb] > 0, stringsAsFactors = FALSE)
  lo_major <- edges$n_major == 2L | (edges$n_major == 1L & !edges$major_is_hi); hi_major <- edges$n_major == 2L | edges$major_is_hi; i <- which(mj & lo_major); j <- which(mj & hi_major)
  s <- rbind(if (length(i)) one(edges$lo[i], edges$hi[i], i, TRUE), if (length(j)) one(edges$hi[j], edges$lo[j], j, FALSE)); if (is.null(s)) return(data.frame(edge = integer(0), turn = numeric(0), seen_side = character(0)))
  key <- paste(s$m, s$chromosome); u <- s[s$up, ]; d <- s[!s$up, ]; a <- match(key[s$up], key[!s$up]); ok <- !is.na(a); u <- u[ok, ]; d <- d[a[ok], ]; x <- xor(u$seen, d$seen); u <- u[x, ]; d <- d[x, ]
  data.frame(edge = ifelse(u$seen, d$edge, u$edge), turn = ifelse(u$seen, -1, 1), seen_side = ifelse(u$seen, "gain", "loss"), stringsAsFactors = FALSE)
}
ua_acc_count <- function(...) { x <- as.data.frame(table(...), stringsAsFactors = FALSE); x[x$Freq > 0, , drop = FALSE] }

# One pilot set. have/get read stored files. Returns the three inventory rows and the counts of changes.
ua_acc_inventory <- function(r, counts, have, get, sha) {
  inv <- list(); fits <- list(); prev <- NULL
  for (s in UA_ACC_SETTINGS) { f <- ua_acc_inv_files(r, s); o <- data.frame(dataset_id = r$dataset_id, setting = s, bundle = f$bundle, bundle_found = have(f$bundle), outcome = NA, fit_source = NA, fit_file = NA, fit_found = NA, fit_sha256 = NA, sha_agrees = NA, reason = "", initial_state = NA, balance_level = NA, balance_sd = NA, balance_level_sd = NA, history = NA, convergence = NA, stringsAsFactors = FALSE)
    if (o$bundle_found) { b <- get(f$bundle); o$outcome <- b$outcome; o$fit_source <- if (is.null(b$fit_source)) NA else b$fit_source; own <- identical(b$fit_source, "refit"); o$fit_file <- if (own) f$refit else f$record; o$fit_found <- have(o$fit_file)
      # a set without a map has a bundle that names no fit: the default fit is then in its own record, the other settings were not fitted
      if (o$fit_found) { x <- get(o$fit_file); fit <- if (inherits(x, "karst_sparse_joint_fit")) x else x$state$fit; o$fit_sha256 <- sha(o$fit_file); if (own) o$sha_agrees <- identical(o$fit_sha256, b$fit_sha256)
        if (is.null(fit)) o$reason <- "the record holds no fit object" else { w <- fit$settings; o$initial_state <- w$initial_state; o$balance_level <- if (!is.null(w$balance_level)) w$balance_level else if (identical(w$initial_state, "balance")) "fixed" else NA; o$balance_sd <- if (is.null(w$balance_sd)) NA else w$balance_sd; o$balance_level_sd <- if (is.null(w$balance_level_sd)) NA else w$balance_level_sd
          o$history <- if (is.null(w$history)) NA else w$history[1L]; o$convergence <- fit$diagnostics$convergence; if (!isTRUE(all.equal(fit$data$beta, UA_ACC_BETA_DEFAULT))) ua_acc_stop("a stored fit was not made at the default rate"); fits[[s]] <- fit } } else o$reason <- "no fit file" } else o$reason <- "no bundle"
    inv[[s]] <- o }
  inv <- do.call(rbind, inv); f <- ua_acc_inv_files(r, "default"); why <- if (!have(f$truth)) "no stored truth record" else if (is.null(fits$default)) "no default fit object" else ""; if (nzchar(why)) return(list(inventory = inv, changes = NULL, cases = NULL, amplitude = NULL, reason = why))
  o <- get(f$truth); o <- if (is.null(o$truth)) o else o$truth; n <- o$nodes[o$nodes$in_benchmark %in% TRUE, ]; t <- data.frame(karyotype = n$karyotype, distance = as.integer(n$distance), count = n$count_t0 + n$count_t1, fitness = n$fitness, stringsAsFactors = FALSE)
  s0 <- fits$default$summary; e <- NULL; P <- H <- list(); for (s in names(fits)) { v <- ua_acc_karst_nodes(fits[[s]], t$karyotype, counts); z <- ua_acc_node_table(t, data.frame(karyotype = t$karyotype, b_native = v$b_native, H = v$H, stringsAsFactors = FALSE), UA_ACC_BETA_DEFAULT, o$beta_own, r$generator)
    if (is.null(e)) { e <- ua_acc_edges(z, s0$karyotype[s0$major %in% TRUE], s0$karyotype); h0 <- n$rate } ; P[[s]] <- ua_acc_step(e, z, "G_native"); H[[s]] <- z$H[e$hi] - z$H[e$lo] }
  # the same steps on the historical scale: relative fitness against the stored true rate
  th <- h0[e$hi] - h0[e$lo]; m2 <- ua_acc_opposite(e, z); chg <- cas <- amp <- list()
  for (sc in c("G", "H")) { p <- if (sc == "G") P else H; tt <- if (sc == "G") e$t else th; ok <- is.finite(tt) & tt != 0; th0 <- ua_acc_theta(tt[is.finite(tt)]); big <- ifelse(abs(tt) >= th0, "large", "small"); sg <- ifelse(tt > 0, "up", "down"); S <- lapply(p, ua_acc_state, t = tt)
    for (a in setdiff(names(p), "default")) { chg[[length(chg) + 1L]] <- cbind(scale = sc, setting = a, ua_acc_count(default = S$default[ok], other = S[[a]][ok], size = big[ok], truth = sg[ok], seen = ifelse(e$n_observed[ok] == 2L, "both seen", "one seen")))
      amp[[length(amp) + 1L]] <- data.frame(scale = sc, setting = a, n = sum(ok), rmse_default = sqrt(mean((p$default - tt)[ok]^2)), rmse_other = sqrt(mean((p[[a]] - tt)[ok]^2)), rms_change = sqrt(mean((p[[a]] - p$default)[ok]^2)), stringsAsFactors = FALSE) }
    if (length(p) == 3L) chg[[length(chg) + 1L]] <- cbind(scale = sc, setting = "all three", ua_acc_count(default = S$default[ok], other = interaction(S$balance_free, S$initial_free, sep = "/")[ok], size = big[ok], truth = sg[ok], seen = rep("any", sum(ok))))
    if (nrow(m2)) for (a in names(p)) { i <- m2$edge; k <- ok[i]; if (any(k)) cas[[length(cas) + 1L]] <- cbind(scale = sc, setting = a, ua_acc_count(state = S[[a]][i][k], size = big[i][k], truth = ifelse(m2$turn * tt[i] > 0, "better", "worse")[k], seen_side = m2$seen_side[k])) } }
  list(inventory = inv, changes = do.call(rbind, chg), cases = do.call(rbind, cas), amplitude = do.call(rbind, amp), reason = "", n_edges = nrow(e), n_cases = nrow(m2))
}
