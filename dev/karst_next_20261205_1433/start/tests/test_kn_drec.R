# test_kn_drec.R -- tests of start/kn_drec.R (recorded divisions D_rec; package S, step S4; note 7.3 and 12).
#   Rscript start/tests/test_kn_drec.R        (a few seconds; one R process)
# Reads: start/kn_drec.R. Writes only to a temporary folder (made-up populations for the script test). Exit status 1 if a check fails.
#
# What it checks:
#  1. D_rec on made-up populations with known growth and known thinning: no thinning; thinning inside the interval; a thinning ON day T0 (not counted: that
#     day's record is taken after it); a thinning on day T1 (counted); thinnings next to both ends; the integer-step rule on days whose decimal value differs
#     from step x 0.1 in floating point; missing records, empty populations.
#  2. the realised rates between thinnings (T7 (c)): max_rate_pp and max_rate_seg on populations whose growth per step is known.
#  3. GUARD: the only function that touches a loaded population file selects `timeline$day`, `timeline$cells`, `passages$step`, `passages$total_before`,
#     `passages$total_after` and nothing else: shown with an object that logs every access (and every bulk access), by the source text, and by poisoning
#     every other element and column (the result does not change). kd_compute() refuses extra columns.
#  4. the script end to end on made-up population files, under the study's strict guard.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(here), "..", ".."))
Sys.setenv(KD_NO_MAIN = "1")
source(file.path(study, "start", "kn_drec.R"))
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
near <- function(a, b, tol = 1e-12) isTRUE(all(abs(a - b) <= tol * pmax(1, abs(b))))

## ---- a made-up population: cells grow by the factor g[s] in step s; at a thinning step the cells before are scaled by `keep`.
## timeline: one row per record step (cells AFTER that step's thinning); passages: one row per thinning step.
make_pop <- function(n_steps, g, thin, keep, record, n0 = 1000) {
  cells <- numeric(n_steps + 1L); cells[1L] <- n0; before <- after <- rep(NA_real_, n_steps + 1L)
  for (s in seq_len(n_steps)) { v <- cells[s] * g[s]; if (s %in% thin) { before[s + 1L] <- v; v <- v * keep; after[s + 1L] <- v }; cells[s + 1L] <- v }
  rs <- record
  list(row = list(population_id = "made_up", t0 = 30), landscape = list(secret = "x"), snapshots = list(`3` = c(a = 1)), missing_days = numeric(0),
       timeline = data.frame(day = rs * 0.1, cells = cells[rs + 1L], mean_rate = 9, mean_fitness = 9, speed_ratio = 9, clones = 1),
       passages = data.frame(step = thin, day = thin * 0.1, total_before = before[thin + 1L], total_after = after[thin + 1L]))
}
tl_pa <- function(p) kd_pick_tables(p)
rec <- function(p, t0, t1) { t <- tl_pa(p); kd_compute(t$timeline, t$passages, t0, t1) }

## ---- 1. D_rec on populations with known growth and thinning ------------------------------------------------------------
g <- 1.02; ns <- 400; rs <- c(0L, 23L, 49L, 70L, 100L, 150L, 200L, 250L, 300L, 400L)
unthinned <- (260 - 100) * log(g) / log(2)                   # steps 101..260
p0 <- make_pop(ns, rep(g, ns), integer(0), 1, c(rs, 260L))
r <- rec(p0, 10, 26)
chk("1 no thinning: D_rec = (steps) ln(g) / ln 2 exactly", near(r$d_rec, unthinned) && r$n_passages == 0L && r$status == "ok", sprintf("%.10f", r$d_rec))
thin <- c(120L, 180L, 240L)
p1 <- make_pop(ns, rep(g, ns), thin, 0.3, c(rs, 260L))
r <- rec(p1, 10, 26)
chk("1 thinnings inside the interval are taken out: D_rec equals the growth alone", near(r$d_rec, unthinned) && r$n_passages == 3L, sprintf("%.10f", r$d_rec))
chk("1 ... and the cell number at T1 is lower than without thinning, so the raw ln ratio would be wrong",
    r$cells_t1 < rec(p0, 10, 26)$cells_t1 && !near((log(r$cells_t1) - log(r$cells_t0)) / log(2), unthinned, 1e-3))
p2 <- make_pop(ns, rep(g, ns), c(100L, 180L), 0.3, c(rs, 260L))            # a thinning ON day T0 = step 100 (record on that day is after the thinning)
r <- rec(p2, 10, 26)
chk("1 a thinning on day T0 is not counted (the record of that day is taken after it): D_rec = growth of the steps 101..260", near(r$d_rec, unthinned) && r$n_passages == 1L, sprintf("passages in the window: %d", r$n_passages))
p3 <- make_pop(ns, rep(g, ns), c(150L, 260L), 0.3, c(rs, 260L))            # a thinning on day T1 = step 260 (counted: it lies between the two snapshots)
r <- rec(p3, 10, 26)
chk("1 a thinning on day T1 is counted: D_rec = growth of the steps 101..260", near(r$d_rec, unthinned) && r$n_passages == 2L, sprintf("passages in the window: %d", r$n_passages))
chk("1 the T1 thinning matters: leaving it out would give another number", !near((log(r$cells_t1) - log(r$cells_t0)) / log(2) + 1 * log(1 / 0.3) / log(2), unthinned, 1e-6))
p4 <- make_pop(ns, rep(g, ns), c(101L, 259L), 0.5, c(rs, 260L))            # next to both ends
r <- rec(p4, 10, 26)
chk("1 thinnings one step after T0 and one step before T1 are counted", near(r$d_rec, unthinned) && r$n_passages == 2L)
# growth that varies by step: D_rec = sum of ln(g_s) / ln 2 over the steps of the window
gv <- 1 + 0.03 * sin(seq_len(ns) / 20) + 0.01; p5 <- make_pop(ns, gv, c(110L, 140L, 200L, 260L), 0.4, c(rs, 260L))
r <- rec(p5, 10, 26)
chk("1 growth that varies from step to step: D_rec = the sum of ln(g_s) / ln 2 over steps 101..260", near(r$d_rec, sum(log(gv[101:260])) / log(2)))
# the integer-step rule: days whose decimal value is not the step x 0.1 in floating point
days_bad <- which(vapply(1:400, function(s) s * 0.1 != round(s * 0.1, 1), TRUE))
chk("1 the test has steps whose day (step x 0.1) is not the decimal value in floating point (e.g. step 23 = 2.3)", length(days_bad) >= 20L && (23 * 0.1) != 2.3)
p6 <- make_pop(ns, rep(g, ns), c(40L, 60L), 0.5, c(0L, 23L, 49L, 70L, 100L))
r6 <- rec(p6, 2.3, 4.9)
chk("1 a decimal comparison would miss the record of day 2.3 (the integer-step rule finds it)", !(2.3 %in% p6$timeline$day) && r6$status == "ok")
chk("1 ... with the thinning at step 40 (inside 23 < s <= 49) taken out and the one at 60 left out: D_rec = 26 ln(g) / ln 2", near(r6$d_rec, 26 * log(g) / log(2)) && r6$n_passages == 1L, sprintf("%.8f", r6$d_rec))
r <- rec(p0, 10, 27.3); chk("1 a day that is not a record day gives status no_record_t1 and no D_rec", r$status == "no_record_t1" && is.na(r$d_rec))
r <- rec(p0, 11, 26); chk("1 ... and the same at T0 (no_record_t0)", r$status == "no_record_t0" && is.na(r$d_rec))
pz <- p0; pz$timeline$cells[pz$timeline$day == 26] <- 0; r <- rec(pz, 10, 26); chk("1 an empty population at T1 has no D_rec (no_cells_t1)", r$status == "no_cells_t1" && is.na(r$d_rec))
pd <- p0; pd$timeline <- rbind(pd$timeline, pd$timeline[pd$timeline$day == 26, ]); r <- rec(pd, 10, 26); chk("1 two records on one day are refused (several_records_t1)", r$status == "several_records_t1")
chk("1 the interval is T1 - T0 and the table row carries the cell numbers", r$t0 == 10 && r$t1 == 26)

## ---- 2. realised rates between thinnings (cell numbers only) -----------------------------------------------------------------
gv2 <- c(rep(1.01, 150), rep(1.03, ns - 150)); p7 <- make_pop(ns, gv2, c(120L, 160L, 200L, 240L), 0.5, c(rs, 260L))
r <- rec(p7, 10, 26)
pair <- c(sum(log(gv2[121:160])) / (40 * 0.1), sum(log(gv2[161:200])) / (40 * 0.1), sum(log(gv2[201:240])) / (40 * 0.1))
chk("2 max_rate_pp: the largest ln(before_{p+1} / after_p) per day between successive thinnings in the window", near(r$max_rate_pp, max(pair)), sprintf("%.6f", r$max_rate_pp))
seg <- c(sum(log(gv2[101:120])) / (20 * 0.1), pair, sum(log(gv2[241:260])) / (20 * 0.1))
chk("2 max_rate_seg: the largest realised rate over the segmentation of [T0, T1] by the thinnings (first segment from N(T0), last to N(T1))", near(r$max_rate_seg, max(seg)), sprintf("%.6f", r$max_rate_seg))
# max_rate_ovl: pairs of successive passages of the whole file whose segment overlaps the interval (literal reading; defined with one passage inside)
chk("2 max_rate_ovl on p7 (passages 120, 160, 200, 240; window 100..260): the pairs (120,160), (160,200), (200,240) overlap it: the largest of them", near(r$max_rate_ovl, max(pair)))
p8 <- make_pop(ns, gv2, c(120L, 160L, 200L, 240L), 0.5, c(rs, 260L, 130L)); r8 <- rec(p8, 13, 15)   # records at steps 130 and 150
chk("2 max_rate_ovl for a window inside one segment (days 13 to 15 = steps 130 to 150, between the thinnings at 120 and 160): the rate of that segment; max_rate_pp is NA (no passage inside)", near(r8$max_rate_ovl, pair[1L]) && is.na(r8$max_rate_pp) && r8$n_passages == 0L, sprintf("ovl %.6f", r8$max_rate_ovl))
r9 <- rec(p7, 5, 8)
chk("2 max_rate_ovl is NA when the window lies before the first thinning (no pair of passages overlaps it)", is.na(r9$max_rate_ovl))
r <- rec(make_pop(ns, rep(1.02, ns), 150L, 0.5, c(rs, 260L)), 10, 26)
chk("2 one thinning only: max_rate_pp is not defined (NA); max_rate_seg is ln(g) / dt", is.na(r$max_rate_pp) && near(r$max_rate_seg, log(1.02) / 0.1))
r <- rec(make_pop(ns, rep(1.02, ns), 260L, 0.5, c(rs, 260L)), 10, 26)
chk("2 a thinning on day T1: its zero-length last segment is skipped, the rate is ln(g) / dt", near(r$max_rate_seg, log(1.02) / 0.1) && is.na(r$max_rate_pp))

## ---- 3. GUARD: which elements and columns the reader touches --------------------------------------------------------------------
logenv <- new.env(); logenv$log <- character(0)
tracked <- function(x, path = "") structure(list(.x = x, .path = path), class = "tracked")
unw <- function(o) unclass(o)[[".x"]]
logit <- function(o, nm, kind) { logenv$log <- c(logenv$log, paste0(kind, ":", if (nzchar(unclass(o)[[".path"]])) paste0(unclass(o)[[".path"]], "$") else "", nm)) }
`[[.tracked` <- function(x, i, ...) { logit(x, as.character(i), "get"); v <- unw(x)[[i]]
  if (is.list(v)) tracked(v, paste0(if (nzchar(unclass(x)[[".path"]])) paste0(unclass(x)[[".path"]], "$") else "", i)) else v }
`$.tracked` <- function(x, name) { logit(x, name, "get"); v <- unw(x)[[name]]; if (is.list(v)) tracked(v, name) else v }
`[.tracked` <- function(x, ...) { logit(x, "[bulk]", "BULK"); unw(x)[...] }
names.tracked <- function(x) { logit(x, "names()", "BULK"); names(unw(x)) }
length.tracked <- function(x) { logit(x, "length()", "BULK"); length(unw(x)) }
as.list.tracked <- function(x, ...) { logit(x, "as.list()", "BULK"); as.list(unw(x)) }
dim.tracked <- function(x) { logit(x, "dim()", "BULK"); NULL }
pop_big <- make_pop(ns, rep(g, ns), c(120L, 240L), 0.3, c(rs, 260L))
tr <- tracked(pop_big)
out <- kd_pick_tables(tr)
lg <- sort(unique(logenv$log))
chk("3 GUARD: the reader's accesses are exactly timeline, timeline$day, timeline$cells, passages, passages$step, passages$total_before, passages$total_after (no bulk access)",
    identical(lg, sort(c("get:timeline", "get:timeline$day", "get:timeline$cells", "get:passages", "get:passages$step", "get:passages$total_before", "get:passages$total_after"))), paste(lg, collapse = " "))
chk("3 GUARD: the two tables returned hold exactly those columns", identical(names(out$timeline), c("day", "cells")) && identical(names(out$passages), c("step", "total_before", "total_after")))
chk("3 GUARD: the other elements (row, landscape, snapshots, missing_days) and the other columns (mean_rate, mean_fitness, speed_ratio, clones, passages$day) were never accessed",
    !any(grepl("row|landscape|snapshots|missing_days|mean_rate|mean_fitness|speed_ratio|clones|passages\\$day", lg)))
poison <- pop_big; poison$row <- NULL; poison$landscape <- NULL; poison$snapshots <- NULL; poison$missing_days <- NULL
poison$timeline[c("mean_rate", "mean_fitness", "speed_ratio", "clones")] <- NULL; poison$passages$day <- NULL
chk("3 GUARD: with every other element and column removed the result is identical (nothing else is used)", identical(kd_pick_tables(poison), kd_pick_tables(pop_big)))
poison2 <- pop_big; poison2$timeline$mean_rate <- NA_real_; poison2$landscape <- 1:3; poison2$snapshots <- "poison"; poison2$passages$day <- NA_real_
chk("3 GUARD: with every other element and column replaced by other values the result is identical", identical(kd_pick_tables(poison2), kd_pick_tables(pop_big)))
fn_pick <- parse(text = paste(deparse(kd_pick_tables), collapse = "\n"), keep.source = TRUE); pdp <- getParseData(fn_pick); pdp <- pdp[pdp$terminal, ]
strs <- gsub("^[\"']|[\"']$", "", pdp$text[pdp$token == "STR_CONST"])
chk("3 GUARD: the source of kd_pick_tables names only the seven allowed strings", setequal(unique(strs), c("timeline", "passages", "day", "cells", "step", "total_before", "total_after")), paste(sort(unique(strs)), collapse = " "))
body_calls <- unique(pdp$text[pdp$token == "SYMBOL_FUNCTION_CALL"])
chk("3 GUARD: kd_pick_tables calls only [[ and data.frame (and `<-`, list): it reads no file and calls no accessor of other columns", setequal(body_calls, c("data.frame", "list")), paste(body_calls, collapse = " "))
chk("3 GUARD: kd_compute refuses a table with an extra column (nothing but the five columns can enter the computation)",
    inherits(try(kd_compute(cbind(pop_big$timeline), pop_big$passages, 10, 26), silent = TRUE), "try-error") && !inherits(try(kd_compute(out$timeline, out$passages, 10, 26), silent = TRUE), "try-error"))
src <- readLines(file.path(study, "start", "kn_drec.R"))
fn_src <- paste(deparse(kd_read_population), collapse = "\n")
chk("3 GUARD: kd_read_population is readRDS + kd_pick_tables and nothing else touches a loaded file", grepl("readRDS", fn_src) && grepl("kd_pick_tables", fn_src) && !grepl("snapshots|landscape|\\$row|mean_", fn_src))
code_only <- src[!grepl("^\\s*#", src)]
chk("3 GUARD: outside comments, the file names none of snapshots, landscape, mean_rate, mean_fitness, speed_ratio, fitness", !any(grepl("snapshots|landscape|mean_rate|mean_fitness|speed_ratio|fitness", code_only)))

## ---- 4. the script, end to end, under the study's strict guard ------------------------------------------------------------------
tmp <- file.path(tempdir(), "kd_script_test"); dir.create(file.path(tmp, "abm_karst"), recursive = TRUE); dir.create(file.path(tmp, "abm_alfak"), recursive = TRUE)
pa <- make_pop(ns, rep(g, ns), c(150L, 260L), 0.3, c(0L, 100L, 200L, 260L, 300L, 360L, 400L))
pb <- make_pop(ns, rep(1.015, ns), c(130L, 200L), 0.5, c(0L, 100L, 200L, 260L, 300L, 360L))
saveRDS(pa, file.path(tmp, "abm_karst", "pop_a.rds")); saveRDS(pb, file.path(tmp, "abm_alfak", "pop_b.rds"))
tabf <- file.path(tmp, "datasets.tsv")
utils::write.table(data.frame(population_id = c("pop_a", "pop_a", "pop_b", "pop_b", "pop_missing"), generator = c("abm_karst", "abm_karst", "abm_alfak", "abm_alfak", "abm_karst"),
                              design_id = c("T2-i1-d1", "T2-i1-d2", "T2-i1-d1", "S4-d2", "T2-i1-d1"), train_days = c("10;26", "10;26", "10;26", "10;26;30;36", "10;26"),
                              split = "development"), tabf, sep = "\t", quote = FALSE, row.names = FALSE)
outf <- file.path(tmp, "drec.tsv")
st <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "start", "kn_drec.R")), "--datasets", shQuote(tabf), "--pop-root", shQuote(tmp), "--out", shQuote(outf)),
              stdout = TRUE, stderr = TRUE, env = c(paste0("KN_EXTRA_ALLOWED=", tmp), "KD_NO_MAIN="))
cat(st, sep = "\n")
tab <- if (file.exists(outf)) utils::read.delim(outf, stringsAsFactors = FALSE) else NULL
chk("4 the script ran under the guard and wrote the table", !is.null(tab) && is.null(attr(st, "status")))
if (!is.null(tab)) {
  chk("4 one row per population and interval (pop_a: 1; pop_b: 10-26, 26-30, 30-36 = 3; the missing file: 1 row, status no_population_file); duplicates of a population x interval over designs are one row",
      nrow(tab) == 5L && sum(tab$population_id == "pop_a") == 1L && sum(tab$population_id == "pop_b") == 3L && tab$status[tab$population_id == "pop_missing"] == "no_population_file")
  a <- tab[tab$population_id == "pop_a", ]
  chk("4 pop_a: D_rec equals the growth of steps 101..260 (thinnings at 150 and 260 taken out) and the columns lambda_real = ln 2 D_rec, rbar_real = lambda_real / T",
      near(a$d_rec, 160 * log(g) / log(2), 1e-6) && near(a$lambda_real, log(2) * a$d_rec, 1e-6) && near(a$rbar_real, a$lambda_real / 16, 1e-6) && a$n_passages == 2L)
  b <- tab[tab$population_id == "pop_b" & tab$t0 == 10, ]
  chk("4 pop_b 10-26: D_rec = 160 ln(1.015) / ln 2", near(b$d_rec, 160 * log(1.015) / log(2), 1e-6))
  chk("4 the script's columns", identical(names(tab), c("population_id", "generator", "t0", "t1", "cells_t0", "cells_t1", "n_passages", "d_rec", "lambda_real", "rbar_real", "max_rate_ovl", "max_rate_pp", "max_rate_seg", "status")))
}
# the guard refuses a pop-root outside the allowed roots (no KN_EXTRA_ALLOWED)
st2 <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "start", "kn_drec.R")), "--datasets", shQuote(tabf), "--pop-root", shQuote(tmp), "--out", shQuote(file.path(tmp, "x.tsv"))), stdout = TRUE, stderr = TRUE, env = "KD_NO_MAIN="))
chk("4 without the root in KN_EXTRA_ALLOWED the strict guard stops the read of the population table", !is.null(attr(st2, "status")) && any(grepl("outside|allowed|kn_outside", st2)), paste(utils::head(st2, 2), collapse = " | "))

## ---- 5. change C2: --split (default development; sealed refused; no row of another split is read) ----------------------------------------------------
chk("5 kd_filter_split keeps one split; the default is development", { z <- data.frame(population_id = c("a", "b", "c"), split = c("development", "sealed", "calibration")); identical(kd_filter_split(z)$population_id, "a") && identical(kd_filter_split(z, "calibration")$population_id, "c") })
chk("5 kd_filter_split refuses sealed (stop), also when the table has no sealed row", inherits(try(kd_filter_split(data.frame(population_id = "a", split = "development"), "sealed"), silent = TRUE), "try-error"))
chk("5 kd_filter_split refuses a table without a split column (the sealed half could not be told apart)", inherits(try(kd_filter_split(data.frame(population_id = "a")), silent = TRUE), "try-error"))
tab2f <- file.path(tmp, "datasets_split.tsv")
utils::write.table(data.frame(population_id = c("pop_a", "pop_sealed", "pop_cal"), generator = "abm_karst", design_id = "T2-i1-d1", train_days = "10;26", split = c("development", "sealed", "calibration")), tab2f, sep = "\t", quote = FALSE, row.names = FALSE)
run_drec <- function(extra, o) suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "start", "kn_drec.R")), "--datasets", shQuote(tab2f), "--pop-root", shQuote(tmp), "--out", shQuote(o), extra), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_EXTRA_ALLOWED=", tmp), "KD_NO_MAIN=")))
o_dev <- file.path(tmp, "split_dev.tsv"); st_dev <- run_drec(character(0), o_dev)
chk("5 the script's default split is development: pop_a only (the sealed and the calibration populations are not read, not even listed)", is.null(attr(st_dev, "status")) && file.exists(o_dev) && identical(utils::read.delim(o_dev)$population_id, "pop_a"), paste(utils::tail(st_dev, 1), collapse = " "))
o_sl <- file.path(tmp, "split_sealed.tsv"); st_sl <- run_drec(c("--split", "sealed"), o_sl)
chk("5 --split sealed stops the script with a message and writes nothing", !is.null(attr(st_sl, "status")) && any(grepl("sealed", st_sl)) && !file.exists(o_sl), paste(utils::head(st_sl, 2), collapse = " | "))
o_cal <- file.path(tmp, "split_cal.tsv"); st_cal <- run_drec(c("--split", "calibration"), o_cal)
chk("5 --split calibration (the dry run's split) gives pop_cal only", is.null(attr(st_cal, "status")) && file.exists(o_cal) && identical(utils::read.delim(o_cal)$population_id, "pop_cal"))
tab3f <- file.path(tmp, "datasets_nosplit.tsv"); utils::write.table(data.frame(population_id = "pop_a", generator = "abm_karst", design_id = "T2-i1-d1", train_days = "10;26"), tab3f, sep = "\t", quote = FALSE, row.names = FALSE)
st_ns <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "start", "kn_drec.R")), "--datasets", shQuote(tab3f), "--pop-root", shQuote(tmp), "--out", shQuote(file.path(tmp, "ns.tsv"))), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_EXTRA_ALLOWED=", tmp), "KD_NO_MAIN=")))
chk("5 a table without a split column is refused by the script", !is.null(attr(st_ns, "status")) && any(grepl("split", st_ns)) && !file.exists(file.path(tmp, "ns.tsv")))
unlink(tmp, recursive = TRUE)
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
