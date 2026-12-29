# Ver4 of R/tests/test_ua_m2_full_Ver3.R (sha256 ecc8242407bfa03c370106ae6816f33d7e154d438fc9551fdad9ea4d3197def3): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# test_ua_m2_full_Ver4.R -- made from results_local/ua/audit_m2_code/rehearse.R (sha256 92626ddec837dfbb3254453b2ab67c37c447cda1e90e4510d1494357d8db0b5b): fix round UA_M2.5, by UA_M2.3D (audit S4).
# Line UA, module M2: the scoring's tables at full shape (spec C7), on made-up numbers: 1,974 data sets (755, 1,011, 82, 126; 23, 15, 9 and 12 bases). The map records are written to
# files under tempdir() and read by the real reader kum_map_gather(); the unit records go through the real frame kub22_frame(); the tables come from kum_score_tables(), which the scoring
# calls. No real record is read; no value is that of any fit.
#
#   Rscript R/tests/test_ua_m2_full_Ver4.R       R_LIBS: a karst library and alfakR. One core. Under a minute.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_m2_lib_Ver4.R"))
kum_load(KT_STUDY)
for (f in c("R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R", "R/kn_ua_m2_check_Ver4.R")) sys.source(kt_code_path(f), globalenv())
t0 <- proc.time()[["elapsed"]]
set.seed(7)

# ---- the made-up data sets -----------------------------------------------------------------------------------------------------------------------------------
mk_ds <- function(set, n, nb, own) {
  k <- (seq_len(n) - 1L) %% nb + 1L
  data.frame(dataset_id = sprintf("%s_%04d", set, seq_len(n)), set = set, base = as.character(1000L + k), rate_id = if (own) paste0("lit", (k - 1L) %% 3L + 1L) else "lit2",
             group = if (!own) "cpl" else if (startsWith(set, "bg")) set else c("iso", "chr", "ctx")[(k - 1L) %% 3L + 1L], level = if (own) NA_character_ else c("str", "m0p50", "m0p25", "p0p00", "p0p25")[seq_len(n) %% 5L + 1L],
             event = if (own) NA_character_ else c("yes", "no")[seq_len(n) %% 2L + 1L], coupled = if (own) "no" else "yes", interval = c(11, 26, 70)[seq_len(n) %% 3L + 1L],
             ua_half = c("pilot", "x")[1L + (k > 5L)], stringsAsFactors = FALSE)
}
I <- rbind(mk_ds("own_pool3", 755L, 23L, TRUE), mk_ds("cpl_old15", 1011L, 15L, FALSE), mk_ds("bg-G", 82L, 9L, TRUE), mk_ds("bg-MG", 126L, 12L, TRUE))
I$pop <- ifelse(I$coupled == "yes", "cpl", "own")
# own data sets on which U3 was never fitted (no valid truth; a default fit failed): their U3 records are missing; one tried data set with a failed U3 fit
no_truth <- "own_pool3_0005"; no_u0 <- "own_pool3_0009"; u3_failed <- "own_pool3_0001"
four <- !(I$dataset_id %in% c(no_truth, no_u0, u3_failed))

# ---- the made-up map records, written as the map step writes them ---------------------------------------------------------------------------------------------
G <- merge(I, expand.grid(arm = c("oracle", "default"), form = c("U0", "U3"), stringsAsFactors = FALSE), by = NULL)
C <- do.call(rbind, lapply(c("event", "onesided"), function(ce) {
  y <- G; y$rule <- "four"; y$nodes <- "study"; y$cell <- ce
  key <- match(y$dataset_id, I$dataset_id)
  den <- if (ce == "event") ifelse(y$coupled == "no" & key %% 2L == 0L, 5L, 0L) else 3L + key %% 9L
  y$n_low_den <- den; y$n_sign_den <- den; y$n_low <- rbinom(nrow(y), den, 0.15); y$n_high <- if (ce == "event") 0L else pmin(den - y$n_low, rbinom(nrow(y), den, 0.1))
  y$n_sign <- rbinom(nrow(y), den, 0.1)
  y
}))
C <- C[C$dataset_id %in% I$dataset_id[four], c("dataset_id", "arm", "rule", "form", "nodes", "cell", "n_low_den", "n_low", "n_high", "n_sign_den", "n_sign")]
CH <- merge(I[four, ], expand.grid(arm = c("oracle", "default"), fault = c("E", "S", "W"), stringsAsFactors = FALSE), by = NULL)[, c("dataset_id", "arm", "fault")]
CH$n_elig <- 5L; CH$n_default <- 2L; CH$n_new_form <- 2L; CH$n_repaired <- 1L; CH$n_new <- 1L
D <- G; D$base_id <- D$base; D$fit_id <- paste(D$dataset_id, D$arm, D$form); D$status <- "ok"; D$truth_valid <- TRUE
n <- nrow(D)
for (v in c("spearman_d0", "edge_sign_accuracy_d1", "edge_rmse_rel_zero_d1", "det_share_called_base")) D[[v]] <- runif(n)
for (d in 0:2) { D[[paste0("n_nodes_d", d)]] <- 30L; D[[paste0("rmse_d", d)]] <- runif(n, 0.1, 0.2); D[[paste0("coverage95_d", d)]] <- runif(n, 0.8, 1) }
D$spearman_d0[5L] <- NA; D$edge_rmse_rel_zero_d1[9L] <- NA
D <- D[!(D$dataset_id == no_truth) & !(D$dataset_id == no_u0 & D$form == "U3"), c("dataset_id", "base_id", "base", "set", "arm", "form", "fit_id", "status", "truth_valid", "group", "rate_id", "interval",
                                                                                 grep("_d[0-9]$|_base$", names(D), value = TRUE))]
H <- G[, c("dataset_id", "set", "base", "arm", "form")]; H$status <- "ok"; H$convergence <- 0; H$seconds <- 10; H$t_fit <- 10
H$status[H$dataset_id %in% c(no_truth, no_u0) & H$form == "U3"] <- "missing"
H$status[H$dataset_id == no_u0 & H$form == "U0" & H$arm == "default"] <- "fit_error"
H$status[H$dataset_id == u3_failed & H$form == "U3"] <- "fit_error"
M0 <- I[, c("dataset_id", "pop", "set", "base", "rate_id", "group", "level")]
M0$status <- ifelse(M0$dataset_id == no_truth, "truth_invalid", "ok")
for (fo in c("u0", "u3")) for (a in c("oracle", "default")) M0[[paste0("st_", fo, "_", a)]] <- H$status[match(paste(M0$dataset_id, a, toupper(fo)), paste(H$dataset_id, H$arm, H$form))]
M0$four <- four

TMP <- file.path(tempdir(), "ua_m2_full"); root <- file.path(TMP, "results_hpc", "ua", "ua_s3m2_20261228"); dir.create(file.path(root, "tables"), recursive = TRUE)
tsv <- function(x, f) utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
dir.create(file.path(TMP, "design", "tables"), recursive = TRUE)
tsv(data.frame(population_id = "pop_1", split = "development"), file.path(TMP, "design", "tables", "populations.tsv"))
tsv(data.frame(dataset_id = c(I$dataset_id, "kt_sealed"), split = c(rep("development", nrow(I)), "sealed")), file.path(TMP, "design", "tables", "datasets.tsv"))
tsv(data.frame(bias_dataset_id = "kt_bias", split = "sealed"), file.path(TMP, "design", "tables", "datasets_bias.tsv"))
tsv(data.frame(landscape_id = "kt_land", split = "sealed"), file.path(TMP, "design", "tables", "landscapes.tsv"))
source(file.path(KT_STUDY, "R", "kn_split_guard.R"))
kn_split_guard_start(tables_dir = file.path(TMP, "design", "tables"))

tabs <- lapply(c(own = "own", cpl = "cpl"), function(p) {
  x <- I[I$pop == p, ]
  data.frame(task = as.integer(ceiling(seq_len(nrow(x)) / KUM$map_chunk)), dataset_id = x$dataset_id, pop = p, split = "development", stringsAsFactors = FALSE)
})
names_of <- paste0("tasks_ua_m2_map_", names(tabs), ".tsv")
for (i in seq_along(tabs)) tsv(tabs[[i]], file.path(root, "tables", names_of[i]))
tsv(data.frame(role = c("root", "output", "output"), file = c(root, names_of), sha256 = c("NA", vapply(file.path(root, "tables", names_of), kn_run2_sha256, "", USE.NAMES = FALSE))),
    file.path(root, "tables", "ua_s2a2_manifest_main.tsv"))
man_sha <- kn_run2_sha256(kub22_manifest_file(root, "main"))
code <- kum_map_hash(KT_STUDY)
part <- function(x, ids) { y <- x[x$dataset_id %in% ids, , drop = FALSE]; if (nrow(y)) y else NULL }
for (p in names(tabs)) for (k in sort(unique(tabs[[p]]$task))) {
  ids <- tabs[[p]]$dataset_id[tabs[[p]]$task == k]
  invisible(kt_store(kum_map_file(root, "u1", p, k), list(format = "ua_m2_map_v1", pop = p, task = k, datasets = ids, meta = part(M0, ids), health = part(H, ids), counts = part(C, ids),
                                                          changes = part(CH, ids), dscores = part(D, ids), code_hash = code, manifest_sha = man_sha)))
}

# ---- the made-up unit records and data set table of the forecast ----------------------------------------------------------------------------------------------
arms <- list(true = c("K0", "N", "T", "F1b-m", "G3"), default = paste0(c("K0", "N", "F1b-m", "G3"), "+default"))
members <- lapply(stats::setNames(names(arms), names(arms)), function(fit) {
  m <- expand.grid(horizon = c(11, 26, 70), arm = arms[[fit]], stringsAsFactors = FALSE)
  m$engine <- "abm5"; m$fit <- fit; m$scored <- TRUE; m$status <- "ok"; m$fm_ok <- TRUE; m$n_live <- 5L; m$n_draw <- 5L
  m
})
recs <- unlist(lapply(seq_len(nrow(I)), function(i) lapply(names(arms), function(fit) {
  m <- members[[fit]]; n <- nrow(m)
  m$log_score <- -rexp(n); if (runif(1L) < 0.03) m$log_score[sample.int(n, 1L)] <- NA_real_
  for (q in c("per_major", "d_true", "d_all", "d_own", "d_still", "d_true_own", "d_score", "start_share", "lost")) m[[q]] <- runif(n)
  list(dataset_id = I$dataset_id[i], pilot_set = I$set[i], base_seed = I$base[i], design_id = "T2-i1-d1", condition_id = "c1", generator = "made_up", rate_id = I$rate_id[i], n_major = 3L,
       truth_valid = c(`11` = TRUE, `26` = TRUE, `70` = TRUE), members = m)
})), recursive = FALSE)
units <- data.frame(dataset_id = I$dataset_id, pilot_set = I$set, ua_half = I$ua_half, coupled = I$coupled, group = I$group, rate_id = I$rate_id, level = I$level, event = I$event,
                    unit_label = "u", unit_row_id = I$dataset_id, unit_sha = "x", stringsAsFactors = FALSE)

# ---- read and score --------------------------------------------------------------------------------------------------------------------------------------------
kt_block("the tables of the scoring at full shape", {
  M <- kum_map_gather(KT_STUDY, root, "u1")
  kt_ok("the map reader reads every task: all data sets; the data sets on which U3 was never fitted are left out of the failed-fit counts", nrow(M$meta) == 1974L && length(unique(M$health$dataset_id)) == 1972L &&
        !any(c(no_truth, no_u0) %in% M$health$dataset_id) && !any(M$health$status == "missing"))
  W <- kub22_frame(recs)
  F <- kum_score_tables(M, W, kua2b_info(units), n_boot = 400L)
  kt_ok("the seven tables", identical(names(F), c("m2_map", "m2_map_by", "m2_changes", "m2_guardrails", "m2_fc", "m2_fc_by", "m2_verdict")) && all(vapply(F, function(x) nrow(x) > 0L, NA)))
  cat("rows:", paste(names(F), vapply(F, nrow, 0L), collapse = ", "), "\n")
  kt_ok("the row counts of the six tables of fixed shape are those of the audit's rehearsal", identical(unname(vapply(F[1:6], nrow, 0L)), c(13L, 130L, 18L, 64L, 16L, 190L)))
  kt_ok("13 readings of the map on 23 and 15 bases", nrow(F$m2_map) == 13L && all(F$m2_map$n_bases[F$m2_map$set == "cpl_old15"] == 15L) && all(F$m2_map$n_bases[F$m2_map$set == "own_pool3" & F$m2_map$fault != "E"] == 23L))
  fc <- F$m2_fc[F$m2_fc$kind == "log_score", ]
  kt_ok("the forecast on 23, 15, 9 and 12 bases, both rates", nrow(fc) == 8L && identical(as.integer(fc$n_base[match(KUM$sets, fc$set)]), unname(KUM$bases[KUM$sets])))
  h <- F$m2_guardrails[F$m2_guardrails$measure == "failed fits, G3 minus default" & F$m2_guardrails$set == "own_pool3" & F$m2_guardrails$rate == "true", ]
  kt_ok("one failed U3 fit on a data set where both forms were tried is counted and breaks N-c", h$value == 1 && h$state == "broken")
  kt_ok("a verdict", F$m2_verdict$item[1L] == "verdict" && F$m2_verdict$value[1L] %in% c("does not pass", "not decided", "passes on development data"))
  f <- kum_map_file(root, "u1", "cpl", 1L)
  kt_altered(f, function(r) { r$health$status[r$health$form == "U3"][1L] <- "missing"; r }, function(sha) kt_stops("a missing U3 record of a tried data set stops the reader", kum_map_gather(KT_STUDY, root, "u1"), "STOP: 1 fit record"))
})

cat(sprintf("time %.0f s\n", proc.time()[["elapsed"]] - t0))
quit(status = as.integer(kt_done() > 0L))
