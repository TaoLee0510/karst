# part 12: U4 fits: totals, shares, flags, silent-data references, displacements
source("R/kn_l2d_s6_recompute_lib.R")
fits <- rc_read("l2d_s6_fits.tsv"); u4 <- fits[form == "U4"]
rows <- lapply(seq_len(nrow(u4)), function(i) as.data.table(rc_u4_fit(u4$form_key[i], u4$scale_dosage[i], u4$scale_step[i])))
my <- rbindlist(rows); my[, `:=`(fit_id = u4$fit_id, form_key = u4$form_key)]
my[, displacement := share - pi_ref]; my[, displacement_in := share - pi_ref_in]
my[, branch := fifelse(flag == "one", "none", fifelse(share >= 0.5, "upper", "lower"))]
saveRDS(my, file.path(RC_OUT, "parts", "myu4fits.rds"))
cmpn <- function(a, b) sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10))
cmpc <- function(a, b) sum(!((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)))
res <- data.table(col = c("total", "share", "flag", "flag_kind", "pi_ref", "displacement", "pi_ref_in", "displacement_in", "branch"),
  differ = c(cmpn(my$total, u4$total), cmpn(my$share, u4$share), cmpc(my$flag, u4$flag), cmpc(my$kind, u4$flag_kind), cmpn(my$pi_ref, u4$pi_ref), cmpn(my$displacement, u4$displacement),
             cmpn(my$pi_ref_in, u4$pi_ref_in), cmpn(my$displacement_in, u4$displacement_in), cmpc(my$branch, u4$branch)), n = nrow(u4))
print(res); fwrite(res, file.path(RC_OUT, "parts", "u4fit_compare_summary.tsv"), sep = "\t")
