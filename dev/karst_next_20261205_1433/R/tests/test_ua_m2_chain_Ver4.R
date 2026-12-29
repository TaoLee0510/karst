# Ver4 of R/tests/test_ua_m2_chain_Ver3.R (sha256 1e6027bff4799943fe247d40a02af324301576e8d309bee80256d6743d8849de): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# test_ua_m2_chain_Ver4.R -- made from R/tests/test_ua_m2_chain.R (sha256 ebe55a1f88ce9c8487c2e658974850c158185da73e4bea3560afffc8738183fe): fix round UA_M2.5, by UA_M2.3D.
# test_ua_m2_chain_Ver4.R -- line UA, module M2: the whole chain on a made-up study under tempdir(), with the real functions: test mode and check C1; main mode behind gates of its own:
# tables, bundles, forecasts, unit records, map records, checks C2 to C6, the one scoring; refusals. The setup is in kn_ua_m2_test_lib_Ver4.R. No real record is read.
#
#   Rscript R/tests/test_ua_m2_chain_Ver4.R       R_LIBS: a karst library and alfakR with predict_evo. One core. A little over a minute.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_m2_test_lib_Ver4.R"))
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))     # this file reads data set ids (the helper has installed the guard; no second wrapper)

# ---- test mode and check C1 ---------------------------------------------------------------------------------------------------------------------------------------------------
kt_block("test mode and check C1", {
  kt_stops("test mode under another label", make_m2(root, "test"), "gate|does not go with")
  kt_stops("main mode under the test label", make_m2(root_t, "main"), "test mode only")
  make_m2(root_t, "test")
  run_m2(root_t, "_bundle_"); run_m2(root_t, "_fc_")
  u <- kub22_table(root_t, "tasks_ua_s2a2_units.tsv")
  kt_ok("five data sets, the test label's tables name the form of the default fit and no U3 record", nrow(u) == 5L && !length(tables_of(root_t, "_map_|_G3_lib")) && length(tables_of(root_t, "_U0_lib")) >= 2L)
  x <- NULL; quiet(x <- kum_check(fs, root_t, "C1"))
  kt_ok("C1: the new driver with the default fit gives the stored bundle and forecast bit for bit, both rates", all(x$state == "PASS") && sum(x$item == "bundle bit for bit") == 10L && sum(x$item == "forecast digest") == 10L)
  f <- kum_bundle_of(root_t, "true", "lit1", u$dataset_id[1L])
  kt_altered(f, function(b) { b$F[1L] <- b$F[1L] + 1e-9; b }, function(sha) { quiet(x <- kum_check(fs, root_t, "C1")); kt_ok("C1: a value of a bundle that differs by 1e-9 fails", sum(x$state == "FAIL") == 1L) })
  quiet(x <- kum_check(fs, root_t, "C1"))
  kt_stops("C2 is not made on the test label", kum_check(fs, root_t, "C2"), "main label")
})

# ---- main mode ---------------------------------------------------------------------------------------------------------------------------------------------------------------
kt_block("gates", {
  kt_stops("no spec gate", make_m2(root, "main"), "spec gate .*missing")
  gate_m2(KUM$spec_gate, c("PASS", KUM$spec_sha256))
  kt_stops("no opening gate", make_m2(root, "main"), "opening gate .*missing")
  gate_m2(KUM$gate, c("PASS", paste(KUM$spec_sha256, KUM$spec_file), "0000", good_m2[4L])); kt_stops("an opening gate without the code list's sha256", make_m2(root, "main"), "sha256 of the code list")
  gate_m2(KUM$gate, c(good_m2, "label ua_s3m2_20261229")); kt_stops("an opening gate with two labels", make_m2(root, "main"), "no other")
  gate_m2(KUM$gate, good_m2)
  w <- want; w$counts[["own_pool3"]] <- 6L
  kt_stops("numbers of data sets other than expected stop", quiet(kum_make_tables(fs, root, "main", libs, expected = w)), "STOP \\(spec part 2\\)")
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root, "tables")))
})

kt_block("main mode: tables", {
  make_m2(root, "main")
  a <- kl2g_read_plain(file.path(root, "tables", "ua_m2_allowed.tsv"))
  s <- kl2g_read_plain(file.path(root, "tables", "ua_m2_stored.tsv"))
  kt_ok("five data sets; a data set of both stages is read from 2B, the pilot one of 2A only from 2A", nrow(a) == 5L && a$stored_label[a$dataset_id == "e01"] == KUM$s2a2 && all(a$stored_label[a$dataset_id != "e01"] == KUM$s2b))
  kt_ok("stored forecast and bundle of both rates are named; the true forecast of 2A is under the label of 2A-1", nrow(s) == 20L && grepl(KUM$s2a, s$file[s$dataset_id == "e01" & s$ua_fit == "true" & s$kind == "fc"]))
  kt_ok("map tables: own and coupled", length(tables_of(root, "_map_")) == 2L && nrow(kub22_table(root, "tasks_ua_m2_map_own.tsv")) == 4L && max(kub22_table(root, "tasks_ua_m2_map_own.tsv")$task) == 2L)
  kt_stops("tables are never overwritten", make_m2(root, "main"), "never overwritten")
})

kt_block("main mode: bundles, forecasts, unit and map records", {
  run_m2(root, "_bundle_"); run_m2(root, "_fc_")
  run_m2(root, "^tasks_ua_s2a2_units", "u1")
  run_m2(root, "_map_", "u1")
  b <- readRDS(kum_bundle_of(root, "default", "lit1", "e05"))
  kt_ok("a G3 bundle: form G3, every check passed, the names check in the place of the map check", b$form == "G3" && "a_map_names" %in% b$checks$check && !any(b$checks$pass %in% FALSE))
  r <- readRDS(kub22_units_file(root, "u1", "lit1", "e05", "default"))
  kt_ok("the unit record holds G3 and the stored F1b-m at its rate", all(c("G3@abm5", "F1b-m@abm5") %in% paste0(sub("\\+default$", "", r$members$arm), "@", r$members$engine)))
  g <- r$members[r$members$arm == "G3+default", ]; f <- r$members[r$members$arm == "F1b-m+default", ]
  kt_ok("the made-up U3 fit is the default fit: G3 scores as F1b-m", nrow(g) > 0L && isTRUE(all.equal(g$log_score, f$log_score)))
})

kt_block("checks C2 to C6", {
  x <- NULL
  quiet(x <- kum_check(fs, root, "C2")); kt_ok("C2 passes; the failed U3 fit is counted as a recorded outcome", all(x$state == "PASS") && sum(x$n[x$item == "bundles with every check passed"]) == 10L &&
                                              sum(x$n_bad[grepl("recorded outcomes", x$item)]) == 1L)
  M <- kum_map_gather(fs, root, "u1")
  kt_ok("map records: all data sets valid; all but the one with the failed fit have all four fits", nrow(M$meta) == 5L && all(M$meta$status == "ok") && identical(M$meta$dataset_id[!M$meta$four], "e09") &&
        M$meta$st_u3_default[M$meta$dataset_id == "e09"] == "fit_error")
  z <- M$counts[M$counts$rule == "four" & M$counts$nodes == "study" & M$counts$cell == "onesided", ]
  faults <- function(fo, a) colSums(z[z$form == fo & z$arm == a, c("n_low", "n_high", "n_sign")])
  F4 <- rbind(faults("U0", "oracle"), faults("U0", "default"), faults("U3", "oracle"), faults("U3", "default"))
  cat(sprintf("made-up map, wrongly low/high/sign (one-sided): U0 true %s; U0 default %s; U3 true %s; U3 default %s; pairs with a large true step %d\n", paste(F4[1L, ], collapse = "/"),
              paste(F4[2L, ], collapse = "/"), paste(F4[3L, ], collapse = "/"), paste(F4[4L, ], collapse = "/"), sum(z$n_sign_den[z$form == "U0" & z$arm == "oracle"])))
  kt_ok("the form U3 (the truth at the true rate) has no fault, the form U0 has some with wrong signs, and the four counts differ", all(F4[3L, ] == 0L) && F4[1L, "n_sign"] > 0L && !anyDuplicated(F4))
  kt_ok("the event cell has pairs, so a swap is seen on E too", sum(M$counts$n_low_den[M$counts$rule == "four" & M$counts$cell == "event"]) > 0L)
  h <- M$health[M$health$status != "ok", ]
  kt_ok("the health rows name the form and the rate of the failed fit", nrow(h) == 1L && h$dataset_id == "e09" && h$arm == "default" && h$form == "U3")
  kt_ok("the scores stand under the form and rate of their fit", all(M$dscores$fit_id == paste0(M$dscores$dataset_id, "__", tolower(M$dscores$form), "__", M$dscores$arm)))
  kt_ok("the columns of the guardrails are in the scores", all(c("spearman_d0", paste0("coverage95_d", 0:2), "edge_sign_accuracy_d1", "edge_rmse_rel_zero_d1", "det_share_called_base", paste0("rmse_d", 0:2), paste0("n_nodes_d", 0:2)) %in% names(M$dscores)))
  # stand-ins of the stored tables of stage 1 and line L2d, made from this run
  old <- kum_stage1_rows(M$counts); old$item <- 3L; old$role <- "-"
  d <- file.path(s1, "score", "axis1"); f <- file.path(d, "ua_item3.tsv"); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  put_old <- function(o) { kn_run2_write_tsv(o, f); kn_run2_write_tsv(data.frame(file = c("ua_item2.tsv", basename(f)), sha256 = c("x", kn_run2_sha256(f))), file.path(d, "ua_manifest.tsv")) }
  put_gz <- function(y, p) { dir.create(dirname(file.path(fs, p)), recursive = TRUE, showWarnings = FALSE); z <- gzfile(file.path(fs, p), "w"); utils::write.table(y, z, sep = "\t", quote = FALSE, row.names = FALSE); close(z) }
  put_gz(M$dscores[M$dscores$set != "cpl_old15", ], KUM_L2D_DSCORES[["s6"]]); put_gz(M$dscores[M$dscores$set == "cpl_old15", ], KUM_L2D_DSCORES[["cpl"]])
  put_old(old)
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3 passes on the equal table", all(x$state == "PASS"))
  cat("changed\n", file = f, append = TRUE); kt_stops("C3 refuses a stage-1 table that is not the one of its manifest", quiet(kum_check(fs, root, "C3", "u1")), "differs from its manifest"); put_old(old)
  kt_ok("C3 compares coupled rows of stage 1 at both rates", all(x$n[grepl("^coupled rows", x$item)] > 0L) && sum(grepl("^coupled rows", x$item)) == 2L)
  o3 <- old; k <- which(old$set == "cpl_old15" & old$cell == "onesided")[1L]; o3$n_units[k] <- o3$n_units[k] + 1L; put_old(o3)
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3: a coupled row that differs fails", sum(x$n_bad[x$item == "rows equal to stage 1" & x$set == "cpl_old15"]) == 1L)
  put_old(old[old$set != "cpl_old15", ])
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3: a stored table without coupled rows does not pass", all(x$state[grepl("^coupled rows", x$item)] == "FAIL"))
  put_old(old); quiet(kum_check(fs, root, "C3", "u1"))
  quiet(x <- kum_check_c4(fs, root, "u1", n_stage6 = 4L)); kt_ok("C4 passes on the equal tables", all(x$state == "PASS"))
  kt_ok("C4: each form and rate of each stored table has compared rows, and the check table holds the stored tables' sha256", sum(grepl("^stored rows of the form compared", x$item)) == 8L &&
        all(x$n[grepl("^stored rows of the form compared", x$item)] > 0L) && sum(grepl("^sha256 of the stored table (s6|cpl) [0-9a-f]{64}$", x$item)) == 2L)
  s6 <- M$dscores[M$dscores$set != "cpl_old15", ]; s6$form <- "default"; put_gz(s6, KUM_L2D_DSCORES[["s6"]])
  quiet(x <- kum_check_c4(fs, root, "u1", n_stage6 = 4L)); kt_ok("C4: a stored table with other codes of the form fails: nothing is compared", sum(x$state == "FAIL") == 4L && all(grepl("^stored rows of the form compared s6", x$item[x$state == "FAIL"])))
  put_gz(M$dscores[M$dscores$set != "cpl_old15", ], KUM_L2D_DSCORES[["s6"]])
  quiet(x <- kum_check_c4(fs, root, "u1", n_stage6 = 5L)); kt_ok("C4: another number of data sets of stage 6 fails", any(x$state == "FAIL"))
  quiet(kum_check_c4(fs, root, "u1", n_stage6 = 4L))
  quiet(x <- kum_check(fs, root, "C5", "u1")); kt_ok("C5 passes: the unit scores equal the stored ones of 2A and 2B", all(x$state == "PASS") && sum(x$n[x$item == "data sets whose unit scores equal the stored ones"]) == 10L &&
                                              sum(x$n_bad[grepl("not compared", x$item)]) == 1L)
  quiet(x <- kum_check(fs, root, "C6", "u1"))
  bad <- x[x$state == "FAIL", ]
  kt_ok("C6 fails on the arrays and the arm with the failed fit, at the default rate and on its control only", nrow(bad) > 0L && all(grepl("default", paste(bad$item, bad$rate))) && all(bad$n_bad == 1L))
  kt_stops("scoring is refused while C6 does not pass", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C6 did not pass")
  KUM$max_fail_percent <- 100; assign("KUM", KUM, globalenv())      # only to write a passing C6 of the made-up study, then back
  quiet(x <- kum_check(fs, root, "C6", "u1")); kt_ok("C6 passes under a limit of 100%", all(x$state == "PASS"))
  KUM$max_fail_percent <- 5; assign("KUM", KUM, globalenv())
  out <- utils::capture.output(kum_check(fs, root, "C3", "u1"))
  kt_ok("the screen of a check holds states and counts, no decimal value", !any(grepl("[0-9]\\.[0-9]", out)))
  g <- file.path(root_t, "checks", "C1.tsv"); stopifnot(file.rename(g, paste0(g, ".aside")))
  kt_stops("scoring is refused without check C1 of this code list", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C1 has not been made")
  stopifnot(file.rename(paste0(g, ".aside"), g))
  # C3 failed: refused until explained
  o2 <- old; o2$mean[1L] <- if (is.na(o2$mean[1L])) 0.5 else o2$mean[1L] + 1; put_old(o2)
  quiet(x <- kum_check(fs, root, "C3", "u1")); kt_ok("C3: a stored number that differs fails", any(x$state == "FAIL"))
  kt_stops("scoring is refused after a failed check", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "C3 did not pass")
  gate_m2("log/ua_m2_C3_explained.txt", c("made-up explanation", kn_run2_sha256(file.path(root, "checks", "C3.tsv"))))
  kt_ok("an explained C3 is accepted and recorded so", kum_checks_read(fs, root, m2_sha)$state[3L] == "explained")
  put_old(old); quiet(kum_check(fs, root, "C3", "u1")); unlink(file.path(fs, "log", "ua_m2_C3_explained.txt"))
})

kt_block("the one scoring", {
  res <- NULL
  out <- utils::capture.output(res <- kum_score(fs, root, "u1", n_boot = 200L))
  d <- file.path(root, "score_m2")
  files <- paste0(c("m2_map", "m2_map_by", "m2_changes", "m2_guardrails", "m2_fc", "m2_fc_by", "m2_verdict", "m2_checks", "m2_manifest"), ".tsv")
  kt_ok("every table of spec part 7 and the manifest are written", all(file.exists(file.path(d, files))))
  kt_ok("the screen holds no value with a decimal point but the paths", !any(grepl("[0-9]\\.[0-9]", out[!grepl("/", out)])))
  v <- res$files$m2_verdict
  kt_ok("one or two bases: nothing can pass on the made-up study", v$value[v$item == "verdict"] == "does not pass" && any(v$item == "fewer than 6 bases, cannot pass"))
  fc <- res$files$m2_fc
  lost <- fc$set == "bg-MG" & fc$rate == "default"
  kt_ok("the forecast: G3 - F1b-m is 0 wherever G3 has a score", sum(fc$kind == "log_score") == 8L && all(abs(fc$D[fc$kind == "log_score" & !lost]) < 1e-12) && fc$n_units[fc$kind == "log_score" & lost] == 0L)
  kt_ok("the records line counts the failed fit's units and is broken there only", all(fc$n_missing[fc$kind == "records" & !lost] == 0L) && fc$share[fc$kind == "records" & lost] == 1 &&
        identical(fc$state[fc$kind == "records"] == "broken", lost[fc$kind == "records"]) && any(v$item == "broken" & v$value == "forecast records bg-MG default rate"))
  m <- res$files$m2_map
  g <- res$files$m2_changes
  kt_ok("the map: 13 readings; the changes add up over eligible pairs", sum(g$n_pairs) > 0L && nrow(m) == 13L && all(g$n_fault_g3 == g$n_fault_default - g$n_repaired + g$n_new))
  kt_stops("a second scoring is refused", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "scored once")
  unlink(d, recursive = TRUE)
  kt_stops("a second scoring after the folder is removed is refused", quiet(kum_score(fs, root, "u1", n_boot = 100L)), "started before")
})

cat(sprintf("time %.0f s\n", proc.time()[["elapsed"]] - t0))
quit(status = as.integer(kt_done() > 0L))
