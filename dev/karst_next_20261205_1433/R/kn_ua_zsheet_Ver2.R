# kn_ua_zsheet_Ver2.R -- Ver2 after the audit of step 2A.3 (log/UA_2A.3_audit_B.md, remark R4). The z check sheet of line UA, step 2A.7 (design/D_UA_STAGE2A_r3.md 9.1): on every bundle at mean_model, delta = value - start-weighted mean m, z = |delta| / s,
# w = max(0, 1 - 2 / z^2), in five strata and for three denominators; the rules "stratum at neutral" and "no effect". No propagation, no score. needs_truth = FALSE: it reads the bundles and
# the draws of this label only, never a population, a target record or U. A new file of step 2A.2 part B.
#
#   Rscript R/kn_ua_zsheet_Ver2.R --root ROOT          ROOT = <study>/results_hpc/ua/ua_s2a_<date>; writes ROOT/zsheet/, once

KUB_Z <- list(name = "ua_zsheet", needs_truth = FALSE, denominators = c("s_floor", "s_model", "s_cal"), rule_denominators = c("s_floor", "s_model"),
              strata = c("majors", "domain_with_cells", "domain_without_cells", "dropped", "outside_without_cells"),
              without_cells = c("domain_without_cells", "outside_without_cells"),
              floor_rate = 0.009, c = 2, share = 0.95, w_hi = 0.9, min_bases = 6L)

# The weight: max(0, 1 - c / z^2) with z = |delta| / s; delta = 0 gives 0 (also when s = 0), s = 0 with delta != 0 gives 1.
kub_z_weight <- function(delta, s) {
  z <- ifelse(delta == 0, 0, abs(delta) / s)
  pmax(0, 1 - KUB_Z$c / z^2)
}

kub_z_strata <- function(nodes) {
  cells <- rowSums(as.matrix(nodes[, grep("^cells_t[0-9]+$", names(nodes)), drop = FALSE])) > 0
  ifelse(nodes$major, "majors", ifelse(nodes$in_domain, ifelse(cells, "domain_with_cells", "domain_without_cells"), ifelse(cells, "dropped", "outside_without_cells")))
}

# The values of one bundle: per node delta, the three denominators, the stratum and the sd of delta over the draws of draws_model at the level mean_model.
kub_z_nodes <- function(bundle, draws) {
  n <- bundle$nodes
  if (!identical(rownames(draws$model), as.character(n$k))) kua2_defect("the draws are not of the nodes of the bundle")
  p <- n$cells_p0
  if (!(sum(p) > 0)) kua2_defect("a bundle holds no starting cell")
  m <- sum(n$mean_model * p) / sum(p)
  floor_part <- KUB_Z$floor_rate * bundle$birth_rate * (1 + n$shell) / n$v
  x <- data.frame(k = n$k, stratum = kub_z_strata(n), cells_p0 = p, delta = n$mean_model - m, s_floor = sqrt(n$sd_model^2 + floor_part^2), s_model = n$sd_model, s_cal = n$sd_cal,
                  stringsAsFactors = FALSE)
  D <- draws$model + bundle$F / n$v
  D <- sweep(D, 2L, colSums(D * p) / sum(p), "-")
  x$sd_delta <- apply(D, 1L, stats::sd)
  attr(x, "m") <- m
  x
}

# The shares of one data set: per denominator and stratum (and "all"), the shares of starting cells and of nodes with w = 0, 0 < w < 0.9, w >= 0.9. NA where the data set has none.
kub_z_shares <- function(x) {
  do.call(rbind, lapply(KUB_Z$denominators, function(den) {
    w <- kub_z_weight(x$delta, x[[den]])
    cls <- list(w0 = w == 0, mid = w > 0 & w < KUB_Z$w_hi, hi = w >= KUB_Z$w_hi)
    do.call(rbind, lapply(c(KUB_Z$strata, "all"), function(s) {
      i <- if (s == "all") rep(TRUE, nrow(x)) else x$stratum == s
      cells <- sum(x$cells_p0[i]); nodes <- sum(i)
      sh <- function(f, total) if (total > 0) f / total else NA_real_
      data.frame(denominator = den, stratum = s, n_node = nodes, n_cells = cells,
                 cells_w0 = sh(sum(x$cells_p0[i & cls$w0]), cells), cells_mid = sh(sum(x$cells_p0[i & cls$mid]), cells), cells_hi = sh(sum(x$cells_p0[i & cls$hi]), cells),
                 node_w0 = sh(sum(i & cls$w0), nodes), node_mid = sh(sum(i & cls$mid), nodes), node_hi = sh(sum(i & cls$hi), nodes), stringsAsFactors = FALSE)
    }))
  }))
}

# The median over bases of the mean of a base over its data sets that have a value.
kub_z_median <- function(base, value) {
  ok <- is.finite(value)
  if (!any(ok)) return(list(value = NA_real_, n_base = 0L, n_data_sets = 0L))
  v <- as.numeric(tapply(value[ok], factor(as.character(base[ok])), mean))
  list(value = stats::median(v), n_base = length(v), n_data_sets = sum(ok))
}

# `per`: the shares of all data sets with columns set and base. A stratum is read on 6 or more bases that have a node of it.
kub_z_summary <- function(per) {
  keys <- unique(per[, c("set", "denominator", "stratum")])
  do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    y <- per[per$set == keys$set[i] & per$denominator == keys$denominator[i] & per$stratum == keys$stratum[i], ]
    v <- lapply(stats::setNames(nm = c("cells_w0", "cells_mid", "cells_hi", "node_w0", "node_mid", "node_hi")), function(q) kub_z_median(y$base, y[[q]]))
    cbind(keys[i, ], n_data_sets_cells = v$cells_w0$n_data_sets, n_data_sets_node = v$node_w0$n_data_sets, n_base_cells = v$cells_w0$n_base, n_base_node = v$node_w0$n_base,
          cells_w0 = v$cells_w0$value, cells_mid = v$cells_mid$value, cells_hi = v$cells_hi$value, node_w0 = v$node_w0$value, node_mid = v$node_mid$value, node_hi = v$node_hi$value,
          read_nodes = if (v$node_w0$n_base >= KUB_Z$min_bases) "yes" else "not read")
  }))
}

# The rules on the two main pilot sets, per rule denominator. Returns list(table, verdict): per denominator the strata at neutral (both sets), "no effect" (both sets), and the differences.
kub_z_rules <- function(sum_tab, main = KUB$main_sets) {
  get <- function(set, den, s) sum_tab[sum_tab$set == set & sum_tab$denominator == den & sum_tab$stratum == s, , drop = FALSE]
  rows <- list(); verdict <- list()
  for (den in KUB_Z$rule_denominators) {
    neutral <- vapply(KUB_Z$strata, function(s) {
      per <- vapply(main, function(set) { r <- get(set, den, s); nrow(r) == 1L && r$read_nodes == "yes" && r$node_w0 >= KUB_Z$share }, NA)
      rows[[length(rows) + 1L]] <<- data.frame(denominator = den, rule = "stratum at neutral", stratum = s, pool3 = per[[1L]], stageC_old = per[[2L]], both = all(per), stringsAsFactors = FALSE)
      all(per)
    }, NA)
    unread <- character(0)
    no_eff <- vapply(main, function(set) {
      a <- get(set, den, "all")
      reads <- vapply(KUB_Z$without_cells, function(s) { r <- get(set, den, s); nrow(r) == 1L && r$read_nodes == "yes" }, NA)
      unread <<- c(unread, sprintf("%s %s", rep(set, sum(!reads)), KUB_Z$without_cells[!reads]))
      if (!any(reads)) return(NA)
      nodes_ok <- all(vapply(KUB_Z$without_cells[reads], function(s) get(set, den, s)$node_hi >= KUB_Z$share, NA))
      nrow(a) == 1L && isTRUE(a$cells_hi >= KUB_Z$share) && nodes_ok
    }, NA)
    both <- if (anyNA(no_eff)) NA else all(no_eff)
    rows[[length(rows) + 1L]] <- data.frame(denominator = den, rule = "no effect", stratum = if (length(unread)) paste("unread:", paste(unread, collapse = ", ")) else "-",
                                            pool3 = no_eff[[1L]], stageC_old = no_eff[[2L]], both = both, stringsAsFactors = FALSE)
    at <- KUB_Z$strata[neutral]
    z <- do.call(rbind, rows); z <- z[z$denominator == den, ]
    d <- which(z$pool3 != z$stageC_old | is.na(z$pool3) != is.na(z$stageC_old))           # rules on which the two main pilot sets differ
    verdict[[den]] <- list(neutral = at, no_effect = both, weight_of_others = if (isTRUE(both)) "1 (no z)" else "w",
                           rung_Z = if (isTRUE(both) && !length(at)) "skipped" else "run", differ = sprintf("%s (%s)", z$rule[d], z$stratum[d]))
  }
  list(table = do.call(rbind, rows), verdict = verdict)
}

kub_zsheet <- function(study, root) {
  root <- kub_root(study, root)
  out <- file.path(root, "zsheet"); tmp <- paste0(out, ".partial")
  if (file.exists(out) || file.exists(tmp)) kua2_defect("refused: the sheet is written once; zsheet/ (or an unfinished zsheet.partial) exists in this label")
  m <- kub_manifest(root)
  names_b <- m$file[m$role == "output" & grepl("^tasks_ua_s2a_bundle_lib[0-9]+\\.tsv$", m$file)]
  rows <- do.call(rbind, lapply(names_b, function(n) kub_man_table(root, n)))
  if (is.null(rows) || !nrow(rows)) kua2_defect("the manifest lists no bundle table")
  units <- kub_man_table(root, "tasks_ua_s2a_units.tsv")
  if (!setequal(rows$dataset_id, units$dataset_id) || anyDuplicated(rows$dataset_id)) kua2_defect("the bundle tables and the units table do not name the same data sets")
  rows <- rows[order(rows$dataset_id, method = "radix"), ]
  files <- vapply(seq_len(nrow(rows)), function(i) kua2_bundle_file(root, rows$rate_id[i], rows$dataset_id[i]), "")
  gone <- files[!(file.exists(files) & file.exists(paste0(files, ".run.tsv")))]
  if (length(gone)) kua2_missing(sprintf("refused before any record is read: %d of %d bundles are absent (first: %s)", length(gone), length(files), gone[1L]))
  fit_hash <- kub_fit_hash(study)
  per <- list(); sds <- list(); used <- character(0); no_map <- 0L
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    b <- kua2_read_done(files[i])
    B <- b$rec
    if (!identical(B$format, KUA2$format_bundle) || !identical(as.character(B$dataset_id), as.character(row$dataset_id))) kua2_defect("a bundle is not the one of its place")
    if (!identical(B$code_hash, fit_hash)) kua2_defect(paste("a bundle was made with another code version:", row$dataset_id))
    if (!identical(as.character(B$sources$sha256[B$sources$role == "K0"]), as.character(row$k_sha))) kua2_defect(paste("a bundle was made from another K0 record than the table names:", row$dataset_id))
    used <- c(used, b$sha)
    if (is.null(B$nodes)) { no_map <- no_map + 1L; next }
    df <- kua2_draws_file(root, row$rate_id, row$dataset_id)
    if (!file.exists(df) || !identical(kn_run2_sha256(df), B$draws_sha256)) kua2_defect(paste("the draws differ from the ones of the bundle:", row$dataset_id))
    x <- kub_z_nodes(B, readRDS(df))
    u <- units[units$dataset_id == row$dataset_id, ]
    id <- data.frame(dataset_id = row$dataset_id, set = u$pilot_set, base = as.character(u$base_seed), stringsAsFactors = FALSE)
    per[[length(per) + 1L]] <- cbind(id[rep(1L, 3L * (length(KUB_Z$strata) + 1L)), ], kub_z_shares(x))
    sds[[length(sds) + 1L]] <- do.call(rbind, lapply(KUB_Z$strata, function(s) {
      j <- x$stratum == s
      cbind(id, stratum = s, sd_delta = if (any(j)) mean(x$sd_delta[j]) else NA_real_, s_model = if (any(j)) mean(x$s_model[j]) else NA_real_)
    }))
  }
  per <- do.call(rbind, per); rownames(per) <- NULL
  sds <- do.call(rbind, sds)
  shares <- kub_z_summary(per)
  rules <- kub_z_rules(shares)
  sd_tab <- do.call(rbind, lapply(unname(KUS$pilot_sets), function(s) do.call(rbind, lapply(KUB_Z$strata, function(st) {
    y <- sds[sds$set == s & sds$stratum == st, ]
    a <- kub_z_median(y$base, y$sd_delta); b <- kub_z_median(y$base, y$s_model)
    data.frame(set = s, stratum = st, n_data_sets = a$n_data_sets, n_base = a$n_base, sd_delta = a$value, s_model = b$value, stringsAsFactors = FALSE)
  }))))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  tabs <- list(ua_z_shares = shares, ua_z_rules = rules$table, ua_z_sd = sd_tab, ua_z_data_sets = per)
  for (n in names(tabs)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(tabs[[n]], f) }
  txt <- c("UA stage 2A: the z check sheet (spec 9.1)", sprintf("data sets %d, without a map (left out) %d", nrow(rows), no_map))
  for (den in names(rules$verdict)) {
    v <- rules$verdict[[den]]
    txt <- c(txt, "", paste0("## ", den, if (den == "s_floor") " (primary)" else " (sensitivity)"),
             sprintf("strata set to m (at neutral in both main pilot sets): %s", if (length(v$neutral)) paste(v$neutral, collapse = ", ") else "none"),
             sprintf("no effect in both main pilot sets: %s", if (is.na(v$no_effect)) "not given (both strata without cells unread)" else v$no_effect),
             sprintf("weight of the other strata: %s", v$weight_of_others), sprintf("rules on which the two main sets differ: %s", if (length(v$differ)) paste(v$differ, collapse = "; ") else "none"))
  }
  txt <- c(txt, "", sprintf("rung Z (read on s_floor): %s", rules$verdict$s_floor$rung_Z))
  writeLines(txt, file.path(tmp, "ua_z_sheet.txt"))
  written <- c(paste0(names(tabs), ".tsv"), "ua_z_sheet.txt")
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("bundle", length(used)), "code_hash"), file = c(written, substring(files, nchar(root) + 2L), "-"),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), used, kub_code_hash(study, "zsheet")), stringsAsFactors = FALSE),
                    file.path(tmp, "ua_z_manifest.tsv"))
  if (!file.rename(tmp, out)) kua2_defect("zsheet.partial could not be renamed")
  cat(sprintf("sheet of %d data sets (%d without a map) in %s\n", nrow(rows), no_map, out))
  invisible(list(shares = shares, rules = rules, sd = sd_tab))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_zsheet_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_s2a_b_lib_Ver2.R"))
  kub_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || args[[1L]] != "--root") stop("usage: kn_ua_zsheet_Ver2.R --root ROOT", call. = FALSE)
  r <- tryCatch({
    root <- kub_root(KN_STUDY, args[[2L]])
    kub_guard_on(KN_STUDY)
    kn_split_guard_start()                                   # the split guard is on before the first record is read
    kub_zsheet(KN_STUDY, root)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_zsheet_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
