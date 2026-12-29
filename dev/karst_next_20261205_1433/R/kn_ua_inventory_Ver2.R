# Ver2 of R/kn_ua_inventory.R (sha256 fbcd71d9d5ec6e3e08502aab431fa52a46e142c92ff9f9492d6d962a6585f2f0): sources R/kn_ua_lib_Ver2.R; writes ua_inventory_bases.tsv; the exit code follows the deciding rows of the counts only.
# kn_ua_inventory.R -- line UA, step 0.2 (brief UA_0.2 part 1): read-only inventory of the stored forecast, truth and fit records. A new file. It runs no engine, computes no score and writes only into --out.
#   Rscript R/kn_ua_inventory_Ver2.R --out DIR
# DIR must not hold any output of this script (never overwritten). Setup order: kn_boot_guard first, packages and sources, the split guard LAST.
# Exit: 0 all counts equal; 1 a count differs (the tables are written) or a defect; 5 a guard refused a read.
# The record readers follow R/kn_l2d_gap_tables.R and R/kn_l2d_gap_start_share_Ver2.R (marked copies in R/kn_ua_lib.R).

# One data set: list(row = one row of ua_inventory_datasets.tsv, missing = data frame, fits = data frame of fit files)
kua_one <- function(row, study) {
  d <- row$dataset_id; rate <- row$rate_id; which <- row$which
  miss <- list(); fits <- list()
  add_miss <- function(member, arm, reason) miss[[length(miss) + 1L]] <<- data.frame(dataset_id = d, member = member, arm = arm, reason = reason, split = "development", stringsAsFactors = FALSE)
  ur <- kua_unit_record(study, row)
  if (nzchar(ur$problem)) add_miss("unit_record", "-", ur$problem)
  out <- data.frame(dataset_id = d, population_id = row$population_id, base_seed = as.character(row$base_seed), condition_id = row$condition_id, set = row$set, which = which,
                    ua_group = kua_data_group(row), group = row$group, level = row$level, event = row$event, twin = row$twin, rate_id = rate, generator = row$generator,
                    design_id = row$design_id, n_tp = row$n_tp, beta_own = format(row$beta_own, digits = 17), split = row$split, unit_problem = ur$problem, stringsAsFactors = FALSE)
  for (a in c("oracle", "default")) {
    for (m in c("K0", "N", "T")) { out[[paste0(a, "_", m, "_done")]] <- NA; out[[paste0(a, "_", m, "_runs")]] <- NA_integer_ }
    out[[paste0(a, "_K0_day")]] <- NA; out[[paste0(a, "_K0_unit_day")]] <- NA; out[[paste0(a, "_K0_start_share")]] <- NA_real_
  }
  out$class_true <- NA_character_; out$level_ratio <- NA_real_
  for (a in strsplit(row$arms, ";", fixed = TRUE)[[1L]]) {
    cols <- if (a == "both") c("oracle", "default") else a
    set <- function(name, value) for (cl in cols) out[[paste0(cl, "_", name)]] <<- value
    mem <- if (nzchar(ur$problem)) NULL else ur$arms[[a]]
    if (!nzchar(ur$problem) && is.null(mem)) add_miss("unit_record", a, "the unit record holds no such arm")
    k <- if (is.null(mem)) NULL else mem[mem$member == "K0", , drop = FALSE]
    source <- if (is.null(k)) NA_character_ else paste(unique(as.character(k$source_member)), collapse = " | ")
    replacement <- which != "own" || identical(source, "F-L2d-U0")
    if (!is.null(k)) set("K0_unit_day", any(k$status == "ok"))
    k0 <- NULL; t_done <- FALSE
    for (m in c("K0", "N", "T")) {
      repl <- m == "K0" && replacement
      p <- kua_place(m, a, rate, repl)
      root <- kua_fc_root(which, m, a, replacement)
      f <- kn_run2_out_file(kua_abs(root, study), list(kind = "forecast", method = p$method, rate_id = rate, row_id = kua_fc_id(d, p)))
      key <- paste0("record:", if (repl) "U0r" else m, ":", a)
      unit_sha <- if (!nzchar(ur$problem) && key %in% names(ur$inputs)) unname(ur$inputs[[key]]) else NA_character_
      st <- kua_record_state(f, unit_sha)
      set(paste0(m, "_done"), st$done)
      if (!st$done) { add_miss(m, a, st$reason); next }
      rec <- kua_read_rds(f)
      if (!identical(as.character(rec$dataset_id), d)) kua_defect(paste("a forecast record holds another data set:", basename(f)))
      set(paste0(m, "_runs"), length(rec$replicates))
      if (m == "K0") {
        set("K0_day", any(rec$status == "ok"))
        share <- if (length(rec$start_share) == 1L && is.finite(rec$start_share)) as.numeric(rec$start_share) else NA_real_
        set("K0_start_share", share)
        k0 <- list(map = rec$map, share = share)
      }
      if (m == "T") t_done <- TRUE
    }
    # the default KARST fit of this data set and arm
    ft <- kua_default_fit(which, d, a, rate)
    ff <- kn_run2_out_file(kua_abs(ft$root, study), list(kind = "fit", method = "karst", rate_id = rate, row_id = ft$id))
    fit_done <- FALSE; has_map <- FALSE; state_fit <- NA; status <- NA_character_; size <- NA_real_
    if (file.exists(ff) && file.exists(paste0(ff, ".run.tsv"))) {
      status <- kn_run2_record_value(kn_run2_read_record(paste0(ff, ".run.tsv")), "status")
      size <- file.size(ff)
      r <- kua_read_rds(ff)
      fit_done <- !is.na(status); has_map <- fit_done && !is.null(r$map); state_fit <- !is.null(r$state$fit)
      rm(r)
    } else add_miss("fit_default", a, "no completed fit record")
    fits[[length(fits) + 1L]] <- data.frame(dataset_id = d, source = ft$root, form = ft$form, arm = a, default = TRUE, path = ff, found = !is.na(size), status = status, state_fit = state_fit, size = size,
                                            opened = !is.na(size), stringsAsFactors = FALSE)
    if (a %in% c("oracle", "both")) {
      # as g2_read of R/kn_l2d_gap_start_share_Ver2.R: i no map, ii map with start share 0, iii share above 0
      share <- if (is.null(k0)) NA_real_ else k0$share
      out$class_true <- if (is.finite(share)) { if (share > 0) "iii" else "ii" } else if (!has_map) "i" else "unresolved"
      if (!is.null(k0) && !is.null(k0$map) && t_done) {
        tg <- file.path(kua_abs(kua_fc_root(which, "T", a, replacement), study), "forecasts", "ref_true_landscape", rate, paste0(d, "__fc_targets.rds"))
        df <- file.path(kua_abs(kua_data_root(which), study), "datasets", row$generator, paste0(d, ".rds"))
        if (file.exists(tg) && file.exists(df)) {
          f0 <- kua_read_rds(tg)$f0                       # f0 only; the rest of the target record is dropped at once
          ds <- kua_read_rds(df)
          if (!identical(ds$dataset_id, d)) kua_defect("a data set file holds another data set")
          out$level_ratio <- kua_level_ratio(k0$map, kua_parent(ds$counts), f0)
          rm(ds)
        }
      }
    }
    for (s in kua_form_roots(which)) for (form in KUA$forms) {
      id <- kn_run2_fit_id(d, "karst", kua_arm_key(a, rate, "karst"), paste0("L2d-", form))
      path <- kn_run2_out_file(kua_abs(s, study), list(kind = "fit", method = "karst", rate_id = rate, row_id = id))
      has <- file.exists(path) && file.exists(paste0(path, ".run.tsv"))
      fits[[length(fits) + 1L]] <- data.frame(dataset_id = d, source = s, form = form, arm = a, default = FALSE, path = path, found = has, status = NA_character_, state_fit = NA,
                                              size = if (has) file.size(path) else NA_real_, opened = FALSE, stringsAsFactors = FALSE)
    }
  }
  tf <- kua_truth_files(study, which, rate, d)
  out$has_truth <- file.exists(tf[["truth"]]) && file.exists(paste0(tf[["truth"]], ".run.tsv")); out$has_nodes <- file.exists(tf[["nodes"]])
  if (!out$has_truth) add_miss("truth", "-", "no completed truth record")
  if (!out$has_nodes) add_miss("nodes", "-", "no node table")
  list(row = out, missing = if (length(miss)) do.call(rbind, miss) else NULL, fits = do.call(rbind, fits))
}

# Status of every found form fit (run record), and the first 40 per source, form and arm (SHA-256 order of the data set id) opened. Returns the table of ua_fit_objects.tsv.
kua_fit_summary <- function(fits) {
  id <- paste(fits$source, fits$form, fits$arm, sep = "\r")
  rows <- lapply(sort(unique(id), method = "radix"), function(k) {
    z <- fits[id == k, , drop = FALSE]
    f <- z[z$found, , drop = FALSE]
    if (nrow(f) && !f$default[1L]) {
      f <- f[order(kua_sha_text(f$dataset_id), method = "radix"), , drop = FALSE]
      f$status <- vapply(f$path, function(p) kn_run2_record_value(kn_run2_read_record(paste0(p, ".run.tsv")), "status"), "")
      for (i in seq_len(min(KUA$opened_per_cell, nrow(f)))) { r <- kua_read_rds(f$path[i]); f$state_fit[i] <- !is.null(r$state$fit); f$opened[i] <- TRUE; rm(r) }
    }
    data.frame(source = z$source[1L], form = z$form[1L], arm = z$arm[1L], datasets_looked_for = nrow(z), records_found = nrow(f), status_ok = sum(f$status %in% "ok"),
               records_opened = sum(f$opened), opened_with_state_fit = sum(f$state_fit %in% TRUE), not_opened = sum(!f$opened),
               median_file_bytes = if (nrow(f)) stats::median(f$size) else NA_real_, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

kua_inventory_main <- function(out, study) {
  have <- KUA$inventory_files[file.exists(file.path(out, KUA$inventory_files))]
  if (length(have)) kua_defect(paste("refused:", out, "already holds", paste(have, collapse = ", "), "(nothing is overwritten)"))
  u <- do.call(rbind, lapply(c("own", "cpl", "new"), kua_unit_rows, study = study))
  if (anyDuplicated(u$dataset_id)) kua_defect("a data set is in two unit tables")
  cat(sprintf("data sets of the three unit tables: %d\n", nrow(u)))
  res <- vector("list", nrow(u))
  for (i in seq_len(nrow(u))) {
    res[[i]] <- kua_one(as.list(u[i, ]), study)
    if (i %% 500L == 0L) cat(sprintf("data set %d of %d (%s)\n", i, nrow(u), format(Sys.time(), "%H:%M:%S")))
  }
  d <- do.call(rbind, lapply(res, `[[`, "row")); rownames(d) <- NULL
  miss <- do.call(rbind, lapply(res, `[[`, "missing"))
  if (is.null(miss)) miss <- data.frame(dataset_id = character(0), member = character(0), arm = character(0), reason = character(0), split = character(0))
  fits <- do.call(rbind, lapply(res, `[[`, "fits"))
  counts <- kua_counts_table(d)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  put <- function(x, name) kn_run2_write_tsv(x, file.path(out, name))
  put(kua_cells(d), "ua_inventory_cells.tsv")
  put(counts, "ua_inventory_counts.tsv")
  put(miss, "ua_missing_rows.tsv")
  put(kua_level_table(d), "ua_level_ratio.tsv")
  put(kua_fit_summary(fits), "ua_fit_objects.tsv")
  put(d, "ua_inventory_datasets.tsv")
  put(kua_bases_table(d), "ua_inventory_bases.tsv")
  put(data.frame(item = "O-L1d 12 frozen pilot data sets (PLAN_OL1d.md line 76)", state = "not read: the frozen list is in a file outside brief UA_0.2",
                 candidate_files = "log/OL1d_20261214/pre/pilot1/D2d_R2_pilot.md; log/OL1d_20261214/pre/pilot_rev1/; log/OL1d_20261215/pilot/", stringsAsFactors = FALSE), "ua_inventory_ol1d.tsv")
  made <- setdiff(KUA$inventory_files, "ua_inventory_manifest.tsv")
  inp <- unique(u[, c("unit_label", "table_sha")])
  put(rbind(data.frame(role = "output", file = made, sha256 = vapply(file.path(out, made), kn_run2_sha256, ""), stringsAsFactors = FALSE),
            data.frame(role = "input_units_table", file = inp$unit_label, sha256 = inp$table_sha, stringsAsFactors = FALSE)), "ua_inventory_manifest.tsv")
  print(counts, row.names = FALSE)
  cat(sprintf("missing rows: %d; written to %s\n", nrow(miss), out))
  if (!kua_counts_ok(counts)) { cat("COUNTS DIFFER from the expected totals (reported, not adjusted)\n"); return(1L) }
  0L
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_ua_inventory_Ver2.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kua_guard(KN_STUDY)
    invisible(kn_split_guard_start())                    # the split guard by name: the last setup step
    st <- tryCatch({
      if (nzchar(Sys.getenv("KN_SUPERSEDE"))) kua_defect("KN_SUPERSEDE is set: a label is never overwritten")
      if (length(argv) != 2L || argv[1L] != "--out") kua_defect("usage: kn_ua_inventory_Ver2.R --out DIR")
      kua_inventory_main(kua_abs(argv[2L], KN_STUDY), KN_STUDY)
    }, error = function(e) e)
    if (inherits(st, "error")) {
      code <- kua_exit_code(st)
      message("kn_ua_inventory: ", if (code == 5L) "GUARD REFUSAL: " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
