# test_ua_s1_axis1_Ver2.R -- second version (the scripts of the fix round, findings S1 to S7 and remark R1 of log/UA_1.3s_audit_B.md) line UA, step 1.2s part B (the six items of the landscape error), on made-up data only, with answers worked out by hand (design/D_UA_STAGE1_r4.md part 6, 8.2, 8.3). A new file.
# Part 1: the pure functions. Part 2: the three steps (tables, profile, score) end to end in a small made-up copy of the study, with a stand-in for R/kn_ua_axis1_pkg.R (no karst needed).
#   Rscript R/tests/test_ua_s1_axis1_Ver2.R (writes only below results_local/ua/tests/tmp_axis1_<pid>)
# Exit 0 = every test passed.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R", "kn_ua_axis1_lib.R")) source(file.path(KN_STUDY, "R", f))
for (m in c("tables", "profile", "score")) kax_check_files(KN_STUDY, m)
ka4u_code_files <- function(mode = "units") character(0)
for (f in setdiff(unique(c(kax_deps("profile"), kax_deps("score"))), c("R/kn_boot_guard.R", "R/kn_guard.R"))) source(file.path(KN_STUDY, f))
kl2g_guard(KN_STUDY)
invisible(kn_split_guard_start())                  # the split guard again, by name (idempotent): the last setup step

N_FAIL <- 0L; N_PASS <- 0L
check <- function(name, expr) {
  r <- tryCatch(isTRUE(expr), error = function(e) conditionMessage(e))
  if (isTRUE(r)) { N_PASS <<- N_PASS + 1L; cat("PASS ", name, "\n", sep = "") } else { N_FAIL <<- N_FAIL + 1L; cat("FAIL ", name, if (is.character(r)) paste0(": ", r), "\n", sep = "") }
}
stops <- function(expr, pattern) { e <- tryCatch({ expr; NULL }, error = function(e) e); !is.null(e) && grepl(pattern, conditionMessage(e)) }
eq <- function(a, b) isTRUE(all.equal(unname(a), unname(b), tolerance = 1e-12))
tmp <- file.path(KN_STUDY, "results_local", "ua", "tests", paste0("tmp_axis1_", Sys.getpid()))
dir.create(tmp, recursive = TRUE, showWarnings = FALSE)

# ---- the made-up data set: two neighbouring majors on five chromosomes ------------------------------------------------------------------------
lab <- function(v) paste(v, collapse = ".")
M1 <- "2.2.2.2.2"; M2 <- "3.2.2.2.2"; NB <- "2.3.2.2.2"; DR <- "4.4.2.2.2"       # major, major one step away, a neighbour with cells, a karyotype with cells outside the domain
steps1 <- function(k) { v <- as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]); unlist(lapply(seq_along(v), function(i) sapply(c(1L, -1L), function(d) { w <- v; w[i] <- w[i] + d; lab(w) }))) }
GRID <- unique(c(M1, M2, steps1(M1), steps1(M2)))
mk_nodes <- function(dropped = TRUE, t0 = c(20, 5, 3, 1), t1 = c(30, 25, 4, 1)) {
  k <- c(GRID, if (dropped) DR)
  obs <- c(M1, M2, NB, DR)
  n <- data.frame(karyotype = k, stringsAsFactors = FALSE)
  n$count_t0 <- ifelse(k %in% obs, t0[match(k, obs)], 0); n$count_t1 <- ifelse(k %in% obs, t1[match(k, obs)], 0)
  n$distance <- ifelse(n$count_t0 + n$count_t1 > 0, 0L, 1L)
  n$partner <- k == "1.2.2.2.2"; n$in_benchmark <- !n$partner
  n$rate <- ifelse(k == "2.1.2.2.2", 2, 1); n$fitness <- n$rate
  n$multiplier <- ifelse(k %in% c(NB, "4.2.2.2.2"), 2, 1); n$dominant <- NA_integer_
  n
}
mk_counts <- function(dropped = TRUE, dt = 11) { m <- matrix(c(20, 5, 3, 1, 30, 25, 4, 1), 4L, dimnames = list(c(M1, M2, NB, DR), c("0", as.character(dt)))); if (dropped) m else m[1:3, ] }
mk_pred <- function(nodes) {
  v <- stats::setNames(rep(0, nrow(nodes)), nodes$karyotype)
  set <- c(`1.2.2.2.2` = -1, `2.1.2.2.2` = -0.2, `4.2.2.2.2` = 0.3, `2.3.2.2.2` = 0.5, `4.4.2.2.2` = -2)
  v[intersect(names(set), names(v))] <- set[intersect(names(set), names(v))]
  data.frame(karyotype = names(v), fitness = unname(v), sd = NA_real_, stringsAsFactors = FALSE)
}

cat("## sets\n")
check("own sets by condition and rate: pool3, the two backgrounds; lit4 and other groups are none",
      identical(kax_set_of_own(c("MD-G0p8-iso-x2", "MD-J3P4g-chr-x1p3", "G-w0p8", "MG-J3-P4-g", "MD-G0p8-iso-x2", "N-flat"), c("lit1", "r1", "lit2", "lit3", "lit4", "lit1")),
                c("own_pool3", "own_pool3", "bg-G", "bg-MG", NA, NA)))
check("coupled sets: five levels with the chromosome twins, the hinge twin left out",
      identical(kax_set_of_cpl(c("CPL-J3P4g-str", "CPL-J3P4g-m0p25-chr-x2", "CPL-J3P4g-p0p25", "CPL-J3P4g-hng", "CPL-J3P4g-str-hng")), c("cpl_old15", "cpl_old15", "cpl_old15", NA, NA)))

cat("## domain\n")
cn <- mk_counts(); fn <- function(counts, dt) list(labels = c(M1, M2, NB), n_major = 2L, dropped = c(DR, "9.9.9.9.9"), counts = rbind(counts, `9.9.9.9.9` = c(0, 0)))
d <- kax_domain(cn, c(NB, M2, M1), fn, 11)
check("domain equal as a set: majors are the first n_major labels of the package, dropped only with a training cell", identical(d$majors, c(M1, M2)) && identical(d$dropped, DR))
check("planted: a domain of the record that differs stops", stops(kax_domain(cn, c(M1, M2), fn, 11), "differs from the record"))
check("planted: a stored dropped field that differs stops", stops(kax_domain(cn, c(M1, M2, NB), fn, 11, stored_dropped = DR), "dropped karyotypes of the stored fit object"))
check("a stored dropped field that agrees passes", identical(kax_domain(cn, c(M1, M2, NB), fn, 11, stored_dropped = c("9.9.9.9.9", DR))$dropped, DR))
check("planted: node counts that are not the data set's stop", stops(kax_check_nodes(mk_nodes(t1 = c(30, 25, 5, 1)), cn), "differ from the data set"))

cat("## item 1 by hand\n")
n1 <- data.frame(karyotype = c("a", "b", "c", "d"), distance = c(0L, 0L, 0L, 1L), count_t0 = c(6, 0, 1, 0), count_t1 = c(4, 3, 0, 0), in_benchmark = TRUE, rate = c(1, 2, 4, 3), stringsAsFactors = FALSE)
p1 <- data.frame(karyotype = c("a", "b", "d"), fitness = c(0.5, 1, 2.5), stringsAsFactors = FALSE)
x <- kax_item1(n1, p1, "c"); v <- kax_item1_values(x)
# centred on a (the one reference node): truth 0, 1, 3, 2; prediction 0, 0.5, none = 0, 2; errors 0, -0.5, -3, 0
check("counts and sums of squared error, nodes with cells and all nodes", x$n_cells == 3 && x$n_cells_drop == 1 && eq(x$sse_cells, 9.25) && eq(x$sse_cells_drop, 9) && eq(x$sst_cells_drop, 9) && x$n_all == 4 && x$n_all_drop == 1 && eq(x$sse_all, 9.25))
check("shares and RMSE over the RMSE of no difference", eq(v$share_dropped_counted, 1 / 3) && eq(v$share_sqerr_counted, 9 / 9.25) && eq(v$rmse_rel_zero_counted, 1) && eq(v$share_dropped_allnodes, 0.25))
v <- kax_item1_values(kax_item1(n1, p1, character(0)))
check("no dropped karyotype: shares 0, no ratio", v$share_dropped_counted == 0 && v$share_sqerr_counted == 0 && is.na(v$rmse_rel_zero_counted) && v$share_sqerr_allnodes == 0)
x <- kax_item1(n1, p1[p1$karyotype != "a", ], "c")
check("no prediction for the reference node: the prediction is 0 everywhere (as km_whole_landscape)", eq(x$sse_all, 0 + 1 + 9 + 4))

cat("## item 2 by hand\n")
par <- c(a = 10, b = 30, c = 40, d = 20)
n2 <- data.frame(karyotype = c("a", "b", "c", "d"), rate = c(0, 0, 1, 3), stringsAsFactors = FALSE)
x <- kax_item2(par, "a", c("c", "d"), n2)
check("share of the off-map starting cells that lie on dropped karyotypes, share of all, cell-weighted SD x 70",
      x$status == "ok" && eq(x$value, 60 / 90) && eq(x$share_all, 0.6) && x$off_cells == 90 && x$off_dropped_cells == 60 && x$n_kar == 2 && eq(x$sd70, sqrt(8 / 9) * 70))
x <- kax_item2(par, NULL, c("c", "d"), n2)
check("a data set without a map: status no_map, no value", x$status == "no_map" && is.na(x$value) && is.na(x$share_all))
x <- kax_item2(par, c("a", "b", "c", "d"), character(0), n2)
check("every starting cell on the map: status no_off, share of all 0", x$status == "no_off" && is.na(x$value) && x$share_all == 0)
x <- kax_item2(par, "a", character(0), n2)
check("a data set without a dropped karyotype: value 0", x$value == 0 && x$share_all == 0 && x$n_kar == 0 && is.na(x$sd70))
x <- kax_item2(par, "a", c("c", "d"), n2[n2$karyotype != "d", ])
check("a dropped karyotype without a true rate is counted and left out of the SD", x$n_kar == 1 && x$n_no_rate == 1 && x$sd70 == 0)

cat("## items 3 and 6: two neighbouring majors, by hand\n")
nd <- mk_nodes(dropped = FALSE); pr <- mk_pred(nd); Fv <- stats::setNames(pr$fitness, pr$karyotype)
u <- kax_units(nd, GRID, c(M1, M2), list(read = Fv), Fv, 1.1e-4, 0.5, 11)
i3 <- kax_item3(u)
row <- function(n, c) unlist(i3[i3$nodes == n & i3$cell == c, c("n_low_den", "n_low", "n_sign_den", "n_sign")])
# one-sided units: M1 chr1 (the informed neighbour is M2), M1 chr2, M2 chr1. p - t: -1, -1.2, 0.3; only M1 chr2 has |t| >= theta (t = 1, p = -0.2)
check("10 units; the one-sided ones: wrongly low 2 of 3, wrong sign 1 of 1", nrow(u$U) == 10L && eq(row("study", "onesided"), c(3, 2, 1, 1)))
check("event units (marked side informed): M1 chr2 only; the unit marked on its uninformed side is not one", eq(row("study", "event"), c(1, 1, 1, 1)) && eq(row("study", "event_loose"), c(1, 1, 1, 1)))
check("both edges between benchmark nodes: M1 chr1 (its loss neighbour is a partner node) drops", eq(row("bench", "onesided"), c(2, 1, 1, 1)))
check("planted: theta above the errors counts none as wrongly low", { u2 <- kax_units(nd, GRID, c(M1, M2), list(read = Fv), Fv, 1.1e-4, 2, 11); i <- kax_item3(u2); i$n_low[i$nodes == "study" & i$cell == "onesided"] == 0 })
check("no units: zero counts", all(kax_item3(NULL)$n_low_den == 0))
i6 <- kax_item6(nd, pr, GRID, c(M1, M2))
# neighbours that are benchmark, in the domain and not a major: M1 has 8 (M2 and the partner out), M2 has 9 (M1 out). With cells: NB only
check("neighbours of both majors, counted once per major; medians with and without training cells apart", i6$n_cells == 1 && i6$n_nocells == 16 && eq(i6$med_cells, 0.5) && eq(i6$med_nocells, 0))
check("a neighbour outside the fit domain is left out", kax_item6(nd, pr, setdiff(GRID, NB), c(M1, M2))$n_cells == 0)
bb <- data.frame(count_t1 = c(1, 3, 0), fitness = c(1, 2, 9))
check("2 x beta x interval x cell-weighted division rate of the last time point", eq(kax_bcast(bb, 1e-4, 11), 2e-4 * 11 * 7 / 4))

cat("## item 4 by hand\n")
n4 <- data.frame(karyotype = c("M", "R", "x", "y", "z", "w", "v"), count_t0 = c(5, 0, 0, 0, 0, 0, 0), stringsAsFactors = FALSE)
e4 <- data.frame(lo = c("M", "R", "R", "M", "M"), hi = c("x", "y", "z", "w", "v"), base = c(TRUE, TRUE, FALSE, TRUE, TRUE), dr = c(1, 2, -1, -2, 0.1), large = c(TRUE, TRUE, TRUE, TRUE, FALSE), stringsAsFactors = FALSE)
x <- kax_item4(e4, c(0.5, 1, -1, NA, 0), c("M", "R"), n4)
g <- function(n, cols) unlist(x[x$nodes == n, cols])
check("risen major (no cell at the first time point): share of large-step |dr| and dr^2", x$n_risen_majors[1L] == 1 && eq(g("study", c("n_large", "abs_all", "abs_risen", "sq_all", "sq_risen")), c(4, 6, 3, 10, 5)) && eq(g("bench", c("n_large", "abs_all", "abs_risen")), c(3, 5, 2)))
check("R-large sums for edges with and without a risen end", eq(g("study", c("n_r", "pr_r", "rr_r", "n_o", "pr_o", "rr_o")), c(2, 3, 5, 1, 0.5, 1)) && eq(g("bench", c("n_r", "pr_r", "rr_r")), c(1, 2, 4)))

cat("## item 5 by hand\n")
check("classes by the training cells of the far end", identical(kax_far_class(c(0, 1, 2, 4, 5, 19, 20)), c("far0", "far1", "far2-4", "far2-4", "far5-19", "far5-19", "far20+")))
n5 <- data.frame(count_t0 = c(0, 1, 3, 10, 30, 25), count_t1 = c(0, 0, 0, 0, 0, 0))
e5 <- data.frame(lo_i = c(1, 2, 3, 3, 5), hi_i = c(5, 5, 4, 4, 6), base = c(TRUE, TRUE, FALSE, TRUE, TRUE), large = c(TRUE, FALSE, TRUE, FALSE, FALSE), dr = c(1, 0.2, -1, 0.1, 0.3))
x <- kax_item5(e5, c(0.5, 0.1, -0.25, 0.4, 0.3), n5)
g <- function(n, k, cols) unlist(x[x$nodes == n & x$class == k, cols])
check("large steps: every edge (study) and benchmark edges (bench)", eq(g("study", "far0", c("n_L", "pr_L", "rr_L")), c(1, 0.5, 1)) && eq(g("study", "far2-4", c("n_L", "pr_L", "rr_L")), c(1, 0.25, 1)) && g("bench", "far2-4", "n_L") == 0)
check("small steps: benchmark edges that are not large, the same for both", eq(g("study", "far1", c("n_S", "e2_S", "rr_S")), c(1, 0.01, 0.04)) && eq(g("bench", "far2-4", c("n_S", "e2_S", "rr_S")), c(1, 0.09, 0.01)) && eq(g("study", "far20+", c("n_S", "e2_S")), c(1, 0)) && g("study", "far5-19", "n_S") == 0)

cat("## pooled shares, rows, rule, check of 6.3\n")
pl <- data.frame(base = c("A", "A", "A", "B", "B", "B", "C", "C"), den = c(10, 5, 5, 9, 5, 5, 20, 20), num = c(5, 0, 0, 1, 1, 1, 1, 1))
check("pooled share: at least 20 units from at least 3 data sets", { b <- kax_pooled(pl); identical(b$base, "A") && eq(b$value, 0.25) && b$den == 20 && b$n_ds == 3 })
r <- kax_row("own_pool3", 2L, "all", "bench", "oracle", "lit1-3", "q", as.character(1:6), c(1, 2, 3, 4, 5, 6), role = "main")
check("6 bases: median, mean and an interval", r$n_bases == 6 && r$median == 3.5 && r$mean == 3.5 && is.finite(r$lo) && is.finite(r$hi) && r$lo <= 3.5 && r$hi >= 3.5 && r$interval == "shown")
r <- kax_row("own_pool3", 2L, "all", "bench", "oracle", "lit1-3", "q", as.character(1:5), c(1, 2, 3, 4, 5), role = "main")
check("5 bases: values, no interval", r$median == 3 && is.na(r$lo) && is.na(r$hi) && grepl("not shown", r$interval))
i2 <- data.frame(set = c("own_pool3", "cpl_old15", "own_pool3"), arm = c("oracle", "oracle", "default"), rates = c("lit1-3", "lit2", "lit1-3"), quantity = "share_dropped_of_off_map",
                 median = c(0.10, 0.0999, 0.9), mean = 0.5, n_bases = 7L, lo = 0, hi = 1, stringsAsFactors = FALSE)
x <- kax_item2_rule(i2)
check("rule of item 2: at least 10% of the true-rate arm (the default arm does not count)", identical(x$set, c("own_pool3", "cpl_old15")) && identical(x$at_least_line, c("yes", "no")) && eq(x$median, c(0.10, 0.0999)))
check("rule of item 2 without a value: not read", identical(kax_item2_rule(NULL)$at_least_line, c("not read", "not read")))
s1 <- data.frame(cell = c(rep("event", 6), rep("onesided", 3)), nodes = "study", base = c("A", "A", "A", "B", "B", "B", "A", "A", "A"), n_low_den = c(10, 5, 5, 10, 5, 5, 20, 20, 20), n_low = c(5, 0, 0, 10, 5, 0, 1, 1, 1))
KAX$check63 <- list(units = 40L, bases = 2L, median = 0.5, total = 60L)
check("check of 6.3 that comes out", all(kax_check63(s1)$equal == "yes") && eq(kax_check63(s1)$found, c(40, 2, 0.5, 60)))
KAX$check63 <- list(units = 612L, bases = 11L, median = 0.147, total = 22594L)
check("planted: a check of 6.3 that does not come out says so, row by row", all(kax_check63(s1)$equal == "no"))

# the resampling key is the set and the reading: the ends of an interval of a median hardly move with the key, so the key itself is read
seen <- character(0); kus_summary_kept <- kus_summary
kus_summary <- function(base, value, key, ...) { seen <<- c(seen, key); kus_summary_kept(base, value, key, ...) }
invisible(kax_row("own_pool3", 2L, "all", "bench", "oracle", "lit1-3", "q", as.character(1:6), 1:6, role = "main"))
invisible(kax_row("bg-G", 5L, "far0", "study", "default", "lit2", "r_large", as.character(1:6), 1:6, role = "beside"))
kus_summary <- kus_summary_kept
check("resampling keys name the set, the item, the cell, the nodes, the arm and the rates (spec 1.3)", identical(seen, c("UA|boot|own_pool3|item2:all:bench:oracle:lit1-3", "UA|boot|bg-G|item5:far0:study:default:lit2")))

cat("## the tables\n")
meta <- data.frame(dataset_id = paste0("d", 1:6), set = "own_pool3", base = as.character(1:6), rate_id = "lit1", interval = 11, arm = "oracle", status = "ok", stringsAsFactors = FALSE)
i5 <- do.call(rbind, lapply(1:6, function(i) data.frame(dataset_id = paste0("d", i), arm = "oracle", nodes = "study", class = KAX$classes, n_L = c(5, 4, 0, 0, 0), pr_L = c(1, 1, 0, 0, 0), rr_L = c(2, 2, 0, 0, 0),
                                                        n_S = c(0, 5, 5, 0, 0), e2_S = c(0, 1, 3, 0, 0), rr_S = c(0, 4, 4, 0, 0), stringsAsFactors = FALSE)))
i3t <- data.frame(dataset_id = "d1", arm = "oracle", frame = "arm", nodes = "study", cell = "onesided", n_low_den = 30L, n_low = 3L, n_sign_den = 30L, n_sign = 3L)
tb <- kax_tables(meta, list(item5 = i5, item3 = i3t))
pick <- function(q, k) tb$item5[tb$item5$set == "own_pool3" & tb$item5$arm == "oracle" & tb$item5$rates == "lit1-3" & tb$item5$nodes == "study" & tb$item5$quantity == q & tb$item5$cell == k, ]
i4 <- function(n) data.frame(dataset_id = paste0("d", 1:6), arm = "oracle", nodes = "study", n_risen_majors = 1L, n_large = n, abs_all = 4, abs_risen = 1, sq_all = 8, sq_risen = 2,
                             n_r = 0L, pr_r = 0, rr_r = 0, n_o = 0L, pr_o = 0, rr_o = 0, stringsAsFactors = FALSE)
size4 <- function(n) { x <- kax_tables(meta, list(item4 = i4(n)))$item4; x[x$set == "own_pool3" & x$arm == "oracle" & x$rates == "lit1-3" & x$nodes == "study" & x$quantity == "size_share_abs", ] }
check("the size share of item 4 needs 5 large edges in a base: with 5 a value, with 4 none", size4(5L)$n_bases == 6L && size4(5L)$median == 0.25 && size4(4L)$n_bases == 0L && is.na(size4(4L)$median))
check("an empty class counts as 0 in the share of small-step squared error", pick("share_of_small_sqerr", "far0")$n_bases == 6 && pick("share_of_small_sqerr", "far0")$median == 0 && pick("share_of_small_sqerr", "far1")$median == 0.25 && pick("share_of_small_sqerr", "far2-4")$median == 0.75)
check("R-large needs 5 edges, R-small 5 small edges; an empty class has no value", pick("r_large", "far0")$median == 0.5 && pick("r_large", "far1")$n_bases == 0 && pick("r_small", "far1")$median == 0.5 && pick("r_small", "far0")$n_bases == 0)
check("the main reading of items 5 is every node, true-rate arm, lit1-3", pick("r_large", "far0")$role == "main" && pick("r_large", "far0")$interval == "shown")
i5n <- i5; i5n$n_S <- 0; check("no small edge at all: no share", { t2 <- kax_tables(meta, list(item5 = i5n)); all(t2$item5$n_bases[t2$item5$quantity == "share_of_small_sqerr"] == 0) })
check("item 3 is left out of a set that is not among the multiplier sets", { t2 <- kax_tables(meta, list(item3 = i3t), setdiff(KAX$sets, "own_pool3")); is.null(t2$item3) || !any(t2$item3$set == "own_pool3") })
truth1 <- list(dataset_id = "x", base_id = "1", condition_id = "c", rate_level = "lit1", generator = "g", design_id = "T2-i1-d1", truth_valid = TRUE, component_class = NULL, patches_crossed = NA_real_, nodes = mk_nodes(), beta_own = 1.1e-4)
dom1 <- list(domain = GRID, majors = c(M1, M2), dropped = DR)
fit1 <- list(status = "ok", prediction = mk_pred(mk_nodes()), prediction_on = "nodes", map = data.frame(k = c(M1, M2), mean = 1), beta_given = 1.1e-4)
ed <- kax_edges(truth1)
a1 <- kax_arm_items(truth1, fit1, dom1, mk_counts(), 11, ed, NULL)
truth2 <- truth1; truth2$nodes$multiplier <- NULL
a2 <- kax_arm_items(truth2, fit1, dom1, mk_counts(), 11, kax_edges(truth2), NULL)
check("a truth object without `multiplier`: no item 3, the other items unchanged", is.null(a2$item3) && !is.null(a1$item3) && identical(a1$item6, a2$item6) && identical(a1$item4, a2$item4) && identical(a1$item2, a2$item2))
check("planted: a theta in the truth summary that is not the edge table's stops", { t3 <- truth1; t3$summary <- list(theta = 0.5); stops(kax_edges(t3), "theta") })
check("planted: a sourced file off its pin stops", { keep <- KAX$pins; KAX$pins[["R/kn_d4_table_lib.R"]] <- paste(rep("0", 64), collapse = ""); r <- stops(kax_check_files(KN_STUDY, "profile"), "pinned sha256"); KAX$pins <- keep; r })

# ---- part 2: the three steps in a made-up copy of the study -----------------------------------------------------------------------------------
cat("## end to end in a made-up study\n")
STAND_IN <- '
kax_pkg_load <- function() invisible(TRUE)
kax_pkg <- function() list(build_id = Sys.getenv("UA_TEST_BUILD", "stand-in-build"), domain = function(counts, dt) {
  counts <- as.matrix(counts); tot <- rowSums(counts); maj <- rownames(counts)[tot >= 10]; maj <- maj[order(-tot[maj], maj)]
  nb <- unlist(lapply(maj, function(k) { v <- as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]); unlist(lapply(seq_along(v), function(i) sapply(c(1L, -1L), function(d) { w <- v; w[i] <- w[i] + d; paste(w, collapse = ".") }))) }))
  labels <- unique(c(maj, nb))
  if (Sys.getenv("UA_TEST_DOMAIN") == "short") labels <- labels[-length(labels)]
  list(labels = labels, n_major = length(maj), dropped = setdiff(rownames(counts), labels), counts = counts)
})
'
wr <- function(x, f, items = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f)
  sha <- kn_run2_sha256(f); it <- c(list(status = "ok", result_sha256 = sha), items)
  kn_run2_write_tsv(data.frame(item = names(it), value = vapply(it, as.character, ""), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
  sha
}
make_study <- function(fake) {
  dir.create(file.path(fake, "R"), recursive = TRUE)
  l <- readLines(file.path(KN_STUDY, KUS$gap_list)); paths <- sub("^[0-9a-f]{64} +", "", l)
  copy <- function(p) { dir.create(dirname(file.path(fake, p)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(KN_STUDY, p), file.path(fake, p)) }
  for (p in paths) if (file.exists(file.path(KN_STUDY, p))) copy(p)
  for (p in c("R/kn_ua_s1_lib.R", "R/kn_ua_kh.R", "R/kn_ua_s1_io.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_s1_add_lib.R", "R/kn_ua_axis1_profile_Ver2.R", "R/kn_ua_axis1_score_Ver2.R", names(KAX$pins), KUS$spec_file)) copy(p)
  writeLines(STAND_IN, file.path(fake, "R", "kn_ua_axis1_pkg.R"))
  nl <- vapply(paths[file.exists(file.path(fake, paths))], function(p) paste0(digest::digest(file = file.path(fake, p), algo = "sha256"), "  ", p), "")
  lf <- file.path(fake, KUS$gap_list); dir.create(dirname(lf), recursive = TRUE); writeLines(nl, lf)
  lib <- readLines(file.path(fake, "R", "kn_ua_s1_lib.R"))
  writeLines(sub(KUS$gap_list_sha256, digest::digest(file = lf, algo = "sha256"), lib, fixed = TRUE), file.path(fake, "R", "kn_ua_s1_lib.R"))
  dir.create(file.path(fake, "isolation")); file.copy(file.path(KN_STUDY, "isolation", "SEALED.tsv"), file.path(fake, "isolation", "SEALED.tsv"))
  dir.create(file.path(fake, "log")); writeLines(c("PASS", paste0(KUS$spec_sha256, "  ", KUS$spec_file)), file.path(fake, KUS$spec_gate))
  gs <- file.path(fake, KUS$gap_root, "score_u1", "gap_manifest.tsv")
  kn_run2_write_tsv(data.frame(file = "gap_split.tsv", sha256 = strrep("a", 64), stringsAsFactors = FALSE), gs)
  writeLines(c("PASS", paste0(kn_run2_sha256(gs), "  score_u1/gap_manifest.tsv")), file.path(fake, "gap_gate.txt"))

  # ---- the data sets
  own <- rbind(data.frame(base = 101L, i = 1:20, condition_id = "MD-G0p8-iso-x2", rate_id = "lit1", case = "plain"),
               data.frame(base = 102:107, i = 1L, condition_id = "MD-G0p8-iso-x2", rate_id = "lit1", case = c("no_map", "no_dropped", "invalid", "fit_error", "fit_missing", "plain")),
               data.frame(base = 108:110, i = 1L, condition_id = "MD-G0p8-iso-x2", rate_id = c("lit2", "lit3", "r1"), case = "plain"),
               data.frame(base = 201:206, i = 1L, condition_id = "G-w0p8", rate_id = "lit1", case = "plain"),
               data.frame(base = 301:302, i = 1L, condition_id = "MG-J3-P4-g", rate_id = "lit1", case = "plain"))
  own$pop <- "own"
  cpl <- data.frame(base = 401:415, i = 1L, condition_id = c(rep("CPL-J3P4g-str", 12), rep("CPL-J3P4g-m0p25-chr-x2", 3)), rate_id = "lit2", case = "plain", pop = "cpl")
  extra <- data.frame(base = c(401L, 999L), i = 1:2, condition_id = c("CPL-J3P4g-hng", "CPL-J3P4g-str"), rate_id = "lit2", case = "left_out", pop = "cpl")
  all <- rbind(own, cpl, extra, data.frame(base = 206L, i = 2L, condition_id = "G-w0p8", rate_id = "lit1", case = "cell_invalid", pop = "own"))
  all$design_id <- sprintf("T2-i%d-d1", ifelse(all$base == 101L, (all$i - 1L) %% 3L + 1L, 1L))
  all$design_id[all$case == "cell_invalid"] <- "T2-i1-d2"
  all$interval <- KUS$intervals[as.integer(sub("^T2-i([123])-d[123]$", "\\1", all$design_id))]
  all$dataset_id <- sprintf("uax_%d_%d__%s", all$base, all$i, all$design_id)
  n <- nrow(all)
  dt <- file.path(fake, "design", "tables"); dir.create(dt, recursive = TRUE, showWarnings = FALSE)
  wt <- function(x, name) utils::write.table(x, file.path(dt, name), sep = "\t", quote = FALSE, row.names = FALSE)
  wt(data.frame(population_id = c(paste0("uapop_", seq_len(n)), "uapop_sealed"), split = c(rep("development", n), "sealed"), beta = 1.1e-4), "populations.tsv")
  wt(data.frame(dataset_id = all$dataset_id, population_id = paste0("uapop_", seq_len(n)), split = "development"), "datasets.tsv")
  wt(data.frame(bias_dataset_id = "uabias_1", split = "development"), "datasets_bias.tsv")
  wt(data.frame(landscape_id = "ualand_1", split = "development"), "landscapes.tsv")

  ab <- function(p) file.path(fake, p)
  cells <- unique(data.frame(condition_id = all$condition_id, design_id = all$design_id, generator = "abm_alfak", measure = "fit", rate_set = ifelse(all$rate_id == "r1", "r1 control", "main"), label = "ok", stringsAsFactors = FALSE))
  cells$label[cells$condition_id == "G-w0p8" & cells$design_id == "T2-i1-d2"] <- KD4T$cell_label[1L]
  kn_run2_write_tsv(cells, ab(KAX$cells))
  x <- readLines(file.path(fake, "R", "kn_ua_axis1_lib.R"))
  x <- sub(KAX$cells_sha256, digest::digest(file = ab(KAX$cells), algo = "sha256"), x, fixed = TRUE)
  x <- sub("chunk = 100L", "chunk = 10L", x, fixed = TRUE)
  writeLines(x, file.path(fake, "R", "kn_ua_axis1_lib.R"))

  fit_rows <- list()
  for (k in seq_len(n)) {
    s <- all[k, ]; ds <- s$dataset_id
    dropped <- s$case != "no_dropped"
    root <- if (s$pop == "own") KAX$run2_root else KL2G$src$stagec
    data_root <- if (s$pop == "own") KAX$own_data else KL2G$src$stagec
    variant <- if (s$pop == "own") "default" else KAX$cpl_variant
    arms <- if (s$rate_id == "r1") "both" else c("oracle", "default")
    ids <- vapply(arms, function(a) kn_run2_fit_id(ds, "karst", a, variant), "")
    fit_rows[[k]] <- data.frame(row_id = ids, dataset_id = ds, base_seed = as.character(s$base), condition_id = s$condition_id, design_id = s$design_id, generator = "abm_alfak", rate_id = s$rate_id,
                                split = "development", n_tp = 2L, method = "karst", variant = variant, arm = arms, pop = s$pop, stringsAsFactors = FALSE)
    if (s$case == "left_out") next
    counts <- mk_counts(dropped, s$interval)
    dsha <- wr(list(dataset_id = ds, counts = counts), file.path(ab(data_root), "datasets", "abm_alfak", paste0(ds, ".rds")))
    nodes <- mk_nodes(dropped)
    truth <- list(dataset_id = ds, base_id = as.character(s$base), condition_id = s$condition_id, rate_level = s$rate_id, generator = "abm_alfak", design_id = s$design_id, truth_valid = s$case != "invalid",
                  component_class = NULL, patches_crossed = NA_real_, nodes = nodes, beta_own = 1.1e-4, summary = list(theta = 0.005))
    wr(list(dataset_id = ds, row_id = paste0(ds, "__truth"), status = "ok", truth = truth), file.path(ab(root), "truths", "truth", s$rate_id, paste0(ds, "__truth.rds")))
    for (a in arms) {
      if (s$case == "fit_missing" && a == "default") next
      err <- s$case == "fit_error" && a == "default"
      domain <- kax_pkg_stand()$domain(counts, s$interval)
      map_k <- if (s$pop == "cpl") M1 else c(M1, M2)
      rec <- list(dataset_id = ds, method = "karst", arm = a, variant = variant, status = if (err) "error" else "ok", domain = domain$labels, beta_given = 1.1e-4,
                  prediction = if (err) NULL else mk_pred(nodes), prediction_on = if (err) "none" else "nodes",
                  map = if (err || s$case == "no_map") NULL else data.frame(k = map_k, mean = 1, in_domain = TRUE, stringsAsFactors = FALSE),
                  extra = list(build = list(build_id = "stand-in-build")), state = if (s$pop == "cpl") list(fit = list(dropped = domain$dropped)) else NULL)
      wr(rec, kn_run2_out_file(ab(root), list(kind = "fit", method = "karst", rate_id = s$rate_id, row_id = unname(ids[[a]]))), list(`cmp:input_sha256:dataset` = dsha))
    }
  }
  fit_rows <- do.call(rbind, fit_rows)
  # the fit task tables with their manifests
  o <- fit_rows[fit_rows$pop == "own", setdiff(names(fit_rows), "pop")]
  noise <- o[1:2, ]; noise$row_id <- paste0("noise_", 1:2); noise$n_tp <- c(4L, 2L); noise$rate_id <- c("lit1", "lit4")        # a series row and a lit4 row: left out
  o <- rbind(o, noise)
  of <- file.path(ab(KAX$own_tables), KAX$own_table)
  kn_run2_write_tsv(o, of)
  kn_run2_write_tsv(data.frame(role = "output", file = file.path(KAX$own_tables, KAX$own_table), sha256 = kn_run2_sha256(of), stringsAsFactors = FALSE), file.path(ab(KAX$own_tables), KAX$table_manifest))
  cdir <- file.path(ab(KL2G$src$stagec), "tables")
  cp <- fit_rows[fit_rows$pop == "cpl", setdiff(names(fit_rows), "pop")]
  half <- cp$base_seed %in% as.character(401:407)
  for (j in 1:2) kn_run2_write_tsv(cp[if (j == 1L) half else !half, ], file.path(cdir, KAX$cpl_tables[[j]]))
  kn_run2_write_tsv(data.frame(role = "output", file = file.path("tables", KAX$cpl_tables), sha256 = vapply(file.path(cdir, KAX$cpl_tables), kn_run2_sha256, ""), stringsAsFactors = FALSE), file.path(cdir, KAX$table_manifest))
  # the a4c units table: which base seeds are the old ones
  udir <- file.path(ab(KL2G$src$a4cpl), "tables"); uf <- file.path(udir, KL2G$src$units_table[["cpl"]])
  units <- rbind(data.frame(dataset_id = all$dataset_id[all$pop == "cpl" & all$case == "plain"], base_seed = as.character(401:415), group = "cpl", level = "str", twin = "no", seeds = "old", split = "development", stringsAsFactors = FALSE),
                 data.frame(dataset_id = all$dataset_id[all$base == 999L], base_seed = "999", group = "cpl", level = "str", twin = "no", seeds = "new", split = "development", stringsAsFactors = FALSE))
  kn_run2_write_tsv(units, uf)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(uf), sha256 = kn_run2_sha256(uf), stringsAsFactors = FALSE), file.path(udir, KL2G$src$units_manifest[["cpl"]]))
  all
}
kax_pkg_stand <- function() { e <- new.env(parent = globalenv()); eval(parse(text = STAND_IN), e); e$kax_pkg() }
run <- function(fake, script, a, env = character(0)) {
  o <- suppressWarnings(system2("env", c("-u", "KN_OUT", "-u", "KN_STUDY", "-u", "RVSIM_LIB", "-u", "KN_SUPERSEDE", "-u", "KN_CODE_HASH", env, shQuote(file.path(R.home("bin"), "Rscript")), "--vanilla",
                                         shQuote(file.path(fake, "R", script)), shQuote(a)), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), text = paste(o, collapse = "\n"))
}
show <- function(r) if (r$status != 0L) cat(r$text, "\n")

fake <- file.path(tmp, "study")
all <- make_study(fake)
root <- file.path(fake, "results_hpc", "ua", "ua_s1_20990101")
env <- c(paste0("KN_UA_S1_OUT=", root), "KN_UA_S1_TAG=u1")
prof <- function(a, more = character(0)) run(fake, "kn_ua_axis1_profile_Ver2.R", a, c(env, more))
score <- function(a = character(0), tg = "u1", gtag = "u1", rt = root, more = character(0)) run(fake, "kn_ua_axis1_score_Ver2.R", c("--root", rt, "--tag", tg, "--gap-tag", gtag, a), more)
gate <- c("--gap-gate", file.path(fake, "gap_gate.txt"))

r <- prof("tables"); show(r)
said_tables <- r$text
check("tables: 38 own data sets in 4 tasks, 15 coupled in 2 (hinge, new base seed, series and lit4 rows left out)", r$status == 0L && grepl("table own: 38 data sets, 4 tasks", r$text) && grepl("table cpl: 15 data sets, 2 tasks", r$text))
check("tables: base seeds of each set beside the spec's", grepl("set own_pool3: 29 data sets, 10 base seeds (spec: 23)", r$text, fixed = TRUE) && grepl("set cpl_old15: 15 data sets, 15 base seeds (spec: 15)", r$text, fixed = TRUE))
check("tables: own sets for lit1 to lit3 without r1, data sets and base seeds (S4)", grepl("set own_pool3, lit1 to lit3 without r1: 28 data sets, 9 base seeds (spec: 23)", said_tables, fixed = TRUE) &&
        grepl("set bg-G, lit1 to lit3 without r1: 7 data sets, 6 base seeds", said_tables, fixed = TRUE) && grepl("set bg-MG, lit1 to lit3 without r1: 2 data sets, 2 base seeds", said_tables, fixed = TRUE))
# S3: part A's tables in the same folder do not stop part B's table job; part B's own file does
other <- function(label) { d <- file.path(fake, "results_hpc", "ua", label, "tables"); dir.create(d, recursive = TRUE); d }
tabs_at <- function(label) run(fake, "kn_ua_axis1_profile_Ver2.R", "tables", paste0("KN_UA_S1_OUT=", file.path(fake, "results_hpc", "ua", label)))
dA <- other("ua_s1_20990102"); writeLines("a", file.path(dA, "tasks_ua_s1_units.tsv")); writeLines("a", file.path(dA, "ua_s1_manifest.tsv"))
r <- tabs_at("ua_s1_20990102"); show(r)
check("part A's files in <label>/tables do not stop part B; no .partial file stays", r$status == 0L && setequal(list.files(dA), c("tasks_ua_s1_units.tsv", "ua_s1_manifest.tsv", "tasks_ua_axis1_own.tsv", "tasks_ua_axis1_cpl.tsv", "ua_axis1_manifest.tsv")))
dB <- other("ua_s1_20990103"); writeLines("a", file.path(dB, "tasks_ua_axis1_own.tsv"))
r <- tabs_at("ua_s1_20990103")
check("planted: a file of part B in <label>/tables refuses, and nothing is added", r$status != 0L && grepl("never overwritten", r$text) && identical(list.files(dB), "tasks_ua_axis1_own.tsv"))
r <- prof("tables")
check("planted: the tables are not made twice", r$status == 1L && grepl("never overwritten", r$text))
T_OWN <- file.path(root, "tables", "tasks_ua_axis1_own.tsv"); T_CPL <- file.path(root, "tables", "tasks_ua_axis1_cpl.tsv")
r <- prof(c(T_OWN, "1"), "KN_SUPERSEDE=1")
check("planted: KN_SUPERSEDE is refused", r$status != 0L && grepl("KN_SUPERSEDE", r$text))
r <- run(fake, "kn_ua_axis1_profile_Ver2.R", c(T_OWN, "1"), c(env[1L], "KN_UA_S1_TAG=u9", "UA_TEST_BUILD=another"))
check("planted: another karst build than the stored fits' stops", r$status == 1L && grepl("not the build of the stored fit", r$text))
r <- run(fake, "kn_ua_axis1_profile_Ver2.R", c(T_OWN, "1"), c(env[1L], "KN_UA_S1_TAG=u8", "UA_TEST_DOMAIN=short"))
check("planted: a domain that differs from the record's stops (spec 8.3)", r$status == 1L && grepl("differs from the record", r$text))
first <- all$dataset_id[all$base == 101L & all$i == 10L]                             # the first row of task 1 (radix order)
dsf <- file.path(fake, KAX$own_data, "datasets", "abm_alfak", paste0(first, ".rds")); keep <- readRDS(dsf)
bad <- keep; bad$counts[1L, 2L] <- 31; saveRDS(bad, dsf)
r <- run(fake, "kn_ua_axis1_profile_Ver2.R", c(T_OWN, "1"), c(env[1L], "KN_UA_S1_TAG=u7"))
check("planted: a data set that is not the one the fit was made from stops", r$status == 1L && grepl("not the one that the fit was made from|differ from the data set", r$text))
saveRDS(keep, dsf)

outs <- c(lapply(1:4, function(i) prof(c(T_OWN, as.character(i)))), lapply(1:2, function(i) prof(c(T_CPL, as.character(i)))))
for (o in outs) show(o)
check("profile: every task runs", all(vapply(outs, function(o) o$status, 0L) == 0L))
said <- paste(vapply(outs, function(o) o$text, ""), collapse = "\n")
check("profile prints counts only, no value (no decimal number)", !grepl("[0-9]\\.[0-9]", said) && grepl("domain checks passed", said))
stat <- unlist(regmatches(said, gregexpr("(truth_invalid|fit_error|fit_missing)=[0-9]+", said)))
tot <- tapply(as.integer(sub(".*=", "", stat)), sub("=.*", "", stat), sum)
check("profile: the invalid truth (both arms), the failed and the missing fit are counted", identical(as.integer(tot[c("fit_error", "fit_missing", "truth_invalid")]), c(1L, 1L, 4L)))
recs_u1 <- lapply(list.files(file.path(root, "axis1", "u1"), "\\.rds$", recursive = TRUE, full.names = TRUE), readRDS)
meta_u1 <- do.call(rbind, lapply(recs_u1, function(x) x$meta))
ci_id <- all$dataset_id[all$case == "cell_invalid"]
check("a data set whose cell is labelled invalid is truth_invalid in both arms, though the truth object says valid", nrow(meta_u1[meta_u1$dataset_id == ci_id, ]) == 2L && all(meta_u1$status[meta_u1$dataset_id == ci_id] == "truth_invalid"))
check("records: n_major and n_domain of every fit read, NA where none (S2)", all(meta_u1$n_major[meta_u1$status == "ok"] == 2L) && all(meta_u1$n_domain[meta_u1$status == "ok"] > 2L) && all(is.na(meta_u1$n_major[meta_u1$status != "ok"])))
# a stored coupled fit with a wrong `dropped` (spec 8.3), and a record whose domain does not list the majors first (R1)
tab_cpl <- kl2g_read_table(T_CPL); d1 <- tab_cpl$dataset_id[tab_cpl$task == 1][1L]
ff <- kn_run2_out_file(file.path(fake, KL2G$src$stagec), list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kn_run2_fit_id(d1, "karst", "oracle", KAX$cpl_variant)))
keep_rec <- readRDS(ff); keep_run <- readLines(paste0(ff, ".run.tsv")); dsha <- kn_run2_record_value(kn_run2_read_record(paste0(ff, ".run.tsv")), "cmp:input_sha256:dataset")
planted_fit <- function(x, tag) { wr(x, ff, list(`cmp:input_sha256:dataset` = dsha)); o <- run(fake, "kn_ua_axis1_profile_Ver2.R", c(T_CPL, "1"), c(env[1L], paste0("KN_UA_S1_TAG=", tag))); saveRDS(keep_rec, ff); writeLines(keep_run, paste0(ff, ".run.tsv")); o }
bad <- keep_rec; bad$state$fit$dropped <- c(bad$state$fit$dropped, "9.9.9.9.9")
r <- planted_fit(bad, "u5")
check("planted: a stored coupled fit with a wrong `dropped` stops the task", r$status != 0L && grepl("dropped karyotypes of the stored fit object", r$text))
bad <- keep_rec; bad$domain <- rev(bad$domain)
r <- planted_fit(bad, "u4")
check("planted: a record's domain that does not list the majors first stops the task (R1)", r$status != 0L && grepl("not the majors", r$text))
# an own truth object without `multiplier`: records of another tag, its task made again
bg <- all$dataset_id[all$base == 201L]
tab_own <- kl2g_read_table(T_OWN); kk <- tab_own$task[match(bg, tab_own$dataset_id)]
tff <- file.path(fake, KAX$run2_root, "truths", "truth", "lit1", paste0(bg, "__truth.rds"))
keep_t <- readRDS(tff); keep_trun <- readLines(paste0(tff, ".run.tsv"))
bad <- keep_t; bad$truth$nodes$multiplier <- NULL; wr(bad, tff)
dir.create(file.path(root, "axis1", "u2")); invisible(file.copy(list.files(file.path(root, "axis1", "u1"), full.names = TRUE), file.path(root, "axis1", "u2"), recursive = TRUE))
invisible(file.remove(list.files(file.path(root, "axis1", "u2", "own"), paste0("^task_", kk, "\\.rds"), full.names = TRUE)))
r <- run(fake, "kn_ua_axis1_profile_Ver2.R", c(T_OWN, as.character(kk)), c(env[1L], "KN_UA_S1_TAG=u2")); show(r)
saveRDS(keep_t, tff); writeLines(keep_trun, paste0(tff, ".run.tsv"))
check("the task with an own truth object without `multiplier` runs", r$status == 0L)
r <- prof(c(T_OWN, "1"))
check("a finished task is not rerun", r$status == 0L && grepl("EXISTS", r$text))

r <- score()
check("planted: without the gap experiment's recomputation gate the scorer refuses", r$status == 1L && grepl("recomputation gate is missing", r$text) && !file.exists(file.path(root, "score", "axis1")))
invisible({ file.rename(file.path(fake, KUS$spec_gate), file.path(fake, "log", "hold")) })
r <- score(gate)
check("planted: without the spec gate it refuses", r$status == 1L && grepl("gate file of the spec is missing", r$text))
invisible({ file.rename(file.path(fake, "log", "hold"), file.path(fake, KUS$spec_gate)) })
rec <- file.path(root, "axis1", "u1", "cpl", "task_2.rds")
invisible({ file.rename(rec, paste0(rec, ".hold")); file.rename(paste0(rec, ".run.tsv"), paste0(rec, ".run.tsv.hold")) })
r <- score(gate)
check("planted: a missing task record: refused, input missing", r$status == 3L && grepl("record\\(s\\) missing", r$text))
invisible({ file.rename(paste0(rec, ".hold"), rec); file.rename(paste0(rec, ".run.tsv.hold"), paste0(rec, ".run.tsv")) })
pf <- file.path(fake, "R", "kn_ua_axis1_profile_Ver2.R"); pkeep <- readLines(pf); cat("# changed\n", file = pf, append = TRUE)
r <- score(gate)
check("planted: records of other code are refused", r$status == 1L && grepl("made by other code", r$text))
writeLines(pkeep, pf)
# S1: the gap experiment's gate is tied to the score it speaks for
gg <- function(l) { p <- file.path(fake, "gate_planted.txt"); writeLines(l, p); c("--gap-gate", p) }
r <- score(gg("PASS")); check("planted: a gate that is PASS alone is refused", r$status == 1L && grepl("sha256 of the gap_manifest", r$text))
r <- score(gg(c("PASS", strrep("0", 64)))); check("planted: a gate with another sha256 is refused", r$status == 1L && grepl("sha256 of the gap_manifest", r$text))
r <- score(gate, gtag = "u9"); check("planted: a gap tag without a score is refused", r$status == 1L && grepl("score of this tag is missing", r$text))
# S5: the root is the label folder and that of KN_UA_S1_OUT
r <- score(gate, rt = file.path(fake, "results_hpc", "ua", "x", "ua_s1_20990101")); check("planted: a root below another folder is refused", r$status != 0L && grepl("ROOT must be the label folder", r$text))
r <- score(gate, more = paste0("KN_UA_S1_OUT=", file.path(fake, "results_hpc", "ua", "ua_s1_20990102"))); check("planted: a root that is not KN_UA_S1_OUT's is refused", r$status != 0L && grepl("not the label folder of KN_UA_S1_OUT", r$text))
r <- score(c(gate, "--tables", file.path(root, "tables"))); check("planted: --tables is no option", r$status != 0L && grepl("is not an option", r$text))
# S4: a fit that is missing stops the run unless a file gives the reason
r <- score(gate)
check("planted: fit_missing without --missing-ok: refused after the counts, nothing written", r$status == 1L && grepl("status fit_missing: 1", r$text) && grepl("--missing-ok FILE names the reason", r$text) && !file.exists(file.path(root, "score")) && !dir.exists(file.path(root, "state")))
file.create(file.path(fake, "empty.txt"))
r <- score(c(gate, "--missing-ok", file.path(fake, "empty.txt"))); check("planted: an empty --missing-ok file is refused", r$status == 1L && grepl("missing or empty", r$text))
writeLines("made-up: one fit left out on purpose", file.path(fake, "missing.txt"))
gate <- c(gate, "--missing-ok", file.path(fake, "missing.txt"))
r <- score(gate)
check("the check of 6.3 does not come out (made-up data): refused before anything is written, found and expected printed",
      r$status == 1L && grepl("check of 6.3 does not come out", r$text) && !file.exists(file.path(root, "score")) && length(list.files(file.path(root, "state"), "^ua_axis1_check_6p3_[0-9]")) == 1L)
sf <- function(n) utils::read.delim(list.files(file.path(root, "state"), paste0("^ua_axis1_check_6p3_", n, "_"), full.names = TRUE)[1L], stringsAsFactors = FALSE)
pd <- kl2g_read_table(list.files(file.path(root, "state"), "^ua_axis1_check_6p3_datasets_", full.names = TRUE)[1L]); pb <- sf("bases")
for (cn in c("n_major", "n_low_den_event", "n_low_den_onesided")) pd[[cn]] <- as.integer(pd[[cn]])
in_frame <- meta_u1[meta_u1$set == "own_pool3" & meta_u1$arm == "oracle" & meta_u1$rate_id %in% KAX$lit, ]
check("beside the four totals: one row per data set of the frame with its majors and units (S2)", setequal(pd$dataset_id, in_frame$dataset_id) && sum(pd$n_low_den_event) == sum(pb$units[pb$cell == "event"]) && sum(pd$n_low_den_onesided) == sum(pb$units[pb$cell == "onesided"]) && sum(pb$units[pb$cell == "event" & pb$has_value == "yes"]) == 20 && sum(pb$units[pb$cell == "onesided" & pb$has_value == "yes"]) == 60 &&
        identical(is.na(pd$n_major), is.na(in_frame$n_major[match(pd$dataset_id, in_frame$dataset_id)])) && all(pd$n_major[!is.na(pd$n_major)] == 2L))
x <- pb[pb$cell == "event" & pb$base == 101, ]
check("and one row per base: units, data sets, has a value", nrow(x) == 1L && x$units == 20 && x$data_sets == 20 && x$has_value == "yes" && sum(pb$has_value == "yes" & pb$cell == "event") == 1L)
# the own truth object without `multiplier` (tag u2)
writeLines("made-up data", file.path(fake, "why.txt"))
r <- score(c(gate, "--check-explained", file.path(fake, "why.txt")), tg = "u2")
check("planted: an own truth object without `multiplier` refuses the score", r$status == 1L && grepl("lacks the field multiplier", r$text) && !file.exists(file.path(root, "score")))
# by hand: base 101 has 20 data sets with one event unit each, all wrongly low, and 3 one-sided units each
check("check of 6.3 by hand: 20 event units, 1 base, median 1, 60 one-sided units", grepl("units: found 20,", r$text) && grepl("bases: found 1,", r$text) && grepl("median: found 1,", r$text) && grepl("total: found 60,", r$text))
writeLines("made-up data: the numbers of stage 1 cannot come out", file.path(fake, "why.txt"))
r <- score(c(gate, "--check-explained", file.path(fake, "why.txt"))); show(r)
check("with an explanation file the scorer runs", r$status == 0L && grepl("scored: 6 task records, 53 data sets", r$text))
r <- score(c(gate, "--check-explained", file.path(fake, "why.txt")))
check("planted: scoring a second time is refused", r$status == 1L && grepl("runs once", r$text))

sc <- file.path(root, "score", "axis1")
rd <- function(n) utils::read.delim(file.path(sc, n), stringsAsFactors = FALSE)
m <- rd("ua_manifest.tsv")
check("the manifest names every file with its sha256", setequal(m$file, setdiff(list.files(sc), "ua_manifest.tsv")) && all(vapply(seq_len(nrow(m)), function(i) kn_run2_sha256(file.path(sc, m$file[i])) == m$sha256[i], NA)))
g1 <- kl2g_read_plain(file.path(sc, "ua_item2_for_g1.tsv"))
check("the item-2 table for part A: columns set and median, one row per set; 0.2 and 1/30 by hand",
      identical(names(g1), c("set", "median")) && identical(g1$set, c("own_pool3", "cpl_old15")) && eq(as.numeric(g1$median), c(0.2, 1 / 30)))
rule <- rd("ua_item2_rule.tsv")
check("rule of item 2: own yes, coupled no", identical(rule$at_least_line, c("yes", "no")) && identical(rule$n_bases, c(7L, 15L)))
at <- function(n, set, cell, nodes, quantity, rates = "lit1-3", arm = "oracle") { x <- rd(n); x[x$set == set & x$cell == cell & x$nodes == nodes & x$quantity == quantity & x$rates == rates & x$arm == arm, ] }
x <- at("ua_item1.tsv", "own_pool3", "counted", "bench", "share_dropped")
check("item 1: a quarter of the karyotypes with cells are dropped; 8 bases, interval shown", nrow(x) == 1L && x$median == 0.25 && x$n_bases == 8L && x$interval == "shown" && x$role == "main")
x <- at("ua_item1.tsv", "own_pool3", "allnodes", "bench", "share_dropped")
check("item 1 over all benchmark nodes: 1 of 20", eq(x$median, 1 / 20) && x$role == "beside")
x <- at("ua_item1.tsv", "bg-MG", "counted", "bench", "share_dropped")
check("two bases: no interval", x$n_bases == 2L && is.na(x$lo) && grepl("not shown", x$interval))
x <- at("ua_item3.tsv", "own_pool3", "event", "study", "wrongly_low"); y <- at("ua_item3.tsv", "own_pool3", "onesided", "study", "wrongly_low")
z <- at("ua_item3.tsv", "own_pool3", "onesided", "bench", "wrongly_low"); w <- at("ua_item3.tsv", "own_pool3", "onesided", "study", "wrong_sign")
check("item 3 pooled by hand: event 1; one-sided 40 of 60; benchmark 20 of 40; wrong sign 20 of 20", x$median == 1 && x$n_units == 20 && eq(y$median, 2 / 3) && y$n_units == 60 && z$median == 0.5 && z$n_units == 40 && w$median == 1 && w$n_units == 20 && x$role == "main")
x <- rd("ua_item3.tsv")
check("item 3 of the backgrounds: one-sided only", all(x$cell[x$set %in% c("bg-G", "bg-MG")] == "onesided") && any(x$set == "cpl_old15"))
x <- at("ua_item6.tsv", "own_pool3", "int11:cells", "bench", "median_step_error", "lit1"); y <- at("ua_item6.tsv", "own_pool3", "int11:nocells", "bench", "median_step_error", "lit1")
check("item 6: medians of the step error by rate and interval", x$median == 0.5 && y$median == 0 && x$role == "main")
x <- at("ua_item6_beside.tsv", "own_pool3", "int26", "bench", "two_beta_interval_f0", "lit1")
check("item 6 beside: 2 x beta x 26 x 1", eq(x$median, 2 * 1.1e-4 * 26))
x <- rd("ua_item4.tsv"); y <- rd("ua_item5.tsv")
check("items 4 and 5 are written for every set", setequal(x$set, KAX$sets) && setequal(y$set, KAX$sets))
cnt <- rd("ua_counts.tsv")
check("counts: the data set without a map is counted", any(cnt$what == "item 2: set:arm:status" & cnt$group == "own_pool3:oracle:no_map" & cnt$n == 1))
sheet <- readLines(file.path(sc, "ua_sheet.txt"))
it2 <- do.call(rbind, lapply(recs_u1, function(x) x$item2)); it2$set <- meta_u1$set[match(it2$dataset_id, meta_u1$dataset_id)]
own_o <- it2[it2$set == "own_pool3" & it2$arm == "oracle", ]
one_ <- cnt[startsWith(cnt$what, "item 2: data sets with exactly one") & cnt$group == "own_pool3:oracle", ]; ge_ <- cnt[startsWith(cnt$what, "item 2: data sets with at least one") & cnt$group == "own_pool3:oracle", ]
check("counts: data sets with exactly one and at least one dropped, off-map karyotype (S6)", nrow(one_) == 1L && nrow(ge_) == 1L && one_$n == sum(own_o$n_kar %in% 1L) && ge_$n == sum(own_o$n_kar >= 1L, na.rm = TRUE) && one_$n > 0L)
check("the sheet records the gap experiment's score, the --missing-ok file and the note on items 4 and 5", any(grepl(paste0("tag u1, gap_manifest.tsv sha256 ", kn_run2_sha256(file.path(fake, KUS$gap_root, "score_u1", "gap_manifest.tsv"))), sheet, fixed = TRUE)) &&
        any(grepl(paste("file sha256", kn_run2_sha256(file.path(fake, "missing.txt"))), sheet, fixed = TRUE)) && any(grepl("items 4 and 5", sheet)))
check("the sheet says that the check of 6.3 differs and names the explanation", any(grepl("^check of 6.3: DIFFERS; explanation file sha256 [0-9a-f]{64}$", sheet)))

cat(sprintf("\n%d passed, %d failed\n", N_PASS, N_FAIL))
if (N_FAIL == 0L) unlink(tmp, recursive = TRUE) else cat("made-up study kept at ", tmp, "\n", sep = "")
quit(status = if (N_FAIL == 0L) 0L else 1L)
