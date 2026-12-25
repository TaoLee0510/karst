# test_kn_l2d_cpl_check103.R -- fix round L2D_C.6bfix (2026-12-20; Sonnet 5.5), finding 3 of audit L2D_C.6b: the comparator of note 10.3 (R/kn_l2d_cpl_check103.R) on SYNTHETIC stage-1 tables, in fresh processes as its job script calls it.
#   Rscript R/tests/test_kn_l2d_cpl_check103.R      (KN_L2D_C103_SCRATCH names the scratch folder, else tempdir())
# The fixtures are made here: made-up truth objects and made-up stored default records (both arms) in a mirror of stage 2's layout, and stage 1's tables written by stage 1's OWN functions (the original R/kn_l2d_lib_Ver3.R: l2d_dataset, l2d_view,
# l2d_terms, l2d_agg, l2d_base_value, l2d_cell_rows) for the groups iso, chr, ctx, bg-G and bg-MG, so that the comparator is judged against the code that wrote the numbers. What is tested:
#   1  the right tables: the verdict is PASS, item by item (dt, the list with rule 4, the majors, the number to 1e-12 for pool3 and bg-MG), item 4 is written, the data sets dropped for a fit reason are counted;
#   2  made to fail, one value changed in stage 1's tables each: a class, a stored unit left out, a dt, many major_check values, a base value, a cell median -- each is found, by the item it belongs to, and the verdict is FAIL;
#   3  the first inputs: missing arguments, an --out outside a stage-C label, a second summary into a folder that holds a verdict, a summary with a part missing.
# No data set, population, fit or table of the study is read.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_C103_SCRATCH", file.path(tempdir(), "c103_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
`%||%` <- function(a, b) if (is.null(a)) b else a
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_check103.R")) source(file.path(study, "R", f))
kn_split_guard_start()
orig <- new.env(); sys.source(file.path(study, "R", "kn_l2d_lib_Ver3.R"), envir = orig)          # stage 1's library as it is: the writer of the fixtures' tables
resolution <- "could not find function|object '[^']+' not found|unused argument|attempt to apply non-function|argument \".*\" is missing, with no default"

# ---- the mirror and the fixtures ----------------------------------------------------------------------------------------------------------------------
ms <- file.path(scratch, "mstudy"); dir.create(file.path(ms, "R"), recursive = TRUE)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R")))
dir.create(file.path(ms, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
dir.create(file.path(ms, "design", "tables"), recursive = TRUE); dir.create(file.path(ms, "log"))
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed"); mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
n_chr <- 12L; lab_of <- function(M) apply(M, 1L, paste, collapse = ".")
neighbours <- function(M, lo = 1L, hi = 4L) { out <- list(); for (c in seq_len(ncol(M))) for (d in c(-1L, 1L)) { X <- M; X[, c] <- X[, c] + d; out[[length(out) + 1L]] <- X[X[, c] >= lo & X[, c] <= hi, , drop = FALSE] }; unique(do.call(rbind, out)) }
mk_truth <- function(seed, wobble = 1) {
  set.seed(seed); fnd <- rep(2L, n_chr); at <- function(ch, d) { x <- fnd; x[ch] <- x[ch] + d; x }
  maj <- rbind(fnd, at(1L, 1L), at(2L, 1L)); mn <- rbind(at(3L, 1L), at(4L, 1L), at(5L, -1L), at(6L, -1L), at(7L, 1L), at(7L, -1L))
  cnt <- data.frame(k = c(lab_of(maj), lab_of(mn)), c0 = c(700, 150, 120, 0, 0, 0, 0, 0, 0), c1 = c(450, 300, 200, 2, 2, 2, 2, 1, 1), stringsAsFactors = FALSE)
  all_k <- unique(c(cnt$k, lab_of(neighbours(maj)))); K <- matrix(as.integer(do.call(rbind, strsplit(all_k, ".", fixed = TRUE))), ncol = n_chr)
  g <- matrix(rnorm(n_chr * 4L, 0, 0.05 * wobble), n_chr, 4L); rate <- apply(K, 1L, function(r) sum(g[cbind(seq_len(n_chr), r)])) + 0.2
  nodes <- data.frame(karyotype = all_k, count_t0 = 0, count_t1 = 0, rate = rate, multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  m <- match(cnt$k, nodes$karyotype); nodes$count_t0[m] <- cnt$c0; nodes$count_t1[m] <- cnt$c1
  list(nodes = nodes, summary = list(theta = 0.05), truth_valid = TRUE)
}
mk_fit <- function(truth, dom, arm, na_at = character(0)) {
  nodes <- truth$nodes; f <- stats::setNames(nodes$rate * 0 + 0.5 + 0.1 * seq_len(nrow(nodes)) %% 3, nodes$karyotype); f[na_at] <- NA_real_
  list(status = "ok", fit_id = paste0("fit_", arm), beta_given = if (arm == "oracle") 4.9e-4 else 5e-5, domain = dom, prediction_on = "nodes", prediction = data.frame(karyotype = names(f), fitness = unname(f), stringsAsFactors = FALSE), extra = list(), map = NULL)
}
R2 <- file.path(ms, "results", "run2")
write_obj <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv")) }
plan <- rbind(data.frame(g = "iso", n_base = 7L, per = 2L), data.frame(g = "chr", n_base = 7L, per = 2L), data.frame(g = "ctx", n_base = 7L, per = 2L), data.frame(g = "bg-G", n_base = 7L, per = 5L), data.frame(g = "bg-MG", n_base = 7L, per = 6L))
dt <- 26; rows <- list(); k <- 0L; U_all <- list(); DS_all <- list()
for (i in seq_len(nrow(plan))) for (b in seq_len(plan$n_base[i])) for (j in seq_len(plan$per[i])) {
  k <- k + 1L; g <- plan$g[i]; id <- sprintf("syn_%s_%02d_%d", gsub("-", "", g), b, j); tr <- mk_truth(2000L + k); dom <- kn_cpl_domain(kn_cpl_counts_of_nodes(tr$nodes))
  na_at <- if (k %% 5L == 0L) setdiff(dom$labels, dom$majors)[c(3L, 9L, 17L)] else character(0)            # every fifth data set: no prediction at some neighbours (rule 4 removes their triples)
  no_oracle <- id %in% c("syn_iso_01_1", "syn_bgMG_02_3")                                                        # two data sets without an oracle record: stage 1 drops them for a fit reason
  fo <- mk_fit(tr, dom$labels, "oracle", na_at); fd <- mk_fit(tr, dom$labels, "default", na_at)
  gen <- if (j %% 2L) "abm_karst" else "abm_alfak"
  write_obj(list(dataset_id = id, status = "ok", truth = tr), file.path(R2, "truths", "truth", "lit2", paste0(id, "__truth.rds")))
  if (!no_oracle) write_obj(fo, kn_run2_out_file(R2, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kn_run2_fit_id(id, "karst", "oracle", "default"))))
  write_obj(fd, kn_run2_out_file(R2, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kn_run2_fit_id(id, "karst", "default", "default"))))
  row <- data.frame(dataset_id = id, split = "development", base_seed = 7000L + b, group = g, condition_id = paste0("cond_", g), background = "MG", rate_id = "lit2", generator = gen, stringsAsFactors = FALSE)
  r <- orig$l2d_dataset(row, tr, list(oracle = if (no_oracle) NULL else fo, default = fd), list(oracle = NULL, default = NULL), NULL, dt, TRUE)
  DS_all[[k]] <- r$ds; if (!is.null(r$units)) U_all[[k]] <- r$units
  rows[[k]] <- data.frame(dataset_id = id, split = "development", cutoff_day = 126L, t0 = 100L, design_id = "T2-i2-d2", stringsAsFactors = FALSE)
}
design <- do.call(rbind, rows); fill <- function(l) { l <- Filter(Negate(is.null), l); cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
DS <- fill(DS_all); U <- fill(U_all)
ds_f <- file.path(ms, "design", "datasets_syn.tsv"); utils::write.table(design, ds_f, sep = "\t", quote = FALSE, row.names = FALSE)
# stage 1's tables, written as its group and assemble modes write them; the cells and bases of the four cells the comparator reads are made by stage 1's own l2d_cell_rows (the summarise step's call, for the main reading of one cell)
s1 <- file.path(ms, "results_hpc", "l2d", "l2d_cpl_syn", "s1ref"); sets <- orig$KL2D$group_sets
for (g in plan$g) { d <- DS[DS$group == g, , drop = FALSE]; u <- U[U$group == g, , drop = FALSE]; orig$l2d_write_tsv(d, file.path(s1, g, "l2d_datasets.tsv")); orig$l2d_write_tsv(orig$l2d_units_table(u), file.path(s1, g, "l2d_units.tsv.gz")) }
Uo <- U[U$arm == "oracle", , drop = FALSE]; Uo$base_id <- as.character(Uo$base_id); bl <- sort(unique(Uo$base_id), method = "radix"); bc <- match(Uo$base_id, bl); dc <- match(Uo$dataset_id, unique(Uo$dataset_id))
Vo <- orig$l2d_view(Uo, "primary"); To <- orig$l2d_terms(Vo); cell_rows <- list(); base_rows <- list()
for (gs in c("pool3", "bg-G", "bg-MG", "chr")) {
  ix <- which(Uo$group %in% sets[[gs]] & Uo$rate_id %in% orig$KL2D$rate_sets[["lit1-3"]]); kp <- c(group_set = gs, arm = "oracle", rate_set = "lit1-3", status = "primary", unit_set = "all")
  res <- orig$l2d_cell_rows(To, ix, bc, dc, bl, kp, "all", "all", "main"); id <- data.frame(group_set = gs, arm = "oracle", rate_set = "lit1-3", status = "primary", unit_set = "all", stratum = "all", level = "all", stringsAsFactors = FALSE)
  if (!is.null(res$cell)) { cell_rows[[gs]] <- cbind(id, res$cell); base_rows[[gs]] <- cbind(id, res$base) }
}
orig$l2d_write_tsv(do.call(rbind, cell_rows), file.path(s1, "summary", "l2d_cell.tsv")); orig$l2d_write_tsv(do.call(rbind, base_rows), file.path(s1, "summary", "l2d_base.tsv.gz"))
n_fitdrop <- sum(!DS$kept & DS$drop_reason %in% c("fit_missing_oracle")); n_units <- nrow(Uo)
cat(sprintf("     fixtures: %d data sets (%d kept, %d dropped for a missing oracle record), %d oracle-arm units, cells %s\n", nrow(DS), sum(DS$kept), n_fitdrop, n_units, paste(names(cell_rows), vapply(cell_rows, function(z) paste(z$n_base[z$measure == "m3_split"], collapse = ""), ""), sep = ":", collapse = " ")))
fresh <- function(args, where = ms) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(where, "R", "kn_l2d_cpl_check103.R")), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = "KN_STUDY="))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA")
lab <- file.path(ms, "results_hpc", "l2d", "l2d_cpl_syn")
run_all <- function(s1_dir, out, of = 2L, design_f = ds_f) {
  for (p in seq_len(of)) { r <- fresh(c("units", "--s1-dir", s1_dir, "--run2-root", R2, "--datasets", design_f, "--out", out, "--part", p, "--of", of)); if (r$status != 0L || grepl(resolution, r$out)) return(list(units = r, summary = NULL)) }
  list(units = r, summary = fresh(c("summary", "--s1-dir", s1_dir, "--out", out, "--of", of)))
}

cat("== 1. the right tables ==\n")
t0 <- Sys.time(); good <- run_all(s1, file.path(lab, "check103_good")); cat(sprintf("     comparator on %d data sets: %.0f s\n", nrow(DS), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
vf <- file.path(lab, "check103_good", "l2d_cpl_check103_verdict.txt"); vl <- if (file.exists(vf)) readLines(vf) else "(no verdict)"
ok(good$units$status == 0L && !grepl(resolution, good$units$out) && !is.null(good$summary) && good$summary$status == 0L && identical(vl[1L], "PASS"), sprintf("the verdict file reads PASS in line 1 (units exit %d, summary exit %d)", good$units$status, if (is.null(good$summary)) NA else good$summary$status))
if (!identical(vl[1L], "PASS")) { cat(paste(vl, collapse = "\n"), "\n"); cat(substr(good$summary$out %||% good$units$out, 1L, 2500L), "\n") }
it <- rd(file.path(lab, "check103_good", "l2d_cpl_check103_items.tsv")); dsr <- rd(file.path(lab, "check103_good", "l2d_cpl_check103_datasets.tsv")); i3 <- rd(file.path(lab, "check103_good", "l2d_cpl_check103_item3.tsv")); i4 <- rd(file.path(lab, "check103_good", "l2d_cpl_check103_item4.tsv"))
ok(all(it$pass) && setequal(it$item, 0:3), "items 0 (dt), 1 (the list), 2 (the majors) and 3 (the number) each pass")
ok(sum(dsr$status == "compared") == sum(DS$kept) && sum(dsr$status == "dropped_fit") == n_fitdrop && all(dsr$pass[dsr$status == "compared"]), sprintf("item 1: %d kept data sets compared, the pre-fit triples less rule 4 equal stage 1's stored units (class and informed side too); %d data sets dropped for a fit reason are counted", sum(dsr$status == "compared"), sum(dsr$status == "dropped_fit")))
ok(any(dsr$n_after_rule4 < dsr$n_prefit, na.rm = TRUE), "rule 4 removed triples in some data sets (made-up missing predictions): the comparison is not trivial")
ok(nrow(i3) == 4L && setequal(i3$cell, c("pool3", "bg-MG")) && all(i3$pass) && all(i3$max_diff_value <= 1e-12) && all(i3$n_base_stored >= 5L), sprintf("item 3: m3_split and m3_slope of pool3 and bg-MG recomputed on stage 1's stored units equal its cell and base values (largest base difference %.2g, bases %s)", max(i3$max_diff_value), paste(i3$n_base_stored, collapse = "/")))
ok(setequal(i4$cell, c("pool3", "bg-G", "bg-MG", "chr")) && all(is.finite(i4$difference[i4$n_base_pre >= 5L & i4$n_base_s1 >= 5L])) && any(grepl("^item 4|item 4 \\(M3pre", vl)), "item 4: M3pre, M3 and their difference are written for the main cell, bg-G, bg-MG and chr (no tolerance)")

cat("== 2. one value changed in stage 1's tables, each found ==\n")
cp <- function(name) { d <- file.path(lab, name); unlink(d, recursive = TRUE); tmpd <- file.path(scratch, paste0("cp_", name)); unlink(tmpd, recursive = TRUE); dir.create(tmpd); invisible(file.copy(s1, tmpd, recursive = TRUE)); stopifnot(file.rename(file.path(tmpd, "s1ref"), d)); d }
wr_tsv <- function(x, f) orig$l2d_write_tsv(x, f)
rdu <- function(f) orig$l2d_read_dev_tsv(f)
# a. a class, a stored unit left out, many major_check values, in one copy; a dt in the design table
s1a <- cp("s1_a"); fu <- file.path(s1a, "ctx", "l2d_units.tsv.gz"); ux <- rdu(fu); ia <- which(ux$arm == "oracle" & ux$class_p == "gain_only")[1L]; ux$class_p[ia] <- "loss_only"; ds_a <- ux$dataset_id[ia]
ib <- which(ux$arm == "oracle" & ux$dataset_id != ds_a)[1L]; ds_b <- ux$dataset_id[ib]; ux <- ux[-ib, , drop = FALSE]; wr_tsv(ux, fu)
fd_ <- file.path(s1a, "bg-G", "l2d_datasets.tsv"); dx <- rdu(fd_); dx$major_check[dx$kept][1:4] <- "differ"; wr_tsv(dx, fd_)
des2 <- design; des2$t0[des2$dataset_id == "syn_chr_03_2"] <- 115L; ds_f2 <- file.path(ms, "design", "datasets_syn2.tsv"); utils::write.table(des2, ds_f2, sep = "\t", quote = FALSE, row.names = FALSE)
ra <- run_all(s1a, file.path(lab, "check103_a"), design_f = ds_f2); va <- if (file.exists(file.path(lab, "check103_a", "l2d_cpl_check103_verdict.txt"))) readLines(file.path(lab, "check103_a", "l2d_cpl_check103_verdict.txt")) else "(none)"
ia_ <- rd(file.path(lab, "check103_a", "l2d_cpl_check103_items.tsv")); da <- rd(file.path(lab, "check103_a", "l2d_cpl_check103_datasets.tsv"))
ok(identical(va[1L], "FAIL") && ra$summary$status == 1L && !grepl(resolution, ra$summary$out), "the verdict file reads FAIL in line 1 and the summary exits 1")
ok(!ia_$pass[ia_$item == 0L] && da$dt_equal[da$dataset_id == "syn_chr_03_2"] == FALSE, "item 0: a data set whose cutoff_day - t0 of the study's table differs from stage 1's stored dt is found")
ok(!ia_$pass[ia_$item == 1L] && !da$pass[da$dataset_id == ds_a] && da$n_class_diff[da$dataset_id == ds_a] >= 1L && !da$pass[da$dataset_id == ds_b] && da$n_only_prefit[da$dataset_id == ds_b] >= 1L, sprintf("item 1: a changed class (%s) and a stored unit that is missing (%s) are each found, in their own data set", ds_a, ds_b))
ok(!ia_$pass[ia_$item == 2L] && sum(da$status == "left_out_major") >= 4L, sprintf("item 2: %d data sets whose major_check is not equal are left out of item 1; more than 1%% is a stop", sum(da$status == "left_out_major")))
# b. a base value of the main cell; c. the median of bg-MG
s1b <- cp("s1_b"); bx <- rd(file.path(s1b, "summary", "l2d_base.tsv.gz")); ib <- which(bx$group_set == "pool3" & bx$measure == "m3_split")[1L]; bx$value[ib] <- bx$value[ib] + 1e-6
orig$l2d_write_tsv(bx, file.path(s1b, "summary", "l2d_base.tsv.gz"))
s1c <- cp("s1_c"); cx <- rd(file.path(s1c, "summary", "l2d_cell.tsv")); ic <- which(cx$group_set == "bg-MG" & cx$measure == "m3_slope")[1L]; cx$median[ic] <- cx$median[ic] * (1 + 1e-6); wr_tsv(cx, file.path(s1c, "summary", "l2d_cell.tsv"))
for (v in c("b", "c")) { od <- file.path(lab, paste0("check103_", v)); dir.create(od); invisible(file.copy(file.path(lab, "check103_good", "parts"), od, recursive = TRUE)) }
rb <- fresh(c("summary", "--s1-dir", s1b, "--out", file.path(lab, "check103_b"), "--of", "2")); rc <- fresh(c("summary", "--s1-dir", s1c, "--out", file.path(lab, "check103_c"), "--of", "2"))
ib_ <- rd(file.path(lab, "check103_b", "l2d_cpl_check103_item3.tsv")); ic_ <- rd(file.path(lab, "check103_c", "l2d_cpl_check103_item3.tsv"))
ok(rb$status == 1L && readLines(file.path(lab, "check103_b", "l2d_cpl_check103_verdict.txt"))[1L] == "FAIL" && !ib_$pass[ib_$cell == "pool3" & ib_$measure == "m3_split"] && ib_$max_diff_value[ib_$cell == "pool3" & ib_$measure == "m3_split"] > 5e-7 && all(ib_$pass[!(ib_$cell == "pool3" & ib_$measure == "m3_split")]), "item 3: one base value of the main cell changed by 1e-6 is found, and only that row fails")
ok(rc$status == 1L && !ic_$pass[ic_$cell == "bg-MG" & ic_$measure == "m3_slope"] && ic_$max_diff_median[ic_$cell == "bg-MG" & ic_$measure == "m3_slope"] > 0 && all(ic_$pass[!(ic_$cell == "bg-MG" & ic_$measure == "m3_slope")]), "item 3: the median of the bg-MG cell changed by a relative 1e-6 is found, and only that row fails")

cat("== 3. the first inputs ==\n")
r <- fresh(c("units", "--out", file.path(lab, "x"))); ok(r$status == 1L && grepl("--s1-dir and --out are required", r$out) && !grepl(resolution, r$out), "units without --s1-dir: stops at its own first input")
r <- fresh(c("units", "--s1-dir", s1, "--run2-root", R2, "--datasets", ds_f, "--out", tempfile("outside"))); ok(r$status == 1L && grepl("not inside a stage-C label folder", r$out), "an --out outside a stage-C label folder is refused")
r <- fresh(c("summary", "--s1-dir", s1, "--out", file.path(lab, "check103_good"), "--of", "2")); ok(r$status == 1L && grepl("exists", r$out), "a second summary into a folder that holds a verdict is refused (never overwritten)")
dir.create(file.path(lab, "check103_part")); r <- fresh(c("summary", "--s1-dir", s1, "--out", file.path(lab, "check103_part"), "--of", "3")); ok(r$status == 1L && grepl("needs all 3 parts", r$out), "a summary with parts missing stops")
r <- fresh(c("bogus", "--s1-dir", s1, "--out", file.path(lab, "x"))); ok(r$status == 1L && grepl("usage", r$out), "an unknown mode stops with the usage")
r <- fresh(c("units", "--supersede", "--s1-dir", s1, "--out", file.path(lab, "x"))); ok(r$status == 1L && grepl("not accepted", r$out), "--supersede is refused")
r <- fresh(c("units", "--s1-dir", s1, "--out", file.path(lab, "x"))); ok(r$status == 1L && grepl("--run2-root and --datasets", r$out), "units without --run2-root and --datasets stops")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
