# O-L1c compute-node driver. See log/D2c.md for the release order.
source("R/kn_boot_guard.R")
suppressPackageStartupMessages(library(digest))
source("R/kn_split_guard.R")
source("R/kn_run2_lib.R")
source("R/kn_d2c_plugins.R")
source("R/kn_d4_score_lib.R")
source("R/kn_d4b_score_lib.R")
source("R/kn_l1dec_lib.R")
for (p in c("karst", "TMB")) suppressPackageStartupMessages(loadNamespace(p))
id <- d2c_build()
fit_code <- kn_run2_code_hashes(d2c_plugin(), "R/kn_d2c_plugins.R", KN_STUDY)$combined
old_code <- kn_run2_code_hashes(kn_d2b_fit_plugin(), "R/kn_d2b_plugins.R", KN_STUDY)$combined
cmd <- commandArgs(TRUE)[[1L]]
task <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
root <- file.path(KN_OUT, "run2")
out <- function(...) file.path(root, "ol1c_20261214", ...)
src <- file.path(root, "tables/tasks_d4b_fit_ol1b.tsv")
stats_file <- file.path(root, "d4b/tables/gb1/stats.rds")
stats_sha <- "e62f07511cf3579250654f7a0399b7f7bd3654547991458c416a7cebd73458b0"
kn_guard_install(sealed = file.path(KN_STUDY, "isolation/SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
kn_split_guard_start()
stopifnot(kn_split_guard_active(), nzchar(Sys.getenv("SLURM_JOB_ID")), Sys.getenv("KN_SUPERSEDE") != "1")

sha <- function(f) { kn_run2_assert_guard(); kn_run2_sha256(f) }
load_rds <- function(f, expect = NULL) {
  kn_run2_assert_guard()
  if (!is.null(expect)) stopifnot(identical(sha(f), unname(expect)))
  readRDS(f)
}
tab <- function(f) {
  kn_run2_assert_guard()
  kn_dev_rows(utils::read.delim(f, quote = "", comment.char = "", stringsAsFactors = FALSE))
}
save_new <- function(x, f) {
  kn_run2_assert_guard()
  kn_assert_dev_path(f)
  stopifnot(!file.exists(f))
  if (endsWith(f, ".rds")) kn_run2_atomic_rds(x, f) else if (endsWith(f, ".tsv")) kn_run2_write_tsv(x, f)
  else writeLines(x, f)
}
file_hashes <- function(files, role = "output") {
  kn_run2_assert_guard()
  data.frame(role = role, file = files, sha256 = unname(vapply(files, sha, "")))
}
verify <- function(mf, f) {
  kn_run2_assert_guard()
  m <- utils::read.delim(mf, quote = "", comment.char = "")
  for (p in f) d2c_equal(sha(p), m$sha256[m$role == "output" & basename(m$file) == basename(p)], basename(p))
}
# Never use a partial RUN2 result. A missing new record is retained for the
# scheduler reconciliation step. Old records are required by the frozen inventory.
record <- function(f, expected = NULL) {
  kn_run2_assert_guard()
  log <- kn_run2_read_record(paste0(f, ".run.tsv"))
  field <- function(k) kn_run2_record_value(log, k)
  hash <- sha(f)
  if (!is.null(expected)) stopifnot(hash == expected)
  stopifnot(hash == field("result_sha256"))
  obj <- load_rds(f)
  stopifnot(obj$row_id == field("row_id"), identical(obj$status, field("status")), obj$status %in% c("ok","error"))
  list(obj = obj, field = field, hash = hash)
}
one <- function(x) { stopifnot(nrow(x) == 1L); x }
check_ids <- function(a, b, fields) {
  for (k in fields) if (is.null(a[[k]]) || is.null(b[[k]]) || !all(a[[k]] == b[[k]]))
    stop("Mismatched ", k)
}
make_plan <- function() {
  stopifnot(dir.create(out()))
  for (d in c("frames", "replay", "scores")) stopifnot(dir.create(out(d)))
  verify(file.path(root, "tables/d4b_tasks_manifest.tsv"), src)
  t <- tab(src)
  t <- t[km_group_of(t$condition_id) %in% "iso", ]
  s <- kn_dev_rows(load_rds(stats_file, stats_sha))
  s <- s[s$group %in% "iso", ]
  x <- t[t$variant == "O-L1b", ]
  x <- x[order(x$dataset_id, method = "radix"), ]
  r <- x$rate_id
  stopifnot(nrow(t) == 1800L, nrow(x) == 900L, !anyDuplicated(x$dataset_id), !anyDuplicated(t$row_id),
            nrow(s) == 3600L, !anyDuplicated(s$fit_id), all(t$method == "karst"), all(t$kind == "fit"),
            all(t$n_tp == 2L), all(t$arm == ifelse(t$rate_id == "r1", "both", "oracle")),
            all(t$beta_fit == t$beta_own), all(t$beta_fit == KR2$beta_levels[t$rate_id]),
            all(t$row_id == kn_run2_fit_id(t$dataset_id, t$method, t$arm, t$variant)),
            all(t$seed_key == kn_run2_fit_seed_key(t$dataset_id, t$method, t$variant)),
            all(table(factor(r, levels = c("lit1","lit2","lit3","r1"))) == c(198,162,180,360)),
            length(unique(x$base_seed[r != "r1"])) == 23L, length(unique(x$base_seed[r == "r1"])) == 30L,
            length(unique(x$condition_id)) == 4L, setequal(x$generator, c("abm_alfak","abm_karst")),
            all(kn_run2_id_ok(x$dataset_id)), all(kn_run2_id_ok(x$population_id)))
  vars <- c("default","B7b",KD2B$variants)
  x <- x[rep(seq_len(nrow(x)), each = 4L), ]
  x$variant <- rep(vars, 900L)
  x$row_id <- kn_run2_fit_id(x$dataset_id, "karst", x$arm, x$variant)
  x$seed_key <- kn_run2_fit_seed_key(x$dataset_id, "karst", x$variant)
  check_ids(t, x[match(t$row_id, x$row_id), ], c(KR2$id_fields,"arm","beta_fit","variant"))
  s <- s[match(x$row_id, s$fit_id), ]
  check_ids(x, s, c(setdiff(KR2$id_fields, "cutoff_day"),"arm","variant","method"))
  def <- x$variant == "default"
  stopifnot(all(x$row_id == s$fit_id), all(x$beta_fit == s$beta_given),
            all(as.character(s$base_id) == as.character(x$base_seed)),
            all(s$fit_library_hash[def] == id$gate$reference_library_hash_e2),
            all(s$fit_library_hash[!def] == id$build_sha256), all(s$fit_build_sha256[!def] == id$build_sha256),
            all(s$gate_sha256[!def] == id$gate$gate_sha256), all(s$fit_code_hash[s$variant %in% KD2B$variants] == old_code),
            all(s$truth_valid == (s$truth_valid_object & !s$truth_cell_invalid)),
            all(s$status %in% c("ok","error")))
  x <- cbind(x, s[, c("base_id","status","convergence","fit_code_hash","fit_library_hash","fit_frame_sha256",
                      "l1b_frame_sha256","l1b_n_wide","l1b_reference_wide","acts_O_L1b","input_fit_sha256",
                      "input_truth_sha256","truth_valid","truth_valid_object",d2c_metrics)])
  x$chunk <- rep(seq_len(900L), each = 4L)
  x$effect <- kl1d_effect(x$condition_id)
  x$code <- fit_code
  save_new(x, out("plan.rds"))
  save_new(rbind(file_hashes(c(src,stats_file),"input"), file_hashes(out("plan.rds"))), out("plan_manifest.tsv"))
  cat("Plan PASS. 900 data sets. 3600 sources.\n")
}
truth_record <- function(x) {
  r <- x[1L, ]
  t <- record(kd4_truth_file(root, r), r$input_truth_sha256)
  stopifnot(all(x$input_truth_sha256 == t$hash), t$obj$dataset_id == r$dataset_id,
            t$obj$status == "ok", all(t$obj$truth$truth_valid == x$truth_valid_object),
            length(unique(x$truth_valid)) == 1L)
  d2c_validate_truth(t$obj$truth,r)
  km_check_truth(t$obj$truth)
  t
}
raw_inputs <- function(r, t) {
  paths <- d2c_paths(r)
  h <- d2c_inputs(r)
  if ("dataset_sha256" %in% names(r)) for (k in names(h)) stopifnot(h[[k]] == r[[paste0(k,"_sha256")]])
  stopifnot(h[["dataset"]] == t$field("cmp:input_sha256:dataset"),
            sha(paste0(paths[["population"]], ".run.tsv")) == t$field("cmp:input_sha256:population_record"),
            paste0(basename(paths[["nodes"]]),"=",h[["nodes"]]) == t$field("extra_outputs"))
  checked <- d2c_checked_inputs(load_rds(paths[["dataset"]]), load_rds(paths[["population"]]), r)
  ds <- checked$ds; pop <- checked$pop
  stopifnot(ds$dataset_id == r$dataset_id, pop$row$population_id == r$population_id, ncol(ds$counts) == 2L)
  kn_d2_check_beta(r$beta_fit, r$arm, as.numeric(pop$row$beta))
  list(ds = ds, pop = pop, hash = h, ct = kn_e2_counts_times(ds),
       snapshot = pop$snapshots[[format(ds$days[1L], scientific = FALSE, trim = TRUE)]])
}
fit_record <- function(r, h, new = FALSE) {
  f <- kn_run2_out_file(root, r)
  rec <- record(f, if (!new) r$input_fit_sha256)
  a <- rec$obj
  check_ids(a, r, c(KR2$id_fields,"arm","method","variant","row_id","seed_key","n_tp"))
  stopifnot(identical(a$fit_id, r$row_id), identical(a$seed, kn_run2_seed(r$seed_key)), a$beta_given == r$beta_fit,
            rec$field("cmp:input_sha256:dataset") == h[["dataset"]], rec$field("cmp:input_sha256:nodes") == h[["nodes"]],
            rec$field("cmp:code_hash") == a$code_hash, rec$field("cmp:library_hash") == a$library_hash)
  stopifnot(isTRUE(as.character(a$base_id) == as.character(r$base_seed)), identical(a$rate_level, r$rate_id))
  if (new) stopifnot(a$code_hash == fit_code, a$library_hash == id$build_sha256)
  else {
    stopifnot(a$code_hash == r$fit_code_hash, a$library_hash == r$fit_library_hash, a$status == r$status)
    d2c_equal(as.numeric(a$convergence), as.numeric(r$convergence), "source convergence")
  }
  if (a$variant != "default") {
    ex <- a$extra
    stopifnot(identical(ex$build_sha256, id$build_sha256), identical(ex$identity_gate$gate_sha256, id$gate$gate_sha256))
    if (endsWith(a$variant, "B7b")) {
      want <- if (new) r$b7_sha256 else r$fit_frame_sha256
      d2c_equal(ex[["frame_sha256"]], want, "B7b")
      d2c_equal(ex$oracle_frame_sha256[["B7b"]], want, "B7b override")
    }
  }
  rec
}
check_width <- function(a, w, opt, cross) {
  ex <- a$extra
  args <- c(if (length(w)) c("residual_wide","residual_wide_sd"), if (cross) "initial_prior_override")
  stopifnot(setequal(ex$oracle_arguments, args), isTRUE(ex$oracle$options[[opt]]),
            identical(ex$oracle$acts[[opt]], length(w) > 0L))
  d2c_equal(ex$oracle[[opt]]$wide, w, "widening labels")
  if (length(w) || opt %in% names(ex$oracle_frame_sha256))
    d2c_equal(ex$oracle_frame_sha256[[opt]], kn_d2_frame_sha256(w), "widening hash")
}
check_empty <- function(a, b) {
  d2c_equal(a$status, b$status, "empty fit status")
  if (a$status == "ok") {
    stopifnot(!is.null(a$prediction), !is.null(b$prediction))
    for (k in c("domain","convergence")) d2c_equal(a[[k]], b[[k]], k)
    for (k in c("karyotype","fitness")) d2c_equal(a$prediction[[k]], b$prediction[[k]], k)
  }
}
frame_file <- function(key) out("frames", paste0(key, "__frame.rds"))
preflight <- function(x) {
  r <- x[1L, ]
  t <- truth_record(x)
  u <- raw_inputs(r, t)
  b <- kn_d2b_oracle("O-L1b+B7b", u$ct$counts, diff(u$ct$times), r$beta_fit, t$obj$truth,
                     u$pop$landscape, r$generator, as.numeric(u$pop$row$beta), r$condition_id, u$snapshot)
  f <- d2c_frame(b)
  old <- b$info[["O-L1b"]]
  b7 <- b$frame_sha256[["B7b"]]
  stopifnot(all(x$fit_frame_sha256[c(2L,4L)] == b7))
  kn_run2_assert_guard()
  for (j in 1:2) {
    y <- x[j+2L, ]
    a <- fit_record(y, u$hash)$obj
    ctrl <- fit_record(x[j, ], u$hash)$obj
    check_width(a, old$wide, "O-L1b", j == 2L)
    d2c_equal(a$extra$oracle[["O-L1b"]], old, "D2b frame and counts")
    d2c_equal(a$extra$oracle$domain$reference, f$reference, "reference")
    stopifnot(y$l1b_n_wide == f$n_wide, y$l1b_reference_wide == f$reference_wide,
              y$acts_O_L1b == (f$n_wide > 0L))
    if (f$n_wide > 0L) stopifnot(y$l1b_frame_sha256 == f$old_sha256)
    if (!f$n_wide) check_empty(a, ctrl)
  }
  z <- data.frame(dataset_id = r$dataset_id, split = r$split, as.data.frame(f[setdiff(names(f),"wide")]),
                  b7_sha256 = b7, dataset_sha256 = u$hash[["dataset"]], population_sha256 = u$hash[["population"]],
                  nodes_sha256 = u$hash[["nodes"]], plan_sha256 = sha(out("plan.rds")))
  save_new(z, frame_file(r$dataset_id))
  cat("Frame and source checks PASS\n")
}

project <- function(x, v) {
  x$variant <- v
  x$row_id <- kn_run2_fit_id(x$dataset_id, "karst", x$arm, v)
  x$seed_key <- kn_run2_fit_seed_key(x$dataset_id, "karst", v)
  x
}
replay_file <- function(r) out("replay", paste0(r$row_id, "__",r$call_kind,".rds"))
freeze <- function(plan) {
  first <- plan[plan$variant == "default", ]
  kn_run2_assert_guard()
  frames <- do.call(rbind, lapply(first$dataset_id, function(k) one(kn_dev_rows(load_rds(frame_file(k))))))
  stopifnot(identical(frames$dataset_id, first$dataset_id), all(frames$plan_sha256 == sha(out("plan.rds"))),
            all(table(factor(frames$frame_group, levels = LETTERS[1:3])) == c(492,136,272)),
            all(frames$n_effective == frames$n_wide - frames$reference_wide),
            all(frames$acts == (frames$n_effective > 0L)))
  ctrl <- plan[plan$variant %in% c("default","B7b"), ]
  old <- plan[plan$variant %in% KD2B$variants, ]
  check_ids(ctrl, old, c(KR2$id_fields,"arm","beta_fit"))
  cols <- c(.kn_run2_cols,"chunk","effect","base_id","truth_valid_object","truth_valid","code")
  m <- project(ctrl[,cols], rep(d2c_variants, nrow(first)))
  m$purpose <- "D2c"
  m <- cbind(m, frames[m$chunk, setdiff(names(frames), c("dataset_id","split"))])
  m$task <- seq_len(nrow(m))
  m$control_id <- ctrl$row_id
  m$old_id <- old$row_id
  m$source_fit_id <- ifelse(m$frame_group == "A", old$row_id, ifelse(m$frame_group == "B", ctrl$row_id, m$row_id))
  i <- match(m$source_fit_id, plan$row_id)
  m$source_variant <- ifelse(is.na(i), m$variant, plan$variant[i])
  m$source_sha256 <- plan$input_fit_sha256[i]
  m$source_status <- plan$status[i]
  m$source_seed <- kn_run2_seed(kn_run2_fit_seed_key(m$dataset_id,"karst",m$source_variant))
  m <- d2c_allocate(m)
  stopifnot(!anyDuplicated(m$row_id), !anyDuplicated(m$source_fit_id), all(is.na(i) == (m$frame_group == "C")),
            all(m$source_fit_id == kn_run2_fit_id(m$dataset_id,"karst",m$arm,m$source_variant)),
            sum(m$pilot) == 24L, sum(m$identity_case) == 32L,
            all(m$source_sha256[m$frame_group == "B"] == ctrl$input_fit_sha256[m$frame_group == "B"]))
  p <- m[m$frame_group == "C", ]
  p <- p[order(!p$pilot,p$rate_id,p$dataset_id,p$variant,method = "radix"), ]
  p$task <- seq_len(nrow(p))
  stopifnot(nrow(p) == 544L, identical(which(p$pilot), 1:24), all(p$acts))
  cases <- m[m$identity_case, ]
  replays <- do.call(rbind, lapply(c("control","old","direct","plugin"), function(k) transform(cases, call_kind = k)))
  replays$task <- seq_len(nrow(replays))
  stopifnot(nrow(replays) == 128L)
  files <- c("mapping.rds","mapping.tsv","tasks.tsv","pilot.tsv","remaining.tsv","identity.tsv")
  contents <- list(m,m,p,p[p$pilot, ],p[!p$pilot, ],replays)
  for (j in seq_along(files)) save_new(contents[[j]], out(files[j]))
  save_new(rbind(file_hashes(out("plan.rds"),"input"), file_hashes(out(files))),out("manifest.tsv"))
  cat("Freeze PASS. 1800 logical rows, 128 identity tasks, 24 pilot and 520 remaining fits.\n")
}
get_hashes <- function(r) setNames(c(r$dataset_sha256,r$population_sha256,r$nodes_sha256), c("dataset","population","nodes"))
# Compare hashes only across independent jobs. Use XDR version 2 so ALTREP
# storage cannot affect the hash. The fit excludes timing, as in D2b.
fingerprint <- function(x) digest::digest(x, algo = "sha256", serializeVersion = 2L)
identity_task <- function(r, x) {
  v <- r$variant
  old <- sub("O-L1c","O-L1b",v,fixed = TRUE)
  cross <- endsWith(v, "+B7b")
  ctrl <- if (cross) "B7b" else "default"
  k <- r$call_kind
  target <- switch(k, control = ctrl, old = old, r$source_variant)
  ref <- if (target %in% x$variant) one(x[x$variant == target, ]) else NULL
  seed_key <- kn_run2_fit_seed_key(r$dataset_id, "karst", target)
  t <- truth_record(x)
  u <- raw_inputs(r, t)
  ds <- u$ds
  ctx <- list(dataset_full = function() ds, read_population = function() u$pop,
              tmp = tempfile("d2c_"), memory_tier = "", log = message)
  row <- if (k %in% c("control","old")) ref else r
  inp <- list(row = row, train = ds[c("dataset_id","counts","days","days_rel","depth","cutoff_day","t0")],
              beta = r$beta_fit, seed = kn_run2_seed(seed_key), seed_key = seed_key)
  # Direct Wc from the frozen original D2b record. Construct the override
  # independently via D2. Never call the O-L1c filter for the direct route.
  z <- switch(k,
    control = if (cross) kn_d2_run(inp, ctx) else kn_e2_run_karst(inp, ctx),
    old = kn_d2b_run(inp, ctx),
    plugin = d2c_run(inp, ctx),
    direct = {
      a <- fit_record(one(x[x$variant == old, ]),u$hash)$obj$extra$oracle
      wc <- sort(setdiff(a[["O-L1b"]]$wide, a$domain$reference), method = "radix")
      stopifnot(kn_d2_frame_sha256(wc) == r$effective_sha256)
      args <- if (length(wc)) list(residual_wide = wc, residual_wide_sd = 1) else list()
      if (cross) {
        b <- kn_d2_oracle("B7b",u$ct$counts,diff(u$ct$times),inp$beta,t$obj$truth,u$pop$landscape,
                          r$generator,as.numeric(u$pop$row$beta),u$snapshot)
        stopifnot(b$frame_sha256[["B7b"]] == r$b7_sha256)
        args$initial_prior_override <- b$args$initial_prior_override
      }
      kn_d2_run_karst(inp, args, ctx)
    })
  stopifnot(z$status == "ok", !is.null(z$state$fit), !is.null(z$state$fit$trend$scales),
            z$extra$fit_seed == inp$seed, z$extra$as_alfak_seed == kn_e2_subseed(seed_key,"as_alfak"))
  if (k == "plugin") {
    f <- z$extra$oracle[["O-L1c"]]
    d2c_check_frame(f,r)
    check_width(z, f$wide, "O-L1c", cross)
  }
  kn_run2_assert_guard()
  nodes <- sort(utils::read.delim(d2c_paths(r)[["nodes"]], colClasses = "character")$karyotype)
  z$prediction <- kn_e2_predict_karst(z$state, nodes)
  kn_run2_check_prediction(z$prediction, nodes)
  z$prediction_on <- "nodes"
  z$dataset_id <- r$dataset_id; z$arm <- r$arm; z$method <- "karst"; z$variant <- row$variant
  z$fit_id <- row$row_id; z$beta_given <- r$beta_fit
  if (!is.null(ref)) {
    a <- fit_record(ref,u$hash)$obj
    stopifnot(a$seed_key == seed_key, a$seed == inp$seed)
    for (nm in c("status","prediction","map","domain","convergence")) d2c_equal(a[[nm]],z[[nm]],nm)
    for (nm in c("scales","history","fit_seed","as_alfak_seed")) {
      nz <- switch(nm, scales = z$state$fit$trend$scales, history = z$state$fit$diagnostics$history, z$extra[[nm]])
      if (!is.null(a$extra[[nm]])) d2c_equal(a$extra[[nm]],nz,nm)
    }
    if (k %in% c("old","control") && target != "default")
      for (nm in c("oracle","oracle_arguments","oracle_frame_sha256","patch_sha256","build_sha256"))
        d2c_equal(a$extra[[nm]],z$extra[[nm]],nm)
  }
  vals <- d2c_score(z, t$obj, km_edge_truth(t$obj$truth), r, ref)
  fit <- z$state$fit
  fit$diagnostics$seconds <- NULL
  digest_row <- data.frame(split = r$split, row_id = r$row_id, dataset_id = r$dataset_id, call_kind = k,
                           code = fit_code, seed_key = seed_key, fit_hash = fingerprint(fit),
                           common_hash = fingerprint(z[c("map","prediction","domain","convergence")]),
                           score_hash = fingerprint(vals), same = TRUE)
  save_new(digest_row, replay_file(r))
  cat("Independent identity task PASS\n")
}
check_identity <- function(replays) {
  kn_run2_assert_guard()
  d <- do.call(rbind,lapply(seq_len(nrow(replays)), function(i) one(kn_dev_rows(load_rds(replay_file(replays[i, ]))))))
  check_ids(d,replays,c("row_id","dataset_id","call_kind","code"))
  stopifnot(all(d$same), nrow(d) == 128L)
  for (key in unique(d$row_id)) {
    a <- d[d$row_id == key, ]
    z <- one(replays[replays$row_id == key & replays$call_kind == "plugin", ])
    group <- z$frame_group
    together <- c("direct","plugin",if (group == "A") "old" else if (group == "B") "control")
    for (nm in c("seed_key","fit_hash","common_hash","score_hash"))
      if (length(unique(a[[nm]][a$call_kind %in% together])) != 1L) stop("Replay mismatch ",key," ",nm)
  }
  save_new(d[c("split","dataset_id","row_id","call_kind","same")], out("identity_checks.tsv"))
  save_new(c("PASS",sha(out("manifest.tsv")),fit_code), out("identity.pass"))
  cat("Identity PASS. 128 tasks.\n")
}

new_fit <- function(r) {
  rec <- fit_record(r,get_hashes(r),TRUE)
  a <- rec$obj
  f <- a$extra$oracle[["O-L1c"]]
  stopifnot(!is.null(f), f$acts, !(f$reference %in% f$wide), length(f$wide) == r$n_effective,
            kn_d2_frame_sha256(f$wide) == r$effective_sha256)
  d2c_check_frame(f,r)
  check_width(a,f$wide,"O-L1c",endsWith(r$variant,"+B7b"))
  rec
}
ready <- function(p, pilot) {
  if (pilot) p <- p[p$pilot, ]
  kn_run2_assert_guard()
  h <- do.call(rbind,lapply(seq_len(nrow(p)), function(i) {
    r <- p[i, ]
    file <- kn_run2_out_file(root, r)
    exists <- file.exists(file) && file.exists(paste0(file,".run.tsv"))
    a <- if (exists) new_fit(r) else NULL
    z <- a$obj
    data.frame(r[,c("task","split","dataset_id","row_id","kind","method","rate_id","arm","variant","pilot","n_effective")],
               status = if (exists) z$status else "missing", seconds = if (exists) z$seconds else NA_real_,
               memory_tier = if (exists) z$memory_tier else NA_character_,
               peak_memory_mb = if (exists) z$peak_memory else NA_real_, sha256 = if (exists) a$hash else NA_character_)
  }))
  tag <- if (pilot) "pilot" else "production"
  print(table(h$rate_id,h$status))
  if (any(h$status == "missing")) {
    cat("Missing tasks:",kn_run2_compress(h$task[h$status == "missing"]),"\n")
    if (pilot) stop("Incomplete pilot. Hold for reconciliation.")
  }
  if (pilot) {
    stopifnot(nrow(h) == 24L, all(is.finite(h$peak_memory_mb)), all(is.finite(h$seconds)))
    # Use the RUN2 estimator on the remaining task indices and respect rate floors.
    g <- kn_run2_resources(h, tab(out("remaining.tsv")))
    stopifnot(nrow(g) == 4L, all(g$verdict == "ok"), all(g$n_pilot == 6L), sum(g$n_rows) == 520L)
    floor_gb <- c(r1 = 4, lit1 = 8, lit2 = 8, lit3 = 16)
    for (i in seq_len(nrow(g))) {
      rate <- g$rate_id[i]
      g$mem[i] <- kn_run2_tier_of_gb(max(floor_gb[[rate]],kn_run2_tier_gb(g$mem[i])))
      env <- c(KN_KIND = "fit", KN_METHOD = "karst", KN_TABLE = "results/run2/ol1c_20261214/tasks.tsv",
               KN_GROUP = g$group[i], KN_TASKS = g$tasks[i], KN_N_TASKS = g$n_rows[i], KN_MEM = g$mem[i],
               KN_TIME = g$time[i], KN_CPU_HOURS = sprintf("%.3f",g$cpu_hours[i]), KN_VERDICT = "ok",
               KN_BASIS = "D2c six pilot records per rate, RUN2 estimator, PLAN_Ver6 rate floor")
      save_new(paste0(names(env),"=",env),out(paste0(rate,".env")))
    }
    print(g[,setdiff(names(g),"tasks")], row.names = FALSE)
    save_new(g,out("resources.tsv"))
  } else {
    print(d2c_check_health(h, tab(out("pilot_health.tsv"))))
  }
  path <- out(paste0(tag,"_health.tsv"))
  save_new(h,path)
  save_new(c("PASS",sha(out("manifest.tsv")),fit_code,sha(path)),out(paste0(tag,".pass")))
  cat("Verified recorded fits only. Reconcile missing tasks with sacct and apply stop rules before release.\n")
}
score_row <- function(r, m, rec, tr, edges, expected = NULL) {
  a <- rec$obj
  exists <- !is.null(a)
  vals <- d2c_score(a, tr, edges, m, expected)
  is_c <- r$variant %in% d2c_variants
  data.frame(m[,c("chunk","split","dataset_id","population_id","base_id","base_seed","condition_id","set","rate_id",
                 "generator","design_id","effect","arm","beta_fit","truth_valid","truth_valid_object","frame_group",
                 "reference","reference_wide","n_wide","n_effective","old_sha256","effective_sha256","b7_sha256","pilot")],
             group = "iso", method = "karst", variant = r$variant, fit_id = r$row_id,
             source_variant = if (is_c) m$source_variant else r$variant,
             source_fit_id = if (is_c) m$source_fit_id else r$row_id,
             source_seed = if (is_c) m$source_seed else kn_run2_seed(r$seed_key),
             reused = !is_c || m$frame_group != "C", record_present = exists,
             acts = if (is_c) m$acts else if (r$variant %in% KD2B$variants) m$n_wide > 0 else NA,
             status = if (exists) a$status else "missing",
             convergence = if (exists) as.numeric(a$convergence) else NA_real_,
             seconds = if (exists) a$seconds else NA_real_, peak_memory = if (exists) a$peak_memory else NA_real_,
             source_sha256 = if (exists) rec$hash else NA_character_,
             source_code = if (exists) a$code_hash else NA_character_,
             source_library = if (exists) a$library_hash else NA_character_, vals)
}
score_file <- function(key) out("scores", paste0(key, "__scores.rds"))
score_chunk <- function(x,m,health) {
  stopifnot(nrow(x) == 4L,nrow(m) == 2L,all(x$dataset_id == m$dataset_id[1L]), !anyDuplicated(m$row_id))
  t <- truth_record(x)$obj
  edges <- km_edge_truth(t$truth)
  h <- get_hashes(m[1L, ])
  kn_run2_assert_guard()
  records <- lapply(seq_len(4L), function(i) fit_record(x[i, ], h))
  z <- lapply(seq_len(4L), function(i) score_row(x[i, ], m[1L, ], records[[i]],t,edges,x[i, ]))
  kn_run2_assert_guard()
  for (j in 1:2) {
    r <- m[j, ]
    if (r$frame_group == "C") {
      q <- one(health[health$row_id == r$row_id, ])
      rec <- if (q$status == "missing") NULL else new_fit(r)
      if (!is.null(rec)) stopifnot(rec$hash == q$sha256, rec$obj$status == q$status)
      z[[4L+j]] <- score_row(r,r,rec,t,edges)
    } else {
      i <- if (r$frame_group == "A") j+2L else j
      a <- z[[i]]
      stopifnot(a$source_fit_id == r$source_fit_id, a$source_sha256 == r$source_sha256,
                a$source_seed == r$source_seed, a$status == r$source_status)
      if (!r$acts) check_empty(records[[i]]$obj,records[[j]]$obj)
      a$variant <- r$variant; a$fit_id <- r$row_id; a$acts <- r$acts
      z[[4L+j]] <- a
    }
  }
  scores <- do.call(rbind,z)
  stopifnot(nrow(scores) == 6L, !anyDuplicated(scores$fit_id))
  save_new(scores,score_file(x$dataset_id[1L]))
  cat("Six planned score rows checked.\n")
}
pass <- function(tag) {
  kn_run2_assert_guard()
  z <- readLines(out(paste0(tag,".pass")))
  stopifnot(identical(z[1:3],c("PASS",sha(out("manifest.tsv")),fit_code)))
  if (tag != "identity") stopifnot(z[4L] == sha(out(paste0(tag,"_health.tsv"))))
}
main <- function() {
  if (cmd == "plan") return(make_plan())
  verify(out("plan_manifest.tsv"),out("plan.rds"))
  plan <- kn_dev_rows(load_rds(out("plan.rds")))
  stopifnot(nrow(plan) == 3600L, all(plan$code == fit_code))
  if (cmd == "preflight") {
    x <- plan[plan$chunk == task, ]
    stopifnot(nrow(x) == 4L, !is.na(task))
    return(preflight(x))
  }
  if (cmd == "freeze") return(freeze(plan))
  verify(out("manifest.tsv"),out(c("tasks.tsv","identity.tsv","mapping.rds","remaining.tsv","pilot.tsv")))
  if (cmd %in% c("identity","compare")) {
    y <- tab(out("identity.tsv"))
    if (cmd == "compare") return(check_identity(y))
    r <- one(y[y$task == task, ])
    return(identity_task(r, plan[plan$chunk == r$chunk, ]))
  }
  pass("identity")
  p <- tab(out("tasks.tsv"))
  if (cmd == "pilot_check") return(ready(p,TRUE))
  pass("pilot")
  if (cmd == "production_check") return(ready(p,FALSE))
  pass("production")
  m <- kn_dev_rows(load_rds(out("mapping.rds")))
  if (cmd == "score") return(score_chunk(plan[plan$chunk == task, ],m[m$chunk == task, ],tab(out("production_health.tsv"))))
  if (cmd == "collect") {
    keys <- unique(m$dataset_id)
    kn_run2_assert_guard()
    scores <- do.call(rbind,lapply(keys,function(k) {
      a <- kn_dev_rows(load_rds(score_file(k)))
      stopifnot(nrow(a) == 6L, all(a$dataset_id == k), !anyDuplicated(a$variant))
      a
    }))
    stopifnot(nrow(scores) == 5400L, !anyDuplicated(scores$fit_id), sum(!scores$reused) == 544L)
    save_new(scores,out("scores.rds"))
    save_new(rbind(file_hashes(score_file(keys),"input"),file_hashes(out("scores.rds"))),out("scores_manifest.tsv"))
    cat("Score collection PASS. 5400 planned rows.\n")
    return(invisible(NULL))
  }
  stop("Unknown command")
}
main()
