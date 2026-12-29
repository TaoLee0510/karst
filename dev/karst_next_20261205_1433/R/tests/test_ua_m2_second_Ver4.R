# test_ua_m2_second_Ver4.R -- tests of R/kn_ua_m2_second_Ver4.R on made-up data with hand-worked numbers. Run from the study folder:
#   Rscript R/tests/test_ua_m2_second_Ver4.R      (with a karst library under R_LIBS the majors tests also run the package itself)
# No study data is read: only code, the design tables of the split guard, and files this test writes under tempdir().
study <- normalizePath(getwd())
stopifnot(file.exists(file.path(study, "R", "kn_ua_m2_second_Ver4.R")))
source(file.path(study, "R", "kn_ua_m2_second_Ver4.R"))
um_setup(study, guard = FALSE)
UM$n_boot <- 400L
n_ok <- 0L
ok <- function(x, what) { if (!isTRUE(x)) stop("FAILED: ", what, call. = FALSE); n_ok <<- n_ok + 1L }
near <- function(a, b, tol = 1e-12) length(a) == length(b) && all(is.na(a) == is.na(b)) && all(abs(a - b) <= tol, na.rm = TRUE)
# a planted defect: replace `from` by `to` in function `name`; `check` (TRUE on the sound code) must then fail
planted <- function(name, from, to, check, what) {
  f <- get(name, globalenv()); src <- paste(deparse(f, width.cutoff = 500L), collapse = "\n")
  ok(grepl(from, src, fixed = TRUE), paste("defect text present:", what))
  ok(isTRUE(check()), paste("sound code passes:", what))
  assign(name, eval(parse(text = sub(from, to, src, fixed = TRUE)), globalenv()), globalenv())
  res <- tryCatch(isTRUE(check()), error = function(e) FALSE)
  assign(name, f, globalenv())
  ok(!res, paste("planted defect caught:", what))
}

# ---- one made-up data set: one major (all 2), 22 chromosomes, chromosome 1 gain observed --------------------------------------
lab <- function(chr = 0L, d = 0L) { v <- rep(2L, 22); if (chr) v[chr] <- v[chr] + d; paste(v, collapse = ".") }
M <- lab(); G <- vapply(1:22, lab, "", d = 1L); L <- vapply(1:22, lab, "", d = -1L)
nodes <- data.frame(karyotype = c(M, G, L), count_t0 = c(100, 1, rep(0, 43)), count_t1 = c(100, 1, rep(0, 43)), stringsAsFactors = FALSE)
nodes$distance <- ifelse(nodes$count_t0 + nodes$count_t1 > 0, 0L, 1L)
nodes$in_benchmark <- TRUE; nodes$partner <- FALSE
nodes$rate <- 0.5; nodes$rate[nodes$karyotype == G[1]] <- 0.625; nodes$rate[nodes$karyotype == L[1]] <- 0.25    # t = -0.25 on the side without cells
nodes$fitness <- nodes$rate; nodes$multiplier <- ifelse(nodes$karyotype == G[1], 1.3, 1); nodes$dominant <- NA_integer_
truth <- list(dataset_id = "made", base_id = "b1", condition_id = "made", rate_level = "lit1", generator = "made", design_id = "T2-i1-d1",
              truth_valid = TRUE, component_class = NULL, patches_crossed = NA, nodes = nodes, summary = list(theta = 0.25))
dom <- nodes$karyotype
pred <- function(loss1) { v <- stats::setNames(numeric(length(dom)), dom); v[L[1]] <- loss1; v }
preds <- list(U0_oracle = pred(-0.5), U0_default = pred(-0.5), U3_oracle = pred(0.25), U3_default = pred(0.25))
m <- um_map_dataset("made", truth, dom, preds, 0.25)
ok(m$n_units == 22L && m$n_left_out == 0L, "22 units, none left out")
cnt_of <- function(form, arm, cell) unlist(m$counts[m$counts$form == form & m$counts$arm == arm & m$counts$cell == cell, UM$count_cols])
ok(identical(unname(cnt_of("U0", "oracle", "event")), c(1L, 0L, 1L, 1L, 0L)) || all(cnt_of("U0", "oracle", "event") == c(1, 0, 1, 1, 0)), "U0 event: p-t = -theta counts as wrongly low")
ok(all(cnt_of("U3", "oracle", "event") == c(1, 1, 1, 0, 1)), "U3 event: wrong sign and wrongly high")
ok(all(cnt_of("U0", "default", "onesided") == c(1, 0, 1, 1, 0)), "onesided equals the event pair here")
chg <- m$changes[m$changes$arm == "oracle", ]
ok(all(unlist(chg[chg$fault == "E", c("n_elig", "n_default", "n_new_form", "n_repaired", "n_new")]) == c(1, 1, 0, 1, 0)), "E changes")
ok(all(unlist(chg[chg$fault == "S", c("n_elig", "n_default", "n_new_form", "n_repaired", "n_new")]) == c(1, 0, 1, 0, 1)), "S changes")
ok(all(unlist(chg[chg$fault == "W", c("n_elig", "n_default", "n_new_form", "n_repaired", "n_new")]) == c(1, 1, 1, 0, 0)), "W changes")
p4 <- preds; p4$U3_default[L[5]] <- NA
m4 <- um_map_dataset("made", truth, dom, p4, 0.25)
ok(m4$n_units == 21L && m4$n_left_out == 1L, "a pair without a value in one of the four sets leaves all four")
planted("um_count", "s$p - s$t <= -theta", "s$p - s$t < -theta",
        function() all(um_map_dataset("made", truth, dom, preds, 0.25)$counts$n_low[1:2] == c(1, 1)), "< for <= at the bound")
planted("um_count", "s$p * s$t < 0", "s$p * s$t > 0",
        function() { x <- um_map_dataset("made", truth, dom, preds, 0.25)$counts; all(x$n_sign[x$form == "U3" & x$cell == "event"] == 1) }, "wrong sign")

# ---- map readings ---------------------------------------------------------------------------------------------------------------
made <- function(diff, n = 7L, share = 0.5, per = 10L, nds = 3L) {
  diff <- rep(diff, length.out = n)
  um_bind(lapply(seq_len(n), function(b) um_row(base = paste0("b", b), num0 = rep(share * per, nds), num1 = rep((share + diff[b]) * per, nds), den = per)))
}
r <- um_reading(made(-0.3), "UA|3M2|map|own_pool3", 1 - 0.1 / 6)
ok(r$n_bases == 7 && r$n_data_sets == 21 && r$n_pairs == 210 && near(c(r$share_default, r$share_g3, r$diff_mean, r$lo, r$hi), c(0.5, 0.2, -0.3, -0.3, -0.3)), "a fall")
ok(um_state1(r) == "falls" && um_state2(r) == "not shown to rise", "state of a fall")
ok(um_state1(um_reading(made(-0.05), "k", 0.98)) == "falls", "exactly a tenth")
ok(um_state1(um_reading(made(-0.04), "k", 0.98)) == "not shown", "less than a tenth")
ok(um_state2(um_reading(made(0.02), "k", 0.995)) == "rises", "a rise")
x <- um_reading(made(0.005, per = 1000L), "k", 0.995)
ok(x$lo > 0 && um_state2(x) == "not shown to rise", "interval above 0 with a mean below 1 point")
ok(um_state1(um_reading(made(-0.3, n = 5L), "k", 0.98)) == "cannot pass" && um_state2(um_reading(made(0.3, n = 5L), "k", 0.995)) == "cannot be read", "fewer than 6 bases")
small <- rbind(made(-0.3), um_row(base = "z", num0 = c(0, 0, 0), num1 = c(6, 6, 7), den = c(6, 6, 7)))
ok(um_reading(small, "k", 0.98)$n_bases == 7L, "a base with 19 pairs is left out")
planted("um_reading", "den >= UM$min_pairs", "den >= 0", function() um_reading(small, "k", 0.98)$n_bases == 7L, "base below 20 pairs kept")
two <- rbind(made(-0.3), um_row(base = "z", num0 = 30, num1 = 3, den = 60))
ok(um_reading(two, "k", 0.98)$n_bases == 7L, "a base with two data sets is left out")
mm <- um_reading(made(c(rep(-0.1, 5), 0.4, 0.4)), "k", 0.98)
ok(near(c(mm$diff_mean, mm$diff_median), c(0.3 / 7, -0.1)), "mean and median of the differences")

# counts to the 13 readings: forms and rates must not be swapped
meta <- um_bind(lapply(1:14, function(b) um_row(dataset_id = paste0("d", b, "_", 1:3), set = if (b <= 7) "own_pool3" else "cpl_old15",
  base = paste0("b", b), rate_id = "lit1", group = "iso", level = "str")))
counts <- um_bind(lapply(seq_len(nrow(meta)), function(i) um_bind(lapply(c("oracle", "default"), function(a) um_bind(lapply(c("U0", "U3"), function(f)
  um_bind(lapply(c("event", "onesided"), function(cl) {
    low <- if (a == "oracle") c(U0 = 8, U3 = 2)[[f]] else c(U0 = 5, U3 = 6)[[f]]
    um_row(dataset_id = meta$dataset_id[i], arm = a, form = f, cell = cl, n_sign_den = 10, n_sign = low, n_low_den = 10, n_low = low, n_high = 0)
  }))))))))
map_of <- function(cn) um_m2_map(cn, meta)
chk_map <- function(cn = counts) {
  m <- map_of(cn)
  nrow(m) == 13L && near(m$diff_mean[m$fault == "E" & m$rate == "true" & m$point == 1], -0.6) && near(m$diff_mean[m$fault == "E" & m$rate == "default"], 0.1) &&
    m$state[m$point == 1][1] == "falls" && m$state[m$point == 2 & m$fault == "E" & m$rate == "default"] == "rises"
}
ok(chk_map(), "13 readings")
swf <- counts; swf$form <- ifelse(counts$form == "U0", "U3", "U0")
swr <- counts; swr$arm <- ifelse(counts$arm == "oracle", "default", "oracle")
ok(!chk_map(swf), "forms swapped is caught"); ok(!chk_map(swr), "rates swapped is caught")
ok(um_compare_counts(counts, counts, c("dataset_id", "arm", "form", "cell"), UM$count_cols)$differ == 0, "same counts")
ok(um_compare_counts(counts, swf, c("dataset_id", "arm", "form", "cell"), UM$count_cols)$differ > 0, "forms swapped in the records' counts")
ok(um_compare_counts(counts, swr, c("dataset_id", "arm", "form", "cell"), UM$count_cols)$differ > 0, "rates swapped in the records' counts")
chgs <- um_row(dataset_id = meta$dataset_id, arm = "oracle", fault = "E", n_elig = 4L, n_default = 2L, n_new_form = 1L, n_repaired = 2L, n_new = 1L)
z <- um_m2_changes(chgs, meta); z <- z[z$fault == "E" & z$rate == "true", ]
ok(all(unlist(z[, 4:9]) == c(21, 84, 42, 21, 42, 21)), "changes are sums")
ok(all(um_m2_map_by(counts, meta)$conf == 0.95), "the beside table")

# ---- guardrails -------------------------------------------------------------------------------------------------------------
ds_made <- function(ratio = 1, dspear = 0, n_base = 7L, set = "own_pool3") {
  ratio <- rep(ratio, length.out = n_base)
  um_bind(lapply(seq_len(n_base), function(b) um_bind(lapply(1:3, function(k) um_bind(lapply(c("U0", "U3"), function(f) {
    x <- um_row(dataset_id = paste(set, b, k), base = paste0("b", b), set = set, arm = "oracle", form = f, status = "ok", truth_valid = TRUE, interval = 11,
                n_nodes_d0 = 10, rmse_d0 = if (f == "U3") ratio[b] else 1, spearman_d0 = 0.5 + if (f == "U3") dspear else 0)
    x$edge_rmse_rel_zero_d1 <- if (f == "U3") ratio[b] else 1
    x
  }))))))
}
ratio_of <- function(d) { P <- um_pairs_ds(d, "own_pool3", "oracle"); um_ratio_bases(P, 0) }
ok(near(ratio_of(ds_made(1.02))$value, 1.02) && um_gr_row("N-a", "m", "s", "true", 0L, ratio_of(ds_made(1.02))$value, 1.02, "<=", 7, 21)$state == "holds", "ratio at the bound holds")
ok(um_gr_row("N-a", "m", "s", "true", 0L, 1.03, 1.02, "<=", 7, 21)$state == "broken", "above the bound")
ok(um_gr_row("N-a", "m", "s", "true", 0L, -0.01, -0.01, ">=", 7, 21)$state == "holds" && um_gr_row("N-a", "m", "s", "true", 0L, -0.011, -0.01, ">=", 7, 21)$state == "broken", ">= bound")
ok(um_gr_row("N-a", "m", "s", "true", 0L, 2, 1.02, "<=", 5, 21)$state == "cannot be read", "fewer than 6 bases")
skew <- ds_made(c(1, 1, 1, 1, 1, 2, 2))
planted("um_ratio_bases", "stats::median(sqrt(s1[keep]/s0[keep]))", "mean(sqrt(s1[keep]/s0[keep]))", function() near(ratio_of(skew)$value, 1), "mean for median (ratio)")
planted("um_per_base_median", "stats::median(", "mean(", function() near(um_per_base_median(c(0, 0, 0, 0, 0, 1, 1), letters[1:7]), 0), "mean for median (difference)")
few <- ds_made(1); few$n_nodes_d0[few$base == "b7"] <- 6
ok(ratio_of(few)$n_bases == 6L, "a base with 18 nodes is left out")
ok(um_paired_value(um_pairs_ds(ds_made(dspear = -0.25), "own_pool3", "oracle"), "spearman_d0")$value == -0.25, "rank correlation difference is new minus default")
hl <- um_bind(lapply(1:7, function(b) um_bind(lapply(c("U0", "U3"), function(f) um_row(dataset_id = paste(b, 1:2), set = "own_pool3", base = paste0("b", b), arm = "oracle",
  form = f, status = "ok", convergence = 0, t_fit = if (f == "U3") 3 else 1)))))
h2 <- hl; h2$status[h2$form == "U3"][1] <- "no_fit"; h2$convergence[h2$form == "U3"][2] <- 1
q <- um_nc(h2, "own_pool3", "oracle")
ok(q$failed$value == 1 && q$failed$n_data_sets == 14 && near(q$code1$value, 1 / 13) && near(q$time$value, 3) && q$time$n_data_sets == 13, "N-c by hand")
ok(inherits(try(um_nc(within(hl, status[form == "U3"][1] <- "missing"), "own_pool3", "oracle"), silent = TRUE), "try-error"), "a missing record on a tried data set stops")
hr <- um_health_row(list(seconds = 10, convergence = 1L, extra = list(l2d = list(seconds_post = 2, seconds_checks = 3))), "ok")
ok(hr$t_fit == 5 && hr$convergence == 1, "time of the fit itself")
rec <- list(status = "ok", prediction = data.frame(karyotype = "1", fitness = 1, sd = 1), prediction_on = "nodes", state = list(fit = 1))
ok(um_fit_state(rec, "U3") == "ok" && um_fit_state(within(rec, state <- NULL), "U3") == "no_fit" && um_fit_state(within(rec, state <- NULL), "U0") == "ok" &&
   um_fit_state(NULL, "U0") == "missing" && um_fit_state(within(rec, status <- "error"), "U0") == "fit_error", "states of a fit record")

# ---- measures of one fit against the study's km_fit_measures on made-up truths ------------------------------------------------
set.seed(7)
for (rep in 1:5) {
  tn <- truth; nd <- tn$nodes
  obs <- c(1, 2, 3 + sample(20, 8), 24 + sample(20, 6))
  nd$count_t0 <- 0; nd$count_t1 <- 0; nd$count_t0[obs] <- sample(1:9, length(obs), TRUE); nd$distance <- ifelse(nd$count_t0 > 0, 0L, sample(1:2, nrow(nd), TRUE))
  nd$rate <- stats::rnorm(nrow(nd)); nd$fitness <- exp(nd$rate); tn$nodes <- nd
  pr <- data.frame(karyotype = nd$karyotype, fitness = stats::rnorm(nrow(nd)), sd = stats::runif(nrow(nd), 0.1, 2))
  if (rep == 2) pr$fitness[sample(nrow(nd), 3)] <- NA
  if (rep == 3) pr$fitness <- 1
  mine <- um_measures(tn, pr); theirs <- km_fit_measures(tn, pr)
  ok(all(vapply(names(mine), function(cn) near(as.numeric(mine[[cn]]), as.numeric(theirs[[cn]])), NA)), paste("measures agree", rep, paste(names(mine)[!vapply(names(mine), function(cn) near(as.numeric(mine[[cn]]), as.numeric(theirs[[cn]])), NA)], collapse = " ")))
}

# ---- forecast -----------------------------------------------------------------------------------------------------------------
fmeta <- um_row(dataset_id = paste0("f", 1:28), set = "own_pool3", base = rep(paste0("b", 1:7), 4), rate_id = "lit1", group = "iso", level = "-", event = "no", half = "pilot")
long <- function(rate, shift_g3, miss = 0L) {
  arms <- c("G3", "F1b-m", "K0", "N", if (rate == "true") "T")
  um_bind(lapply(seq_len(28), function(i) um_bind(lapply(arms, function(a) {
    s <- switch(a, G3 = -2 + shift_g3, `F1b-m` = -2, K0 = -2.5, N = -2.5, `T` = -1)
    um_row(dataset_id = fmeta$dataset_id[i], horizon = UM$days, arm = a, valid = TRUE, cnt = !(a == "G3" && i <= miss), log_score = s, per_major = 0.1,
           d_true = i + 0:2 / 10, d_own = i, d_all = i, d_still = 0, d_true_own = i)
  }))))
}
Ws <- function(shift, miss = 0L) list(true = list(own_pool3 = um_wide(long("true", shift, miss), fmeta, "own_pool3")),
                                      default = list(own_pool3 = um_wide(long("default", shift, miss), fmeta, "own_pool3")))
fc <- um_m2_fc(Ws(-0.5))
a <- fc[fc$kind == "log_score" & fc$rate == "true", ]
ok(near(c(a$D, a$lo, a$hi, a$gamma), c(-0.5, -0.5, -0.5, 1)) && a$word == "worse" && a$state == "broken" && a$n_units == 84, "worse at the true rate")
b <- fc[fc$kind == "log_score" & fc$rate == "default", ]
ok(b$word == "behind" && b$state == "broken" && is.na(b$gamma), "behind at the default rate")
fc <- um_m2_fc(Ws(0.5)); ok(all(fc$state == "holds") && fc$word[1] == "better", "better holds")
fc <- um_m2_fc(Ws(0, 1L)); ok(fc$state[fc$kind == "records"][1] == "holds" && fc$n_missing[fc$kind == "records"][1] == 3, "3 of 84 missing holds")
fc <- um_m2_fc(Ws(0, 2L)); ok(fc$state[fc$kind == "records"][1] == "broken", "6 of 84 missing is broken")
planted("um_compare_arms", "W$A[[a]]$log_score[i] - W$A[[b]]$log_score[i]", "W$A[[b]]$log_score[i] - W$A[[a]]$log_score[i]",
        function() near(um_m2_fc(Ws(-0.5))$D[1], -0.5), "wrong sign of the forecast difference")
by <- um_m2_fc_by(Ws(-0.5))
s <- by[by$measure == "selection_signal" & by$arm == "G3" & by$ref == "-" & by$rate == "true", ]
ok(s$n_units == 84 && near(s$value, 1), "signal of a monotone arm")
ok(nrow(by[by$measure == "error_frequent" & by$rate == "true", ]) == 4 && near(by$value[by$measure == "error_frequent"][1], 0.1), "error at frequent karyotypes")
ok(um_word(7, 0.01, -0.02, 0.03, 1, 0.5) == "no difference" && um_word(7, 0.05, -0.2, 0.3, 1, 0.5) == "not decided" && um_word(5, 1, 1, 1, 1, 1) == "not read", "words")
tg <- list(horizons = list(`11` = list(scored_forecast = TRUE, truth_on_U = c(a = 3, b = 1), S_size = 10, truth_out_cells = 1)), unscored_horizons = character(0))
rc <- list(status = c(`11` = "ok"), q = list(`11` = c(a = 1, b = 1)))
ok(near(um_day_score(rc, tg, 11), (4 * log(0.99 * 0.5 + 0.001) + log(0.001)) / 5), "log score by hand")

# ---- verdict table, every row ---------------------------------------------------------------------------------------------------
vm <- function(p1 = "falls", p2 = "not shown to rise") rbind(um_row(point = 1L, fault = "E", set = "s", rate = "true", state = p1), um_row(point = 2L, fault = "W", set = "s", rate = "true", state = p2))
vg <- function(s = "holds", role = "rule") um_row(id = "N-a", measure = "m", set = "s", role = role, state = s)
vf <- function(s = "holds") um_row(kind = "log_score", set = "s", rate = "true", role = "rule", state = s)
v <- function(m, g, f) um_verdict(m, g, f)$verdict
ok(v(vm(p2 = "rises"), vg(), vf()) == "does not pass", "a map reading broken")
ok(v(vm(), vg("broken"), vf()) == "does not pass", "a guardrail broken")
ok(v(vm(), vg(), vf("broken")) == "does not pass", "forecast broken")
ok(v(vm(p1 = "not shown"), vg("cannot be read"), vf()) == "does not pass", "no fault falls comes before cannot be read")
ok(v(vm(p1 = "cannot pass"), vg(), vf()) == "does not pass", "cannot pass is not a fall")
ok(v(vm(p2 = "cannot be read"), vg(), vf()) == "not decided" && v(vm(), vg("cannot be read"), vf()) == "not decided" && v(vm(), vg(), vf("cannot be read")) == "not decided", "not decided")
ok(v(vm(), vg("broken", "beside"), vf()) == "passes on development data", "beside rows carry no rule; all hold")
ok(identical(um_verdict_table(um_verdict(vm(), vg(), vf()))$item, c("verdict", "falls")), "verdict table")

# ---- comparison of tables -------------------------------------------------------------------------------------------------------
tm <- map_of(counts); wr <- function(x) { f <- tempfile(fileext = ".tsv"); um_write(x, f); um_tsv(f) }
ok(um_agrees(um_compare_table("m2_map", wr(tm), wr(tm))), "same tables agree")
t2 <- tm; t2$diff_mean <- -t2$diff_mean; ok(um_compare_table("m2_map", wr(tm), wr(t2))$differ > 0, "a wrong sign differs")
t3 <- tm; t3$lo <- t3$lo + 5e-10; ok(um_compare_table("m2_map", wr(tm), wr(t3))$differ == 0, "within 1e-9")
ok(um_compare_table("m2_map", wr(tm), wr(tm[-1, ]))$only_mine == 1L, "a missing row of the scorer counts")
ok(!um_agrees(um_compare_table("m2_map", wr(tm), wr(tm[-1, ]))), "and does not agree")
g1 <- um_gr_row("N-c", "failed", "own_pool3", "true", NA_integer_, 0, 0, "<=", 7, 14); g2 <- g1; g2$distance <- 0L; g2$measure <- "other name"
ok(um_agrees(um_compare_table("m2_guardrails", wr(g1), wr(g2))), "guardrail rows match without the measure's name")

# ---- version 2: row names, columns not compared ---------------------------------------------------------------------------------
mc <- meta; mc$set <- meta$set
rn <- function(set, group, level, rate_id) { m2 <- meta; m2$set <- set; m2$group <- group; m2$level <- level; m2$rate_id <- rate_id; um_m2_map_by(counts, m2) }
x <- rn("cpl_old15", "cpl", "str", "lit2"); x <- x[x$set == "cpl_old15" & x$fault %in% c("S", "W") & x$rate == "true" & x$by != "direction", ]
ok(all(c("all all", "coupling str", "true_rate lit2", "class cpl") %in% paste(x$by, x$level)) && nrow(x) == 8, "cpl_old15 rows of S and W")
x <- rn("bg-G", "bg-G", "-", "lit1"); x <- x[x$set == "bg-G" & x$fault == "S" & x$rate == "true", ]
ok(identical(paste(x$by, x$level), c("all all", "true_rate lit1", "class bg-G")), "a control's rows")

fm2 <- fmeta; fm2$half <- rep(c("pilot", "heldout"), each = 14)
W2 <- function(set) { m2 <- fm2; m2$set <- set; m2$group <- if (set == "own_pool3") "iso" else set
  list(true = stats::setNames(list(um_wide(long("true", -0.5), m2, set)), set), default = stats::setNames(list(um_wide(long("default", -0.5), m2, set)), set)) }
y <- um_m2_fc_by(W2("own_pool3")); z <- y[y$rate == "true" & y$measure == "log_score" & y$arm == "G3" & y$ref == "F1b-m", ]
ok(identical(sort(unique(z$level[z$by == "half"])), c("other", "pilot")), "half levels pilot and other")
ok(all(c("iso", "iso:lit1") %in% z$level[z$by == "class"]), "class and class by true rate, own set")
e <- y[y$rate == "true" & y$measure == "error_frequent", ]
ok(identical(paste(e$arm, e$ref), c("G3 F1b-m", "F1b-m G3", "K0 -", "N -")), "error_frequent rows")
y <- um_m2_fc_by(W2("bg-G")); z <- y[y$rate == "true" & y$by == "class", ]
ok(all(c("bg-G", "bg-G:lit1") %in% z$level), "a control's class rows")
lp <- long("true", 0); lp$per_major[lp$arm == "F1b-m" & lp$dataset_id == "f1"] <- NA; lp$per_major[lp$arm == "G3" & lp$dataset_id == "f1"] <- 9
y <- um_m2_fc_by(list(true = list(own_pool3 = um_wide(lp, fmeta, "own_pool3")), default = list()))
e <- y[y$measure == "error_frequent" & y$arm %in% c("G3", "F1b-m"), ]
ok(all(e$n_units == 81) && near(e$value, c(0.1, 0.1)), "error_frequent is paired")

f1 <- um_row(kind = "log_score", set = "bg-G", rate = c("true", "default"), role = c("beside", "rule"), arm = "G3", ref = "F1b-m", state = c(NA_character_, "holds"))
f2 <- f1; f2$state <- c("holds", "holds")
ok(um_compare_table("m2_fc", wr(f1), wr(f2))$differ == 0, "state of a control row is not compared")
f2$state <- c("holds", "broken"); ok(um_compare_table("m2_fc", wr(f1), wr(f2))$differ == 1, "state of a rule row is")
s1 <- um_row(set = "bg-G", rate = "true", by = "all", level = "all", measure = c("selection_signal", "log_score"), arm = "G3", ref = "-", word = NA_character_)
s2 <- s1; s2$word <- c("x", NA); ok(um_compare_table("m2_fc_by", wr(s1), wr(s2))$differ == 0, "word of the selection signal is not compared")
s2$word <- c(NA, "x"); ok(um_compare_table("m2_fc_by", wr(s1), wr(s2))$differ == 1, "word of a log-score row is")

# ---- version 2: majors of the package and of the node rule ------------------------------------------------------------------------
kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))
real <- requireNamespace("karst", quietly = TRUE)
# stand-in when no karst library is here: share 0.01 and count 3, higher share tiers only while the domain is over 5000 states
stand <- list(build_id = "made-build", domain = function(counts, dt) {
  share <- pmax(counts[, 1] / sum(counts[, 1]), counts[, 2] / sum(counts[, 2])); el <- share >= 0.01 & rowSums(counts) >= 3
  dom_of <- function(mj) { K <- km_parse_karyotypes(mj)
    near_ <- unlist(lapply(seq_len(ncol(K)), function(ch) lapply(c(-1L, 1L), function(d) { m <- K; m[, ch] <- m[, ch] + d
      km_format_karyotypes(m[m[, ch] >= 1L & m[, ch] <= max(km_parse_karyotypes(rownames(counts))) + 1L, , drop = FALSE]) })))
    union(mj, near_) }
  tiers <- sort(unique(share[el])); k <- 1L
  while (k < length(tiers) && length(dom_of(rownames(counts)[el & share >= tiers[k]])) > 5000) k <- k + 1L
  mj <- rownames(counts)[el & share >= tiers[k]]; d <- dom_of(mj)
  list(labels = d, n_major = length(mj), dropped = setdiff(rownames(counts), d)) })
if (real) um_pkg_load()
pk_ <- if (real) um_pkg() else stand
cat("majors tests with", if (real) paste("the package of", find.package("karst")) else "a stand-in (no karst library)", "\n")
mst <- file.path(tempdir(), "majors")
rec_write <- function(obj, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(obj, f)
  utils::write.table(data.frame(item = c("status", "result_sha256"), value = c("completed", digest::digest(file = f, algo = "sha256"))), paste0(f, ".run.tsv"), sep = "\t", row.names = FALSE, quote = FALSE) }
one_case <- function(d, cnt) {
  row <- um_row(dataset_id = d, pop = "own", rate_id = "lit1", design_id = "T2-i1-d1", generator = "made", data_root = "data", fit_root = "fits",
                fit_oracle = paste0(d, "__o"), fit_default = paste0(d, "__d"))
  rec_write(list(dataset_id = d, counts = cnt), file.path(mst, "data", "datasets", "made", paste0(d, ".rds")))
  got <- pk_$domain(cnt, 11)
  for (id in c(row$fit_oracle, row$fit_default)) rec_write(list(dataset_id = d, status = "ok", domain = as.character(got$labels), extra = list(build = list(build_id = pk_$build_id)),
      prediction_on = "nodes", prediction = data.frame(karyotype = got$labels, fitness = 0, sd = 1)), kn_run2_out_file(file.path(mst, "fits"), list(kind = "fit", method = "karst", rate_id = "lit1", row_id = id)))
  r <- um_majors_one(mst, row, pk_)
  if (is.null(r)) stop("the made records are not ok")
  nodes_ <- data.frame(karyotype = rownames(cnt), count_t0 = cnt[, 1], count_t1 = cnt[, 2])
  list(n = r$n_major, check = l2d_majors(as.character(got$labels), r$n_major, nodes_)$check, node = length(kl1e_major_node(nodes_)))
}
g <- one_case("agree", matrix(c(100, 1, 100, 1), 2, dimnames = list(c(M, G[1]), c("0", "11"))))
ok(g$n == 1L && g$node == 1L && g$check == "equal", "a data set where the package and the node rule agree")
set.seed(1)
kar <- unique(replicate(300, paste(sample(1:5, 22, TRUE), collapse = ".")))[1:280]
cnt <- matrix(0, 280, 2, dimnames = list(kar, c("0", "11")))
cnt[1:90, 1] <- 11                        # 90 karyotypes at share 11/990 at t0
cnt[91:180, 2] <- 10; cnt[181:280, 2] <- 1   # 90 others at share 10/1000 at t1
g <- one_case("differ", cnt)
ok(g$node == 180L && g$n == 90L && g$check != "equal", paste("a data set where the package and the node rule differ:", g$n, g$node, g$check))

# ---- layer pick, gate -----------------------------------------------------------------------------------------------------------
ids <- paste0("x", 1:100); sets <- rep(UM$sets, 25)
pk <- um_layer_pick(ids, sets, c(own_pool3 = 3L, cpl_old15 = 2L, `bg-G` = 1L, `bg-MG` = 1L))
h <- um_sha_text(paste0("UA|M2|second|", ids[sets == "own_pool3"]))
ok(length(pk) == 7L && identical(pk[1:3], ids[sets == "own_pool3"][order(h)][1:3]), "first by sha256")
tmp <- file.path(tempdir(), "gate"); dir.create(file.path(tmp, "log"), recursive = TRUE, showWarnings = FALSE)
refused <- function(e) inherits(try(e, silent = TRUE), "try-error")
ok(refused(um_gate(tmp, UM$label_main)), "main label without the gate is refused")
writeLines(c("PASS", UM$label_main), file.path(tmp, "log", "gate_ua_m2_open.txt"))
ok(refused(um_gate(tmp, UM$label_main)), "a PASS in the old gate file alone does not release the new label")
writeLines(c("PASS", UM$label_main), file.path(tmp, "log", "gate_ua_m2_open_Ver2.txt"))
ok(!refused(um_gate(tmp, UM$label_main)) && !refused(um_gate(tmp, UM$label_test)) && refused(um_gate(tmp, "ua_s3m2_20990101")) && refused(um_gate(tmp, "other")), "labels")

ok(refused(um_gate(tmp, "ua_s3m2_20260101")) && UM$label_main == "ua_s3m2_20261229" && UM$label_test == "ua_s3m2_20260102", "new labels; the old test label is refused")
writeLines(c("PASS", "ua_s3m2_20261228"), file.path(tmp, "log", "gate_ua_m2_open_Ver2.txt"))
ok(refused(um_gate(tmp, "ua_s3m2_20261228")), "the old main label is refused even when a gate names it")
cat("tests passed:", n_ok, "\n")
