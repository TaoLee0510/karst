# test_ua_m2_second_chain_Ver3.R -- the parts of R/kn_ua_m2_second_Ver3.R on a made-up study under tempdir() (file names, records, tables, compare).
#   Rscript R/tests/test_ua_m2_second_chain_Ver3.R        (from the study folder)
study <- normalizePath(getwd())
stopifnot(file.exists(file.path(study, "R", "kn_ua_m2_second_Ver3.R")))
source(file.path(study, "R", "kn_ua_m2_second_Ver3.R"))
um_setup(study, guard = FALSE)
kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))
UM$n_boot <- 200L
ok <- function(x, what) if (!isTRUE(x)) stop("FAILED: ", what, call. = FALSE)
st <- file.path(tempdir(), "chain"); dir.create(st)
L_ <- UM$label_test; root <- um_root(st, L_)
put <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); x }
rec_write <- function(obj, f) { put(0, f); saveRDS(obj, f)
  utils::write.table(data.frame(item = c("status", "result_sha256"), value = c("completed", digest::digest(file = f, algo = "sha256"))), paste0(f, ".run.tsv"), sep = "\t", row.names = FALSE, quote = FALSE); invisible(f) }
tsv <- function(x, f) { put(0, f); utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA") }

lab <- function(chr = 0L, d = 0L) { v <- rep(2L, 22); if (chr) v[chr] <- v[chr] + d; paste(v, collapse = ".") }
M <- lab(); G <- vapply(1:22, lab, "", d = 1L); Lo <- vapply(1:22, lab, "", d = -1L)
nodes <- data.frame(karyotype = c(M, G, Lo), count_t0 = c(100, 1, rep(0, 43)), count_t1 = c(100, 1, rep(0, 43)), stringsAsFactors = FALSE)
nodes$distance <- ifelse(nodes$count_t0 > 0, 0L, 1L); nodes$in_benchmark <- TRUE; nodes$partner <- FALSE
nodes$rate <- 0.5; nodes$rate[nodes$karyotype == G[1]] <- 0.625; nodes$rate[nodes$karyotype == Lo[1]] <- 0.25
nodes$fitness <- nodes$rate; nodes$multiplier <- ifelse(nodes$karyotype == G[1], 1.3, 1); nodes$dominant <- NA_integer_
dom <- nodes$karyotype

ds <- um_row(dataset_id = c("made-own-1", "made-own-2", "made-cpl-1", "made-bgg-1", "made-bgm-1"), pop = c("own", "own", "cpl", "own", "own"),
             set = c("own_pool3", "own_pool3", "cpl_old15", "bg-G", "bg-MG"), base_seed = c("11", "12", "13", "14", "15"), rate_id = "lit1")
ds$condition_id <- "made"; ds$design_id <- "T2-i1-d1"; ds$generator <- "made"; ds$group <- c("iso", "iso", "cpl", "bg-G", "bg-MG"); ds$level <- "str"
ds$event <- "no"; ds$fit_oracle <- paste0(ds$dataset_id, "__fit__karst__oracle__default"); ds$fit_default <- paste0(ds$dataset_id, "__fit__karst__default__default")
ds$fit_root <- "fits_u0"; ds$truth_root <- "truths_root"; ds$data_root <- "data_root"; ds$split <- "development"
# a stand-in for the pinned package: the major all-2 and its one-step neighbours
pkg <- list(build_id = "made-build", domain = function(counts, dt) list(labels = c(M, G, Lo), n_major = 1L, dropped = character(0)))
for (p in c("own", "cpl")) tsv(ds[ds$pop == p, ], file.path(root, "tables", paste0("tasks_ua_m2_map_", p, ".tsv")))
tsv(data.frame(condition_id = "made", design_id = "T2-i1-d1", generator = "made", measure = "fit", rate_set = "main", label = "fine"), file.path(st, UM$cells_map))
for (i in seq_len(nrow(ds))) {
  d <- ds$dataset_id[i]
  truth <- list(dataset_id = d, base_id = ds$base_seed[i], condition_id = "made", rate_level = "lit1", generator = "made", design_id = "T2-i1-d1",
                truth_valid = TRUE, component_class = NULL, patches_crossed = NA, nodes = nodes, summary = list(theta = 0.25))
  cnt <- matrix(c(100, 1, 100, 1), 2, dimnames = list(c(M, G[1]), c("0", "11")))
  rec_write(list(dataset_id = d, counts = cnt), file.path(st, "data_root", "datasets", "made", paste0(d, ".rds")))
  rec_write(list(status = "ok", truth = truth), file.path(st, "truths_root", "truths", "truth", "lit1", paste0(d, "__truth.rds")))
  for (form in c("U0", "U3")) for (arm in c("oracle", "default")) {
    v <- stats::setNames(numeric(length(dom)), dom); v[Lo[1]] <- if (form == "U0") -0.5 else 0.25
    r <- list(dataset_id = d, status = "ok", convergence = 0L, seconds = if (form == "U3") 20 else 10, extra = list(build = list(build_id = "made-build")), domain = dom, prediction_on = "nodes",
              prediction = data.frame(karyotype = dom, fitness = unname(v), sd = 1), state = list(method = "karst", fit = 1))
    f <- if (form == "U0") kn_run2_out_file(file.path(st, "fits_u0"), list(kind = "fit", method = "karst", rate_id = "lit1", row_id = ds[[paste0("fit_", arm)]][i])) else
      um_u3_file(st, ds$pop[i], "lit1", d, arm)
    rec_write(r, f)
  }
}
# forecast side
tsv(data.frame(condition_id = "x", design_id = "x", generator = "x", measure = "forecast_h1", rate_set = "main", label = "x"), file.path(st, UM$cells_fc))
UM$cells_fc_sha <- digest::digest(file = file.path(st, UM$cells_fc), algo = "sha256")
ut <- um_row(dataset_id = ds$dataset_id, pilot_set = ds$set, base_seed = ds$base_seed, rate_id = "lit1", group = ds$group, level = "str", event = "no",
             ua_half = "pilot", target_root = "tg", split = "development")
tsv(ut, file.path(root, "tables", "tasks_ua_s2a2_units.tsv")); tsv(ut, file.path(root, "tables", "tasks_ua_s2a2_units_default.tsv"))
target <- list(horizons = stats::setNames(lapply(1:3, function(k) list(scored_forecast = TRUE, truth_on_U = c(a = 3, b = 1), S_size = 10, truth_out_cells = 1)), c("11", "26", "70")),
               unscored_horizons = character(0))
q <- function(p) stats::setNames(rep(list(c(a = p, b = 1 - p)), 3), c("11", "26", "70"))
score <- function(p) um_day_score(list(status = c(`11` = "ok"), q = q(p)), target, 11)
stored <- list()
for (i in seq_len(nrow(ds))) {
  d <- ds$dataset_id[i]
  rec_write(target, file.path(st, "tg", "forecasts", "ref_true_landscape", "lit1", paste0(d, "__fc_targets.rds")))
  for (rate in c("true", "default")) {
    fr <- function(p) list(dataset_id = d, status = c(`11` = "ok", `26` = "ok", `70` = "ok"), q = q(p))
    g3 <- file.path(root, if (rate == "true") "forecasts" else file.path("forecasts_default", "default"), "G3", "lit1",
                    paste0(d, "__fc__ua__G3__abm5", if (rate == "default") "__default", ".rds"))
    rec_write(fr(0.6), g3)
    ff <- file.path("old", rate, paste0(d, ".rds")); rec_write(fr(0.5), file.path(st, ff))
    stored[[length(stored) + 1L]] <- data.frame(dataset_id = d, ua_fit = rate, kind = "fc", label = "old", file = ff, sha256 = digest::digest(file = file.path(st, ff), algo = "sha256"))
    arms <- c("G3", "F1b-m", "K0", "N", if (rate == "true") "T")
    mem <- do.call(rbind, lapply(arms, function(a) um_row(member = a, arm = paste0(a, if (rate == "default") "+default" else ""), engine = "abm5", horizon = c(11, 26, 70),
      scored = TRUE, status = "ok", log_score = score(c(G3 = 0.6, `F1b-m` = 0.5, K0 = 0.4, N = 0.3, `T` = 0.75)[[a]]), per_major = 0.1, fm_ok = TRUE,
      d_true = i, d_all = 1, d_own = 1, d_still = 0, d_true_own = i, d_score = 1)))
    rec_write(list(dataset_id = d, members = mem, truth_valid = c(`11` = TRUE, `26` = TRUE, `70` = TRUE)),
              file.path(root, paste0("units_u1", if (rate == "default") "_default" else ""), "lit1", paste0(d, "__ua_s2a2_units.rds")))
  }
}
tsv(do.call(rbind, stored), file.path(root, "tables", "ua_m2_stored.tsv"))

ok(inherits(try(um_part_map(st, L_, 1L, 2L), silent = TRUE), "try-error"), "map refuses without the majors part")
ok(inherits(try(um_part_majors(st, L_, "own", 1L, 2L, list(build_id = "another", domain = pkg$domain)), silent = TRUE), "try-error"), "another build is refused")
ok(inherits(try(um_part_majors(st, L_, "own", 1L, 2L, list(build_id = "made-build", domain = function(counts, dt) list(labels = c(M, G), n_major = 1L, dropped = character(0)))), silent = TRUE), "try-error"), "another domain is refused")
for (k in 1:2) for (p in c("own", "cpl")) um_part_majors(st, L_, p, k, 2L, pkg)
um_part_map(st, L_, 1L, 2L); um_part_map(st, L_, 2L, 2L)
ok(!any(um_map_chunks(root)$left$majors_differ), "package and node majors agree on the made-up study")
ok(inherits(try(um_part_map(st, L_, 1L, 2L), silent = TRUE), "try-error"), "a chunk is not written twice")
um_part_units(st, L_)
ok(sum(as.numeric(um_tsv(file.path(root, "second", "layer_fc.tsv"))$n_over)) == 0 && sum(as.numeric(um_tsv(file.path(root, "second", "layer_fc.tsv"))$n)) == 60, "forecast layer")
# the "scorer's" map records, made from the chunks
C <- um_map_chunks(root)
dsc <- um_bind(lapply(seq_len(nrow(ds)), function(i) um_bind(lapply(c("U0", "U3"), function(form) um_bind(lapply(c("oracle", "default"), function(arm) {
  f <- um_fit_files(st, ds[i, ])[[paste0(form, "_", arm)]]
  cbind(um_row(dataset_id = ds$dataset_id[i], base_id = ds$base_seed[i], base = ds$base_seed[i], set = ds$set[i], arm = arm, form = form, status = "ok",
               truth_valid = TRUE, interval = 11), um_measures(um_truth_of(st, ds[i, ]), readRDS(f)$prediction))
}))))))
rec_write(list(meta = C$meta[, c("dataset_id", "status", "four")], counts = cbind(C$counts, rule = "four", nodes = "study"), changes = C$changes, dscores = dsc,
               inputs = C$shas), file.path(root, "map_units_u1", "own", "task_1.rds"))
ok(inherits(try(um_part_compare(st, L_), silent = TRUE), "try-error"), "compare refuses without score_m2")
um_part_tables(st, L_)
dir.create(file.path(root, "score_m2"))
for (n in names(UM_KEYS)) file.copy(file.path(root, "second", paste0(n, ".tsv")), file.path(root, "score_m2", paste0(n, ".tsv")))
writeLines("made", file.path(root, "score_m2", "m2_manifest.tsv"))
out <- utils::capture.output(um_part_compare(st, L_))
if (!identical(out[length(out)], "agrees")) print(out)
ok(identical(out[length(out)], "agrees"), "compare agrees on its own copy")
m <- um_tsv(file.path(root, "second", "m2_map.tsv")); ok(nrow(m) == 13L && all(m$state %in% c("cannot pass", "cannot be read")), "13 readings, too few bases")
g <- um_tsv(file.path(root, "second", "m2_guardrails.tsv")); ok(all(g$value[g$id == "N-c" & g$measure == "time ratio"] == "2"), "time ratio 2")
# `four` needs a valid truth: one coupled data set with its truth marked invalid
bad <- um_map_table(root); bad <- bad[bad$pop == "cpl", , drop = FALSE][1L, , drop = FALSE]
bt <- readRDS(file.path(st, "truths_root", "truths", "truth", "lit1", paste0(bad$dataset_id, "__truth.rds"))); bt$truth$truth_valid <- FALSE
bad$truth_root <- "truths_bad"; rec_write(bt, file.path(st, "truths_bad", "truths", "truth", "lit1", paste0(bad$dataset_id, "__truth.rds")))
z <- um_map_one(st, bad, NULL)
ok(z$meta$status == "truth_invalid" && !z$meta$four && is.null(z$counts) && nrow(z$health) == 4L, "invalid truth: four is false")
cat("chain test passed\n")
