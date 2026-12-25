# part 15: extra checks. (a) d1_class and crossed of the units table, derived again from 6.2 of the U3/U4 note;
# (b) no table has a column called split; (c) evt per-base values; (d) Cu and Ci for stratum bkg (stored tables hold none)
source("R/kn_l2d_s6_recompute_lib.R")
u <- rc_prep_units(rc_units())
# (b)
for (f in c("l2d_s6_later.tsv.gz", "l2d_s6_fits.tsv", "l2d_s6_dscores.tsv.gz")) cat(f, "has a column 'split':", "split" %in% names(rc_read(f)), "\n")
cat("units table has a column 'split':", "split" %in% names(u), "\n")
# (a)
z <- u[form == "U0"]
cp <- function(lbl) as.integer(vapply(strsplit(lbl, ".", fixed = TRUE), function(p) NA_integer_, 0L))  # placeholder (not used)
z[, kc := as.integer(vapply(strsplit(major, ".", fixed = TRUE), function(p) NA_character_, ""))]
copy_at <- function(lbl, ch) as.integer(mapply(function(l, c) strsplit(l, ".", fixed = TRUE)[[1]][c], lbl, ch))
z[, kc := copy_at(major, chrom)]
kk <- function(d, a, c, m) paste(d, a, c, m, sep = "|")
sgain <- unique(kk(z$dataset_id[z$gain_obs], z$arm[z$gain_obs], z$chrom[z$gain_obs], z$kc[z$gain_obs]))
sloss <- unique(kk(z$dataset_id[z$loss_obs], z$arm[z$loss_obs], z$chrom[z$loss_obs], z$kc[z$loss_obs]))
has <- function(set, d, a, c, m) kk(d, a, c, m) %in% set
Mc <- unique(z[, .(dataset_id, arm, chrom, major, kc)])[, .(mn = min(kc), mx = max(kc)), by = .(dataset_id, arm, chrom)]
os <- z[class_p %in% c("gain_only", "loss_only")]
os <- merge(os, Mc, by = c("dataset_id", "arm", "chrom"))
gm <- os$class_p == "loss_only"  # gain side missing
n <- os$kc
fwd <- ifelse(gm, has(sgain, os$dataset_id, os$arm, os$chrom, n), has(sloss, os$dataset_id, os$arm, os$chrom, n))
bck <- ifelse(gm, has(sloss, os$dataset_id, os$arm, os$chrom, n + 1L), has(sgain, os$dataset_id, os$arm, os$chrom, n - 1L))
cls <- ifelse(fwd & bck, "both", ifelse(fwd, "fwd", ifelse(bck, "back", "none")))
crs <- ifelse(gm, os$mx >= n + 1L, os$mn <= n - 1L)
cat("d1_class: derived vs units column, differing in", sum(cls != os$d1_class), "of", nrow(os), "one-sided units;  crossed differing in", sum(crs != os$crossed), "\n")
cat("units with a d1_class value that are not one-sided:", sum(!is.na(z$d1_class) & !(z$class_p %in% c("gain_only", "loss_only"))), "\n")
# (c) evt per-base values (the 6952 stored rows), through rc_evt_family
sb <- rc_read("l2d_s6_base.tsv.gz")[unit_set == "evt_units"]
cells <- unique(sb[, .(stratum_set, arm, rate_set, unit_set, split_by, level, form)])
rows <- vector("list", nrow(cells))
for (i in seq_len(nrow(cells))) {
  cc <- cells[i]; xs <- rc_sub(u, cc$stratum_set, cc$arm, cc$rate_set); a <- rc_evt_family(xs, cc$form, cc$level)$base
  rows[[i]] <- cbind(cc, rbind(a[scale == "raw", .(base_id, measure = "low_evt_diff_raw", value = diff, n_units = n, n_datasets = nd)], a[scale == "net", .(base_id, measure = "low_evt_diff_net", value = diff, n_units = n, n_datasets = nd)]))
}
my <- rbindlist(rows)
K <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure", "base_id")
m <- merge(my, sb, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("evt base rows mine/stored/merged:", nrow(my), nrow(sb), nrow(m), " only mine:", sum(is.na(m$value.s)), " only stored:", sum(is.na(m$value.m)),
    " value differs:", sum(abs(m$value.m - m$value.s) > 1e-10, na.rm = TRUE), " n_units differs:", sum(m$n_units.m != m$n_units.s, na.rm = TRUE), " n_datasets differs:", sum(m$n_datasets.m != m$n_datasets.s, na.rm = TRUE), "\n")
# (d) Cu, Ci for bkg
for (arm_ in "oracle") {
  xs <- rc_cell_units(u, "bkg", arm_, "lit1-3", "common", "none", "all")
  for (f in c("U2", "U3", "U4a", "U4b")) { o <- rc_cu_family(xs, f, "U0"); cat("bkg", f, "bases with Cu:", nrow(o$u), " with Ci:", nrow(o$i), "\n") }
}
cat("crossed: derived/stored table\n"); print(table(derived = crs, stored = os$crossed, class = os$class_p))
bad <- os[crs != os$crossed]; bad[, `:=`(mydc = crs[crs != os$crossed])]
print(bad[, .(n = .N), by = .(class_p, kc, mn, mx, stored = crossed)][order(-n)][1:12])
