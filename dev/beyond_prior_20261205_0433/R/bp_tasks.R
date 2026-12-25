# The task table of step 1 (brief W1.2, part 2): one row = one data set x one fit configuration.
# Needs R/bp_common.R, R/bp_variants.R and benchmark_rc's repro.R (the seed of a key).

# Rows of one data set: every configuration that applies to it, with its arguments (the truth-derived
# ones evaluated here), key and seed.
# The oracle frames (B7, B7b) are written ON THE MAC, once per data set and kind, to results/step1/frame/oracle/<dataset_id>__b7.rds / __b7b.rds, and the
# task row carries the file's path (relative to the study folder) and the SHA-256 of the FILE. The runner reads the file and checks that hash; it never
# recomputes a frame (log() is not correctly rounded on every platform: 73 of 289,246 means differed Mac to HPC, gate G1a F1). Never overwrites: an existing file
# must hold an identical frame.
bp_oracle_file <- function(ds, kind, a, study = bp_study_dir()) {
  rel <- file.path("results", "step1", "frame", "oracle", sprintf("%s__%s.rds", ds$dataset_id, kind))
  path <- file.path(study, rel)
  frame <- if (kind == "b7b") bp_b7b_frame(ds, a$oracle_param) else bp_b7_frame(ds)
  if (file.exists(path) && !identical(readRDS(path), frame)) {
    # only a deliberate rebuild of B7b (BP_REBUILD_ARRAYS contains tbd_B7b, e.g. after Tao's decision on its frame) may replace a B7b frame file; the old one is kept aside.
    if (kind == "b7b" && "tbd_B7b" %in% strsplit(Sys.getenv("BP_REBUILD_ARRAYS", ""), ",", fixed = TRUE)[[1L]]) {
      file.rename(path, paste0(path, ".superseded", format(Sys.time(), "%Y%m%dT%H%M%S")))
    } else stop("The oracle frame file ", rel, " exists and differs from the frame built now; not replaced.", call. = FALSE)
  }
  if (!file.exists(path)) bp_save_new(frame, path)
  list(file = rel, sha256 = bp_sha256(path))
}

bp_tasks_of_dataset <- function(ds, frame_row, cfg = bp_configs()) {
  cache <- list()
  set <- frame_row$set      # "tbd", "tbo" or "g1" (the frames' own key)
  ok <- bp_config_applies(cfg, set, ds$role, ds$timing)
  sub <- cfg[ok, , drop = FALSE]
  if (!nrow(sub)) return(NULL)
  rows <- lapply(seq_len(nrow(sub)), function(i) {
    a <- bp_config_args(sub$config_id[[i]], ds, cfg)
    hex <- bp_args_pack(a$args)
    key <- bp_task_key(ds$dataset_id, sub$config_id[[i]], hex, a$oracle)
    array <- bp_array_of(set, sub$config_id[[i]], sub$kind[[i]])
    kind <- if (grepl("b7b", a$oracle, fixed = TRUE)) "b7b" else if (grepl("b7", a$oracle, fixed = TRUE)) "b7" else ""
    if (nzchar(kind) && is.null(cache[[kind]])) cache[[kind]] <<- bp_oracle_file(ds, kind, a)
    of <- if (nzchar(kind)) cache[[kind]] else list(file = "", sha256 = "")
    data.frame(task_id = paste(set, ds$dataset_id, sub$config_id[[i]], sep = "|"),
               dataset_id = ds$dataset_id, source_id = if (is.null(ds$base_dataset_id)) ds$dataset_id else ds$base_dataset_id, set = c(tbd = "TB-D", tbo = "TB-O", g1 = "G1")[[set]], set_key = set, role = ds$role, timing = if (is.null(ds$timing)) NA_character_ else ds$timing,
               landscape = frame_row$landscape, config = sub$config_id[[i]], variant = sub$variant[[i]], base = sub$base_out[[i]], level = sub$level[[i]],
               fit_base = sub$base[[i]], components = sub$variants[[i]],
               kind = sub$kind[[i]], oracle = a$oracle,
               oracle_param = a$oracle_param,
               oracle_file = of$file, oracle_sha256 = of$sha256,
               args = bp_args_text(a$args), args_hex = hex, task_key = key, seed = bp_task_seed(key), lib = "lib_bp", array = array,
               source = frame_row$source, file = frame_row$source_file, dataset_file = frame_row$source_file, sha256 = frame_row$sha256,
               observed = nrow(ds$counts), interval = ds$interval,
               output = file.path("results", "step1", "fits", array, sub$config_id[[i]], paste0(ds$dataset_id, ".rds")),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

bp_load_frame_dataset <- function(frame_row, study, drv) {
  base <- if (frame_row$source == "drv") drv else study
  readRDS(file.path(base, frame_row$source_file))
}

# All tasks of the frames present. `frames`: named list of data frames (tbd, tbo, g1), each with the
# columns dataset_id, set, landscape, source, source_file, sha256.
bp_build_tasks <- function(frames, study = bp_study_dir(), drv = bp_drv_dir(study), cfg = bp_configs(), verbose = TRUE) {
  all <- list()
  for (nm in names(frames)) {
    fr <- frames[[nm]]
    for (i in seq_len(nrow(fr))) {
      ds <- bp_load_frame_dataset(fr[i, ], study, drv)
      stopifnot(identical(ds$dataset_id, fr$dataset_id[[i]]))
      all[[length(all) + 1L]] <- bp_tasks_of_dataset(ds, fr[i, ], cfg)
      if (verbose && i %% 100 == 0) cat(nm, i, "of", nrow(fr), "\n")
    }
  }
  out <- do.call(rbind, all)
  if (anyDuplicated(out$task_id) || anyDuplicated(out$task_key) || anyDuplicated(out$output)) stop("A task id, key or output path is not unique.", call. = FALSE)
  # D6 amended 2026-12-05 13:45: batch 1 = every task (E2 was dropped), batch 2 = the leftovers of batch 1 (no table). One table per
  # array and batch; `row` is the index in that table. Output paths do not depend on the batch.
  out$batch <- ifelse(grepl("^E2\\.", out$config), 2L, 1L)
  out$table <- sprintf("tasks_%s_b%d.tsv", out$array, out$batch)
  out <- out[order(match(out$array, bp_arrays()), out$batch, out$dataset_id, out$config, method = "radix"), , drop = FALSE]
  out$row <- stats::ave(seq_len(nrow(out)), out$table, FUN = seq_along)
  rownames(out) <- NULL
  out[c("row", setdiff(names(out), "row"))]
}
