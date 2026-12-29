# Ver2 of R/tests/kn_ua_test_lib.R (sha256 72b201e187d21a79eada564c039a47dc17c5b1723d83a69928b104e1f51f115d): the made-up study copies the Ver2 files; own condition ids carry a background; a base seed shared by bg-G and pool3.
# kn_ua_test_lib.R -- made-up tables and a made-up study folder for test_ua_s0.R. Nothing here reads a real record.
# Needs, sourced by the caller: library(digest), R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_ua_lib.R.

ut_n <- new.env(); ut_n$pass <- 0L; ut_n$fail <- 0L
ut <- function(name, cond) {
  ok <- isTRUE(tryCatch(cond, error = function(e) { cat("  error:", conditionMessage(e), "\n"); FALSE }))
  if (ok) ut_n$pass <- ut_n$pass + 1L else ut_n$fail <- ut_n$fail + 1L
  cat(sprintf("%s  %s\n", if (ok) "PASS" else "FAIL", name))
}
ut_refused <- function(expr, pattern) { e <- tryCatch({ expr; NULL }, error = function(e) e); !is.null(e) && grepl(pattern, conditionMessage(e)) }

# The split guard on a made-up study's own design tables.
ut_guard <- function(study) kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))

# One row of the data-set table with every column that the split reads.
ut_row <- function(id, ua_group, base, rate, group, level = NA, event = "yes", gen = "abm_karst", a = 1, b = 1, twin = "no") {
  data.frame(dataset_id = id, population_id = paste0("p", id), base_seed = as.character(base), condition_id = "c", set = "main", which = "own", ua_group = ua_group, group = group,
             level = as.character(level), event = event, twin = twin, rate_id = rate, generator = gen, design_id = sprintf("T2-i%d-d%d", a, b), n_tp = 2L, beta_own = "0.00049",
             split = "development", oracle_K0_done = TRUE, oracle_K0_unit_day = TRUE, default_K0_unit_day = TRUE, stringsAsFactors = FALSE)
}
# The frame of the drawn groups with the bases of the brief (pool3 8/7/8, stageC 15 with 5 alfak, 10 new, bg-G 9, bg-MG 12), one data set per cell.
ut_frame <- function() {
  g <- expand.grid(a = 1:3, b = 1:3)
  out <- list(); n <- 0L
  add <- function(...) { n <<- n + 1L; out[[n]] <<- ut_row(sprintf("ds%05d", n), ...) }
  seed <- 1000L
  for (r in c("lit1", "lit2", "lit3")) for (i in seq_len(c(lit1 = 8, lit2 = 7, lit3 = 8)[[r]])) {
    seed <- seed + 1L
    for (gr in c("iso", "chr", "ctx")) for (k in seq_len(9)) add("pool3", seed, r, gr, a = g$a[k], b = g$b[k])
  }
  for (i in 1:25) {
    old <- i <= 15
    for (l in c("str", "m0p50", "m0p25", "p0p00", "p0p25")) for (ev in c("no", "yes")) for (gen in if (old && i <= 5) c("abm_karst", "abm_alfak") else "abm_karst") for (k in seq_len(9))
      add(if (old) "stageC_old" else "stageC_new", 2000L + i, "lit2", if (ev == "yes") "cpl-chr" else "cpl", level = l, event = ev, gen = gen, a = g$a[k], b = g$b[k])
  }
  for (gr in c("bg-G", "bg-MG")) for (i in seq_len(if (gr == "bg-G") 9 else 12)) for (k in seq_len(9)) add(gr, (if (gr == "bg-G") 3000L else 4000L) + i, c("lit1", "lit2", "lit3")[(k %% 3) + 1], gr, event = "no", a = g$a[k], b = g$b[k])
  do.call(rbind, out)
}

# ---- a made-up study folder for the inventory, end to end --------------------------------------------------------------------
ut_write <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA") }
ut_record <- function(f, obj, extra = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(obj, f)
  run <- data.frame(item = c("status", "result_sha256"), value = c("ok", digest::digest(file = f, algo = "sha256")))
  ut_write(run, paste0(f, ".run.tsv"))
  digest::digest(file = f, algo = "sha256")
}
# Two own data sets (lit1 iso: both arms; r1 bg-G: arm both) and one old coupled data set; the default arm of the first lacks its N record. A twin and a sealed row stand in the units tables.
ut_study <- function(root, src_R) {
  dir.create(file.path(root, "R"), recursive = TRUE); dir.create(file.path(root, "isolation"))
  for (f in c("kn_boot_guard.R", "kn_guard.R", "kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R", "kn_ua_inventory_Ver2.R")) file.copy(file.path(src_R, f), file.path(root, "R", f))
  writeLines("root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry\tverified\texception", file.path(root, "isolation", "SEALED.tsv"))
  cat("/nonexistent_made_up_root\tmac\tmade_up\tdata\tno\ttest\tno\tnone\n", file = file.path(root, "isolation", "SEALED.tsv"), append = TRUE)
  t <- file.path(root, "design", "tables")
  ut_write(data.frame(population_id = c("popA", "popS"), split = c("development", "sealed")), file.path(t, "populations.tsv"))
  ut_write(data.frame(dataset_id = c("dsA", "dsS"), population_id = c("popA", "popS"), split = c("development", "sealed")), file.path(t, "datasets.tsv"))
  ut_write(data.frame(bias_dataset_id = "biasA", population_id = "popA", split = "development"), file.path(t, "datasets_bias.tsv"))
  ut_write(data.frame(landscape_id = "lA", split = "development"), file.path(t, "landscapes.tsv"))

  base <- function(id, rate, group, arms, gen = "abm_karst", design = "T2-i1-d1", split = "development", cond = "MD-G0p8-iso-x2")
    data.frame(dataset_id = id, population_id = "popA", base_seed = "100000", condition_id = cond, set = "main", rate_id = rate, generator = gen, design_id = design, split = split,
               cutoff_day = 11, n_tp = 2L, beta_own = 0.00049, group = group, arms = arms, row_id = paste0(id, "__u"), stringsAsFactors = FALSE)
  own <- rbind(base("dsA", "lit1", "iso", "default;oracle"), base("dsB", "r1", "bg-G", "both", cond = "G-w0p8"), base("dsS", "lit1", "iso", "oracle", split = "sealed"))
  cpl <- base("dsC", "lit2", "cpl", "default;oracle"); cpl$level <- "str"; cpl$event <- "no"; cpl$seeds <- "old"; cpl$twin <- "no"
  new <- cpl[0, ]
  lab <- c(a4own = "results_hpc/l2d/l2d_a4own_20261223", a4cpl = "results_hpc/l2d/l2d_a4cpl_20261223", a4new = "results_hpc/l2d/l2d_a4new_20261224")
  tn <- c(a4own = "a4o", a4cpl = "a4c", a4new = "a4n"); tabs <- list(a4own = own, a4cpl = cpl, a4new = new)
  for (w in names(lab)) {
    tf <- file.path(root, lab[[w]], "tables", sprintf("tasks_l2d_%s_units.tsv", tn[[w]]))
    ut_write(tabs[[w]], tf)
    ut_write(data.frame(role = "output", file = basename(tf), sha256 = digest::digest(file = tf, algo = "sha256")), sub("\\.tsv$", "_manifest.tsv", tf))
  }

  s <- KUA$src
  put_data <- function(data_root, gen, d) ut_record(file.path(root, data_root, "datasets", gen, paste0(d, ".rds")), list(dataset_id = d, counts = matrix(c(5, 0, 2, 6, 4, 0), 3, dimnames = list(c("k1", "k2", "k3"), c("0", "11")))))
  one <- function(d, rate, which, arms, skip = "") {
    inp <- character(0); members <- list()
    for (a in arms) {
      for (m in c("K0", "N", "T")) {
        repl <- m == "K0" && which != "own"
        p <- kua_place(m, a, rate, repl); r <- kua_fc_root(which, m, a, repl)
        f <- kn_run2_out_file(file.path(root, r), list(kind = "forecast", method = p$method, rate_id = rate, row_id = kua_fc_id(d, p)))
        if (paste(a, m) != skip) {
          sha <- ut_record(f, list(dataset_id = d, replicates = vector("list", 5), status = c(`11` = "ok", `26` = "ok"), start_share = 0.5,
                                   map = data.frame(k = c("k1", "k2"), mean = c(0.2, 0.4))))
          inp[[paste0("record:", if (repl) "U0r" else m, ":", a)]] <- sha
        }
      }
      ft <- kua_default_fit(which, d, a, rate)
      ut_record(kn_run2_out_file(file.path(root, ft$root), list(kind = "fit", method = "karst", rate_id = rate, row_id = ft$id)), list(map = data.frame(k = "k1", mean = 1), state = list(fit = 1)))
      members[[a]] <- list(arm = a, members = data.frame(member = c("K0", "N", "T"), source_member = c(if (which == "own") "K0" else "F-L2d-U0", "N", "T"), horizon = 11, status = "ok", start_share = 0.5,
                                                          secret_score = 1))
    }
    ut_record(file.path(root, s[[c(own = "a4own", cpl = "a4cpl")[[which]]]], "a4_units_u1", rate, paste0(d, "__u.rds")), list(dataset_id = d, records = unname(members), inputs = inp))
    tr <- file.path(root, kua_fc_root(which, "T", arms[1L], FALSE))
    ut_record(file.path(tr, "forecasts", "ref_true_landscape", rate, paste0(d, "__fc_targets.rds")), list(dataset_id = d, f0 = 0.25))
    put_data(kua_data_root(which), "abm_karst", d)
    tf <- kua_truth_files(root, which, rate, d); ut_record(tf[["truth"]], list(1)); writeLines("x", tf[["nodes"]])
  }
  one("dsA", "lit1", "own", c("oracle", "default"), skip = "default N")
  one("dsB", "r1", "own", "both")
  one("dsC", "lit2", "cpl", c("oracle", "default"))
  # one decoupled-form fit of dsA
  id <- kn_run2_fit_id("dsA", "karst", kua_arm_key("oracle", "lit1", "karst"), "L2d-U1")
  ut_record(kn_run2_out_file(file.path(root, s$s4), list(kind = "fit", method = "karst", rate_id = "lit1", row_id = id)), list(state = list(fit = 1)))
  root
}
