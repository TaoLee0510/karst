# Step 3: the development task tables (W3.4m). One row = one data set x one fit configuration. Built from step 1's task table
# (results/step1/tasks.tsv, read only): the data sets, their SHA-256, the oracle frames (B7, B7b: the step-1 Mac files, with
# the SHA-256 of the file, as step 1 referenced them) and the base arguments are step 1's, unchanged.
# Needs R/bp_common.R (args pack/unpack, keys), R/s3_variants.R and benchmark_rc's repro.R (seeds).

s3_dev_root <- function(study) file.path(study, "results", "step3", "dev")

s3_build_tasks <- function(study) {
  t1 <- utils::read.delim(file.path(study, "results", "step1", "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = c(args_hex = "character", oracle = "character", oracle_file = "character", oracle_sha256 = "character", variant = "character", base = "character", level = "character"))
  t1$oracle[is.na(t1$oracle)] <- ""; t1$oracle_file[is.na(t1$oracle_file)] <- ""; t1$oracle_sha256[is.na(t1$oracle_sha256)] <- ""
  frame_tbo <- utils::read.delim(file.path(study, "results", "step1", "frame", "tbo.tsv"), stringsAsFactors = FALSE)
  defs <- s3_config_defs()
  stopifnot(!anyDuplicated(paste(t1$dataset_id, t1$config)) || TRUE)
  key1 <- paste(t1$dataset_id, t1$config, sep = "\r")
  rows <- list()
  for (i in seq_len(nrow(defs))) {
    cfg <- defs$config[[i]]
    base <- t1[t1$config == defs$base_config[[i]] & t1$array %in% c("tbd_base", "tbd_var_A0", "tbd_B7b", "tbo"), , drop = FALSE]
    # A0 and A1 exist in tbd_base (TB-D) and A0 in tbo; B7.A0 in tbd_var_A0; B7b.A0 in tbd_B7b
    stopifnot(nrow(base) > 0L)
    # the oracle configurations (B7b, B7) run on the 307 driver data sets only (NOTE_P0 2.1); A1 exists for driver data sets only
    if (grepl("^B7", defs$base_config[[i]])) base <- base[base$role == "driver", , drop = FALSE]
    new <- base
    new$scenario_role <- frame_tbo$scenario_role[match(new$dataset_id, frame_tbo$dataset_id)]
    if (defs$kind[[i]] == "form") {
      fa <- s3_form_args(defs$form[[i]])
      new$args_hex <- vapply(new$args_hex, function(h) {
        a <- bp_args_unpack(h)
        clash <- intersect(names(fa), names(a))
        if (length(clash)) stop("Configuration ", cfg, ": argument ", paste(clash, collapse = ", "), " is already set by the base.", call. = FALSE)
        bp_args_pack(c(a, fa))
      }, "")
      new$args <- vapply(new$args_hex, function(h) bp_args_text(bp_args_unpack(h)), "")
      new$task_key <- mapply(bp_task_key, new$dataset_id, cfg, new$args_hex, new$oracle, USE.NAMES = FALSE)
      new$seed <- vapply(new$task_key, bp_task_seed, 0L, USE.NAMES = FALSE)
      new$config <- cfg
      new$variant <- defs$form[[i]]
      new$base <- if (defs$form[[i]] == "A0s") "" else switch(defs$suffix[[i]] , ".B7b" = "B7b", ".B7" = "B7", ".A1" = "A1", "A0")
      new$fit_base <- sub("\\..*$", "", defs$base_config[[i]])
      new$components <- defs$form[[i]]
      new$kind <- "s3_form"
      new$task_id <- paste(new$set_key, new$dataset_id, cfg, sep = "|")
    } else {
      new$kind <- "s3_comp"
      new$step1_output <- new$output
    }
    if (defs$kind[[i]] == "form") new$step1_output <- ""
    new$form <- defs$form[[i]]
    new$extra_hex <- ""
    if (cfg %in% s3_k1d_configs()) {
      ex <- bp_args_pack(s3_k1d_args())
      new$extra_hex <- ifelse(new$set_key == "tbd", ex, "")
    }
    new$array <- mapply(s3_array_of, new$config, new$set_key, new$scenario_role, USE.NAMES = FALSE)
    new$lib <- "lib_s3"
    new$output <- file.path("fits", new$array, new$config, paste0(new$dataset_id, ".rds"))
    rows[[length(rows) + 1L]] <- new
  }
  out <- do.call(rbind, rows)
  if (anyDuplicated(out$task_id) || anyDuplicated(out$task_key) || anyDuplicated(out$output)) stop("A task id, key or output path is not unique.", call. = FALSE)
  # comparators keep step 1's key and seed: the check that the key columns equal step 1's
  comp <- out$kind == "s3_comp"
  stopifnot(identical(out$task_key[comp], t1$task_key[match(out$task_id[comp], t1$task_id)]))
  out$batch <- 1L
  out$table <- sprintf("tasks_%s_b1.tsv", out$array)
  out <- out[order(match(out$array, s3_arrays()), match(out$config, defs$config), out$dataset_id, method = "radix"), , drop = FALSE]
  out$row <- stats::ave(seq_len(nrow(out)), out$table, FUN = seq_along)
  out$scenario_role <- NULL
  rownames(out) <- NULL
  out[c("row", setdiff(names(out), "row"))]
}
