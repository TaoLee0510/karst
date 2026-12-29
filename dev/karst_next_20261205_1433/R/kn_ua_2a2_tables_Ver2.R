# kn_ua_2a2_tables_Ver2.R -- from R/kn_ua_2a2_tables.R (sha256 7f79ec4c7e5f671f089297732aef4bc16618a737e5a2f5282a8b9a786b0a8069), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: the default-rate
# tables are made only for configurations that are fixed, or with --config-gate FILE (M4); every forecast row is checked against the engines of its arm before anything is written (S4); the runs20
# tables are not made while a 50-draw line that fails has not been read on 50 draws (R1); the library sourced is R/kn_ua_2a2_b_lib_Ver2.R.
# kn_ua_2a2_tables -- the task tables and manifests of line UA, stage 2A-2 (design/D_UA_STAGE2A2_r4.md 3.2, 9, 10.6, 11.1). A new file of step 2A.9 part B, after R/kn_ua_s2a_tables_Ver2.R
# (sha256 named in results_local/ua/code/code_set_ua_s2a_AB_Ver2.txt; not sourced). It runs no forecast and computes no score. It takes the pilot data sets of 2A-1 (338) and refuses any other:
# the held-out bases stay closed.
#
#   Rscript R/kn_ua_2a2_tables_Ver2.R main --root ROOT
#   Rscript R/kn_ua_2a2_tables_Ver2.R default-fc --root ROOT --score DIR [--config-gate FILE]      after the scoring: C1 and C2 at the default rate (spec 9)
#   Rscript R/kn_ua_2a2_tables_Ver2.R draws50 --root ROOT --score DIR         only if the 50-draw line failed (spec 3.2, step 2A.12t)
#   Rscript R/kn_ua_2a2_tables_Ver2.R runs20 --root ROOT --score DIR          only after a trigger, Tao's yes and log/gate_ua_s2a2_runs20.txt (step 2A.14)
#   FILE (M4): a file whose first line starts with PASS and that names "branch <n> <arm>" for every branch, equal to column C of ua_config.
#   ROOT = <study>/results_hpc/ua/ua_s2a2_<date> (the only write root); DIR = a score folder of ROOT. Stage 2A-1 is read from <study>/results_hpc/ua/ua_s2a_20261225, read only.
# A written table is never overwritten. Environment: KN_SUPERSEDE refused.

# The columns of a row that are the data set's, and those of a forecast row (R/kn_ua_2a2_propagate.R).
KUB22_DS_COLS <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "beta_own")
KUB22_FC_COLS <- c(KUB22_DS_COLS, "k_root", "k_id", "k_sha", "bundle_sha", "draws_sha", "o_sha", "n_root", "n_id", "n_sha", "t_root", "t_id", "t_sha")
KUB22_BUNDLE_COLS <- c(KUB22_DS_COLS, "ua_group", "data_root", "k_root", "k_id", "k_sha", "fit_root", "fit_id", "fit_sha")
KUB22_DEF_COLS <- c("def_k_root", "def_k_id", "def_k_sha", "def_n_root", "def_n_id", "def_n_sha", "def_t_root", "def_t_id", "def_t_sha")

kub22_hash_of <- function(key, id) vapply(id, function(d) digest::digest(enc2utf8(paste0(key, d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
kub22_first <- function(x, key, n) x$dataset_id[order(kub22_hash_of(key, x$dataset_id), method = "radix")][seq_len(min(n, nrow(x)))]

# The data sets of 3.2 (3 per own base, 4 per coupled base of the two main sets) and of 10.6 b (5 own, 5 coupled). Returns list(draws50, again, table).
kub22_select <- function(u) {
  d50 <- character(0); rows <- list()
  for (g in list(c("pool3", "own"), c("stageC_old", "cpl"))) {
    y <- u[u$ua_group == g[1L], , drop = FALSE]
    n <- KUB22$n_draws50[[g[2L]]]
    for (b in sort(unique(as.character(y$base_seed)), method = "radix")) {
      pick <- kub22_first(y[as.character(y$base_seed) == b, , drop = FALSE], KUB22$draws50_key, n)
      d50 <- c(d50, pick)
      rows[[length(rows) + 1L]] <- data.frame(what = "draws50", ua_group = g[1L], base_seed = b, wanted = n, taken = length(pick), stringsAsFactors = FALSE)
    }
  }
  again <- character(0)
  for (w in c("own", "cpl")) {
    y <- u[u$coupled == (if (w == "cpl") "yes" else "no"), , drop = FALSE]
    pick <- kub22_first(y, KUB22$again_key, KUB22$n_again[[w]])
    again <- c(again, pick)
    rows[[length(rows) + 1L]] <- data.frame(what = "again", ua_group = w, base_seed = "-", wanted = KUB22$n_again[[w]], taken = length(pick), stringsAsFactors = FALSE)
  }
  list(draws50 = d50, again = again, table = kub22_bind(rows))
}

# The karst libraries that could have made a stored fit: <study>/lib*/karst and the one of R's own path (the image). Named by folder, values = build ids. Called before the path guard.
kub22_libs <- function(study) {
  d <- Sys.glob(file.path(study, "lib*"))
  d <- d[file.exists(file.path(d, "karst", "DESCRIPTION"))]
  img <- find.package("karst", quiet = TRUE)
  d <- unique(c(sort(d, method = "radix"), if (length(img)) dirname(img)))
  stats::setNames(vapply(d, kua2_build_id_at, "", pkg = "karst"), d)
}

# ---- stage 2A-1, read only ---------------------------------------------------------------------------------------------------------------------

# Its tables (checked against its manifest), its units table (exactly the pilot data sets) and its unit records (named by the manifest of its scoring, made from these tables).
kub22_stage1 <- function(study, in_root, n_datasets) {
  mf <- file.path(in_root, "tables", "ua_s2a_manifest.tsv")
  sf <- file.path(in_root, "score", "ua_manifest.tsv")
  kua2_need(c(`manifest of the tables of 2A-1` = mf, `manifest of the scoring of 2A-1` = sf))
  m <- kl2g_read_plain(mf)
  if (!identical(m$file[m$role == "root"], in_root)) kua2_defect("the tables of 2A-1 were made for another folder")
  out <- m[m$role == "output", ]
  for (i in seq_len(nrow(out))) {
    p <- file.path(in_root, "tables", out$file[i])
    if (!file.exists(p)) kua2_missing(paste("a table of 2A-1 is missing:", out$file[i]))
    if (!identical(kn_run2_sha256(p), out$sha256[i])) kua2_defect(paste("a table of 2A-1 differs from its manifest:", out$file[i]))
  }
  pilot <- m$file[m$role == "pilot"]; pilot_sha <- m$sha256[m$role == "pilot"]
  if (length(pilot) != 1L || !identical(kn_run2_sha256(pilot), pilot_sha)) kua2_defect("the pilot table differs from the one of 2A-1")
  g <- kus_pilot_gate(study, file.path(study, KUB22$pilot_gate), pilot_sha)
  if (!g$ok) kua2_defect(paste("refused:", g$reason))
  pil <- kl2g_read_table(pilot)
  pil <- pil[!is.na(pil$dataset_id), , drop = FALSE]
  u <- kl2g_read_table(file.path(in_root, "tables", "tasks_ua_s2a_units.tsv"))
  if (nrow(u) != n_datasets || anyDuplicated(u$dataset_id) || !setequal(u$dataset_id, pil$dataset_id))
    kua2_defect(sprintf("refused: the data sets must be the %d pilot data sets of 2A-1 (units table %d, pilot %d)", n_datasets, nrow(u), nrow(pil)))
  u <- u[order(u$dataset_id, method = "radix"), , drop = FALSE]; rownames(u) <- NULL
  sm <- kl2g_read_plain(sf)
  rec <- sm[sm$role == "unit_record", ]
  id <- sub("__ua_s2a_units\\.rds$", "", basename(rec$file))
  if (!all(u$dataset_id %in% id) || anyDuplicated(id)) kua2_defect("the scoring of 2A-1 does not name one unit record per data set")
  list(units = u, unit_file = stats::setNames(file.path(in_root, rec$file), id), unit_sha = stats::setNames(rec$sha256, id), manifest = mf, manifest_sha = kn_run2_sha256(mf),
       score_manifest = sf, score_manifest_sha = kn_run2_sha256(sf), det_lib = m$file[m$role == "det_lib"], pilot = pilot, pilot_sha = pilot_sha)
}

# Check 10.6 (a) for one data set: every file that is used again equals its completed run record, the sha256 that an earlier table names, and what the unit record of 2A-1 read. Returns the rows
# dataset_id, role, file (relative to the study), sha256.
kub22_reuse_of <- function(study, in_root, row, s1) {
  d <- row$dataset_id; rate <- row$rate_id
  out <- list()
  add <- function(role, f, sha) out[[length(out) + 1L]] <<- data.frame(dataset_id = d, role = role, file = kub22_rel(f, study), sha256 = sha, stringsAsFactors = FALSE)
  need <- function(f, what) { s <- kub22_done_sha(f); if (is.na(s)) kua2_missing(sprintf("%s of %s is missing or has no completed run record: %s", what, d, f)); s }
  uf <- s1$unit_file[[d]]
  us <- need(uf, "the unit record of 2A-1")
  if (!identical(us, s1$unit_sha[[d]])) kua2_defect(paste("a unit record of 2A-1 differs from the manifest of its scoring:", d))
  U <- readRDS(uf)
  if (!identical(as.character(U$dataset_id), as.character(d)) || !identical(U$manifest_sha, s1$manifest_sha)) kua2_defect(paste("a unit record of 2A-1 is not the one of these tables:", d))
  add("unit_2a1", uf, us)
  old <- function(key, sha) if (key %in% names(U$inputs) && !identical(unname(U$inputs[[key]]), sha)) kua2_defect(sprintf("%s of %s differs from what the unit record of 2A-1 read", key, d))
  bf <- kua2_bundle_file(in_root, rate, d)
  bs <- need(bf, "the bundle"); old("bundle", bs); add("bundle", bf, bs)
  B <- readRDS(bf)
  if (!is.null(B$nodes)) {
    df <- kua2_draws_file(in_root, rate, d)
    if (!file.exists(df) || !identical(kn_run2_sha256(df), as.character(B$draws_sha256))) kua2_defect(paste("the draws file differs from the sha256 that its bundle holds:", d))
    add("draws", df, as.character(B$draws_sha256))
  }
  if (!identical(as.character(B$sources$sha256[B$sources$role == "K0"]), as.character(row$k_sha))) kua2_defect(paste("the bundle was made from another K0 record than the units table names:", d))
  tr <- kl2g_abs(row$target_root, study)
  tg <- ke4_target_file(tr, list(rate_id = rate, dataset_id = d))
  if (file.exists(tg)) add("target", tg, kn_run2_sha256(tg))
  tf <- file.path(tr, "truths", "truth", rate, paste0(d, "__truth.rds"))
  add("truth", tf, need(tf, "the truth object"))
  m <- kub22_main_members(row$t_done == "yes", FALSE)
  m <- m[m$source != "new", ]
  if (row$timing == "yes") m <- rbind(m, kub22_member("K0", "abm20", "true", "s2a"), kub22_member("K0m", "abm20", "true", "s2a"))
  for (i in seq_len(nrow(m))) {
    arm <- m$arm[i]; engine <- m$engine[i]; source <- m$source[i]
    if (source == "earlier") {
      x <- switch(arm, K0 = list(row$k_root, "karst", row$k_id, row$k_sha), N = list(row$n_root, "ref_neutral", row$n_id, row$n_sha), T = list(row$t_root, "ref_true_landscape", row$t_id, row$t_sha))
      f <- kua2_record_file(study, x[[1L]], "forecast", x[[2L]], rate, x[[3L]])
      s <- need(f, paste("the stored", arm, "record"))
      if (!identical(s, as.character(x[[4L]]))) kua2_defect(sprintf("the stored %s record of %s differs from the sha256 that the units table of 2A-1 names", arm, d))
    } else {
      f <- kua2_fc_file(in_root, arm, engine, rate, d)
      s <- need(f, paste("the record of 2A-1 of", arm, engine))
      old(paste(arm, engine, sep = "@"), s)
    }
    add(paste(arm, engine, source, sep = "@"), f, s)
  }
  do.call(rbind, out)
}
kub22_reused_sha <- function(reuse, d, role) { s <- reuse$sha256[reuse$dataset_id == d & reuse$role == role]; if (length(s) == 1L) s else NA_character_ }

# ---- the default rate: what is stored ----------------------------------------------------------------------------------------------------------

# The first of the two folders that holds the fit file with its completed run record and the named sha256; NA when neither does.
kub22_fit_root <- function(study, k_root, rate, fit_id, fit_sha) {
  for (root in unique(c(k_root, KUA$src$stagec))) {
    if (identical(kub22_done_sha(kua2_record_file(study, root, "fit", "karst", rate, fit_id)), as.character(fit_sha))) return(root)
  }
  NA_character_
}

# The stored default-rate records of one data set, placed by the rules of step s0 (R/kn_ua_lib_Ver2.R), first checked to give the true-rate K0 record that the row names. Returns one row per role
# (fit_K0 = the K0 forecast record of the default fit, N, T) with state stored or missing, and the fit, its folder and its library. The fit that the K0 record names (fit_ids: id and sha256) is
# looked for in the K0 record's folder and then in the folder of the coupled fits (KUA$src$stagec): the coupled default-rate forecasts lie in another folder than their fits. A K0 record whose fit
# is in neither has the state "fit missing" (it is left out of the default rate, as a missing record).
kub22_default_of <- function(study, row, libs) {
  d <- row$dataset_id; rate <- row$rate_id
  which <- if (row$coupled == "yes") "cpl" else "own"
  repl <- grepl("__F-L2d-U0$", row$k_id)
  place <- function(member, arm) list(root = kua_fc_root(which, member, arm, repl && member == "K0"), p = kua_place(member, arm, rate, repl && member == "K0"))
  true <- place("K0", "oracle")
  if (!identical(true$root, row$k_root) || !identical(kua_fc_id(d, true$p), row$k_id))
    kua2_defect(sprintf("the rule of s0 does not give the row's own K0 record of %s (%s %s, the row: %s %s)", d, true$root, kua_fc_id(d, true$p), row$k_root, row$k_id))
  one <- function(member, role) {
    x <- place(member, "default"); id <- kua_fc_id(d, x$p)
    f <- kua2_record_file(study, x$root, "forecast", x$p$method, rate, id)
    s <- kub22_done_sha(f)
    r <- data.frame(dataset_id = d, role = role, root = x$root, id = id, method = x$p$method, state = if (is.na(s)) "missing" else "stored", sha256 = s, beta_forecast = NA_real_,
                    fit_id = NA_character_, fit_sha = NA_character_, fit_root = NA_character_, lib = NA_character_, stringsAsFactors = FALSE)
    if (is.na(s)) return(r)
    K <- kl2g_read_record(x$root, study, x$p$method, rate, id, d, s)
    r$beta_forecast <- as.numeric(K$rec$beta_forecast)
    if (!isTRUE(abs(r$beta_forecast - KR2$beta_default) <= KUA2$tol_beta * KR2$beta_default)) { r$state <- "missing"; return(r) }   # a record at another rate is not one at the default rate
    if (role == "fit_K0") {
      ids <- K$rec$fit_ids
      if (!is.data.frame(ids) || nrow(ids) != 1L) kua2_defect(paste(d, ": the default-rate K0 record does not name one fit"))
      r$fit_id <- as.character(ids$fit_id); r$fit_sha <- as.character(ids$sha256)
      r$fit_root <- kub22_fit_root(study, x$root, rate, r$fit_id, r$fit_sha)
      if (is.na(r$fit_root)) { r$state <- "fit missing"; return(r) }
      FR <- kua2_read_fit(study, r$fit_root, rate, r$fit_id, d, r$fit_sha)
      build <- FR$rec$extra$build$build_id
      hit <- names(libs)[!is.na(libs) & libs %in% build]
      if (is.null(build) || !length(hit)) kua2_defect(paste(d, ": no karst library of the study or of R's path has the build of the stored default-rate fit"))
      r$lib <- hit[1L]
    }
    r
  }
  rbind(one("K0", "fit_K0"), one("N", "N"), one("T", "T"))
}

# ---- row builders -------------------------------------------------------------------------------------------------------------------------------

kub22_task_rows <- function(z, kind, row_id, cols, lead = list()) {
  head <- data.frame(task = seq_len(nrow(z)), row_id = row_id, kind = rep(kind, nrow(z)), stringsAsFactors = FALSE)
  for (n in names(lead)) head[[n]] <- rep(lead[[n]], nrow(z))
  out <- cbind(head, z[, cols, drop = FALSE]); rownames(out) <- NULL
  out
}
kub22_fc_rows <- function(z, arm, engine, fit = "true") {
  # S4: the engines of the arm for this fit, before anything is written
  tryCatch(kua22_check_arm(arm, engine, fit), error = function(e) kua2_defect(sprintf("refused before any table is written: %s (a configuration with 50 draws has no engine at the default rate: that needs a release that does not exist)", conditionMessage(e))))
  if (fit != "true") { z$bundle_sha <- NA_character_; z$draws_sha <- NA_character_; z$o_sha <- NA_character_ }
  else {
    if (!kua22_is_remake(arm, engine, fit)) z$o_sha <- NA_character_ else z$o_sha <- z[[paste0("o_", engine, "_", arm)]]
    if (is.na(kua22_arm(arm)$draws)) z$draws_sha <- NA_character_
  }
  kub22_task_rows(z, "forecast", vapply(z$dataset_id, kua22_fc_row_id, "", arm = arm, engine = engine, fit = fit, USE.NAMES = FALSE), KUB22_FC_COLS, list(ua_arm = arm, ua_engine = engine, ua_fit = fit))
}

# ---- main -------------------------------------------------------------------------------------------------------------------------------------

kub22_make_main <- function(study, root, libs = kub22_libs(study), n_datasets = KUB22$n_datasets) {
  if (file.exists(kub22_manifest_file(root, "main"))) kua2_defect("refused: the tables of this mode exist already in this folder (never overwritten)")
  in_root <- kub22_in(study)
  s1 <- kub22_stage1(study, in_root, n_datasets)
  u <- s1$units
  if (!all(u$ua_group %in% KUB22$groups)) kua2_defect("the units table holds an unknown ua_group")
  u$coupled <- ifelse(u$data_root == KL2G$src$stagec, "yes", ifelse(u$data_root == KL2G$src$own_data, "no", NA_character_))
  if (anyNA(u$coupled)) kua2_defect("a data set is neither an own nor a coupled one (data_root)")
  sel <- kub22_select(u)
  u$draws50 <- ifelse(u$dataset_id %in% sel$draws50, "yes", "no")
  u$again <- ifelse(u$dataset_id %in% sel$again, "yes", "no")
  u$truth_root <- u$target_root
  reuse <- kub22_bind(lapply(seq_len(nrow(u)), function(i) kub22_reuse_of(study, in_root, as.list(u[i, ]), s1)))
  of <- function(role) vapply(u$dataset_id, function(d) kub22_reused_sha(reuse, d, role), "", USE.NAMES = FALSE)
  u$bundle_sha <- of("bundle"); u$draws_sha <- of("draws")
  for (a in KUB22$bases) for (e in c("abm5", "det")) u[[paste0("o_", e, "_", a)]] <- of(paste(a, e, "s2a", sep = "@"))
  def <- kub22_bind(lapply(seq_len(nrow(u)), function(i) kub22_default_of(study, as.list(u[i, ]), libs)))

  tables <- list(); rows <- character(0); libmap <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  plan <- kub22_main_plan()
  again <- u[u$again == "yes", , drop = FALSE]
  for (i in seq_len(nrow(plan))) {
    arm <- plan$arm[i]; engine <- plan$engine[i]
    z <- switch(plan$scope[i], all = u, again = again, draws50 = u[u$draws50 == "yes", , drop = FALSE])
    if (nrow(z)) put(sprintf("tasks_ua_s2a2_fc_%s_%s", arm, engine), kub22_fc_rows(z, arm, engine))
    put(sprintf("tasks_ua_s2a2_timing_fc_%s_%s", arm, engine), kub22_fc_rows(again, arm, engine))
  }
  # the fit bundles at the default rate, one table per fit and karst library
  k <- def[def$role == "fit_K0", ]
  k <- k[match(u$dataset_id, k$dataset_id), ]
  have <- k$state == "stored"
  b <- u
  b$k_root <- k$root; b$k_id <- k$id; b$k_sha <- k$sha256; b$fit_root <- k$fit_root; b$fit_id <- k$fit_id; b$fit_sha <- k$fit_sha; b$lib <- k$lib
  b <- b[have, , drop = FALSE]
  used <- sort(unique(b$lib), method = "radix")
  for (fit in names(KUA22$fit_args)) for (j in seq_along(used)) for (batch in c("", "timing_")) {
    z <- b[b$lib == used[j] & (batch == "" | b$again == "yes"), , drop = FALSE]
    if (!nrow(z)) next
    name <- sprintf("tasks_ua_s2a2_%sbundle_%s_lib%d", batch, fit, j)
    put(name, kub22_task_rows(z, "bundle", vapply(z$dataset_id, kua22_bundle_row_id, "", fit = fit, USE.NAMES = FALSE), KUB22_BUNDLE_COLS, list(ua_fit = fit)))
    libmap[[paste0(name, ".tsv")]] <- used[j]
  }
  members <- vapply(seq_len(nrow(u)), function(i) kub22_members_string(kub22_main_members(u$t_done[i] == "yes", u$draws50[i] == "yes")), "")
  un <- kub22_units_rows(u, "main", members)
  put("tasks_ua_s2a2_units", un)
  tables$ua_s2a2_reuse <- reuse
  tables$ua_s2a2_default_stored <- def
  tables$ua_s2a2_selection <- sel$table
  lines <- rbind(kub22_line("pilot", s1$pilot, s1$pilot_sha), kub22_line("s2a_manifest", s1$manifest, s1$manifest_sha), kub22_line("s2a_score_manifest", s1$score_manifest, s1$score_manifest_sha),
                 kub22_line("det_lib", s1$det_lib), kub22_line("datasets", n_datasets),
                 if (length(libmap)) kub22_line(rep("lib", length(libmap)), names(libmap), libmap))
  kub22_write_tables(study, root, "main", tables, rows, lines)
  cat("## data sets by set, coupled\n"); print(table(factor(u$pilot_set), u$coupled))
  cat(sprintf("data sets without a completed true-landscape forecast (no T arm, no unit counted): %d\n", sum(u$t_done == "no")))
  cat(sprintf("50-draw data sets: %d; data sets made again (10.6 b): %d\n", sum(u$draws50 == "yes"), sum(u$again == "yes")))
  short <- sel$table[sel$table$taken < sel$table$wanted, ]
  if (nrow(short)) { cat("shortfall of the selections:\n"); print(short, row.names = FALSE) }
  cat("## stored and missing at the default rate (role, state)\n"); print(table(def$role, def$state))
  cat("## files used again, checked (10.6 a):", nrow(reuse), "\n")
  cat(sprintf("written: %d tables in %s\n", length(tables), file.path(root, "tables")))
  invisible(TRUE)
}
# The units table of a mode: one row per data set, one data set per task.
kub22_units_rows <- function(u, mode, members, extra = character(0)) {
  cols <- c(KUB22_DS_COLS, "ua_group", "data_root", "k_root", "k_id", "k_sha", "pilot_set", "timing", "main_set", "group", "level", "event", "seeds", "n_root", "n_id", "n_sha", "t_root", "t_id",
            "t_sha", "t_done", "target_root", "truth_root", "coupled", "draws50", "again", extra)
  head <- data.frame(task = seq_len(nrow(u)), row_id = kub22_units_row_id(u$dataset_id), kind = "units", purpose = KUB22$purpose_units, unit_mode = mode, members = members, stringsAsFactors = FALSE)
  out <- cbind(head, u[, cols, drop = FALSE]); rownames(out) <- NULL
  out
}

# ---- the later modes ----------------------------------------------------------------------------------------------------------------------------

# The main tables again, for a later mode: the units table with the sha256 columns, the reuse table, the default state.
kub22_main_read <- function(root) {
  m <- kub22_manifest(root, "main")
  u <- kub22_table(root, "tasks_ua_s2a2_units.tsv")
  reuse <- kl2g_read_plain(file.path(root, "tables", "ua_s2a2_reuse.tsv"))
  of <- function(role) vapply(u$dataset_id, function(d) kub22_reused_sha(reuse, d, role), "", USE.NAMES = FALSE)
  u$bundle_sha <- of("bundle"); u$draws_sha <- of("draws")
  for (a in KUB22$bases) for (e in c("abm5", "det")) u[[paste0("o_", e, "_", a)]] <- of(paste(a, e, "s2a", sep = "@"))
  list(man = m, units = u, reuse = reuse, default = kl2g_read_plain(file.path(root, "tables", "ua_s2a2_default_stored.tsv")))
}
# A table that the scorer wrote: of this root's score folder, unchanged since its manifest.
kub22_score_table <- function(study, root, score_dir, name) {
  score_dir <- sub("/+$", "", kl2g_abs(score_dir, study))
  if (!identical(dirname(score_dir), root) || !grepl("^score_[a-z0-9]+$", basename(score_dir))) kua2_defect("refused: --score must be a score folder of --root")
  mf <- file.path(score_dir, "ua_manifest.tsv")
  kua2_need(c(`manifest of the scoring` = mf))
  m <- kl2g_read_plain(mf)
  f <- file.path(score_dir, paste0(name, ".tsv"))
  k <- which(m$role == "output" & m$file == basename(f))
  if (length(k) != 1L || !identical(kn_run2_sha256(f), m$sha256[k])) kua2_defect(paste("a table of the scoring differs from its manifest:", name))
  list(x = kl2g_read_plain(f), sha = m$sha256[k], file = f)
}

# M4: the configurations are fixed: every state of ua_config is final, or the gate file names every branch with the arm of column C. Returns the manifest line of the gate (NULL without one).
kub22_config_check <- function(study, cfg, gate) {
  open <- cfg[!(as.character(cfg$state) %in% KUB22$final_states), , drop = FALSE]
  if (is.null(gate)) {
    if (nrow(open)) kua2_defect(paste0("refused: C1 and C2 are not fixed (", paste(sprintf("branch %s: %s", open$branch, open$state), collapse = "; "), "); give --config-gate FILE with Tao's decision"))
    return(NULL)
  }
  f <- kl2g_abs(gate, study)
  if (!file.exists(f) || dir.exists(f)) kua2_defect(paste("refused: the configuration gate is missing:", gate))
  l <- readLines(f, warn = FALSE)
  if (!length(l) || !startsWith(l[1L], "PASS")) kua2_defect(paste("refused: the configuration gate does not start with PASS:", gate))
  hit <- unlist(regmatches(l, gregexpr("(?<![A-Za-z0-9])branch [0-9]+ [A-Za-z0-9.+-]+", l, perl = TRUE)))
  named <- data.frame(branch = sub("^branch ([0-9]+) .*", "\\1", hit), arm = sub("[.]+$", "", sub("^branch [0-9]+ ", "", hit)), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(cfg))) {
    a <- unique(named$arm[named$branch == as.character(cfg$branch[i])])
    if (!identical(a, as.character(cfg$C[i])))
      kua2_defect(sprintf("refused: the configuration gate does not name branch %s %s and no other arm for that branch (it names: %s)", cfg$branch[i], cfg$C[i], if (length(a)) paste(a, collapse = ", ") else "nothing"))
  }
  kub22_line("config_gate", f, kn_run2_sha256(f))
}

# Spec 9: C1 and C2 at the default rate, on the default fit (guardrail) and on the balance_level = "free" fit (beside); K0 and N on the propagator only if a C holds draws.
kub22_make_default <- function(study, root, score_dir, config_gate = NULL) {
  M <- kub22_main_read(root)
  cfg <- kub22_score_table(study, root, score_dir, "ua_config")
  gate_line <- kub22_config_check(study, cfg$x, config_gate)
  C <- unique(as.character(cfg$x$C))
  if (!length(C) || anyNA(match(C, kua22_arms$arm))) kua2_defect("the scoring names no configuration of an arm")
  draws <- vapply(C, function(a) !is.na(kua22_arm(a)$draws), NA)
  u <- M$units
  def <- M$default
  get <- function(role, col) { y <- def[def$role == role, ]; y[[col]][match(u$dataset_id, y$dataset_id)] }
  u$def_k_root <- get("fit_K0", "root"); u$def_k_id <- get("fit_K0", "id"); u$def_k_sha <- get("fit_K0", "sha256")
  u$def_n_root <- get("N", "root"); u$def_n_id <- get("N", "id"); u$def_n_sha <- get("N", "sha256")
  u$def_t_root <- get("T", "root"); u$def_t_id <- get("T", "id"); u$def_t_sha <- get("T", "sha256")
  t_stored <- get("T", "state") %in% "stored"
  use <- get("fit_K0", "state") %in% "stored" & get("N", "state") %in% "stored"
  v <- u[use, , drop = FALSE]
  if (!nrow(v)) kua2_defect("no data set has a stored default-rate K0 and N record")
  w <- v
  w$k_root <- v$def_k_root; w$k_id <- v$def_k_id; w$k_sha <- v$def_k_sha; w$n_root <- v$def_n_root; w$n_id <- v$def_n_id; w$n_sha <- v$def_n_sha
  tables <- list(); rows <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  engine_of <- ifelse(draws, "det", "abm5")
  for (i in seq_along(C)) for (fit in c("default", "balance_free")) put(sprintf("tasks_ua_s2a2_dfc_%s_%s_%s", fit, C[i], engine_of[i]), kub22_fc_rows(w, C[i], engine_of[i], fit))
  if (any(draws)) for (a in c("K0", "N")) put(sprintf("tasks_ua_s2a2_dfc_default_%s_det", a), kub22_fc_rows(w, a, "det", "default"))
  members <- vapply(seq_len(nrow(v)), function(i) {
    m <- list(kub22_member("K0", "abm5", "default", "earlier"), kub22_member("N", "abm5", "default", "earlier"))
    if (t_stored[use][i]) m <- c(m, list(kub22_member("T", "abm5", "default", "earlier")))
    for (j in seq_along(C)) for (fit in c("default", "balance_free")) m <- c(m, list(kub22_member(C[j], engine_of[j], fit, "new")))
    if (any(draws)) m <- c(m, list(kub22_member("K0", "det", "default", "new"), kub22_member("N", "det", "default", "new")))
    kub22_members_string(do.call(rbind, m))
  }, "")
  put("tasks_ua_s2a2_units_default", kub22_units_rows(v, "default", members, KUB22_DEF_COLS))
  lines <- rbind(kub22_line("score", cfg$file, cfg$sha), kub22_line("det_lib", kub22_man_value(M$man, "det_lib")), kub22_line("left_out", sum(!use)), gate_line)
  kub22_write_tables(study, root, "default", tables, rows, lines)
  cat(sprintf("default rate: %d data sets; %d left out (no stored default-rate K0 or N record); configurations %s\n", nrow(v), sum(!use), paste(C, collapse = ", ")))
  invisible(TRUE)
}

# Step 2A.12t: the arm of a branch whose 50-draw line failed, with all 50 draws on all data sets.
kub22_make_draws50 <- function(study, root, score_dir) {
  M <- kub22_main_read(root)
  tr <- kub22_score_table(study, root, score_dir, "ua_trigger")
  y <- tr$x[tr$x$line50 %in% "fails", , drop = FALSE]
  if (!nrow(y)) kua2_defect("refused: the 50-draw line failed in no branch")
  u <- M$units
  tables <- list(); rows <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  arms50 <- paste0(y$draws_arm, "50")
  for (i in seq_len(nrow(y))) put(sprintf("tasks_ua_s2a2_fc50_%s_det", arms50[i]), kub22_fc_rows(u, arms50[i], "det"))
  members <- vapply(seq_len(nrow(u)), function(i) {
    refs <- if (u$t_done[i] == "yes") KUB22$refs else c("K0", "N")
    m <- lapply(refs, function(a) kub22_member(a, "det", "true", "s2a"))
    for (j in seq_len(nrow(y))) {
      x <- y$X_star[j]
      m <- c(m, list(kub22_member(x, "det", "true", if (x %in% KUB22$bases) "s2a" else "new"), kub22_member(y$draws_arm[j], "det"), kub22_member(arms50[j], "det")))
    }
    m <- do.call(rbind, m)
    kub22_members_string(m[!duplicated(m[, 1:3]), ])
  }, "")
  put("tasks_ua_s2a2_units_draws50", kub22_units_rows(u, "draws50", members))
  lines <- rbind(kub22_line("score", tr$file, tr$sha), kub22_line("det_lib", kub22_man_value(M$man, "det_lib")))
  kub22_write_tables(study, root, "draws50", tables, rows, lines)
  cat("50 draws on all data sets:", paste(arms50, collapse = ", "), "\n")
  invisible(TRUE)
}

# Step 2A.14, after a trigger and Tao's yes: 20 runs (50 where the 50-draw line failed). The stored 20-run records of K0 and K0m of the 40 timing data sets of 2A-1 are used again.
kub22_make_runs20 <- function(study, root, score_dir) {
  if (!kua22_runs20_ok(study)) kua2_defect(sprintf("refused: the 20-run part is not released (%s is absent or does not start with PASS)", KUA22$gate_runs20))
  M <- kub22_main_read(root)
  tr <- kub22_score_table(study, root, score_dir, "ua_trigger")
  unread <- tr$x$branch[tr$x$line50 %in% "fails"]
  if (length(unread) && basename(dirname(tr$file)) != "score_draws50")
    kua2_defect(sprintf("refused: the 50-draw line of branch %s fails and has not been read on 50 draws; give the scoring of the set draws50 (--score ROOT/score_draws50)", paste(unread, collapse = ", ")))
  y <- tr$x[tr$x$trigger %in% "yes", , drop = FALSE]
  if (!nrow(y)) kua2_defect("refused: no branch has a trigger")
  y$engine <- ifelse(y$line50 %in% "fails", "abm50", "abm20")
  plan <- list()
  add <- function(arm, engine) plan[[length(plan) + 1L]] <<- data.frame(arm = arm, engine = engine, stringsAsFactors = FALSE)
  for (j in seq_len(nrow(y))) {
    e <- y$engine[j]
    for (a in KUB22$refs) add(a, e)
    add(y$X_star[j], e)
    add(if (e == "abm50") paste0(y$draws_arm[j], "50") else y$draws_arm[j], e)
    if (y$X_star[j] != y$base[j]) add(y$base[j], e)
  }
  plan <- unique(do.call(rbind, plan))
  u <- M$units
  stored <- function(arm, engine) arm %in% c("K0", "K0m") & engine == "abm20"
  tables <- list(); rows <- character(0)
  put <- function(name, x) { tables[[name]] <<- x; rows[[name]] <<- as.character(nrow(x)) }
  for (i in seq_len(nrow(plan))) {
    arm <- plan$arm[i]; engine <- plan$engine[i]
    z <- if (arm == "T") u[u$t_done == "yes", , drop = FALSE] else u
    if (stored(arm, engine)) z <- z[z$timing != "yes", , drop = FALSE]
    put(sprintf("tasks_ua_s2a2_r20_%s_%s", arm, engine), kub22_fc_rows(z, arm, engine))
  }
  members <- vapply(seq_len(nrow(u)), function(i) {
    m <- lapply(seq_len(nrow(plan)), function(j) {
      arm <- plan$arm[j]; engine <- plan$engine[j]
      if (arm == "T" && u$t_done[i] != "yes") return(NULL)
      kub22_member(arm, engine, "true", if (stored(arm, engine) && u$timing[i] == "yes") "s2a" else "new")
    })
    kub22_members_string(do.call(rbind, m))
  }, "")
  put("tasks_ua_s2a2_units_runs20", kub22_units_rows(u, "runs20", members))
  lines <- rbind(kub22_line("score", tr$file, tr$sha), kub22_line("det_lib", kub22_man_value(M$man, "det_lib")))
  kub22_write_tables(study, root, "runs20", tables, rows, lines)
  cat("20-run part:", paste(plan$arm, plan$engine, sep = "@", collapse = ", "), "\n")
  invisible(TRUE)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_2a2_tables_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"))
  kub22_load(KN_STUDY, "tables")
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[[1L]] else ""
  if (!(mode %in% c("main", "default-fc", "draws50", "runs20"))) stop("usage: kn_ua_2a2_tables_Ver2.R main|default-fc|draws50|runs20 --root ROOT [--score DIR] [--config-gate FILE]", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  opt <- function(k) { i <- match(k, args); if (is.na(i) || i == length(args)) stop("missing option ", k, call. = FALSE); args[[i + 1L]] }
  r <- tryCatch({
    root <- kub22_root(KN_STUDY, opt("--root"))
    libs <- if (mode == "main") kub22_libs(KN_STUDY)                      # before the path guard: a library of the image lies outside the study
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()                                                # the split guard is on before the first record is read
    switch(mode, main = kub22_make_main(KN_STUDY, root, libs), `default-fc` = kub22_make_default(KN_STUDY, root, opt("--score"), if ("--config-gate" %in% args) opt("--config-gate") else NULL),
           draws50 = kub22_make_draws50(KN_STUDY, root, opt("--score")), runs20 = kub22_make_runs20(KN_STUDY, root, opt("--score")))
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_2a2_tables_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
