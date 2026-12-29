# test_ua_s1_recompute.R -- tests of R/kn_ua_s1_recompute.R on made-up records only; every expected value
# follows from the construction or by hand. Run from the study folder:
#   KN_EXTRA_ALLOWED=<tmp> Rscript R/tests/test_ua_s1_recompute.R <tmp>
# <tmp> is an empty folder for the made-up study tree. No real record is opened.
args <- commandArgs(TRUE)
tmp <- normalizePath(args[1L], mustWork = TRUE)
study <- normalizePath(Sys.getenv("KN_STUDY", "."))
source(file.path(study, "R/kn_ua_s1_recompute_Ver3.R"))
kur_setup(study)

n_pass <- 0L; fails <- character(0)
ok <- function(name, cond) if (isTRUE(cond)) n_pass <<- n_pass + 1L else { fails <<- c(fails, name); cat("FAIL", name, "\n") }
eq <- function(name, a, b, tol = 1e-12) ok(name, length(a) == length(b) && identical(is.na(unname(a)), is.na(unname(b))) && all(abs(unname(a) - unname(b))[!is.na(unname(b))] <= tol))
err <- function(name, expr) ok(name, inherits(tryCatch(expr, error = function(e) e), "error"))
val <- function(t, set, reading, q, col = "value") { z <- t[[col]][t$set == set & t$reading == reading & t$quantity == q]; if (length(z) == 1L) z else { cat("rows", length(z), set, reading, q, "\n"); NaN } }
word <- function(t, set, reading, q) val(t, set, reading, q, "word")

# ---- made-up records ---------------------------------------------------------------------------------------
mem <- function(ls, scored = c(TRUE, TRUE, TRUE)) do.call(rbind, lapply(names(ls), function(m) data.frame(
  horizon = c(11, 26, 70), scored = scored, status = ifelse(is.na(ls[[m]]), "no forecast", "ok"), log_score = rep_len(ls[[m]], 3L),
  member = m, stringsAsFactors = FALSE)))
rec <- function(id, base, ls, main_set = "own_pool3", level = "none", event = "yes", seeds = "old", generator = "abm_karst",
                design = "T2-i1-d1", truth = c(`11` = TRUE, `26` = TRUE, `70` = TRUE), pilot = "none", edge = "none",
                rate = "lit1", cond = "c1", scored = c(TRUE, TRUE, TRUE), ...)
  list(dataset_id = id, base_seed = base, main_set = main_set, level = level, event = event, seeds = seeds, generator = generator,
       design_id = design, rate_id = rate, condition_id = cond, pilot_set = pilot, edge = edge, members = mem(ls, scored), truth_valid = truth, ...)
gls <- function(K = -1.25, T = 0, N = -2, Tstart = -0.75, Tmap = -1, Nmap = K, Kfill = K + 0.5) list(K = K, T = T, N = N, Tstart = Tstart, Tmap = Tmap, Nmap = Nmap, Kfill = Kfill)
gframe <- function(recs) kur_gap_units(kur_frame(recs, KUR$gap_members, character(0)))

# ---- 1. valid truth and finite scores -----------------------------------------------------------------------
cells <- data.frame(condition_id = "c1", design_id = "T2-i1-d1", generator = "abm_karst", measure = c("forecast_h1", "forecast_h2", "forecast_h3"),
                    rate_set = "main", label = c("fine", KUR$cells_label, "fine"), stringsAsFactors = FALSE)
ci <- kur_cells_index(cells)
r0 <- rec("d0", 1, gls(), truth = NULL, scored = c(TRUE, TRUE, FALSE))
eq("cells file and scored", as.numeric(kur_valid(r0, ci)), c(1, 0, 0))
r1 <- rec("d0", 1, gls(), truth = c(`11` = FALSE, `26` = TRUE, `70` = NA))
eq("record wins, NA falls back to the cells file", as.numeric(kur_valid(r1, ci)), c(0, 1, 1))
err("unit without a cell row", kur_valid(rec("d0", 1, gls(), truth = NULL, cond = "c2"), ci))
err("cell given twice", kur_cells_index(rbind(cells, cells[1, ])))
f0 <- gframe(list(rec("d1", 1, gls(Kfill = -Inf)), rec("d2", 2, gls(Tmap = NA_real_)), rec("d3", 3, gls(), truth = c(`11` = FALSE, `26` = TRUE, `70` = TRUE))))
ok("-Inf is not finite", all(is.na(f0$ls_Kfill[f0$dataset_id == "d1"])) && !any(f0$counted[f0$dataset_id == "d1"]))
ok("missing member not counted", !any(f0$counted[f0$dataset_id == "d2"]))
eq("invalid day not counted", as.numeric(f0$counted[f0$dataset_id == "d3"]), c(0, 1, 1))
eq("interval from design", kur_interval_of(c("T2-i1-d3", "T2-i2-d1", "T2-i3-d2")), c(11, 26, 70))

eq("a day is scored if a member says so", as.numeric(kur_valid(list(dataset_id = "d", condition_id = "c1", design_id = "T2-i1-d1", generator = "abm_karst", truth_valid = NULL,
   members = rbind(mem(list(K = 1), c(FALSE, FALSE, FALSE)), mem(list(N = 1)))), ci)), c(1, 0, 1))

# ---- 2. words -----------------------------------------------------------------------------------------------
w <- function(D, lo, hi, G = 1, Glo = 0.5, nb = 8L, fail = FALSE) kur_cword(fail, nb, D, lo, hi, G, Glo)
ok("better", w(0.5, 0.2, 0.8) == "better"); ok("worse", w(-0.5, -0.8, -0.2) == "worse")
ok("no difference", w(0.01, -0.05, 0.05) == "no difference"); ok("ahead", w(0.05, 0.01, 0.2) == "ahead, size open")
ok("ahead without a yardstick", w(0.5, 0.2, 0.8, Glo = -0.1) == "ahead, size open"); ok("behind", w(-0.05, -0.2, -0.01) == "behind, size open")
ok("not decided", w(0.05, -0.2, 0.3) == "not decided"); ok("not read", w(0.5, NA, NA, nb = 5L) == "not read")
ok("fail before not read", w(0.5, NA, NA, nb = 5L, fail = TRUE) == "fail")
ok("three words", all(c(kur_three(0.1, 1), kur_three(-1, -0.1), kur_three(-1, 1), kur_three(NA, NA)) == c("above", "below", "not shown to differ", "not read")))

# ---- 3. part 4: known shares ---------------------------------------------------------------------------------
own <- function(n, ...) lapply(seq_len(n), function(i) rec(paste0("o", i), i, gls(...)))
rd <- function(recs) kur_gapread(gframe(recs), "own_pool3", "main", kur_draw_main)
g <- rd(own(8))
eq("share a", val(g, "own_pool3", "main", "share_a"), 0.6); eq("share b", val(g, "own_pool3", "main", "share_b"), 0.2)
eq("share c", val(g, "own_pool3", "main", "share_c"), 0.2); eq("share ab interval", val(g, "own_pool3", "main", "share_ab", "lo"), 0.8)
ok("mainly reach", word(g, "own_pool3", "main", "split_word") == "mainly reach")
ok("Kfill better", word(g, "own_pool3", "main", "Kfill_minus_K") == "better")
ok("K vs Nmap no difference", word(g, "own_pool3", "main", "K_minus_Nmap") == "no difference")
ok("Kfill above N", word(g, "own_pool3", "main", "Kfill_minus_N") == "above")
eq("D", val(g, "own_pool3", "main", "Kfill_minus_K"), 0.5); eq("Gamma", val(g, "own_pool3", "main", "Gamma"), 1.25)
ok("N minus Nmap has no word", word(g, "own_pool3", "main", "N_minus_Nmap") == "")
eq("n units", val(g, "own_pool3", "main", "n_units"), 24); eq("n bases", val(g, "own_pool3", "main", "n_bases"), 8)
g <- rd(own(8, T = 0, Tstart = -1.5, Tmap = -1.5, K = -1))
eq("part above 100", val(g, "own_pool3", "main", "share_a"), 1.5); eq("part below 0", val(g, "own_pool3", "main", "share_c"), -0.5)
g <- rd(own(5))
ok("5 bases not read", word(g, "own_pool3", "main", "split_word") == "not read" && word(g, "own_pool3", "main", "Kfill_minus_K") == "not read")
ok("5 bases no interval", is.na(val(g, "own_pool3", "main", "gap", "lo")) && is.na(val(g, "own_pool3", "main", "share_ab", "lo")))
eq("5 bases share shown", val(g, "own_pool3", "main", "share_ab"), 0.8)
mixed <- lapply(1:8, function(i) rec(paste0("m", i), i, gls(T = if (i <= 4) 3 - 1.25 else -3 - 1.25 + 0.1)))
g <- rd(mixed)
ok("gap interval reaches 0", val(g, "own_pool3", "main", "gap", "lo") < 0 && word(g, "own_pool3", "main", "split_word") == "no gap to divide")
ok("no share interval", is.na(val(g, "own_pool3", "main", "share_ab", "lo")) && is.finite(val(g, "own_pool3", "main", "share_ab")))
ff <- own(8); ff[[1]] <- rec("o1", 1, gls(Kfill = c(NA, -0.75, -0.75))); ff[[2]] <- rec("o2", 2, gls(Kfill = c(NA, -0.75, -0.75)))
g <- rd(ff)
ok("row fail", word(g, "own_pool3", "main", "Kfill_minus_K") == "fail" && word(g, "own_pool3", "main", "K_minus_Nmap") == "no difference")
# cpl_old15, two levels of unequal size: equal weight
cp <- c(lapply(1:8, function(i) rec(paste0("s", i), i, gls(), main_set = "cpl_str", level = "str")),
        lapply(1:8, function(i) rec(paste0("p", i), i, gls(T = 0, Tstart = -1, Tmap = -2, K = -2), main_set = "cpl_p0p00", level = "p0p00", truth = c(`11` = TRUE, `26` = FALSE, `70` = FALSE))),
        lapply(1:8, function(i) rec(paste0("n", i), i + 20, gls(), main_set = "cpl_str", seeds = "new")))
G <- gframe(cp)
p4 <- kur_part4(G, kur_draw_main)
# base mean of 4 units: 3 of the first level and 1 of the second
eq("cpl pooled share a", val(p4, "cpl_old15", "main", "share_a"), (3 * 0.75 + 1) / (3 * 1.25 + 2))
eq("cpl equal weight share a", val(p4, "cpl_old15", "main", "share_a_eqw"), (0.75 + 1) / (1.25 + 2))
eq("cpl old bases only", val(p4, "cpl_old15", "main", "n_bases"), 8); eq("five levels", val(p4, "cpl_old15", "main", "n_bases_five_levels"), 0)
ok("simulator without units", word(p4, "cpl_old15", "sim_abm_alfak", "split_word") == "not read")
err("unknown simulator name", kur_part4(gframe(list(rec("x", 1, gls(), main_set = "cpl_str", generator = "other"))), kur_draw_main))
other <- kur_gapread(gframe(own(8)), "own_pool3", "main", kur_draw_other)
ok("other draw same word here", word(other, "own_pool3", "main", "split_word") == "mainly reach")
ok("other draw differs in draws", !identical(kur_draw_other(as.character(1:8), "k"), kur_draw_main(as.character(1:8), "k")))

# ---- 4. parts 2, 3, 5.1 ---------------------------------------------------------------------------------------
sls <- function(N = -1, Ng0 = -1.5, Nmapg0 = -1.75, K = -2, T = 0, Kedge = 0) list(K = K, N = N, Ng0 = Ng0, Nmapg0 = Nmapg0, T = T, Kedge = Kedge)
sframe <- function(recs) kur_frame(recs, KUR$supp_members, character(0))
pil <- function(n, ...) lapply(seq_len(n), function(i) rec(paste0("p", i), i, sls(...), pilot = "pilot_own_pool3", g0 = 0.2, f0 = 0.1, n_k_map = 10, n_k_nonviable = 1))
U <- sframe(pil(8)); p2 <- kur_part2(U, kur_draw_main)
eq("level share", val(p2, "pilot_own_pool3", "p2:main", "share_level"), 0.5); eq("support share", val(p2, "pilot_own_pool3", "p2:main", "share_support"), 0.25)
eq("sum of parts", sum(sapply(c("level", "support", "values"), function(k) val(p2, "pilot_own_pool3", "p2:main", k))), val(p2, "pilot_own_pool3", "p2:main", "gap"))
ok("above 10", word(p2, "pilot_own_pool3", "p2:main", "level_word") == "above 10%")
eq("g0 over f0", val(p2, "pilot_own_pool3", "p2:int11", "g0_over_f0"), 2); eq("nonviable sum", val(p2, "pilot_own_pool3", "p2:main", "n_k_nonviable_sum"), 8)
ok("day reading has no word", !any(p2$quantity == "level_word" & p2$reading != "p2:main"))
ok("gate closed", word(kur_part2(U, kur_draw_main, FALSE), "pilot_own_pool3", "p2:main", "level_word") == "not read")
ok("empty set not read", word(p2, "pilot_bg-G", "p2:main", "level_word") == "not read")
ok("below 10", word(kur_part2(sframe(pil(8, Ng0 = -1.05)), kur_draw_main), "pilot_own_pool3", "p2:main", "level_word") == "below 10%")
neg <- kur_part2(sframe(pil(8, Ng0 = -0.5)), kur_draw_main)
eq("negative level share", val(neg, "pilot_own_pool3", "p2:main", "share_level"), -0.5)
ok("5 bases level not read", word(kur_part2(sframe(pil(5)), kur_draw_main), "pilot_own_pool3", "p2:main", "level_word") == "not read")
ng <- kur_part2(sframe(pil(8, N = -2.5, Ng0 = -3)), kur_draw_main)
ok("no gap to divide", word(ng, "pilot_own_pool3", "p2:main", "level_word") == "no gap to divide" && is.na(val(ng, "pilot_own_pool3", "p2:main", "share_level")))
miss <- pil(8); miss[[1]] <- rec("p1", 1, sls(Ng0 = NA_real_), pilot = "pilot_own_pool3", g0 = 0.2, f0 = 0.1, n_k_map = 1, n_k_nonviable = 0)
eq("missing member leaves the unit", val(kur_part2(sframe(miss), kur_draw_main), "pilot_own_pool3", "p2:main", "n_units"), 21)

edge <- c(lapply(1:8, function(i) rec(paste0("e", i), i, sls(K = NA_real_, Kedge = 0, N = -1, T = 1), edge = "edge")),
          lapply(1:5, function(i) rec(paste0("f", i), i, sls(K = NA_real_), edge = "edge", main_set = "cpl_str")))
p3 <- kur_part3(sframe(edge), kur_draw_main)
ok("edge above N", word(p3, "edge_own", "p3:main", "Kedge_minus_N") == "above"); ok("edge below T", word(p3, "edge_own", "p3:main", "Kedge_minus_T") == "below")
eq("edge value", val(p3, "edge_own", "p3:main", "Kedge_minus_N"), 1); ok("edge 5 bases", word(p3, "edge_cpl", "p3:main", "Kedge_minus_N") == "not read")

ok("bins", identical(kur_bin(c(11, 26, 70, 11, 26, 70, 26, 70, 70), c(26, 70, 70, 11, 26, 70, 11, 26, 11)),
                     c("below1", "below1", "1to3", "1to3", "1to3", "1to3", "1to3", "1to3", "above3")))
G <- gframe(own(8))
p5 <- kur_part51(G, sframe(pil(8)), kur_draw_main)
eq("5.1 design", val(p5, "own_pool3", "p5:design:T2-i1-d1", "a"), 0.75); eq("5.1 K minus N", val(p5, "own_pool3", "p5:bin:1to3", "KN"), 0.75)
eq("5.1 pilot units above 3", val(p5, "pilot_own_pool3", "p5:bin:above3", "n_units"), 8); eq("5.1 pilot level", val(p5, "pilot_own_pool3", "p5:bin:above3", "level"), 0.5)

# ---- 5. K_h --------------------------------------------------------------------------------------------------
f <- c(a = 0.1, b = 0.2, c = 0.3); v <- c(a = 0.2, b = 0.2, c = 0.1); h <- 11
tru <- exp(h * f) / sum(exp(h * f)); fc <- exp(h * v) / sum(exp(h * v))
k <- kur_kh(v, f, 1000 * tru, 1000, h)
eq("K_h is the divergence", k$Kh, sum(tru * log(tru / fc)), 1e-10); eq("C all", k$C, 1)
eq("K_h of the truth", kur_kh(f, f, 1000 * tru, 1000, h)$Kh, 0)
eq("K_h shift", kur_kh(v + 0.7, f, 1000 * tru, 1000, h)$Kh, k$Kh, 1e-10)
one <- kur_kh(v["a"], f, c(a = 3, b = 7), 20, h)
eq("one karyotype: n_S", one$n_S, 1); eq("one karyotype: C", one$C, 0.15)
G <- gframe(own(8))
kh <- do.call(rbind, lapply(1:8, function(i) data.frame(dataset_id = paste0("o", i), horizon = rep(c(11, 26, 70), 3), map = rep(c("K", "fill", "N"), each = 3),
  n_S = if (i == 1) 1 else 5, C = rep(c(0.5, 0.9, 1), each = 3), Kh = rep(c(1, 2, 3), each = 3), Kh_eq = rep(c(4, 4, 3), each = 3))))
p52 <- kur_part52(G, kh, kur_draw_main)
eq("ratio", val(p52, "own_pool3", "kh:day11", "ratio"), 0.25); eq("short unit left out of K_h", val(p52, "own_pool3", "kh:day11", "Kh_K.n_bases"), 7)
eq("short unit keeps C", val(p52, "own_pool3", "kh:day11", "C_K.n_bases"), 8); eq("left out counted", val(p52, "own_pool3", "kh:day11", "n_left_out_S_below_2"), 1)
eq("fill", val(p52, "own_pool3", "kh:bin:above3", "Kh_fill"), 2)

# ---- 6. items by hand ------------------------------------------------------------------------------------------
nodes <- data.frame(karyotype = c("2.2", "3.2", "2.3", "4.2", "2.4"), distance = c(0, 0, 0, 1, 0), count_t0 = c(10, 0, 1, 0, 0),
                    count_t1 = c(10, 30, 0, 0, 2), in_benchmark = TRUE, rate = c(0.10, 0.20, 0.105, 0.22, 0.08), stringsAsFactors = FALSE)
nodes$fitness <- nodes$rate + 0.05
counts <- matrix(c(10, 0, 1, 0, 10, 30, 0, 2), 4, 2, dimnames = list(c("2.2", "3.2", "2.3", "2.4"), c("0", "11")))
fit <- list(prediction = data.frame(karyotype = nodes$karyotype, fitness = c(0.11, 0.15, 0.12, 0.16, 0.11)),
            map = data.frame(k = c("2.2", "3.2"), mean = c(0.1, 0.2), in_domain = TRUE), domain = c("2.2", "3.2", "2.3", "4.2"), meta = list(n_major = 2))
truth <- list(nodes = nodes, beta_own = 0.001, summary = list(theta = 0.0675))
it <- kur_items(truth, fit, counts, 11, 2)
eq("theta", it$theta, 0.0675)
eq("item1 counted", unlist(it$item1[c("n_cells", "n_cells_drop", "sse_cells", "sse_cells_drop", "sst_cells_drop", "n_all", "n_all_drop", "sse_all")]),
   c(4, 1, 0.006689, 0.003136, 0.0064, 5, 1, 0.007845))
eq("item2", c(it$item2$value, it$item2$share_all, it$item2$n_kar, it$item2$sd70), c(1, 2 / 42, 1, 0))
i4 <- it$item4[it$item4$nodes == "study", ]
eq("item4", unlist(i4[c("n_risen_majors", "n_large", "abs_all", "abs_risen", "n_r", "pr_r", "rr_r", "n_o")]), c(1, 1, 0.1, 0.1, 1, 0.004, 0.01, 0))
i5 <- it$item5[it$item5$nodes == "study", ]; rownames(i5) <- i5$class
eq("item5 large far end", unlist(i5["far20+", c("n_L", "pr_L", "rr_L", "n_S")]), c(1, 0.004, 0.01, 0))
eq("item5 far1", unlist(i5["far1", c("n_S", "e2_S", "rr_S")]), c(2, 2.5e-4, 6.5e-4))
eq("item5 far0", unlist(i5["far0", c("n_S", "e2_S", "rr_S")]), c(1, 1e-4, 4e-4))
eq("item5 empty class", unlist(i5["far2-4", c("n_L", "n_S", "e2_S")]), c(0, 0, 0))
eq("item6 two neighbouring majors left out", unlist(it$item6[c("med_cells", "n_cells", "med_nocells", "n_nocells")]), c(0.005, 1, -0.01, 1))
eq("item6 bcast", it$item6$bcast, 2 * 0.001 * 11 * (10 * 0.15 + 30 * 0.25 + 2 * 0.13) / 42)
nm <- fit; nm$map <- NULL
ok("item2 without a map", kur_items(truth, nm, counts, 11, 2)$item2$status == "no_map")
nd <- fit; nd$domain <- nodes$karyotype; z <- kur_items(truth, nd, counts, 11, 2)
eq("without a dropped karyotype", c(z$item1$n_cells_drop, z$item2$value, z$item2$n_kar), c(0, 0, 0))

# ---- 7. part 6 readings and part 7 -----------------------------------------------------------------------------
meta <- expand.grid(k = 1:3, base = 1:8)
meta <- data.frame(dataset_id = paste0("z", meta$base, "_", meta$k), set = "own_pool3", base = meta$base, rate_id = "lit1", design_id = "T2-i2-d1",
                   interval = 26, arm = "oracle", status = "ok", stringsAsFactors = FALSE)
meta$status[1] <- "ok"
ids <- meta[, c("dataset_id", "arm")]; k <- rep(1:3, 8); b <- rep(1:8, each = 3)
den <- ifelse(b == 7, c(6, 6, 7)[k], ifelse(b == 8, c(10, 10, 0)[k], 7))
T6 <- list(meta = meta,
  item2 = data.frame(ids, status = "ok", value = 0.5, share_all = 0.2, n_kar = 1, sd70 = 0),
  item3 = data.frame(ids, frame = "arm", nodes = "study", cell = "event", n_sign = 0, n_sign_den = den, n_low = ifelse(den > 0, 1, 0), n_low_den = den),
  item4 = data.frame(ids, nodes = "study", n_risen_majors = 1, n_large = 2, abs_all = 4, abs_risen = 1, sq_all = 10, sq_risen = 1,
                     n_r = 2, pr_r = 1, rr_r = 4, n_o = 2, pr_o = 3, rr_o = 4),
  item5 = data.frame(ids, nodes = "study", class = "far0", n_L = 2, pr_L = 1, rr_L = 2, n_S = 2, e2_S = 4, rr_S = 16),
  item6 = data.frame(ids, med_cells = k, n_cells = 1, med_nocells = -k, n_nocells = 1, bcast = 0.1))
r <- kur_part6(T6, kur_draw_main)$p6
s <- "own_pool3"
eq("item3 units and data sets", val(r, s, "item3:event:study:oracle:lit1", "low.n_bases"), 6)
eq("item3 pooled share", val(r, s, "item3:event:study:oracle:lit1-3", "low"), 1 / 7)
eq("item2 median", val(r, s, "item2:all:bench:oracle:lit1-3", "value"), 0.5); eq("item2 one karyotype", val(r, s, "item2:all:bench:oracle:lit1", "n_one_karyotype"), 24)
eq("item4 size share", val(r, s, "item4:all:study:oracle:lit1", "size_share_abs"), 0.25); eq("item4 deficit", val(r, s, "item4:all:study:oracle:lit1", "deficit"), 0.5)
eq("item5 r_large", val(r, s, "item5:far0:study:oracle:lit1", "r_large"), 0.5); eq("item5 r_small", val(r, s, "item5:far0:study:oracle:lit1", "r_small"), 0.5)
eq("item5 share", val(r, s, "item5:far0:study:oracle:lit1", "sse_share"), 1); eq("item5 empty class share", val(r, s, "item5:far1:study:oracle:lit1", "sse_share"), 0)
ok("item5 empty class no R", is.na(val(r, s, "item5:far1:study:oracle:lit1", "r_large")))
eq("item6 mean of data sets", val(r, s, "item6:int26:cells:bench:oracle:lit1", "err"), 2); eq("item6 nocells", val(r, s, "item6:int26:nocells:bench:oracle:lit1", "err"), -2)
# the key of the value beside item 6: a draw that answers only that key with the first base alone
T6b <- T6; T6b$item6$bcast <- b / 10
own_key <- "UA|boot|own_pool3|item6:int26:bench:oracle:lit1"
rb <- kur_part6(T6b, function(bases, key) if (key == own_key) matrix(1L, KUR$n_boot, length(bases)) else kur_draw_main(bases, key))$p6
ok("the value beside item 6 is drawn under the key with the cell int26 alone",
   all(abs(c(val(rb, s, "item6:int26:cells:bench:oracle:lit1", "bcast", "lo"), val(rb, s, "item6:int26:cells:bench:oracle:lit1", "bcast", "hi")) - 0.1) < 1e-12) &&
     val(rb, s, "item6:int26:cells:bench:oracle:lit1", "err", "lo") == val(r, s, "item6:int26:cells:bench:oracle:lit1", "err", "lo"))
ok("rows 1 to 4", identical(unname(kur_rows7("mainly reach", "better", "below 10%", 0.05)), c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE)))
for (kw in c("no difference", "worse", "behind, size open")) ok(paste("row 2", kw), identical(unname(kur_rows7("mainly reach", kw, "", NA)[1:4]), c(FALSE, TRUE, FALSE, FALSE)))
for (kw in c("ahead, size open", "not decided", "not read", "fail")) ok(paste("neither", kw), !any(kur_rows7("mainly reach", kw, "", NA)))
ok("rows 3, 4, 5, 6", kur_rows7("mainly values", "better", "", NA)[["row3"]] && kur_rows7("both, not separated", "", "", NA)[["row4"]] &&
     kur_rows7("no gap to divide", "", c("not read", "above 10%"), c(NA, 0.1))[["row5"]] && kur_rows7("", "", "", c(NA, 0.1))[["row6"]])
ok("no rows without a split word", !any(kur_rows7("no gap to divide", "better", "", NA)) && !any(kur_rows7("not read", "better", "", NA)))
e <- c(a = "1", b = "2", c = "3")
ok("selection balanced", length(kur_select(paste0("x", 1:30), rep(c("p", "q", "r"), 10), 9)) == 9 &&
     all(table(rep(c("p", "q", "r"), 10)[match(kur_select(paste0("x", 1:30), rep(c("p", "q", "r"), 10), 9), paste0("x", 1:30))]) == 3))

# ---- 8. comparison ---------------------------------------------------------------------------------------------
mine <- kur_bind(list(kur_row("s", "r", "a", 1, 0.5, 1.5, "above"), kur_row("s", "r", "b", 2), kur_row("s", "r", "n_units", 3)))
wr <- function(x, f) { write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE); f }
dir.create(file.path(tmp, "cmp", "mine"), recursive = TRUE); dir.create(file.path(tmp, "cmp", "theirs"))
kur_write(mine, file.path(tmp, "cmp", "mine"), "p3")
wr(data.frame(st = "S", rd = "r", A = 1, lo = 0.5, hi = 1.5, w = "above", B = 2), file.path(tmp, "cmp", "theirs", "t.tsv"))
nt <- data.frame(label = "t1", my_file = "p3", my_filter = "", their_file = "t.tsv", set = "{st}", reading = "{rd}", quantity = c("a", "b"), value_col = c("A", "B"),
                 lo_col = c("lo", ""), hi_col = c("hi", ""), word_col = c("w", ""), filter = c("", "st=S"), rename = "st:S>s")
wr(nt, file.path(tmp, "cmp", "names.tsv"))
cm <- function(out) kur_compare(list(names = file.path(tmp, "cmp", "names.tsv"), scorer = file.path(tmp, "cmp", "theirs"),
                                     mine = file.path(tmp, "cmp", "mine"), out = file.path(tmp, "cmp", out)))
z <- cm("o1"); ok("compare agrees", z$verdict == "agrees" && z$rows_compared == 2 && z$mine_not_mapped == 1)
wr(data.frame(st = "S", rd = "r", A = 1 + 1e-6, lo = 0.5, hi = 1.5, w = "below", B = 2), file.path(tmp, "cmp", "theirs", "t.tsv"))
z <- cm("o2"); ok("compare differs", z$verdict == "does not agree" && z$words_differ == 1 && z$values_over_1e12 == 1)
nt2 <- nt[1, ]; nt2$label <- "t2"; nt2$my_filter <- "quantity~^a&set!~zz"; wr(nt2, file.path(tmp, "cmp", "names2.tsv"))
wr(data.frame(st = "S", rd = "r", A = 1, lo = 0.5, hi = 1.5, w = "above", B = 2), file.path(tmp, "cmp", "theirs", "t.tsv"))
z <- kur_compare(list(names = file.path(tmp, "cmp", "names2.tsv"), scorer = file.path(tmp, "cmp", "theirs"), mine = file.path(tmp, "cmp", "mine"), out = file.path(tmp, "cmp", "o3")))
ok("filter on my rows", z$verdict == "agrees" && z$rows_compared == 1)
eq("filter operators", c(nrow(kur_filter(mine, "quantity=a")), nrow(kur_filter(mine, "quantity!=a")), nrow(kur_filter(mine, "quantity~^n_")), nrow(kur_filter(mine, "quantity!~^n_&set=s"))), c(1, 2, 1, 2))
err("outputs are never overwritten", kur_write(mine, file.path(tmp, "cmp", "mine"), "p3"))

# ---- 9. end to end through the readers, on a made-up tree ----------------------------------------------------------
put <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f)
  wr(data.frame(item = c("status", "result_sha256"), value = c("ok", digest::digest(file = f, algo = "sha256"))), paste0(f, ".run.tsv")); digest::digest(file = f, algo = "sha256") }
T_ <- file.path(tmp, "tree"); s1 <- file.path(T_, "s1"); gp <- file.path(T_, "gap"); dat <- file.path(T_, "data")
tabs <- file.path(s1, "tables"); dir.create(tabs, recursive = TRUE)
id <- "made1"; rt <- "lit1"
parent <- c("2.2" = 6, "3.2" = 3, "2.3" = 1)
cnt <- matrix(c(5, 4, 0, 12, 6, 3, 1, 0), 4, 2, dimnames = list(c("2.2", "3.2", "2.3", "4.2"), c("0", "11")))
ref <- data.frame(karyotype = c("2.2", "3.2", "2.3", "4.2"), fitness = c(0.2, 0.4, 0.3, 0.6), viable = TRUE)
U_ <- ref$karyotype
truth_on <- list(c("2.2" = 50, "3.2" = 30, "2.3" = 15, "4.2" = 4), c("2.2" = 40, "3.2" = 40, "2.3" = 10, "4.2" = 8), c("2.2" = 20, "3.2" = 50, "2.3" = 8, "4.2" = 20))
hz <- stats::setNames(lapply(1:3, function(j) list(scored_forecast = TRUE, truth_on_U = truth_on[[j]], truth_out_cells = 1, S_size = 5, truth_cells = sum(truth_on[[j]]) + 1)), c("11", "26", "70"))
invisible(put(list(parent = parent, U = U_, ref_set = ref, beta_own = 0.001, horizons = hz), file.path(T_, "tg", "forecasts", "ref_true_landscape", rt, paste0(id, "__fc_targets.rds"))))
invisible(put(list(dataset_id = id, counts = cnt), file.path(dat, "datasets", "abm_karst", paste0(id, ".rds"))))
kmap <- data.frame(k = c("2.2", "3.2", "4.2"), mean = c(0.3, 0.5, 0.7))
f0 <- (6 * 0.2 + 3 * 0.4 + 1 * 0.3) / 10; g0 <- (6 * 0.3 + 3 * 0.5) / 9; fill <- 0.5
nmap <- data.frame(k = c("2.2", "2.3", "3.2", "4.2"), mean = f0)
ksha <- put(list(dataset_id = id, map = kmap), file.path(T_, "kr", "forecasts", "karst", rt, "kid.rds"))
nsha <- put(list(dataset_id = id, map = nmap), file.path(T_, "nr", "forecasts", "ref_neutral", rt, "nid.rds"))
tsha <- put(list(dataset_id = id, map = nmap), file.path(T_, "nr", "forecasts", "ref_true_landscape", rt, "tid.rds"))
pn <- parent / 10
exp3 <- list(Ng0 = list(map = data.frame(k = nmap$k, mean = g0), x0 = pn, share = 1),
             Nmapg0 = list(map = data.frame(k = c("2.2", "3.2", "4.2"), mean = g0), x0 = c("2.2" = 2 / 3, "3.2" = 1 / 3), share = 0.9),
             Kedge = list(map = data.frame(k = c("2.2", "3.2", "4.2", "2.3"), mean = c(0.3, 0.5, 0.7, fill)), x0 = pn, share = 1))
q <- c("2.2" = 0.5, "3.2" = 0.3, "4.2" = 0.2)
score <- function(j) { t_ <- truth_on[[j]]; qq <- c(q, "2.3" = 0)[names(t_)]; (sum(t_ * log(0.99 * qq + 0.01 / 5)) + log(0.01 / 5)) / (sum(t_) + 1) }
ls3 <- vapply(1:3, score, 0)
root_fc <- s1
for (m in names(exp3)) invisible(put(list(dataset_id = id, map = exp3[[m]]$map, x0 = exp3[[m]]$x0, start_share = exp3[[m]]$share,
                                         q = list("11" = q, "26" = q, "70" = q)), kus_fc_file(root_fc, m, rt, id)))
direct_kh <- function(map, j) { t_ <- truth_on[[j]]; h <- c(11, 26, 70)[j]; wt <- t_[names(map)] / (sum(t_) + 1); C <- sum(wt); wt <- wt / C
  e <- map - stats::setNames(ref$fitness, ref$karyotype)[names(map)]; c(log(sum(wt * exp(h * e))) - h * sum(wt * e), C) }
km <- c("2.2" = 0.3, "3.2" = 0.5, "4.2" = 0.7); fm_ <- c(km, "2.3" = g0); em <- km * 0
khr <- do.call(rbind, lapply(1:3, function(j) { a <- direct_kh(km, j); b <- direct_kh(fm_, j); eqv <- direct_kh(em, j); beq <- direct_kh(fm_ * 0, j)
  own_n <- direct_kh(stats::setNames(rep(0, 4), nmap$k), j)
  data.frame(horizon = c(11, 26, 70)[j], map = c("K", "fill", "N"), n_S = c(3, 4, 4), C = c(a[2], b[2], own_n[2]), Kh = c(a[1], b[1], own_n[1]), Kh_eq = c(eqv[1], beq[1], own_n[1])) }))
urec <- rec(id, 1, list(Ng0 = ls3, Nmapg0 = ls3, Kedge = ls3), pilot = "pilot_own_pool3", g0 = g0, f0 = f0, n_k_map = 3, n_k_nonviable = 0, kh = khr)
invisible(put(urec, kus_units_file(s1, "u1", rt, id)))
tsk <- data.frame(dataset_id = id, rate_id = rt, generator = "abm_karst", split = "development", pilot_set = "pilot_own_pool3", edge = "none", main_set = "own_pool3",
                  k_root = file.path(T_, "kr"), k_id = "kid", k_sha = ksha, t_root = file.path(T_, "nr"), t_id = "tid", t_sha = tsha,
                  n_root = file.path(T_, "nr"), n_id = "nid", n_sha = nsha, data_root = dat, target_root = file.path(T_, "tg"))
man <- function(name, files) wr(data.frame(role = "output", file = files, sha256 = vapply(files, function(f) digest::digest(file = file.path(tabs, f), algo = "sha256"), "")), file.path(tabs, name))
wr(tsk, file.path(tabs, "tasks_ua_s1_units.tsv")); man("ua_s1_manifest.tsv", "tasks_ua_s1_units.tsv")
opt <- list(s1 = s1, gap = gp, out = file.path(T_, "out1"))
z <- kur_layerfc(opt)
ok("layer forecasts: no mismatch", sum(z$mismatches) == 0 && any(z$check == "log score Kedge") && any(z$check == "Kh_fill"))
bad <- urec; bad$members$log_score[bad$members$member == "Ng0"] <- ls3 + 0.01
invisible(put(bad, kus_units_file(s1, "u1", rt, id)))
z <- kur_layerfc(list(s1 = s1, gap = gp, out = file.path(T_, "out2")))
eq("layer forecasts: planted difference found", sum(z$mismatches), 3)
invisible(put(urec, kus_units_file(s1, "u1", rt, id)))

# an edge data set: no starting cell on K's map, so no g0; Kedge must still be checked
id2 <- "made2"; kmap2 <- data.frame(k = "4.2", mean = 0.7)
invisible(put(list(parent = parent, U = U_, ref_set = ref, beta_own = 0.001, horizons = hz), file.path(T_, "tg", "forecasts", "ref_true_landscape", rt, paste0(id2, "__fc_targets.rds"))))
invisible(put(list(dataset_id = id2, counts = cnt), file.path(dat, "datasets", "abm_karst", paste0(id2, ".rds"))))
k2 <- put(list(dataset_id = id2, map = kmap2), file.path(T_, "kr", "forecasts", "karst", rt, "kid2.rds"))
n2 <- put(list(dataset_id = id2, map = nmap), file.path(T_, "nr", "forecasts", "ref_neutral", rt, "nid2.rds"))
t2 <- put(list(dataset_id = id2, map = nmap), file.path(T_, "nr", "forecasts", "ref_true_landscape", rt, "tid2.rds"))
emap <- data.frame(k = c("4.2", "2.2", "2.3", "3.2"), mean = 0.7)
q2 <- c("2.2" = 0.5, "3.2" = 0.3, "4.2" = 0.2)
invisible(put(list(dataset_id = id2, map = emap, x0 = pn, start_share = 1, q = list("11" = q2, "26" = q2, "70" = q2)), kus_fc_file(s1, "Kedge", rt, id2)))
urec2 <- rec(id2, 2, list(Kedge = ls3), edge = "edge", g0 = NA_real_, f0 = f0)
invisible(put(urec2, kus_units_file(s1, "u1", rt, id2)))
# a data set without a target record
id3 <- "made3"
invisible(put(list(dataset_id = id3, counts = cnt), file.path(dat, "datasets", "abm_karst", paste0(id3, ".rds"))))
reff <- ke4_true_ref_file(file.path(T_, "tg"), list(rate_id = rt, dataset_id = id3))
invisible(put(list(), reff)); wr(data.frame(item = c("status", "message"), value = c("failed", "made up")), paste0(reff, ".run.tsv"))
urec3 <- rec(id3, 3, list(Ng0 = NA_real_), pilot = "pilot_bg-G", g0 = g0, f0 = f0)
invisible(put(urec3, kus_units_file(s1, "u1", rt, id3)))
tsk2 <- tsk; tsk2$dataset_id <- id2; tsk2$k_id <- "kid2"; tsk2$k_sha <- k2; tsk2$n_id <- "nid2"; tsk2$n_sha <- n2; tsk2$t_id <- "tid2"; tsk2$t_sha <- t2
tsk2$edge <- "edge"; tsk2$pilot_set <- "none"
tsk3 <- tsk; tsk3$dataset_id <- id3; tsk3$pilot_set <- "pilot_bg-G"
s2 <- file.path(T_, "s1b"); dir.create(file.path(s2, "tables"), recursive = TRUE)
invisible(file.copy(file.path(s1, c("units_u1", "forecasts")), s2, recursive = TRUE))
tabs1 <- tabs; tabs <- file.path(s2, "tables")
wr(rbind(tsk, tsk2, tsk3), file.path(tabs, "tasks_ua_s1_units.tsv")); man("ua_s1_manifest.tsv", "tasks_ua_s1_units.tsv")
z <- kur_layerfc(list(s1 = s2, gap = gp, out = file.path(T_, "out2b")))
ok("edge data set: Kedge is checked", sum(z$mismatches) == 0 && z$n[z$check == "log score Kedge"] == 6 && any(z$check == "no target record gives no score"))
tabs <- tabs1

# items
tk <- data.frame(dataset_id = id, rate_id = rt, design_id = "T2-i1-d1", generator = "abm_karst", split = "development", fit_oracle = "fo", fit_default = "fd", fit_both = "fb",
                 fit_root = file.path(T_, "fitr"), truth_root = file.path(T_, "trr"), data_root = file.path(T_, "data2"))
wr(tk, file.path(tabs, "tasks_ua_axis1_own.tsv")); wr(tk[0, ], file.path(tabs, "tasks_ua_axis1_cpl.tsv"))
man("ua_axis1_manifest.tsv", c("tasks_ua_axis1_own.tsv", "tasks_ua_axis1_cpl.tsv"))
invisible(put(list(dataset_id = id, counts = counts), file.path(T_, "data2", "datasets", "abm_karst", paste0(id, ".rds"))))
invisible(put(list(truth = truth), file.path(T_, "trr", "truths", "truth", rt, paste0(id, "__truth.rds"))))
invisible(put(fit, file.path(T_, "fitr", "fits", "karst", rt, "fo.rds")))
pm <- data.frame(dataset_id = id, set = "own_pool3", base = 1, rate_id = rt, design_id = "T2-i1-d1", interval = 11, arm = "oracle", status = "ok", n_major = 2, n_domain = 4)
tag <- function(d) data.frame(dataset_id = id, arm = "oracle", d, stringsAsFactors = FALSE)
i3 <- data.frame(dataset_id = id, arm = "oracle", frame = c("arm", "stage1"), nodes = "study", cell = "event", n_sign = 1, n_sign_den = 2, n_low = 1, n_low_den = 2)
prof <- list(meta = pm, item1 = tag(it$item1), item2 = tag(it$item2), item3 = i3, item4 = tag(it$item4), item5 = tag(it$item5[it$item5$n_L + it$item5$n_S > 0, ]), item6 = tag(it$item6))
invisible(put(prof, file.path(s1, "axis1", "u1", "own", "task_1.rds")))
invisible(put(list(meta = pm[0, ]), file.path(s1, "axis1", "u1", "cpl", "task_1.rds")))
z <- kur_layeritem(list(s1 = s1, gap = gp, out = file.path(T_, "out3")))
ok("layer items: no mismatch", sum(z$mismatches) == 0 && any(z$check == "item6 med_cells") && any(z$check == "item5 e2_S"))

# aggregate
# planned forecasts of the failures table: Ng0 has one completed record with an ok day, one without an ok day, one missing
fct <- function(m, ids) data.frame(dataset_id = ids, rate_id = rt, split = "development")
invisible(put(list(dataset_id = "fa", status = list("11" = "ok", "26" = "no"), map = NULL), kus_fc_file(s1, "Ng0", rt, "fa")))
invisible(put(list(dataset_id = "fb", status = list("11" = "mean level not positive")), kus_fc_file(s1, "Ng0", rt, "fb")))
wr(fct("Ng0", c("fa", "fb", "fc")), file.path(tabs, "tasks_ua_s1_fc_Ng0.tsv"))
invisible(put(list(status = c("11" = "ok")), kus_fc_file(s1, "Nmapg0", rt, "fa")))
wr(fct("Nmapg0", "fa"), file.path(tabs, "tasks_ua_s1_fc_Nmapg0.tsv"))
wr(fct("Kedge", "fz"), file.path(tabs, "tasks_ua_s1_fc_Kedge.tsv"))
man("ua_s1_manifest.tsv", c("tasks_ua_s1_units.tsv", paste0("tasks_ua_s1_fc_", c("Ng0", "Nmapg0", "Kedge"), ".tsv")))
cf <- wr(cells, file.path(T_, "cells.tsv"))
for (i in 1:8) invisible(put(rec(paste0("o", i), i, gls(), design = "T2-i1-d1"), file.path(gp, "units_u1", rt, paste0("o", i, ".rds"))))
for (i in 1:8) invisible(put(rec(paste0("p", i), i, sls(), pilot = "pilot_own_pool3", g0 = 0.2, f0 = 0.1, n_k_map = 3, n_k_nonviable = 0, truth = NULL,
                               kh = khr), file.path(s1, "units_u1", rt, paste0("p", i, ".rds"))))
cells2 <- cells; cells2$label <- "fine"; cf <- wr(cells2, file.path(T_, "cells2.tsv"))
a <- kur_agg(list(s1 = s1, gap = gp, out = file.path(T_, "out4"), cells = cf, cells_sha = digest::digest(file = cf, algo = "sha256"),
                  pilot_gate = file.path(T_, "no_gate"), pilot_sha = "x"))
ok("aggregate: gate closed gives not read", word(a$p2, "pilot_own_pool3", "p2:main", "level_word") == "not read")
ok("aggregate: split word and row 1", word(a$p4, "own_pool3", "main", "split_word") == "mainly reach" && word(a$p7, "own_pool3", "p7", "row1") == "yes")
eq("failures of Ng0", c(val(a$fail, "Ng0", "failures", "n_planned"), val(a$fail, "Ng0", "failures", "n_failed"), val(a$fail, "Ng0", "failures", "share")), c(3, 2, 2 / 3))
ok("failures: share and word", word(a$fail, "Ng0", "failures", "above_5pct") == "yes" && word(a$fail, "Nmapg0", "failures", "above_5pct") == "no" &&
     val(a$fail, "Kedge", "failures", "n_failed") == 1)
ok("aggregate: files written", all(file.exists(file.path(T_, "out4", paste0(c("p2", "p3", "p4", "p5", "kh", "p6", "p6_check", "p7", "draw"), ".tsv")))))
err("cells file sha checked", kur_load_cells(cf, "0"))
u <- kur_units(list(s1 = s1, gap = gp, out = file.path(T_, "out5"), cells = cf, cells_sha = digest::digest(file = cf, algo = "sha256")))
ok("unit values of part 2", val(u$u_p2, "pilot_own_pool3", "p1:11", "level_part") == 0.5 && sum(u$u_p2$quantity == "gap") == 24)
ok("counts of data sets", val(u$counts, "data set by arm: set:arm:rate:status", "own_pool3:oracle:lit1:ok", "n") == 1 &&
     val(u$counts, "item 2: set:arm:status", "own_pool3:oracle:ok", "n") == 1)

cat(sprintf("test_ua_s1_recompute_Ver3: %d passed, %d failed\n", n_pass, length(fails)))
if (length(fails)) quit(status = 1L)
