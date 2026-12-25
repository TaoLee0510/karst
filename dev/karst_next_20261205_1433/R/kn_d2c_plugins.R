# RUN2 plug-in. Keep the D2b function and its error handling intact.
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_d2b_plugins.R"))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_d2c_lib.R"))

d2c_build <- function() {
  stopifnot(Sys.getenv("KN_D2B_IDENTITY_JOB") != "1",
            normalizePath(system.file(package = "karst")) ==
              normalizePath(file.path(KN_STUDY, "lib_d2_oracle", "karst")))
  kn_d2b_gate_require()
  id <- kn_d2_identity()
  gate <- kn_d2_gate_read(file.path(KN_STUDY, KD2B$gate))
  stopifnot(identical(kn_d2_gate_entry(gate, "stage2_gate_sha256"), id$gate$gate_sha256),
            identical(kn_d2_gate_entry(gate, "oracle_library_hash_e2"), kn_d2_library_hash_e2()),
            !identical(kn_d2_library_hash_e2(), id$gate$reference_library_hash_e2))
  id
}
d2c_paths <- function(row) {
  c(dataset = file.path(KN_OUT, "datasets", row$generator, paste0(row$dataset_id, ".rds")),
    population = file.path(KN_OUT, "populations", row$generator, paste0(row$population_id, ".rds")),
    nodes = file.path(KN_OUT, "run2/truths/truth", row$rate_id, paste0(row$dataset_id, "__nodes.tsv")))
}
d2c_inputs <- function(row) {
  kn_run2_assert_guard()
  vapply(d2c_paths(row), kn_run2_sha256, "")
}
d2c_checked_inputs <- function(ds, pop, r) {
  paths <- d2c_paths(r)
  kn_run2_assert_guard()
  dlog <- kn_run2_read_record(paste0(paths[["dataset"]], ".run.tsv"))
  plog <- kn_run2_read_record(paste0(paths[["population"]], ".run.tsv"))
  d2c_lineage(ds, pop, r, dlog, plog)
}
d2c_run <- function(input, ctx) {
  row <- input$row
  # Scope only the oracle-building call of a private copy. Never alter the
  # global D2b functions or the arguments of the D2 fitting routine.
  run <- kn_d2b_run
  adapter <- function(...) d2c_filter(kn_d2b_oracle(...), row)
  environment(run) <- list2env(list(kn_d2b_oracle = adapter), parent = environment(run))
  input$row$variant <- sub("O-L1c", "O-L1b", row$variant, fixed = TRUE)
  res <- run(input, ctx)
  res$extra$patch_sha256 <- sub("O-L1b:", "O-L1c:", res$extra$patch_sha256, fixed = TRUE)
  res$extra$d2c_version <- "D1c + review rules 2026-12-14"
  res
}
d2c_plugin <- function() {
  p <- kn_d2b_fit_plugin()
  p$variants <- d2c_variants
  p$code_files <- c(p$code_files, "R/kn_d2c_lib.R", "R/kn_d2c_plugins.R")
  p$library_hash <- function() d2c_build()$build_sha256
  p$run <- function(input, ctx) tryCatch({
    r <- input$row
    stopifnot(r$frame_group == "C", r$acts, r$split == "development", r$n_tp == 2L,
              km_group_of(r$condition_id) == "iso", r$beta_fit == r$beta_own,
              r$arm == ifelse(r$rate_id == "r1", "both", "oracle"),
              r$row_id == kn_run2_fit_id(r$dataset_id, "karst", r$arm, r$variant),
              r$seed_key == kn_run2_fit_seed_key(r$dataset_id, "karst", r$variant),
              input$seed == kn_run2_seed(r$seed_key))
    h <- d2c_inputs(r)
    for (k in names(h)) stopifnot(h[[k]] == r[[paste0(k, "_sha256")]])
    checked <- d2c_checked_inputs(ctx$dataset_full(), ctx$read_population(), r)
    ctx$dataset_full <- function() checked$ds
    ctx$read_population <- function() checked$pop
    d2c_run(input, ctx)
  }, error = function(e) {
    if (kn_run2_fatal_error(e)) stop(e)
    kn_e2_defect(conditionMessage(e))
  })
  p
}
kn_run2_register(d2c_plugin())
