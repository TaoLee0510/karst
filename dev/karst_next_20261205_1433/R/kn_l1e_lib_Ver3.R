# kn_l1e_lib.R -- the large-step information profile of PLAN_OL1e (step 1.4 code of design/D1e_PROFILE.md revision 1,
# sha256 018c195239f25aabb34a0e07d9da7406b76c0499a1bdb2b91df0651d17a83c98). Section numbers in comments are the note's.
#
# Pure functions on objects already in memory: no read, no write, no guard. The runner (R/kn_l1e.R) reads the records through
# the split guard and calls these. Needs, sourced by the caller: R/kn_measures.R (km_*), R/kn_run2_lib.R (KR2, arm helpers).
# Nothing of D1's measures is re-implemented: edges, theta, R-large, per-fit measures, bases and cells are km_* functions.
#
# Where the note is silent the plainest reading was chosen and is marked "CHOICE" (listed in log/OL1E_1_4.md). In short:
#  - info_index_edge needs the near end seen at both time points too (0 otherwise); effect "unknown" if a x-size cannot be read from the condition id;
#  - the arm columns of the large-edge table are "oracle" (lit data sets) and "both" (r1); arm "default" has no option records;
#  - the release flags of the logical O-L1c variant: group A the O-L1b list, B none, C the O-L1c record's list (beside, no label);
#  - on the zero-step support the relative-to-r far-end measures are not defined (only the scorer's centring is);
#  - a level with no released edge in the whole cell is "not released" (n_edges_cell_level = 0); the coverage of a pair cell uses the level's edges of the
#    pair's evaluable data sets and the edge set; `n_edges` of l1e_counts.tsv is NA except where the all-edge counts are known (l1e_edge_counts.tsv);
#  - `support_by_info` / `support_by_type` counts describe the support of the base variant of the cell (default, else the first variant).

KL1E <- list(
  version = "D1e-profile code Ver1 (design/D1e_PROFILE.md rev 1, 018c1952)",
  note_sha256 = "018c195239f25aabb34a0e07d9da7406b76c0499a1bdb2b91df0651d17a83c98",
  rule_version = "D1e 7.1-7.6 rev 1",
  groups = c("iso", "chr", "ctx"),
  # rate sets (section 2): pooled lit1-3, single levels, r1 (never pooled with lit). lit sets live in arms oracle and default,
  # r1 in arm "both" (RECORD_SPEC 1).
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", r1 = "r1"),
  arms_of_set = list(`lit1-3` = c("oracle", "default"), lit1 = c("oracle", "default"), lit2 = c("oracle", "default"),
                     lit3 = c("oracle", "default"), r1 = "both"),
  expected_iso = c(lit1 = 198L, lit2 = 162L, lit3 = 180L, r1 = 360L), expected_group = c(chr = 720L, ctx = 720L, iso = 900L),
  karst_variants = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b", "O-L1c", "O-L1c+B7b"),
  alfak_variants = c("alfak-dev", "alfak-main"),
  variants = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b", "O-L1c", "O-L1c+B7b", "alfak-dev", "alfak-main", "alfak-main+rec"),
  supports = c("own", "common-dev", "common-main", "scorer"),
  info_levels = c("0", "1", "2-4", "5-19", "20+"), seen_levels = c("both", "first", "second", "none"),
  z_levels = c("lt1", "1-2", "2-4", "ge4"), type_levels = c("T1", "T2", "T3", "T4", "T5"),
  strata = c("all", "info", "seen", "type", "z", "effect", "direction", "rate", "interval", "generator", "obs", "partner", "dom", "info.type"),
  primary_strata = c("info", "type"),
  dts = c(11, 26, 70),
  min_edges = 20L, min_ds = 3L, min_base = 10L, min_far_states = 20L, min_far_ds = 3L,       # 5.1, 5.2 (ledger rows 468-473)
  g_bottleneck = 0.05, g_suppressed = 0.10, q_limit = 1.00, low_coverage = 0.5,               # 7.2, 7.1 (ledger rows 468-473, J13)
  tol_fit = 1e-10, major_share = 0.01, major_count = 3,
  measures = c("R", "S", "NE", "far_bias_s", "far_rmse_s", "far_dbias_s", "far_bias_r", "far_rmse_r", "far_dbias_r"),
  d1_measures = c("det_auc", "det_precision", "det_recall", "r_small", "rmse_d0", "rmse_d1", "rmse_d2", "r_large_all", "r_large_obs", "r_large_unobs"),
  repro_measures = c("rmse_d0", "r_large_all", "r_large_obs", "r_large_unobs"),
  scale_names = c("dosage", "curvature", "interaction", "residual")
)

# Fast row binding (a run has hundreds of thousands of cells; do.call(rbind, <data frames>) is quadratic): `rows` is a list of one-row
# lists (.kl1e_bind) or of data frames with the same columns (.kl1e_bind_df).
.kl1e_bind <- function(rows) {
  if (!length(rows)) return(NULL)
  nm <- names(rows[[1L]])
  out <- lapply(nm, function(k) unlist(lapply(rows, function(r) { v <- r[[k]]; if (is.null(v)) NA else v }), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}
.kl1e_bind_df <- function(dfs) {
  if (!length(dfs)) return(NULL)
  nm <- names(dfs[[1L]])
  out <- lapply(nm, function(k) unlist(lapply(dfs, function(d) d[[k]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}

kl1e_defect <- function(msg) stop(structure(class = c("kl1e_defect", "error", "condition"), list(message = msg, call = NULL)))
kl1e_note <- function(x) if (is.null(x) || !length(x)) NA else x

# ---- 3. Definitions on an edge ------------------------------------------------------------------------------------

# Steps between karyotype labels and a reference label: sum over chromosomes of |k - r| (the distance of kn_d2_oracle's domain).
kl1e_dist <- function(labels, r) {
  if (!length(labels)) return(integer(0))
  K <- km_parse_karyotypes(labels)
  rr <- as.numeric(strsplit(r, ".", fixed = TRUE)[[1L]])
  as.integer(round(rowSums(abs(sweep(K, 2L, rr)))))
}

# 3.2 Reference: the first label of `domain` with the largest c (cells over the two time points; 0 for a domain state that is not a node).
kl1e_ref <- function(domain, nodes) {
  if (is.null(domain) || !length(domain)) return(list(ref = NA_character_, n_tied = NA_integer_, count = NA_real_))
  cn <- stats::setNames(nodes$count_t0 + nodes$count_t1, as.character(nodes$karyotype))
  cd <- unname(cn[as.character(domain)]); cd[is.na(cd)] <- 0
  m <- max(cd)
  list(ref = as.character(domain)[which(cd == m)[1L]], n_tied = sum(cd == m), count = m)
}

# 3.3 Majors. M_node: the package rule (sparse_joint_major, major_frequency 0.01, major_count 3) on the node counts; no eligible
# node: the nodes with the largest c. M_rec: the first n_major labels of the record's domain.
kl1e_major_node <- function(nodes) {
  d0 <- sum(nodes$count_t0); d1 <- sum(nodes$count_t1)
  tot <- nodes$count_t0 + nodes$count_t1
  sh <- pmax(if (d0 > 0) nodes$count_t0 / d0 else 0, if (d1 > 0) nodes$count_t1 / d1 else 0)
  el <- sh >= KL1E$major_share & tot >= KL1E$major_count
  if (!any(el)) el <- tot == max(tot)
  as.character(nodes$karyotype)[el]
}
kl1e_majors <- function(domain, n_major, nodes) {
  mn <- kl1e_major_node(nodes)
  mr <- if (!is.null(domain) && length(domain) && is.finite(n_major) && n_major >= 1L) as.character(domain)[seq_len(min(n_major, length(domain)))] else NULL
  check <- if (is.null(mr)) "no_record" else if (setequal(mr, mn)) "equal" else if (all(mr %in% mn)) "record_subset" else "differ"
  list(use = if (is.null(mr)) mn else mr, node = mn, rec = mr, check = check)
}

kl1e_effect_size <- function(condition_id) {            # as kl1d_effect of R/kn_l1dec_lib.R: x1.3, x2, NA
  c <- as.character(condition_id); out <- rep(NA_character_, length(c))
  out[grepl("-x1p3$", c)] <- "x1.3"; out[grepl("-x2$", c)] <- "x2"
  out
}
kl1e_info_class <- function(c) ifelse(c == 0, "0", ifelse(c == 1, "1", ifelse(c <= 4, "2-4", ifelse(c <= 19, "5-19", "20+"))))
kl1e_z_class <- function(z) ifelse(!is.finite(z) | z < 1, "lt1", ifelse(z < 2, "1-2", ifelse(z < 4, "2-4", "ge4")))

# 3.7 Edge type of the large edges: T5 not an event edge; else T1 an odd end is r, T2 an odd end in M, T3 an odd end observed,
# T4 the odd end unobserved (tried in this order; two odd ends: the better-anchored end). No r: NA (T5 does not need r).
kl1e_edge_type <- function(large, event, odd_lo, odd_hi, lo_label, hi_label, c_lo, c_hi, r, M) {
  tp <- rep(NA_character_, length(large))
  tp[large & !event] <- "T5"
  if (is.na(r)) return(tp)
  ev <- large & event
  any_r <- (odd_lo & lo_label == r) | (odd_hi & hi_label == r)
  any_m <- (odd_lo & lo_label %in% M) | (odd_hi & hi_label %in% M)
  any_o <- (odd_lo & c_lo > 0) | (odd_hi & c_hi > 0)
  tp[ev] <- ifelse(any_r[ev], "T1", ifelse(any_m[ev], "T2", ifelse(any_o[ev], "T3", "T4")))
  tp
}

# The scorer's reference weights and centre (5.2 (d)): km_reference_weights on the benchmark nodes with a finite rate.
kl1e_scorer_ref <- function(nodes) {
  s <- nodes$in_benchmark & is.finite(nodes$rate)
  sub <- nodes[s, , drop = FALSE]
  if (!nrow(sub) || !any(sub$distance == 0L)) return(list(labels = character(0), w = numeric(0), centre_t = NA_real_))
  w <- km_reference_weights(sub)
  list(labels = as.character(sub$karyotype), w = w, centre_t = sum(w * sub$rate))
}

# All edges of one data set with their labels (sections 3.1 to 3.10), before any prediction is read.
#   truth      truth object (RECORD_SPEC 3); dt the interval in days (U1); domain the record's domain labels (majors first) or NULL;
#   n_major    extra$oracle$domain$n_major (NA when there is no oracle plug-in record).
# Returns list(edges, ref, majors, theta, scorer). `edges` has one row per edge of the table (km_edge_truth), columns named as
# l1e_edges.tsv (section 8) plus the internal `large`, `lo_i`, `hi_i`, `n_edge`.
# Version 3: a data set with no edge at all makes km_edge_truth stop (its `$<-` on a table of 0 rows); the same table is made empty here.
kl1e_edge_truth <- function(truth) {
  km_check_truth(truth)
  if (nrow(km_edges(truth$nodes))) return(km_edge_truth(truth))
  e <- data.frame(lo = character(0), hi = character(0), lo_i = integer(0), hi_i = integer(0), chromosome = integer(0), lo_observed = logical(0), hi_observed = logical(0),
                  n_observed = integer(0), both_observed = logical(0), base = logical(0), dr = numeric(0), large = logical(0), event = logical(0), border = logical(0),
                  dom_stratum = character(0), stringsAsFactors = FALSE)
  attr(e, "theta") <- NA_real_; attr(e, "n_edges_nonpositive") <- 0L
  e
}
kl1e_edges <- function(truth, dt, domain = NULL, n_major = NA_integer_, condition_id = truth$condition_id) {
  e <- kl1e_edge_truth(truth)
  nodes <- truth$nodes
  lab <- as.character(nodes$karyotype); c0 <- nodes$count_t0; c1 <- nodes$count_t1; cc <- c0 + c1
  ref <- kl1e_ref(domain, nodes); mj <- kl1e_majors(domain, n_major, nodes); r <- ref$ref
  lo <- e$lo_i; hi <- e$hi_i; n <- nrow(e)
  large <- e$large %in% TRUE
  dist <- if (!is.na(r)) kl1e_dist(lab, r) else rep(NA_integer_, length(lab))
  cl <- cc[lo]; ch <- cc[hi]
  far_hi <- ifelse(ch < cl, TRUE, ifelse(cl < ch, FALSE, if (!is.na(r)) dist[hi] > dist[lo] else TRUE))       # 3.5 (J5)
  fi <- ifelse(far_hi, hi, lo); ni <- ifelse(far_hi, lo, hi)
  far_label <- lab[fi]
  sr <- kl1e_scorer_ref(nodes)
  rate <- nodes$rate
  r_i <- if (is.na(r)) NA_integer_ else match(r, lab)
  rate_r <- if (is.na(r_i)) NA_real_ else rate[r_i]
  # 3.9 information index and z
  f0 <- c0[fi]; f1 <- c1[fi]; fc <- f0 + f1
  seen <- ifelse(f0 > 0 & f1 > 0, "both", ifelse(f0 > 0, "first", ifelse(f1 > 0, "second", "none")))
  I <- ifelse(seen == "both", dt^2 * f0 * f1 / (f0 + f1), 0)
  n0 <- c0[ni]; n1 <- c1[ni]
  Ie <- ifelse(seen == "both" & n0 > 0 & n1 > 0, dt^2 / (1 / f0 + 1 / f1 + 1 / pmax(n0, 1) + 1 / pmax(n1, 1)), 0)   # CHOICE: near end must be seen at both time points
  z <- abs(e$dr) * sqrt(I)
  ghat <- rep(NA_real_, n)
  if (!is.na(r_i) && c0[r_i] > 0 && c1[r_i] > 0) {
    g <- (log(f1 / f0) - log(c1[r_i] / c0[r_i])) / dt
    ghat <- ifelse(seen == "both", g, NA_real_)
  }
  # 3.6 odd ends
  m_lo <- nodes$multiplier[lo]; m_hi <- nodes$multiplier[hi]
  ev <- e$event %in% TRUE
  odd_lo <- large & ev & !is.na(m_lo) & m_lo != 1; odd_hi <- large & ev & !is.na(m_hi) & m_hi != 1
  n_odd <- as.integer(odd_lo) + as.integer(odd_hi)
  tp <- kl1e_edge_type(large, ev, odd_lo, odd_hi, lab[lo], lab[hi], cc[lo], cc[hi], r, mj$use)
  tpn <- kl1e_edge_type(large, ev, odd_lo, odd_hi, lab[lo], lab[hi], cc[lo], cc[hi], r, mj$node)
  es <- kl1e_effect_size(condition_id)
  effect <- rep(NA_character_, n)
  effect[large & !ev] <- "none"
  one <- large & ev & n_odd == 1L
  mo <- ifelse(odd_lo, m_lo, m_hi)
  effect[one] <- ifelse(mo[one] > 1, ifelse(is.na(es), "unknown", es), "below1")
  effect[large & ev & n_odd == 2L] <- "two"
  in_lo <- if (is.null(domain)) rep(NA, n) else lab[lo] %in% domain; in_hi <- if (is.null(domain)) rep(NA, n) else lab[hi] %in% domain
  dom_status <- if (is.null(domain)) rep(NA_character_, n) else c("none", "one", "both")[in_lo + in_hi + 1L]
  stepfar_hi <- if (!is.na(r)) dist[hi] > dist[lo] else rep(NA, n)
  fis_hi <- far_hi
  out <- data.frame(lo = e$lo, hi = e$hi, chromosome = e$chromosome, base = e$base, n_observed = e$n_observed, dr = e$dr, event = ev,
                    mult_lo = m_lo, mult_hi = m_hi, c0_lo = c0[lo], c1_lo = c1[lo], c0_hi = c0[hi], c1_hi = c1[hi],
                    ref = rep(r, n), ref_n_tied = rep(ref$n_tied, n), major_lo = lab[lo] %in% mj$use, major_hi = lab[hi] %in% mj$use,
                    in_domain_lo = in_lo, in_domain_hi = in_hi, dom_status = dom_status, far = ifelse(far_hi, "hi", "lo"),
                    far_tie = cl == ch, far_is_ref = !is.na(r) & far_label == r, far_label = far_label, far_c0 = f0, far_c1 = f1,
                    far_t_s = rate[fi] - sr$centre_t, far_t_r = rate[fi] - rate_r, far_ghat = ghat,
                    info_class = kl1e_info_class(fc), seen = seen, info_index = I, info_index_edge = Ie, z = z, z_class = kl1e_z_class(z),
                    n_odd = n_odd, odd_lo = odd_lo, odd_hi = odd_hi, two_odd = n_odd == 2L, edge_type = tp, edge_type_node = tpn,
                    effect = effect, effect_size = ifelse(ev, es, NA_character_),
                    direction = ifelse(is.finite(rate[fi] - rate[ni]), ifelse(rate[fi] - rate[ni] > 0, "up", "down"), NA_character_),
                    stepfar = ifelse(is.na(stepfar_hi), NA_character_, ifelse(stepfar_hi, "hi", "lo")),
                    far_is_stepfar = if (is.na(r)) rep(NA, n) else fis_hi == stepfar_hi,
                    far_tie_no_ref = (cl == ch) & is.na(r),
                    large = large, obs = ifelse(e$both_observed, "obs", "unobs"), partner = ifelse(e$base, "base", "partner"),
                    lo_i = lo, hi_i = hi, stringsAsFactors = FALSE)
  list(edges = out, ref = ref, majors = mj, theta = attr(e, "theta"), scorer = sr, e = e)
}

# J18: when r is a major of the record the far end cannot be r (a neighbour of r has at most c(r) cells; a tie goes to the end
# farther from r). Stops (defect) then; otherwise the flag `far_is_ref` is counted.
kl1e_check_far <- function(ed, ref, majors, id = "") {
  bad <- ed$large & ed$far_is_ref
  if (any(bad) && !is.na(ref$ref) && !is.null(majors$rec) && ref$ref %in% majors$rec)
    kl1e_defect(sprintf("%s: a far end is the reference state although it is a major of the record (%d edge(s))", id, sum(bad)))
  invisible(sum(bad))
}

# ---- 4. Released edges ------------------------------------------------------------------------------------------------

# Flags of one family for the edges of a data set. `wide`: the record's widened labels (character(0) when the option did not
# act); NULL = no record (flags NA). family "OL1" (rel: the far end of 3.5 is in `wide`), "OL1b" (rel: an event edge whose every
# odd end is in `wide`), "OL1c" (flags only, no label).
kl1e_release <- function(ed, wide, family = c("OL1", "OL1b", "OL1c")) {
  family <- match.arg(family); n <- nrow(ed)
  if (is.null(wide)) return(data.frame(wide_lo = rep(NA, n), wide_hi = rep(NA, n), rel = rep(NA, n), touched = rep(NA, n), untouched = rep(NA, n)))
  wl <- ed$lo %in% wide; wh <- ed$hi %in% wide; large <- ed$large
  rel <- if (family == "OL1") large & ed$far_label %in% wide else if (family == "OL1b") large & ed$event & ed$n_odd > 0L & (!ed$odd_lo | wl) & (!ed$odd_hi | wh) else rep(NA, n)
  data.frame(wide_lo = wl, wide_hi = wh, rel = rel, touched = if (family == "OL1c") rep(NA, n) else large & !rel & (wl | wh),
             untouched = if (family == "OL1c") rep(NA, n) else large & !wl & !wh)
}

# The labels that the frame rule of kn_d2_frame_L1 / kn_d2b_frame_L1b gives on the pairs of domain states one copy apart whose
# both ends are in the node table (the partial rebuild of section 4): O-L1 the end farther from r of every large step, O-L1b the
# marked ends of every large event step. `theta`: truth$summary$theta.
kl1e_rebuild_wide <- function(family = c("O-L1", "O-L1b"), nodes, domain, theta, r) {
  family <- match.arg(family)
  lab <- as.character(nodes$karyotype); dom <- as.character(domain)
  K <- km_parse_karyotypes(dom); idx <- stats::setNames(seq_along(dom), dom)
  pairs <- do.call(rbind, lapply(seq_len(ncol(K)), function(ch) {
    M <- K; M[, ch] <- M[, ch] + 1
    up <- unname(idx[km_format_karyotypes(M)]); keep <- which(!is.na(up))
    cbind(lo = keep, hi = up[keep])
  }))
  if (is.null(pairs) || !nrow(pairs)) return(character(0))
  a <- dom[pairs[, "lo"]]; b <- dom[pairs[, "hi"]]
  ia <- match(a, lab); ib <- match(b, lab); both <- !is.na(ia) & !is.na(ib)
  a <- a[both]; b <- b[both]; ia <- ia[both]; ib <- ib[both]
  cc <- nodes$count_t0 + nodes$count_t1
  dr <- nodes$rate[ib] - nodes$rate[ia]
  step <- (cc[ia] > 0 | cc[ib] > 0) & is.finite(dr)
  large <- step & is.finite(theta) & abs(dr) >= theta
  if (family == "O-L1") {
    d <- stats::setNames(kl1e_dist(dom, r), dom)
    far <- ifelse(d[b] > d[a], b, a)
    return(sort(unique(far[large]), method = "radix"))
  }
  m <- nodes$multiplier; marked <- !is.na(m) & m != 1
  odd <- large & m[ia] != m[ib]
  sort(unique(c(a[odd & marked[ia]], b[odd & marked[ib]])), method = "radix")
}

# The in-record checks of section 4 for one block of a record (a failure is a defect stop).
#   family   "O-L1", "O-L1b" or "O-L1c";  blk  extra$oracle[[family]];  orig  extra$oracle$original_L1b (O-L1c only)
#   od       extra$oracle$domain;  majors  kl1e_majors();  nodes, domain, r, theta as above;  other_wide  wide of the plain record
#            for a +B7b cross (must be identical) or NULL.
# Returns list(wide, wide_all_nodes, n_wide, note) (counts for checks.txt).
kl1e_check_block <- function(family, blk, od, majors, nodes, domain, r, theta, id, orig = NULL, other_wide = NULL) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kl1e_defect(sprintf("%s: %s %s", id, family, msg))
  wide <- as.character(unlist(blk[["wide", exact = TRUE]]))
  lab <- as.character(nodes$karyotype); cc <- nodes$count_t0 + nodes$count_t1
  chk(!anyDuplicated(wide), "holds a label twice in wide")
  chk(all(wide %in% as.character(domain)), "widens a state that is not in the domain")
  if (family == "O-L1c") {
    ow <- as.character(unlist(orig[["wide", exact = TRUE]]))
    chk(identical(sort(wide, method = "radix"), sort(setdiff(ow, r), method = "radix")), "wide is not the O-L1b list without the reference")
    chk(identical(as.integer(blk[["n_effective", exact = TRUE]]), length(wide)), "n_effective differs from length(wide)")
    chk(identical(as.character(blk[["reference", exact = TRUE]]), r), "reference differs from the recomputed reference")
  } else {
    chk(identical(as.integer(blk[["n_wide", exact = TRUE]]), length(wide)), "length(wide) differs from n_wide")
    if (!is.null(majors$rec) && !is.null(blk[["n_wide_major", exact = TRUE]])) chk(identical(as.integer(blk[["n_wide_major"]]), sum(wide %in% majors$rec)), "n_wide_major differs from the labels of wide in the record's majors")
  }
  if (family == "O-L1b") {
    chk(identical(isTRUE(blk[["reference_wide", exact = TRUE]]), r %in% wide), "reference_wide differs from (r in wide)")
    mk <- nodes$multiplier[match(wide[wide %in% lab], lab)]
    chk(all(!is.na(mk) & mk != 1), "widens a node that is not marked")
    chk(identical(as.integer(blk[["n_wide_marked", exact = TRUE]]), length(wide)), "n_wide_marked differs from n_wide")
  }
  all_nodes <- all(wide %in% lab)
  if (all_nodes && family != "O-L1c" && !is.null(blk[["n_wide_observed", exact = TRUE]]))
    chk(identical(as.integer(blk[["n_wide_observed"]]), sum(cc[match(wide, lab)] > 0)), "n_wide_observed differs from the labels of wide with cells")
  if (family %in% c("O-L1", "O-L1b")) {
    rb <- kl1e_rebuild_wide(family, nodes, domain, theta, r)
    chk(all(rb %in% wide), "the frame rule on the node table gives a state that is not in wide")
    if (identical(as.integer(od[["n_in_node_table", exact = TRUE]]), as.integer(od[["n_states", exact = TRUE]])))
      chk(identical(sort(rb, method = "radix"), sort(wide, method = "radix")), "wide differs from the frame rule although every domain state is a node")
  }
  if (!is.null(other_wide)) chk(identical(sort(other_wide, method = "radix"), sort(wide, method = "radix")), "wide of the +B7b record differs from the plain record's")
  list(wide = wide, wide_all_nodes = all_nodes, n_wide = length(wide))
}

# O-L1c is a logical variant (section 2): the group of a data set from its O-L1b record alone (d2c_frame's rule).
kl1e_ol1c_group <- function(l1b_blk) {
  rw <- isTRUE(l1b_blk[["reference_wide", exact = TRUE]]); nw <- as.integer(l1b_blk[["n_wide", exact = TRUE]])
  if (!rw) "A" else if (identical(nw, 1L)) "B" else "C"
}

# ---- 5.3 Predictions on the edges --------------------------------------------------------------------------------------

# A prediction restricted to one source rule: alfak-main's main row uses `table` values only (5.3); everything else is full.
kl1e_pred_view <- function(prediction, variant) {
  if (is.null(prediction)) return(NULL)
  if (identical(variant, "alfak-main") && "source" %in% names(prediction)) prediction$fitness[!(prediction$source %in% "table")] <- NA_real_
  prediction
}

# Values of one prediction on the edges `ed` of a data set: dp (km_edge_dp rule: NA where an end has no finite prediction),
# the far end's value in the scorer's centring (far_p_s: NA when a node of the scorer's reference has no prediction or the far end
# has none) and relative to r (far_p_r), `sref_ok`, the sources of the two ends. `sr`: kl1e_scorer_ref(nodes).
kl1e_edge_pred <- function(ed, prediction, sr) {
  n <- nrow(ed)
  if (is.null(prediction)) return(list(dp = rep(NA_real_, n), far_p_s = rep(NA_real_, n), far_p_r = rep(NA_real_, n), sref_ok = FALSE,
                                       sref_table_ok = FALSE, src_lo = rep(NA_character_, n), src_hi = rep(NA_character_, n),
                                       src_far = rep(NA_character_, n), r_src = NA_character_))
  key <- as.character(prediction$karyotype)
  fit <- stats::setNames(as.numeric(prediction$fitness), key)
  fit[!is.finite(fit)] <- NA_real_
  src <- if ("source" %in% names(prediction)) stats::setNames(as.character(prediction$source), key) else NULL
  dp <- unname(fit[ed$hi] - fit[ed$lo]); dp[!is.finite(dp)] <- NA_real_
  wl <- sr$labels[sr$w > 0]
  sref_ok <- length(wl) > 0L && all(is.finite(fit[wl]))
  centre <- if (sref_ok) sum((sr$w * fit[sr$labels])[sr$w > 0]) else NA_real_
  ff <- unname(fit[ed$far_label])
  far_p_s <- if (sref_ok) ff - centre else rep(NA_real_, n); far_p_s[!is.finite(far_p_s)] <- NA_real_
  rl <- ed$ref[1L]
  fr <- if (!is.na(rl)) unname(fit[rl]) else NA_real_
  far_p_r <- ff - fr; far_p_r[!is.finite(far_p_r)] <- NA_real_
  sget <- function(l) if (is.null(src)) rep(NA_character_, length(l)) else unname(src[l])
  list(dp = dp, far_p_s = far_p_s, far_p_r = far_p_r, sref_ok = sref_ok,
       sref_table_ok = sref_ok && !is.null(src) && all(src[wl] %in% "table"), src_lo = sget(ed$lo), src_hi = sget(ed$hi),
       src_far = sget(ed$far_label), r_src = if (is.na(rl) || is.null(src)) NA_character_ else unname(src[rl]))
}

# ---- 6.2 Fitted scales ------------------------------------------------------------------------------------------------------

# extra$scales of a record as a named numeric vector (or NULL when the record does not hold it).
kl1e_scales <- function(extra) {
  s <- if (is.list(extra)) extra[["scales", exact = TRUE]] else NULL
  if (is.null(s)) return(NULL)
  v <- suppressWarnings(as.numeric(unlist(s)))
  nm <- names(unlist(s))
  if (!length(v) || is.null(nm)) return(NULL)
  stats::setNames(v, nm)
}

# ---- Levels of a stratum (section 3.10) ---------------------------------------------------------------------------------------

# The membership of the edge rows of EF in the levels of `stratum`: one row per (edge, level). The levels T1.two, T2.two, T3.two
# (two odd ends) and lt1:I0 / lt1:Ipos are second memberships beside the main one.
kl1e_levels <- function(EF, stratum) {
  n <- nrow(EF); ix <- seq_len(n)
  one <- function(v) { k <- !is.na(v); data.frame(idx = ix[k], level = as.character(v)[k], stringsAsFactors = FALSE) }
  switch(stratum,
    all = data.frame(idx = ix, level = "all", stringsAsFactors = FALSE),
    info = one(EF$info_class), seen = one(EF$seen),
    type = { a <- one(EF$edge_type); k <- which(EF$two_odd %in% TRUE & EF$edge_type %in% c("T1", "T2", "T3"))
             rbind(a, data.frame(idx = k, level = if (length(k)) paste0(EF$edge_type[k], ".two") else character(0), stringsAsFactors = FALSE)) },     # Version 3: paste0 of a 0-length vector is not 0-length
    z = { a <- one(EF$z_class); k <- which(EF$z_class == "lt1")
          rbind(a, data.frame(idx = k, level = ifelse(EF$info_index[k] > 0, "lt1:Ipos", "lt1:I0"), stringsAsFactors = FALSE)) },
    effect = one(EF$effect), direction = one(EF$direction), rate = one(EF$rate_id), interval = one(EF$interval),
    generator = one(EF$generator), obs = one(EF$obs), partner = one(EF$partner), dom = one(EF$dom_status),
    info.type = one(ifelse(is.na(EF$edge_type), NA_character_, paste(EF$info_class, EF$edge_type, sep = "."))),
    stop("unknown stratum ", stratum))
}

# ---- 5.1, 5.2 Base values -------------------------------------------------------------------------------------------------

.kl1e_rs <- function(x, k) { m <- rowsum(as.numeric(x), k, reorder = FALSE); stats::setNames(as.vector(m), rownames(m)) }
.kl1e_split_key <- function(keys) list(level = sub("\r.*$", "", keys), base_id = sub("^.*\r", "", keys))
.kl1e_base_cols <- c("level", "base_id", "n_edges", "n_datasets", "sum_dr2", "sum_abs_dr", "max_ds_share", "n_ds_eff", "has_value",
                     "R", "S", "NE", "ratio_median", "n_far_s", "far_bias_s", "far_rmse_s", "far_dbias_s", "n_far_r", "far_bias_r", "far_rmse_r", "far_dbias_r")
kl1e_empty_base <- function() {
  out <- as.data.frame(stats::setNames(rep(list(numeric(0)), length(.kl1e_base_cols)), .kl1e_base_cols), stringsAsFactors = FALSE)
  out$level <- character(0); out$base_id <- character(0); out$has_value <- logical(0)
  out
}

# The value of every (level, base landscape) cell of 5.1 / 5.2: edges `dr` (true step), `dp` (predicted step, finite), their base
# landscape `base`, data set `ds` and the level each edge is counted in (an edge may appear under several levels: repeat its row).
# A base has a value when it holds at least 20 edges from at least 3 data sets and sum(dr^2) > 0 (plan 6.1, rows 468-473).
# `far`: list(key, t_s, p_s, t_r, p_r, is_ref), per edge, for measure (d) (distinct far-end states, at least 20 from 3 data sets).
kl1e_base_values <- function(dr, dp, base, ds, level, far = NULL) {
  n <- length(dr)
  if (!n) return(kl1e_empty_base())
  base <- as.character(base); ds <- as.character(ds)
  key <- paste(level, base, sep = "\r")
  n_e <- .kl1e_rs(rep(1, n), key); keys <- names(n_e)
  dr2 <- dr^2
  g <- function(x) .kl1e_rs(x, key)[keys]
  s_dr2 <- g(dr2); s_abs <- g(abs(dr)); s_dpdr <- g(dp * dr); s_S <- g((dp - dr) * sign(dr)); s_NE <- g((dp - dr)^2)
  kd <- paste(key, ds, sep = "\r")
  wd <- .kl1e_rs(dr2, kd)
  keyd <- sub("\r[^\r]*$", "", names(wd))
  fk <- factor(keyd, levels = keys)
  n_d <- as.vector(table(fk))
  sw <- .kl1e_rs(wd, keyd)[keys]; sw2 <- .kl1e_rs(wd^2, keyd)[keys]
  mx <- as.vector(vapply(split(wd, fk), function(v) if (length(v)) max(v) else NA_real_, 0))
  rm <- as.vector(vapply(split(dp / dr, factor(key, levels = keys)), stats::median, 0))
  hv <- n_e >= KL1E$min_edges & n_d >= KL1E$min_ds & s_dr2 > 0
  sk <- .kl1e_split_key(keys)
  out <- data.frame(level = sk$level, base_id = sk$base_id, n_edges = as.integer(n_e), n_datasets = as.integer(n_d), sum_dr2 = as.vector(s_dr2),
                    sum_abs_dr = as.vector(s_abs), max_ds_share = mx / as.vector(sw), n_ds_eff = as.vector(sw)^2 / as.vector(sw2), has_value = as.vector(hv),
                    R = ifelse(hv, s_dpdr / s_dr2, NA_real_), S = ifelse(hv, s_S / s_abs, NA_real_), NE = ifelse(hv, sqrt(s_NE / s_dr2), NA_real_),
                    ratio_median = rm, stringsAsFactors = FALSE)
  out$max_ds_share[!hv] <- NA_real_; out$n_ds_eff[!hv] <- NA_real_
  far_cols <- c("n_far_s", "far_bias_s", "far_rmse_s", "far_dbias_s", "n_far_r", "far_bias_r", "far_rmse_r", "far_dbias_r")
  for (cn in far_cols) out[[cn]] <- NA_real_
  if (!is.null(far)) {
    ok0 <- !duplicated(paste(key, far$key, sep = "\r\r"))
    for (v in c("s", "r")) {
      t <- if (v == "s") far$t_s else far$t_r; p <- if (v == "s") far$p_s else far$p_r
      use <- ok0 & is.finite(t) & is.finite(p) & (if (v == "r") !(far$is_ref %in% TRUE) else TRUE)
      if (!any(use)) next
      k <- key[use]; err <- p[use] - t[use]; tt <- t[use]
      cnt <- .kl1e_rs(rep(1, length(k)), k)
      kk <- names(cnt)
      nds <- tapply(ds[use], factor(k, levels = kk), function(x) length(unique(x)))
      se <- .kl1e_rs(err, k)[kk]; se2 <- .kl1e_rs(err^2, k)[kk]; sd1 <- .kl1e_rs(err * sign(tt), k)[kk]
      good <- cnt >= KL1E$min_far_states & as.vector(nds) >= KL1E$min_far_ds
      m <- match(keys, kk)
      out[[paste0("n_far_", v)]] <- ifelse(is.na(m), 0, as.vector(cnt)[m])
      out[[paste0("far_bias_", v)]] <- ifelse(!is.na(m) & good[m], as.vector(se / cnt)[m], NA_real_)
      out[[paste0("far_rmse_", v)]] <- ifelse(!is.na(m) & good[m], as.vector(sqrt(se2 / cnt))[m], NA_real_)
      out[[paste0("far_dbias_", v)]] <- ifelse(!is.na(m) & good[m], as.vector(sd1 / cnt)[m], NA_real_)
    }
  }
  out
}

# A pair of base tables on the same level x base cells: G = R_a - R_b, dS = S_a - S_b, Q = NE_a / NE_b (missing when NE_b = 0).
# Rows exist for every cell of either table; a value needs both members to have one (5.1: "same edges" for the pair supports; for
# `own` each member has its own edges and its own 20 edges / 3 data sets).
kl1e_pair_base <- function(ba, bb) {
  ka <- paste(ba$level, ba$base_id, sep = "\r"); kb <- paste(bb$level, bb$base_id, sep = "\r")
  keys <- unique(c(ka, kb)); ia <- match(keys, ka); ib <- match(keys, kb)
  pick <- function(b, i, col) b[[col]][i]
  sk <- .kl1e_split_key(keys)
  Ra <- pick(ba, ia, "R"); Rb <- pick(bb, ib, "R"); Sa <- pick(ba, ia, "S"); Sb <- pick(bb, ib, "S"); Na <- pick(ba, ia, "NE"); Nb <- pick(bb, ib, "NE")
  src <- ifelse(is.na(ia), "b", "a")
  col <- function(nm) ifelse(src == "a", pick(ba, ia, nm), pick(bb, ib, nm))
  data.frame(level = sk$level, base_id = sk$base_id, n_edges = as.integer(col("n_edges")), n_datasets = as.integer(col("n_datasets")),
             sum_dr2 = col("sum_dr2"), sum_abs_dr = col("sum_abs_dr"), max_ds_share = col("max_ds_share"), n_ds_eff = col("n_ds_eff"),
             has_value = !is.na(Ra) & !is.na(Rb), R_a = Ra, R_b = Rb, NE_a = Na, NE_b = Nb,
             G = ifelse(is.finite(Ra) & is.finite(Rb), Ra - Rb, NA_real_), dS = ifelse(is.finite(Sa) & is.finite(Sb), Sa - Sb, NA_real_),
             Q = ifelse(is.finite(Na) & is.finite(Nb) & Nb > 0, Na / Nb, NA_real_), stringsAsFactors = FALSE)
}

# One cell of 5.1 step 5: bases with a finite value; fewer than 10: status "insufficient", no median or interval.
kl1e_cell_value <- function(base_id, value, key) {
  f <- is.finite(value); nb <- sum(f)
  out <- list(n_base = nb, status = if (nb >= KL1E$min_base) "ok" else "insufficient", median = NA_real_, ci_low = NA_real_, ci_high = NA_real_,
              key = key, seed = km_seed(key))
  if (nb >= KL1E$min_base) {
    cl <- km_cell(base_id[f], value[f], key)
    out$median <- cl$median; out$ci_low <- cl$ci_low; out$ci_high <- cl$ci_high
  }
  out
}
.kl1e_med <- function(x) if (any(is.finite(x))) stats::median(x[is.finite(x)]) else NA_real_

# ---- Profile cells (sections 5.1 to 5.3, 7.5) ------------------------------------------------------------------------------

# The common-support members of a profile row (5.3): the start's KARST base variant, O-L1, O-L1b (with +B7b under B7b) and alfak-dev
# (common-dev) or alfak-main on table values (common-main); members with no planned fit in the cell are left out.
kl1e_members <- function(variant, support, planned) {
  b7 <- grepl("B7b", variant, fixed = TRUE)
  mem <- if (b7) c("B7b", "O-L1+B7b", "O-L1b+B7b") else c("default", "O-L1", "O-L1b")
  mem <- c(mem, if (support == "common-dev") "alfak-dev" else "alfak-main")
  mem[mem %in% planned]
}
kl1e_role <- function(group, arm, rs) if (group == "iso" && arm == "oracle" && rs == "lit1-3") "main" else "beside"
kl1e_primary <- function(stratum, level) stratum %in% KL1E$primary_strata && !grepl(".two", level, fixed = TRUE)

# Counts of the planned fits of (arm, variant) among data sets `ds_ids` (status ok / error / missing).
kl1e_status_counts <- function(DSV, arm, variant, ds_ids) {
  d <- DSV[DSV$arm == arm & DSV$variant == variant & DSV$dataset_id %in% ds_ids, , drop = FALSE]
  c(n_planned = nrow(d), n_ds_ok = sum(d$status == "ok"), n_ds_error = sum(d$status == "error"), n_ds_missing = sum(d$status == "missing"))
}

# The profile cells. EF: the large edges of the truth-valid data sets of one group (columns above); PV[[arm]][[variant]]: dp, ev,
# planned, ps, pr, per edge; DSV: dataset_id, arm, variant, status of every planned fit; DS: dataset_id, base_id, rate_id (the
# truth-valid data sets). Returns list(cells, base): cells as l1e_profile_cells.tsv, base as l1e_base.tsv rows of the profile table.
kl1e_profile <- function(EF, PV, DSV, DS, group, strata = KL1E$strata, rate_sets = names(KL1E$rate_sets), keep_base = TRUE) {
  LV <- stats::setNames(lapply(strata, function(s) kl1e_levels(EF, s)), strata)
  cells <- list(); bases <- list()
  for (arm in names(PV)) {
    pv <- PV[[arm]]
    for (rs in rate_sets) {
      if (!(arm %in% KL1E$arms_of_set[[rs]])) next
      inrs <- EF$rate_id %in% KL1E$rate_sets[[rs]]
      dsr <- DS[DS$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
      if (!nrow(dsr)) next
      nbp <- length(unique(dsr$base_id))
      planned <- names(pv)[vapply(names(pv), function(v) any(pv[[v]]$planned[inrs]), NA)]
      for (v in planned) {
        sc <- kl1e_status_counts(DSV, if (v == "alfak-main+rec") arm else arm, if (v == "alfak-main+rec") "alfak-main" else v, dsr$dataset_id)
        own <- inrs & pv[[v]]$ev & is.finite(pv[[v]]$dp)
        for (sup in KL1E$supports) {
          if (sup == "scorer") { m <- inrs & pv[[v]]$ev; dpv <- ifelse(is.finite(pv[[v]]$dp), pv[[v]]$dp, 0); psv <- ifelse(is.finite(pv[[v]]$ps), pv[[v]]$ps, 0); prv <- rep(NA_real_, length(m)) }
          else {
            m <- own; dpv <- pv[[v]]$dp; psv <- pv[[v]]$ps; prv <- pv[[v]]$pr
            if (sup != "own") for (mm in kl1e_members(v, sup, planned)) m <- m & pv[[mm]]$ev & is.finite(pv[[mm]]$dp)
          }
          if (!any(m)) next
          for (st in strata) {
            L <- LV[[st]]; L <- L[m[L$idx], , drop = FALSE]
            if (!nrow(L)) next
            i <- L$idx
            bv <- kl1e_base_values(EF$dr[i], dpv[i], EF$base_id[i], EF$ds[i], L$level,
                                   far = list(key = EF$far_key[i], t_s = EF$far_t_s[i], p_s = psv[i], t_r = EF$far_t_r[i], p_r = prv[i], is_ref = EF$far_is_ref[i]))
            for (lev in unique(bv$level)) {
              b <- bv[bv$level == lev, , drop = FALSE]
              role <- kl1e_role(group, arm, rs); prim <- kl1e_primary(st, lev)
              ne <- sum(b$n_edges)
              for (me in KL1E$measures) {
                key <- paste("d1|table|l1e|profile", group, arm, rs, v, sup, me, st, lev, sep = "|")
                cv <- kl1e_cell_value(b$base_id, b[[me]], key)
                cells[[length(cells) + 1L]] <- list(group = group, arm = arm, rate_set = rs, variant = v, support = sup, stratum = st, level = lev, measure = me,
                  role = role, primary = prim, n_planned = sc[["n_planned"]], n_ds_ok = sc[["n_ds_ok"]], n_ds_error = sc[["n_ds_error"]], n_ds_missing = sc[["n_ds_missing"]],
                  n_edges = ne, sum_dr2 = sum(b$sum_dr2), n_base_planned = nbp, n_base = cv$n_base, status = cv$status, median = cv$median, ci_low = cv$ci_low, ci_high = cv$ci_high,
                  share_R_above_1 = if (me == "R") { f <- is.finite(b$R); if (sum(f) >= KL1E$min_base) mean(b$R[f] > 1) else NA_real_ } else NA_real_,
                  max_ds_share_median = .kl1e_med(b$max_ds_share), n_ds_eff_median = .kl1e_med(b$n_ds_eff), key = cv$key, seed = cv$seed)
              }
              if (keep_base) bases[[length(bases) + 1L]] <- cbind(table = "profile", group = group, arm = arm, rate_set = rs, row = v, support = sup, edges = "all", stratum = st, b, stringsAsFactors = FALSE)
            }
          }
        }
      }
    }
  }
  list(cells = .kl1e_bind(cells), base = .kl1e_bind_df(bases))
}

# ---- Pair cells (sections 5.1, 5.3, 7.1 to 7.3) ----------------------------------------------------------------------------------

# The edge sets of 4 as logical vectors over the rows of EF (the release flags of the data set's record in its arm).
kl1e_edge_set <- function(EF, set) {
  f <- function(x) x %in% TRUE
  switch(set,
    all = rep(TRUE, nrow(EF)),
    `rel-O-L1` = f(EF$rel_OL1), `rel-O-L1b` = f(EF$rel_OL1b),
    `touched-O-L1` = f(EF$touched_OL1), `touched-O-L1b` = f(EF$touched_OL1b),
    `untouched-O-L1` = f(EF$untouched_OL1), `untouched-O-L1b` = f(EF$untouched_OL1b),
    `notrel-O-L1` = f(EF$touched_OL1) | f(EF$untouched_OL1), `notrel-O-L1b` = f(EF$touched_OL1b) | f(EF$untouched_OL1b),
    stop("unknown edge set ", set))
}

# The pair specifications of one cell (7.1 to 7.3): C1 default (and B7b = C3) against alfak; C2 O-L1b, O-L1 (and O-L1c, beside) against
# the start's base variant on their released edges and, beside, on touched / untouched / notrel edges. Only pairs whose two members are
# planned in the cell. `arm`: C2 rows exist only where the option records are (oracle, both).
kl1e_pair_specs <- function(planned, arm) {
  rows <- list()
  add <- function(family, a, b, support, edges) if (a %in% planned && b %in% planned) rows[[length(rows) + 1L]] <<- data.frame(family = family, a = a, b = b, support = support, edges = edges, stringsAsFactors = FALSE)
  for (start in c("plain", "B7b")) {
    base <- if (start == "plain") "default" else "B7b"; fam <- if (start == "plain") "C1" else "C3"
    for (b in c("alfak-dev", "alfak-main", "alfak-main+rec")) for (sup in c("pair", "scorer", "own")) add(fam, base, b, sup, "all")
    if (arm %in% c("oracle", "both")) {
      sfx <- if (start == "plain") "" else "+B7b"; fam2 <- if (start == "plain") "C2" else "C3"
      for (o in c("O-L1b", "O-L1")) {
        fm <- if (o == "O-L1b") "O-L1b" else "O-L1"
        for (es in c("rel", "untouched", "touched", "notrel")) add(fam2, paste0(o, sfx), base, "pair", paste0(es, "-", fm))
      }
      add(fam2, paste0("O-L1c", sfx), base, "pair", "rel-O-L1b")
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# The pair cells and base values. Same inputs as kl1e_profile plus `PV[[arm]][[variant]]` for every member.
kl1e_pairs <- function(EF, PV, DSV, DS, group, strata = KL1E$strata, rate_sets = names(KL1E$rate_sets), keep_base = TRUE) {
  LV <- stats::setNames(lapply(strata, function(s) kl1e_levels(EF, s)), strata)
  cells <- list(); bases <- list()
  for (arm in names(PV)) {
    pv <- PV[[arm]]
    for (rs in rate_sets) {
      if (!(arm %in% KL1E$arms_of_set[[rs]])) next
      inrs <- EF$rate_id %in% KL1E$rate_sets[[rs]]
      dsr <- DS[DS$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
      if (!nrow(dsr)) next
      nbp <- length(unique(dsr$base_id))
      planned <- names(pv)[vapply(names(pv), function(v) any(pv[[v]]$planned[inrs]), NA)]
      sp <- kl1e_pair_specs(planned, arm)
      if (is.null(sp)) next
      for (k in seq_len(nrow(sp))) {
        s <- sp[k, ]; A <- pv[[s$a]]; B <- pv[[s$b]]
        es <- kl1e_edge_set(EF, s$edges)
        evab <- inrs & A$ev & B$ev
        fin <- function(x) is.finite(x)
        if (s$support == "pair") { ma <- mb <- evab & es & fin(A$dp) & fin(B$dp); da <- A$dp; db <- B$dp }
        else if (s$support == "scorer") { ma <- mb <- evab & es; da <- ifelse(fin(A$dp), A$dp, 0); db <- ifelse(fin(B$dp), B$dp, 0) }
        else { ma <- evab & es & fin(A$dp); mb <- evab & es & fin(B$dp); da <- A$dp; db <- B$dp }
        role <- kl1e_role(group, arm, rs)
        ds_ok <- unique(EF$ds[evab]); nd_ok <- length(ds_ok)
        stA <- kl1e_status_counts(DSV, arm, if (s$a == "alfak-main+rec") "alfak-main" else s$a, dsr$dataset_id)
        stB <- kl1e_status_counts(DSV, arm, if (s$b == "alfak-main+rec") "alfak-main" else s$b, dsr$dataset_id)
        ds_evab <- length(unique(EF$ds[evab]))
        n_pl <- length(unique(DSV$dataset_id[DSV$arm == arm & DSV$variant == (if (s$a == "alfak-main+rec") "alfak-main" else s$a) & DSV$dataset_id %in% dsr$dataset_id]))
        for (st in strata) {
          L <- LV[[st]]; L <- L[inrs[L$idx], , drop = FALSE]
          if (!nrow(L)) next
          La <- L[ma[L$idx], , drop = FALSE]; Lb <- L[mb[L$idx], , drop = FALSE]
          ba <- if (nrow(La)) kl1e_base_values(EF$dr[La$idx], da[La$idx], EF$base_id[La$idx], EF$ds[La$idx], La$level) else kl1e_empty_base()
          bb <- if (nrow(Lb)) kl1e_base_values(EF$dr[Lb$idx], db[Lb$idx], EF$base_id[Lb$idx], EF$ds[Lb$idx], Lb$level) else kl1e_empty_base()
          pb <- kl1e_pair_base(ba, bb)
          lev_all <- unique(L$level)
          # edges of the level in the evaluable data sets of the pair and in the whole cell (support-free; the edge set applies)
          Le <- L[evab[L$idx] & es[L$idx], , drop = FALSE]; Lc <- L[es[L$idx], , drop = FALSE]
          n_lev_d <- tapply(rep(1, nrow(Le)), factor(Le$level, levels = lev_all), sum); n_lev_c <- tapply(rep(1, nrow(Lc)), factor(Lc$level, levels = lev_all), sum)
          for (lev in lev_all) {
            b <- pb[pb$level == lev, , drop = FALSE]
            nl <- n_lev_d[[lev]]; nc <- n_lev_c[[lev]]; nl <- if (is.na(nl)) 0L else as.integer(nl); nc <- if (is.na(nc)) 0L else as.integer(nc)
            ne <- if (s$support == "own") sum(b$n_edges) else sum(b$n_edges)
            for (me in c("G", "dS", "Q")) {
              key <- paste("d1|table|l1e|pair", group, arm, rs, s$a, s$b, s$support, s$edges, me, st, lev, sep = "|")
              cv <- kl1e_cell_value(b$base_id, b[[me]], key)
              cells[[length(cells) + 1L]] <- list(family = s$family, group = group, arm = arm, rate_set = rs, a = s$a, b = s$b, support = s$support, edges = s$edges,
                stratum = st, level = lev, measure = me, role = role, primary = kl1e_primary(st, lev) && s$edges %in% c("all", "rel-O-L1", "rel-O-L1b"),
                n_planned = n_pl, n_ds_ok = ds_evab, n_ds_error = stA[["n_ds_error"]] + stB[["n_ds_error"]], n_ds_missing = stA[["n_ds_missing"]] + stB[["n_ds_missing"]],
                n_edges = ne, sum_dr2 = sum(b$sum_dr2), n_base_planned = nbp, n_base = cv$n_base, status = cv$status, median = cv$median, ci_low = cv$ci_low, ci_high = cv$ci_high,
                max_ds_share_median = .kl1e_med(b$max_ds_share), n_ds_eff_median = .kl1e_med(b$n_ds_eff),
                n_edges_level = nl, n_edges_cell_level = nc, coverage = if (nl > 0) ne / nl else NA_real_,
                R_a_median = if (me == "G") .kl1e_med(b$R_a) else NA_real_, R_b_median = if (me == "G") .kl1e_med(b$R_b) else NA_real_,
                share_R_above_1_a = if (me == "G" && sum(is.finite(b$R_a)) >= KL1E$min_base) mean(b$R_a[is.finite(b$R_a)] > 1) else NA_real_,
                share_R_above_1_b = if (me == "G" && sum(is.finite(b$R_b)) >= KL1E$min_base) mean(b$R_b[is.finite(b$R_b)] > 1) else NA_real_,
                key = cv$key, seed = cv$seed)
            }
            if (keep_base && nrow(b)) bases[[length(bases) + 1L]] <- cbind(table = "pair", group = group, arm = arm, rate_set = rs, row = paste(s$a, s$b, sep = " vs "),
                                                                          support = s$support, edges = s$edges, stratum = st, b, stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  list(cells = .kl1e_bind(cells), base = .kl1e_bind_df(bases))
}

# ---- 7. Labels, headroom, outcome (all inequalities on unrounded values) -----------------------------------------------------------

# 7.1: C1 label from the G cell: insufficient; ahead (ci_low > 0); behind (ci_high < 0); tie.
kl1e_label_c1 <- function(status, ci_low, ci_high) ifelse(status != "ok", "insufficient", ifelse(ci_low > 0, "ahead", ifelse(ci_high < 0, "behind", "tie")))
# 7.2: C2 label, tried in this order: not released, insufficient, bottleneck, suppressed, trade-off, unclear.
kl1e_label_c2 <- function(n_cell, status_g, status_q, g_med, g_lo, q_med) {
  ifelse(n_cell == 0, "not released",
  ifelse(status_g != "ok" | status_q != "ok", "insufficient",
  ifelse(g_med < KL1E$g_bottleneck, "bottleneck",
  ifelse(g_med >= KL1E$g_suppressed & g_lo > 0, ifelse(q_med <= KL1E$q_limit, "suppressed", "trade-off"), "unclear"))))
}

# The label table (l1e_labels.tsv) from the pair cells: C1 / C3 against alfak-dev and alfak-main (table values) carry C1 labels, the
# released-edge rows of C2 / C3 carry C2 labels; everything else (alfak-main+rec, other supports, touched / untouched / notrel edges,
# O-L1c) is beside and has no label.
kl1e_labels <- function(pc) {
  keyf <- c("family", "group", "arm", "rate_set", "a", "b", "support", "edges", "stratum", "level")
  G <- pc[pc$measure == "G" & pc$support == "pair", , drop = FALSE]
  Q <- pc[pc$measure == "Q" & pc$support == "pair", , drop = FALSE]
  if (!nrow(G)) return(NULL)
  kk <- function(d) do.call(paste, c(d[keyf], sep = "\r"))
  Q <- Q[match(kk(G), kk(Q)), , drop = FALSE]
  is_alfak <- G$b %in% c("alfak-dev", "alfak-main", "alfak-main+rec")
  is_rel <- G$b %in% c("default", "B7b") & G$edges %in% c("rel-O-L1", "rel-O-L1b") & G$a %in% c("O-L1", "O-L1b", "O-L1+B7b", "O-L1b+B7b")
  lab <- rep(NA_character_, nrow(G))
  c1 <- is_alfak & G$b != "alfak-main+rec"
  lab[c1] <- kl1e_label_c1(G$status[c1], G$ci_low[c1], G$ci_high[c1])
  lab[is_rel] <- kl1e_label_c2(G$n_edges_cell_level[is_rel], G$status[is_rel], Q$status[is_rel], G$median[is_rel], G$ci_low[is_rel], Q$median[is_rel])
  keep <- c1 | is_rel | G$b == "alfak-main+rec"
  # the sub-label "through the start" (7.2, plain C2 rows): the same row under B7b is not insufficient and has median Q <= 1.00
  qb <- rep(NA_real_, nrow(G)); sub <- rep(NA_character_, nrow(G))
  for (i in which(is_rel & G$family == "C2")) {
    j <- which(G$family == "C3" & G$group == G$group[i] & G$arm == G$arm[i] & G$rate_set == G$rate_set[i] & G$a == paste0(G$a[i], "+B7b") & G$b == "B7b" &
               G$edges == G$edges[i] & G$stratum == G$stratum[i] & G$level == G$level[i])
    if (length(j) == 1L) {
      qb[i] <- Q$median[j]
      if (identical(lab[i], "trade-off") && !identical(lab[j], "insufficient") && !identical(lab[j], "not released") && is.finite(Q$median[j]) && Q$median[j] <= KL1E$q_limit) sub[i] <- "through the start"
    }
  }
  out <- data.frame(family = G$family, group = G$group, arm = G$arm, rate_set = G$rate_set, a = G$a, b = G$b, edges = G$edges, stratum = G$stratum, level = G$level,
                    role = G$role, decides_reading = G$role == "main" & G$primary & G$edges %in% c("all", "rel-O-L1", "rel-O-L1b") & G$b != "alfak-main+rec",
                    G_median = G$median, G_ci_low = G$ci_low, G_ci_high = G$ci_high, Q_median = Q$median,
                    R_a_median = G$R_a_median, R_b_median = G$R_b_median, share_R_above_1_a = G$share_R_above_1_a, share_R_above_1_b = G$share_R_above_1_b,
                    n_base_G = G$n_base, n_base_Q = Q$n_base, label = lab, sublabel = sub, Q_median_B7b = qb,
                    low_coverage = ifelse(is_alfak, is.finite(G$coverage) & G$coverage < KL1E$low_coverage, NA), rule_version = KL1E$rule_version, stringsAsFactors = FALSE)
  out[keep, , drop = FALSE]
}

# 7.4 Headroom of the primary tables (stratum info and type), per released family and start, in one cell (main reading).
kl1e_headroom <- function(EF, labels, pair_cells, group, arm = "oracle", rate_set = "lit1-3") {
  inrs <- EF$rate_id %in% KL1E$rate_sets[[rate_set]]
  rows <- list()
  for (st in KL1E$primary_strata) {
    L <- kl1e_levels(EF, st); L <- L[inrs[L$idx] & !grepl(".two", L$level, fixed = TRUE), , drop = FALSE]
    n_lev <- tapply(rep(1, nrow(L)), L$level, sum); w_lev <- tapply(EF$dr[L$idx]^2, L$level, sum)
    n_all <- sum(inrs); w_all <- sum(EF$dr[inrs]^2)
    for (start in c("plain", "B7b")) for (fam in c("O-L1b", "O-L1")) {
      a <- if (start == "plain") fam else paste0(fam, "+B7b"); b <- if (start == "plain") "default" else "B7b"
      lb <- labels[labels$group == group & labels$arm == arm & labels$rate_set == rate_set & labels$a == a & labels$b == b & labels$stratum == st &
                   labels$edges == paste0("rel-", fam) & !is.na(labels$label), , drop = FALSE]
      sup <- lb$level[lb$label == "suppressed"]; sup <- sup[!grepl(".two", sup, fixed = TRUE)]
      pcg <- pair_cells[pair_cells$measure == "G" & pair_cells$support == "pair" & pair_cells$group == group & pair_cells$arm == arm & pair_cells$rate_set == rate_set &
                        pair_cells$a == a & pair_cells$b == b & pair_cells$stratum == st & pair_cells$edges == paste0("rel-", fam) & pair_cells$level %in% sup, , drop = FALSE]
      rows[[length(rows) + 1L]] <- data.frame(group = group, arm = arm, rate_set = rate_set, start = start, family = fam, stratum = st, n_all = n_all, w_all = w_all,
        share_n_upper = sum(n_lev[sup], na.rm = TRUE) / n_all, share_w_upper = sum(w_lev[sup], na.rm = TRUE) / w_all,
        share_n_lower = sum(pcg$n_edges) / n_all, share_w_lower = sum(pcg$sum_dr2) / w_all, levels_suppressed = paste(sup, collapse = ","), stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, rows)
}

# 7.6 The outcome table of plan 6.3, exact. Reads the primary tables of the main reading only (iso, oracle, lit1-3): the levels
# 0, 1, 2-4, 5-19, 20+ of `info` and T1 to T5 of `type`; C2 labels of the plain start; either family gives a level's label.
# A level with no label row has no released edge: "not released". Row 4 (C1 plain start: alfak-dev, or alfak-main on table values).
kl1e_outcome <- function(labels) {
  grid <- rbind(data.frame(stratum = "info", level = KL1E$info_levels, stringsAsFactors = FALSE), data.frame(stratum = "type", level = KL1E$type_levels, stringsAsFactors = FALSE))
  lb <- labels[labels$group == "iso" & labels$arm == "oracle" & labels$rate_set == "lit1-3", , drop = FALSE]
  get <- function(fam, st, lev) {
    r <- lb[lb$family == "C2" & lb$a == fam & lb$b == "default" & lb$edges == paste0("rel-", fam) & lb$stratum == st & lb$level == lev, , drop = FALSE]
    if (nrow(r) == 1L) list(label = r$label, sub = r$sublabel) else list(label = "not released", sub = NA_character_)
  }
  det <- do.call(rbind, lapply(c("O-L1b", "O-L1"), function(fam) do.call(rbind, lapply(seq_len(nrow(grid)), function(i) {
    g <- get(fam, grid$stratum[i], grid$level[i])
    data.frame(family = fam, stratum = grid$stratum[i], level = grid$level[i], label = g$label, sublabel = g$sub, stringsAsFactors = FALSE)
  }))))
  isl <- function(d, l) d$label == l
  row1 <- any(isl(det, "suppressed") & ((det$stratum == "info" & det$level %in% c("5-19", "20+")) | (det$stratum == "type" & det$level %in% c("T1", "T2"))))
  act <- det[!(det$label %in% c("insufficient", "not released")), , drop = FALSE]
  row2 <- nrow(act) >= 1L && all(act$label == "trade-off" & act$sublabel %in% "through the start")
  rel <- det[det$label != "not released", , drop = FALSE]
  row3 <- nrow(rel) >= 1L && all(rel$label %in% c("bottleneck", "insufficient"))
  outcome <- if (row1) "row1" else if (row2) "row2" else if (row3) "row3" else "other"
  c1 <- lb[lb$family == "C1" & lb$a == "default" & lb$b %in% c("alfak-dev", "alfak-main") & lb$edges == "all" &
           ((lb$stratum == "info" & lb$level %in% KL1E$info_levels) | (lb$stratum == "type" & lb$level %in% KL1E$type_levels)), , drop = FALSE]
  behind <- c1[c1$label %in% "behind", , drop = FALSE]
  list(outcome = outcome, row4 = nrow(behind) > 0L, behind = paste(paste(behind$b, behind$stratum, behind$level, sep = ":"), collapse = ","),
       trade_off = paste(paste(det$family, det$stratum, det$level, ifelse(is.na(det$sublabel), "", " (through the start)"), sep = ":")[det$label == "trade-off"], collapse = ","),
       not_released = paste(paste(det$family, det$stratum, det$level, sep = ":")[det$label == "not released"], collapse = ","),
       detail = det)
}

# ---- 6.1 Per-data-set cells -----------------------------------------------------------------------------------------------------

KL1E$perds_pairs <- rbind(
  data.frame(a = c("O-L1b", "O-L1", "O-L1c", "O-L1b+B7b", "O-L1+B7b", "O-L1c+B7b"), b = c("default", "default", "default", "B7b", "B7b", "B7b"), stringsAsFactors = FALSE))

# DSM: dataset_id, base_id, rate_id, truth_valid, arm, variant, status and the D1 measures (+ scale_residual). DSV/DS as above.
kl1e_perds <- function(DSM, DSV, DS, group) {
  rows <- list()
  for (arm in unique(DSM$arm)) for (rs in names(KL1E$rate_sets)) {
    if (!(arm %in% KL1E$arms_of_set[[rs]])) next
    dsr <- DS[DS$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
    if (!nrow(dsr)) next
    d <- DSM[DSM$arm == arm & DSM$rate_id %in% KL1E$rate_sets[[rs]] & DSM$truth_valid %in% TRUE & DSM$status == "ok", , drop = FALSE]
    for (v in unique(d$variant)) for (me in KL1E$d1_measures) {
      x <- d[d$variant == v, , drop = FALSE]
      key <- paste("d1|table|l1e|perds", group, arm, rs, v, me, sep = "|")
      cl <- km_cell(x$base_id, x[[me]], key)
      rows[[length(rows) + 1L]] <- data.frame(group = group, arm = arm, rate_set = rs, a = v, b = "", measure = me, n_planned = sum(DSV$arm == arm & DSV$variant == v & DSV$dataset_id %in% dsr$dataset_id),
        n_datasets = sum(is.finite(x[[me]])), n_base = cl$n_base, median = cl$median, ci_low = cl$ci_low, ci_high = cl$ci_high, few = cl$few, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
    }
    pr <- KL1E$perds_pairs
    for (k in seq_len(nrow(pr))) {
      a <- pr$a[k]; b <- pr$b[k]
      pl <- dsr[dsr$dataset_id %in% DSV$dataset_id[DSV$arm == arm & DSV$variant == a], c("dataset_id", "base_id"), drop = FALSE]
      if (!nrow(pl)) next
      st <- d[d$variant %in% c(a, b), , drop = FALSE]
      for (me in c("r_large_all", "r_large_obs", "r_large_unobs", "rmse_d0", "scale_residual")) {
        if (!(me %in% names(st))) next
        pp <- km_pair(st, a, b, me, if (me == "r_large_all" || me == "r_large_obs" || me == "r_large_unobs") "difference" else "rmse_gain", planned = pl)
        val <- if (me %in% c("rmse_d0", "scale_residual")) ifelse(pp$evaluable, pp$value_a / pp$value_b, NA_real_) else ifelse(pp$evaluable, pp$paired, NA_real_)
        nm <- if (me == "scale_residual") "scale_residual_ratio" else me
        key <- if (me == "scale_residual") paste("d1|table|l1e|scale", group, arm, rs, a, b, "residual", sep = "|") else paste("d1|table|l1e|perds", group, arm, rs, a, b, me, sep = "|")
        cl <- km_cell(pp$base_id, val, key)
        rows[[length(rows) + 1L]] <- data.frame(group = group, arm = arm, rate_set = rs, a = a, b = b, measure = nm, n_planned = nrow(pl), n_datasets = sum(is.finite(val)),
          n_base = cl$n_base, median = cl$median, ci_low = cl$ci_low, ci_high = cl$ci_high, few = cl$few, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# 6.2 The scale table: quantiles (type 7) of dosage, curvature, residual over the fits that hold the scale; `interaction` must be constant.
kl1e_scale_table <- function(DSM, group) {
  d <- DSM[DSM$status == "ok" & DSM$truth_valid %in% TRUE, , drop = FALSE]
  held <- d$scale_held %in% TRUE
  if (any(held) && any(is.finite(d$scale_interaction))) {
    ia <- d$scale_interaction[held & is.finite(d$scale_interaction)]
    if (length(ia) && diff(range(ia)) > 1e-9 * max(abs(ia), 1e-300)) kl1e_defect("the interaction scale is not constant over the fits that hold it")
  }
  rows <- list()
  add <- function(x, arm, rs, v, subset) for (sc in c("dosage", "curvature", "residual")) {
    val <- x[[paste0("scale_", sc)]]; hv <- x$scale_held %in% TRUE & is.finite(val)
    q <- if (any(hv)) stats::quantile(val[hv], c(0, 0.05, 0.25, 0.5, 0.75, 0.95, 1), type = 7, names = FALSE) else rep(NA_real_, 7)
    rows[[length(rows) + 1L]] <<- data.frame(group = group, arm = arm, rate_set = rs, variant = v, scale = sc, n_fits = nrow(x), n_held = sum(hv),
      min = q[1], q05 = q[2], q25 = q[3], q50 = q[4], q75 = q[5], q95 = q[6], max = q[7], subset = subset, stringsAsFactors = FALSE)
  }
  for (arm in unique(d$arm)) for (rs in names(KL1E$rate_sets)) {
    if (!(arm %in% KL1E$arms_of_set[[rs]])) next
    x0 <- d[d$arm == arm & d$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
    for (v in unique(x0$variant)) add(x0[x0$variant == v, , drop = FALSE], arm, rs, v, "all")
    if (any(x0$variant == "default") && !any(x0$scale_held[x0$variant == "default"] %in% TRUE)) {
      na <- x0[x0$acts_all_false %in% TRUE & x0$variant != "default", , drop = FALSE]
      if (nrow(na)) add(na, arm, rs, "default (oracle build, not acting)", "oracle fits whose options all read acts = FALSE (a selected subset)")
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- 5.2 (f) Share of edges with a prediction, split by source ----------------------------------------------------------------------

kl1e_support <- function(EF, PV, DSV, DS, group, strata = c("all", "info", "type")) {
  LV <- stats::setNames(lapply(strata, function(s) kl1e_levels(EF, s)), strata)
  rows <- list()
  for (arm in names(PV)) for (rs in names(KL1E$rate_sets)) {
    if (!(arm %in% KL1E$arms_of_set[[rs]])) next
    inrs <- EF$rate_id %in% KL1E$rate_sets[[rs]]; dsr <- DS[DS$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
    if (!nrow(dsr)) next
    for (v in names(PV[[arm]])) {
      p <- PV[[arm]][[v]]
      if (!any(p$planned & inrs)) next
      sc <- kl1e_status_counts(DSV, arm, if (v == "alfak-main+rec") "alfak-main" else v, dsr$dataset_id)
      use <- inrs & p$ev
      for (st in strata) {
        L <- LV[[st]]; L <- L[use[L$idx], , drop = FALSE]
        for (lev in unique(L$level)) {
          i <- L$idx[L$level == lev]
          fin <- is.finite(p$dp[i])
          bb <- tapply(fin, EF$base_id[i], mean)
          src <- p$srcf[i]
          rows[[length(rows) + 1L]] <- data.frame(group = group, arm = arm, rate_set = rs, variant = v, stratum = st, level = lev, n_edges = length(i), n_pred = sum(fin),
            share_pred = mean(fin), share_pred_base_median = stats::median(bb), share_pred_base_min = min(bb),
            n_src_table = if (is.null(src) || all(is.na(src))) NA_integer_ else sum(src %in% "table"), n_src_kriging = if (is.null(src) || all(is.na(src))) NA_integer_ else sum(src %in% "kriging"),
            n_src_reconstructed = if (is.null(src) || all(is.na(src))) NA_integer_ else sum(src %in% "kriging_reconstructed"),
            n_src_none = if (is.null(src) || all(is.na(src))) NA_integer_ else sum(is.na(src)),
            share_fit_ok = if (sc[["n_planned"]] > 0) sc[["n_ds_ok"]] / sc[["n_planned"]] else NA_real_, stringsAsFactors = FALSE)
        }
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- 8 Counts and the selection table --------------------------------------------------------------------------------------------

# Compositions of the large edges (the counts of section 10). EF as above plus the release flags and `wide_not_node` / flags.
kl1e_counts <- function(EF, DS, group, PV = NULL) {
  rows <- list()
  comp <- function(arm, rs, table, l1, l2, i) {
    if (!length(i)) return(NULL)
    rows[[length(rows) + 1L]] <<- data.frame(group = group, arm = arm, rate_set = rs, table = table, level_1 = l1, level_2 = l2, n_edges = NA_integer_, n_large = length(i),
      sum_dr2 = sum(EF$dr[i]^2), n_datasets = length(unique(EF$ds[i])), n_base = length(unique(EF$base_id[i])), stringsAsFactors = FALSE)
  }
  rel <- function(f, t, u) ifelse(f %in% TRUE, "released", ifelse(t %in% TRUE, "touched", ifelse(u %in% TRUE, "untouched", NA_character_)))
  EF$rc_OL1 <- rel(EF$rel_OL1, EF$touched_OL1, EF$untouched_OL1); EF$rc_OL1b <- rel(EF$rel_OL1b, EF$touched_OL1b, EF$untouched_OL1b)
  for (rs in names(KL1E$rate_sets)) {
    inrs <- EF$rate_id %in% KL1E$rate_sets[[rs]]
    if (!any(inrs)) next
    for (arm in KL1E$arms_of_set[[rs]]) {
      cb <- function(table, a, b) {
        i <- which(inrs & !is.na(a) & !is.na(b)); g <- split(i, paste(a[i], b[i], sep = "\r"))
        for (k in names(g)) { p <- strsplit(k, "\r", fixed = TRUE)[[1L]]; comp(arm, rs, table, p[1L], p[2L], g[[k]]) }
      }
      cb("info_by_type", EF$info_class, EF$edge_type); cb("seen_by_direction", EF$seen, EF$direction)
      for (st in KL1E$strata[-1L]) {
        L <- kl1e_levels(EF, st); L <- L[inrs[L$idx], , drop = FALSE]
        for (nm in c("partner", "dom_status", "two_odd")) {
          o <- as.character(EF[[nm]])[L$idx]; i <- which(!is.na(o)); g <- split(L$idx[i], paste(L$level[i], o[i], sep = "\r"))
          for (k in names(g)) { p <- strsplit(k, "\r", fixed = TRUE)[[1L]]; if (length(p) == 2L) comp(arm, rs, paste0(st, "_by_", nm), p[1L], p[2L], g[[k]]) }
        }
      }
      if (arm != "default") {
        cb("release_OL1_by_info", EF$rc_OL1, EF$info_class); cb("release_OL1b_by_info", EF$rc_OL1b, EF$info_class)
        cb("release_OL1_by_type", EF$rc_OL1, EF$edge_type); cb("release_OL1b_by_type", EF$rc_OL1b, EF$edge_type)
        cb("release_OL1_by_far_is_stepfar", EF$rc_OL1, as.character(EF$far_is_stepfar)); cb("release_OL1b_by_far_is_stepfar", EF$rc_OL1b, as.character(EF$far_is_stepfar))
      }
      cb("edge_type_by_edge_type_node", EF$edge_type, EF$edge_type_node)
      comp(arm, rs, "flag", "far_is_ref", "TRUE", which(inrs & EF$far_is_ref %in% TRUE)); comp(arm, rs, "flag", "far_tie_no_ref", "TRUE", which(inrs & EF$far_tie_no_ref %in% TRUE))
      if (!is.null(PV) && !is.null(PV[[arm]])) {
        pv <- PV[[arm]]; pl <- names(pv)
        for (sup in c("own", "common-dev", "common-main", "scorer")) {
          v <- if ("default" %in% pl) "default" else pl[1L]
          m <- inrs & pv[[v]]$ev; if (sup %in% c("own", "common-dev", "common-main")) m <- m & is.finite(pv[[v]]$dp)
          if (sup != "own" && sup != "scorer") for (mm in kl1e_members(v, sup, pl)) m <- m & pv[[mm]]$ev & is.finite(pv[[mm]]$dp)
          cb2 <- function(tab, a) { for (lev in unique(a[m])) if (!is.na(lev)) comp(arm, rs, tab, sup, lev, which(m & a %in% lev)) }
          cb2("support_by_info", EF$info_class); cb2("support_by_type", EF$edge_type)
        }
      }
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# Selection of the far ends (section 10 item 1): the distinct far-end states of the large edges by class and seen pattern; the
# prior-free estimate for far ends seen at both time points. `EC`: the per-data-set edge counts (dataset_id, rate_id, truth_valid,
# info_class, seen, n_edges, n_large, n_partner).
kl1e_selection <- function(EF, EC, group) {
  rows <- list()
  for (rs in names(KL1E$rate_sets)) {
    inrs <- EF$rate_id %in% KL1E$rate_sets[[rs]]
    ec <- EC[EC$rate_id %in% KL1E$rate_sets[[rs]], , drop = FALSE]
    for (ic in KL1E$info_levels) for (sn in KL1E$seen_levels) {
      i <- which(inrs & EF$info_class == ic & EF$seen == sn)
      if (!length(i)) next
      u <- i[!duplicated(EF$far_key[i])]
      t <- EF$far_t_r[u]; tf <- is.finite(t)
      e <- ec[ec$info_class == ic & ec$seen == sn, , drop = FALSE]
      g <- EF$far_ghat[u]; gf <- is.finite(g) & tf; err <- g[gf] - t[gf]
      for (arm in KL1E$arms_of_set[[rs]])
        rows[[length(rows) + 1L]] <- data.frame(group = group, arm = arm, rate_set = rs, info_class = ic, seen = sn, n_states = length(u),
          mean_t_r = if (any(tf)) mean(t[tf]) else NA_real_, median_t_r = if (any(tf)) stats::median(t[tf]) else NA_real_, share_up = if (any(tf)) mean(t[tf] > 0) else NA_real_,
          share_large_of_edges = if (sum(e$n_edges) > 0) sum(e$n_large) / sum(e$n_edges) else NA_real_,
          n_ghat = if (sn == "both") sum(gf) else NA_integer_, ghat_err_mean = if (sn == "both" && any(gf)) mean(err) else NA_real_,
          ghat_err_median = if (sn == "both" && any(gf)) stats::median(err) else NA_real_, ghat_err_share_pos = if (sn == "both" && any(gf)) mean(err > 0) else NA_real_,
          ghat_slope = if (sn == "both" && any(gf)) sum(g[gf] * t[gf]) / sum(t[gf]^2) else NA_real_, stringsAsFactors = FALSE)
    }
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# ---- 9 Reproduction targets (cells of iso, lit1-3, oracle arm) ------------------------------------------------------------------------

KL1E$targets <- data.frame(
  target = paste0("P", 1:9), a = c("O-L1b", "O-L1b", "O-L1c", "O-L1c", "O-L1", "O-L1", "O-L1", "O-L1b+B7b", "O-L1c+B7b"),
  b = c("default", "default", "default", "default", "default", "default", "default", "B7b", "B7b"),
  measure = c("r_large_all", "rmse_d0", "r_large_all", "rmse_d0", "r_large_all", "r_large_obs", "r_large_unobs", "r_large_all", "r_large_all"),
  expected = c(0.125881, 1.294625, 0.023362, 0.999997, 0.145, -0.196, 0.183, 0.049275, 0.000000),
  pairs = c(527L, 528L, 527L, 528L, NA, NA, NA, 527L, 527L), planned = c(NA, NA, 540L, 540L, NA, NA, NA, NA, 540L), bases = c(23L, 23L, 23L, 23L, NA, NA, NA, 23L, 23L),
  tol = c(5e-7, 5e-7, 5e-7, 5e-7, 5e-4, 5e-4, 5e-4, 5e-7, 5e-7),
  source = c("REP_OL1c l.29 (value); REP_2b_Ver2 l.181 (counts)", "REP_OL1c l.31 (value); REP_2b_Ver2 l.190 (counts)", "REP_OL1c l.29", "REP_OL1c l.31",
             "REP_2b_Ver2 l.181", "REP_2b_Ver2 l.184", "REP_2b_Ver2 l.187", "REP_OL1c l.30 (value); REP_2b_Ver2 l.222 (counts)", "REP_OL1c l.30"), stringsAsFactors = FALSE)

# The target table (l1e_repro.tsv, cell part) from the per-data-set cells; `pass` is FALSE on any difference. Other groups: not applicable.
kl1e_repro_targets <- function(perds, group, targets = KL1E$targets) {
  tg <- targets; out <- list()
  for (i in seq_len(nrow(tg))) {
    t <- tg[i, ]
    c1 <- perds[perds$group == "iso" & perds$arm == "oracle" & perds$rate_set == "lit1-3" & perds$a == t$a & perds$b == t$b & perds$measure == t$measure, , drop = FALSE]
    na_group <- !identical(group, "iso")
    got <- if (nrow(c1) == 1L) c1$median else NA_real_
    np <- if (nrow(c1) == 1L) c1$n_datasets else NA_integer_; nb <- if (nrow(c1) == 1L) c1$n_base else NA_integer_; npl <- if (nrow(c1) == 1L) c1$n_planned else NA_integer_
    ok <- is.finite(got) && abs(got - t$expected) <= t$tol && (is.na(t$pairs) || identical(as.integer(np), t$pairs)) && (is.na(t$bases) || identical(as.integer(nb), t$bases)) &&
          (is.na(t$planned) || identical(as.integer(npl), t$planned))
    out[[i]] <- data.frame(target = t$target, source = t$source, expected = t$expected, computed = if (na_group) NA_real_ else got, tolerance = t$tol,
      n_expected = paste0(if (is.na(t$pairs)) "not given" else t$pairs, if (!is.na(t$planned)) paste0(" of ", t$planned) else "", " / ", if (is.na(t$bases)) "not given" else t$bases),
      n_computed = if (na_group) "not applicable (group)" else paste0(np, " of ", npl, " / ", nb), pass = if (na_group) NA else ok, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# ---- Planned rows (section 2) ----------------------------------------------------------------------------------------------------

.kl1e_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL
.kl1e_ids <- c("dataset_id", "row_id", "method", "arm", "variant", "rate_id", "condition_id", "base_seed", "generator", "design_id", "set", "split", "population_id", "cutoff_day", "n_tp")

# The planned rows of the cell grid from the fit task tables (development rows: baseline, D4, O-L1b). Variants: KARST by `variant`,
# alfak by `method` (the baseline's alfak rows have variant "default"); O-L1c and O-L1c+B7b are logical variants made from the O-L1b
# and O-L1b+B7b rows of iso data sets (section 2). A reader of view v takes the rows with arm == v or arm == "both"; lit data sets
# have the views oracle and default, r1 data sets the view "both". Returns list(plan, ds): `plan` one row per (data set, view, variant).
kl1e_plan <- function(tabs, groups = KL1E$groups) {
  x <- do.call(rbind, lapply(tabs, function(t) { miss <- setdiff(.kl1e_ids, names(t)); if (length(miss)) stop("a fit task table lacks: ", paste(miss, collapse = ", "), call. = FALSE); t[t$kind == "fit", .kl1e_ids, drop = FALSE] }))
  x <- x[x$n_tp == 2L & x$rate_id %in% c("lit1", "lit2", "lit3", "r1") & km_group_of(x$condition_id) %in% groups, , drop = FALSE]
  x$vname <- ifelse(x$method %in% c("alfak-dev", "alfak-main"), x$method, x$variant)
  x <- x[x$vname %in% KL1E$variants & !duplicated(x$row_id), , drop = FALSE]
  x$logical <- FALSE
  l <- x[x$vname %in% c("O-L1b", "O-L1b+B7b") & km_group_of(x$condition_id) == "iso", , drop = FALSE]
  if (nrow(l)) {
    l$vname <- sub("O-L1b", "O-L1c", l$vname, fixed = TRUE); l$variant <- l$vname
    l$row_id <- kn_run2_fit_id(l$dataset_id, "karst", l$arm, l$vname); l$logical <- TRUE
    x <- rbind(x, l)
  }
  ds <- x[!duplicated(x$dataset_id), c("dataset_id", "base_seed", "condition_id", "rate_id", "generator", "design_id", "set", "split", "population_id", "cutoff_day"), drop = FALSE]
  ds$group <- km_group_of(ds$condition_id)
  plan <- do.call(rbind, lapply(c("oracle", "default", "both"), function(v) {
    y <- x[kn_run2_in_arm(x$arm, v) & ((v == "both") == (x$rate_id == "r1")), , drop = FALSE]
    if (!nrow(y)) return(NULL)
    data.frame(dataset_id = y$dataset_id, view = v, variant = y$vname, row_id = y$row_id, method = y$method, rate_id = y$rate_id, logical = y$logical, stringsAsFactors = FALSE)
  }))
  if (is.null(plan)) stop("no planned row in the fit task tables", call. = FALSE)
  d <- duplicated(paste(plan$dataset_id, plan$view, plan$variant))
  if (any(d)) kl1e_defect(sprintf("two planned rows for %s, view %s, variant %s", plan$dataset_id[d][1L], plan$view[d][1L], plan$variant[d][1L]))
  ds <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]; rownames(ds) <- NULL
  plan <- plan[order(plan$dataset_id, plan$view, plan$variant, method = "radix"), , drop = FALSE]; rownames(plan) <- NULL
  list(plan = plan, ds = ds)
}

# U1: dt = cutoff_day - t0 of the data set's guarded design row, asserted in {11, 26, 70}.
kl1e_dt <- function(design_row) {
  dt <- as.numeric(design_row$cutoff_day) - as.numeric(design_row$t0)
  if (length(dt) != 1L || !is.finite(dt) || !(dt %in% KL1E$dts)) kl1e_defect(sprintf("%s: dt = cutoff_day - t0 = %s is not one of 11, 26, 70", design_row$dataset_id, format(dt)))
  dt
}

# ---- One data set (sections 3, 4, 6, 9) ---------------------------------------------------------------------------------------------

.kl1e_order <- c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b", "O-L1c", "O-L1c+B7b")
.kl1e_status <- function(r) {
  if (is.null(r)) return("missing")
  ex <- .kl1e_get(r, "extra")
  if (identical(r[["status", exact = TRUE]], "ok") && !is.null(r[["prediction", exact = TRUE]]) && !isTRUE(.kl1e_get(ex, "not_defined"))) "ok" else "error"
}
.kl1e_acts_vec <- function(r) { a <- .kl1e_get(.kl1e_get(.kl1e_get(r, "extra"), "oracle"), "acts"); if (is.null(a)) logical(0) else a }

# `row`: one row of kl1e_plan()$ds (+ design row via `dt`); `plan_rows`: plan rows of the data set; `fits`: list keyed by row_id
# holding the fit record (NULL when no completed record exists); `stored`: list keyed by row_id of the stored measures (a one-row data
# frame with rmse_d0, r_large_all, r_large_obs, r_large_unobs) or NULL. Stops (class kl1e_defect) on any identity or record defect;
# returns a list with the large-edge table, the predictions by (view, variant), the per-fit rows, the edge counts and the checks.
kl1e_dataset <- function(row, truth, fits, dt, plan_rows, stored = list()) {
  id <- row$dataset_id
  chk <- function(cond, msg) if (!isTRUE(cond)) kl1e_defect(sprintf("%s: %s", id, msg))
  chk(identical(truth$dataset_id, id), "the truth object holds another data set")
  views <- unique(plan_rows$view)
  rid <- function(view, v) { r <- plan_rows$row_id[plan_rows$view == view & plan_rows$variant == v]; if (length(r) == 1L) r else NA_character_ }
  rec <- function(view, v) { i <- rid(view, v); if (is.na(i)) NULL else fits[[i]] }
  # domain, n_major, reference: from the KARST records with status ok (identical in every one found; the reference of every oracle record)
  dom <- NULL; n_major <- NA_integer_; od_all <- list(); n_dom <- 0L
  for (v in .kl1e_order) for (w in views) {
    r <- rec(w, v)
    if (is.null(r) || .kl1e_status(r) != "ok") next
    d <- as.character(unlist(.kl1e_get(r, "domain")))
    if (length(d)) { if (is.null(dom)) dom <- d else chk(identical(dom, d), sprintf("the domain of %s differs from the first record's domain", r$fit_id)); n_dom <- n_dom + 1L }
    od <- .kl1e_get(.kl1e_get(.kl1e_get(r, "extra"), "oracle"), "domain")
    if (!is.null(od)) { od_all[[length(od_all) + 1L]] <- od; if (is.na(n_major) && length(od[["n_major", exact = TRUE]])) n_major <- as.integer(od[["n_major"]]) }
  }
  E <- kl1e_edges(truth, dt, dom, n_major, row$condition_id)
  ed <- E$edges; r_lab <- E$ref$ref
  for (od in od_all) chk(is.na(r_lab) || identical(as.character(od[["reference", exact = TRUE]]), r_lab), "the reference of an oracle record differs from the recomputed reference (3.2)")
  kl1e_check_far(ed, E$ref, E$majors, id)
  th <- .kl1e_get(truth$summary, "theta")
  chk(is.null(th) || (is.na(th) && is.na(E$theta)) || (is.finite(E$theta) && abs(E$theta - th) <= 1e-12 * max(1, abs(th))), "theta of km_edge_truth differs from the truth summary")
  L <- which(ed$large); el <- ed[L, , drop = FALSE]
  sr <- E$scorer; nodes <- truth$nodes; lab <- as.character(nodes$karyotype)
  # ---- releases (section 4), read in the data set's arm view (oracle, or both at r1) ----
  av <- if ("both" %in% views) "both" else "oracle"
  wide_of <- function(v, fam) {   # list(wide, group, notes) for a physical option record, NULL when no record
    r <- rec(av, v); if (is.null(r) || .kl1e_status(r) != "ok") return(NULL)
    blk <- .kl1e_get(.kl1e_get(.kl1e_get(r, "extra"), "oracle"), fam); if (is.null(blk)) return(NULL)
    od <- .kl1e_get(.kl1e_get(.kl1e_get(r, "extra"), "oracle"), "domain")
    plain <- if (grepl("+B7b", v, fixed = TRUE)) rec(av, sub("+B7b", "", v, fixed = TRUE)) else NULL
    ow <- if (!is.null(plain) && .kl1e_status(plain) == "ok") as.character(unlist(.kl1e_get(.kl1e_get(.kl1e_get(.kl1e_get(plain, "extra"), "oracle"), fam), "wide"))) else NULL
    c0 <- kl1e_check_block(fam, blk, od, E$majors, nodes, dom, r_lab, E$theta, paste0(id, " ", r$fit_id), other_wide = ow)
    c0
  }
  rel <- list(); wnn <- c(`O-L1` = NA, `O-L1b` = NA, `O-L1c` = NA); acts_f <- c(`O-L1` = NA, `O-L1b` = NA, `O-L1c` = NA); fg <- NA_character_
  w1 <- wide_of("O-L1", "O-L1"); w1b <- wide_of("O-L1b", "O-L1b")
  w1x <- wide_of("O-L1+B7b", "O-L1"); w1bx <- wide_of("O-L1b+B7b", "O-L1b")      # +B7b crosses: same wide as the plain record, checked (F3: they also stand in for a plain record that is missing or in error)
  used_cross <- (is.null(w1) && !is.null(w1x)) || (is.null(w1b) && !is.null(w1bx))
  ol1c_wide <- NULL; ol1c_src <- NULL
  if (!is.null(w1b)) {
    b <- .kl1e_get(.kl1e_get(.kl1e_get(rec(av, "O-L1b"), "extra"), "oracle"), "O-L1b")
    fg <- kl1e_ol1c_group(b)
    if (any(plan_rows$variant == "O-L1c")) {
      if (fg == "A") ol1c_wide <- w1b$wide else if (fg == "B") ol1c_wide <- character(0)
      else {
        rc <- rec(av, "O-L1c")
        if (!is.null(rc) && .kl1e_status(rc) == "ok") {
          ex <- .kl1e_get(rc, "extra"); o <- .kl1e_get(ex, "oracle"); blk <- .kl1e_get(o, "O-L1c")
          chk(identical(as.character(.kl1e_get(blk, "frame_group")), "C"), "an O-L1c record's own frame_group is not C")
          cc <- kl1e_check_block("O-L1c", blk, .kl1e_get(o, "domain"), E$majors, nodes, dom, r_lab, E$theta, paste0(id, " ", rc$fit_id), orig = .kl1e_get(o, "original_L1b"))
          ol1c_wide <- cc$wide
          rx <- rec(av, "O-L1c+B7b")                                                # F4: the same checks on the crossed record
          if (!is.null(rx) && .kl1e_status(rx) == "ok") {
            ox <- .kl1e_get(.kl1e_get(rx, "extra"), "oracle"); bx <- .kl1e_get(ox, "O-L1c")
            chk(identical(as.character(.kl1e_get(bx, "frame_group")), "C"), "an O-L1c+B7b record's own frame_group is not C")
            kl1e_check_block("O-L1c", bx, .kl1e_get(ox, "domain"), E$majors, nodes, dom, r_lab, E$theta, paste0(id, " ", rx$fit_id), orig = .kl1e_get(ox, "original_L1b"), other_wide = ol1c_wide)
          }
        }
      }
    }
  }
  fl <- function(wide, fam) kl1e_release(el, wide, fam)
  R1 <- fl(if (!is.null(w1)) w1$wide else if (!is.null(w1x)) w1x$wide else NULL, "OL1")
  R1b <- fl(if (!is.null(w1b)) w1b$wide else if (!is.null(w1bx)) w1bx$wide else NULL, "OL1b"); R1c <- fl(ol1c_wide, "OL1c")
  wnn[["O-L1"]] <- if (is.null(w1)) NA else !w1$wide_all_nodes; wnn[["O-L1b"]] <- if (is.null(w1b)) NA else !w1b$wide_all_nodes
  # ---- predictions and per-fit measures ----
  pred <- list(); dsm <- list(); scale_names <- NULL
  for (k in seq_len(nrow(plan_rows))) {
    pr <- plan_rows[k, ]; w <- pr$view; v <- pr$variant
    src <- rec(w, v); source_variant <- v
    if (v %in% c("O-L1c", "O-L1c+B7b")) {
      cross <- v == "O-L1c+B7b"; l1b <- rec(w, if (cross) "O-L1b+B7b" else "O-L1b"); l1b0 <- rec(w, "O-L1b")
      if (is.null(l1b0) || .kl1e_status(l1b0) != "ok") { src <- NULL; if (!is.null(l1b0)) src <- l1b0 }
      else {
        g <- kl1e_ol1c_group(.kl1e_get(.kl1e_get(.kl1e_get(l1b0, "extra"), "oracle"), "O-L1b"))
        if (cross && !is.null(l1b) && .kl1e_status(l1b) == "ok") chk(identical(g, kl1e_ol1c_group(.kl1e_get(.kl1e_get(.kl1e_get(l1b, "extra"), "oracle"), "O-L1b"))), "the group of O-L1c+B7b differs from O-L1c's")
        src <- if (g == "A") l1b else if (g == "B") rec(w, if (cross) "B7b" else "default") else rec(w, v)
        source_variant <- if (g == "A") (if (cross) "O-L1b+B7b" else "O-L1b") else if (g == "B") (if (cross) "B7b" else "default") else v
      }
    }
    st <- .kl1e_status(src)
    ex <- .kl1e_get(src, "extra")
    pv <- if (st == "ok") src$prediction else NULL
    for (vv in if (v == "alfak-main") c("alfak-main", "alfak-main+rec") else v) {
      p <- kl1e_pred_view(pv, vv)
      ep <- kl1e_edge_pred(el, p, sr)
      full <- if (vv == "alfak-main") kl1e_edge_pred(el, pv, sr) else ep           # row-level dp of alfak-main is the full one (5.3)
      key <- paste(w, vv, sep = "|")
      pred[[key]] <- list(dp = ep$dp, ev = rep(st == "ok", nrow(el)), planned = rep(TRUE, nrow(el)), ps = ep$far_p_s, pr = ep$far_p_r, srcf = full$src_far,
                          ps_full = full$far_p_s, pr_full = full$far_p_r, sref_full = full$sref_ok,
                          sref = ep$sref_ok, sref_table_ok = full$sref_table_ok, src_lo = full$src_lo, src_hi = full$src_hi, r_src = full$r_src, dp_full = full$dp,
                          fit_id = pr$row_id, source_variant = source_variant, status = st, view = w, variant = vv)
      # D1's per-fit measures (6.1) and the reproduction against the stored score record (9)
      m <- if (!is.null(p)) km_fit_measures(truth, p, E$e) else NULL
      sm <- stored[[pr$row_id]]
      rep_ok <- NA; rep_on <- NA_character_
      if (!is.null(m) && !is.null(sm) && !(vv %in% c("alfak-main", "alfak-main+rec"))) {
        rep_ok <- TRUE; rep_on <- "full"
        for (mm in KL1E$repro_measures) {
          x <- m[[mm]]; y <- as.numeric(sm[[mm]])
          if (!((is.na(x) && is.na(y)) || (is.finite(x) && is.finite(y) && abs(x - y) <= KL1E$tol_fit))) rep_ok <- FALSE
        }
      }
      sc <- kl1e_scales(ex); if (!is.null(sc) && is.null(scale_names)) scale_names <- names(sc)
      acts <- .kl1e_acts_vec(src); od1 <- .kl1e_get(.kl1e_get(ex, "oracle"), "domain")
      br <- .kl1e_get(od1, "birth_rate"); s4 <- if (is.null(sc) || is.na(sc["residual"])) NA_real_ else sc[["residual"]]
      um <- if (is.finite(s4) && length(br) == 1L && is.finite(br) && any(is.finite(el$dr))) stats::median(abs(el$dr[is.finite(el$dr)]) / (br * s4)) else NA_real_
      o <- if (v == "O-L1") w1 else if (v == "O-L1b") w1b else NULL
      act1 <- function(nm) if (nm %in% names(acts)) isTRUE(acts[[nm]]) else NA
      dsm[[length(dsm) + 1L]] <- data.frame(dataset_id = id, base_id = as.character(row$base_seed), rate_id = row$rate_id, group = row$group, condition_id = row$condition_id,
        generator = row$generator, design_id = row$design_id, split = row$split, interval = as.character(dt), arm = w, variant = vv, fit_id = pr$row_id, source_variant = source_variant,
        status = st, record = if (st == "missing") "missing" else if (st == "ok") "ok" else "error",
        n_large_all = if (is.null(m)) NA_integer_ else m$n_large_all,
        stats::setNames(lapply(KL1E$d1_measures, function(z) if (is.null(m)) NA_real_ else m[[z]]), KL1E$d1_measures),
        stored_r_large_all = if (is.null(sm)) NA_real_ else as.numeric(sm$r_large_all), stored_r_large_obs = if (is.null(sm)) NA_real_ else as.numeric(sm$r_large_obs),
        stored_r_large_unobs = if (is.null(sm)) NA_real_ else as.numeric(sm$r_large_unobs), stored_rmse_d0 = if (is.null(sm)) NA_real_ else as.numeric(sm$rmse_d0),
        repro_ok = rep_ok, repro_on = rep_on, scale_held = !is.null(sc), scale_dosage = if (is.null(sc)) NA_real_ else unname(sc["dosage"]), scale_curvature = if (is.null(sc)) NA_real_ else unname(sc["curvature"]),
        scale_interaction = if (is.null(sc)) NA_real_ else unname(sc["interaction"]), scale_residual = s4, u_median = um, n_major = n_major, major_check = E$majors$check,
        acts = if (v == "O-L1") act1("O-L1") else if (v == "O-L1b") act1("O-L1b") else if (v %in% c("O-L1c", "O-L1c+B7b")) (if (is.null(src)) NA else length(ol1c_wide) > 0L) else NA,
        n_wide = if (is.null(o)) NA_integer_ else o$n_wide, wide_all_nodes = if (is.null(o)) NA else o$wide_all_nodes,
        frame_group = if (v %in% c("O-L1c", "O-L1c+B7b")) fg else NA_character_, acts_all_false = if (length(acts)) !any(acts %in% TRUE) else NA, stringsAsFactors = FALSE)
    }
  }
  # ---- the large-edge table with identity, release flags in the data set's arm, and the edge counts ----
  nl <- nrow(el)      # Version 3: every column is made with rep(., nrow(el)), so that a data set without a large edge (0 rows) gives a 0-row table with the same columns
  el$dataset_id <- rep(id, nl); el$base_id <- rep(as.character(row$base_seed), nl); el$group <- rep(row$group, nl); el$condition_id <- rep(row$condition_id, nl); el$rate_id <- rep(row$rate_id, nl)
  el$generator <- rep(row$generator, nl); el$design_id <- rep(row$design_id, nl); el$split <- rep(row$split, nl); el$dt <- rep(dt, nl); el$interval <- rep(as.character(dt), nl); el$theta <- rep(E$theta, nl)
  el$ds <- rep(id, nl); el$far_key <- if (nl) paste(id, el$far_label, sep = "|") else character(0); el$arm_view <- rep(av, nl)
  Rl <- list(OL1 = R1, OL1b = R1b, OL1c = R1c)
  for (nm in names(Rl)) {
    R <- Rl[[nm]]
    el[[paste0("wide_", nm, "_lo")]] <- R$wide_lo; el[[paste0("wide_", nm, "_hi")]] <- R$wide_hi
    if (nm != "OL1c") { el[[paste0("rel_", nm)]] <- R$rel; el[[paste0("touched_", nm)]] <- R$touched; el[[paste0("untouched_", nm)]] <- R$untouched }
  }
  all_e <- ed
  cnt <- kl1e_count_edges(all_e, id, row$rate_id)
  dsid <- data.frame(dataset_id = id, base_id = as.character(row$base_seed), rate_id = row$rate_id, group = row$group, condition_id = row$condition_id, generator = row$generator,
                     design_id = row$design_id, split = row$split, interval = dt, truth_valid_object = isTRUE(truth$truth_valid), ref = r_lab, ref_n_tied = E$ref$n_tied,
                     major_check = E$majors$check, n_major = n_major, n_domain = length(dom), frame_group = fg, n_large = nrow(el), n_edges_all = nrow(ed),
                     n_far_is_ref = sum(ed$large & ed$far_is_ref), n_far_tie_no_ref = sum(ed$large & ed$far_tie_no_ref), used_cross = used_cross,
                     wide_not_node_OL1 = wnn[["O-L1"]], wide_not_node_OL1b = wnn[["O-L1b"]],
                     edge_type_differs = sum(el$edge_type != el$edge_type_node, na.rm = TRUE), stringsAsFactors = FALSE)
  list(edges = el, pred = pred, dsm = do.call(rbind, dsm), counts = cnt, ds = dsid,
       info = list(used_cross = used_cross, scale_names = scale_names, ref = r_lab, ref_n_tied = E$ref$n_tied, major_check = E$majors$check, n_major = n_major, n_domain = length(dom), n_far_is_ref = sum(ed$large & ed$far_is_ref),
                   n_far_tie_no_ref = sum(ed$large & ed$far_tie_no_ref), frame_group = fg, wide_not_node = wnn, dt = dt, theta = E$theta,
                   n_edges_all = nrow(ed), n_large = nrow(el), edge_type_differs = sum(el$edge_type != el$edge_type_node, na.rm = TRUE)))
}

# The edge counts of one data set by information class and seen pattern (Version 3: base R, safe for 0 rows; an edge whose `large` is NA counts as not large
# and is no longer dropped, as it was by the na.omit of stats::aggregate).
kl1e_count_edges <- function(all_e, id, rate_id) {
  if (!nrow(all_e)) return(data.frame(info_class = character(0), seen = character(0), n_edges = integer(0), n_large = integer(0), n_partner = integer(0),
                                      dataset_id = character(0), rate_id = character(0), stringsAsFactors = FALSE))
  k <- paste(all_e$info_class, all_e$seen, sep = "\r"); u <- unique(k); i <- match(u, k)
  data.frame(info_class = all_e$info_class[i], seen = all_e$seen[i], n_edges = as.integer(vapply(u, function(x) sum(k == x), 0)),
             n_large = as.integer(vapply(u, function(x) sum(k == x & all_e$large %in% TRUE), 0)), n_partner = as.integer(vapply(u, function(x) sum(k == x & all_e$partner == "partner"), 0)),
             dataset_id = rep(id, length(u)), rate_id = rep(rate_id, length(u)), stringsAsFactors = FALSE, row.names = NULL)
}

# ---- Assembling the data sets of a group --------------------------------------------------------------------------------------------

# `res`: list of kl1e_dataset() results. Returns the large-edge frame EF (all data sets), PV[[view]][[variant]] (vectors aligned with
# EF), PI (one row per fit: dataset, view, variant, fit id, source variant, status), DSM (per-fit rows), EC (edge counts) and DS.
kl1e_assemble <- function(res) {
  n <- vapply(res, function(r) nrow(r$edges), 0L); off <- c(0L, cumsum(n)); N <- sum(n)
  EF <- do.call(rbind, lapply(res, `[[`, "edges")); rownames(EF) <- NULL
  keys <- unique(unlist(lapply(res, function(r) names(r$pred))))
  PV <- list(); PI <- list()
  for (key in keys) {
    p <- strsplit(key, "|", fixed = TRUE)[[1L]]; view <- p[1L]; v <- p[2L]
    e <- list(dp = rep(NA_real_, N), ev = rep(FALSE, N), planned = rep(FALSE, N), ps = rep(NA_real_, N), pr = rep(NA_real_, N), srcf = rep(NA_character_, N),
              dp_full = rep(NA_real_, N), ps_full = rep(NA_real_, N), pr_full = rep(NA_real_, N), sref_full = rep(FALSE, N), src_lo = rep(NA_character_, N), src_hi = rep(NA_character_, N), sref = rep(FALSE, N), sref_table_ok = rep(FALSE, N), r_src = rep(NA_character_, N))
    for (i in seq_along(res)) {
      q <- res[[i]]$pred[[key]]
      if (is.null(q)) next
      PI[[length(PI) + 1L]] <- data.frame(dataset_id = res[[i]]$ds$dataset_id, view = view, variant = v, fit_id = q$fit_id, source_variant = q$source_variant, status = q$status, stringsAsFactors = FALSE)
      if (!n[i]) next
      ix <- off[i] + seq_len(n[i])
      for (nm in c("dp", "ev", "planned", "ps", "pr", "srcf", "dp_full", "ps_full", "pr_full", "src_lo", "src_hi")) e[[nm]][ix] <- q[[nm]]
      e$sref[ix] <- q$sref; e$sref_full[ix] <- q$sref_full; e$sref_table_ok[ix] <- q$sref_table_ok; e$r_src[ix] <- q$r_src
    }
    PV[[view]][[v]] <- e
  }
  list(EF = EF, PV = PV, PI = do.call(rbind, PI), DSM = do.call(rbind, lapply(res, `[[`, "dsm")), EC = do.call(rbind, lapply(res, `[[`, "counts")),
       DS = do.call(rbind, lapply(res, `[[`, "ds")))
}

# Restricts the assembled objects to the truth-valid data sets (D1 7.1: a data set with an invalid truth leaves every comparison).
kl1e_valid <- function(asm, valid_ids) {
  k <- asm$EF$ds %in% valid_ids
  PV <- lapply(asm$PV, function(a) lapply(a, function(e) lapply(e, function(x) x[k])))
  list(EF = asm$EF[k, , drop = FALSE], PV = PV, DS = asm$DS[asm$DS$dataset_id %in% valid_ids, , drop = FALSE],
       DSV = stats::setNames(asm$PI[asm$PI$dataset_id %in% valid_ids & asm$PI$variant != "alfak-main+rec", c("dataset_id", "view", "variant", "status"), drop = FALSE],
                             c("dataset_id", "arm", "variant", "status")))
}
