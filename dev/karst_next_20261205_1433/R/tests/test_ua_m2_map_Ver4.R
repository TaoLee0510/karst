# Ver4 of R/tests/test_ua_m2_map_Ver3.R (sha256 ca62cffb673ceb57ec3b805f974d24083eb35f1c9c462b1e87ec10a13050bfe3): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# test_ua_m2_map_Ver4.R -- line UA, module M2: the three faults, the pairs that change, the readings and the guardrails of the map (spec part 3 and C7) on made-up units, counts and scores,
# with the real frozen functions. A new file of UA_M2.3D. No record is read.
#
#   Rscript R/tests/test_ua_m2_map_Ver4.R       R_LIBS: a karst library and alfakR. One core. Under a minute.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_m2_lib_Ver4.R"))
kum_load(KT_STUDY)
for (f in c("R/kn_ua_m2_run_Ver4.R", "R/kn_ua_m2_score_Ver4.R", "R/kn_ua_m2_check_Ver4.R")) sys.source(kt_code_path(f), globalenv())

# ---- one made-up data set: two neighbouring majors on five chromosomes (as the stage 1 test) -------------------------------------------------------------
lab <- function(v) paste(v, collapse = ".")
M1 <- "2.2.2.2.2"; M2 <- "3.2.2.2.2"; NB <- "2.3.2.2.2"
steps1 <- function(k) { v <- as.integer(strsplit(k, ".", fixed = TRUE)[[1L]]); unlist(lapply(seq_along(v), function(i) sapply(c(1L, -1L), function(d) { w <- v; w[i] <- w[i] + d; lab(w) }))) }
GRID <- unique(c(M1, M2, steps1(M1), steps1(M2)))
obs <- c(M1, M2, NB)
nodes <- data.frame(karyotype = GRID, stringsAsFactors = FALSE)
nodes$count_t0 <- ifelse(GRID %in% obs, c(20, 5, 3)[match(GRID, obs)], 0); nodes$count_t1 <- ifelse(GRID %in% obs, c(30, 25, 4)[match(GRID, obs)], 0)
nodes$distance <- ifelse(nodes$count_t0 + nodes$count_t1 > 0, 0L, 1L); nodes$partner <- FALSE; nodes$in_benchmark <- TRUE
# the true rate: gains of a chromosome raise it, losses lower it
up <- vapply(strsplit(GRID, ".", fixed = TRUE), function(v) sum(as.integer(v) - 2L), 0)
nodes$rate <- 1 + 0.8 * up; nodes$fitness <- nodes$rate; nodes$multiplier <- 1; nodes$dominant <- NA_integer_
theta <- 0.5
truth_vec <- stats::setNames(nodes$rate, nodes$karyotype)
pred <- function(v) list(read = v)
unit_of <- function(v) kax_units(nodes, GRID, c(M1, M2), pred(v), v, 1.1e-4, theta, 11)
# the default form: nothing changes (flat fitness); the new form G: the truth; the new form H: the truth with its sign turned
flat <- stats::setNames(rep(0, length(GRID)), GRID)
x0 <- unit_of(flat); xT <- unit_of(truth_vec); xR <- unit_of(-truth_vec)

kt_block("the units of the real skeleton", {
  c0 <- kum_counts(x0); cT <- kum_counts(xT); cR <- kum_counts(xR)
  one <- function(c, cell = "onesided") c[c$nodes == "study" & c$cell == cell, ]
  kt_ok("the pairs do not depend on the predictions", identical(one(c0)[, c("n_low_den", "n_sign_den")], one(cT)[, c("n_low_den", "n_sign_den")]) && one(c0)$n_low_den > 0 && one(c0)$n_sign_den > 0)
  kt_ok("the truth as prediction shows no fault", sum(one(cT)$n_low, one(cT)$n_sign, one(cT)$n_high) == 0)
  kt_ok("a flat fit is wrong low where the true step is large and positive and wrong high where it is large and negative; no wrong sign", one(c0)$n_low > 0 && one(c0)$n_high > 0 && one(c0)$n_sign == 0)
  kt_ok("the sign turned: every pair with a large true step has the wrong sign", one(cR)$n_sign == one(cR)$n_sign_den && one(cR)$n_low > 0)
  y <- x0; y$V$p_unf <- -y$V$p_unf; y$V$t_unf <- -y$V$t_unf
  kt_ok("wrongly high is wrongly low of the turned sign", one(c0)$n_high == one(kum_counts(y))$n_low && one(c0)$n_low == one(kum_counts(y))$n_high)
  s <- kum_sides(x0)
  kt_ok("the sides of each fault agree with the counts", sum(s$E$fault[s$E$elig]) == one(c0, "event")$n_low && sum(s$E$elig) == one(c0, "event")$n_low_den &&
        sum(s$S$elig) == one(c0)$n_sign_den && sum(s$W$fault[s$W$elig]) == one(c0)$n_low + one(c0)$n_high && sum(s$W$elig) == one(c0)$n_low_den)
})

kt_block("pairs that change from the default to the new form", {
  g <- kum_changes(x0, xT)
  kt_ok("a repair of every fault, no new fault", all(g$n_new == 0L) && all(g$n_repaired == g$n_default) && all(g$n_new_form == 0L) && any(g$n_repaired > 0L))
  h <- kum_changes(x0, xR)
  kt_ok("the turned sign makes new faults of S and repairs none", h$n_new[h$fault == "S"] > 0L && h$n_repaired[h$fault == "S"] == 0L && h$n_new_form[h$fault == "S"] == h$n_elig[h$fault == "S"])
  kt_ok("back again: the new and the repaired change places", identical(kum_changes(xR, x0)$n_repaired, h$n_new) && identical(kum_changes(xR, x0)$n_new, h$n_repaired))
  y <- x0; y$U$major <- rev(y$U$major)
  kt_stops("two forms with other units stop", kum_changes(x0, y), "units of the two forms differ")
})

# ---- made counts: eight bases per set, three data sets per base ------------------------------------------------------------------------------------------------
# `rate_of`: share of pairs with the fault of the two forms by set and arm (form U0, U3); 40 pairs per data set
made_counts <- function(shares, n_base = 8L, n_ds = 3L, pairs = 40L) {
  sets <- c(KUM$main_sets, KUM$bg_sets)
  g <- expand.grid(set = sets, arm = c("oracle", "default"), form = c("U0", "U3"), cell = c("event", "onesided"), base = seq_len(n_base), ds = seq_len(n_ds), stringsAsFactors = FALSE)
  g$rule <- "four"; g$nodes <- "study"
  g$dataset_id <- paste0(g$set, "_", g$base, "_", g$ds); g$base <- paste0(g$set, "_b", g$base)
  g$rate_id <- paste0("lit", 1L + (g$ds - 1L) %% 3L); g$group <- if (nrow(g)) ifelse(g$set == "cpl_old15", "cpl", "g1") else character(0)
  g$level <- ifelse(g$set == "cpl_old15", "str", NA_character_)
  p <- shares(g)
  jitter <- ((g$ds + as.integer(substr(g$base, nchar(g$base), nchar(g$base)))) %% 3L) - 1L
  n <- pmin(pairs, pmax(0L, round(pairs * p) + jitter * (p > 0)))
  g$n_low_den <- pairs; g$n_sign_den <- pairs; g$n_low <- ifelse(g$cell == "event", n, round(n / 2)); g$n_high <- ifelse(g$cell == "event", 0L, n - round(n / 2)); g$n_sign <- n
  g
}
# a fall of E at the true rate on own_pool3 (from 30% to 10%) and a rise of E at the default rate (30% to 50%); a rise of S and W at the default rate on cpl_old15 (10% to 30%); below, a fall of S
# alone at the default rate on own_pool3 and a fall of W alone at the true rate on cpl_old15; the rest unchanged
shares <- function(g) {
  p <- ifelse(g$cell == "event", 0.3, 0.1)
  p[g$set == "own_pool3" & g$cell == "event" & g$arm == "oracle" & g$form == "U3"] <- 0.1
  p[g$set == "own_pool3" & g$cell == "event" & g$arm == "default" & g$form == "U3"] <- 0.5
  p[g$set == "cpl_old15" & g$cell == "onesided" & g$arm == "default" & g$form == "U3"] <- 0.3
  p
}
C <- made_counts(shares)
k <- C$set == "own_pool3" & C$cell == "onesided" & C$arm == "default" & C$form == "U3"
C$n_sign[k] <- pmax(0L, C$n_sign[k] - 3L)                                             # S alone falls
k <- C$set == "cpl_old15" & C$cell == "onesided" & C$arm == "oracle" & C$form == "U3"
C$n_low[k] <- 0L; C$n_high[k] <- 0L                                                   # W alone falls

kt_block("the readings of the line of the map", {
  M <- kum_map_table_m2(C, n_boot = 1000L)
  st <- function(point, fault, set, rate) M$state[M$point == point & M$fault == fault & M$set == set & M$rate == rate]
  kt_ok("13 readings: 3 of point 1, 10 of point 2", nrow(M) == 13L && sum(M$point == 1L) == 3L)
  kt_ok("the planted fall of E at the true rate is read", st(1L, "E", "own_pool3", "true") == "falls" && M$diff_mean[1L] < -0.15)
  kt_ok("E is not shown to rise where it falls", st(2L, "E", "own_pool3", "true") == "not shown to rise")
  kt_ok("the planted rise of S at the default rate on the coupled set", st(2L, "S", "cpl_old15", "default") == "rises" && st(2L, "W", "cpl_old15", "default") == "rises")
  row <- function(point, fault, set, rate) M[M$point == point & M$fault == fault & M$set == set & M$rate == rate, ]
  kt_ok("the planted rise of E at the default rate", st(2L, "E", "own_pool3", "default") == "rises" && row(2L, "E", "own_pool3", "default")$diff_mean > 0.15)
  kt_ok("the planted fall of S at the default rate on own_pool3: a fall in point 1, no rise in point 2", st(1L, "S", "own_pool3", "default") == "falls" && st(2L, "S", "own_pool3", "default") == "not shown to rise" &&
        row(2L, "S", "own_pool3", "default")$hi < 0 && row(2L, "W", "own_pool3", "default")$diff_mean == 0)
  w <- row(2L, "W", "cpl_old15", "true")
  kt_ok("the planted fall of W on the coupled set at the true rate: below 0, not a rise; S there is unchanged", w$diff_mean < -0.08 && w$hi < 0 && w$state == "not shown to rise" && row(2L, "S", "cpl_old15", "true")$diff_mean == 0)
  kt_ok("no rise and no fall where nothing changes", st(2L, "S", "own_pool3", "true") == "not shown to rise" && row(2L, "S", "own_pool3", "true")$diff_mean == 0 && row(2L, "W", "own_pool3", "true")$diff_mean == 0)
  kt_ok("the confidence of each point", all(M$conf[M$point == 1L] == KUM_CONF_FALL) && all(M$conf[M$point == 2L] == KUM_CONF_RISE) && KUM_CONF_FALL == 1 - 0.1 / 6 && KUM_CONF_RISE == 0.995)
  kt_ok("the pooled shares and the numbers", M$n_bases[1L] == 8L && M$n_data_sets[1L] == 24L && M$n_pairs[1L] == 960L && abs(M$share_default[1L] - 0.3) < 0.03)
  few <- kum_map_table_m2(made_counts(shares, n_base = 5L), n_boot = 1000L)
  kt_ok("five bases: point 1 cannot pass and point 2 cannot be read", all(few$state[few$point == 1L] == "cannot pass") && all(few$state[few$point == 2L] == "cannot be read") && all(is.na(few$lo)))
  B <- kum_map_by_table(C, n_boot = 1000L)
  kt_ok("beside: by true rate, class, coupling, direction and the controls", all(c("all", "true_rate", "class", "coupling", "direction") %in% B$by) && all(c("bg-G", "bg-MG") %in% B$set) &&
        all(B$conf == 0.95) && all(c("low", "high") %in% B$level[B$fault == "W"]))
  w <- B[B$fault == "W" & B$set == "own_pool3" & B$rate == "true", ]
  kt_ok("W apart: low and high add to W", w$n_pairs[w$level == "all"] == w$n_pairs[w$level == "low"] && abs(w$share_default[w$level == "low"] + w$share_default[w$level == "high"] - w$share_default[w$level == "all"]) < 1e-12)
})

kt_block("the changes table", {
  G <- expand.grid(set = c(KUM$main_sets, KUM$bg_sets), arm = c("oracle", "default"), fault = c("E", "S", "W"), d = 1:2, stringsAsFactors = FALSE)
  G$n_elig <- 10L; G$n_default <- 4L; G$n_new_form <- 3L; G$n_repaired <- 2L; G$n_new <- 1L
  t <- kum_changes_table(G)
  kt_ok("one row per reading with the sums", all(t$n_data_sets == 2L & t$n_pairs == 20L & t$n_fault_default == 8L & t$n_repaired == 4L & t$n_new == 2L) && nrow(t) == 5L * 2L + 2L * 2L * 2L)
})

# ---- the two comparisons of the map step (spec C7), on the made-up units that have all three faults ---------------------------------------------------------------------------------
kt_block("the counts against the pairs that change and against the records", {
  one <- function(x, form, arm) cbind(data.frame(dataset_id = "d", arm = arm, rule = "four", form = form, stringsAsFactors = FALSE), kum_counts(x))
  C4 <- rbind(one(x0, "U0", "oracle"), one(xT, "U3", "oracle"), one(xR, "U0", "default"), one(x0, "U3", "default"))
  z <- C4[C4$arm == "oracle" & C4$nodes == "study", ]; ch <- kum_changes(x0, xT)
  kt_ok("counts and changes of the same units agree", kum_agree_changes(z, ch, "d"))
  sw <- z; sw$form <- ifelse(sw$form == "U0", "U3", "U0")
  kt_stops("counts with the two forms swapped do not", kum_agree_changes(sw, ch, "d"), "disagree")
  kt_stops("changes of the other rate do not", kum_agree_changes(z, kum_changes(xR, x0), "d"), "disagree")
  rec <- function(variant, arm, u) list(variant = variant, arm = arm, u = u)
  recs <- list(rec("default", "oracle", x0), rec(KUM$form, "oracle", xT), rec("default", "default", xR), rec(KUM$form, "default", x0))
  kt_ok("the table holds the counts of each record under its form and rate", kum_agree_records(C4, recs, function(r) r$u, "d"))
  swap <- function(col, a, b) { y <- C4; y[[col]] <- ifelse(C4[[col]] == a, b, a); y }
  kt_stops("the table with the two forms swapped does not", kum_agree_records(swap("form", "U0", "U3"), recs, function(r) r$u, "d"), "not those of the record")
  kt_stops("the table with the two rates swapped does not", kum_agree_records(swap("arm", "oracle", "default"), recs, function(r) r$u, "d"), "not those of the record")
})

# ---- the guardrails on made scores ------------------------------------------------------------------------------------------------------------------------------
made_scores <- function(change = function(D) D, hchange = function(H) H) {
  sets <- c(KUM$main_sets, KUM$bg_sets)
  g <- expand.grid(set = sets, arm = c("oracle", "default"), form = c("U0", "U3"), base = 1:8, ds = 1:3, stringsAsFactors = FALSE)
  D <- data.frame(dataset_id = paste0(g$set, "_", g$base, "_", g$ds), base = paste0(g$set, "_b", g$base), base_id = paste0(g$set, "_b", g$base), set = g$set, arm = g$arm, form = g$form,
                  status = "ok", truth_valid = TRUE, group = "g1", rate_id = "lit1", interval = 11, spearman_d0 = 0.5, edge_sign_accuracy_d1 = 0.7, edge_rmse_rel_zero_d1 = 0.9,
                  det_share_called_base = 0.3, stringsAsFactors = FALSE)
  for (d in 0:2) { D[[paste0("n_nodes_d", d)]] <- 30; D[[paste0("rmse_d", d)]] <- 0.2 + 0.01 * g$ds; D[[paste0("coverage95_d", d)]] <- 0.9 }
  H <- data.frame(dataset_id = D$dataset_id, set = D$set, base = D$base, arm = D$arm, form = D$form, status = "ok", convergence = 0, seconds = 10, t_fit = 10, stringsAsFactors = FALSE)
  list(D = change(D), H = hchange(H))
}
state_of <- function(x, id, measure, set, rate = "true", distance = NULL) {
  y <- x[x$id == id & x$measure == measure & x$set == set & x$rate == rate, ]
  if (!is.null(distance)) y <- y[y$distance %in% distance, ]
  y$state
}
kt_block("guardrails N-a to N-d", {
  S <- made_scores(); g <- kum_guard_table(S$D, S$H)
  kt_ok("equal forms: every guardrail holds", all(g$state == "holds") && all(g$id %in% paste0("N-", c("a", "b", "c", "d"))))
  kt_ok("the rows of the rule are the true-rate rows", all((g$role == "rule") == (g$rate == "true")) && sum(g$role == "rule") == sum(g$role == "beside"))
  S <- made_scores(change = function(D) { k <- D$set == "own_pool3" & D$arm == "oracle" & D$form == "U3"; D$rmse_d1[k] <- D$rmse_d1[k] * 1.03; D$coverage95_d2[k] <- D$coverage95_d2[k] - 0.03; D }); g <- kum_guard_table(S$D, S$H)
  kt_ok("an error ratio of 1.03 at distance 1 breaks N-a at distance 1 only", state_of(g, "N-a", "error ratio", "own_pool3", distance = 1L) == "broken" && all(state_of(g, "N-a", "error ratio", "own_pool3", distance = c(0L, 2L)) == "holds"))
  kt_ok("coverage down by 0.03 at distance 2 breaks", state_of(g, "N-a", "coverage, G3 minus default", "own_pool3", distance = 2L) == "broken")
  S <- made_scores(change = function(D) { k <- D$form == "U3"; D$spearman_d0[k] <- D$spearman_d0[k] - 0.009; D$edge_sign_accuracy_d1[k & D$set == "cpl_old15"] <- 0.68; D }); g <- kum_guard_table(S$D, S$H)
  kt_ok("a fall of rank correlation below 0.01 holds; one-step sign accuracy down by 0.02 breaks", state_of(g, "N-a", "rank correlation, G3 minus default", "own_pool3") == "holds" &&
        state_of(g, "N-b", "one-step sign accuracy, G3 minus default", "cpl_old15") == "broken" && state_of(g, "N-b", "one-step sign accuracy, G3 minus default", "own_pool3") == "holds")
  S <- made_scores(change = function(D) { D$interval <- 26; D }); g <- kum_guard_table(S$D, S$H)
  kt_ok("no data set of 11 days: N-b cannot be read", all(g$state[g$id == "N-b"] == "cannot be read"))
  S <- made_scores(hchange = function(H) { k <- H$set == "own_pool3" & H$arm == "oracle" & H$form == "U3"; H$status[k][1L] <- "fit_error"; H$t_fit[k] <- 21; H$convergence[H$set == "cpl_old15" & H$form == "U3" & H$base %in% paste0("cpl_old15_b", 1:2)] <- 1; H }); g <- kum_guard_table(S$D, S$H)
  kt_ok("one more failed fit breaks N-c", state_of(g, "N-c", "failed fits, G3 minus default", "own_pool3") == "broken")
  kt_ok("a fitting time over twice the default breaks N-c", state_of(g, "N-c", "fitting time, median of G3 / default by data set (different runs)", "own_pool3") == "broken")
  kt_ok("a share of code 1 higher by 0.25 breaks N-c", state_of(g, "N-c", "share of convergence code 1, G3 minus default", "cpl_old15") == "broken")
  S <- made_scores(change = function(D) { k <- D$set == "bg-G" & D$form == "U3"; D$edge_rmse_rel_zero_d1[k] <- D$edge_rmse_rel_zero_d1[k] * 1.03; D$det_share_called_base[D$set == "bg-MG" & D$form == "U3"] <- 0.32; D }); g <- kum_guard_table(S$D, S$H)
  kt_ok("N-d: error relative to zero up by 3% breaks on bg-G, share called large up by 0.02 breaks on bg-MG", state_of(g, "N-d", "one-step error relative to zero, G3 / default", "bg-G") == "broken" &&
        state_of(g, "N-d", "share of steps called large, G3 minus default", "bg-MG") == "broken" && state_of(g, "N-d", "one-step error relative to zero, G3 / default", "bg-MG") == "holds")
})

kt_block("the comparisons of the checks C3 and C4", {
  one <- cbind(set = "own_pool3", base = "b1", rate_id = "lit1", arm = "oracle", rule = "stage1", kum_counts(x0), stringsAsFactors = FALSE)
  many <- do.call(rbind, lapply(1:24, function(i) { y <- one; y$base <- paste0("b", 1L + (i - 1L) %/% 3L); y$n_sign <- 10L * y$n_sign + i; y$n_sign_den <- 10L * y$n_sign_den + i; y$n_low <- 10L * y$n_low; y$n_low_den <- 10L * y$n_low_den; y }))
  new <- kum_stage1_rows(many)
  old <- new; old$item <- "3"; old$role <- "-"
  r <- kum_compare_item3(new, old)
  kt_ok("C3: a table equal to the stored one passes, with values", sum(is.finite(r$new$mean)) > 0L && nrow(r$new) > 0L && !any(r$bad) && r$not_in_new == 0L)
  old2 <- old; k <- which(is.finite(old$mean))[2L]; old2$mean[k] <- old2$mean[k] + 1e-6
  kt_ok("C3: one value off by 1e-6 fails one row", sum(kum_compare_item3(new, old2)$bad) == 1L)
  kt_ok("C3: a stored row without a row of the run is counted", kum_compare_item3(new[-1L, ], old)$not_in_new == 1L)
  D <- data.frame(dataset_id = c("a", "b"), arm = "oracle", form = "U0", status = "ok", rmse_d0 = c(0.1, NA), spearman_d0 = c(0.5, 0.6), stringsAsFactors = FALSE)
  S <- rbind(D, data.frame(dataset_id = "c", arm = "oracle", form = "U0", status = "ok", rmse_d0 = 1, spearman_d0 = 1))
  S <- rbind(S, data.frame(dataset_id = "a", arm = "oracle", form = "U1", status = "ok", rmse_d0 = 9, spearman_d0 = 9))
  x <- kum_compare_dscores(D, S)
  kt_ok("C4: equal rows pass, other forms are left out, a data set outside is counted", x$bad_inside == 0L && x$inside == 2L && x$missing_outside == 1L && x$columns == 2L && x$n_data_sets == 3L)
  S1 <- rbind(cbind(S, rate_id = "lit1"), data.frame(dataset_id = "d", arm = "oracle", form = "U0", status = "ok", rmse_d0 = 1, spearman_d0 = 1, rate_id = "r1"))
  y <- kum_compare_dscores(D, S1)
  kt_ok("C4: a stored data set at a rate outside the map frame is left out and counted", y$n_other_rate == 1L && y$n_data_sets == 4L && y$missing_outside == 1L && y$bad_inside == 0L)
  D2 <- D; D2$rmse_d0[2L] <- 0.3
  kt_ok("C4: a value where the stored one is NA fails", kum_compare_dscores(D2, S)$bad_inside == 1L)
})

quit(status = as.integer(kt_done() > 0L))
