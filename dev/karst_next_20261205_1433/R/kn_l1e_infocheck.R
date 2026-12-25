# kn_l1e_infocheck.R -- second checker of the toy's information table (design/D1e_FORM_P4_table.md r1, section 7, "Second checker").
# Agent OL1E_2_3_info_check. Written from the specification only; the builder's script is not read.
# Rscript R/kn_l1e_infocheck.R --stage1-label L --builder-label B --label NAME
#   Reads (development rows only, through the split guard): the stage-1 l1e_datasets.tsv and l1e_edges.tsv.gz, the design table, the task
#   tables, the truth objects and KARST fit records of the stage-1 data sets, and the builder's state file l1e_toy_states.tsv.gz.
#   Writes under <KN_OUT>/run2/l1e_toy/NAME/ : information_classes_check.tsv, side_check.tsv, states_check.tsv.gz, compare.txt, checks.txt.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) { i <- match(k, a); if (is.na(i) || i == length(a)) stop("missing ", k, call. = FALSE); a[i + 1L] }
s1 <- opt("--stage1-label"); bl <- opt("--builder-label"); label <- opt("--label")
for (v in c(s1, bl, label)) if (!grepl("^[A-Za-z0-9_.-]+$", v)) stop("bad label", call. = FALSE)
groups <- c("iso", "chr", "ctx")
f_design <- file.path(KN_STUDY, "design", "tables", "datasets.tsv")
f_tabs <- file.path(KN_STUDY, "results", "run2", "tables", c("tasks_run2_fit_baseline.tsv", "tasks_run2_fit_d4.tsv", "tasks_d4b_fit_ol1b.tsv"))
s1dir <- file.path(KN_STUDY, "results", "run2", "l1e", s1)
f_bstates <- file.path(KN_STUDY, "results", "run2", "l1e_toy", bl, "l1e_toy_states.tsv.gz")
tabs <- lapply(f_tabs, kn_split_guard_start)                                        # (3) tables through the guard, LAST setup step
design <- kn_split_guard_start(f_design)
dsl <- lapply(groups, function(g) kn_split_guard_start(file.path(s1dir, g, "l1e_datasets.tsv")))
names(dsl) <- groups
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active", call. = FALSE)
odir <- file.path(KN_STUDY, "results", "run2", "l1e_toy", label)
if (dir.exists(odir)) stop("output folder exists: ", odir, call. = FALSE)
dir.create(odir, recursive = TRUE)
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
note("info check %s, stage-1 label %s, builder label %s, %s", label, s1, bl, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
code_hash <- vapply(file.path(KN_STUDY, "R", c("kn_l1e_infocheck.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R", "kn_run2_lib.R", "kn_measures.R")), function(f) digest::digest(file = f, algo = "sha256"), "")
note("code sha256: %s", paste(basename(names(code_hash)), substr(code_hash, 1, 12), collapse = " "))

# ---- the package (self probability) ----
suppressPackageStartupMessages(loadNamespace("karst", lib.loc = file.path(KN_STUDY, "lib_d2_base")))
pself_pkg <- get("sparse_joint_self_probability", envir = asNamespace("karst"))
kern_pkg <- get("sparse_division_kernel", envir = asNamespace("karst"))
BETA <- 5e-5; BIRTH <- 1; MINCELL <- 20L
note("karst namespace from lib_d2_base loaded; beta default arm %g, birth rate %g per day, small cell < %d", BETA, BIRTH, MINCELL)

# ---- the data sets of stage 1 (development rows; one row per data set) ----
for (g in groups) note("l1e_datasets.tsv %s: %d rows, columns: %s", g, nrow(dsl[[g]]), paste(names(dsl[[g]]), collapse = ","))
DS <- do.call(rbind, lapply(groups, function(g) {
  d <- dsl[[g]]; stopifnot(all(c("dataset_id", "rate_id", "truth_valid") %in% names(d)))
  u <- d[!duplicated(d$dataset_id), c("dataset_id", "rate_id"), drop = FALSE]
  tv <- tapply(as.character(d$truth_valid), d$dataset_id, function(x) paste(sort(unique(x)), collapse = "/"))
  u$truth_valid_chr <- unname(tv[u$dataset_id]); u$group <- g; u
}))
note("stage-1 development data sets: %d (iso %d, chr %d, ctx %d); truth_valid values: %s", nrow(DS), sum(DS$group == "iso"), sum(DS$group == "chr"), sum(DS$group == "ctx"),
     paste(names(table(DS$truth_valid_chr)), table(DS$truth_valid_chr), collapse = ", "))
if (anyDuplicated(DS$dataset_id)) stop("a data set in two groups", call. = FALSE)
DS <- DS[order(DS$dataset_id, method = "radix"), , drop = FALSE]; rownames(DS) <- NULL
# dt from the guarded design row
dd <- design[match(DS$dataset_id, design$dataset_id), , drop = FALSE]
if (anyNA(dd$dataset_id)) stop("a stage-1 data set has no design row", call. = FALSE)
DS$dt <- as.numeric(dd$cutoff_day) - as.numeric(dd$t0)
if (!all(DS$dt %in% c(11, 26, 70))) stop("dt outside {11, 26, 70}", call. = FALSE)
note("dt = cutoff_day - t0 in days: 11: %d, 26: %d, 70: %d (assert: all in {11, 26, 70})", sum(DS$dt == 11), sum(DS$dt == 26), sum(DS$dt == 70))

# ---- KARST fit records of each data set ----
FT <- do.call(rbind, lapply(tabs, function(t) { t <- t[t$kind == "fit" & t$method == "karst" & t$n_tp == 2L, c("dataset_id", "row_id", "method", "arm", "variant", "rate_id"), drop = FALSE]; t }))
FT <- FT[FT$dataset_id %in% DS$dataset_id & !duplicated(FT$row_id), , drop = FALSE]
vorder <- c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b")
FT <- FT[FT$variant %in% vorder, , drop = FALSE]
FT$vo <- match(FT$variant, vorder); FT$ao <- match(FT$arm, c("default", "oracle", "both"), nomatch = 9L)
FT <- FT[order(FT$dataset_id, FT$vo, FT$ao, FT$row_id, method = "radix"), , drop = FALSE]
note("KARST fit rows planned for these data sets: %d; data sets with none: %d", nrow(FT), sum(!(DS$dataset_id %in% FT$dataset_id)))
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
rd <- function(f) { kn_run2_assert_guard(); readRDS(f) }
ex2 <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
fit_file <- function(rid, rate_id) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = rid))
truth_file <- function(id, rate_id) kn_run2_out_file(run2_root, list(kind = "truth", method = "truth", rate_id = rate_id, row_id = paste0(id, "__truth")))
getp <- function(x, ...) { for (k in c(...)) { if (is.null(x)) return(NULL); x <- x[[k, exact = TRUE]] }; x }

# ---- one data set ----
major_node <- function(nd) {
  d0 <- sum(nd$count_t0); d1 <- sum(nd$count_t1); tot <- nd$count_t0 + nd$count_t1
  sh <- pmax(nd$count_t0 / d0, nd$count_t1 / d1); el <- sh >= 0.01 & tot >= 3
  if (!any(el)) el <- tot == max(tot)
  as.character(nd$karyotype)[el]
}
info_class <- function(c) ifelse(c <= 4, "2-4", ifelse(c <= 19, "5-19", "20+"))
status_log <- list(); dom_diff <- 0L; ref_diff <- 0L; state_rows <- list(); dom_rows <- list(); strict_diff <- 0L; bdiff <- 0L; pself_maxdiff <- 0
n_total <- nrow(DS)
for (i in seq_len(n_total)) {
  id <- DS$dataset_id[i]; rate_id <- DS$rate_id[i]; kn_run2_assert_guard()
  st <- list(dataset_id = id, group = DS$group[i], truth_valid = identical(DS$truth_valid_chr[i], "TRUE"), has_ok = FALSE, has_oracle = FALSE, ref_ok = NA, nstates = 0L)
  if (!st$truth_valid) { status_log[[i]] <- st; next }
  rows <- FT[FT$dataset_id == id, , drop = FALSE]
  dom <- NULL; nmaj <- NA_integer_; oref <- NULL; bval <- NULL
  for (k in seq_len(nrow(rows))) {
    f <- fit_file(rows$row_id[k], rate_id); if (!ex2(f)) next
    r <- rd(f)
    if (!identical(r[["status", exact = TRUE]], "ok")) next
    d <- as.character(unlist(r[["domain", exact = TRUE]]))
    if (length(d)) { if (is.null(dom)) dom <- d else if (!identical(dom, d)) dom_diff <- dom_diff + 1L }
    od <- getp(r, "extra", "oracle", "domain")
    if (!is.null(od)) {
      if (is.na(nmaj) && length(od[["n_major", exact = TRUE]])) nmaj <- as.integer(od[["n_major"]])
      if (is.null(oref)) oref <- as.character(od[["reference", exact = TRUE]])
      if (is.null(bval) && length(od[["birth_rate", exact = TRUE]])) bval <- as.numeric(od[["birth_rate"]])
    }
    if (!(isTRUE(getp(r, "extra", "not_defined"))) && !is.null(r[["prediction", exact = TRUE]])) NULL else strict_diff <- strict_diff + 1L
  }
  st$has_ok <- !is.null(dom); st$has_oracle <- !is.na(nmaj)
  if (!st$has_ok) { status_log[[i]] <- st; next }
  if (!is.null(bval) && abs(bval - BIRTH) > 1e-12) bdiff <- bdiff + 1L
  tr <- rd(truth_file(id, rate_id)); if (!identical(tr$truth$dataset_id, id)) stop("truth object of another data set: ", id, call. = FALSE)
  nd <- tr$truth$nodes; lab <- as.character(nd$karyotype); c0 <- nd$count_t0; c1 <- nd$count_t1
  cn <- stats::setNames(c0 + c1, lab); cd <- unname(cn[dom]); cd[is.na(cd)] <- 0
  r_lab <- dom[which(cd == max(cd))[1L]]
  if (!is.null(oref) && !identical(oref, r_lab)) ref_diff <- ref_diff + 1L
  rate_ref <- nd$rate[match(r_lab, lab)]
  st$ref_ok <- is.finite(rate_ref)
  mn <- major_node(nd)
  mrec <- if (!is.na(nmaj)) dom[seq_len(min(nmaj, length(dom)))] else NULL
  majors <- if (is.null(mrec)) mn else mrec
  # domain-level counts (all domain states, nodes or not)
  inode <- match(dom, lab)
  dc0 <- ifelse(is.na(inode), 0, c0[inode]); dc1 <- ifelse(is.na(inode), 0, c1[inode])
  dseen <- ifelse(dc0 > 0 & dc1 > 0, "both", ifelse(dc0 > 0, "first", ifelse(dc1 > 0, "second", "none")))
  dom_rows[[i]] <- data.frame(dataset_id = id, group = DS$group[i], major = dom %in% majors, seen = dseen, stringsAsFactors = FALSE)
  if (!st$ref_ok) { status_log[[i]] <- st; next }
  # states: domain labels that are nodes
  js <- which(!is.na(inode)); L <- dom[js]; k <- inode[js]
  K <- km_parse_karyotypes(L)
  p1 <- as.numeric(pself_pkg(K, BETA)); p2 <- exp(kern_pkg(K, BETA)$log_self)
  pself_maxdiff <- max(pself_maxdiff, max(abs(p1 - p2) / p2))
  a0 <- c0[k]; a1 <- c1[k]; dt <- DS$dt[i]
  both <- a0 > 0 & a1 > 0
  I <- ifelse(both, dt^2 * a0 * a1 / (a0 + a1), 0)
  rate <- nd$rate[k]
  lvl <- BIRTH + rate - rate_ref
  net <- (2 * p1 - 1) * lvl
  noNet <- both & !(is.finite(lvl) & lvl > 0)
  lam <- ifelse(both & !noNet, I * net^2, NA_real_)
  elig <- both & is.finite(lam) & lam > 0
  st$nstates <- sum(elig)
  state_rows[[i]] <- data.frame(dataset_id = id, group = DS$group[i], dt = dt, label = L, c0 = a0, c1 = a1, major = L %in% majors, info_class = info_class(a0 + a1),
    seen = ifelse(both, "both", ifelse(a0 > 0, "first", ifelse(a1 > 0, "second", "none"))), info_index = I, ref = r_lab, rate = rate, rate_ref = rate_ref, p_self = p1,
    birth_rate = BIRTH, net_model = ifelse(both, net, NA_real_), lambda = lam, eligible = elig, left_out = ifelse(!both, "not_both", ifelse(noNet, "no_net", "")),
    major_check = if (is.null(mrec)) "no_record" else if (setequal(mrec, mn)) "equal" else if (all(mrec %in% mn)) "record_subset" else "differ", stringsAsFactors = FALSE)
  status_log[[i]] <- st
  if (i %% 200L == 0L) cat(sprintf("  %d of %d data sets\n", i, n_total))
}
SL <- do.call(rbind, lapply(status_log, function(s) data.frame(dataset_id = s$dataset_id, group = s$group, truth_valid = s$truth_valid, has_ok = s$has_ok, has_oracle = s$has_oracle,
                                                                ref_ok = if (is.na(s$ref_ok)) NA else s$ref_ok, nstates = s$nstates, stringsAsFactors = FALSE)))
note("read all %d data sets. domain differs between records of a data set: %d; reference differs from an oracle record's: %d; birth_rate of an oracle record not %g: %d",
     n_total, dom_diff, ref_diff, BIRTH, bdiff)
note("records with status ok but no prediction or not_defined (stricter stage-1 status): %d (informational)", strict_diff)
note("package self probability vs the kernel's exp(log_self): largest relative difference %.3g", pself_maxdiff)
# drop reasons in order: truth_valid, record with status ok, reference with finite rate
SL$reason <- ifelse(!SL$truth_valid, "truth_invalid", ifelse(!SL$has_ok, "no_ok_record", ifelse(!(SL$ref_ok %in% TRUE), "ref_rate", "")))
inset <- SL$reason == ""
note("data sets in the set: %d of %d; dropped: truth_invalid %d, no_ok_record %d, ref_rate %d", sum(inset), nrow(SL), sum(SL$reason == "truth_invalid"), sum(SL$reason == "no_ok_record"), sum(SL$reason == "ref_rate"))
for (g in groups) note("  group %s: n %d, truth_invalid %d, no_ok_record %d, ref_rate %d, no_oracle_record_kept %d", g, sum(SL$group == g), sum(SL$group == g & SL$reason == "truth_invalid"),
                       sum(SL$group == g & SL$reason == "no_ok_record"), sum(SL$group == g & SL$reason == "ref_rate"), sum(SL$group == g & inset & !SL$has_oracle))
ST <- do.call(rbind, state_rows)
ST <- ST[order(ST$dataset_id, ST$label, method = "radix"), , drop = FALSE]; rownames(ST) <- NULL
write_gz <- function(x, f) { con <- gzfile(f, "w"); utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con) }

# ---- weights, cells, quantiles (section 5) ----
wquant <- function(val, ids, labs, w, p) {
  o <- order(val, ids, labs, method = "radix"); v <- val[o]; cw <- cumsum(w[o]); tot <- sum(w)
  vapply(p, function(pp) v[which(cw / tot >= pp - 1e-9)[1L]], 0)
}
aggregate_table <- function(S) {   # S: data frame with dataset_id, label, major(lgl), info_class, lambda, eligible(lgl), group
  S <- S[S$eligible, , drop = FALSE]
  Nd <- table(S$dataset_id); S$w <- 1 / as.numeric(Nd[S$dataset_id])
  S$state_class <- ifelse(S$major, "major", "non_major")
  S$cell <- paste(S$state_class, S$info_class)
  cells <- expand.grid(info_class = c("2-4", "5-19", "20+"), state_class = c("major", "non_major"), stringsAsFactors = FALSE)[, c("state_class", "info_class")]
  cells <- cells[order(match(cells$state_class, c("major", "non_major")), match(cells$info_class, c("2-4", "5-19", "20+"))), ]
  cells$n <- vapply(seq_len(nrow(cells)), function(j) sum(S$state_class == cells$state_class[j] & S$info_class == cells$info_class[j]), 0L)
  cells$kept <- cells$n >= MINCELL
  S$kept <- cells$kept[match(paste(S$state_class, S$info_class), paste(cells$state_class, cells$info_class))]
  tot_kept <- sum(S$w[S$kept])
  out <- list()
  for (j in which(cells$kept)) {
    s <- S[S$state_class == cells$state_class[j] & S$info_class == cells$info_class[j], , drop = FALSE]
    q <- wquant(s$lambda, s$dataset_id, s$label, s$w, c(.05, .25, .5, .75, .95))
    out[[length(out) + 1L]] <- data.frame(state_class = cells$state_class[j], info_class = cells$info_class[j], share = sum(s$w) / tot_kept,
      lambda_q05 = q[1], lambda_q25 = q[2], lambda_q50 = q[3], lambda_q75 = q[4], lambda_q95 = q[5], stringsAsFactors = FALSE)
  }
  list(table = do.call(rbind, out), cells = cells, S = S)
}
fmt_table <- function(tb) {
  o <- tb; o$share <- sprintf("%.12f", tb$share)
  for (k in grep("^lambda_q", names(tb), value = TRUE)) o[[k]] <- format(signif(tb[[k]], 8), digits = 8, scientific = FALSE, trim = TRUE)
  o
}
A <- aggregate_table(ST)
note("eligible states %d in %d data sets; data sets in the set with N_d = 0: %d", sum(ST$eligible), length(unique(ST$dataset_id[ST$eligible])), sum(inset) - length(unique(ST$dataset_id[ST$eligible])))
for (j in seq_len(nrow(A$cells))) note("  cell %s / %s: %d eligible states, kept %s", A$cells$state_class[j], A$cells$info_class[j], A$cells$n[j], A$cells$kept[j])
tbl <- A$table
note("kept cells %d; share sum %.15f", nrow(tbl), sum(tbl$share))
utils::write.table(fmt_table(tbl), file.path(odir, "information_classes_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(tbl, file.path(odir, "information_classes_check_full.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
write_gz(ST, file.path(odir, "states_check.tsv.gz"))

# ---- side items (own computation, same long layout as the specification's list) ----
sd <- list(); add <- function(section, sc, ic, grp, item, value) sd[[length(sd) + 1L]] <<- data.frame(section = section, state_class = sc, info_class = ic, group = grp, item = item, value = as.character(value), stringsAsFactors = FALSE)
S <- A$S
for (g in c(groups, "all")) for (j in seq_len(nrow(A$cells))) {
  sc <- A$cells$state_class[j]; ic <- A$cells$info_class[j]
  s <- S[S$state_class == sc & S$info_class == ic & (g == "all" | S$group == g), , drop = FALSE]
  add("cell_group", sc, ic, g, "n_eligible", nrow(s)); add("cell_group", sc, ic, g, "n_datasets", length(unique(s$dataset_id)))
  add("cell_group", sc, ic, g, "sum_w", sum(s$w)); add("cell_group", sc, ic, g, "lambda_min", if (nrow(s)) min(s$lambda) else NA); add("cell_group", sc, ic, g, "lambda_max", if (nrow(s)) max(s$lambda) else NA)
}
DR <- do.call(rbind, dom_rows); DR <- DR[DR$dataset_id %in% SL$dataset_id[inset], , drop = FALSE]
for (sc in c("major", "non_major")) {
  d <- DR[DR$major == (sc == "major"), ]
  add("domain_states", sc, "", "all", "n_domain_states", nrow(d))
  for (sn in c("none", "first", "second")) { n <- sum(d$seen == sn); add("domain_states", sc, "", "all", paste0("n_seen_", sn), n)
    add("domain_states", sc, "", "all", paste0("share_of_class_seen_", sn), n / nrow(d)); add("domain_states", sc, "", "all", paste0("share_of_all_seen_", sn), n / nrow(DR)) }
  add("domain_states", sc, "", "all", "n_seen_both", sum(d$seen == "both"))
}
add("domain_states", "", "", "all", "n_domain_states_all", nrow(DR)); add("domain_states", "", "", "all", "n_I0_all", sum(DR$seen != "both")); add("domain_states", "", "", "all", "share_I0_all", mean(DR$seen != "both"))
for (g in c(groups, "all")) { s <- ST[g == "all" | ST$group == g, ]; nb <- sum(s$seen == "both"); nn <- sum(s$left_out == "no_net")
  add("no_net", "", "", g, "n_both", nb); add("no_net", "", "", g, "n_no_net", nn); add("no_net", "", "", g, "share_no_net", nn / nb) }
for (g in groups) { x <- SL[SL$group == g, ]; add("datasets", "", "", g, "n_datasets", nrow(x)); add("datasets", "", "", g, "truth_invalid", sum(x$reason == "truth_invalid"))
  add("datasets", "", "", g, "no_ok_record", sum(x$reason == "no_ok_record")); add("datasets", "", "", g, "ref_rate", sum(x$reason == "ref_rate"))
  add("datasets", "", "", g, "no_oracle_record_kept", sum(x$reason == "" & !x$has_oracle)) }
nd0 <- sum(inset) - length(unique(ST$dataset_id[ST$eligible]))
add("datasets", "", "", "all", "n_datasets_stage1", nrow(SL)); add("datasets", "", "", "all", "n_datasets_in_set", sum(inset)); add("datasets", "", "", "all", "n_datasets_Nd0", nd0)
E <- S; nb <- E$net_model / BIRTH
qq <- wquant(nb, E$dataset_id, E$label, E$w, c(.05, .5, .95))
add("net_over_b", "", "", "all", "min", min(nb)); add("net_over_b", "", "", "all", "q05_weighted", qq[1]); add("net_over_b", "", "", "all", "q50_weighted", qq[2])
add("net_over_b", "", "", "all", "q95_weighted", qq[3]); add("net_over_b", "", "", "all", "max", max(nb)); add("net_over_b", "", "", "all", "min_2P_minus_1", min(2 * E$p_self - 1))
SD <- do.call(rbind, sd)
utils::write.table(SD, file.path(odir, "side_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
note("net/b: min %.6g, max %.6g; smallest 2P-1 %.6g; major_check among eligible: %s", min(nb), max(nb), min(2 * E$p_self - 1), paste(names(table(S$major_check)), table(S$major_check), collapse = ", "))
note("selection of 20 for the p4check sample follows below")

# ---- the 20-data-set draw (section 7, task 2) ----
sha <- digest::digest("L1E_TOY_v1|p4check", algo = "sha256", serialize = FALSE)
set.seed(strtoi(substr(sha, 1, 7), 16L))
ids_pos <- sort(unique(S$dataset_id))
samp <- sample(ids_pos, 20)
note("p4check seed from sha %s: %d; sample (20 of %d data sets with N_d > 0): %s", substr(sha, 1, 16), strtoi(substr(sha, 1, 7), 16L), length(ids_pos), paste(samp, collapse = " "))
writeLines(samp, file.path(odir, "sample20.txt"))

# ---- compare with the builder's state file (read through the guard; task 1 and the sample) ----
cmp <- character(0); cn_ <- function(...) { s <- sprintf(...); cmp <<- c(cmp, s); cat(s, "\n", sep = "") }
kn_run2_assert_guard()
B <- kn_split_guard_start(f_bstates)
cn_("builder states: %d rows (development rows), columns: %s", nrow(B), paste(names(B), collapse = ","))
B$eligible <- as.logical(B$eligible)
# task 1: recompute the table from the builder's rows
B2 <- data.frame(dataset_id = B$dataset_id, label = B$label, major = as.logical(B$major), info_class = as.character(B$info_class), lambda = as.numeric(B$lambda),
                 eligible = (as.character(B$seen) == "both") & is.finite(as.numeric(B$lambda)) & as.numeric(B$lambda) > 0, group = B$group, stringsAsFactors = FALSE)
cn_("builder eligible flag vs recomputed (seen both, lambda finite > 0): %d rows differ", sum(B2$eligible != B$eligible))
A2 <- aggregate_table(B2)
write.table(fmt_table(A2$table), file.path(odir, "information_classes_from_builder_states.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cn_("table from the builder's state file: %d rows; table from my states: %d rows", nrow(A2$table), nrow(tbl))
same_tab <- identical(paste(A2$table$state_class, A2$table$info_class), paste(tbl$state_class, tbl$info_class))
if (same_tab) { cn_("max relative difference, table (builder states) vs table (my states): share %.3g, lambda %.3g", max(abs(A2$table$share - tbl$share) / tbl$share),
  max(abs(as.matrix(A2$table[, -(1:3)]) - as.matrix(tbl[, -(1:3)])) / abs(as.matrix(tbl[, -(1:3)])))) } else cn_("cell sets differ between the two tables")
# row-level comparison with my states
key <- function(x) paste(x$dataset_id, x$label, sep = "\r")
Bk <- key(B); Sk <- key(ST)
cn_("row sets: builder %d, mine %d, in both %d, only builder %d, only mine %d", length(Bk), length(Sk), sum(Bk %in% Sk), sum(!(Bk %in% Sk)), sum(!(Sk %in% Bk)))
m <- match(Sk, Bk); ok <- !is.na(m); X <- ST[ok, ]; Y <- B[m[ok], ]
rel <- function(x, y) { x <- as.numeric(x); y <- as.numeric(y); both_na <- is.na(x) & is.na(y); d <- abs(x - y) / pmax(abs(y), 1e-300); d[both_na] <- 0; d[xor(is.na(x), is.na(y))] <- Inf; d }
cmpnum <- function(nm_mine, nm_b) { d <- rel(X[[nm_mine]], Y[[nm_b]]); cn_("  %-12s max rel diff %.3g (rows over 1e-9: %d)", nm_mine, max(d), sum(d > 1e-9)) }
for (nm in c("dt", "c0", "c1", "info_index", "rate", "rate_ref", "p_self", "birth_rate")) cmpnum(nm, nm)
cmpnum("net_model", "net_model"); cmpnum("lambda", "lambda")
cmpchr <- function(nm, f = as.character) cn_("  %-12s rows that differ: %d", nm, sum(f(X[[nm]]) != f(Y[[nm]]) | xor(is.na(X[[nm]]), is.na(Y[[nm]]))))
cmpchr("major", as.logical); cmpchr("info_class"); cmpchr("seen"); cmpchr("ref"); cmpchr("group")
cn_("  eligible     rows that differ: %d", sum(as.logical(X$eligible) != as.logical(Y$eligible)))
lo_b <- ifelse(is.na(Y$left_out), "", as.character(Y$left_out)); cn_("  left_out     rows that differ: %d", sum(X$left_out != lo_b))
cmpchr("major_check")
# the sample
inS <- ST$dataset_id %in% samp; inB <- B$dataset_id %in% samp
cn_("sample of 20: my rows %d, builder rows %d; keys equal: %s", sum(inS), sum(inB), setequal(Sk[inS], Bk[inB]))
d_s <- rel(X$lambda[X$dataset_id %in% samp], Y$lambda[X$dataset_id %in% samp]); cn_("sample of 20: max rel diff lambda %.3g", max(d_s, 0))
# builder's per-dataset weights: sum w by data set within eligible
if ("w" %in% names(B)) { Be <- B[B$eligible, ]; Nd <- table(Be$dataset_id); w_my <- 1 / as.numeric(Nd[Be$dataset_id]); cn_("builder w vs 1/N_d: max abs diff %.3g", max(abs(as.numeric(Be$w) - w_my))) }
# check 3: agreement with stage-1 edges (far end in the domain, seen both)
EDG <- do.call(rbind, lapply(groups, function(g) { e <- kn_split_guard_start(file.path(s1dir, g, "l1e_edges.tsv.gz")); e$g_ <- g; e }))
cn_("stage-1 edge rows read (development): %d; columns include far_c0 %s, far_label %s, in_domain_lo %s", nrow(EDG), "far_c0" %in% names(EDG), "far_label" %in% names(EDG), "in_domain_lo" %in% names(EDG))
far_hi <- EDG$far == "hi"
EDG$far_in_dom <- ifelse(far_hi, as.logical(EDG$in_domain_hi), as.logical(EDG$in_domain_lo))
EDG$far_major <- ifelse(far_hi, as.logical(EDG$major_hi), as.logical(EDG$major_lo))
Ed <- EDG[EDG$far_in_dom %in% TRUE & EDG$seen == "both", , drop = FALSE]
Ed <- Ed[!duplicated(paste(Ed$dataset_id, Ed$far_label, Ed$far_c0, Ed$far_c1, Ed$ref, Ed$dt)), , drop = FALSE]
mm <- match(paste(Ed$dataset_id, Ed$far_label, sep = "\r"), Sk)
cn_("check 3: distinct far-end rows in domain and seen both: %d; found in my states: %d; not found: %d", nrow(Ed), sum(!is.na(mm)), sum(is.na(mm)))
f <- !is.na(mm); M <- ST[mm[f], ]; Ef <- Ed[f, ]
cn_("check 3 differences: far_c0 %d, far_c1 %d, info_class %d, seen %d, dt %d, ref %d, major %d; info_index max rel %.3g",
    sum(as.numeric(Ef$far_c0) != M$c0), sum(as.numeric(Ef$far_c1) != M$c1), sum(as.character(Ef$info_class) != M$info_class), sum(as.character(Ef$seen) != M$seen),
    sum(as.numeric(Ef$dt) != M$dt), sum(as.character(Ef$ref) != M$ref), sum(as.logical(Ef$far_major) != M$major), max(rel(M$info_index, Ef$info_index), 0))
writeLines(cmp, file.path(odir, "compare.txt"))
writeLines(checks, file.path(odir, "checks.txt"))
note("done; outputs in %s", odir)
writeLines(checks, file.path(odir, "checks.txt"))
