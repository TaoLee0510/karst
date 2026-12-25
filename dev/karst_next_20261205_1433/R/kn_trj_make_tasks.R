# kn_trj_make_tasks.R -- the task tables of line TRJ (step 2.1; design/DT_TRJ.md revision 1 sections 2, 9.1, 11.3, 11.4).
#   Rscript R/kn_trj_make_tasks.R --label NAME [--out DIR] [--datasets T] [--populations T] [--fit-baseline T] [--forecast-baseline T] [--e-truth T] [--presence F]
#     --datasets, --populations   the frozen design tables (default design/tables/datasets.tsv and populations.tsv)
#     --fit-baseline, --forecast-baseline, --e-truth   package E's task tables tasks_run2_fit_baseline.tsv, tasks_run2_forecast_baseline.tsv, tasks_run2_truth.tsv
#                  (default <KN_RUN2_OUT>/tables/; absolute or relative to KN_STUDY)
#     --presence   trj_presence.tsv written by the check-only step (columns population_id, split, eligible): the populations whose package E KARST forecast
#                  records of dsA and dsB (default arm) have completed run records with status ok or partial. Without it the tables are PROVISIONAL
#                  (every population counts as eligible for the item R sample): the manifest says so and the submit script must refuse them.
#     --label, --out  the output folder is <out>/<label>/tables/ (default <out> = <KN_RUN2_OUT>/trj); an existing table is never overwritten
# Writes: tasks_trj_truth.tsv (truth step, A2), tasks_trj_fit.tsv, tasks_trj_forecast.tsv, tasks_trj_targets.tsv, tasks_trj_units.tsv, tasks_trj_samples.tsv,
#         tasks_trj_counts.tsv, tasks_trj_checks.txt, tasks_trj_manifest.tsv (every input and output with its sha256, the code hash, the note's sha256).
# Setup in the order of rule 1 (PLAN_Ver5 5): kn_boot_guard.R first, packages and sources, kn_split_guard_start() LAST; every table with a `split` column is read
# through it (rule 3). Package E's files are sourced, never edited. No record (population, data set, truth object, fit, forecast, target) is read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages({ library(digest) })                                 # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
valued <- c("--label", "--out", "--datasets", "--populations", "--fit-baseline", "--forecast-baseline", "--e-truth", "--presence")
bad <- a[grepl("^--", a) & !(a %in% valued)]
if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
if (!("--label" %in% a)) stop("usage: kn_trj_make_tasks.R --label NAME [--out DIR] [--datasets T] [--populations T] [--fit-baseline T] [--forecast-baseline T] [--e-truth T] [--presence F]", call. = FALSE)
label <- opt("--label")
if (!ktrj_label_ok(label)) stop("--label: letters, digits, _ . - only, not beginning with a dot", call. = FALSE)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
tdir <- file.path(run2_root, "tables")
f_ds <- abs_path(opt("--datasets", file.path("design", "tables", "datasets.tsv"))); f_pop <- abs_path(opt("--populations", file.path("design", "tables", "populations.tsv")))
f_fit <- abs_path(opt("--fit-baseline", file.path(tdir, "tasks_run2_fit_baseline.tsv"))); f_fc <- abs_path(opt("--forecast-baseline", file.path(tdir, "tasks_run2_forecast_baseline.tsv")))
f_tr <- abs_path(opt("--e-truth", file.path(tdir, "tasks_run2_truth.tsv"))); f_pres <- abs_path(opt("--presence"))
odir <- file.path(if (is.null(opt("--out"))) file.path(run2_root, "trj") else abs_path(opt("--out")), label, "tables")
# the output folder is checked like the other scripts' write roots: where it lies inside KN_RUN2_OUT it must lie below <KN_RUN2_OUT>/trj/
if (startsWith(ktrj_norm(odir), paste0(ktrj_norm(run2_root), "/")) && !startsWith(ktrj_norm(odir), paste0(ktrj_norm(run2_root), "/trj/")))
  stop("the output folder lies inside KN_RUN2_OUT but not below <KN_RUN2_OUT>/trj/: ", odir, call. = FALSE)
code_files <- file.path(KN_STUDY, "R", c("kn_trj_make_tasks.R", "kn_trj_lib.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
ds_all <- kn_split_guard_start(f_ds)                                                # (3) the tables, through the guard, LAST setup step
pops_all <- kn_split_guard_start(f_pop)
e_fit <- kn_split_guard_start(f_fit); e_fc <- kn_split_guard_start(f_fc); e_tr <- kn_split_guard_start(f_tr)
pres <- if (!is.null(f_pres)) kn_split_guard_start(f_pres) else NULL
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
note("TRJ task tables, code hash %s, note %s (%s)", code_hash, KTRJ$note_sha256, KTRJ$version)
if (file.exists(file.path(odir, "tasks_trj_fit.tsv"))) stop("the table exists: ", file.path(odir, "tasks_trj_fit.tsv"), " (never overwritten; give another --label)", call. = FALSE)

# the data sets of the three designs, with the population's own rate (the frozen design tables; development rows only, through the guard)
ds <- kn_run2_join_rates(ds_all[ds_all$design_id %in% KTRJ$designs, , drop = FALSE], pops_all)
note("development data sets of the three designs: %d (%s)", nrow(ds), paste(names(table(ds$design_id)), table(ds$design_id), sep = " ", collapse = "; "))
pp <- ktrj_population_table(ds)
n_main <- vapply(KTRJ$main_levels, function(l) sum(pp$rate_id == l), 0L); n_r1 <- sum(pp$rate_id == "r1")
note("populations: %d (lit1 %d, lit2 %d, lit3 %d, lit4 %d; r1 %d)", nrow(pp), n_main[["lit1"]], n_main[["lit2"]], n_main[["lit3"]], n_main[["lit4"]], n_r1)

# the item R sample and the pilot (N 9.1)
provisional <- is.null(pres)
if (provisional) { eligible <- NULL; note("PROVISIONAL: no --presence table; every population counts as eligible for the item R sample") } else {
  if (length(setdiff(c("population_id", "eligible"), names(pres)))) stop("the presence table lacks: population_id, eligible", call. = FALSE)
  if (!setequal(pres$population_id, pp$population_id)) stop("the presence table does not name exactly the planned populations", call. = FALSE)
  eligible <- pres$population_id[as.logical(pres$eligible) %in% TRUE]
  note("presence table: %d of %d populations eligible", length(eligible), nrow(pp))
}
smp <- ktrj_samples(pp[, c("population_id", "set", "rate_id")], eligible)
note("item R sample: %d populations; pilot: %d; cells %d, cells with fewer than two populations in the pilot %d", length(smp$r), length(smp$pilot), nrow(smp$cells), sum(smp$cells$short))
for (i in which(smp$cells$short)) note("  cell %s: n %d, eligible %d, pilot %d", smp$cells$cell[i], smp$cells$n[i], smp$cells$n_eligible[i], smp$cells$in_pilot[i])

# package E's records the TRJ rows rely on (names only; N 11.4 items 3 to 5, no value): the reused fits, the truth rows of dsA, the KARST forecasts of dsA and dsB
reused <- do.call(rbind, lapply(c("T2-i2-d2", "S4-d2"), function(des) {
  x <- ds[ds$design_id == des, , drop = FALSE]
  do.call(rbind, lapply(KR2$fit_methods, function(m) rbind(
    data.frame(id = kn_run2_fit_id(x$dataset_id, m, kn_run2_arm_key("default", x$rate_id, m), "default"), arm = "default", stringsAsFactors = FALSE),
    { y <- x[x$rate_id %in% KTRJ$main_levels, , drop = FALSE]; data.frame(id = kn_run2_fit_id(y$dataset_id, m, kn_run2_arm_key("oracle", y$rate_id, m), "default"), arm = "oracle", stringsAsFactors = FALSE) })))
}))
miss_fit <- reused$id[!(reused$id %in% e_fit$row_id)]
note("package E's reused fit records (dsA, dsB x 3 methods): planned %d (default arm %d, oracle arm %d); present in the fit table %d; missing %d",
     nrow(reused), sum(reused$arm == "default"), sum(reused$arm == "oracle"), sum(reused$id %in% e_fit$row_id), length(miss_fit))
if (length(miss_fit)) stop(sprintf("S-T2: %d reused fit row(s) are not in package E's fit table (first: %s)", length(miss_fit), miss_fit[1L]), call. = FALSE)
dsA <- ds[ds$design_id == KTRJ$designs[["A"]], , drop = FALSE]; dsB <- ds[ds$design_id == KTRJ$designs[["B"]], , drop = FALSE]
miss_tr <- paste0(dsA$dataset_id, "__truth"); miss_tr <- miss_tr[!(miss_tr %in% e_tr$row_id)]
note("package E's truth rows of dsA: %d planned, %d missing", nrow(dsA), length(miss_tr))
if (length(miss_tr)) stop(sprintf("S-T2: %d truth row(s) of dsA are not in package E's truth table", length(miss_tr)), call. = FALSE)
kf <- c(kn_run2_fc_id(dsA$dataset_id, "karst", kn_run2_arm_key("default", dsA$rate_id, "karst"), "none"), kn_run2_fc_id(dsB$dataset_id, "karst", kn_run2_arm_key("default", dsB$rate_id, "karst"), "none"))
miss_kf <- kf[!(kf %in% e_fc$row_id)]
note("package E's KARST forecast rows of dsA and dsB (default arm): %d planned, %d missing (needed by R1, R2 d, I1)", length(kf), length(miss_kf))
if (length(miss_kf)) stop(sprintf("S-T2: %d KARST forecast row(s) of package E are not in its forecast table", length(miss_kf)), call. = FALSE)

# the TRJ tables
tt <- ktrj_task_tables(ds, smp$r, smp$pilot)
note("tasks_trj_truth.tsv: %d rows (one per population, two TRJ truth objects each)", nrow(tt$truth))
note("tasks_trj_fit.tsv: %d rows (main %d, item R %d); new fits %d (default arm %d, oracle arm %d); prediction refits %d (default %d, oracle %d)",
     nrow(tt$fit), sum(tt$fit$item == "main"), sum(tt$fit$item == "repro"),
     sum(tt$fit$item == "main" & tt$fit$variant %in% KTRJ$new_fit_variants), sum(tt$fit$item == "main" & tt$fit$variant %in% KTRJ$new_fit_variants & tt$fit$arm %in% c("default", "both")),
     sum(tt$fit$item == "main" & tt$fit$variant %in% KTRJ$new_fit_variants & tt$fit$arm == "oracle"),
     sum(tt$fit$item == "main" & tt$fit$variant == KTRJ$refit_variant), sum(tt$fit$item == "main" & tt$fit$variant == KTRJ$refit_variant & tt$fit$arm %in% c("default", "both")),
     sum(tt$fit$item == "main" & tt$fit$variant == KTRJ$refit_variant & tt$fit$arm == "oracle"))
note("tasks_trj_forecast.tsv: %d rows (main %d, item R %d)", nrow(tt$forecast), sum(tt$forecast$item == "main"), sum(tt$forecast$item == "repro"))
note("tasks_trj_targets.tsv: %d rows; tasks_trj_units.tsv: %d rows", nrow(tt$targets), nrow(tt$units))
cc <- ktrj_check_counts(tt, n_main, n_r1)
for (i in seq_len(nrow(cc))) note("count %-28s expected %6d actual %6d %s", cc$item[i], as.integer(cc$expected[i]), as.integer(cc$actual[i]), if (cc$ok[i]) "ok" else "DIFFERS")
if (!all(cc$ok)) stop("the task tables differ from the formulas of N 11.3 (S-T2)", call. = FALSE)
full <- identical(unname(n_main), unname(KTRJ$expected_full$main)) && n_r1 == KTRJ$expected_full$r1
if (full) {
  ac <- ktrj_count_tables(tt)
  lit <- KTRJ$literal_full
  ok_l <- vapply(names(lit), function(i) identical(as.integer(ac[[i]]), as.integer(lit[[i]])), NA)
  note("the full design: the literal numbers of N 11.3 (14,100 new fits = 8,000 + 6,100; 8,460 refits; 1,600 truth tasks; 39,860 forecast runs = 24,000 + 15,860; 21,560 at 5e-5; 3,200 target records; 1,600 unit tasks): %s",
       if (all(ok_l)) "all equal" else paste("DIFFER:", paste(names(lit)[!ok_l], collapse = ", ")))
  if (!all(ok_l)) stop("the task tables differ from the literal numbers of N 11.3 (S-T2)", call. = FALSE)
} else note("the design is not the full one (lit1 327, lit2 295, lit3 302, lit4 296; r1 380): the formulas of N 11.3 were applied to its own populations")
note("item R: %d TRJ-A-default fits and %d TRJ-A-repro forecasts planned (R3 reruns the same rows under a second label)", sum(tt$fit$item == "repro"), sum(tt$forecast$item == "repro"))
note("pilot: %d populations, every row of the tables for them: %d fit rows, %d forecast rows", length(smp$pilot), sum(tt$fit$pilot), sum(tt$forecast$pilot))

cnt <- rbind(
  cbind(table = "fit", as.data.frame(table(item = tt$fit$item, variant = tt$fit$variant, method = tt$fit$method, arm = tt$fit$arm, rate_id = tt$fit$rate_id), stringsAsFactors = FALSE)),
  cbind(table = "forecast", as.data.frame(table(item = tt$forecast$item, variant = tt$forecast$variant, method = tt$forecast$method, arm = tt$forecast$arm, rate_id = tt$forecast$rate_id), stringsAsFactors = FALSE)))
cnt <- cnt[cnt$Freq > 0L, , drop = FALSE]; names(cnt)[names(cnt) == "Freq"] <- "n"

dir.create(odir, recursive = TRUE, showWarnings = FALSE)
w <- function(x, nm) { f <- file.path(odir, nm); ktrj_write_tsv(x, f); f }
out_files <- c(w(tt$truth, "tasks_trj_truth.tsv"), w(tt$fit, "tasks_trj_fit.tsv"), w(tt$forecast, "tasks_trj_forecast.tsv"), w(tt$targets, "tasks_trj_targets.tsv"),
               w(tt$units, "tasks_trj_units.tsv"), w(smp$cells, "tasks_trj_samples.tsv"), w(cnt, "tasks_trj_counts.tsv"))
cf <- file.path(odir, "tasks_trj_checks.txt"); writeLines(checks, cf)
inputs <- c(f_ds, f_pop, f_fit, f_fc, f_tr, f_pres)
mf <- rbind(data.frame(kind = "note", path = "design/DT_TRJ.md", sha256 = KTRJ$note_sha256, stringsAsFactors = FALSE),
            data.frame(kind = "code_hash", path = "R/kn_trj_make_tasks.R", sha256 = code_hash, stringsAsFactors = FALSE),
            data.frame(kind = "provisional", path = if (provisional) "yes" else "no", sha256 = "-", stringsAsFactors = FALSE),
            data.frame(kind = "input", path = basename(inputs), sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),
            data.frame(kind = "output", path = basename(c(out_files, cf)), sha256 = vapply(c(out_files, cf), kn_run2_sha256, ""), stringsAsFactors = FALSE))
ktrj_write_tsv(mf, file.path(odir, "tasks_trj_manifest.tsv"))
cat("written to ", odir, "\n", sep = "")
