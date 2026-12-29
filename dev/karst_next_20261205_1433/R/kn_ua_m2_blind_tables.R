# kn_ua_m2_blind_tables.R -- line UA, module M2, by the main session: the table step of the scoring and of the second program on the REAL structure of a label with MADE-UP values of the new form.
# Every value of the new form (map: U3, forecast: G3) is written over in memory, right after reading, by the value of its reference plus a number made from the data set's name. States of records stay.
# Nothing is written, no value and no state of a reading is printed: only the sizes of the tables, the count of rows that cannot be read, and the count of cells that differ between the two programs.
# The file log/ua_m2_scoring_started.txt is not touched.
#   Rscript R/kn_ua_m2_blind_tables.R LABEL VERSION SECOND_VERSION
options(warn = 1)
A <- commandArgs(trailingOnly = TRUE); V <- paste0("_Ver", A[2L], ".R")
Sys.setenv(KN_STUDY = normalizePath(getwd()))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", paste0("kn_ua_m2_lib", V)))
kum_load(KN_STUDY)
for (f in c("kn_ua_m2_run", "kn_ua_m2_score", "kn_ua_m2_check")) sys.source(file.path(KN_STUDY, "R", paste0(f, V)), globalenv())
kub22_guard_on(KN_STUDY); kn_split_guard_start()
root <- kua2b_root(KN_STUDY, file.path(KN_STUDY, "results_hpc", "ua", A[1L]))

# ---- made-up values ----
hh <- function(id) { u <- unique(id); v <- vapply(u, function(z) { k <- utf8ToInt(z); sum(k * seq_along(k)) %% 7 - 3 }, 0); unname(v[match(id, u)]) }
over <- function(a, b, e) ifelse(is.finite(b), ifelse(is.finite(a), a + e, 0.5), b)
partner <- function(x, col, new, old, keys) { k <- do.call(paste, c(lapply(keys, function(n) as.character(x[[n]])), sep = "\r")); i <- which(x[[col]] == new); o <- which(x[[col]] == old); list(i = i, j = o[match(k[i], k[o])]) }
bl_counts <- function(x) {
  p <- partner(x, "form", "U3", "U0", c("dataset_id", "arm", "rule", "cell", "nodes")); i <- p$i; j <- p$j; stopifnot(!anyNA(j)); h <- hh(x$dataset_id[i])
  low <- pmin(pmax(x$n_low[j] + h, 0), x$n_low_den[i]); high <- pmin(x$n_high[j], x$n_low_den[i] - low); sg <- pmin(pmax(x$n_sign[j] + h, 0), x$n_sign_den[i])
  x$n_low[i] <- as.integer(low); x$n_high[i] <- as.integer(high); x$n_sign[i] <- as.integer(sg); x
}
bl_changes <- function(x) {
  h <- hh(x$dataset_id); x$n_repaired <- as.integer(pmin(x$n_default, pmax(h, 0))); x$n_new <- as.integer(pmin(x$n_elig - x$n_default, pmax(-h, 0))); x$n_new_form <- as.integer(x$n_default - x$n_repaired + x$n_new); x
}
bl_scores <- function(x) {
  p <- partner(x, "form", "U3", "U0", c("dataset_id", "arm")); e <- 0.003 * hh(x$dataset_id[p$i])
  for (n in grep("^(rmse_|spearman_|coverage95_|edge_|det_)", names(x), value = TRUE)) if (is.numeric(x[[n]])) x[[n]][p$i] <- over(x[[n]][p$j], x[[n]][p$i], e)
  x
}
bl_health <- function(x) { p <- partner(x, "form", "U3", "U0", c("dataset_id", "arm")); x$t_fit[p$i] <- over(x$t_fit[p$j], x$t_fit[p$i], 0.01 * hh(x$dataset_id[p$i])); x }
bl_rec <- function(r) {
  m <- as.data.frame(r$members, stringsAsFactors = FALSE); bare <- sub("\\+.*$", "", as.character(m$arm)); k <- paste(m$engine, m$horizon, m$fit, sep = "\r")
  i <- which(bare == "G3"); o <- which(bare == "F1b-m"); j <- o[match(k[i], k[o])]; stopifnot(length(i) > 0L, !anyNA(j)); e <- 0.01 * hh(as.character(r$dataset_id)) + 0.001 * m$horizon[i]
  for (n in intersect(c("log_score", "per_major", "d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score", "start_share", "lost"), names(m))) m[[n]][i] <- over(as.numeric(m[[n]][j]), as.numeric(m[[n]][i]), e)
  r$members <- m; r
}

# ---- the scorer ----
t0 <- proc.time()[[3L]]
G <- kua2b_gather(KN_STUDY, root, "u1", NULL); cells <- kua2b_cells(G$recs, KN_STUDY, NULL); G$recs <- lapply(G$recs, bl_rec)
M <- kum_map_gather(KN_STUDY, root, "u1"); M$counts <- bl_counts(M$counts); M$changes <- bl_changes(M$changes); M$dscores <- bl_scores(M$dscores); M$health <- bl_health(M$health)
F1 <- kum_score_tables(M, kub22_frame(G$recs, cells), kua2b_info(G$units))
unread <- function(x) if (is.null(x$state)) "-" else sum(x$state == "cannot be read")
cat("the scorer, real structure, made-up values of the new form:\n"); for (n in names(F1)) cat(sprintf("  %-14s rows %4d  rows that cannot be read %s\n", n, nrow(F1[[n]]), unread(F1[[n]])))
cat(sprintf("  %.0f s\n", proc.time()[[3L]] - t0)); rm(M, G); invisible(gc())

# ---- the second program ----
S <- new.env(parent = globalenv()); sys.source(file.path(KN_STUDY, "R", paste0("kn_ua_m2_second_Ver", A[3L], ".R")), S)
for (f in S$UM$libs[4:5]) if (!grepl("split_guard", f)) sys.source(file.path(KN_STUDY, f), globalenv())
C <- S$um_map_chunks(root); R <- S$um_map_records(root); meta <- C$meta; stopifnot(setequal(meta$dataset_id, S$um_map_table(root)$dataset_id))
counts <- bl_counts(C$counts); health <- bl_health(C$health[C$health$dataset_id %in% meta$dataset_id[meta$tried], , drop = FALSE])
F2 <- list(m2_map = S$um_m2_map(counts, meta), m2_map_by = S$um_m2_map_by(counts, meta), m2_changes = S$um_m2_changes(bl_changes(C$changes), meta), m2_guardrails = S$um_m2_guardrails(bl_scores(R$dscores), health))
cf <- file.path(KN_STUDY, S$UM$cells_fc); stopifnot(identical(kn_run2_sha256(cf), S$UM$cells_fc_sha)); ci <- S$um_cells_index(kl2g_read_plain(cf))
Ws <- lapply(stats::setNames(nm = c("true", "default")), function(rate) {
  t <- S$um_unit_table(root, rate); m <- S$um_fc_meta(t); recs <- lapply(S$um_unit_records(root, rate, t$dataset_id), bl_rec)
  long <- S$um_bind(lapply(recs, S$um_unit_members, cells = ci)); lapply(stats::setNames(nm = S$UM$sets), function(s) S$um_wide(long, m, s))
})
F2$m2_fc <- S$um_m2_fc(Ws); F2$m2_fc_by <- S$um_m2_fc_by(Ws); F2$m2_verdict <- S$um_verdict_table(S$um_verdict(F2$m2_map, F2$m2_guardrails, F2$m2_fc))
cat("the second program: rows", paste(names(F2), vapply(F2, nrow, 0L), collapse = ", "), "\n")

# ---- the two against each other, through files in a folder of the job that is removed ----
d <- tempfile("blind_"); dir.create(file.path(d, "a"), recursive = TRUE); dir.create(file.path(d, "b"))
for (n in names(F1)) kn_run2_write_tsv(F1[[n]], file.path(d, "a", paste0(n, ".tsv"))); for (n in names(F2)) S$um_write(F2[[n]], file.path(d, "b", paste0(n, ".tsv")))
res <- do.call(rbind, lapply(names(S$UM_KEYS), function(n) S$um_compare_table(n, S$um_tsv(file.path(d, "b", paste0(n, ".tsv"))), S$um_tsv(file.path(d, "a", paste0(n, ".tsv"))))))
unlink(d, recursive = TRUE)
print(res[, setdiff(names(res), "largest"), drop = FALSE], row.names = FALSE)
cat("already started:", file.exists(file.path(KN_STUDY, KUM$started)), "\nBLIND RUN DONE\n")
