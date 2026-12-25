# kn_trj_counts.R -- line TRJ, step 0.2: counts of the development half (populations, base landscapes, conditions,
# data sets per design) and the derived planned counts of PLAN_TRJ section 4.
#   Rscript R/kn_trj_counts.R            (run from STUDY; one R process; writes log/TRJ_counts_dev.tsv)
# Reads only design/tables/populations.tsv and design/tables/datasets.tsv, both through kn_split_guard_start()
# (development rows only, header included). It reads no population object, data set, fit or record, and writes
# no data-set or population id to its output: only counts.
#
# Columns used (names found through kn_dev_rows, 2026-12-18):
#   populations: population_id, generator (abm_karst / abm_alfak), condition_id, block_id, replicate, base_seed, rate_id
#   datasets:    population_id, design_id
# Base landscape = block_id + replicate (DESIGN.md 5: B<block>R<replicate>); distinct base_seed is counted as a check.
# Rate level = rate_id: lit1..lit4 are "main", r1 is "controls" (DESIGN.md 4).
#
# Mapping condition_id -> landscape type (DESIGN.md section 2; the table has no type column):
#   M-G controls : G-w0p2, G-w0p4, G-w0p8, G-w1p6           (N-flat is its own row "N-flat")
#   M-G global   : MG-J2-global, MG-J3-global, MG-J4-global
#   M-G patchy   : MG-J{2,3,4}-P{2,4,8}-{g,s}
#   M-G variants : MG-cont-P4-g, MG-J3-P4-g-eqh, MG-J3-P4-g-match
#   M-F          : MF-*
#   M-D          : MD-*
#   anything else is written as type "unmapped" (and reported); no error is raised for it.

# (1) kn_guard first
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
# (2) packages and sources: none besides the guard
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
# (3) the tables, through the guard, LAST setup step
pop <- kn_split_guard_start(file.path(KN_STUDY, "design", "tables", "populations.tsv"))
dsx <- kn_split_guard_start(file.path(KN_STUDY, "design", "tables", "datasets.tsv"))
stopifnot(is.data.frame(pop), is.data.frame(dsx), nrow(pop) > 0L)
need_p <- c("population_id", "generator", "condition_id", "block_id", "replicate", "base_seed", "rate_id")
need_d <- c("population_id", "design_id")
if (!all(need_p %in% names(pop))) stop("populations: missing column(s): ", paste(setdiff(need_p, names(pop)), collapse = ", "), call. = FALSE)
if (!all(need_d %in% names(dsx))) stop("datasets: missing column(s): ", paste(setdiff(need_d, names(dsx)), collapse = ", "), call. = FALSE)

type_of <- function(cond) {
  ifelse(cond %in% c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6"), "M-G controls",
  ifelse(cond == "N-flat", "N-flat",
  ifelse(grepl("^MG-J[234]-global$", cond), "M-G global",
  ifelse(grepl("^MG-J[234]-P[248]-[gs]$", cond), "M-G patchy",
  ifelse(cond %in% c("MG-cont-P4-g", "MG-J3-P4-g-eqh", "MG-J3-P4-g-match"), "M-G variants",
  ifelse(grepl("^MF-", cond), "M-F",
  ifelse(grepl("^MD-", cond), "M-D", "unmapped")))))))
}
pop$type <- type_of(pop$condition_id)
pop$bl <- paste0(pop$block_id, "R", pop$replicate)
pop$level_class <- ifelse(pop$rate_id %in% c("lit1", "lit2", "lit3", "lit4"), "main", ifelse(pop$rate_id == "r1", "controls", "other_rate"))

out <- list()
add <- function(table, key, value) out[[length(out) + 1L]] <<- data.frame(table = table, key = as.character(key), value = as.character(value), stringsAsFactors = FALSE)
nd <- function(x) length(unique(x))
tabulate_by <- function(table, d, by, with_bl = TRUE) {
  k <- do.call(paste, c(lapply(by, function(b) d[[b]]), sep = " | "))
  for (g in sort(unique(k))) {
    s <- d[k == g, , drop = FALSE]
    add(table, paste0(g, " | populations"), nrow(s))
    if (with_bl) add(table, paste0(g, " | base_landscapes"), nd(s$bl))
  }
}

# 1. populations
add("1_populations", "total", nrow(pop))
for (g in sort(unique(pop$generator))) add("1_populations", paste0("generator ", g), sum(pop$generator == g))
for (r in sort(unique(pop$rate_id))) add("1_populations", paste0("rate ", r), sum(pop$rate_id == r))
add("1_populations", "main (lit1-lit4)", sum(pop$level_class == "main"))
add("1_populations", "controls (r1)", sum(pop$level_class == "controls"))
add("1_populations", "other rate id", sum(pop$level_class == "other_rate"))
add("1_populations", "duplicate population_id", sum(duplicated(pop$population_id)))

# 2. base landscapes and conditions
add("2_landscapes_conditions", "base_landscapes total", nd(pop$bl))
add("2_landscapes_conditions", "base_landscapes main", nd(pop$bl[pop$level_class == "main"]))
add("2_landscapes_conditions", "base_landscapes controls", nd(pop$bl[pop$level_class == "controls"]))
add("2_landscapes_conditions", "distinct base_seed (check)", nd(pop$base_seed))
add("2_landscapes_conditions", "conditions", nd(pop$condition_id))
add("2_landscapes_conditions", "conditions of type unmapped", nd(pop$condition_id[pop$type == "unmapped"]))

# 3. by landscape type x rate level; by condition x rate level x generator
tabulate_by("3a_type_x_rate", pop, c("type", "rate_id"))
tabulate_by("3b_condition_x_rate_x_generator", pop, c("condition_id", "rate_id", "generator"))

# 4. data sets per population, designs T2-i2-d2, S4-d2, S8-d2 (counts only)
for (des in c("T2-i2-d2", "S4-d2", "S8-d2")) {
  n_ds <- table(factor(dsx$population_id[dsx$design_id == des], levels = pop$population_id))
  add("4_datasets_per_population", paste0(des, " | populations with exactly one"), sum(n_ds == 1L))
  add("4_datasets_per_population", paste0(des, " | populations with none"), sum(n_ds == 0L))
  add("4_datasets_per_population", paste0(des, " | populations with more than one"), sum(n_ds > 1L))
  add("4_datasets_per_population", paste0(des, " | data sets of populations not in the table"), sum(!(dsx$population_id[dsx$design_id == des] %in% pop$population_id)))
}

# 5. derived planned counts (PLAN_TRJ section 4): default arm = all populations, oracle arm = lit1-lit4 only
add("5_planned", "default arm populations (all)", nrow(pop))
add("5_planned", "oracle arm populations (lit1-lit4)", sum(pop$level_class == "main"))

res <- do.call(rbind, out)
dir.create(file.path(KN_STUDY, "log"), showWarnings = FALSE)
write.table(res, file.path(KN_STUDY, "log", "TRJ_counts_dev.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("TRJ development counts\n")
show <- res[res$table %in% c("1_populations", "2_landscapes_conditions", "4_datasets_per_population", "5_planned"), ]
for (i in seq_len(nrow(show))) cat(sprintf("  %-28s %-62s %s\n", show$table[i], show$key[i], show$value[i]))
if (any(pop$type == "unmapped")) cat("  NOTE: conditions not mapped to a landscape type:", paste(sort(unique(pop$condition_id[pop$type == "unmapped"])), collapse = ", "), "\n")
cat("written: log/TRJ_counts_dev.tsv (", nrow(res), "rows )\n")
