# Independent re-computation, per-side table and per-cell ratios (L2D_C.14).
FORMS <- c("U0","U2","U3","U4a","U4b")
rc_fill_ref <- function(u) {
  # the reference flag of a unit is a property of the data set's reference state: fill it across the forms of the same unit
  k <- paste(u$arm, u$dataset_id, u$major, u$chrom, sep = "|")
  ok <- !is.na(u$is_form_ref)
  first <- u$is_form_ref[ok][match(unique(k[ok]), k[ok])]; names(first) <- unique(k[ok])
  chk <- tapply(u$is_form_ref[ok], k[ok], function(z) length(unique(z)))
  if (any(chk > 1L)) stop("reference flag differs between forms of one unit")
  u[, is_form_ref := as.logical(first[k])]
  u
}
rc_sides <- function(u) {
  u <- rc_fill_ref(copy(u))
  # u: the units table (all forms, both arms). Returns one row per side with errors of every form.
  ukey <- function(d) paste(d$arm, d$dataset_id, d$major, d$chrom, sep="|")
  base <- u[form == "U0"]
  kb <- ukey(base)
  tags <- c("arm","base_id","dataset_id","group","generator","rate_id","hinge","informed_is_major","d1_class","crossed","x_bin",
            "is_form_ref","marked_side","evt_unit","class_p","inf_side")
  inflag <- grep("^in_", names(u), value = TRUE)
  B <- base[, c(tags, inflag), with = FALSE]
  B[, has_lev := !is.na(base$lev_fit)]
  B[, unit_id := seq_len(.N)]
  E <- list()
  for (f in FORMS) {
    d <- u[form == f]; stopifnot(identical(ukey(d), kb))
    onegain <- d$inf_side == "gain"; oneloss <- d$inf_side == "loss"
    E[[f]] <- list(
      u  = d$err_unf, un = d$errn_unf,
      g  = d$err_gain, l = d$err_loss,
      gn = d$err_gain - d$off_gain, ln = d$err_loss - d$off_loss)
  }
  # sides: u (uninformed side of one-sided unit), i (informed side of one-sided unit; both sides of a 'both' unit)
  one <- base$class_p %in% c("gain_only","loss_only"); both <- base$class_p == "both"
  mk <- function(idx, kind, side) {
    r <- B[idx]; r[, kind := kind]; r[, side := side]
    for (f in FORMS) {
      e <- E[[f]]
      if (kind == "u") { r[[paste0("e_", f)]] <- e$u[idx]; r[[paste0("n_", f)]] <- e$un[idx] }
      else if (side == "gain") { r[[paste0("e_", f)]] <- e$g[idx]; r[[paste0("n_", f)]] <- e$gn[idx] }
      else { r[[paste0("e_", f)]] <- e$l[idx]; r[[paste0("n_", f)]] <- e$ln[idx] }
    }
    r
  }
  iu <- which(one)
  i_one_g <- which(one & base$inf_side == "gain"); i_one_l <- which(one & base$inf_side == "loss")
  i_both <- which(both)
  S <- rbindlist(list(mk(iu, "u", NA), mk(i_one_g, "i", "gain"), mk(i_one_l, "i", "loss"),
                      mk(i_both, "i", "gain"), mk(i_both, "i", "loss")))
  for (f in FORMS) { S[[paste0("e2_", f)]] <- S[[paste0("e_", f)]]^2; S[[paste0("n2_", f)]] <- S[[paste0("n_", f)]]^2 }
  S
}
# split levels of the sides
rc_split_level <- function(S, split) {
  switch(split,
    none = rep("all", nrow(S)),
    hinge = S$hinge,
    hinge_major = ifelse(S$hinge == "off_hinge", ifelse(S$informed_is_major, "major", "not_major"), NA_character_),
    reference = ifelse(S$is_form_ref, "reference", "other_major"),
    x_bin = S$x_bin, generator = S$generator, rate = S$rate_id,
    evt_mark = ifelse(S$class_p %in% c("gain_only","loss_only"), S$marked_side, NA_character_),
    d1_class = S$d1_class,
    d1_crossed = ifelse(S$crossed, paste0(S$d1_class, ":crossed"), paste0(S$d1_class, ":free")),
    stop("split"))
}
# per-base values of one cell. S: sides already restricted to the cell's units (unit set, stratum, arm, split level).
# kd = "u" or "i"; F numerator form, G reference form; net = net errors. Returns a data.table, one row per base with a value.
rc_base_values <- function(S, kd, F, G, net = FALSE) {
  s <- S[S$kind == kd]
  if (!nrow(s)) return(data.table())
  pre <- if (net) "n2_" else "e2_"
  a <- s[[paste0(pre, F)]]; g <- s[[paste0(pre, G)]]
  d <- data.table(base_id = s$base_id, dataset_id = s$dataset_id, a = a, g = g)
  r <- d[, .(ssF = sum(a), ssG = sum(g), n = .N, nd = uniqueN(dataset_id)), by = base_id]
  allF <- sum(a); allG <- sum(g)
  r <- r[n >= 20L & nd >= 3L & ssG > 0]
  r[, value := sqrt(ssF / ssG)][, EF := sqrt(ssF / n)][, E0 := sqrt(ssG / n)]
  r <- r[order(base_id)]
  attr(r, "pooled_all") <- if (allG > 0) sqrt(allF / allG) else NA_real_
  r
}
