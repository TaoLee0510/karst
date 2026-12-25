# kn_l1e_fc_make_tasks.R -- the task tables of stage F (step F.3; design/D1e_FORECAST.md 5, 9).
#   Rscript R/kn_l1e_fc_make_tasks.R --baseline T --d4 T --ol1b T --ol1c-map F --label NAME [--presence F] [--out DIR]
#     --baseline  tasks_run2_fit_baseline.tsv   --d4  tasks_run2_fit_d4.tsv   --ol1b  tasks_d4b_fit_ol1b.tsv   (absolute or relative to KN_STUDY)
#     --ol1c-map  the frozen D1c mapping (<run2>/ol1c_20261214/mapping.tsv): its group C rows give the beside forecasts (iso)
#     --presence  l1e_fc_presence.tsv written by `R/kn_l1e_fc_score.R --check-only` (which data sets are kept, K0's status, identity (a)).
#                 Without it the tables are PROVISIONAL (every planned data set counts as kept; the item R sample is taken among all of
#                 them): the manifest says so and hpc/l1e_fc_submit.sh refuses a provisional table.
#     --label, --out  the output folder is <out>/<label>/tables/ (default <out> = <KN_RUN2_OUT>/l1e_fc); an existing table is never overwritten
# Writes: tasks_l1e_fc.tsv (rows of items repro, main, beside), tasks_l1e_fc_default.tsv (F-default rows beyond item R: where identity (a) fails
# or K0 is absent; only with --presence), tasks_l1e_fc_units.tsv (one unit task per planned data set), tasks_l1e_fc_counts.tsv,
# tasks_l1e_fc_checks.txt, tasks_l1e_fc_manifest.tsv (every input and output with its sha256, the code hash, the note's sha256).
# Setup in the order of rule 1 (PLAN_Ver6 5): kn_boot_guard.R first, packages and sources, kn_split_guard_start() LAST; every table with a
# `split` column is read through it (rule 3).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_fc_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
valued <- c("--baseline", "--d4", "--ol1b", "--ol1c-map", "--presence", "--label", "--out")
bad <- a[grepl("^--", a) & !(a %in% valued)]
if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
if (!all(c("--baseline", "--d4", "--ol1b", "--ol1c-map", "--label") %in% a))
  stop("usage: kn_l1e_fc_make_tasks.R --baseline T --d4 T --ol1b T --ol1c-map F --label NAME [--presence F] [--out DIR]", call. = FALSE)
label <- opt("--label")
if (!kl1f_label_ok(label)) stop("--label: letters, digits, _ . - only, not beginning with a dot", call. = FALSE)
f_base <- abs_path(opt("--baseline")); f_d4 <- abs_path(opt("--d4")); f_ol1b <- abs_path(opt("--ol1b")); f_map <- abs_path(opt("--ol1c-map")); f_pres <- abs_path(opt("--presence"))
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(opt("--out"))) file.path(run2_root, "l1e_fc") else abs_path(opt("--out")), label, "tables")
# audit C1: the output folder is checked like the other scripts' write roots: where it lies inside KN_RUN2_OUT it must lie below <KN_RUN2_OUT>/l1e_fc/
if (startsWith(kl1f_norm(odir), paste0(kl1f_norm(run2_root), "/")) && !startsWith(kl1f_norm(odir), paste0(kl1f_norm(run2_root), "/l1e_fc/")))
  stop("the output folder lies inside KN_RUN2_OUT but not below <KN_RUN2_OUT>/l1e_fc/: ", odir, call. = FALSE)
code_files <- file.path(KN_STUDY, "R", c("kn_l1e_fc_make_tasks.R", "kn_l1e_fc_lib.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
tab_base <- kn_split_guard_start(f_base)                                           # (3) the tables, through the guard, LAST setup step
tab_d4 <- kn_split_guard_start(f_d4); tab_ol1b <- kn_split_guard_start(f_ol1b); map <- kn_split_guard_start(f_map)
pres <- if (!is.null(f_pres)) kn_split_guard_start(f_pres) else NULL
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
note("stage F task tables, code hash %s, note %s (%s)", code_hash, KL1F$note_sha256, KL1F$version)
if (file.exists(file.path(odir, "tasks_l1e_fc.tsv"))) stop("the table exists: ", file.path(odir, "tasks_l1e_fc.tsv"), " (never overwritten; give another --label)", call. = FALSE)

ds <- kl1f_planned_ds(tab_ol1b)
note("planned data sets: %d (iso %d, chr %d, ctx %d); rate ids lit1 %d, lit2 %d, lit3 %d, r1 %d", nrow(ds), sum(ds$group == "iso"), sum(ds$group == "chr"), sum(ds$group == "ctx"),
     sum(ds$rate_id == "lit1"), sum(ds$rate_id == "lit2"), sum(ds$rate_id == "lit3"), sum(ds$rate_id == "r1"))
fr <- kl1f_check_fit_rows(ds, list(tab_base, tab_d4, tab_ol1b))
note("planned fit rows in the three fit tables: %d of %d present", fr$n_planned - nrow(fr$missing), fr$n_planned)
if (!fr$ok) stop(sprintf("S-F2: %d planned fit row(s) are not in the fit tables (first: %s)", nrow(fr$missing), fr$missing$fit_id[1L]), call. = FALSE)
provisional <- is.null(pres)
if (provisional) {
  kept <- ds; k0_elig <- ds; need_default <- ds$dataset_id[0L]
  note("PROVISIONAL: no --presence table; every planned data set counts as kept")
} else {
  need <- c("dataset_id", "kept", "k0_eligible", "id_a_k0")
  if (length(setdiff(need, names(pres)))) stop("the presence table lacks: ", paste(setdiff(need, names(pres)), collapse = ", "), call. = FALSE)
  if (!setequal(pres$dataset_id, ds$dataset_id)) stop("the presence table does not name exactly the planned data sets", call. = FALSE)
  pres <- pres[match(ds$dataset_id, pres$dataset_id), , drop = FALSE]
  kept <- ds[as.logical(pres$kept) %in% TRUE, , drop = FALSE]
  k0_elig <- ds[as.logical(pres$kept) %in% TRUE & as.logical(pres$k0_eligible) %in% TRUE, , drop = FALSE]
  need_default <- ds$dataset_id[as.logical(pres$kept) %in% TRUE & !(as.logical(pres$id_a_k0) %in% TRUE)]
  note("presence table: kept %d of %d; K0 eligible for item R %d; identity (a) fails or K0 absent for %d kept data sets", nrow(kept), nrow(ds), nrow(k0_elig), length(need_default))
}
smp <- kl1f_repro_sample(k0_elig[, c("dataset_id", "group", "rate_id")])
note("item R sample: %d data sets (%d cells with fewer than %d eligible)", nrow(smp$sample), if (is.null(smp$short)) 0L else nrow(smp$short), KL1F$n_repro)
if (!is.null(smp$short)) for (i in seq_len(nrow(smp$short))) note("  cell %s / %s: %d eligible", smp$short$group[i], smp$short$rate_id[i], smp$short$n_eligible[i])
# the frozen O-L1c mapping: group C rows (iso)
need_m <- c("dataset_id", "variant", "frame_group")
if (length(setdiff(need_m, names(map)))) stop("the O-L1c mapping lacks: ", paste(setdiff(need_m, names(map)), collapse = ", "), call. = FALSE)
mc <- map[map$variant %in% c("O-L1c", "O-L1c+B7b") & map$dataset_id %in% ds$dataset_id[ds$group == "iso"], , drop = FALSE]
mg <- tapply(mc$frame_group, mc$dataset_id, function(z) paste(sort(unique(z)), collapse = ","))
if (any(nchar(mg) != 1L)) stop("a data set has two O-L1c groups in the frozen mapping", call. = FALSE)
note("frozen mapping: %d iso data sets with a group (A %d, B %d, C %d)", length(mg), sum(mg == "A"), sum(mg == "B"), sum(mg == "C"))
group_c <- names(mg)[mg == "C"]
if ("row_id" %in% names(mc)) {
  cc <- mc[mc$frame_group == "C", , drop = FALSE]
  want <- kn_run2_fit_id(cc$dataset_id, "karst", ifelse(ds$rate_id[match(cc$dataset_id, ds$dataset_id)] == "r1", "both", "oracle"), cc$variant)
  if (!identical(as.character(cc$row_id), want)) stop("a group C row id of the mapping is not the fit id of its variant", call. = FALSE)
  note("group C row ids of the mapping equal the fit ids of O-L1c and O-L1c+B7b: %d rows", nrow(cc))
}
tasks <- kl1f_task_table(kept, smp$sample$dataset_id, group_c)
def <- kl1f_default_table(kept, need_default, smp$sample$dataset_id)
units <- kl1f_units_table(ds)
note("tasks_l1e_fc.tsv: %d rows (repro %d, main %d, beside %d)", nrow(tasks), sum(tasks$item == "repro"), sum(tasks$item == "main"), sum(tasks$item == "beside"))
note("main rows per variant: %s", paste(names(table(tasks$variant[tasks$item == "main"])), table(tasks$variant[tasks$item == "main"]), sep = " ", collapse = "; "))
note("tasks_l1e_fc_default.tsv: %d rows", if (is.null(def)) 0L else nrow(def))
note("tasks_l1e_fc_units.tsv: %d rows (one per planned data set)", nrow(units))
if (nrow(tasks) + (if (is.null(def)) 0L else nrow(def)) > 15864L) stop("more forecasts than the note's maximum of 15,864", call. = FALSE)
cnt <- as.data.frame(table(item = tasks$item, variant = tasks$variant, group = tasks$group, rate_id = tasks$rate_id), stringsAsFactors = FALSE)
cnt <- cnt[cnt$Freq > 0L, , drop = FALSE]; names(cnt)[names(cnt) == "Freq"] <- "n"

dir.create(odir, recursive = TRUE, showWarnings = FALSE)
w <- function(x, nm) { f <- file.path(odir, nm); kl1f_write_tsv(x, f); f }
out_files <- c(w(tasks, "tasks_l1e_fc.tsv"), if (!is.null(def)) w(def, "tasks_l1e_fc_default.tsv"), w(units, "tasks_l1e_fc_units.tsv"), w(cnt, "tasks_l1e_fc_counts.tsv"))
cf <- file.path(odir, "tasks_l1e_fc_checks.txt"); writeLines(checks, cf)
mf <- rbind(data.frame(kind = "note", path = "design/D1e_FORECAST.md", sha256 = KL1F$note_sha256, stringsAsFactors = FALSE),
            data.frame(kind = "code_hash", path = "R/kn_l1e_fc_make_tasks.R", sha256 = code_hash, stringsAsFactors = FALSE),
            data.frame(kind = "provisional", path = if (provisional) "yes" else "no", sha256 = "-", stringsAsFactors = FALSE),
            data.frame(kind = "input", path = basename(c(f_base, f_d4, f_ol1b, f_map, f_pres)), sha256 = vapply(c(f_base, f_d4, f_ol1b, f_map, f_pres), kn_run2_sha256, ""), stringsAsFactors = FALSE),
            data.frame(kind = "output", path = basename(c(out_files, cf)), sha256 = vapply(c(out_files, cf), kn_run2_sha256, ""), stringsAsFactors = FALSE))
kl1f_write_tsv(mf, file.path(odir, "tasks_l1e_fc_manifest.tsv"))
cat("written to ", odir, "\n", sep = "")
