# kn_run2_stub.R -- stub plug-ins of the shared runner, for tests and dry runs only (step RUN-2).
#
# Registers, under the real method names so that the runner's paths are exercised exactly:
#   fit:      karst, alfak-dev, alfak-main  (no fitting: a deterministic map on the observed karyotypes and their
#             one-step neighbours, values from the seed)
#   forecast: karst, alfak-dev, alfak-main  (no engine: the start on the map, unchanged at every horizon)
#             ref_neutral, ref_true_landscape  (needs_truth: they read the full data set; ref_true_landscape also reads
#             the population and writes an extra output `<data set id>__fc_targets.rds`)
# Special variants that make the stub misbehave on purpose (tests of the runner):
#   stub-error  the fit stops with an ordinary error            -> a recorded outcome (status "error")
#   stub-fail   the fit returns status "error"                  -> a recorded outcome
#   stub-oom    the fit stops with "cannot allocate vector"     -> the task fails with exit 4
#   stub-guard  the fit reads a file named by a sealed id       -> the split guard refuses, exit 5 (nothing is opened)
#   stub-bad    the fit returns a map without in_domain          -> the task fails (a defect of the plug-in), exit 1
#   stub-nomap  the fit succeeds without a map (no_map_reason)    -> status ok, node predictions kept, map NULL
# hpc/run2_submit.sh refuses this file unless KN_RUN2_ALLOW_STUB=1. Reads nothing itself except through ctx.

kn_run2_stub_map <- function(counts, method, seed) {
  obs <- rownames(counts)
  K <- do.call(rbind, lapply(strsplit(obs, ".", fixed = TRUE), as.integer))
  nb <- character(0)
  for (i in seq_len(nrow(K))) for (c in seq_len(ncol(K))) for (d in c(-1L, 1L)) {
    k <- K[i, ]; k[c] <- k[c] + d
    if (k[c] >= 1L && k[c] <= 8L) nb <- c(nb, paste(k, collapse = "."))
  }
  nb <- setdiff(unique(nb), obs)
  k <- c(obs, utils::head(sort(nb), 60L))
  set.seed(seed)
  m <- data.frame(k = k, mean = round(0.4 + 0.05 * stats::rnorm(length(k)), 6), stringsAsFactors = FALSE)
  if (method == "karst") m$in_domain <- m$k %in% c(obs, nb)
  if (method %in% c("alfak-dev", "alfak-main")) { tot <- rowSums(counts); m$fq <- m$k %in% obs[tot >= 2]; m$nn <- !m$fq; m$source <- ifelse(m$fq, "table", "kriging") }
  m
}

kn_run2_stub_fit <- function(method) list(
  name = method, kind = "fit", needs_truth = FALSE, packages = character(0), code_files = "R/kn_run2_stub.R",
  variants = c("default", KR2$d4_variants, KR2$d4_chr_variants, "stub-error", "stub-fail", "stub-oom", "stub-guard", "stub-bad", "stub-nomap"),
  run = function(input, ctx) {
    v <- input$row$variant
    if (v == "stub-error") stop("stub: an ordinary method error")
    if (v == "stub-fail") return(list(status = "error", message = "stub: the method gave no landscape"))
    if (v == "stub-oom") stop("cannot allocate vector of size 9.9 Gb")
    if (v == "stub-guard") {   # a read of a file named by a sealed id: refused before anything is opened
      sealed <- get(".ksg", envir = globalenv())$lookup$sealed_ids[1L]
      readRDS(file.path(ctx$tmp, paste0(sealed, ".rds")))
    }
    m <- kn_run2_stub_map(input$train$counts, method, input$seed)
    if (v == "stub-bad") m$in_domain <- NULL
    if (v == "stub-nomap") return(list(status = "ok", convergence = 0L, map = NULL, no_map_reason = "stub: no karyotype with 10 cells",
                                       state = list(map = m), extra = list(stub = TRUE)))
    list(status = "ok", convergence = 0L, minobs = if (method == "karst") NA_integer_ else 2L,
         minobs_source = if (method == "karst") NA_character_ else "stub", map = m,
         domain = if (method == "karst") rownames(input$train$counts) else NULL,
         state = list(map = m), extra = c(list(stub = TRUE, beta_seen = input$beta),
                                          if (v %in% c(KR2$d4_variants, KR2$d4_chr_variants)) list(patch_sha256 = "stub", build_sha256 = "stub", frame_sha256 = "stub")))
  },
  predict = function(state, karyotypes) {
    f <- stats::setNames(state$map$mean, state$map$k)
    data.frame(karyotype = karyotypes, fitness = unname(ifelse(is.na(f[karyotypes]), 0.4, f[karyotypes])), sd = 0.1,
               stringsAsFactors = FALSE)
  }
)

kn_run2_stub_forecast <- function(method) list(
  name = method, kind = "forecast", packages = character(0), code_files = "R/kn_run2_stub.R",
  needs_truth = method %in% KR2$references, variants = c("none", "none-failfit", "none-nomap"),
  run = function(input, ctx) {
    hz <- as.character(input$horizons)
    if (method %in% KR2$fit_methods) map <- input$fits[[1L]]$map[, c("k", "mean")]
    else {
      full <- ctx$dataset_full()                        # needs_truth: the targets are in the full data set
      map <- data.frame(k = names(input$parent), mean = 0.4, stringsAsFactors = FALSE)
    }
    x0 <- input$parent[names(input$parent) %in% map$k]
    q <- stats::setNames(lapply(hz, function(h) x0 / sum(x0)), hz)
    reps <- lapply(seq_along(input$replicate_seeds), function(i) q)
    res <- list(map = map, x0 = x0, start_share = sum(x0) / sum(input$parent),
                engine = list(name = "stub (no propagation)", beta = input$beta_forecast, replicates = length(input$replicate_seeds), seeds = input$replicate_seeds),
                replicates = reps, q = q, status = stats::setNames(rep("ok", length(hz)), hz), extra = list(stub = TRUE))
    if (method == "ref_true_landscape") {
      pop <- ctx$read_population()
      res$extra_outputs <- list(fc_targets = list(dataset_id = input$row$dataset_id, parent = input$parent, U = map$k,
                                                  n_target_days = length(full$targets), population_days = length(pop$snapshots)))
    }
    res
  }
)

for (m in KR2$fit_methods) kn_run2_register(kn_run2_stub_fit(m))
for (m in c(KR2$fit_methods, KR2$references)) kn_run2_register(kn_run2_stub_forecast(m))
