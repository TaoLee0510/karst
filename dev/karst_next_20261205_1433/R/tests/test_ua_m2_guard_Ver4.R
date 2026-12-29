# Ver4 of R/tests/test_ua_m2_guard_Ver3.R (sha256 5c1c58b70ea93dcfc9d4efd3ea3b0f581a21cc869804e73d8ea0a15ba13703db): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# test_ua_m2_guard_Ver4.R -- made from R/tests/test_ua_m2_chain.R (sha256 ebe55a1f88ce9c8487c2e658974850c158185da73e4bea3560afffc8738183fe): fix round UA_M2.5, by UA_M2.3D.
# test_ua_m2_guard_Ver4.R -- line UA, module M2: what stops a run, on the made-up study: a U3 record of another form, data set or map; a stored forecast without its K0 source; a missing U3
# record of the map frame; a swap of the two forms or of the two rates planted in the map step (spec C7). The setup is in kn_ua_m2_test_lib_Ver4.R. No real record is read.
#
#   Rscript R/tests/test_ua_m2_guard_Ver4.R       R_LIBS: a karst library and alfakR with predict_evo. One core. Under a minute.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_m2_test_lib_Ver4.R"))
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))     # this file reads data set ids (the helper has installed the guard; no second wrapper)

# ---- main mode up to the map records ----------------------------------------------------------------------------------------------------------------------------------------
kt_block("main mode: tables, bundles and map records", {
  gate_m2(KUM$spec_gate, c("PASS", KUM$spec_sha256)); gate_m2(KUM$gate, good_m2)
  make_m2(root, "main")
  run_m2(root, "_bundle_"); run_m2(root, "_map_", "u1")
  M <- kum_map_gather(fs, root, "u1")
  kt_ok("the map records of the five data sets are read", nrow(M$meta) == 5L && sum(M$meta$four) == 4L)
})

# ---- the U3 record of a bundle (spec part 1): form, data set, its own map ------------------------------------------------------------------------------------------------------
kt_block("the U3 record of a bundle", {
  n <- tables_of(root, "_bundle_default_G3_")
  hit <- vapply(n, function(x) "e05" %in% kub22_table(root, x)$dataset_id, NA)
  row <- kub22_table(root, n[hit][1L]); row <- row[row$dataset_id == "e05", ]
  g <- readRDS(file.path(fs, row$g_file))
  data_sha <- kn_run2_record_value(kn_run2_read_record(paste0(file.path(fs, row$g_file), ".run.tsv")), "cmp:input_sha256:dataset")
  case <- function(label, change, sha = data_sha) {
    f <- file.path(fs, "tmp_g3", paste0(label, ".rds")); stored_record(f, change(g), sha)
    r <- row; r$g_file <- substring(f, nchar(fs) + 2L); r$g_sha <- kn_run2_sha256(f)
    t <- file.path(fs, "tmp_g3", paste0(label, ".tsv")); kn_run2_write_tsv(r, t)
    quiet(kum_fit_task(fs, root, t, r$task))
  }
  kt_stops("a fit object that is not of the form U3 stops", case("form", function(x) { x$state$fit$trend$form <- "U2"; x }), "not of the form U3")
  kt_stops("a fit object without a form stops", case("noform", function(x) { x$state$fit$trend$form <- NULL; x }), "not of the form U3")
  kt_stops("a U3 fit made from another data set stops", case("data", identity, sha = "0000"), "another data set")
  out <- kum_bundle_of(root, "default", "lit1", "e05"); both <- c(out, paste0(out, ".run.tsv"))
  stopifnot(all(file.rename(both, paste0(both, ".aside"))))
  kt_stops("a U3 record whose map is not that of its fit object stops", case("map", function(x) { x$map$mean[1L] <- x$map$mean[1L] + 1e-6; x }), "own map")
  unlink(both)                                                                  # what the stopped attempt left
  stopifnot(all(file.rename(paste0(both, ".aside"), both)))
})

# ---- a stored forecast without its K0 source (audit R1) -----------------------------------------------------------------------------------------------------------------------
kt_block("a stored forecast of F1b-m", {
  s <- kum_stored_table(root); s <- s[s$dataset_id == "e05" & s$kind == "fc" & s$ua_fit == "true", ]
  r0 <- readRDS(file.path(fs, s$file)); k <- as.character(r0$sources$sha256[r0$sources$role == "K0"])
  read <- function(rec, label) {
    f <- file.path(fs, "tmp_g3", paste0(label, ".rds")); stored_record(f, rec, "x")
    ctx <- list(study = fs, reuse = data.frame(dataset_id = "e05", role = "stored_fc+true", file = substring(f, nchar(fs) + 2L), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE))
    kum_member_record(list(source = "stored", fit = "true", arm = KUM$fc_arm, engine = "abm5"), list(dataset_id = "e05", k_sha = k, def_k_sha = k), ctx, NA)
  }
  kt_ok("with its K0 source it is read", identical(read(r0, "with_k0")$rec$dataset_id, "e05"))
  r1 <- r0; r1$sources <- r1$sources[r1$sources$role != "K0", ]
  kt_stops("without a K0 source row it stops", read(r1, "no_k0"), "another K0 record")
})

# ---- a missing U3 record of the map frame (spec parts 3 and 6) -----------------------------------------------------------------------------------------------------------------
kt_block("a missing U3 record of the map frame", {
  f3 <- kum_g3_file(fs, FALSE, "lit1", "e01", "default")
  both <- c(f3, paste0(f3, ".run.tsv")); stopifnot(all(file.rename(both, paste0(both, ".aside"))))
  run_m2(root, "_map_", "u2")
  kt_stops("missing where both forms were tried: the reader of the map stops", kum_map_gather(fs, root, "u2"), "STOP: 1 fit record")
  u0 <- kn_run2_out_file(hpc("l2d", "made_u0"), list(kind = "fit", method = "karst", rate_id = "lit1", row_id = "e01__fit__karst__oracle__map"))
  keep <- c(u0, paste0(u0, ".run.tsv")); stopifnot(all(file.copy(keep, paste0(keep, ".keep"))))
  r <- readRDS(u0); r$status <- "error"
  stored_record(u0, r, kn_run2_record_value(kn_run2_read_record(paste0(u0, ".run.tsv")), "cmp:input_sha256:dataset"))
  run_m2(root, "_map_", "u3")
  M <- kum_map_gather(fs, root, "u3")
  kt_ok("the default fit failed at one rate: not tried there, so no stop, and the data set is left out of the failed-fit counts", !("e01" %in% M$health$dataset_id) &&
        M$meta$st_u3_default[M$meta$dataset_id == "e01"] == "missing" && M$meta$st_u0_oracle[M$meta$dataset_id == "e01"] == "fit_error" && nrow(M$health) == 16L)
  stopifnot(all(file.rename(paste0(keep, ".keep"), keep)), all(file.rename(paste0(both, ".aside"), both)))
})

# ---- planted swaps of the two forms and of the two rates in the map step (spec C7) ----------------------------------------------------------------------------------------------
kt_block("a swap of the forms or of the rates in the map's records is caught", {
  code <- readLines(file.path(fs, "R", "kn_ua_m2_run_Ver4.R"))
  cl <- kl2g_read_plain(file.path(fs, KAX$cells)); g3 <- kua2_build_id_at(file.path(fs, KUM$g3_lib), "karst")
  rows <- rbind(kub22_table(root, "tasks_ua_m2_map_own.tsv"), kub22_table(root, "tasks_ua_m2_map_cpl.tsv"))
  every_row <- function(from, to) {
    i <- which(grepl(from, code, fixed = TRUE)); stopifnot(length(i) == 1L)
    x <- code; x[i] <- if (is.null(to)) x[i] else sub(from, to, x[i], fixed = TRUE)
    f <- tempfile(fileext = ".R"); writeLines(x, f); e <- new.env(parent = globalenv()); sys.source(f, e)
    for (j in seq_len(nrow(rows))) e$kum_map_one(fs, as.list(rows[j, ]), cl, pkg, g3)
    TRUE
  }
  four <- "add_counts(a, \"four\", fo, X[[paste(fo, a)]])"
  made <- "preds, Fv[[k]], beta[[k]], th, interval) }"
  pair <- "kum_changes(X[[paste(\"U0\", a)]], X[[paste(\"U3\", a)]]))"
  kt_ok("the code as it is goes through every data set", every_row(four, NULL))
  kt_stops("form labels swapped in the counts", every_row(four, "add_counts(a, \"four\", setdiff(forms, fo), X[[paste(fo, a)]])"), "disagree|not those of the record")
  kt_stops("rate labels swapped in the counts", every_row(four, "add_counts(setdiff(arms, a), \"four\", fo, X[[paste(fo, a)]])"), "disagree|not those of the record")
  kt_stops("forms exchanged in the changes", every_row(pair, "kum_changes(X[[paste(\"U3\", a)]], X[[paste(\"U0\", a)]]))"), "disagree")
  kt_stops("rate label swapped in the changes", every_row("data.frame(dataset_id = d, arm = a, stringsAsFactors = FALSE), kum_changes", "data.frame(dataset_id = d, arm = setdiff(arms, a), stringsAsFactors = FALSE), kum_changes"), "disagree")
  kt_stops("forms exchanged before both tables (the two tables agree; the records do not)", every_row(made, paste(made, "; X <- stats::setNames(X[k4], k4[c(3, 4, 1, 2)])")), "not those of the record")
  kt_stops("rates exchanged before both tables (the two tables agree; the records do not)", every_row(made, paste(made, "; X <- stats::setNames(X[k4], k4[c(2, 1, 4, 3)])")), "not those of the record")
})

cat(sprintf("time %.0f s\n", proc.time()[["elapsed"]] - t0))
quit(status = as.integer(kt_done() > 0L))
