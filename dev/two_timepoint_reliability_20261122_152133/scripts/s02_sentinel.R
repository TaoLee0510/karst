# Step 02.5: sentinel test of the separation between the prediction side and the
# scoring side (local). The prediction side (s03_fit.R, s04_forecast.R,
# s08_fit_multi.R, s08_align_multi.R) builds its inputs from
# inputs_two_point.rds / inputs_multi.rds and the fit files only. Here the same
# input objects (fit-input hash, E_AC hash, start vectors, prediction days) are
# built twice -- once with the real targets.rds, once with every target's counts
# shuffled and relabelled in a temporary copy -- and must be identical. A code
# audit lists which scripts read targets.rds.
#   Rscript scripts/s02_sentinel.R
suppressPackageStartupMessages(library(karst, lib.loc = "lib"))
inv <- "p1/inventory"
canon_counts <- function(v, labels) { v <- as.numeric(v); lab <- karst:::format_karyotypes(karst:::parse_karyotypes(labels)); keep <- v > 0
  out <- tapply(v[keep], lab[keep], sum); stats::setNames(as.numeric(out), names(out))[order(names(out))] }
h <- function(x) digest_like(x)
digest_like <- function(x) { f <- tempfile(); on.exit(unlink(f)); saveRDS(x, f, compress = FALSE); unname(tools::md5sum(f)) }
align_list <- function(x) {   # as benchmark/paper/R/align.R
  nbr <- karst:::alfak_neighbours; cn <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
  observed <- unique(cn(rownames(x)[rowSums(x) > 0])); one <- setdiff(nbr(observed), observed); two <- setdiff(nbr(one), c(observed, one))
  c(observed, one, two)
}
prediction_side <- function(inv_dir, ids) {
  inp <- readRDS(file.path(inv_dir, "inputs_two_point.rds"))
  lapply(stats::setNames(ids, ids), function(id) { x <- as.matrix(inp[[id]]$x); storage.mode(x) <- "double"
    list(fit_input = h(list(x, inp[[id]]$times)), E = h(align_list(x)), start_C = h(canon_counts(x[, ncol(x)], rownames(x))),
         start_A = h(canon_counts(x[, 1], rownames(x))), future_days = inp[[id]]$future_days, hidden_days = inp[[id]]$hidden_days) })
}
ids <- c("SA039U_X51_l_3_d1_1_d2_0", "SA1035U_X7_l_3_d1_1_d2_0", "SA906a_X25_l_3_d1_1_d2_1", "SA609_X2_l_2_d1_1_d2_5")
real <- prediction_side(inv, ids)
tmp <- file.path(tempdir(), "inv_sentinel"); dir.create(tmp, showWarnings = FALSE)
for (f in list.files(inv)) file.copy(file.path(inv, f), file.path(tmp, f), overwrite = TRUE)
tc <- readRDS(file.path(tmp, "targets.rds")); set.seed(1)
tc <- lapply(tc, function(t) { t$counts <- stats::setNames(sample(t$counts), rev(names(t$counts))); t })
saveRDS(tc, file.path(tmp, "targets.rds"))
fake <- prediction_side(tmp, ids)
same <- identical(real, fake)
audit <- system("grep -l 'targets.rds' scripts/*.R", intern = TRUE)
res <- data.frame(check = c("prediction-side objects identical with shuffled targets", "scripts that read targets.rds"),
                  result = c(same, paste(basename(audit), collapse = ", ")))
dir.create("p1/qa", showWarnings = FALSE)
utils::write.table(res, "p1/qa/sentinel.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(res)
