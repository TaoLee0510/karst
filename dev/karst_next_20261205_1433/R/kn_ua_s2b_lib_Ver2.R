# kn_ua_s2b_lib_Ver2.R -- made from R/kn_ua_s2b_lib.R (sha256 a9315285e239aa58b94aa3e9d24fe78384b6f771b7bf8875d27d488b4d44a4b4) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: new code list; M-4 (old note under pilot names); S-4 constants; S-5 code list of the tables compared; S-11 check of the stored start.
# kn_ua_s2b_lib_Ver2.R -- shared setup of line UA, stage 2B (design/D_UA_STAGE2B_r3.md, sha256 aa1c42a3; where silent D_UA_STAGE2A2_r4.md, then D_UA_STAGE2A_r3.md). A new file: constants, the hash-checked
# sourcing of the frozen files of stage 2A-2, the replacements of spec 8.2, the label root, the gate. It defines only; a script sources it after R/kn_boot_guard.R and digest, then calls kua2b_load().

KUB2B <- list(
  spec_file = "design/D_UA_STAGE2B_r3.md", spec_sha256 = "aa1c42a36090a7df00e9ab5226bb1d79c719ccb7c8bc1997046c08b93e65ddf3",
  list = "results_local/ua/code/code_set_ua_s2b_Ver2.txt",                                      # the code list of this stage, .sha256 beside it
  frozen_list_sha256 = "46836968bc6af3aeadbf3afc00d4b8a29d9a0f4b709e905d652a2e705e828eec",   # code_set_ua_2a2_AB_Ver2.txt
  gate = "log/gate_ua_s2b_open.txt", started = "log/ua_s2b_scoring_started.txt",
  label_re = "^ua_s2b_[0-9]{8}$", test_label = "ua_s2b_20260101",
  s2a2_label = "ua_s2a2_20261226", n_pilot = 338L, n_controls = 50L,                                          # test mode: the one folder of 2A-2 and the rows of its units table
  s2a_tables = "R/kn_ua_s2a_tables_Ver2.R",                                                  # kub_fit_facts(), checked against the code list of 2A-1
  inventory = "results_hpc/ua/ua_s0_20261225/inventory/ua_inventory_datasets.tsv", split_bases = "design/tables/ua_split_bases.tsv",
  set_of = c(pool3 = "held_own_pool3", stageC_old = "held_cpl_old15", `bg-G` = "all_bg-G", `bg-MG` = "all_bg-MG"),
  main_sets = c("held_own_pool3", "held_cpl_old15"), bg_sets = c("all_bg-G", "all_bg-MG"),
  C = c("K0m", "F1b-m"), arms = c("K0", "N", "T", "K0m", "F1b-m"), alfak = c("Am", "Ad"),
  # spec part 2: data sets with a default forecast, data sets left out, bases; the two halves of the controls
  counts = list(eligible = c(held_own_pool3 = 635L, held_cpl_old15 = 843L, `all_bg-G` = 82L, `all_bg-MG` = 126L),
                left = c(held_own_pool3 = 119L, held_cpl_old15 = 237L, `all_bg-G` = 31L, `all_bg-MG` = 7L),
                bases = c(held_own_pool3 = 11L, held_cpl_old15 = 9L, `all_bg-G` = 9L, `all_bg-MG` = 12L),
                halves = c(`all_bg-G:heldout` = 36L, `all_bg-G:pilot` = 46L, `all_bg-MG:heldout` = 64L, `all_bg-MG:pilot` = 62L))
)

kua2b_stop <- function(msg) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))
kua2b_sha <- function(f) digest::digest(file = f, algo = "sha256")

# The code list of this stage: it has the sha256 of its sidecar and every file of it has the listed one. Returns the sha256 of the list.
kua2b_code_check <- function(study) {
  lf <- file.path(study, KUB2B$list); sf <- sub("\\.txt$", ".sha256", lf)
  if (!file.exists(lf) || !file.exists(sf)) kua2b_stop("refused: the code list of stage 2B or its sha256 file is missing")
  sha <- kua2b_sha(lf)
  if (!identical(substr(readLines(sf, n = 1L, warn = FALSE), 1L, 64L), sha)) kua2b_stop("refused: the code list of stage 2B differs from its sha256 file")
  l <- readLines(lf, warn = FALSE)
  for (i in seq_along(l)) {
    f <- file.path(study, sub("^[0-9a-f]{64} +", "", l[i]))
    if (!file.exists(f) || !identical(kua2b_sha(f), substr(l[i], 1L, 64L))) kua2b_stop(paste("refused: a file differs from the code list of stage 2B:", sub("^[0-9a-f]{64} +", "", l[i])))
  }
  sha
}

# The frozen files of stage 2A-2 (hash checked against their own lists), then the replacements.
kua2b_load <- function(study) {
  g <- globalenv()
  assign("KN_STUDY_2B", study, g)
  b <- "R/kn_ua_2a2_b_lib_Ver2.R"
  lf <- file.path(study, "results_local/ua/code/code_set_ua_2a2_AB_Ver2.txt")
  if (!identical(kua2b_sha(lf), KUB2B$frozen_list_sha256)) kua2b_stop("refused: the code list of stage 2A-2 differs from its frozen sha256")
  l <- readLines(lf, warn = FALSE)
  if (!identical(kua2b_sha(file.path(study, b)), substr(l[sub("^[0-9a-f]{64} +", "", l) == b], 1L, 64L))) kua2b_stop("refused: the library of stage 2A-2 differs from its code list")
  sys.source(file.path(study, b), g)
  kub22_load(study, "units")
  for (s in c("tables", "score")) kub22_check_list(study, kub22_code_files(study, s))
  for (f in c(KUB22$own$tables, KUB22$own$units, "R/kn_ua_2a2_score_Ver2.R")) sys.source(file.path(study, f), g)
  kus_check_gap(study, KUB2B$s2a_tables, KUA22$pinned_list, KUA22$pinned_list_sha256)
  kua2b_s2a <- new.env(parent = g)
  sys.source(file.path(study, KUB2B$s2a_tables), kua2b_s2a)
  assign("kua2b_s2a", kua2b_s2a, g)
  kua2b_replace()
  invisible(TRUE)
}

# ---- the replacements (spec 8.2; each is listed with its reason in log/UA_2B.1.md) --------------------------------------------------------------

# Every string constant "UA|2A..." or "UA|2A2..." of a function body becomes "UA|2B..."; nothing else changes.
kua2b_lit <- function(e) {
  if (is.character(e) && length(e) == 1L && startsWith(e, "UA|2A")) return(sub("^UA\\|2A2?(?=\\||$)", "UA|2B", e, perl = TRUE))
  if (is.call(e)) for (i in seq_along(e)) { if (is.symbol(e[[i]]) && !nzchar(as.character(e[[i]]))) next; if (!is.null(e[[i]])) e[[i]] <- kua2b_lit(e[[i]]) }
  e
}
kua2b_reword <- function(f) { body(f) <- kua2b_lit(body(f)); f }

# The key word, is_old (stored distances) and the set names. keys "2B" (every run) or "old" (check A2 only, refused in main mode); sets "2B" or "pilot" (checks A2 and A5).
kua2b_keys <- function(keys = "2B", run_mode = "test") {
  g <- globalenv()
  if (!exists("kua2b_orig", g)) assign("kua2b_orig", mget(c("kub22_key", "kub22_new_key", "kub22_is_old", "kub22_d_i", "kub22_tables_of", "kub22_readings", "kub22_kh_table"), envir = g), g)
  orig <- get("kua2b_orig", g)
  if (keys == "old") {
    if (run_mode == "main") kua2b_stop("refused: the old key words are for check A2 only, never in main mode")
    for (n in names(orig)) assign(n, orig[[n]], g)
  } else if (keys == "2B") {
    word <- function(set, engine, a, b = NULL) paste("UA|2B", set, engine, if (is.null(b)) a else paste0(a, "-", b), sep = "|")
    assign("kub22_key", word, g); assign("kub22_new_key", word, g)
    assign("kub22_is_old", function(engine, a, b = NULL) FALSE, g)
    for (n in c("kub22_d_i", "kub22_tables_of", "kub22_readings", "kub22_kh_table")) assign(n, kua2b_reword(orig[[n]]), g)
  } else kua2b_stop(paste("unknown keys:", keys))
  invisible(TRUE)
}
kua2b_sets <- function(which = "2B") {
  g <- globalenv(); k <- get("KUB22", g)
  s <- if (which == "2B") list(main = KUB2B$main_sets, bg = KUB2B$bg_sets) else list(main = c("pilot_own_pool3", "pilot_cpl_old15"), bg = c("pilot_bg-G", "pilot_bg-MG"))
  if (!exists("kua2b_note52", g)) assign("kua2b_note52", k$note52, g)          # the note of 2A-2 stands under the pilot names, where its tables are compared
  k$main_sets <- s$main; k$bg_sets <- s$bg; k$sets <- c(s$main, s$bg); k$note52 <- if (which == "2B") "the signal rule of part 4.2" else get("kua2b_note52", g)
  assign("KUB22", k, g)
  invisible(TRUE)
}
kua2b_replace <- function() {
  g <- globalenv()
  k <- get("KUA2", g); k$label_re <- KUB2B$label_re; assign("KUA2", k, g)
  k <- get("KUA22", g); k$label_re <- KUB2B$label_re; assign("KUA22", k, g)
  assign("kua22_is_remake", function(arm, engine, fit) FALSE, g)
  # the unit step's context: the reuse table in memory, with the stored truth of line L2d in the place of the unit record of 2A-1 (kua2b_reuse(), set by the driver in kua2b_row)
  assign("kub22_units_ctx", function(study, root, tag, mode, land_cells = NULL, rules = km_rules)
    list(study = study, root = root, in_root = root, tag = tag, reuse = kua2b_reuse(study, root, kua2b_row), land_cells = land_cells, rules = rules, manifest = kub22_manifest(root, "main"),
         manifest_sha = kn_run2_sha256(kub22_manifest_file(root, "main")), code_hash = kub22_code_hash(study, "units"), fc_hash = kub22_fc_hash(study), fit_hash = kub22_fit_hash(study)), g)
  # spec 8.7: a data set with one karyotype must keep its name; for two or more rows the result is that of the frozen function
  for (n in c("kl2g_parent", "kua_parent")) assign(n, kua2b_parent, g)
  kua2b_keys("2B"); kua2b_sets("2B")
}
kua2b_parent <- function(counts) if (is.null(counts)) NULL else { m <- counts[, ncol(counts), drop = FALSE]; x <- stats::setNames(m[, 1L], rownames(m)); x[x > 0] }

# ---- roots, gate, refusals ------------------------------------------------------------------------------------------------------------------------

# The only label folder of a run: <study>/results_hpc/ua/ua_s2b_<date>; read root and write root.
kua2b_root <- function(study, root) {
  root <- kua22_out_root(study, kl2g_abs(root, study))
  k <- get("KUA22", globalenv()); k$read_label <- basename(root); assign("KUA22", k, globalenv())
  root
}
# Every program after the table step starts here: the code list, then the test label or the opening gate (PASS, the spec, the code list, this label and no other). Returns "test" or "main".
kua2b_start <- function(study, root) {
  list_sha <- kua2b_code_check(study)
  kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))      # before any table of data sets is read
  if (!identical(kua2b_sha(file.path(study, KUB2B$spec_file)), KUB2B$spec_sha256)) kua2b_stop("refused: the spec differs from its frozen sha256")
  label <- basename(root)
  if (identical(label, KUB2B$test_label)) return("test")
  f <- file.path(study, KUB2B$gate)
  if (!file.exists(f)) kua2b_stop("refused: the opening gate log/gate_ua_s2b_open.txt is missing")
  l <- readLines(f, warn = FALSE)
  if (!length(l) || !startsWith(l[1L], "PASS")) kua2b_stop("refused: the opening gate does not start with PASS")
  for (h in c(KUB2B$spec_sha256, list_sha)) if (!any(grepl(h, l, fixed = TRUE))) kua2b_stop("refused: the opening gate does not hold the sha256 of the spec and of the code list")
  named <- unique(unlist(regmatches(l, gregexpr("ua_s2b_[0-9]{8}", l))))
  if (!identical(named, label)) kua2b_stop(sprintf("refused: the opening gate does not name the label %s and no other (it names: %s)", label, paste(named, collapse = ", ")))
  "main"
}
# Nothing under a label of 2A-1 or 2A-2 is read or written by these programs.
kua2b_no_old <- function(x) {
  x <- as.character(unlist(x, use.names = FALSE))
  if (any(grepl("results_hpc/ua/ua_s2a2?_[0-9]", x))) kua2b_stop("refused: a path under a label of stage 2A-1 or 2A-2")
  invisible(TRUE)
}
# Test mode: only the data sets of the tables of 2A-2; asked before any file of one of them is opened.
kua2b_refuse_ids <- function(ids, allowed) {
  bad <- setdiff(ids, allowed)
  if (length(bad)) kua2b_stop(sprintf("refused in test mode, no file opened: %d data set(s) are not pilot data sets (first: %s)", length(bad), bad[1L]))
  invisible(TRUE)
}

# The mode of the tables of a label (test or main) and the data sets they name.
kua2b_allowed <- function(root) {
  m <- kub22_manifest(root, "main")
  if (!identical(as.character(kub22_man_value(m, "ua_s2b_code_list", "sha256")), kua2b_code_check(get("KN_STUDY_2B", globalenv()))))
    kua2b_stop("refused: the tables of this label were made with another code list than the present one")
  list(mode = kub22_man_value(m, "ua_s2b_mode"), ids = kl2g_read_plain(file.path(root, "tables", "ua_s2b_allowed.tsv"))$dataset_id)
}

# ---- the unit step's inputs -----------------------------------------------------------------------------------------------------------------------

# The truth validity of a data set, from its stored unit record of line L2d, as 2A-1 took it. NULL where the record has no such column (the scorer then takes the pinned cells file).
kua2b_truth_valid <- function(members) {
  if (!("truth_valid" %in% names(members))) return(NULL)
  k0 <- members[members$member == "K0", ]
  stats::setNames(as.logical(k0$truth_valid), as.character(k0$horizon))
}
# The stored start of a data set (target$parent) must have names and be the start taken from its counts, names and numbers. Without names the unit step would give distance 0 and no error.
kua2b_check_start <- function(target, counts, d) {
  p <- target$parent; q <- kua2b_parent(counts)
  if (is.null(names(p)) || length(p) != length(q) || !setequal(names(p), names(q)) || !isTRUE(all(as.numeric(p[names(q)]) == as.numeric(q))))
    kua2b_stop(paste("STOP: the stored start has no names or is not the start of the counts:", d))
  invisible(TRUE)
}
# The reuse table that the frozen unit step asks for, for one data set: the true-rate bundle of this label, the target, the truth object, and a small record with truth_valid.
kua2b_reuse <- function(study, root, row) {
  d <- row$dataset_id; rate <- row$rate_id
  s <- kus_stored_unit(study, row$unit_label, rate, row$unit_row_id, row$unit_sha)
  if (!identical(as.character(s$record$dataset_id), as.character(d))) kua2b_stop("a stored unit record holds another data set")
  tg <- kus_read_target(study, row$target_root, rate, d)
  if (!is.null(tg$target)) kua2b_check_start(tg$target, kl2g_read_counts(row$data_root, study, row$generator, d)$counts, d)
  f <- file.path(root, "stored_truth", rate, paste0(d, ".rds"))
  if (!file.exists(f)) {
    kua2_assert_out(f, root)
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    kn_run2_atomic_rds(list(truth_valid = kua2b_truth_valid(s$arm$members)), f)
  }
  bundle <- kub22_done_sha(kua2_bundle_file(root, rate, d))
  data.frame(dataset_id = d, role = c("bundle", "target", "truth", "unit_2a1"), file = c("-", "-", "-", kub22_rel(f, study)),
             sha256 = c(bundle, row$target_sha, row$truth_sha, kn_run2_sha256(f)), stringsAsFactors = FALSE)
}

# The first 2 lines of every script: find the study, boot guard, digest, this library.
