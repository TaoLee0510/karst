# L2D_6.14a part 1: per-base values of every frame, then cells (bootstrap). Run: Rscript R/kn_l2d_s6_recompute_part1.R
source("R/kn_l2d_s6_recompute_lib.R")
suppressPackageStartupMessages(library(matrixStats))
t_start <- Sys.time()
dir.create(file.path(RC_OUT, "parts"), showWarnings = FALSE, recursive = TRUE)

u <- rc_prep_units(rc_units())
ds <- rc_read("l2d_s6_dscores.tsv.gz"); fits <- rc_read("l2d_s6_fits.tsv")
sb <- rc_read("l2d_s6_base.tsv.gz"); sc <- rc_read("l2d_s6_cell.tsv")
dtab <- rc_d_table(ds); attr <- rc_dataset_attr(fits)

FK <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form")
frames <- unique(rbind(sb[, ..FK], sc[, ..FK]))
frames <- frames[unit_set != "evt_units"]
setkeyv(frames, FK)
cat("frames:", nrow(frames), "\n")

M23_SPLITS <- c("none", "hinge", "d1_class", "d1_crossed")
mk <- function(cc, tab) { if (is.null(tab) || nrow(tab) == 0L) return(NULL); cbind(cc[rep(1L, nrow(tab))], tab) }
out <- vector("list", nrow(frames)); pool <- vector("list", nrow(frames))
# group frames by unit subset so that the subset is made once per (stratum, arm, rate, unit_set, split, level)
gk <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level")
grp <- unique(frames[, ..gk])
for (gi in seq_len(nrow(grp))) {
  g <- grp[gi]; fr <- frames[g, on = gk]
  rows <- list(); pl <- list()
  if (g$unit_set == "datasets") {
    dsets <- rc_cell_datasets(attr, g$stratum_set, g$arm, g$rate_set, g$split_by, g$level)
    for (f in fr$form) {
      a <- rc_d_family(dtab, ds, dsets, f)
      a[, `:=`(form = f, n_sides = NA_integer_, n_units = n, n_datasets = n)]
      rows[[length(rows) + 1L]] <- a[, .(form, base_id, measure, value, n_sides, n_units, n_datasets)]
    }
  } else {
    xs <- rc_cell_units(u, g$stratum_set, g$arm, g$rate_set, g$unit_set, g$split_by, g$level)
    lev_set <- g$unit_set %in% c("common_lev", "pair_lev")
    for (f in fr$form) {
      fr2 <- strsplit(f, ":", fixed = TRUE)[[1]]; F <- fr2[1]; R <- if (length(fr2) > 1) fr2[2] else "U0"
      if (f != "U0") {
        o <- rc_cu_family(xs, F, R)
        for (nm in c("u", "i")) {
          if (lev_set && nm == "i") next
          m <- o[[nm]]
          tt <- attr(m, "tot")
          if (!is.null(tt)) pl[[length(pl) + 1L]] <- data.table(form = f, measure = if (nm == "u") c("Cu", "Cu_n") else c("Ci", "Ci_n"),
                                                               a = c(tt[["ss"]], tt[["ssn"]]), b = c(tt[["ss.r"]], tt[["ssn.r"]]))
          if (nrow(m) == 0L) next
          L <- rbind(
            m[, .(base_id, measure = paste0("Cu_", "x")[0], value = NA_real_)][0],
            m[, .(base_id, measure = if (nm == "u") "Cu" else "Ci", value = C, nn = n, nd, a = ss, b = ss.r)],
            m[, .(base_id, measure = if (nm == "u") "Cu_n" else "Ci_n", value = Cn, nn = n, nd, a = ssn, b = ssn.r)],
            fill = TRUE)
          E <- rbind(m[, .(base_id, measure = paste0("E_F_", nm), value = EF, nn = n, nd, a = NA_real_, b = NA_real_)],
                     m[, .(base_id, measure = paste0("E_0_", nm), value = E0, nn = n, nd, a = NA_real_, b = NA_real_)])
          L <- rbind(L, E, fill = TRUE)
          L[, `:=`(form = f, n_sides = nn, n_units = nn, n_datasets = nd)]
          rows[[length(rows) + 1L]] <- L[, .(form, base_id, measure, value, n_sides, n_units, n_datasets, a, b)]
        }
      }
      if (g$unit_set == "common") {
        m4 <- rc_m4_family(xs, f)
        if (nrow(m4)) {
          mm <- c("A0", "A1", "ratio", "msU", "cross", "low_A0", "high_A0", "low_A1", "high_A1")
          long <- rbindlist(lapply(mm, function(k) {
            w <- m4[, .(base_id, scale, value = get(k), n, nd)]
            w[, measure := paste0(k, "_", ifelse(scale == "n", "n", ifelse(scale == "s", "s", "raw")))]
            w[!(measure %in% c("low_A0_s", "high_A0_s", "low_A1_s", "high_A1_s"))]
          }))
          long[, `:=`(form = f, n_sides = n, n_units = n, n_datasets = nd)]
          rows[[length(rows) + 1L]] <- long[, .(form, base_id, measure, value, n_sides, n_units, n_datasets)]
        }
        if (g$split_by %in% M23_SPLITS) {
          m <- rc_m23_family(xs, f)
          if (nrow(m)) {
            m[, `:=`(form = f, n_sides = n, n_units = n, n_datasets = nd)]
            rows[[length(rows) + 1L]] <- m[, .(form, base_id, measure, value, n_sides, n_units, n_datasets)]
          }
        }
      }
    }
  }
  if (length(rows)) {
    r <- rbindlist(rows, fill = TRUE)
    out[[gi]] <- cbind(g[rep(1L, nrow(r))], r)
  }
  if (length(pl)) { pp <- rbindlist(pl); pool[[gi]] <- cbind(g[rep(1L, nrow(pp))], pp) }
}
mybase <- rbindlist(out, fill = TRUE)
cat("mybase rows:", nrow(mybase), "  elapsed", format(Sys.time() - t_start), "\n")
saveRDS(mybase, file.path(RC_OUT, "parts", "mybase.rds"))
saveRDS(rbindlist(pool), file.path(RC_OUT, "parts", "mypool.rds"))
