# l2d_a4c_units_fixtures.R -- made-up data of the real shape for the tests of part b of step 2.1 (line L2d, amendment 4; L2D_A4_2.1b): a mirror study, a made-up stage C folder, a made-up new label with decoys in
# every wrong folder, the source units table, the stored stage C table, classification files. Sourced by test_kn_l2d_a4c_units.R AFTER the study files and l2d_a4_fixtures_Ver3.R. SYNTHETIC only.

SC_LABEL <- "l2d_cpl_20261220"; NEW_LABEL <- "l2d_a4cpl_20261223"; NEW2_LABEL <- "l2d_a4cpl_20261230"; OWN_LABEL <- "l2d_a4own_20261224"
LV_ALL <- c("str", "m0p50", "m0p25", "p0p00", "p0p25", "hng")
CSLOTS <- c("U0r", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T")
FSLOTS <- c("default", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad")
BETA_OWN <- 0.00049
MAGIC <- 123456.789012

l2d_of <- function(ms, label) file.path(ms, "results_hpc", "l2d", label)
# The frame: one data set per (base, level, event) and the twin; `bases` are the base seeds.
cframe <- function(bases, twin = TRUE, per = 1L) {
  x <- expand.grid(j = seq_len(per), event = c("no", "yes"), level = LV_ALL[1:5], base = bases, stringsAsFactors = FALSE)
  if (twin) x <- rbind(x, expand.grid(j = seq_len(per), event = "no", level = "hng", base = bases, stringsAsFactors = FALSE))
  x$cond <- paste0("CPL-J3P4g-", x$level, ifelse(x$event == "yes", "-chr-x2", ""))
  x$gen <- ifelse((match(x$level, LV_ALL) + x$j + x$base) %% 2L == 0L, "abm_karst", "abm_alfak")
  x$design <- paste0("D", x$j)
  x$population <- sprintf("%s__%s__S%d__lit2", x$gen, x$cond, x$base)
  x$d <- paste(x$population, x$design, sep = "__")
  x$group <- ifelse(x$level == "hng", "cpl-hng", ifelse(x$event == "yes", "cpl-chr", "cpl"))
  x
}
# Stage C's units table (the columns its code writes) for a frame.
source_table <- function(fr) {
  vals <- list(dataset_id = fr$d, population_id = fr$population, base_seed = as.character(fr$base), condition_id = fr$cond, set = "cpl", rate_id = "lit2", generator = fr$gen, design_id = fr$design,
               split = "development", cutoff_day = 20)
  id <- as.data.frame(lapply(stats::setNames(nm = KR2$id_fields), function(f) { if (is.null(vals[[f]])) stop("fixture lacks the id field ", f); rep_len(vals[[f]], nrow(fr)) }), stringsAsFactors = FALSE)
  cbind(data.frame(task = seq_len(nrow(fr)), chunk = seq_len(nrow(fr)), row_id = paste0(fr$d, "__l2d_cpl_fc_units"), kind = "units", purpose = "L2d-cpl-fc-units", stringsAsFactors = FALSE), id,
        data.frame(n_tp = 3L, beta_own = BETA_OWN, group = fr$group, stage = "C", level = fr$level, event = fr$event == "yes", set_id = ifelse(fr$event == "yes", paste0(fr$level, "_chr"), fr$level),
                   option = "B", forms = "F-L2d-U2;F-L2d-U3;F-L2d-U4a;F-L2d-U4b", stringsAsFactors = FALSE))
}
write_source <- function(root, src) {
  f <- file.path(root, "tables", "tasks_l2d_cpl_fc_units.tsv"); wtab(src, f)
  wtab(data.frame(role = "output", file = "tables/tasks_l2d_cpl_fc_units.tsv", sha256 = digest::digest(file = f, algo = "sha256")), file.path(root, "tables", "tasks_l2d_cpl_fc_manifest.tsv"))
}
quality_c <- function(level) {
  q <- c(U0r = 0.55, U1 = 0.85, U2 = 0.85, U3 = 0.85, U4a = 0.85, U4b = 0.85, Am = 0.30, Ad = 0.35, N = 0.05, T = 1)
  if (identical(level, "m0p25")) q[c("U2", "U3", "U4a", "U4b")] <- 0.10
  if (identical(level, "p0p25")) q[["U0r"]] <- 0.35
  q
}
fit_of_c <- function(d, a, fs) { f <- ka4u_fit_of(d, a, "lit2", fs); if (fs == "default") f$id <- kn_run2_fit_id(d, "karst", ka4u_arm_key(a, "lit2", "karst"), "L2d-U0"); f }
fit_path <- function(root, d, a, fs) { f <- fit_of_c(d, a, fs); kn_run2_out_file(root, list(kind = "fit", method = f$method, rate_id = "lit2", row_id = f$id)) }
fc_path <- function(root, d, a, slot) { p <- ka4u_places(a, "lit2")[[slot]]; kn_run2_out_file(root, list(kind = "forecast", method = p[["method"]], rate_id = "lit2", row_id = ka4u_fc_id(d, a, "lit2", slot))) }
target_path <- function(root, d) file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(d, "__fc_targets.rds"))
dataset_path <- function(root, gen, d) file.path(root, "datasets", gen, paste0(d, ".rds"))
stored_path <- function(root, d) file.path(root, "fc_units_u1", "lit2", paste0(d, "__l2d_cpl_fc_units.rds"))
sha_f <- function(f) digest::digest(file = f, algo = "sha256")

# One forecast record of a slot. `kind`: "ok", "nomap", "nostart", "engine26".
one_run <- function(d, tg, a, slot, w, fid, fsha, kind = "ok", tag = slot) {
  p <- ka4u_places(a, "lit2")[[slot]]; b <- if (slot == "T") BETA_OWN else ka4u_beta_row(a, BETA_OWN)
  if (kind == "nomap") return(mk_run_empty(d, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, "fit has no map: the fit holds no map"))
  if (kind == "nostart") return(mk_run_empty(d, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, "no start cell on the map", map = data.frame(k = UK, mean = 0.3, in_domain = TRUE, stringsAsFactors = FALSE), start_share = 0))
  rec <- mk_run(d, tg, p[["method"]], p[["variant"]], p[["arm"]], b, fid, fsha, w = w, tag = tag)
  if (kind == "engine26") { rec$status[["26"]] <- KA4U$engine_error_text; rec$replicates <- lapply(rec$replicates, function(z) { z[["26"]] <- NULL; z }); rec$q[["26"]] <- NULL }
  rec
}
put_run <- function(f, rec, d) wrec(f, rec, list(node = "nodeA", `cmp:input_sha256:dataset` = paste0("PAR_", d)))
# Stage C's stored unit record of the oracle arm, from the oracle records on disk (`at`: kl2c_where of the oracle arm).
stored_members <- function(tg, paths) {
  sc <- ke4_target_horizons(tg)$scored
  do.call(rbind, lapply(names(paths), function(s) {
    if (!file.exists(paths[[s]])) return(NULL)
    u <- ka4u_units_of(readRDS(paths[[s]]), tg, sc)
    u$member <- if (s == "U0r") "default" else if (s == "T") "T" else paste0("F-L2d-", s)
    u$source_member <- if (s == "U0r") "F-L2d-U0" else u$member
    u
  }))
}
put_stored <- function(root_c, d, members) wrec(stored_path(root_c, d), list(unit_id = paste0(d, "__l2d_cpl_fc_units"), dataset_id = d, rate_id = "lit2", records = list(list(arm = "oracle", members = members))))

# Every file of one data set. `where`: kl2c_where of the mirror's settings; `seeds`; `special`: list(<arm> = list(nomap=, nostart=, engine26=, absent= slots, nofit= fit slots)); `decoy`: also write every file with
# other numbers into the wrong folder. Returns the sha256 of every file at its RIGHT place, named as the unit record names its inputs.
write_ds <- function(row, ms, where, label, seeds, special = list(), decoy = seeds == "old") {
  d <- row$d; root <- l2d_of(ms, label); stagec <- l2d_of(ms, SC_LABEL); other <- function(r) if (identical(r, root)) stagec else root
  tg <- mk_target(d); w <- quality_c(row$level); reg <- character(0)
  data_root <- where("default", root, stagec, seeds)$t
  ds <- list(dataset_id = d, counts = 1, cutoff_day = 20, scored_forecast = c(`31` = TRUE, `46` = TRUE, `90` = TRUE))
  f <- dataset_path(data_root, row$gen, d); wrec(f, ds); reg[["dataset"]] <- sha_f(f)
  f <- target_path(data_root, d); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, f); reg[["target"]] <- sha_f(f)
  for (a in c("default", "oracle")) {
    at <- where(a, root, stagec, seeds); sp <- special[[a]] %||% list(); fsha <- character(0)
    for (fs in FSLOTS) {
      if (fs %in% sp$nofit) { fsha[[fs]] <- "none"; next }
      f <- fit_path(at$fits[[fs]], d, a, fs)
      wrec(f, list(map = if (fs %in% vapply(sp$nomap %||% character(0), ka4u_fit_slot, "")) NULL else list(x = 1), extra = list(map_outside_Rd = 0L)))
      fsha[[fs]] <- sha_f(f); reg[[paste0("fit:", fs, ":", a)]] <- fsha[[fs]]
      if (decoy) wrec(fit_path(other(at$fits[[fs]]), d, a, fs), list(map = list(x = 2), extra = list(map_outside_Rd = 5L)))
    }
    for (s in CSLOTS) {
      rt <- if (s == "T") at$recs$T else at$recs[[s]]
      fs <- ka4u_fit_slot(s); ref <- s %in% c("N", "T")
      fid <- if (ref) "" else fit_of_c(d, a, fs)$id; sh <- if (ref) "" else fsha[[fs]]
      kind <- if (s %in% sp$nomap) "nomap" else if (s %in% sp$nostart) "nostart" else if (s %in% sp$engine26) "engine26" else "ok"
      if (!(s %in% sp$absent)) {
        f <- fc_path(rt, d, a, s); put_run(f, one_run(d, tg, a, s, w[[s]], fid, sh, kind), d)
        reg[[paste0("record:", s, ":", a)]] <- sha_f(f)
      }
      if (decoy) put_run(fc_path(other(rt), d, a, s), one_run(d, tg, a, s, 0.01, fid, sh, "ok", tag = paste0("decoy", s)), d)
    }
  }
  if (seeds == "old") {
    paths <- as.list(stats::setNames(nm = c("U0r", "U2", "U3", "U4a", "U4b", "T")))
    at <- where("oracle", root, stagec, seeds)
    paths <- lapply(paths, function(s) fc_path(if (s == "T") at$recs$T else at$recs[[s]], d, "oracle", s))
    put_stored(stagec, d, stored_members(tg, paths)); reg[["stored_units_stagec"]] <- sha_f(stored_path(stagec, d))
    if (decoy) {
      dec <- stored_members(tg, paths); dec$log_score <- dec$log_score + 7; put_stored(root, d, dec)
      wrec(dataset_path(root, row$gen, d), list(dataset_id = d, counts = NULL, cutoff_day = 20, scored_forecast = c(`31` = FALSE, `46` = FALSE, `90` = FALSE)))
      f <- target_path(root, d); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(mk_target(paste0(d, "-decoy")), f)
    }
  }
  reg
}

# The mirror: the code files named (no folder is listed), SEALED.tsv and made-up design tables.
mk_mirror_c <- function(ms, study, files) {
  unlink(ms, recursive = TRUE)
  for (p in files) { dir.create(dirname(file.path(ms, p)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(file.path(study, p), file.path(ms, p), overwrite = TRUE)) }
  dir.create(file.path(ms, "isolation"), showWarnings = FALSE); stopifnot(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation"), overwrite = TRUE))
  dir.create(file.path(ms, "design", "tables"), recursive = TRUE, showWarnings = FALSE)
  design <- function(f, idcol) writeLines(c(paste0(idcol, "\tsplit"), "syn_dev\tdevelopment", sprintf("syn_sealed_%s\tsealed", idcol)), file.path(ms, "design", "tables", f))
  design("populations.tsv", "population_id"); design("datasets.tsv", "dataset_id"); design("datasets_bias.tsv", "bias_dataset_id"); design("landscapes.tsv", "landscape_id")
  ms
}
# Run `expr` with the file `f` (and its run record) replaced by `obj` (NULL: taken away); both are put back.
with_file <- function(f, obj, expr, d = NULL) {
  force(obj)                                             # `obj` may be made from the file that is about to be moved
  keep <- c(f, paste0(f, ".run.tsv")); have <- file.exists(keep); bak <- paste0(keep, ".bak")
  if (any(have)) stopifnot(all(file.copy(keep[have], bak[have], overwrite = TRUE)))
  on.exit({ unlink(keep); if (any(have)) stopifnot(all(file.rename(bak[have], keep[have]))) })
  unlink(keep)
  if (!is.null(obj)) if (is.null(d)) wrec(f, obj) else put_run(f, obj, d)
  force(expr)
}
# The made-up stage 1 label: the own frame of the scorer's test (test_kn_l2d_a4_score_Ver3.R section 2) with its units table.
write_own <- function(ms, label, hash) {
  quality <- c(K0 = 0.55, U1 = 0.85, U2 = 0.85, U3 = 0.85, U4a = 0.85, U4b = 0.85, Am = 0.30, Ad = 0.35, N = 0.05, T = 1)
  frame <- list()
  add <- function(d, base, group, rate, gen, event, arms)
    frame[[length(frame) + 1L]] <<- list(id = mk_id(d, base, "own", group, rate, gen, event, beta_own = c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)[[rate]]), arms = arms)
  for (b in 1:23) {
    g <- c("iso", "chr", "ctx")[b %% 3L + 1L]
    for (rt in c("lit1", "lit2", "lit3")) add(sprintf("o%02d_%s", b, rt), 100L + b, g, rt, if (rt == "lit2") "abm_alfak" else "abm_karst", "yes", c("oracle", "default"))
    add(sprintf("o%02d_r1", b), 100L + b, g, "r1", "abm_karst", "yes", "both")
  }
  for (b in 1:9) add(sprintf("g%02d", b), 200L + b, "bg-G", "lit2", "abm_karst", "no", c("oracle", "default"))
  for (b in 1:12) add(sprintf("m%02d", b), 300L + b, "bg-MG", "lit2", "abm_karst", "no", c("oracle", "default"))
  root <- l2d_of(ms, label)
  rows <- lapply(seq_along(frame), function(i) {
    id <- frame[[i]]$id; d <- id$dataset_id; tg <- mk_target(d); uid <- ka4u_units_id(d)
    r <- lapply(frame[[i]]$arms, function(a) mk_record(id, a, tg, quality))
    wrec(ka4u_units_file(root, "u1", id$rate_id, uid), list(format = KA4U$format, unit_id = uid, dataset_id = d, rate_id = id$rate_id, records = r, inputs = character(0), code_hash = hash, version = KA4U$version))
    data.frame(task = i, row_id = uid, rate_id = id$rate_id, kind = "units", purpose = KA4U$purpose, dataset_id = d, split = "development", arms = paste(sort(frame[[i]]$arms), collapse = ";"),
               group = id$group, base_seed = id$base_id, level = id$level, event = id$event, seeds = id$seeds, stringsAsFactors = FALSE)
  })
  wtab(do.call(rbind, rows), file.path(root, "tables", "tasks_l2d_a4o_units.tsv"))
  wtab(mk_cells(), file.path(ms, "inputs", "cells.tsv"))
}
