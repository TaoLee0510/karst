# census.R -- the landscape register (W02, plan 2.1): every simulated landscape law of this repository, its historical names, its scenarios and rates, each with
# a use or a reason. Made from the code of the constructors and design tables (config/refs.tsv, by hash); only the list of folders is written by hand
# (config/census_sources.tsv) and is checked against the folders that exist. Runs on the Mac: it reads no data set, no fit and no score. Needs R/boot.R.
#
# conditions  one row per distinct law. `law` is its canonical text; two sources with the same constructor and parameters give the same text, so they are one row.
# aliases     one row per historical name. views: display rows of TRJ and UA -> conditions. scenarios, rates: kept apart from the law. sources: one row per folder.
# use: A, B, C1, C2 (primary groups), X (all-landscape comparison), stress (never pooled), "none" with a reason_code.

CEN_REASON <- c(blocked_by_split = "exists only in the sealed half (families T and S and the pairs of families); no substitute is made (Tao, 2026-12-29)",
  owner_rule = "excluded by a decision of Tao", reserved = "kept unopened for a planned confirmation of another line",
  source_sealed = "its set-up lies in a folder sealed for real data", real_data_calibrated = "calibrated on real data", other_project = "a project of its own",
  truth_unsupported = "the rate of a cell depends on more than its karyotype", no_code = "no code or design of this name is in the repository")

# ---- reading registered files --------------------------------------------------------------------------------
cen_root_file <- function(path) { r <- ua_acc_refs(); w <- r$sha256[r$root == "ROOT" & r$path == path]; if (length(w) != 1L) ua_acc_stop(paste("not a registered file:", path), "guard")
  f <- file.path(Sys.getenv("ROOT"), path); if (!identical(ua_acc_sha256(f), w)) ua_acc_stop(paste("a registered file changed:", path)); f }
cen_old_file <- function(path) { r <- ua_acc_refs(); w <- r$sha256[r$root == "OLD" & r$path == path]; if (length(w) != 1L) ua_acc_stop(paste("not a registered file of the old study:", path), "guard")
  f <- file.path(Sys.getenv("OLD"), path); if (!identical(ua_acc_sha256(f), w)) ua_acc_stop(paste("a file of the old study differs from its registered hash:", path)); f }
cen_dev_table <- function(path) kn_dev_rows(utils::read.delim(cen_old_file(path), stringsAsFactors = FALSE, quote = "", comment.char = ""))   # a table with a `split` column: development rows only
# Evaluates chosen top-level expressions of a script, never the script: `names` = assignments to these objects; `from`, `to` = every expression from the first
# assignment of `from` to the last assignment of `to`. Nothing of the script's reading or writing runs.
cen_eval <- function(file, names = NULL, from = NULL, to = NULL, env = new.env(parent = globalenv())) {
  e <- parse(file, keep.source = FALSE); target <- vapply(e, function(x) if (is.call(x) && as.character(x[[1L]])[1L] %in% c("<-", "=") && is.name(x[[2L]])) as.character(x[[2L]]) else "", "")
  i <- if (!is.null(from)) seq(which(target == from)[1L], utils::tail(which(target == to), 1L)) else which(target %in% names)
  if (anyNA(i) || !length(i) || (!is.null(names) && length(m <- setdiff(names, target)))) ua_acc_stop(paste("the script no longer holds what the register takes from it:", basename(file), paste(setdiff(names, target), collapse = ", ")))
  for (k in i) eval(e[[k]], env); env
}

# ---- canonical text of a law -----------------------------------------------------------------------------------
cen_num <- function(x) formatC(as.numeric(x), digits = 15, format = "g", width = 1)
cen_part <- function(family, level, strength = NULL) if (family == "G") paste0("G:", cen_num(level)) else if (family == "N") "N:flat" else if (family %in% c("K", "S")) paste0(family, ":", level) else paste0(family, ":", level, "@", cen_num(if (is.null(strength)) 0.8 else strength))
cen_parse <- function(spec) { p <- strsplit(spec, "[:@]")[[1L]]; cen_part(p[1L], p[2L], if (length(p) > 2L) p[3L]) }   # as kn_parse_component: without @ the family's own strength 0.8
cen_law_kn <- function(d, all) switch(d$kind, control_grf = cen_part("G", d$lambda), control_flat = "N:flat", family_level = cen_parse(d$comps),
  mixture = sprintf("mix(%s; gate=%s; patch=%s; boundary=%s; eta=%s; scale=%s)", if (!is.na(d$comps)) paste(vapply(strsplit(d$comps, ";", fixed = TRUE)[[1L]], cen_parse, ""), collapse = "+") else
    paste0("G drawn, J=", if (is.na(d$J)) paste0("{", d$J_set, "}") else d$J, if (d$continuous) ", continuous" else ""), d$gate, if (is.na(d$patch)) "none" else d$patch, if (is.na(d$boundary)) "none" else d$boundary, cen_num(d$eta), d$scale),
  driver = sprintf("event(%s; kind=%s; x%s)", cen_law_kn(all[all$condition_id == d$background, ], all), d$drv_kind, cen_num(d$effect)), ua_acc_stop(paste("unknown kind of condition:", d$kind)))

# ---- the register ------------------------------------------------------------------------------------------------
ua_acc_census <- function() {
  tag <- function(w) paste0("w", gsub(".", "p", format(w), fixed = TRUE)); C <- list(); A <- list(); S <- list()
  cond <- function(id, law, source, constructor, family, group, use, reason_code = NA, generators = "abm_karst;abm_alfak", rates = "r1;lit1;lit2;lit3", target = "G", note = NA)
    C[[length(C) + 1L]] <<- data.frame(condition_id = id, law = law, source_id = source, constructor = constructor, family = family, group = group, use = use, reason_code = reason_code, generators = generators, rates = rates, target = target, note = note, stringsAsFactors = FALSE)
  alias <- function(alias, source, law, relation = "same constructor and parameters, other seeds", note = NA) A[[length(A) + 1L]] <<- data.frame(alias = alias, source_id = source, law = law, relation = relation, note = note, stringsAsFactors = FALSE)
  scen <- function(source, id, t0, days, depths, change = "none", use, reason = NA) S[[length(S) + 1L]] <<- data.frame(source_id = source, scenario_id = id, t0 = as.character(t0), days_after_t0 = as.character(days), cells = as.character(depths), change = change, use = use, reason = reason, stringsAsFactors = FALSE)
  # (1) the 75 conditions of KARST-next
  kn <- kt_conditions(); type <- ifelse(kn$condition_id == "N-flat", "N-flat", kn$set); law <- vapply(seq_len(nrow(kn)), function(i) cen_law_kn(kn[i, ], kn), "")
  use <- ifelse(kn$sealed_only, "none", ifelse(kn$kind == "driver", "A;X", ifelse(kn$condition_id == "G-w0p8", "C1;X", ifelse(kn$condition_id == "MG-J3-P4-g", "C2;X", "X"))))
  for (i in seq_len(nrow(kn))) cond(kn$condition_id[i], law[i], "KN", "kn_landscape.R", kn$set[i], type[i], use[i], if (kn$sealed_only[i]) "blocked_by_split" else NA, note = if (kn$condition_id[i] == "N-flat") "judged on G: its division rate is constant, its G is tilted" else NA)
  # (2) the 11 coupled settings
  cp <- kn_l2d_cpl_conditions(); bg <- law[kn$condition_id == "MG-J3-P4-g"]
  for (i in seq_len(nrow(cp))) cond(cp$condition_id[i], sprintf("coupled(%s; share=%s; %s%s)", bg, cen_num(KN_CPL$share), if (cp$level_id[i] == "hng") paste0("hinge from ", cen_num(KN_CPL$twin_level)) else cp$level_id[i], if (cp$event[i]) "; event chromosome x2" else ""),
    "KN", "kn_l2d_cpl_landscape.R", "coupled", c(cpl = "coupled, no event", `cpl-chr` = "coupled, event", `cpl-hng` = "coupled, hinge twin")[[cp$group[i]]], if (cp$group[i] == "cpl") "B;X" else "X", rates = "lit2", note = "its generator is defined at lit2; other rates need a compatibility test")
  # (3) expansion round: families at four strengths
  e <- cen_eval(cen_root_file("benchmark/benchmark_rc/Code/expansion/design/10_conditions.R"), from = "tag", to = "tag"); e <- cen_eval(cen_root_file("benchmark/benchmark_rc/Code/expansion/design/10_conditions.R"), names = c("N_EXPLORE", "N_SEALED", "WAVELENGTHS"), env = e)
  x <- cen_eval_cond(e); if (nrow(x) != 49L) ua_acc_stop("the expansion round no longer has 49 conditions")
  for (i in seq_len(nrow(x))) { l <- cen_part(x$family[i], x$level[i], if (nzchar(x$strength[i])) x$strength[i]); if (!l %in% law) { b <- x$family[i] %in% c("T", "S"); cond(paste0("EXP-", x$condition_id[i]), l, "RC", "landscape.R", "expansion", "expansion, other strengths", if (b) "none" else "X", if (b) "blocked_by_split" else NA) }
    alias(x$condition_id[i], "RC", l, note = "expansion round") }
  # (4) sets U0 to U4 (the family's own strength is that of the wave field 0.8), with their rates and designs
  f <- cen_root_file("benchmark/benchmark_rc/Code/review/sim/design/10_design.R"); u <- cen_eval(f, from = "lrows", to = "add_land"); u$out <- "x"; cen_eval_loops(f, u, "add_land"); u$land <- unique(do.call(rbind, u$lrows)[c("set", "family", "level")])
  for (i in seq_len(nrow(u$land))) alias(sprintf("%s %s-%s", u$land$set[i], u$land$family[i], u$land$level[i]), "RC", cen_part(u$land$family[i], u$land$level[i]), note = "simulation sets U0 to U4")
  cen_eval(f, names = c("days_str", "rate_conditions", "own"), env = u); cen_eval(f, from = "drows", to = "add_design", env = u); cen_eval_loops(f, u, "add_design"); d <- do.call(rbind, u$drows)
  for (i in seq_len(nrow(d))) scen("RC", paste(d$set[i], d$design[i]), if (is.na(d$first_day[i])) "passages before day 120" else d$first_day[i], if (nzchar(d$days[i])) paste(as.numeric(strsplit(d$days[i], ";")[[1L]]) - d$first_day[i], collapse = ";") else "last 2, 4 or 8 passages", d$cells[i], if (d$bottleneck[i] > 0) paste("bottleneck", d$bottleneck[i]) else "none", "none", "historical design; the comparison of X uses the common designs on the same laws")
  # (5) the own benchmark: sine-wave landscapes at five wavelengths, 14 scenarios
  g <- new.env(parent = globalenv()); sys.source(cen_root_file("benchmark/sparse_two_timepoint/config.R"), envir = g); st <- g$stt_config("x"); waves <- function(cfg, src, note) for (w in sort(unique(cfg$landscapes$wavelength))) { l <- cen_part("G", w)
    if (!l %in% c(law, vapply(C, `[[`, "", "law"))) cond(paste0("G-", tag(w)), l, src, "landscape.R of the own benchmark", "wave field", "single wavelength, earlier rounds", "X"); alias(paste0(src, " ", tag(w)), src, l, note = note) }
  waves(st, "STT", "same constructor as the wave field of KARST-next: identical centres and values for the same seed (T12)")
  for (i in seq_len(nrow(st$scenarios))) { s <- st$scenarios[i, ]; scen("STT", s$scenario, st$t0, paste0("0;", s$interval), paste(s$depth_t0, s$depth_t1, sep = ";"), if (s$bottleneck > 0) paste("bottleneck", s$bottleneck) else if (s$shift == 1) "landscape turned about the largest clone at t0; truth is the map after it" else if (s$shift > 0) "half of the waves redrawn at t0; truth is the map after it" else "none", if (s$role == "core") "X" else "stress", if (s$role == "core") "original design, kept in parallel" else "original stress design, kept apart") }
  # (6) validation studies on the same constructor
  open <- list(`V-SHORT` = c("short_interval", "si_config"), `V-LATTICE` = c("lattice_residual", "lr_config"), `V-MULTI` = c("multi_timepoint", "mt_config"), `V-REGROWTH` = c("patient_regrowth", "pr_config"))
  h <- new.env(parent = g); h$si_default_output <- h$lr_default_output <- h$mt_default_output <- h$pr_default_output <- h$si_repo <- h$pr_benchmark_output <- "x"
  for (n in names(open)) { v <- open[[n]]; cen_eval(cen_root_file(file.path("validation/sparse_joint", v[1L], "setup.R")), names = v[2L], env = h); cfg <- h[[v[2L]]](); waves(cfg, n, NA); s <- cfg$scenarios
    if (n == "V-MULTI") { z <- expand.grid(k = cfg$samples, gap = cfg$spacings, b = cfg$bottlenecks, depth = cfg$depths); for (i in seq_len(nrow(z))) scen(n, sprintf("b%g gap%d k%d n%d", z$b[i], z$gap[i], z$k[i], z$depth[i]), cfg$t0, paste(z$gap[i] * (seq_len(z$k[i]) - 1L), collapse = ";"), z$depth[i], paste("passaging bottleneck", format(z$b[i], big.mark = ",")), "none", "historical design; series are compared on S4-d2 and S8-d2") }
    else if (n == "V-REGROWTH") for (i in seq_len(nrow(s))) scen(n, s$scenario[i], cfg$t0, paste0("0;", cfg$interval), paste(cfg$depth, collapse = ";"), sprintf("%s cells survive, growth in the last %g of the interval", if (s$survivors[i]) s$survivors[i] else "all", s$growing[i]), "stress", "original stress design, kept apart")
    else for (i in seq_len(nrow(s))) scen(n, s$scenario[i], s$t0[i], paste0("0;", s$interval[i]), paste(s$depth_t0[i], s$depth_t1[i], sep = ";"), if (n == "V-LATTICE") "paper-sized population (2e5 to 2e7)" else "none", "none", "historical design; short intervals are compared on T2-i1") }
  cen_eval(cen_root_file("validation/sparse_joint/cloud_level/setup.R"), names = "cl_levels", env = h); cl <- h$cl_levels
  waves(list(landscapes = cl), "V-CLOUD", "diverse populations")
  for (i in seq_len(nrow(cl))) scen("V-CLOUD", cl$level[i], 1440, "0;15", "400;400", if (cl$call_error[i] > 0) sprintf("%g%% calling errors per chromosome, %s", 100 * cl$call_error[i], tag(cl$wavelength[i])) else sprintf("rate %g times 5e-5, %s", cl$beta_multiple[i], tag(cl$wavelength[i])),
    "none", if (cl$call_error[i] > 0) "excluded by Tao, 2026-11-20: KARST takes the called karyotypes as correct" else "historical design; the law and the rate are covered by X")
  # (7) driver study: one or three driver chromosomes on the five wave fields, two timings
  y <- cen_eval(cen_root_file("dev/driver_landscape_20261204_1610/R/dl_design.R"), names = c("dl_arms", "dl_config")); arms <- y$dl_arms(); dl <- y$dl_config()
  for (a in which(arms$shape != "none")) for (w in sort(unique(st$landscapes$wavelength))) cond(sprintf("DL-%s-%s", arms$arm[a], tag(w)), sprintf("drivers(%s; shape=%s; n=%d; x%s)", cen_part("G", w), arms$shape[a], arms$n_drivers[a], cen_num(arms$m[a])), "DL", "dl_landscape.R and abm_driver.cpp", "drivers, earlier study", sprintf("%d driver%s, %s x%s", arms$n_drivers[a], if (arms$n_drivers[a] > 1L) "s" else "", arms$shape[a], cen_num(arms$m[a])), "X", generators = "abm_driver", rates = "r1", note = "every state beyond the favoured step keeps the factor (step) or multiplies again (linear); not the event of KARST-next, whose code differs")
  for (w in sort(unique(st$landscapes$wavelength))) alias(paste0("DL-A0-", tag(w)), "DL", cen_part("G", w), "control without a driver")
  for (tm in c("a", "b")) for (lab in dl$main_labels) scen("DL", paste("timing", tm, lab), if (tm == "a") dl$t0_day_a else "first day with 1% favoured cells", if (lab == "Tfin") "0; twice the time to 50%" else sprintf("0; favoured share reaches %s%%", sub("T", "", lab)), paste(dl$depths$main, collapse = ";"), if (tm == "a") "drivers act from t0 on" else "drivers act from the founder on", if (tm == "a") "stress" else "X", if (tm == "a") "the landscape changes at t0; kept apart" else "original design, kept in parallel")
  # (8) rough Mount Fuji and lattice NK
  k <- cen_eval(cen_root_file("dev/R/families.R"), names = "dev_family_parameters")$dev_family_parameters
  for (s in names(k$rmf)) cond(paste0("RMF-set", s), sprintf("rmf(top=%s; slope=%s; sd=%s; steps=%d)", cen_num(k$rmf[[s]]$top), cen_num(k$rmf[[s]]$slope), cen_num(k$rmf[[s]]$sd), k$rmf[[s]]$summit_steps), "DEVLIB", "families.R and abm_dev.cpp", "rough Mount Fuji", "rough Mount Fuji", "none", "owner_rule", "abm_dev", "r1", note = "Tao, 2026-11-20: karyotype landscapes are not of this type, leave it out; plan 2.1 asks to keep set 2, so Tao is asked at the end of G0")
  cond("NKL-set1", sprintf("nk lattice(mean=%s; sd=%s; K=%d)", cen_num(k$nk[["1"]]$mean), cen_num(k$nk[["1"]]$sd), k$nk[["1"]]$K), "DEVLIB", "families.R and abm_dev.cpp", "lattice NK", "lattice NK", "X", generators = "abm_dev", rates = "r1", note = "K = 2 neighbours; not the multistate NK of KARST-next")
  # (9) genome doubling, the paper's simulations, spatial simulations, a name without code
  r <- cen_eval(cen_root_file("dev/R/r10_wgd.R"), names = c("r10_omega", "r10_gain_sets")); for (s in names(r$r10_gain_sets)) cond(paste0("WGD-set", s), sprintf("doubling(G:0.8; omega=%s; gain=%s)", cen_num(r$r10_omega), cen_num(r$r10_gain_sets[[s]])), "DEVLIB", "r10_wgd.R and abm_wgd.cpp", "genome doubling", "genome doubling", "none", "truth_unsupported", "abm_wgd", "r1", "none", "its rate depends on the ploidy state, so the G of this study does not hold")
  p <- cen_eval(cen_root_file("benchmark/paper/R/abm.R"), names = c("abm_sim_info", "abm_sim_seed")); ok <- function(w, m) !is.na(tryCatch(p$abm_sim_seed(sprintf("w_%s_m_%s_rep_01", sub(".", "p", format(w), fixed = TRUE), m)), error = function(e) NA))
  pw <- Filter(function(w) ok(w, "5e-05"), c(seq(0.1, 4, by = 0.1))); pm <- Filter(function(m) ok(0.8, m), format(outer(1:9, 10^-(6:2)), scientific = TRUE, trim = TRUE, digits = 1))
  for (w in pw) alias(paste0("PAPER ", tag(w)), "PAPER", cen_part("G", w), "same formula; drawn by the paper's own code", "simulated by the simulator of ALFA-K")
  q <- cen_eval(cen_root_file("benchmark/paper/R/config.R"), names = "abm_designs")$abm_designs; for (i in seq_len(nrow(q))) scen("PAPER", q$design[i], "passages before day 120", sprintf("last %d passages%s", q$window[i], if (q$ends[i]) ", first and last only" else ""), "all cells of the record", "passages from 2e5 to 2e7 cells", "none", "historical design; the comparison of X uses the common designs on the same laws")
  cond("PROCESS", "spatial(ProCESS)", "PROCESS", "ProCESS", "spatial", "spatial", "none", "other_project", "ProCESS", NA, "none"); cond("ALTERED-FOUNDER", "name only: altered founder", "none", "none", "none", "none", "none", "no_code", NA, NA, "none", "named in plan 2.1; no code, table or folder of this name was found by a search of the open folders")
  cond("ALIGNED-SIMS", "name only: simulations aligned to real data", "NOISE", "sealed folder", "none", "none", "none", "real_data_calibrated", NA, NA, "none")
  cond("SERIES-E", "name only: sets e1 to e4", "V-SERIES", "sealed folder", "none", "none", "none", "source_sealed", NA, NA, "none", "names from plan 2.1: passage, replacement, neutral, rate mismatch. Open conditions with these mechanisms: V-MULTI, the drivers, N-flat, the rates above r1")
  for (n in kn$condition_id) alias(n, "KN", law[match(n, kn$condition_id)], "name of the constructor"); for (i in seq_len(nrow(cp))) alias(cp$condition_id[i], "KN", C[[nrow(kn) + i]]$law, "name of the constructor")
  for (dd in split(ob <- utils::read.delim(cen_old_file("design/tables/observation_designs.tsv")), ob$design_id)) scen("KN", dd$design_id, "30 or 60", dd$offsets, dd$depth, use = "E;D;X", reason = "common design")
  C <- do.call(rbind, C); A <- do.call(rbind, A); S <- do.call(rbind, S); C$law_sha256 <- vapply(C$law, ua_acc_sha256_text, ""); A$condition_id <- C$condition_id[match(A$law, C$law)]; A <- A[c("alias", "source_id", "condition_id", "relation", "note")]
  C$reason <- ifelse(is.na(C$reason_code), NA, unname(CEN_REASON[C$reason_code]))
  # development material that exists per condition (names and counts only)
  po <- cen_dev_table("design/tables/populations.tsv"); inv <- cen_dev_table("results_local/ua/s0/inventory/ua_inventory_datasets.tsv"); ci <- unique(inv[inv$which != "own" & inv$ua_group != "stageC_new", c("population_id", "condition_id", "base_seed")])
  po <- rbind(po[c("population_id", "condition_id", "base_seed")], ci); C$dev_populations <- as.integer(table(factor(po$condition_id, C$condition_id))); C$dev_bases <- vapply(C$condition_id, function(n) length(unique(po$base_seed[po$condition_id == n])), 1L)
  list(conditions = C, aliases = A, scenarios = S, rates = cen_rates(u, pm), views = cen_views(kn, inv), sources = cen_sources(), kn = kn, cp = cp, po = po, inv = inv)
}
# the block of the expansion script that builds `cond`: from fam_levels to the last assignment of cond, loops included
cen_eval_cond <- function(env) cen_eval(cen_root_file("benchmark/benchmark_rc/Code/expansion/design/10_conditions.R"), from = "fam_levels", to = "cond", env = env)$cond
# top-level loops and calls of a script that call `fun` (they fill the list `fun` writes to)
cen_eval_loops <- function(file, env, fun) for (x in parse(file, keep.source = FALSE)) if (is.call(x) && !as.character(x[[1L]])[1L] %in% c("<-", "=") && fun %in% all.names(x)) eval(x, env)

cen_rates <- function(u, paper) {
  rate <- function(id, value, source, use, reason = NA, per_chromosome = "no") data.frame(rate_id = id, rate = value, source_id = source, per_chromosome = per_chromosome, use = use, reason = reason, stringsAsFactors = FALSE)
  v <- c(KT$rates, KT$rates_lit); std <- function(x) { i <- which(abs(v / x - 1) < 1e-9); if (length(i)) names(v)[i[1L]] else NA }
  low <- cen_eval(cen_root_file("benchmark/benchmark_rc/Code/review/sim/design/11_design_low_rate.R"), names = "rates")$rates; m1 <- cen_eval(cen_old_file("R/kn_l2d_m1_tables_Ver2.R"), names = "KL2DM1")$KL2DM1; rc <- u$rate_conditions
  named <- function(id, x, src) { s <- std(x); rate(id, x, src, if (is.na(s)) "stress" else "none", if (is.na(s)) "historical rate, shown apart" else paste("same rate as", s)) }
  rbind(do.call(rbind, lapply(names(v), function(n) rate(n, v[[n]], "KN", switch(n, r1 = "guard; X", lit1 = , lit2 = , lit3 = "primary; X", "stress"), switch(n, r1 = "the rate every fit assumes; no mismatch", lit4 = , r4 = , r16 = "never pooled with lit1 to lit3", NA)))),
    do.call(rbind, lapply(seq_len(nrow(rc)), function(i) if (rc$per_chromosome[i]) rate(paste("U3", rc$rate_condition[i]), rc$beta[i], "RC", "none", "proportional to chromosome length; rates per chromosome are outside this study: one rate is given to every method", "yes") else named(paste("U3", rc$rate_condition[i]), rc$beta[i], "RC"))),
    do.call(rbind, lapply(names(low), function(n) named(paste("U3", n), low[[n]], "RC"))), do.call(rbind, lapply(paper, function(m) named(paste("paper", m), as.numeric(m), "PAPER"))),
    do.call(rbind, lapply(setdiff(m1$true_rules, "wuni"), function(n) rate(paste("M1", n), v[[m1$pilot_rate]], "KN", "none", "rates per chromosome are outside this study: one rate is given to every method", "yes"))), rate("e4", NA, "V-SERIES", "none", "rate mismatch (plan 2.1); its set-up is sealed, the values are not known here"))
}
# display rows of TRJ (seven landscape types) and groups of line UA -> conditions
cen_views <- function(kn, inv) {
  t <- cen_eval(cen_old_file("R/kn_trj_lib.R"), names = "KTRJ", env = local({ e <- new.env(parent = globalenv()); e$KR2 <- list(main_levels = NA); e }))$KTRJ$types
  a <- data.frame(view = "TRJ", row = ifelse(kn$condition_id == "N-flat", "N-flat", kn$set), condition_id = kn$condition_id)[!kn$sealed_only, ]; if (!setequal(a$row, t)) ua_acc_stop("the display rows of TRJ and the register differ")
  b <- unique(data.frame(view = "UA", row = inv$ua_group, condition_id = inv$condition_id)); x <- rbind(a, b); x$use <- ifelse(x$row == "stageC_new", "none", "linked"); x$reason <- ifelse(x$row == "stageC_new", "the ten bases kept by line UA for its test on hold", NA); rownames(x) <- NULL; x
}
cen_sources <- function() {
  s <- ua_acc_read_tsv(file.path(Sys.getenv("CODE"), "config", "census_sources.tsv")); r <- utils::read.delim(cen_old_file("isolation/SEALED.tsv"), stringsAsFactors = FALSE, quote = "")$root; p <- file.path(Sys.getenv("ROOT"), s$path)
  al <- { b <- readLines(file.path(Sys.getenv("CODE"), "config", "SEALED_census.tsv")); sub("\t.*", "", utils::tail(b, 10L)) }; r <- r[nzchar(r)]
  s$read_state <- ifelse(vapply(p, function(x) any(x == r | startsWith(x, paste0(r, "/"))), NA), ifelse(vapply(p, function(x) any(startsWith(al, paste0(x, "/"))), NA), "sealed: only code files allowed by name", "sealed: name only"), ifelse(vapply(p, function(x) any(startsWith(r, paste0(x, "/"))), NA), "partly sealed: open files only", "open")); s$exists <- dir.exists(p); s
}

# ---- checks: both directions, by name ------------------------------------------------------------------------------
ua_acc_census_check <- function(x) {
  C <- x$conditions; k <- list(); ok <- function(check, pass, detail = "") k[[length(k) + 1L]] <<- data.frame(check = check, pass = isTRUE(pass), detail = as.character(detail), stringsAsFactors = FALSE)
  diffs <- function(check, a, b) ok(check, setequal(a, b), paste0("only in the first: ", length(setdiff(a, b)), "; only in the second: ", length(setdiff(b, a)), if (length(d <- c(setdiff(a, b), setdiff(b, a)))) paste0(" (", paste(utils::head(d, 3L), collapse = ", "), ")")))
  st <- utils::read.delim(cen_old_file("design/tables/conditions.tsv"), stringsAsFactors = FALSE); kn <- x$kn; m <- match(kn$condition_id, st$condition_id); cols <- setdiff(intersect(names(kn), names(st)), "index")
  ok("75 conditions, 14 of them only sealed", nrow(kn) == 75L && sum(kn$sealed_only) == 14L, paste(nrow(kn), sum(kn$sealed_only))); ok("the 14: 8 of families T and S, 6 pairs", sum(grepl("^MF-[TS]-", kn$condition_id[kn$sealed_only])) == 8L && sum(grepl("^MX-", kn$condition_id[kn$sealed_only])) == 6L)
  diffs("stored condition table against the constructor", st$condition_id, kn$condition_id); ok("and the same parameters", !anyNA(m) && all(vapply(cols, function(n) { a <- as.character(kn[[n]]); b <- as.character(st[[n]][m]); a[is.na(a)] <- ""; b[is.na(b)] <- ""; all(a == b) }, NA)), paste(length(cols), "columns"))
  ok("11 coupled settings: 5 without event, 5 with, 1 hinge twin", identical(as.integer(table(factor(x$cp$group, c("cpl", "cpl-chr", "cpl-hng")))), c(5L, 5L, 1L)))
  ok("one name per law, one law per name", !anyDuplicated(C$law) && !anyDuplicated(C$condition_id)); ok("every condition has a use or a reason", all((C$use != "none") == is.na(C$reason_code)) && !any(C$use == "none" & is.na(C$reason)))
  ok("no family of the sealed-only blocks has a use", !any(C$use != "none" & grepl("(^|[(+])[TS]:", C$law))); ok("every alias has a condition", !anyNA(x$aliases$condition_id), sum(is.na(x$aliases$condition_id)))
  diffs("development populations against the 61 allowed conditions and the 11", unique(x$po$condition_id), C$condition_id[C$source_id == "KN" & C$use != "none"]); ok("data sets of line UA are all known", all(x$inv$condition_id %in% C$condition_id)); ok("views name known conditions", all(x$views$condition_id %in% C$condition_id))
  root <- Sys.getenv("ROOT"); have <- c(unlist(lapply(c("benchmark", "validation/sparse_joint", "dev"), function(d) file.path(d, basename(list.dirs(file.path(root, d), recursive = FALSE))))), "patch"); diffs("folders of the repository against the source list", have, x$sources$path)
  ok("folders of the source list exist", all(x$sources$exists)); own <- x$sources$source_id[x$sources$use == "own"]; ok("every source with landscapes of its own has rows", all(own %in% c(C$source_id, x$aliases$source_id)), paste(setdiff(own, c(C$source_id, x$aliases$source_id)), collapse = ", ")); ok("a source that is not used has a reason", !any(x$sources$use != "own" & is.na(x$sources$reason)))
  ok("a sealed folder is used only through the ten allowed files", !any(!x$sources$use %in% c("none", "name_only") & x$sources$read_state == "sealed: name only")); ok("the own benchmark: 8 core and 6 stress scenarios", identical(as.integer(table(factor(x$scenarios$use[x$scenarios$source_id == "STT"], c("X", "stress")))), c(8L, 6L)))
  refused <- function(f) inherits(tryCatch(kn_guard_check(f), error = identity), "kn_sealed_read"); sealed <- file.path(root, c("dev/R", "dev/phase0", "benchmark/paper", "benchmark/paper/R", "validation/sparse_joint", "validation/sparse_joint/cloud_level"), "no_such_file.R")
  ok("every other name in the folders of the ten allowed files is still refused", all(vapply(sealed, refused, NA)))
  ok("every scenario and rate has a use or a reason", !any(x$scenarios$use == "none" & is.na(x$scenarios$reason)) && !any(x$rates$use == "none" & is.na(x$rates$reason))); do.call(rbind, k)
}
