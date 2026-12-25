# kn_l1e_infotable.R -- the information table of the large-step toy (PLAN_OL1e step 2.3, input of P4).
# Implements design/D1e_FORM_P4_table.md r1 (sha256 83a3c59a65d8945a4fa380b42bb60d375c2631dd4920e822bfc93f7e7f8cb489) exactly;
# section numbers in comments are that specification's. Definitions of D1e_PROFILE.md sections 3 and 8 are reused through
# R/kn_l1e_lib_Ver3.R (kl1e_ref, kl1e_majors, kl1e_info_class, kl1e_dt), not copied.
#
# What it builds, from the development data sets of stage 1 (the row-level l1e_datasets.tsv names them), the truth objects and the
# KARST fit records, all read through the split guard:
#   l1e_toy_states.tsv.gz        row level (has `split` and `dataset_id`; stays on RED, read only through the guard)
#   information_classes.tsv      the eight columns of P4 (no `split`, no data set id)
#   information_classes_side.tsv the side file of section 5 (no `split`, no data set id)
#   checks.txt, manifest.tsv     every assertion with its count; sha256 of every output and of the code
# Usage (from the study folder; on the HPC through hpc/l1e_infotable_job.sh, never on a login node):
#   Rscript R/kn_l1e_infotable.R --stage1-label L --label NAME [--datasets F] [--out DIR]
#       --stage1-label  folder <run2>/l1e/L/{iso,chr,ctx} of stage 1 (l1e_datasets.tsv, l1e_edges.tsv.gz of each group)
#       --label         output folder <run2>/l1e_toy/NAME (never overwritten)
#       --datasets      design table of the data sets (default design/tables/datasets.tsv): dt = cutoff_day - t0
#   Rscript R/kn_l1e_infotable.R --synthetic   made-up inputs, every branch and every acceptance check, on the Mac
# Sourcing the file defines functions only; the main program runs only when the file is the script.
# Setup order (PLAN_Ver6 5, rule 1): kn_boot_guard.R first, then packages and sources, kn_split_guard_start() LAST, then
# kn_run2_assert_guard(). Development rows only: every table with a `split` column comes through kn_dev_rows / the guard.

KIT <- list(
  id = "L1E_INFOTABLE_v1",
  spec = "design/D1e_FORM_P4_table.md r1",
  spec_sha256 = "83a3c59a65d8945a4fa380b42bb60d375c2631dd4920e822bfc93f7e7f8cb489",
  b = 1,                                   # the fit's birth_rate, per day (default of fit_sparse_joint)
  beta = 5e-5,                             # the default arm's beta (KR2$beta_default)
  classes = c("2-4", "5-19", "20+"),       # stage 1's info classes of a state seen at both time points
  state_classes = c("major", "non_major"),
  min_cell = 20L,                          # section 2: cells with fewer eligible states are left out
  no_net_max = 0.01,                       # check 4
  self_min = 0.98,                         # check 8: smallest 2 P_jj - 1
  tol_w = 1e-9, tol_share_file = 1e-8, tol_q = 1e-9, tol_info = 1e-12,
  qp = c(0.05, 0.25, 0.50, 0.75, 0.95), qn = c("05", "25", "50", "75", "95"),
  dts = c(11, 26, 70),
  groups = c("iso", "chr", "ctx"),
  variants = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b"),   # physical KARST records (O-L1c is a logical variant)
  need_cols = c("dataset_id", "split", "group", "rate_id", "arm", "variant", "fit_id", "status", "truth_valid"),
  edge_cols = c("dataset_id", "split", "dt", "ref", "far", "far_label", "far_c0", "far_c1", "info_class", "seen", "info_index",
                "major_lo", "major_hi", "in_domain_lo", "in_domain_hi"),
  state_cols = c("dataset_id", "split", "group", "dt", "label", "c0", "c1", "in_domain", "major", "major_check", "info_class", "seen",
                 "info_index", "ref", "rate", "rate_ref", "p_self", "birth_rate", "net_model", "lambda", "eligible", "left_out",
                 "small_cell", "w"),
  table_cols = c("state_class", "info_class", "share", "lambda_q05", "lambda_q25", "lambda_q50", "lambda_q75", "lambda_q95")
)

kit_defect <- function(msg) stop(structure(class = c("kit_defect", "error", "condition"), list(message = msg, call = NULL)))
kit_assert <- function(cond, msg) if (!isTRUE(cond)) kit_defect(msg)

# ---- the chromosome-level kernel: P_jj of a state ----------------------------------------------------------------------------
# P_jj = exp(log_self) of the division kernel the package builds (R/forward-closed-form.R sparse_division_kernel): the product over
# chromosomes of the stay probability karst_pij_cpp(cn, cn, beta). It depends on the state's copy numbers and beta only.
# karst_core.h chromosome_transition_probability, replicated in R; used for the cross-check and when the package cannot be loaded.
kit_pij <- function(parent, child, beta) {
  if (parent < 0 || child < 0) return(0)
  diff <- abs(parent - child)
  if (diff > parent) return(0)
  total <- 0
  for (m in seq(diff, parent, by = 2L)) {
    lost <- (m + parent - child) %/% 2L
    if (lost < 0 || lost > m) next
    total <- total + choose(parent, m) * beta^m * (1 - beta)^(parent - m) * 0.5^m * choose(m, lost)
  }
  total
}
.kit_stay_cache <- new.env(parent = emptyenv())
kit_self_replica <- function(K, beta) {
  top <- as.integer(max(40L, max(K)))
  key <- sprintf("%.17g|%d", beta, top)
  if (is.null(.kit_stay_cache[[key]])) .kit_stay_cache[[key]] <- vapply(0:top, function(cn) kit_pij(cn, cn, beta), 0)
  stay <- .kit_stay_cache[[key]]
  exp(rowSums(matrix(log(stay)[K + 1L], nrow = nrow(K))))
}
# TRUE when the package loads from `lib`, holds the two functions, and its P_jj of three test karyotypes (22 chromosomes) equals the replica's
# to 1e-12 (relative); otherwise FALSE with the reason in attr(, "why"), and the replica is used.
kit_load_pkg <- function(lib) {
  why <- tryCatch({
    suppressPackageStartupMessages(loadNamespace("karst", lib.loc = lib))
    ns <- asNamespace("karst")
    if (!is.function(get0("sparse_joint_self_probability", envir = ns, inherits = FALSE)) || !is.function(get0("karst_pij_cpp", envir = ns, inherits = FALSE))) "the package lacks sparse_joint_self_probability or karst_pij_cpp"
    else {
      K <- rbind(rep(2, 22), rep(c(1, 3), 11), rep(8, 22))
      a <- kit_self(K, KIT$beta, TRUE); b <- kit_self_replica(K, KIT$beta)
      if (all(is.finite(a)) && all(abs(a - b) <= 1e-12 * b)) "" else "the package's P_jj differs from the replica's on the test karyotypes"
    }
  }, error = function(e) paste("the package could not be used:", conditionMessage(e)))
  structure(!nzchar(why), why = why)
}
kit_self <- function(K, beta, use_pkg) {
  if (!use_pkg) return(as.numeric(kit_self_replica(K, beta)))
  f <- get("sparse_joint_self_probability", envir = asNamespace("karst"))
  storage.mode(K) <- "integer"
  as.numeric(f(K, beta))
}
# The replica against the package: copy numbers 0 to 12, children 0 to 14, three beta values, relative difference at most 1e-12; and
# the replica's probabilities over the children of a parent add up to 1 (a property of the kernel). Returns a text line.
kit_check_pij <- function(use_pkg) {
  for (beta in c(5e-5, 1e-3, 1e-2)) for (p in 0:12) {
    tot <- sum(vapply(0:(2L * p + 2L), function(ch) kit_pij(p, ch, beta), 0))
    kit_assert(abs(tot - 1) < 1e-12, sprintf("the replica's chromosome probabilities of parent %d (beta %g) add up to %.15g, not 1", p, beta, tot))
  }
  if (!use_pkg) return("the replica's probabilities add up to 1 for parents 0 to 12 (3 beta values); the package was not used, so the replica was NOT compared with karst_pij_cpp")
  f <- get("karst_pij_cpp", envir = asNamespace("karst"))
  worst <- 0
  for (beta in c(5e-5, 1e-3, 1e-2)) for (p in 0:12) for (ch in 0:14) {
    a <- kit_pij(p, ch, beta); b <- f(p, ch, beta)
    worst <- max(worst, if (b == 0) abs(a) else abs(a - b) / abs(b))
  }
  kit_assert(worst <= 1e-12, sprintf("the replica of the chromosome kernel differs from karst_pij_cpp (largest relative difference %g)", worst))
  sprintf("the replica's probabilities add up to 1 for parents 0 to 12; replica equals karst_pij_cpp on 3 x 13 x 15 values (largest relative difference %.2g)", worst)
}

# ---- fit records of one data set (profile 3.2, 3.3): domain, n_major, reference, birth rate -------------------------------------
# `rows`: the rows of stage 1's l1e_datasets.tsv of the data set. Records are read in the order default, B7b, O-L1, ... (per variant by
# view), only those whose row says status ok, until a domain and a number of majors are both found; every record read must hold the same
# domain. read_fit(fit_id, rate_id, method) returns the record or NULL.
kit_records <- function(rows, read_fit) {
  dom <- NULL; n_major <- NA_integer_; refs <- character(0); births <- numeric(0); betas <- numeric(0); n_read <- 0L; n_ok <- 0L
  done <- FALSE
  for (v in KIT$variants) {
    rv <- rows[rows$variant == v, , drop = FALSE]
    rv <- rv[order(rv$arm, method = "radix"), , drop = FALSE]
    for (k in seq_len(nrow(rv))) {
      if (done) break
      if (!identical(rv$status[k], "ok")) next
      r <- read_fit(rv$fit_id[k], rv$rate_id[k], "karst")
      if (is.null(r)) next
      n_read <- n_read + 1L
      if (.kl1e_status(r) != "ok") next
      n_ok <- n_ok + 1L
      d <- as.character(unlist(.kl1e_get(r, "domain")))
      if (length(d)) {
        if (is.null(dom)) dom <- d else kit_assert(identical(dom, d), sprintf("the domain of %s differs from the first record's domain", rv$fit_id[k]))
      }
      od <- .kl1e_get(.kl1e_get(.kl1e_get(r, "extra"), "oracle"), "domain")
      if (!is.null(od)) {
        rf <- od[["reference", exact = TRUE]]; if (length(rf) == 1L && !is.na(rf)) refs <- c(refs, as.character(rf))
        bt <- od[["birth_rate", exact = TRUE]]; if (length(bt) == 1L && is.numeric(bt) && is.finite(bt)) births <- c(births, bt)
        if (is.na(n_major) && length(od[["n_major", exact = TRUE]]) == 1L && is.finite(od[["n_major"]])) n_major <- as.integer(od[["n_major"]])
      }
      bg <- r[["beta_given", exact = TRUE]]
      if (rv$arm[k] %in% c("default", "both") && length(bg) == 1L && is.numeric(bg) && is.finite(bg)) betas <- c(betas, bg)
      if (!is.null(dom) && !is.na(n_major)) done <- TRUE
    }
    if (done) break
  }
  list(domain = dom, n_major = n_major, refs = refs, births = births, betas = betas, n_read = n_read, n_ok = n_ok)
}

# ---- the state rows of one data set (section 1, 2, 4) ---------------------------------------------------------------------------
# truth: the truth object's `truth` (nodes with karyotype, count_t0, count_t1, rate); domain: the record's labels, majors first.
# Returns list(drop = NA or a reason, states = rows, dom = counts of every domain state by state class and seen, major_check, ref).
kit_states <- function(id, split, group, dt, truth, domain, n_major, b, beta, use_pkg) {
  nodes <- truth$nodes; lab <- as.character(nodes$karyotype)
  kit_assert(!anyDuplicated(lab), sprintf("%s: the truth nodes repeat a karyotype", id))
  kit_assert(!anyDuplicated(domain), sprintf("%s: the domain repeats a label", id))
  ref <- kl1e_ref(domain, nodes); r <- ref$ref
  ri <- match(r, lab)
  rate_ref <- if (is.na(ri)) NA_real_ else nodes$rate[ri]
  mj <- kl1e_majors(domain, n_major, nodes)
  # every domain state, node or not: c = 0 for a domain state that is not a node (profile 3.2)
  ix_all <- match(domain, lab)
  a0 <- ifelse(is.na(ix_all), 0, nodes$count_t0[ix_all]); a1 <- ifelse(is.na(ix_all), 0, nodes$count_t1[ix_all])
  seen_all <- ifelse(a0 > 0 & a1 > 0, "both", ifelse(a0 > 0, "first", ifelse(a1 > 0, "second", "none")))
  dom <- data.frame(state_class = ifelse(domain %in% mj$use, "major", "non_major"), seen = seen_all, stringsAsFactors = FALSE)
  out <- list(drop = NA_character_, states = NULL, dom = dom, major_check = mj$check, ref = r, n_domain = length(domain))
  if (!is.finite(rate_ref)) { out$drop <- "ref_rate"; return(out) }
  keep <- !is.na(ix_all)
  lbl <- domain[keep]; ix <- ix_all[keep]
  c0 <- nodes$count_t0[ix]; c1 <- nodes$count_t1[ix]; rate <- nodes$rate[ix]
  both <- c0 > 0 & c1 > 0
  seen <- ifelse(both, "both", ifelse(c0 > 0, "first", ifelse(c1 > 0, "second", "none")))
  info <- ifelse(both, dt^2 * c0 * c1 / (c0 + c1), 0)                       # profile 3.9
  p_self <- rep(NA_real_, length(lbl))
  if (any(both)) p_self[both] <- kit_self(km_parse_karyotypes(lbl[both]), beta, use_pkg)
  lvl <- b + rate - rate_ref                                                 # section 4: the level on the model's scale
  no_net <- both & (!is.finite(rate) | !(lvl > 0))
  net <- ifelse(both & !no_net, (2 * p_self - 1) * lvl, NA_real_)
  lambda <- ifelse(is.finite(net), info * net^2, NA_real_)
  eligible <- both & is.finite(lambda) & lambda > 0
  out$states <- data.frame(
    dataset_id = rep(id, length(lbl)), split = rep(split, length(lbl)), group = rep(group, length(lbl)), dt = rep(dt, length(lbl)),
    label = lbl, c0 = c0, c1 = c1, in_domain = rep(TRUE, length(lbl)), major = lbl %in% mj$use, major_check = rep(mj$check, length(lbl)),
    info_class = kl1e_info_class(c0 + c1), seen = seen, info_index = info, ref = rep(r, length(lbl)), rate = rate,
    rate_ref = rep(rate_ref, length(lbl)), p_self = p_self, birth_rate = rep(b, length(lbl)), net_model = net, lambda = lambda,
    eligible = eligible, left_out = ifelse(!both, "not_both", ifelse(no_net, "no_net", "")), small_cell = rep(FALSE, length(lbl)),
    w = rep(NA_real_, length(lbl)), stringsAsFactors = FALSE)
  out
}

# ---- weights, cells, shares, quantiles (section 5) ------------------------------------------------------------------------------
# Weighted quantile without interpolation: states sorted by lambda, dataset_id, label (C locale); the first state with
# cum / total >= p - 1e-9.
kit_wq <- function(x, w, id, label, p) {
  o <- order(x, id, label, method = "radix")
  cw <- cumsum(w[o]); tot <- cw[length(cw)]
  vapply(p, function(pp) x[o][which(cw / tot >= pp - KIT$tol_q)[1L]], 0)
}
kit_state_class <- function(major) ifelse(major, "major", "non_major")
# S: all state rows. Fills w and small_cell. Returns list(states, cells (every cell with eligible states), table (kept cells), nd).
kit_assemble <- function(S) {
  el <- S$eligible
  nd <- table(S$dataset_id[el])
  S$w <- ifelse(el, 1 / as.numeric(nd[S$dataset_id]), NA_real_)
  S$w[!el] <- NA_real_
  sc <- kit_state_class(S$major)
  cellkey <- paste(sc, S$info_class, sep = "|")
  grid <- expand.grid(info_class = KIT$classes, state_class = KIT$state_classes, stringsAsFactors = FALSE)[, c("state_class", "info_class")]
  grid$key <- paste(grid$state_class, grid$info_class, sep = "|")
  kit_assert(all(S$info_class[el] %in% KIT$classes), "an eligible state is in a class other than 2-4, 5-19, 20+")
  grid$n <- vapply(grid$key, function(k) sum(el & cellkey == k), 0L)
  grid$kept <- grid$n >= KIT$min_cell
  S$small_cell <- el & !(cellkey %in% grid$key[grid$kept])
  gk <- grid[grid$kept, , drop = FALSE]
  kit_assert(nrow(gk) >= 1L, "no cell holds 20 eligible states")
  sw <- vapply(gk$key, function(k) sum(S$w[el & cellkey == k]), 0)
  tab <- data.frame(state_class = gk$state_class, info_class = gk$info_class, share = sw / sum(sw), stringsAsFactors = FALSE)
  for (j in seq_along(KIT$qp)) {
    tab[[paste0("lambda_q", KIT$qn[j])]] <- vapply(gk$key, function(k) {
      u <- el & cellkey == k
      kit_wq(S$lambda[u], S$w[u], S$dataset_id[u], S$label[u], KIT$qp[j])
    }, 0)
  }
  list(states = S, grid = grid, table = tab, nd = nd, cellkey = cellkey)
}

# ---- the checks of section 7 -----------------------------------------------------------------------------------------------------
# Check 2 and 4 and 8 on the state rows.
kit_check_states <- function(S, note) {
  k <- paste(S$dataset_id, S$label, sep = "\r")
  kit_assert(!anyDuplicated(k), "check 2: a state occurs twice in a data set")
  kit_assert(all(S$in_domain %in% TRUE), "check 2: a state row is not a domain state")
  note("check 2 PASS: %d state rows, every one a domain state and a node, none twice in a data set", nrow(S))
  both <- S$seen == "both"
  kit_assert(all(S$info_index[both] > 0) && all(abs(S$info_index[both] - S$dt[both]^2 * S$c0[both] * S$c1[both] / (S$c0[both] + S$c1[both])) <= 1e-9 * S$info_index[both]),
             "check 4: info_index is not dt^2 c0 c1 / (c0 + c1) > 0 for a state seen at both time points")
  el <- S$eligible
  net <- (2 * S$p_self[el] - 1) * (S$birth_rate[el] + S$rate[el] - S$rate_ref[el])
  kit_assert(all(is.finite(net)) && all(net > 0) && all(abs(net - S$net_model[el]) <= 1e-12 * abs(net)), "check 4: net_model of an eligible state is not (2 p_self - 1)(birth_rate + rate - rate_ref) > 0")
  lam <- S$info_index[el] * net^2
  kit_assert(all(is.finite(lam)) && all(lam > 0) && all(abs(lam - S$lambda[el]) <= 1e-12 * lam), "check 4: lambda of an eligible state is not info_index * net_model^2, finite and > 0")
  n_both <- sum(both); n_nn <- sum(S$left_out == "no_net")
  kit_assert(n_both > 0 && n_nn / n_both < KIT$no_net_max, sprintf("check 4: %d of %d states seen at both time points are left out as no_net (%.3f%%); the limit is 1%%", n_nn, n_both, 100 * n_nn / max(n_both, 1)))
  note("check 4 PASS: info_index, net_model, lambda recomputed for %d eligible states; no_net %d of %d states seen at both time points (%.4f%%, limit 1%%)", sum(el), n_nn, n_both, 100 * n_nn / n_both)
  s2 <- min(2 * S$p_self[el] - 1)
  note("check 8 written: smallest 2 P_jj - 1 over eligible states = %.8f (limit 0.98); the truth's rate is a NET growth rate per day (DEFINITION 7: log(1 + dt_step f b)/dt_step), not a birth rate; only rate_j - rate_ref enters net_model", s2)
  kit_assert(s2 >= KIT$self_min, sprintf("check 8: the smallest 2 P_jj - 1 is %.6f, below 0.98: the table is not released; the point returns to the author", s2))
  note("check 8 PASS: smallest 2 P_jj - 1 = %.8f >= 0.98", s2)
  invisible(s2)
}
# Check 5 and 6 on the assembled table.
kit_check_assembly <- function(A, note) {
  S <- A$states; el <- S$eligible
  sw <- tapply(S$w[el], S$dataset_id[el], sum)
  kit_assert(all(abs(sw - 1) <= KIT$tol_w), "check 5: the weights of a data set do not add up to 1")
  note("check 5a PASS: sum of w = 1 within each of the %d data sets with N_d > 0 (largest deviation %.2g)", length(sw), max(abs(sw - 1)))
  tab <- A$table
  kit_assert(abs(sum(tab$share) - 1) <= 1e-9, "check 5: the shares of the kept cells do not add up to 1 (1e-9)")
  kit_assert(nrow(tab) >= 2L && nrow(tab) <= 6L, sprintf("check 5: the table has %d rows, not 2 to 6", nrow(tab)))
  kit_assert(all(A$grid$n[A$grid$kept] >= KIT$min_cell), "check 5: a kept cell has fewer than 20 eligible states")
  note("check 5b PASS: shares add up to 1 (deviation %.2g); %d rows; every kept cell has at least 20 eligible states (smallest kept: %d)", abs(sum(tab$share) - 1), nrow(tab), min(A$grid$n[A$grid$kept]))
  q <- as.matrix(tab[, paste0("lambda_q", KIT$qn)])
  kit_assert(all(is.finite(q)) && all(q > 0) && all(t(apply(q, 1L, diff)) >= 0), "check 6: a quantile is not positive, finite and non-decreasing")
  for (i in seq_len(nrow(tab))) {
    u <- el & A$cellkey == paste(tab$state_class[i], tab$info_class[i], sep = "|")
    kit_assert(q[i, 1L] >= min(S$lambda[u]) && q[i, 5L] <= max(S$lambda[u]), "check 6: q05 is below the cell's minimum or q95 above its maximum")
  }
  note("check 6 PASS: in every row the five quantiles are positive, finite, non-decreasing, within the cell's minimum and maximum")
  invisible(TRUE)
}
# Check 3: agreement with stage 1's large-edge table. `E` is the table as read (all columns character) restricted to development rows.
kit_check_edges <- function(S, E, note) {
  miss <- setdiff(KIT$edge_cols, names(E))
  kit_assert(!length(miss), sprintf("check 3: the edge table lacks %s", paste(miss, collapse = ", ")))
  far_in <- ifelse(E$far == "lo", E$in_domain_lo, E$in_domain_hi) == "TRUE"
  E <- E[far_in %in% TRUE & E$seen == "both", , drop = FALSE]
  n_out <- sum(!(E$dataset_id %in% S$dataset_id))
  E <- E[E$dataset_id %in% S$dataset_id, , drop = FALSE]
  kit_assert(nrow(E) > 0L, "check 3: 0 edges compared")
  m <- match(paste(E$dataset_id, E$far_label, sep = "\r"), paste(S$dataset_id, S$label, sep = "\r"))
  kit_assert(!anyNA(m), sprintf("check 3: %d far end(s) of large edges are not in the state file (first: edge of %s, state %s)", sum(is.na(m)), E$dataset_id[is.na(m)][1L], E$far_label[is.na(m)][1L]))
  R <- S[m, , drop = FALSE]
  num <- function(x) as.numeric(x)
  eq <- function(a, b, nm) kit_assert(all(a == b), sprintf("check 3: %s differs from stage 1 in %d edge(s)", nm, sum(a != b)))
  eq(num(E$far_c0), R$c0, "far_c0"); eq(num(E$far_c1), R$c1, "far_c1")
  eq(E$info_class, R$info_class, "info_class"); eq(E$seen, R$seen, "seen"); eq(num(E$dt), R$dt, "dt"); eq(E$ref, R$ref, "ref")
  ii <- num(E$info_index)
  kit_assert(all(abs(ii - R$info_index) <= KIT$tol_info * pmax(abs(ii), 1e-300)), "check 3: info_index differs from stage 1 by more than 1e-12 (relative)")
  mj <- ifelse(E$far == "lo", E$major_lo, E$major_hi) == "TRUE"
  eq(mj, R$major, "major")
  note("check 3 PASS: %d large edges (far end in the domain, seen at both time points) agree with the state file in far_c0, far_c1, info_class, seen, dt, ref, info_index (rel. 1e-12) and major; %d further edges belong to data sets outside the set", nrow(E), n_out)
  invisible(nrow(E))
}
# Check 9: units. dt in days (asserted in kl1e_dt), rate per day (DEFINITION 7 recomputed), birth_rate = 1 per day.
kit_pkg_birth <- function(use_pkg) {
  if (!use_pkg) return(NA_real_)
  b <- tryCatch(eval(formals(get("fit_sparse_joint", envir = asNamespace("karst")))$birth_rate), error = function(e) NA_real_)
  if (is.numeric(b) && length(b) == 1L) b else NA_real_
}
kit_check_units <- function(S, dts, births, betas, pkg_birth, note) {
  kit_assert(all(dts %in% KIT$dts), "check 9: an interval is not 11, 26 or 70 days")
  kit_assert(all(S$birth_rate == KIT$b), "check 9: birth_rate is not 1 per day")
  kit_assert(!length(births) || all(abs(births - KIT$b) <= 1e-12), "check 9: an oracle record's birth_rate is not 1 per day")
  kit_assert(is.na(pkg_birth) || abs(pkg_birth - KIT$b) <= 1e-12, "check 9: the package's default birth_rate is not 1 per day")
  kit_assert(length(births) > 0L || is.finite(pkg_birth), "check 9: no oracle record and no package gives evidence of the fits' birth_rate")
  kit_assert(!length(betas) || all(abs(betas - KIT$beta) <= 1e-12 * KIT$beta), "check 9: a default-arm record's beta_given is not 5e-5")
  note("check 9 PASS: dt in days (11: %d, 26: %d, 70: %d data sets); rate = DEFINITION 7 recomputed from fitness (log(1 + dt f b)/dt per day, a net growth rate); birth_rate 1 per day in the table, in %d oracle records and (package default of fit_sparse_joint) %s; beta_given 5e-5 in %d default-arm records",
       sum(dts == 11), sum(dts == 26), sum(dts == 70), length(births), if (is.finite(pkg_birth)) format(pkg_birth) else "not available (package not loaded)", length(betas))
  invisible(TRUE)
}

# ---- the side file (section 5) ---------------------------------------------------------------------------------------------------
kit_side <- function(A, dom, drops, nd_all, meta) {
  S <- A$states; el <- S$eligible
  rows <- list()
  add <- function(section, state_class = "", info_class = "", group = "", item, value) {
    rows[[length(rows) + 1L]] <<- data.frame(section = section, state_class = state_class, info_class = info_class, group = group, item = item,
                                             value = as.character(value), stringsAsFactors = FALSE)
  }
  f <- function(x) sprintf("%.10g", x)
  for (i in seq_len(nrow(A$grid))) {
    g <- A$grid[i, ]
    for (grp in c(KIT$groups, "all")) {
      u <- el & A$cellkey == g$key & (grp == "all" | S$group == grp)
      add("cell_group", g$state_class, g$info_class, grp, "n_eligible", sum(u))
      add("cell_group", g$state_class, g$info_class, grp, "n_datasets", length(unique(S$dataset_id[u])))
      add("cell_group", g$state_class, g$info_class, grp, "sum_w", if (any(u)) f(sum(S$w[u])) else "0")
      add("cell_group", g$state_class, g$info_class, grp, "lambda_min", if (any(u)) f(min(S$lambda[u])) else "NA")
      add("cell_group", g$state_class, g$info_class, grp, "lambda_max", if (any(u)) f(max(S$lambda[u])) else "NA")
    }
    add("cell_group", g$state_class, g$info_class, "all", "kept", as.integer(g$kept))
    if (!g$kept && g$n > 0L) add("small_cell_left_out", g$state_class, g$info_class, "all", "n_eligible", g$n)
  }
  # domain states: all of them, nodes or not; those with I = 0 split by seen and state class
  for (sc in KIT$state_classes) {
    tot_c <- sum(dom$n[dom$state_class == sc]); add("domain_states", sc, "", "all", "n_domain_states", tot_c)
    for (se in c("none", "first", "second", "both")) {
      n <- sum(dom$n[dom$state_class == sc & dom$seen == se])
      add("domain_states", sc, "", "all", paste0("n_seen_", se), n)
      if (se != "both") {
        add("domain_states", sc, "", "all", paste0("share_of_class_seen_", se), f(n / tot_c))
        add("domain_states", sc, "", "all", paste0("share_of_all_seen_", se), f(n / sum(dom$n)))
      }
    }
  }
  add("domain_states", "", "", "all", "n_domain_states_all", sum(dom$n))
  add("domain_states", "", "", "all", "n_I0_all", sum(dom$n[dom$seen != "both"]))
  add("domain_states", "", "", "all", "share_I0_all", f(sum(dom$n[dom$seen != "both"]) / sum(dom$n)))
  both <- S$seen == "both"
  for (grp in c(KIT$groups, "all")) {
    u <- both & (grp == "all" | S$group == grp)
    add("no_net", "", "", grp, "n_both", sum(u)); add("no_net", "", "", grp, "n_no_net", sum(u & S$left_out == "no_net"))
    add("no_net", "", "", grp, "share_no_net", f(if (sum(u)) sum(u & S$left_out == "no_net") / sum(u) else NA_real_))
  }
  for (grp in KIT$groups) for (rs in names(drops)) add("datasets", "", "", grp, rs, drops[[rs]][[grp]])
  add("datasets", "", "", "all", "n_datasets_stage1", sum(nd_all)); add("datasets", "", "", "all", "n_datasets_in_set", length(unique(S$dataset_id)))
  add("datasets", "", "", "all", "n_datasets_Nd0", meta$n_nd0)
  # the factor net_j / b over the eligible states (weighted), and the smallest 2 P_jj - 1
  fac <- S$net_model[el] / S$birth_rate[el]
  qs <- kit_wq(fac, S$w[el], S$dataset_id[el], S$label[el], c(0.05, 0.5, 0.95))
  add("net_over_b", "", "", "all", "min", f(min(fac))); add("net_over_b", "", "", "all", "q05_weighted", f(qs[1L]))
  add("net_over_b", "", "", "all", "q50_weighted", f(qs[2L])); add("net_over_b", "", "", "all", "q95_weighted", f(qs[3L]))
  add("net_over_b", "", "", "all", "max", f(max(fac))); add("net_over_b", "", "", "all", "min_2P_minus_1", f(min(2 * S$p_self[el] - 1)))
  for (nm in names(meta$items)) add("meta", "", "", "all", nm, meta$items[[nm]])
  do.call(rbind, rows)
}

# ---- the whole build ---------------------------------------------------------------------------------------------------------------
# env: stage1 (data frame, development rows of l1e_datasets.tsv of all groups, all columns character), edges (data frame, development
# rows, all columns character), read_truth(id, rate_id) -> truth or NULL, read_fit(fit_id, rate_id, method), dt_of(id), use_pkg, sealed
# (a function that stops if a held-out id was asked for; synthetic only), note.
kit_run <- function(env) {
  note <- env$note
  D <- env$stage1
  miss <- setdiff(KIT$need_cols, names(D))
  kit_assert(!length(miss), sprintf("stage 1's l1e_datasets.tsv lacks the column(s) %s", paste(miss, collapse = ", ")))
  kit_assert(all(D$split == "development"), "check 1: a row that is not a development row reached the builder")
  ids <- sort(unique(D$dataset_id), method = "radix")
  note("check 1 PASS: %d distinct development dataset_id in l1e_datasets.tsv (every row of the table is a development row)", length(ids))
  reasons <- c("n_datasets", "truth_invalid", "no_ok_record", "ref_rate", "no_oracle_record_kept")
  drops <- stats::setNames(lapply(reasons, function(r) stats::setNames(rep(0L, length(KIT$groups)), KIT$groups)), reasons)
  nd_group <- integer(0)
  S <- list(); dom <- list(); dts <- numeric(0); births <- numeric(0); betas <- numeric(0); mc <- character(0)
  for (id in ids) {
    kn_run2_assert_guard()
    rows <- D[D$dataset_id == id, , drop = FALSE]
    kit_assert(length(unique(rows$group)) == 1L && length(unique(rows$rate_id)) == 1L && length(unique(rows$truth_valid)) == 1L && length(unique(rows$split)) == 1L,
               sprintf("%s: group, rate_id, truth_valid or split differ between its rows", id))
    g <- rows$group[1L]; rid <- rows$rate_id[1L]
    kit_assert(g %in% KIT$groups, sprintf("%s: unknown group %s", id, g))
    drops$n_datasets[[g]] <- drops$n_datasets[[g]] + 1L
    if (!identical(rows$truth_valid[1L], "TRUE")) { drops$truth_invalid[[g]] <- drops$truth_invalid[[g]] + 1L; next }
    rec <- kit_records(rows, env$read_fit)
    if (is.null(rec$domain)) { drops$no_ok_record[[g]] <- drops$no_ok_record[[g]] + 1L; next }
    tr <- env$read_truth(id, rid)
    kit_assert(!is.null(tr), sprintf("%s: the truth object is missing (stage 1 listed the data set)", id))
    kit_assert(identical(tr$dataset_id, id), sprintf("%s: the truth object holds another data set", id))
    dt <- env$dt_of(id)
    r <- kit_states(id, rows$split[1L], g, dt, tr, rec$domain, rec$n_major, KIT$b, KIT$beta, env$use_pkg)
    if (!is.na(r$drop)) { drops[[r$drop]][[g]] <- drops[[r$drop]][[g]] + 1L; next }
    kit_assert(!length(rec$refs) || all(rec$refs == r$ref), sprintf("%s: the reference of an oracle record differs from the recomputed reference (profile 3.2)", id))
    # rate per day: DEFINITION 7 recomputed from the fitness (check 9)
    nd <- tr$nodes
    kit_assert(isTRUE(all.equal(nd$rate, kn_run2_true_rate(nd$fitness, tr$generator, tr$beta_own), tolerance = 1e-10)), sprintf("%s: the truth's rate is not DEFINITION 7 of its fitness", id))
    if (is.na(rec$n_major)) drops$no_oracle_record_kept[[g]] <- drops$no_oracle_record_kept[[g]] + 1L
    S[[length(S) + 1L]] <- r$states; dom[[length(dom) + 1L]] <- r$dom
    dts <- c(dts, dt); births <- c(births, rec$births); betas <- c(betas, rec$betas); mc <- c(mc, r$major_check)
    if (length(S) %% 200L == 0L) cat(sprintf("  %d data sets in the set (%d read)\n", length(S), sum(vapply(drops$n_datasets, function(x) x, 0L))))
  }
  kit_assert(length(S) > 0L, "no data set is in the set")
  S <- do.call(rbind, S); rownames(S) <- NULL
  dom <- do.call(rbind, dom)
  domn <- stats::aggregate(list(n = rep(1L, nrow(dom))), by = list(state_class = dom$state_class, seen = dom$seen), FUN = sum)
  nd_all <- vapply(drops$n_datasets, function(x) x, 0L)
  for (rs in names(drops)) note("check 1 written: %s by group: %s", rs, paste(names(drops[[rs]]), unlist(drops[[rs]]), sep = " ", collapse = ", "))
  note("check 1 written: data sets in the set %d of %d (dropped: truth_invalid %d, no_ok_record %d, ref_rate %d); no oracle record, so M_node is used (kept, counted): %d",
       length(unique(S$dataset_id)), sum(nd_all), sum(unlist(drops$truth_invalid)), sum(unlist(drops$no_ok_record)), sum(unlist(drops$ref_rate)), sum(unlist(drops$no_oracle_record_kept)))
  note("major_check over the data sets in the set: %s", paste(names(table(mc)), table(mc), sep = " ", collapse = ", "))
  kit_check_states(S, note)
  A <- kit_assemble(S)
  kit_check_assembly(A, note)
  if (!is.null(env$edges)) kit_check_edges(A$states, env$edges, note) else kit_assert(FALSE, "check 3: no edge table")
  kit_check_units(A$states, dts, births, betas, env$pkg_birth, note)
  n_nd0 <- length(unique(S$dataset_id)) - length(A$nd)
  note("data sets in the set with N_d = 0 (no eligible state; no weight): %d", n_nd0)
  note("cells: %s", paste(sprintf("%s/%s n=%d %s", A$grid$state_class, A$grid$info_class, A$grid$n, ifelse(A$grid$kept, "kept", "LEFT OUT (small)")), collapse = "; "))
  tab <- A$table
  note("table rows (before the file): %s", paste(sprintf("%s/%s share %.6f", tab$state_class, tab$info_class, tab$share), collapse = "; "))
  list(A = A, dom = domn, drops = drops, nd_all = nd_all, n_nd0 = n_nd0, dts = dts, births = births, betas = betas, major_check = mc)
}

# ---- files and the checks on them (checks 7 and 10) ------------------------------------------------------------------------------
kit_fmt_table <- function(tab) {
  out <- data.frame(state_class = tab$state_class, info_class = tab$info_class, share = sprintf("%.12f", tab$share), stringsAsFactors = FALSE)
  for (n in KIT$qn) out[[paste0("lambda_q", n)]] <- sprintf("%.8g", tab[[paste0("lambda_q", n)]])
  out
}
kit_write_tsv <- function(x, f) { tmp <- paste0(f, ".tmp", Sys.getpid()); utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); kit_assert(file.rename(tmp, f), paste("could not write", f)) }
kit_write_gz <- function(x, f) { tmp <- paste0(f, ".tmp", Sys.getpid()); con <- gzfile(tmp, "w"); utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con); kit_assert(file.rename(tmp, f), paste("could not write", f)) }
# The toy's own reader, taken from R/kn_l1e_toy.R by parsing (the file attaches statmod, which the image may lack): l1e_read_info and
# l1e_fallback_info only, evaluated as they stand.
kit_toy_reader <- function(file) {
  ex <- parse(file)
  e <- new.env(parent = globalenv())
  for (x in ex) if (is.call(x) && identical(x[[1L]], as.name("<-")) && is.name(x[[2L]]) && as.character(x[[2L]]) %in% c("l1e_read_info", "l1e_fallback_info")) eval(x, e)
  kit_assert(is.function(e$l1e_read_info) && is.function(e$l1e_fallback_info), "check 7: l1e_read_info was not found in the toy file")
  e$l1e_read_info
}
# Writes the four files of the label folder and runs checks 7 and 10 on them. `ids` = every development dataset_id (for the text search).
kit_write <- function(res, odir, env, ids, note) {
  tab_f <- file.path(odir, "information_classes.tsv"); side_f <- file.path(odir, "information_classes_side.tsv"); st_f <- file.path(odir, "l1e_toy_states.tsv.gz")
  A <- res$A
  S <- A$states[, KIT$state_cols, drop = FALSE]
  kit_write_gz(S, st_f)
  kit_write_tsv(kit_fmt_table(A$table), tab_f)
  side <- kit_side(A, res$dom, res$drops, res$nd_all, list(n_nd0 = res$n_nd0, items = env$meta))
  kit_write_tsv(side, side_f)
  # check 7: eight columns, no split, no dataset_id (columns and text), the toy's reader reads the file; shares add up to 1 on the file read back
  t1 <- utils::read.delim(tab_f, stringsAsFactors = FALSE); s1 <- utils::read.delim(side_f, stringsAsFactors = FALSE, colClasses = "character")
  kit_assert(identical(names(t1), KIT$table_cols), "check 7: the table does not have exactly the eight columns of P4")
  kit_assert(!any(c("split", "dataset_id") %in% names(t1)) && !any(c("split", "dataset_id") %in% names(s1)), "check 7: an output has a column named split or dataset_id")
  txt <- c(readLines(tab_f, warn = FALSE), readLines(side_f, warn = FALSE))
  tok <- unique(unlist(strsplit(txt, "[\t ]+")))
  hit <- ids %in% tok | (nchar(ids) >= 10L & vapply(ids, function(i) any(grepl(i, txt, fixed = TRUE)), NA))
  kit_assert(!any(hit), sprintf("check 7: a data set id occurs in an output (first: %s)", ids[hit][1L]))
  kit_assert(abs(sum(t1$share) - 1) <= KIT$tol_share_file, "check 5: the shares of the file read back do not add up to 1 (1e-8)")
  q <- as.matrix(t1[, paste0("lambda_q", KIT$qn)])
  kit_assert(all(q > 0) && all(t(apply(q, 1L, diff)) >= 0), "check 6: the quantiles of the file read back are not positive and non-decreasing")
  rd <- kit_toy_reader(env$toy_file)
  info <- tryCatch(rd(tab_f), error = function(e) kit_defect(paste("check 7: l1e_read_info failed:", conditionMessage(e))))
  kit_assert(nrow(info) == nrow(A$table), "check 7: l1e_read_info returned another number of rows")
  note("check 7 PASS: the table has exactly the eight columns; neither output has a column split or dataset_id nor holds any of the %d development data set ids as text; l1e_read_info (R/kn_l1e_toy.R, sha256 %s) reads it: %d classes (labels %s)",
       length(ids), env$toy_sha, nrow(info), paste(info$label, collapse = ", "))
  note("check 5/6 on the file read back PASS: sum of shares %.15f (limit 1e-8), quantiles positive and non-decreasing", sum(t1$share))
  c(tab = tab_f, side = side_f, states = st_f)
}

# ---- reading the stage-1 tables (real run) ---------------------------------------------------------------------------------------------
kit_read_dev <- function(f) {
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
  kn_dev_rows(x)
}

# ---- the synthetic world (--synthetic) ---------------------------------------------------------------------------------------------------
# Made-up data sets with 4 chromosomes. Every branch of the build is reached; the mutation tests at the end make each check fail.
kit_synth <- function() {
  nchr <- 4L
  mkl <- function(K) do.call(paste, c(as.data.frame(K), sep = "."))
  seedr <- function(key) { set.seed(km_seed(key)); invisible() }
  neigh <- function(K, lo = 1L, hi = 4L) {
    out <- list()
    for (chr in seq_len(nchr)) for (d in c(-1L, 1L)) { M <- K; M[, chr] <- M[, chr] + d; out[[length(out) + 1L]] <- M[M[, chr] >= lo & M[, chr] <= hi, , drop = FALSE] }
    unique(do.call(rbind, out))
  }
  specs <- list()
  add <- function(...) specs[[length(specs) + 1L]] <<- list(...)
  grp <- c("iso", "chr", "ctx")
  for (i in 1:60) add(i = i, group = grp[(i %% 3L) + 1L], rate_id = if (i %% 5L == 0L) "r1" else "lit1", dt = c(11, 26, 70)[(i %% 3L) + 1L], depth = 3000)
  specs[[61]] <- list(i = 61L, group = "iso", rate_id = "lit1", dt = 11, depth = 220)                          # shallow: majors with 3 to 19 cells
  specs[[62]] <- list(i = 62L, group = "chr", rate_id = "lit1", dt = 26, depth = 3000, truth_valid = FALSE)      # truth invalid
  specs[[63]] <- list(i = 63L, group = "ctx", rate_id = "lit1", dt = 70, depth = 3000, ok_record = FALSE)       # no KARST record with status ok
  specs[[64]] <- list(i = 64L, group = "iso", rate_id = "lit1", dt = 11, depth = 3000, ref_f = NA_real_)        # reference without a finite rate
  specs[[65]] <- list(i = 65L, group = "chr", rate_id = "lit1", dt = 26, depth = 3000, oracle = FALSE)          # no oracle record: M_node
  specs[[66]] <- list(i = 66L, group = "ctx", rate_id = "lit1", dt = 70, depth = 3000, one_sided = TRUE)        # N_d = 0
  specs[[67]] <- list(i = 67L, group = "iso", rate_id = "lit1", dt = 11, depth = 90, ref_f = 20)              # reference with a high rate: states without net
  specs[[68]] <- list(i = 68L, group = "chr", rate_id = "lit1", dt = 26, depth = 3000, n_major_cut = 2L)        # M_rec a strict subset of M_node
  specs[[69]] <- list(i = 69L, group = "ctx", rate_id = "lit1", dt = 70, depth = 3000, first_error = TRUE)      # the first record read is in error
  worlds <- list()
  for (sp in specs) {
    id <- sprintf("SYN_%03d", sp$i)
    seedr(paste0("L1E_INFOTABLE_synth|", id))
    obs_n <- 40L
    K <- matrix(2L, obs_n, nchr)
    for (r in 2:obs_n) { s <- K[sample.int(r - 1L, 1L), ]; ch <- sample.int(nchr, sample.int(2L, 1L)); s[ch] <- pmin(4L, pmax(1L, s[ch] + sample(c(-1L, 1L), length(ch), replace = TRUE))); K[r, ] <- s }
    K <- K[!duplicated(mkl(K)), , drop = FALSE]
    n <- nrow(K)
    p <- sort(exp(stats::rnorm(n, 0, 1.6)), decreasing = TRUE); p <- p / sum(p)
    g <- exp(stats::rnorm(n, 0, 0.3))
    c0 <- stats::rpois(n, sp$depth * p); c1 <- stats::rpois(n, sp$depth * p * g)
    if (isTRUE(sp$one_sided)) { half <- seq_len(n) %% 2L == 0L; c1[half] <- 0L; c0[!half] <- 0L }
    if (!isTRUE(sp$one_sided)) { c0[1L] <- max(c0[1L], 60L); c1[1L] <- max(c1[1L], 60L) }
    if (sp$depth < 500) { c0[2:3] <- 4L; c1[2:3] <- 3L }
    if (!isTRUE(sp$one_sided)) { c0[n] <- 0L; c1[n] <- 1L }                                              # a state seen once
    keep <- (c0 + c1) > 0
    K <- K[keep, , drop = FALSE]; c0 <- c0[keep]; c1 <- c1[keep]
    lab_o <- mkl(K)
    Nb <- neigh(K); lab_n <- setdiff(mkl(Nb), lab_o)
    Kn <- if (length(lab_n)) km_parse_karyotypes(lab_n) else matrix(0, 0, nchr)
    all_lab <- c(lab_o, lab_n)
    f <- 0.5 + 0.12 * stats::rnorm(length(all_lab))
    ref_i <- which.max(c(c0 + c1, rep(0, length(lab_n))))
    if (!is.null(sp$ref_f)) f[ref_i] <- sp$ref_f
    if (sp$i %in% c(7L, 14L)) f[which(c(c0 + c1, rep(0, length(lab_n))) == 0)[1L]] <- -0.4          # a neighbour with no positive fitness
    if (sp$i %in% c(9L, 21L)) f[match(lab_o[min(5L, length(lab_o))], all_lab)] <- 0                     # fitness 0
    rate <- ifelse(is.finite(f) & f > 0, log(1 + 0.1 * f) / 0.1, NA_real_)
    nodes <- data.frame(karyotype = all_lab, distance = c(rep(0L, length(lab_o)), rep(1L, length(lab_n))), count_t0 = c(c0, rep(0L, length(lab_n))),
                        count_t1 = c(c1, rep(0L, length(lab_n))), in_benchmark = TRUE, partner = FALSE, fitness = f, rate = rate,
                        multiplier = ifelse(seq_along(all_lab) %% 11L == 0L, 2, 1), dominant = NA_integer_, stringsAsFactors = FALSE)
    nodes$fitness[is.finite(nodes$fitness) & nodes$fitness <= 0] <- ifelse(nodes$fitness[is.finite(nodes$fitness) & nodes$fitness <= 0] < 0, -0.4, 0)
    truth <- list(dataset_id = id, base_id = "b", condition_id = "SYN-cond", rate_level = sp$rate_id, generator = "abm_karst", design_id = "d", truth_valid = TRUE,
                  component_class = NULL, patches_crossed = NA, nodes = nodes, beta_own = 5e-5)
    # domain: majors (share rule of the package) in count order, then their one-step neighbours (some of which are not nodes), plus two made-up labels
    mn <- kl1e_major_node(nodes)
    mn <- mn[order(-(nodes$count_t0 + nodes$count_t1)[match(mn, nodes$karyotype)], mn, method = "radix")]
    Km <- km_parse_karyotypes(mn); nb <- setdiff(mkl(neigh(Km, 1L, 5L)), mn)
    nb <- sort(nb, method = "radix"); domain <- c(mn, nb)
    n_major <- length(mn); if (!is.null(sp$n_major_cut)) n_major <- min(sp$n_major_cut, n_major)
    worlds[[id]] <- list(id = id, spec = sp, truth = truth, domain = domain, n_major = n_major)
  }
  worlds
}

# stage-1 style tables (all character) and the closures, from the synthetic worlds
kit_synth_env <- function(worlds, note, use_pkg) {
  rows <- list()
  for (w in worlds) {
    sp <- w$spec; arms <- if (sp$rate_id == "r1") "both" else c("oracle", "default")
    for (arm in arms) for (v in c("default", "O-L1", "B7b")) {
      st <- if (isFALSE(sp$ok_record)) "error" else if (isTRUE(sp$first_error) && arm == arms[1L] && v == "default") "error" else "ok"
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = w$id, split = "development", group = sp$group, rate_id = sp$rate_id, arm = arm, variant = v,
                                              fit_id = paste(w$id, "karst", arm, v, sep = "__"), status = st,
                                              truth_valid = if (isFALSE(sp$truth_valid)) "FALSE" else "TRUE", stringsAsFactors = FALSE)
    }
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = w$id, split = "development", group = sp$group, rate_id = sp$rate_id, arm = arms[1L], variant = "alfak-dev",
                                            fit_id = paste(w$id, "alfak", sep = "__"), status = "ok", truth_valid = if (isFALSE(sp$truth_valid)) "FALSE" else "TRUE", stringsAsFactors = FALSE)
  }
  sealed <- data.frame(dataset_id = c("SYN_S01", "SYN_S02"), split = "sealed", group = "iso", rate_id = "lit1", arm = "oracle", variant = "default", fit_id = c("a", "b"), status = "ok", truth_valid = "TRUE", stringsAsFactors = FALSE)
  all_rows <- rbind(do.call(rbind, rows), sealed)
  stage1 <- kn_dev_rows(all_rows)
  by_id <- stats::setNames(worlds, vapply(worlds, function(w) w$id, ""))
  read_fit <- function(fit_id, rate_id, method) {
    kit_assert(!grepl("SYN_S", fit_id, fixed = TRUE), "a held-out record was asked for")
    p <- strsplit(fit_id, "__", fixed = TRUE)[[1L]]; w <- by_id[[p[1L]]]
    if (is.null(w) || p[2L] != "karst") return(NULL)
    arm <- p[3L]
    r <- list(status = "ok", prediction = data.frame(karyotype = "x", fitness = 0, sd = NA), fit_id = fit_id, domain = w$domain,
              beta_given = if (arm %in% c("default", "both")) 5e-5 else 0.0011, extra = list())
    if (arm %in% c("oracle", "both") && !isFALSE(w$spec$oracle)) {
      ref <- kl1e_ref(w$domain, w$truth$nodes)$ref
      r$extra <- list(oracle = list(domain = list(n_major = w$n_major, reference = ref, birth_rate = 1)))
    }
    r
  }
  read_truth <- function(id, rate_id) { kit_assert(!grepl("SYN_S", id, fixed = TRUE), "a held-out truth object was asked for"); by_id[[id]]$truth }
  dt_of <- function(id) { v <- by_id[[id]]$spec$dt; kl1e_dt(data.frame(dataset_id = id, cutoff_day = v + 5, t0 = 5)) }
  # the edge table of stage 1, from the same truth objects with stage 1's own function (kl1e_edges), as the file holds it (character)
  er <- list()
  for (w in worlds) {
    if (isFALSE(w$spec$truth_valid) || isFALSE(w$spec$ok_record)) next
    Ed <- kl1e_edges(w$truth, dt_of(w$id), w$domain, w$n_major, "SYN-cond")$edges
    Ed <- Ed[Ed$large, c("far", "far_label", "far_c0", "far_c1", "info_class", "seen", "info_index", "major_lo", "major_hi", "in_domain_lo", "in_domain_hi", "ref"), drop = FALSE]
    if (!nrow(Ed)) next
    Ed$dataset_id <- w$id; Ed$split <- "development"; Ed$dt <- dt_of(w$id)
    er[[length(er) + 1L]] <- Ed
  }
  edges <- do.call(rbind, er); edges <- as.data.frame(lapply(edges, as.character), stringsAsFactors = FALSE)
  list(stage1 = stage1, edges = edges, read_truth = read_truth, read_fit = read_fit, dt_of = dt_of, use_pkg = use_pkg, pkg_birth = kit_pkg_birth(use_pkg), note = note,
       worlds = worlds, all_rows = all_rows)
}

# ---- main ------------------------------------------------------------------------------------------------------------------------------
kit_main <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  valued <- c("--stage1-label", "--label", "--datasets", "--out")
  bad <- a[grepl("^--", a) & !(a %in% c(valued, "--synthetic"))]
  if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  synthetic <- "--synthetic" %in% a
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                         # (1) kn_guard first
  suppressPackageStartupMessages(library(digest))                                            # (2) packages and sources
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_l1e_lib_Ver3.R", "kn_run2_truth_lib.R")) source(file.path(KN_STUDY, "R", f))
  pkg <- kit_load_pkg(Sys.getenv("KN_KIT_LIB", file.path(KN_STUDY, "lib_d2_base"))); use_pkg <- isTRUE(as.vector(pkg))
  code_files <- file.path(KN_STUDY, "R", c("kn_l1e_infotable.R", "kn_l1e_lib_Ver3.R", "kn_measures.R", "kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_split_guard.R",
                                           "kn_guard.R", "kn_boot_guard.R", "kn_l1e_toy.R"))
  code_sha <- stats::setNames(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), "", USE.NAMES = FALSE), basename(code_files))
  f_design <- file.path(KN_STUDY, opt("--datasets", file.path("design", "tables", "datasets.tsv")))
  design <- if (synthetic) kn_split_guard_start() else kn_split_guard_start(f_design)       # (3) the guard, LAST setup step
  kn_run2_assert_guard()
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
  checks <- character(0)
  note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
  note("%s, spec %s (sha256 %s), %s", KIT$id, KIT$spec, KIT$spec_sha256, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
  for (i in seq_along(code_files)) note("code %s sha256 %s", basename(code_files[i]), code_sha[i])
  note("P_jj from: %s", if (use_pkg) "the package (karst:::sparse_joint_self_probability, library lib_d2_base)" else paste0("the R replica of karst_core.h (", attr(pkg, "why"), ")"))
  note("%s", kit_check_pij(use_pkg))
  toy_sha <- code_sha[["kn_l1e_toy.R"]]; toy_file <- file.path(KN_STUDY, "R", "kn_l1e_toy.R")
  meta <- list(
    spec = KIT$spec, spec_sha256 = KIT$spec_sha256, pij_source = if (use_pkg) "package karst:::sparse_joint_self_probability" else "R replica of karst_core.h",
    rate_kind = "net growth rate per day: DEFINITION 7, rate = log(1 + dt_step f b)/dt_step with dt_step 0.1 day (kn_run2_true_rate); a net rate, not a birth rate",
    birth_rate_per_day = KIT$b, beta_default_arm = KIT$beta, dt_unit = "days (cutoff_day - t0 of the design row, asserted in 11, 26, 70)",
    weights = "1 per data set", min_cell_states = KIT$min_cell, toy_reader_sha256 = toy_sha)
  if (synthetic) {
    odir <- file.path(KN_STUDY, "log", "OL1e_20261217", "info_build", "synthetic")
    if (dir.exists(odir)) unlink(odir, recursive = TRUE)
    dir.create(odir, recursive = TRUE)
    t0 <- proc.time()[["elapsed"]]
    worlds <- kit_synth()
    env <- kit_synth_env(worlds, note, use_pkg)
    env$meta <- meta; env$toy_file <- toy_file; env$toy_sha <- toy_sha
    note("synthetic: %d made-up data sets (%d held-out rows in the stage-1 table, dropped by kn_dev_rows)", length(worlds), nrow(env$all_rows) - nrow(env$stage1))
    res <- kit_run(env)
    ids <- sort(unique(env$stage1$dataset_id), method = "radix")
    files <- kit_write(res, odir, env, ids, note)
    kit_synth_tests(env, res, odir, note)
    cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
    note("synthetic run done in %.0f s; outputs in %s", proc.time()[["elapsed"]] - t0, sub(paste0("^", KN_STUDY, "/"), "", odir))
    cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
    return(invisible())
  }
  # ---- the real run ----
  s1 <- opt("--stage1-label"); label <- opt("--label")
  if (is.null(s1) || is.null(label) || !grepl("^[A-Za-z0-9_.-]+$", s1) || !grepl("^[A-Za-z0-9_.-]+$", label)) stop("usage: kn_l1e_infotable.R --stage1-label L --label NAME [--datasets F]", call. = FALSE)
  run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  s1dir <- file.path(run2_root, "l1e", s1)
  odir <- file.path(opt("--out", file.path(run2_root, "l1e_toy")), label)
  if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
  note("stage 1 folder: l1e/%s; output folder: l1e_toy/%s", s1, label)
  kn_run2_assert_guard()
  D <- list(); Ed <- list()
  for (g in KIT$groups) {
    kn_run2_assert_guard()
    D[[g]] <- kit_read_dev(file.path(s1dir, g, "l1e_datasets.tsv"))
    miss <- setdiff(KIT$need_cols, names(D[[g]])); if (length(miss)) stop("stage 1's l1e_datasets.tsv (", g, ") lacks: ", paste(miss, collapse = ", "), call. = FALSE)
    D[[g]] <- D[[g]][, KIT$need_cols, drop = FALSE]
    Ed[[g]] <- kit_read_dev(file.path(s1dir, g, "l1e_edges.tsv.gz"))
    miss <- setdiff(KIT$edge_cols, names(Ed[[g]])); if (length(miss)) stop("stage 1's l1e_edges.tsv.gz (", g, ") lacks: ", paste(miss, collapse = ", "), call. = FALSE)
    Ed[[g]] <- Ed[[g]][, KIT$edge_cols, drop = FALSE]
    note("stage 1 %s: %d development rows of l1e_datasets.tsv, %d development large edges", g, nrow(D[[g]]), nrow(Ed[[g]]))
  }
  D <- do.call(rbind, D); Ed <- do.call(rbind, Ed); rownames(D) <- NULL; rownames(Ed) <- NULL
  kit_assert(all(D$group %in% KIT$groups), "a group of stage 1 is not iso, chr or ctx")
  run2 <- run2_root
  exists2 <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
  read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
  read_fit <- function(fit_id, rate_id, method) {
    f <- kn_run2_out_file(run2, list(kind = "fit", method = method, rate_id = rate_id, row_id = fit_id))
    if (exists2(f)) read_rds(f) else NULL
  }
  read_truth <- function(id, rate_id) {
    f <- kn_run2_out_file(run2, list(kind = "truth", method = "truth", rate_id = rate_id, row_id = paste0(id, "__truth")))
    if (exists2(f)) read_rds(f)$truth else NULL
  }
  if (!all(c("dataset_id", "cutoff_day", "t0") %in% names(design))) stop("the design table of the data sets lacks dataset_id, cutoff_day or t0", call. = FALSE)
  dt_of <- function(id) {
    i <- match(id, design$dataset_id)
    kit_assert(!is.na(i), sprintf("%s: no development row in the design table of the data sets", id))
    kl1e_dt(design[i, , drop = FALSE])
  }
  env <- list(stage1 = D, edges = Ed, read_truth = read_truth, read_fit = read_fit, dt_of = dt_of, use_pkg = use_pkg, pkg_birth = kit_pkg_birth(use_pkg), note = note,
              meta = meta, toy_file = toy_file, toy_sha = toy_sha)
  res <- tryCatch(kit_run(env), kit_defect = function(e) {
    dir.create(odir, recursive = TRUE, showWarnings = FALSE)
    cat(c(checks, paste("REFUSED:", conditionMessage(e))), sep = "\n", file = file.path(odir, "checks.txt"))
    stop(conditionMessage(e), call. = FALSE)
  })
  dir.create(odir, recursive = TRUE, showWarnings = FALSE)
  ids <- sort(unique(D$dataset_id), method = "radix")
  files <- tryCatch(kit_write(res, odir, env, ids, note), kit_defect = function(e) {
    unlink(file.path(odir, c("information_classes.tsv", "information_classes_side.tsv", "l1e_toy_states.tsv.gz")))   # a failure writes nothing but checks.txt
    cat(c(checks, paste("REFUSED:", conditionMessage(e))), sep = "\n", file = file.path(odir, "checks.txt"))
    stop(conditionMessage(e), call. = FALSE)
  })
  # check 10: sha256 of the three files and of the code; the manifest
  man <- data.frame(kind = c(rep("output", 3L), rep("code", length(code_files))), file = c(basename(files), basename(code_files)),
                    sha256 = c(vapply(files, kn_run2_sha256, ""), unname(code_sha)), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(man))) note("check 10: %s %s sha256 %s", man$kind[i], man$file[i], man$sha256[i])
  kit_write_tsv(man, file.path(odir, "manifest.tsv"))
  cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
  note("information table built: %s", sub(paste0("^", run2_root, "/"), "", odir))
  cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
  invisible()
}

# ---- the mutation tests of the synthetic mode ---------------------------------------------------------------------------------------------
# Each acceptance check must fail on a made-up defect; each branch of the build must have been reached by the synthetic run.
kit_synth_tests <- function(env, res, odir, note) {
  A <- res$A; S <- A$states
  fails <- function(expr, pattern) {
    r <- tryCatch({ force(expr); "NO FAILURE" }, kit_defect = function(e) conditionMessage(e), error = function(e) paste("OTHER ERROR:", conditionMessage(e)))
    ok <- grepl(pattern, r, fixed = TRUE)
    note("  mutation %-58s %s (%s)", paste0("[", pattern, "]"), if (ok) "FAILS AS IT SHOULD" else "WRONG", substr(r, 1L, 90L))
    kit_assert(ok, paste("the mutation test did not fail as expected:", pattern))
  }
  quiet <- function(...) invisible(NULL)
  note("branch coverage of the synthetic run:")
  br <- c(
    truth_invalid = sum(unlist(res$drops$truth_invalid)) > 0, no_ok_record = sum(unlist(res$drops$no_ok_record)) > 0, ref_rate = sum(unlist(res$drops$ref_rate)) > 0,
    no_oracle_kept = sum(unlist(res$drops$no_oracle_record_kept)) > 0, Nd0 = res$n_nd0 > 0, no_net = any(S$left_out == "no_net"), not_both = any(S$left_out == "not_both"),
    small_cell = any(!A$grid$kept & A$grid$n > 0L), kept_cell = any(A$grid$kept),
    seen_first = any(res$dom$seen == "first"), seen_second = any(res$dom$seen == "second"), seen_none = any(res$dom$seen == "none"),
    domain_not_node = any(res$dom$seen == "none"), major_check_equal = "equal" %in% res$major_check, major_check_subset = "record_subset" %in% res$major_check,
    major_check_norecord = "no_record" %in% res$major_check,
    r1_both_arm = any(env$stage1$arm == "both"), heldout_rows_dropped = nrow(env$all_rows) > nrow(env$stage1))
  for (k in names(br)) note("  %-24s %s", k, if (br[[k]]) "reached" else "NOT REACHED")
  kit_assert(all(br), paste("branches not reached:", paste(names(br)[!br], collapse = ", ")))
  note("mutation tests (each check must fail on a made-up defect):")
  S2 <- S; S2$label[2L] <- S2$label[1L]; S2$dataset_id[2L] <- S2$dataset_id[1L]
  fails(kit_check_states(S2, quiet), "check 2")
  S2 <- S; i <- which(S$eligible)[1L]; S2$lambda[i] <- S2$lambda[i] * 1.01
  fails(kit_check_states(S2, quiet), "check 4")
  S2 <- S; S2$left_out[which(S2$seen == "both")[1:60]] <- "no_net"
  fails(kit_check_states(S2, quiet), "no_net")
  S2 <- S; S2$p_self[which(S2$eligible)[1L]] <- 0.9; S2$net_model[which(S2$eligible)[1L]] <- (2 * 0.9 - 1) * (S2$birth_rate[which(S2$eligible)[1L]] + S2$rate[which(S2$eligible)[1L]] - S2$rate_ref[which(S2$eligible)[1L]])
  S2$lambda[which(S2$eligible)[1L]] <- S2$info_index[which(S2$eligible)[1L]] * S2$net_model[which(S2$eligible)[1L]]^2
  fails(kit_check_states(S2, quiet), "check 8")
  A2 <- A; A2$states$w[which(A2$states$eligible)[1L]] <- 0.5
  fails(kit_check_assembly(A2, quiet), "check 5")
  A2 <- A; A2$table$share[1L] <- A2$table$share[1L] + 1e-6
  fails(kit_check_assembly(A2, quiet), "check 5")
  A2 <- A; A2$grid$n[which(A2$grid$kept)[1L]] <- 5L
  fails(kit_check_assembly(A2, quiet), "check 5")
  A2 <- A; A2$table$lambda_q25[1L] <- A2$table$lambda_q75[1L] * 2
  fails(kit_check_assembly(A2, quiet), "check 6")
  A2 <- A; A2$table$lambda_q05[1L] <- 0
  fails(kit_check_assembly(A2, quiet), "check 6")
  Ee <- env$edges
  okr <- which(ifelse(Ee$far == "lo", Ee$in_domain_lo, Ee$in_domain_hi) == "TRUE" & Ee$seen == "both" & Ee$dataset_id %in% S$dataset_id)
  E2 <- Ee; E2$far_c0[okr[1L]] <- as.character(as.numeric(E2$far_c0[okr[1L]]) + 1)
  fails(kit_check_edges(S, E2, quiet), "check 3")
  E2 <- Ee; E2$info_index[okr[3L]] <- as.character(as.numeric(E2$info_index[okr[3L]]) * (1 + 1e-9))
  fails(kit_check_edges(S, E2, quiet), "info_index")
  E2 <- Ee; k <- okr[5L]; mcol <- if (E2$far[k] == "lo") "major_lo" else "major_hi"; E2[[mcol]][k] <- if (E2[[mcol]][k] == "TRUE") "FALSE" else "TRUE"
  fails(kit_check_edges(S, E2, quiet), "major")
  E2 <- Ee; E2$ref[okr[2L]] <- "9.9.9.9"
  fails(kit_check_edges(S, E2, quiet), "ref")
  E2 <- Ee; E2$far_label[okr[4L]] <- "4.4.4.4"
  fails(kit_check_edges(S, E2, quiet), "not in the state file")
  fails(kit_check_edges(S, env$edges[0L, , drop = FALSE], quiet), "0 edges compared")
  fails(kit_check_units(S, c(res$dts, 12), res$births, res$betas, NA_real_, quiet), "check 9")
  fails(kit_check_units(S, res$dts, c(res$births, 2), res$betas, NA_real_, quiet), "check 9")
  fails(kit_check_units(S, res$dts, res$births, c(res$betas, 1e-3), NA_real_, quiet), "check 9")
  fails(kit_check_units(S, res$dts, res$births, res$betas, 2, quiet), "check 9")
  fails(kit_check_units(S, res$dts, numeric(0), res$betas, NA_real_, quiet), "check 9")
  S2 <- S; S2$birth_rate[1L] <- 2
  fails(kit_check_units(S2, res$dts, res$births, res$betas, NA_real_, quiet), "check 9")
  # a domain that differs between two records of a data set
  e2 <- env; w1 <- env$worlds[["SYN_001"]]; rf <- env$read_fit; n <- 0L
  e2$read_fit <- function(fit_id, rate_id, method) { r <- rf(fit_id, rate_id, method); n <<- n + 1L; if (!is.null(r) && n == 2L) r$domain <- rev(r$domain); r }
  fails(kit_records(env$stage1[env$stage1$dataset_id == "SYN_001", ], e2$read_fit), "differs from the first record's domain")
  # a held-out id reaching the builder; a table with a split column other than development
  xs <- env$stage1[1L, , drop = FALSE]; xs$split <- "sealed"; rownames(xs) <- "x"
  e3 <- env; e3$stage1 <- rbind(env$stage1, xs)
  fails(kit_run(e3), "check 1")
  # the output check 7: a column named split; l1e_read_info on a table whose shares do not add up
  t0 <- utils::read.delim(file.path(odir, "information_classes.tsv"), stringsAsFactors = FALSE)
  bad <- file.path(odir, "mutation_table.tsv"); t1 <- t0; t1$share[1L] <- t1$share[1L] + 0.01
  utils::write.table(t1, bad, sep = "\t", quote = FALSE, row.names = FALSE)
  rd <- kit_toy_reader(env$toy_file)
  fails(tryCatch(rd(bad), error = function(e) kit_defect(paste("check 7: l1e_read_info failed:", conditionMessage(e)))), "check 7")
  t1 <- t0; t1$split <- "development"; utils::write.table(t1, bad, sep = "\t", quote = FALSE, row.names = FALSE)
  fails(kit_assert(!any(c("split", "dataset_id") %in% names(utils::read.delim(bad))), "check 7: an output has a column named split or dataset_id"), "check 7")
  unlink(bad)
  # an empty cell (no eligible state at all) is no row and the shares of the kept cells still add up to 1
  S3 <- S; S3$eligible[S3$major & S3$info_class == "2-4"] <- FALSE
  A3 <- kit_assemble(S3)
  e3 <- sum(S3$eligible & S3$major & S3$info_class == "2-4")
  kit_assert(e3 == 0L && A3$grid$n[A3$grid$state_class == "major" & A3$grid$info_class == "2-4"] == 0L && !any(A3$table$state_class == "major" & A3$table$info_class == "2-4") && abs(sum(A3$table$share) - 1) < 1e-12,
             "the empty cell is not left out of the table")
  note("  empty cell (major/2-4 with no eligible state): not a row, kept shares add up to 1                 PASS")
  # equal quantiles are allowed: the toy's reader accepts a table whose q05 = q25
  t1 <- t0; t1$lambda_q25 <- t1$lambda_q05; utils::write.table(t1, bad <- file.path(odir, "mutation_table.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  rr <- tryCatch(rd(bad), error = function(e) conditionMessage(e)); unlink(bad)
  kit_assert(is.data.frame(rr), paste("l1e_read_info refused equal quantiles:", rr))
  note("  equal quantiles (q05 = q25): l1e_read_info reads the table                                          PASS")
  # the weighted quantile rule on a worked example
  q <- kit_wq(c(5, 1, 3, 3), c(0.25, 0.25, 0.25, 0.25), c("b", "a", "c", "a"), c("x", "y", "z", "w"), c(0.05, 0.25, 0.5, 0.75, 0.95))
  kit_assert(identical(q, c(1, 1, 3, 3, 5)), paste("the worked example of the weighted quantile is wrong:", paste(q, collapse = ",")))
  note("  weighted quantile worked example (lambda 5,1,3,3, equal weights): %s as the rule gives", paste(q, collapse = ", "))
  invisible(TRUE)
}

if (!interactive()) {
  .kit_file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(.kit_file) == 1L && basename(.kit_file) == "kn_l1e_infotable.R") kit_main()
}
