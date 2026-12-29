# kn_ua_2a2_zsheet_Ver2.R -- from R/kn_ua_2a2_zsheet.R (sha256 906b2db41011d9740074440c033ae5282eb2fe269af331ef2b7800dc30985457), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: a rule "no effect"
# without an answer is said as such, "rung Z of branch 1 is read (the sheet gives no answer)" (R4); the library sourced is R/kn_ua_2a2_b_lib_Ver2.R.
# kn_ua_2a2_zsheet -- the z check sheet of branch 1 on its own nodes (design/D_UA_STAGE2A2_r4.md 2.2; the sheet of design/D_UA_STAGE2A_r3.md 9.1): on the nodes of KARST's map only, with the
# start-weighted mean m over the starting cells on that map. No truth, no score, no propagation; needs_truth = FALSE. The strata, denominators, shares and rules are the functions of
# R/kn_ua_zsheet_Ver2.R (2A-1, sourced unchanged, sha256 pinned in R/kn_ua_2a2_b_lib.R). For branch 2 the sheet of 2A-1 stands. A new file of step 2A.9 part B.
#
#   Rscript R/kn_ua_2a2_zsheet_Ver2.R --root ROOT       ROOT = <study>/results_hpc/ua/ua_s2a2_<date>, after the main table step; writes ROOT/zsheet_b1/, once

# The bundle and draws of branch 1: the nodes of the map only.
kub22_z_cut <- function(bundle, draws) {
  i <- kua22_branch_idx(bundle, 1L)
  bundle$nodes <- bundle$nodes[i, , drop = FALSE]
  draws$model <- draws$model[i, , drop = FALSE]
  list(bundle = bundle, draws = draws)
}

# The verdict on rung Z of branch 1: not read only if the rule "no effect" holds in both main pilot sets on the primary denominator s_floor. s_model is shown beside.
kub22_z_verdict_table <- function(rules) {
  kub22_bind(lapply(names(rules$verdict), function(den) {
    v <- rules$verdict[[den]]
    data.frame(denominator = den, no_effect = if (is.na(v$no_effect)) "not given" else if (v$no_effect) "yes" else "no",
               rung_Z_b1 = if (isTRUE(v$no_effect)) "not read" else "read", stringsAsFactors = FALSE)
  }))
}

# The last line of the sheet and of the screen: the verdict on rung Z of branch 1; without an answer of the rule it says so (R4).
kub22_z_line <- function(verdict) {
  v <- verdict[verdict$denominator == "s_floor", ]
  if (v$no_effect == "not given") "rung Z of branch 1 is read (the sheet gives no answer)" else sprintf("rung Z of branch 1 (read on s_floor): %s", v$rung_Z_b1)
}

# `items`: list per data set of list(dataset_id, set, base, bundle, draws). Returns list(shares, rules, sd, per, n_no_map, n_no_start).
kub22_z_sheet_of <- function(items) {
  per <- list(); sds <- list(); no_map <- 0L; no_start <- 0L
  for (it in items) {
    if (is.null(it$bundle$nodes)) { no_map <- no_map + 1L; next }
    cut <- kub22_z_cut(it$bundle, it$draws)
    if (!(sum(cut$bundle$nodes$cells_p0) > 0)) { no_start <- no_start + 1L; next }
    x <- kub_z_nodes(cut$bundle, cut$draws)
    id <- data.frame(dataset_id = it$dataset_id, set = it$set, base = as.character(it$base), stringsAsFactors = FALSE)
    per[[length(per) + 1L]] <- cbind(id[rep(1L, 3L * (length(KUB_Z$strata) + 1L)), ], kub_z_shares(x))
    sds[[length(sds) + 1L]] <- do.call(rbind, lapply(KUB_Z$strata, function(s) {
      j <- x$stratum == s
      cbind(id, stratum = s, sd_delta = if (any(j)) mean(x$sd_delta[j]) else NA_real_, s_model = if (any(j)) mean(x$s_model[j]) else NA_real_)
    }))
  }
  if (!length(per)) kua2_defect("no data set has a node of KARST's map with a starting cell")
  per <- kub22_bind(per); sds <- kub22_bind(sds)
  shares <- kub_z_summary(per)
  rules <- kub_z_rules(shares, main = KUB22$main_sets)
  sd_tab <- do.call(rbind, lapply(KUB22$sets, function(s) do.call(rbind, lapply(KUB_Z$strata, function(st) {
    y <- sds[sds$set == s & sds$stratum == st, ]
    a <- kub_z_median(y$base, y$sd_delta); b <- kub_z_median(y$base, y$s_model)
    data.frame(set = s, stratum = st, n_data_sets = a$n_data_sets, n_base = a$n_base, sd_delta = a$value, s_model = b$value, stringsAsFactors = FALSE)
  }))))
  list(shares = shares, rules = rules, sd = sd_tab, per = per, n_no_map = no_map, n_no_start = no_start)
}

kub22_zsheet <- function(study, root) {
  root <- kub22_root(study, root)
  out <- file.path(root, "zsheet_b1"); tmp <- paste0(out, ".partial")
  if (file.exists(out) || file.exists(tmp)) kua2_defect("refused: the sheet is written once; zsheet_b1/ (or an unfinished zsheet_b1.partial) exists in this label")
  kub22_manifest(root, "main")
  in_root <- kub22_in(study)
  units <- kub22_table(root, "tasks_ua_s2a2_units.tsv")
  reuse <- kl2g_read_plain(file.path(root, "tables", "ua_s2a2_reuse.tsv"))
  units <- units[order(units$dataset_id, method = "radix"), , drop = FALSE]
  files <- vapply(seq_len(nrow(units)), function(i) kua2_bundle_file(in_root, units$rate_id[i], units$dataset_id[i]), "")
  gone <- files[!(file.exists(files) & file.exists(paste0(files, ".run.tsv")))]
  if (length(gone)) kua2_missing(sprintf("refused before any record is read: %d of %d bundles are absent (first: %s)", length(gone), length(files), gone[1L]))
  used <- character(0)
  items <- lapply(seq_len(nrow(units)), function(i) {
    d <- units$dataset_id[i]
    b <- kua2_read_done(files[i])
    if (!identical(b$sha, kub22_reused_sha(reuse, d, "bundle"))) kua2_defect(paste("a bundle differs from the one of the table step:", d))
    used <<- c(used, b$sha)
    B <- b$rec
    if (!identical(B$format, KUA2$format_bundle) || !identical(as.character(B$dataset_id), as.character(d))) kua2_defect("a bundle is not the one of its place")
    draws <- NULL
    if (!is.null(B$nodes)) {
      df <- kua2_draws_file(in_root, units$rate_id[i], d)
      if (!file.exists(df) || !identical(kn_run2_sha256(df), kub22_reused_sha(reuse, d, "draws"))) kua2_defect(paste("the draws differ from the ones of the table step:", d))
      draws <- readRDS(df)
    }
    list(dataset_id = d, set = units$pilot_set[i], base = units$base_seed[i], bundle = B, draws = draws)
  })
  z <- kub22_z_sheet_of(items)
  verdict <- kub22_z_verdict_table(z$rules)
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  tabs <- list(ua_z_shares = z$shares, ua_z_rules = z$rules$table, ua_z_sd = z$sd, ua_z_data_sets = z$per, ua_z_verdict = verdict)
  for (n in names(tabs)) { f <- file.path(tmp, paste0(n, ".tsv")); kua2_assert_out(f, root); kn_run2_write_tsv(tabs[[n]], f) }
  txt <- c("UA stage 2A-2: the z check sheet of branch 1, on the nodes of KARST's map (spec 2.2)",
           sprintf("data sets %d; without a map (left out) %d; without a starting cell on the map (left out) %d", nrow(units), z$n_no_map, z$n_no_start))
  for (den in names(z$rules$verdict)) {
    v <- z$rules$verdict[[den]]
    txt <- c(txt, "", paste0("## ", den, if (den == "s_floor") " (primary)" else " (sensitivity)"),
             sprintf("strata at neutral in both main pilot sets (shown only; branch 1 sets no stratum to m): %s", if (length(v$neutral)) paste(v$neutral, collapse = ", ") else "none"),
             sprintf("no effect in both main pilot sets: %s", if (is.na(v$no_effect)) "not given (both strata without cells unread)" else v$no_effect),
             sprintf("rules on which the two main sets differ: %s", if (length(v$differ)) paste(v$differ, collapse = "; ") else "none"))
  }
  txt <- c(txt, "", kub22_z_line(verdict))
  writeLines(txt, file.path(tmp, "ua_z_sheet.txt"))
  written <- c(paste0(names(tabs), ".tsv"), "ua_z_sheet.txt")
  kn_run2_write_tsv(data.frame(role = c(rep("output", length(written)), rep("bundle", length(used)), "code_hash"), file = c(written, substring(files, nchar(study) + 2L), "-"),
                               sha256 = c(vapply(file.path(tmp, written), kn_run2_sha256, ""), used, kub22_code_hash(study, "zsheet")), stringsAsFactors = FALSE),
                    file.path(tmp, "ua_z_manifest.tsv"))
  if (!file.rename(tmp, out)) kua2_defect("zsheet_b1.partial could not be renamed")
  cat(sprintf("sheet of branch 1: %d data sets (%d without a map, %d without a start on it); %s; in %s\n", nrow(units), z$n_no_map, z$n_no_start, kub22_z_line(verdict), out))
  invisible(c(z, list(verdict = verdict)))
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_zsheet_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"))
  kub22_load(KN_STUDY, "zsheet")
  if (!identical(kub22_sha(file.path(KN_STUDY, KUB22$zsheet_file)), KUB22$zsheet_sha256)) stop("a sourced file differs from its pinned sha256: ", KUB22$zsheet_file, call. = FALSE)
  source(file.path(KN_STUDY, KUB22$zsheet_file))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L || args[[1L]] != "--root") stop("usage: kn_ua_2a2_zsheet_Ver2.R --root ROOT", call. = FALSE)
  r <- tryCatch({
    root <- kub22_root(KN_STUDY, args[[2L]])
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()                                   # the split guard is on before the first record is read
    kub22_zsheet(KN_STUDY, root)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_zsheet_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
