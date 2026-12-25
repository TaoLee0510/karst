# kn_bias_lib.R -- the biased-sampling arm (package S, step S6, part 2). Specification: start/BIAS_ARM.md (revision 2).
#
# Pure R plus the digest and stats packages: no simulator, no landscape code, no file. The task script (R/kn_dataset_bias_task.R) and the
# tests source it. It needs kn_seed() and kn_set_seed() (landscape/code/sim/landscape/kn_landscape.R, or R/kn_tables_lib.R) for the draws.
# Sections of BIAS_ARM.md that each function implements are named in its header. Nothing here fits anything or reads a fit.

KB <- list(
  levels = data.frame(level = c("s0p5", "s1", "s2", "miss"), kind = c("strength", "strength", "strength", "miss"),
                      sigma = c(0.5, 1, 2, NA_real_), stringsAsFactors = FALSE),                # section 3.2
  designs = c("T2-i1-d2", "T2-i2-d2"),                                                           # section 2.2
  share_limit = 0.20,                                                                           # section 4, condition 2
  store_cells = 0.05                                                                            # section 5.2: stored set, 0.05 expected cells at the largest depth
)

# Sum of many doubles with small rounding error: sums of blocks of 1,024 first, then the block sums (a plain sum() of a million shares can be off by 1e-12 where long double is no wider than double)
kb_sum <- function(v) {
  n <- length(v); if (n <= 1024L) return(sum(v))
  pad <- (-n) %% 1024L
  sum(colSums(matrix(c(v, numeric(pad)), nrow = 1024L)))
}
kb_dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)   # a day as the fair task writes it (decimal text)

# ---- shares and limits (sections 4, 5.3) -------------------------------------------------------------------------
kb_p_det <- function(D) 1 - 0.05^(1 / D)     # a fair draw of D cells shows a karyotype of this share with probability 0.95
kb_q_hid <- function(D) 1 - 0.95^(1 / D)     # ... with probability 0.05
kb_q_wide <- function(D) 1 - 0.5^(1 / D)     # ... with probability 0.5 (the wide label)

# ---- SHA-256 and the score z (section 3.1) -------------------------------------------------------------------------
kb_vdigest <- local({
  f <- NULL
  function() {
    if (is.null(f)) f <<- tryCatch(digest::getVDigest("sha256"), error = function(e) NA)
    f
  }
})
# SHA-256 of UTF-8 texts (hex, 64 characters); the vectorised digest when the package has it, else one call per text
kb_sha256_text <- function(txt) {
  if (!length(txt)) return(character(0))
  txt <- enc2utf8(as.character(txt)); vd <- kb_vdigest()
  if (is.function(vd)) as.character(vd(txt, serialize = FALSE)) else vapply(txt, digest::digest, "", algo = "sha256", serialize = FALSE, USE.NAMES = FALSE)
}
# the first 32 bits of SHA-256("karst_next|<key>") as an unsigned number 0 .. 2^32 - 1 (no modulo), as kn_seed computes its value
kb_hash32 <- function(key) {
  h <- kb_sha256_text(paste0("karst_next|", key))
  strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
}
# z(k): key text bias_z|<S>|<label>, u = (v + 0.5) / 2^32, z = qnorm(u). A pure function of the base seed and the label.
kb_score <- function(S, labels) {
  if (!length(labels)) return(numeric(0))
  v <- kb_hash32(paste0("bias_z|", sprintf("%d", as.integer(S)), "|", labels))
  stats::qnorm((v + 0.5) / 2^32)
}
kb_level_row <- function(level) {
  i <- match(level, KB$levels$level); if (is.na(i)) stop("unknown bias level: ", level, call. = FALSE)
  as.list(KB$levels[i, ])
}

# ---- digests of a set of cells (section 5.1) -----------------------------------------------------------------------
# text: the non-zero (label, count) pairs in radix order, "<label>:<count>" with the count as a decimal integer, joined by ";"; "" for no cells
kb_cells_text <- function(x) {
  if (is.null(x) || !length(x)) return("")
  x <- x[!is.na(x) & x > 0]
  if (!length(x)) return("")
  o <- order(names(x), method = "radix")
  paste0(names(x)[o], ":", sprintf("%d", as.integer(x[o])), collapse = ";")
}
kb_cells_md5 <- function(x) digest::digest(enc2utf8(kb_cells_text(x)), algo = "md5", serialize = FALSE)

# ---- the draws (section 3.3). The bodies are those of draw_full and draw_depth of R/kn_dataset_task.R, with the key and the probability vector as arguments.
# prefix "obs" / "obs_sub" with level = NULL gives the fair keys; "obs_bias" / "obs_bias_sub" with a level id gives the biased ones.
kb_key <- function(prefix, pop_id, day, depth, level = NULL) {
  k <- sprintf("%s|%s|%s|%d", prefix, pop_id, kb_dkey(day), as.integer(depth))
  if (is.null(level)) k else paste0(k, "|", level)
}
kb_draw_full <- function(counts, prob, D3, pop_id, day, prefix = "obs_bias", level = NULL) {
  kn_set_seed(kb_key(prefix, pop_id, day, D3, level))
  x <- stats::rmultinom(1L, D3, prob)[, 1L]
  names(x) <- names(counts)
  x <- x[x > 0]
  x[order(names(x))]
}
kb_draw_depth <- function(full, day, depth, depths, D3, pop_id, prefix = "obs_bias_sub", level = NULL) {
  if (is.null(full)) return(NULL)
  if (depth >= D3) return(full)
  parent <- kb_draw_depth(full, day, depths[which(depths > depth)[1L]], depths, D3, pop_id, prefix, level)
  kn_set_seed(kb_key(prefix, pop_id, day, depth, level))
  cells <- sample(rep(names(parent), parent), depth)
  x <- table(cells)
  stats::setNames(as.numeric(x), names(x))[order(names(x))]
}

# ---- the missed karyotype (section 4) ------------------------------------------------------------------------------------
# p: true shares on day T0 (named, over the karyotypes with cells); x: true shares on day T1 (named; absent = 0); D: the depth of the data set.
kb_missed <- function(p, x, D, share_limit = KB$share_limit) {
  pdet <- kb_p_det(D)
  xk <- unname(x[names(p)]); xk[is.na(xk)] <- 0
  top <- which(p == max(p))
  modal <- sort(names(p)[top], method = "radix")[1L]       # the largest share; a tie goes to the smallest label
  ok <- p >= pdet & p <= share_limit & names(p) != modal & xk >= pdet
  cand <- data.frame(label = names(p)[ok], p = unname(p[ok]), x = xk[ok], stringsAsFactors = FALSE)
  cand$delta <- cand$x - cand$p
  cand <- cand[order(-cand$delta, -cand$x, cand$label, method = "radix"), , drop = FALSE]   # largest rise; then the larger x; then the smallest label
  rownames(cand) <- NULL
  list(modal = modal, p_det = pdet, candidates = cand, k_star = if (nrow(cand)) cand$label[1L] else NA_character_)
}

# ---- one biased data set's first time point and its truth labels (sections 3, 4, 5) ----------------------------------------------------------
# c0, c1: the population's snapshots on day T0 and day T1 (named cell counts; NULL or empty = no cells)
# col2:   the 220 cells of day T1 as the fair keys draw them (named counts or NULL): the data set's second column
# depths: the three depths of the design table, depth: the data set's own depth (the first column), pop_id, day0 = T0, S = base seed
# Returns list(status, first = list of the biased cells of day T0 at each depth (names = depths), bias = the list `bias` of section 5 without the two digests).
kb_make_bias <- function(c0, c1, col2, level, S, pop_id, day0, depth, depths) {
  lv <- kb_level_row(level); sigma <- lv$sigma
  depths <- sort(depths); D3 <- max(depths)
  head <- list(level = level, kind = lv$kind, sigma = sigma, biased_days = day0, depth = depth)
  has <- function(z) !is.null(z) && length(z) && sum(z) > 0
  if (!has(c0) || !has(c1)) return(list(status = "extinct", first = NULL, bias = c(head, list(status = "extinct"))))
  p <- c0 / sum(c0); n0 <- length(p)
  xall <- c1 / sum(c1)
  pdet <- kb_p_det(depth); qhid <- kb_q_hid(depth); qwide <- kb_q_wide(depth)
  common <- list(n_karyotypes_t0 = n0, p_det = pdet, q_hid = qhid, q_wide = qwide, share_limit = KB$share_limit)
  z <- NULL; kstar <- NA_character_; miss <- NULL
  if (lv$kind == "miss") {
    miss <- kb_missed(p, xall, depth)
    if (!nrow(miss$candidates))
      return(list(status = "no_candidate", first = NULL, bias = c(head, list(status = "no_candidate"), common,
                                                                  list(n_candidates = 0L, reason = "no karyotype meets the four conditions of section 4"))))
    kstar <- miss$k_star
    w <- rep(1, n0); names(w) <- names(p); w[kstar] <- 0
  } else {
    z <- kb_score(S, names(p)); names(z) <- names(p)
    w <- exp(sigma * z)
  }
  W <- kb_sum(p * w)                   # mean weight
  q <- p * w / W                        # expected share under the biased draw
  prob <- (c0 * w) / sum(c0 * w)        # the draw's vector (section 3.3, step 1)
  full <- kb_draw_full(c0, prob, D3, pop_id, day0, "obs_bias", level)
  first <- stats::setNames(lapply(depths, function(b) kb_draw_depth(full, day0, b, depths, D3, pop_id, "obs_bias_sub", level)), as.character(depths))
  col1 <- first[[as.character(depth)]]
  # ---- labels (5.2): the stored set ---------------------------------------------------------------------------------------------
  thr <- KB$store_cells / D3
  in_cells <- unique(c(names(col1), names(col2), unlist(lapply(first, names))))     # a cell in the data set or in first_draws
  big <- unique(c(names(p)[p >= thr | q >= thr], names(xall)[xall >= thr]))
  stored <- unique(c(in_cells, big))
  stored <- stored[stored %in% union(names(p), names(xall))]
  pick0 <- function(v, labs) { o <- unname(v[labs]); o[is.na(o)] <- 0; o }       # a share by label; 0 where the karyotype is absent that day
  pS <- pick0(p, stored); qS <- pick0(q, stored); xS <- pick0(xall, stored)
  if (lv$kind == "strength") {
    zS <- rep(NA_real_, length(stored)); inz <- stored %in% names(z); zS[inz] <- z[stored[inz]]
    if (any(!inz)) zS[!inz] <- kb_score(S, stored[!inz])
    wS <- exp(sigma * zS)
  } else {
    zS <- rep(NA_real_, length(stored)); wS <- rep(1, length(stored)); wS[stored == kstar] <- 0
  }
  cnt <- function(v, labs) { o <- numeric(length(labs)); if (length(v)) { m <- match(names(v), labs); o[m[!is.na(m)]] <- v[!is.na(m)] }; o }
  aff <- pS >= pdet & qS <= qhid & xS >= pdet
  aff_w <- pS >= pdet & (1 - (1 - qS)^depth) <= 0.5 & xS >= pdet
  labels <- data.frame(label = stored, z = zS, weight = wS, p_t0 = pS, q_t0 = qS, e_fair = depth * pS, e_bias = depth * qS,
                       x_t1 = xS, e_t1 = depth * xS, pi_fair = 1 - (1 - pS)^depth, pi_bias = 1 - (1 - qS)^depth, pi_t1 = 1 - (1 - xS)^depth,
                       count_t0 = cnt(col1, stored), count_t1 = cnt(col2, stored), affected = aff, affected_wide = aff_w, stringsAsFactors = FALSE)
  # the label "affected karyotype" over every karyotype of day T0 (condition a needs p >= p_det, so the loop is over those only)
  big0 <- which(p >= pdet)
  x0 <- unname(xall[names(p)[big0]]); x0[is.na(x0)] <- 0
  n_aff <- sum(q[big0] <= qhid & x0 >= pdet)
  n_aff_w <- sum((1 - (1 - q[big0])^depth) <= 0.5 & x0 >= pdet)
  rest_lab <- setdiff(union(names(p), names(xall)), stored)
  rest <- list(n = length(rest_lab), p = kb_sum(p[intersect(names(p), rest_lab)]), q = kb_sum(q[intersect(names(q), rest_lab)]), x = kb_sum(xall[intersect(names(xall), rest_lab)]))
  top <- which(p == max(p)); mi <- sort(names(p)[top], method = "radix")[1L]      # the modal karyotype: the largest p, ties to the smallest label (kb_missed's rule)
  bias <- c(head, list(status = "built"), common,
            list(mean_weight = W, tv_fair_biased = 0.5 * kb_sum(abs(p - q)),
                 modal = list(label = mi, z = if (is.null(z)) NA_real_ else unname(z[mi]), weight = unname(w[mi]), p = unname(p[mi]), q = unname(q[mi]))),
            if (lv$kind == "miss") list(missed = list(label = kstar, p = unname(p[kstar]), x = miss$candidates$x[1L], delta = miss$candidates$delta[1L]),
                                        n_candidates = nrow(miss$candidates), candidates = miss$candidates),
            list(first_draws = first, n_affected = n_aff, n_affected_wide = n_aff_w, labels = labels, rest = rest))
  list(status = "built", first = first, bias = bias)
}
