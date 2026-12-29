# Ver4 of R/kn_ua_m2_lib_Ver3.R (sha256 31513fe0c5db59a0b38fdb5a9548655f27854aa235f20389f27d78d93f2724cf): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# kn_ua_m2_lib_Ver4.R -- line UA, module M2 (design/D_UA_M2_RUN_r4.md, sha256 43ff53bf): the trend form that treats gain and loss apart (G3 = form U3 of line L2d) read through route 2 and on the map.
# A new file of UA_M2.3D. It holds constants, the hash-checked sourcing of the frozen files, the replacements and the unit-step wrappers. It defines functions only.
# The frozen code computes; where a frozen function needed another name, word or list, it is replaced here and listed in log/UA_M2.3_code.md.
#
# A script sources it after R/kn_boot_guard.R and digest, then calls kum_load(study).

KUM <- list(
  version = "UA module M2 Ver4 (design/D_UA_M2_RUN_r4.md 43ff53bf)",
  spec_file = "design/D_UA_M2_RUN_r4.md",
  spec_sha256 = "43ff53bf08a63a4d3db0b5a2a3f51ab052b4e463a4d312c02af585e24d85be6d",
  list = "results_local/ua/code/code_set_ua_m2_Ver4.txt",
  list_2b = "results_local/ua/code/code_set_ua_s2b_Ver2.txt",
  list_2b_sha256 = "7218b99fc1178dfe39a97e82a0fa80e65e0a09a1de75777b01eff49afc831bff",
  spec_gate = "log/gate_ua_m2_spec.txt", gate = "log/gate_ua_m2_open_Ver2.txt", started = "log/ua_m2_scoring_started.txt",
  label_re = "^ua_s3m2_[0-9]{8}$", test_label = "ua_s3m2_20260102",
  # frozen files that are not in the 2B code list: pinned here
  pins = c(`R/kn_l2d_lib_Ver3.R` = "0308946d1523654055c8861f0c66e5b41720e847d3bea52f53f339af6fc36ebd",
           `R/kn_ua_axis1_lib.R` = "442ad62961db70117557bb30edc42420b79e059a5e1fd3422d5e85440fa28526",
           `R/kn_ua_axis1_pkg.R` = "1803ebfd81d41951127daa6dbe6c5a83cda5cc15098f1fe0d4697d79b141ad40",
           `R/kn_l2d_s6_score_Ver2.R` = "f1a666757bb434d8afca5f149507e17eb912f0840e070365dfd933c4551260c6"),
  arm = "G3", fc_arm = "F1b-m", form = "L2d-U3",
  main_sets = c("own_pool3", "cpl_old15"), bg_sets = c("bg-G", "bg-MG"), sets = c("own_pool3", "cpl_old15", "bg-G", "bg-MG"),
  set_of = c(pool3 = "own_pool3", stageC_old = "cpl_old15", `bg-G` = "bg-G", `bg-MG` = "bg-MG"),
  # spec part 2: data sets and bases of the forecast; bases of own_pool3 at the three own rates, lowest rate first
  counts = c(own_pool3 = 755L, cpl_old15 = 1011L, `bg-G` = 82L, `bg-MG` = 126L),
  bases = c(own_pool3 = 23L, cpl_old15 = 15L, `bg-G` = 9L, `bg-MG` = 12L),
  own_rate_bases = c(8L, 7L, 8L),
  n_2a = 338L, n_2b = 1686L, n_both = 50L,
  map_bases = c(own_pool3 = 23L, cpl_old15 = 15L, `bg-G` = 11L, `bg-MG` = 12L),
  s2a = "ua_s2a_20261225", s2a2 = "ua_s2a2_20261226", s2b = "ua_s2b_20261227", s1 = "ua_s1_20261225",
  g3_roots = c(own = "results_hpc/l2d/l2d_a4own_20261223", cpl = "results_hpc/l2d/l2d_cpl_20261220"),
  g3_lib = "lib_l2d_form3",
  map_chunk = 50L, n_boot = 10000L, max_fail_percent = 5,
  key = "UA|3M2",
  c1_counts = c(own_rate = 2L, cpl_old15 = 4L, `bg-G` = 1L, `bg-MG` = 1L), c1_total = 12L
)

kum_stop <- function(msg) stop(msg, call. = FALSE)
kum_sha <- function(f) digest::digest(file = f, algo = "sha256")
kum_study <- function() get("KN_STUDY_M2", globalenv())

# The sha256 that a code list ("<sha256>  <path>" lines) names for a file.
kum_listed <- function(lines, f) {
  x <- lines[sub("^[0-9a-f]{64} +", "", lines) == f]
  if (length(x) != 1L) kum_stop(paste("refused: the code list does not name the file:", f))
  substr(x, 1L, 64L)
}

# The code list of this module: its sidecar holds its sha256, and every file it names has the sha256 named. Returns the list's sha256.
kum_code_check <- function(study = kum_study()) {
  lf <- file.path(study, KUM$list); side <- sub("\\.txt$", ".sha256", lf)
  if (!file.exists(lf) || !file.exists(side)) kum_stop("refused: the code list of module M2 or its sha256 file is missing")
  sha <- kum_sha(lf)
  if (!identical(substr(readLines(side, warn = FALSE)[1L], 1L, 64L), sha)) kum_stop("refused: the code list of module M2 differs from its sha256 file")
  l <- readLines(lf, warn = FALSE); l <- l[nzchar(l)]
  files <- sub("^[0-9a-f]{64} +", "", l)
  for (i in seq_along(l)) {
    f <- file.path(study, files[i])
    if (!file.exists(f) || !identical(kum_sha(f), substr(l[i], 1L, 64L))) kum_stop(paste("refused: a file differs from the code list:", files[i]))
  }
  sha
}

# Every string constant of a function body that equals a name of `map` is replaced by its value; nothing else changes.
kum_reword <- function(f, map) {
  walk <- function(e) {
    if (is.character(e) && length(e) == 1L && e %in% names(map)) return(unname(map[[e]]))
    if (is.call(e)) for (i in seq_along(e)) { if (is.symbol(e[[i]]) && !nzchar(as.character(e[[i]]))) next; if (!is.null(e[[i]])) e[[i]] <- walk(e[[i]]) }
    e
  }
  body(f) <- walk(body(f))
  f
}

# Sources every frozen file that this module calls, each against its sha256, then makes the replacements. The order is that of a 2B run, then the map files of stage 1 and line L2d.
kum_load <- function(study) {
  g <- globalenv()
  assign("KN_STUDY_M2", study, g)
  lf <- file.path(study, KUM$list_2b)
  if (!identical(kum_sha(lf), KUM$list_2b_sha256)) kum_stop("refused: the code list of stage 2B differs from its frozen sha256")
  l <- readLines(lf, warn = FALSE)
  listed <- function(f) { if (!identical(kum_sha(file.path(study, f)), kum_listed(l, f))) kum_stop(paste("refused: a file differs from the code list of stage 2B:", f)); file.path(study, f) }
  pinned <- function(f) { if (!identical(kum_sha(file.path(study, f)), unname(KUM$pins[[f]]))) kum_stop(paste("refused: a sourced file differs from its pinned sha256:", f)); file.path(study, f) }
  sys.source(listed("R/kn_ua_s2b_lib_Ver2.R"), g)
  kua2b_load(study)
  for (f in c("R/kn_ua_s2b_tables_Ver2.R", "R/kn_ua_s2b_run_Ver2.R", "R/kn_ua_s2b_score_Ver2.R")) sys.source(listed(f), g)
  if (!exists("kus_summary", g)) sys.source(listed("R/kn_ua_s1_lib.R"), g)
  if (!exists("kd4_join_truth_cells", g)) sys.source(listed("R/kn_d4_table_lib.R"), g)
  for (f in c("R/kn_l2d_lib_Ver3.R", "R/kn_ua_axis1_lib.R", "R/kn_ua_axis1_pkg.R")) sys.source(pinned(f), g)
  s6 <- new.env(parent = g)
  sys.source(pinned("R/kn_l2d_s6_score_Ver2.R"), s6)
  assign("KUM_S6", s6, g)
  kum_replace()
  invisible(TRUE)
}

# ---- the replacements (each is listed with its reason in log/UA_M2.3_code.md) ----------------------------------------------------------------------

kum_replace <- function() {
  g <- globalenv()
  for (n in c("KUA2", "KUA22")) { k <- get(n, g); k$label_re <- KUM$label_re; assign(n, k, g) }
  # the arm G3: the computation of F1b-m (all nodes of the bundle, values mean_model), with the bundle of this label
  a <- get("kua22_arms", g)
  if (!(KUM$arm %in% a$arm)) a <- rbind(a, data.frame(arm = KUM$arm, base = KUM$fc_arm, shrink = NA_character_, draws = NA_character_, n_draw = 0L, true_engines = "abm5", stringsAsFactors = FALSE))
  assign("kua22_arms", a, g)
  k <- get("KUB22", g); k$main_sets <- KUM$main_sets; k$bg_sets <- KUM$bg_sets; k$sets <- KUM$sets; assign("KUB22", k, g)
  # key word of every resample of the forecast
  word <- function(set, engine, a, b = NULL) paste("UA|3M2", set, engine, if (is.null(b)) a else paste0(a, "-", b), sep = "|")
  assign("kub22_key", word, g); assign("kub22_new_key", word, g)
  assign("kub22_is_old", function(engine, a, b = NULL) FALSE, g)
  k <- get("KUB2B", g); k$started <- KUM$started; assign("KUB2B", k, g)
  assign("kua2b_started", kum_reword(get("kua2b_started", g), c(score_s2b = "score_m2", score_s2b.partial = "score_m2.partial", score_s2b.partial2 = "score_m2.partial2",
                                                                ua_manifest.tsv = "m2_manifest.tsv")), g)
  # start, allowed data sets, unit step
  assign("kua2b_start", kum_start, g)
  assign("kua2b_allowed", kum_allowed, g)
  assign("KUM_ORIG", list(member_record = get("kub22_member_record", g), planned = get("kub22_planned", g)), g)
  assign("kub22_units_ctx", kum_units_ctx, g)
  assign("kub22_member_record", kum_member_record, g)
  assign("kub22_planned", kum_planned, g)
  # the error of the map (F-a) and the map accuracy of the free settings are not read in this module
  assign("kub22_fa", function(bundle, truth_nodes, rules = km_rules) NULL, g)
  assign("kub22_map_acc", function(B, truth, fit) NULL, g)
  invisible(TRUE)
}

# ---- roots, gate, allowed data sets ------------------------------------------------------------------------------------------------------------------

# Every program after the table step starts here: the code list, then the test label, or the spec gate and the opening gate. Returns "test" or "main".
kum_start <- function(study, root) {
  list_sha <- kum_code_check(study)
  kn_split_guard_start(tables_dir = file.path(study, "design", "tables"))      # before any table of data sets is read
  if (!identical(kum_sha(file.path(study, KUM$spec_file)), KUM$spec_sha256)) kum_stop("refused: the spec differs from its frozen sha256")
  label <- basename(root)
  if (identical(label, KUM$test_label)) return("test")
  read <- function(f, what) {
    p <- file.path(study, f)
    if (!file.exists(p)) kum_stop(sprintf("refused: the %s %s is missing", what, f))
    l <- readLines(p, warn = FALSE)
    if (!length(l) || !any(grepl("\\bPASS\\b", l))) kum_stop(sprintf("refused: the %s does not hold the word PASS", what))
    if (!any(grepl(KUM$spec_sha256, l, fixed = TRUE))) kum_stop(sprintf("refused: the %s does not hold the sha256 of the spec", what))
    l
  }
  read(KUM$spec_gate, "spec gate")
  l <- read(KUM$gate, "opening gate")
  if (!startsWith(l[1L], "PASS")) kum_stop("refused: the opening gate does not start with PASS")
  if (!any(grepl(list_sha, l, fixed = TRUE))) kum_stop("refused: the opening gate does not hold the sha256 of the code list")
  named <- unique(unlist(regmatches(l, gregexpr("ua_s3m2_[0-9]{8}", l))))
  if (!identical(named, label)) kum_stop(sprintf("refused: the opening gate does not name the label %s and no other (it names: %s)", label, paste(named, collapse = ", ")))
  "main"
}
# The mode of the tables of a label and the data sets of the forecast.
kum_allowed <- function(root) {
  m <- kub22_manifest(root, "main")
  if (!identical(as.character(kub22_man_value(m, "ua_m2_code_list", "sha256")), kum_code_check(kum_study())))
    kum_stop("refused: the tables of this label were made with another code list than the present one")
  list(mode = kub22_man_value(m, "ua_m2_mode"), ids = kl2g_read_plain(file.path(root, "tables", "ua_m2_allowed.tsv"))$dataset_id)
}

# ---- the unit step: the stored records of F1b-m are members of source "stored" ----------------------------------------------------------------------

# The code hash of the bundle task of this module (bundles of the default rate are tied to it by the unit step).
kum_run_hash <- function(study) kua2_hash_files(study, unique(c("R/kn_ua_m2_lib_Ver4.R", "R/kn_ua_m2_run_Ver4.R", KUA2_FIT_CODE, kua2_deps("fit"))))

# The stored F1b-m files of the data sets (dataset_id, ua_fit, kind "fc"|"bundle", label, file relative to the study, sha256), as the table step wrote them.
kum_stored_table <- function(root) {
  m <- kub22_manifest(root, "main")
  if (!("ua_m2_stored.tsv" %in% m$file[m$role == "output"])) kum_stop("refused: the manifest names no table of stored records")
  kl2g_read_plain(file.path(root, "tables", "ua_m2_stored.tsv"))
}

kum_units_ctx <- function(study, root, tag, mode, land_cells = NULL, rules = km_rules) {
  row <- get("kua2b_row", globalenv())
  reuse <- kua2b_reuse(study, root, row)
  s <- kum_stored_table(root)
  s <- s[s$dataset_id == row$dataset_id & s$kind == "fc", , drop = FALSE]
  if (nrow(s) != 2L) kum_stop(paste("the table of stored records does not hold both forecasts of", row$dataset_id))
  reuse <- rbind(reuse, data.frame(dataset_id = s$dataset_id, role = paste0("stored_fc+", s$ua_fit), file = s$file, sha256 = s$sha256, stringsAsFactors = FALSE))
  list(study = study, root = root, in_root = root, tag = tag, reuse = reuse, land_cells = land_cells, rules = rules, manifest = kub22_manifest(root, "main"),
       manifest_sha = kn_run2_sha256(kub22_manifest_file(root, "main")), code_hash = kub22_code_hash(study, "units"), fc_hash = kub22_fc_hash(study), fit_hash = kum_run_hash(study))
}

kum_member_record <- function(m, row, ctx, bundle_sha) {
  if (!identical(m$source, "stored")) return(KUM_ORIG$member_record(m, row, ctx, bundle_sha))
  d <- row$dataset_id
  s <- ctx$reuse[ctx$reuse$dataset_id == d & ctx$reuse$role == paste0("stored_fc+", m$fit), , drop = FALSE]
  if (nrow(s) != 1L) kum_stop(paste("the table step names no stored forecast of", d, m$fit))
  x <- kua2_read_done(file.path(ctx$study, s$file))
  if (!identical(x$sha, s$sha256)) kum_stop(paste("a stored forecast differs from the one of the table step:", d))
  r <- x$rec
  if (!identical(as.character(r$dataset_id), as.character(d)) || !identical(r$ua_arm, m$arm) || !identical(r$ua_engine, m$engine) || (!is.null(r$ua_fit) && !identical(r$ua_fit, m$fit)))
    kum_stop(paste("a stored forecast is not the one of its place:", d))
  k <- as.character(r$sources$sha256[r$sources$role == "K0"])
  if (length(k) != 1L || !identical(k, as.character(if (m$fit == "true") row$k_sha else row$def_k_sha))) kum_stop(paste("a stored forecast was made from another K0 record:", d))
  x
}

# As the frozen function for the other sources; the files of the stored members come from the table of stored records.
kum_planned <- function(ctx, units) {
  s <- kum_stored_table(ctx$root)
  s <- s[s$kind == "fc", , drop = FALSE]
  out <- lapply(seq_len(nrow(units)), function(i) {
    u <- units[i, , drop = FALSE]
    m <- kub22_members(u$members)
    old <- m$source != "stored"
    rest <- u; rest$members <- kub22_members_string(m[old, , drop = FALSE])
    a <- if (any(old)) KUM_ORIG$planned(ctx, rest) else NULL
    n <- m[!old, , drop = FALSE]
    b <- if (nrow(n)) data.frame(dataset_id = u$dataset_id, set = u$pilot_set, arm = n$arm, engine = n$engine, fit = n$fit, source = n$source,
                                 file = vapply(seq_len(nrow(n)), function(j) {
                                   f <- s$file[s$dataset_id == u$dataset_id & s$ua_fit == n$fit[j]]
                                   if (length(f) != 1L) kum_stop(paste("the table of stored records does not hold", u$dataset_id, n$fit[j]))
                                   file.path(ctx$study, f)
                                 }, ""), stringsAsFactors = FALSE)
    rbind(a, b)
  })
  x <- do.call(rbind, out); rownames(x) <- NULL
  x
}
