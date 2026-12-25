# Step 3, section 8.4 (W3.6m): the combination C1 = K0c + K1a_wide @A0 on the 780 development data sets.
# New file; nothing of R/s3_variants.R, R/s3_tasks.R or any existing table is changed or written here.
#   C1 arguments = the K0c arguments of the development rows (driver_screen = list(threshold = Inf, candidates = 3, max = 3,
#   keep_path = TRUE); the stored path is read at the frozen T by the reader of K0c) + initial_pool = "later" (K1a_wide's wide pool),
#   on base A0 (no driver_chromosomes, no initial_prior_override, no control, no scale_search, no K1d: extra_hex empty).
#   The argument list is built from s3_form_args("K0c") and s3_form_args("K1a_wide") (R/s3_variants.R), so a rename there follows.
#   Key = bp_task_key(dataset_id, "C1", args_hex, oracle), seed = bp_task_seed(key): the rule of every other configuration; the config id
#   and the argument list are in the key, so C1's seeds differ from every other configuration's (checked in the builder, 32-bit seeds).

s3_c1_config <- function() "C1"
s3_c1_array <- function() "s3_C1"
s3_c1_args <- function() c(s3_form_args("K0c"), s3_form_args("K1a_wide"))
# fit-time multiplier of the notes for the estimate is not used here: the estimate reads each data set's own K0c and K1a_wide HPC times (R/s3_resources_84.R).

# Build the 780 C1 rows from the A0 rows of tasks.tsv (read only: same data sets, same files, same SHA-256, same frames, same base arguments).
s3_build_tasks_84 <- function(study) {
  tasks <- utils::read.delim(file.path(s3_dev_root(study), "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA",
                             colClasses = c(args_hex = "character", extra_hex = "character", oracle = "character", oracle_file = "character", oracle_sha256 = "character",
                                            step1_output = "character", base = "character", variant = "character", level = "character"))
  base <- tasks[tasks$config == "A0", , drop = FALSE]
  k0c <- tasks[tasks$config == "K0c", , drop = FALSE]
  stopifnot(nrow(base) == 780L, nrow(k0c) == 780L, setequal(base$dataset_id, k0c$dataset_id))
  fa <- s3_c1_args()
  new <- base
  new$args_hex <- vapply(new$args_hex, function(h) {
    a <- bp_args_unpack(h)
    clash <- intersect(names(fa), names(a))
    if (length(clash)) stop("C1: argument ", paste(clash, collapse = ", "), " is already set by the base.", call. = FALSE)
    bp_args_pack(c(a, fa))
  }, "")
  new$args <- vapply(new$args_hex, function(h) bp_args_text(bp_args_unpack(h)), "")
  cfg <- s3_c1_config()
  new$task_key <- mapply(bp_task_key, new$dataset_id, cfg, new$args_hex, new$oracle, USE.NAMES = FALSE)
  new$seed <- vapply(new$task_key, bp_task_seed, 0L, USE.NAMES = FALSE)
  new$config <- cfg; new$variant <- "C1"; new$base <- "A0"; new$fit_base <- "A0"; new$components <- "K0c+K1a_wide"; new$kind <- "s3_form"
  new$task_id <- paste(new$set_key, new$dataset_id, cfg, sep = "|")
  new$step1_output <- ""; new$form <- "C1"; new$extra_hex <- ""          # no K1d
  new$array <- s3_c1_array(); new$lib <- "lib_s3"
  new$output <- file.path("fits", new$array, cfg, paste0(new$dataset_id, ".rds"))
  new$batch <- 1L; new$table <- sprintf("tasks_%s_b1.tsv", new$array)
  new <- new[order(new$dataset_id, method = "radix"), , drop = FALSE]
  new$row <- seq_len(nrow(new)); rownames(new) <- NULL
  new <- new[c("row", setdiff(names(new), "row"))]
  stopifnot(identical(names(new), names(tasks)))
  # checks: the C1 arguments are the K0c row's arguments plus initial_pool = "later", in that order; same data files and frames as the A0 and K0c rows
  km <- match(new$dataset_id, k0c$dataset_id)
  ok_args <- vapply(seq_len(nrow(new)), function(i) identical(bp_args_unpack(new$args_hex[[i]]), c(bp_args_unpack(k0c$args_hex[[km[i]]]), s3_form_args("K1a_wide"))), NA)
  if (!all(ok_args)) stop("C1 arguments are not the K0c arguments plus initial_pool.", call. = FALSE)
  for (f in c("sha256", "file", "dataset_file", "set", "set_key", "role", "timing", "landscape", "oracle", "oracle_file", "oracle_sha256", "source_id", "observed", "interval"))
    if (!identical(new[[f]], k0c[[f]][km])) stop("C1 column ", f, " differs from the K0c rows.", call. = FALSE)
  if (anyDuplicated(new$task_id) || anyDuplicated(new$task_key) || anyDuplicated(new$output)) stop("A task id, key or output path is not unique.", call. = FALSE)
  if (any(new$task_key %in% tasks$task_key) || any(new$seed %in% tasks$seed) || anyDuplicated(new$seed)) stop("A C1 key or seed equals another configuration's or another C1 row's.", call. = FALSE)
  new
}
