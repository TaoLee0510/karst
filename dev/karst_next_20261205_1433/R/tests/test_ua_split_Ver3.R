# Tests of R/kn_ua_split_lib_Ver3.R and R/kn_ua_split_Ver3.R (step 0.3, version 3; the last seven lines of tests are the auditor's, log/UA_0.3_audit.md S4) on made-up tables only. Usage: Rscript R/tests/test_ua_split_Ver3.R TMPDIR
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
R <- normalizePath(file.path(dirname(this), ".."))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_ua_lib_Ver2.R", "kn_ua_split_lib_Ver3.R")) source(file.path(R, f))
source(file.path(R, "tests", "kn_ua_test_lib_Ver2.R"))
tmp <- commandArgs(trailingOnly = TRUE)[1L]
stopifnot(!is.na(tmp), dir.exists(tmp))
work <- file.path(normalizePath(tmp), "ua_split_v3"); if (dir.exists(work)) stop("the test folder exists already")
dir.create(work)

# Frame: 23 own bases (G 4, 3, 4; MG 4, 4, 4), each with three event groups and its control on the same base seed; 25 coupled bases from ut_frame().
frame <- function() {
  g <- expand.grid(a = 1:3, b = 1:3); out <- list(); n <- 50000L; seed <- 5000L
  add <- function(..., cond) { n <<- n + 1L; r <- ut_row(sprintf("ds%05d", n), ...); r$condition_id <- cond; out[[length(out) + 1L]] <<- r }
  for (bg in c("G", "MG")) for (rt in c("lit1", "lit2", "lit3")) for (i in seq_len(if (bg == "G" && rt == "lit2") 3L else 4L)) {
    seed <- seed + 1L
    for (k in 1:9) {
      for (gr in c("iso", "chr", "ctx")) add("pool3", seed, rt, gr, a = g$a[k], b = g$b[k], cond = sprintf("MD-%s-%s-x2", if (bg == "G") "G0p8" else "J3P4g", gr))
      add(paste0("bg-", bg), seed, rt, paste0("bg-", bg), event = "no", a = g$a[k], b = g$b[k], cond = if (bg == "G") "G-w0p8" else "MG-J3-P4-g")
    }
  }
  f <- ut_frame(); rbind(do.call(rbind, out), f[f$ua_group %in% c("stageC_old", "stageC_new"), ])
}
d <- frame()
G3 <- sort(unique(d$base_seed[d$ua_group == "bg-G" & d$rate_id == "lit3"]))
d$oracle_K0_unit_day[d$ua_group == "bg-G" & d$base_seed %in% G3[c(1, 4)]] <- FALSE          # as in the inventory: two of the four have no readable control

dr <- kua2_draw(d); b <- dr$bases
own <- unique(b[b$group == "pool3", c("base_seed", "stratum", "ua_half")])
cnt <- table(own$stratum, own$ua_half)
ut("strata: 2 pilot each; held out G 2, 1, 2 and MG 2, 2, 2", all(cnt[, "pilot"] == 2L) && identical(unname(cnt[c("G-lit1", "G-lit2", "G-lit3", "MG-lit1", "MG-lit2", "MG-lit3"), "heldout"]), c(2L, 1L, 2L, 2L, 2L, 2L)))
ut("12 pilot and 11 held-out own bases", sum(own$ua_half == "pilot") == 12L && sum(own$ua_half == "heldout") == 11L)
ut("controls 6 / 5 and 6 / 6", identical(as.integer(table(b$ua_half[b$group == "bg-G"])[c("pilot", "heldout")]), c(6L, 5L)) && identical(as.integer(table(b$ua_half[b$group == "bg-MG"])[c("pilot", "heldout")]), c(6L, 6L)))
ut("coupled 6 / 9, the ten new bases reserved", sum(b$group == "stageC_old" & b$ua_half == "pilot") == 6L && sum(b$group == "stageC_old" & b$ua_half == "heldout") == 9L && all(b$ua_half[b$group == "stageC_new"] == "reserved_stack") && sum(b$group == "stageC_new") == 10L)
ut("a base seed is in one half over all groups", all(tapply(b$ua_half, b$base_seed, function(x) length(unique(x))) == 1L))
ut("G at lit3: the two bases with a readable control are pilot", setequal(own$base_seed[own$stratum == "G-lit3" & own$ua_half == "pilot"], G3[2:3]))
s <- "MG-lit1"; x <- own$base_seed[own$stratum == s]; h <- vapply(paste0("UA|split|own|", s, "|", x), digest::digest, "", algo = "sha256", serialize = FALSE)
ut("order of a stratum = the hash of its key", setequal(own$base_seed[own$stratum == s & own$ua_half == "pilot"], x[order(h, method = "radix")][1:2]))
ut("coupled draw as in version 1", { v <- kua_split_bases(d[d$ua_group == "stageC_old", ], KUA_STRATA[KUA_STRATA$group == "stageC_old", ]); w <- b[b$group == "stageC_old", ]; identical(v$base_seed, w$base_seed) && identical(v$ua_half, w$ua_half) })
ut("first attempt used when no margin is empty", dr$attempt == 1L && all(b$attempt == 1L))
ut("a later attempt has another order key", !identical(kua2_bases(d, 2L)$hash[1:23], b$hash[1:23]))

p <- kua_pilot(d, b)
n <- table(p$ua_group)
ut("360 slots: 120, 180, 30, 30", nrow(p) == 360L && n[["pool3"]] == 120L && n[["stageC_old"]] == 180L && n[["bg-G"]] == 30L && n[["bg-MG"]] == 30L)
ut("every drawn set lies on a pilot base of its group", all(paste(p$ua_group, p$base_seed) %in% paste(b$group, b$base_seed)[b$ua_half == "pilot"]))
ut("no data set twice; none of the reserved bases", !anyDuplicated(p$dataset_id[!is.na(p$dataset_id)]) && !any(p$ua_group == "stageC_new"))
q <- p[p$ua_group == "pool3", ]
ut("ten slots per base: each interval x depth, then one more", all(vapply(split(q, q$base_seed), function(z) nrow(z) == 10L && nrow(unique(z[1:9, c("wanted_interval", "wanted_depth")])) == 9L, NA)))
ut("each landscape group three or four times per base", all(vapply(split(q$wanted_lgroup, q$base_seed), function(z) setequal(unique(z), c("iso", "chr", "ctx")) && all(table(z) %in% 3:4), NA)))
ut("tenth slot: intervals 4 each, groups 4 each over the 12 bases", { t10 <- q[q$slot_in_base == 10L, ]; all(table(t10$wanted_interval) == 4L) && all(table(t10$wanted_lgroup) == 4L) })
ut("no slot asks for the same cell twice in a base", !anyDuplicated(q[, c("base_seed", "wanted_interval", "wanted_depth", "wanted_lgroup")]))
ut("made-up frame full: all pool3 slots filled without a fallback", all(!is.na(q$dataset_id)) && all(q$fallback == "none"))
ut("same tables from shuffled input", { set.seed(1); d2 <- d[sample(nrow(d)), ]; b2 <- kua2_draw(d2)$bases; identical(b, b2) && identical(p, kua_pilot(d2, b2)) })
d3 <- d; d3$oracle_K0_unit_day[d3$ua_group == "bg-G" & d3$base_seed == G3[2] & !(d3$design_id %in% c("T2-i1-d2", "T2-i1-d3"))] <- FALSE
p3 <- kua_pilot(d3, kua2_draw(d3)$bases); z <- p3[p3$ua_group == "bg-G" & p3$base_seed == G3[2], ]
ut("a control with two sets at 11 days: slots of 26 and 70 days stay empty and are recorded", nrow(z) == 5L && all(z$fallback[z$wanted_interval > 1] == "empty") && sum(!is.na(z$dataset_id)) >= 1L)

# refusals
ut("a sealed row is refused", ut_refused(kua2_draw(within(d, split[1] <- "sealed")), "sealed"))
ut("a twin row is refused", ut_refused(kua2_draw(within(d, twin[1] <- "yes")), "twin"))
ut("a base without its control is refused", ut_refused(kua2_draw(d[!(d$ua_group == "bg-MG" & d$base_seed == own$base_seed[own$stratum == "MG-lit2"][1]), ]), "both the event landscapes and the control"))
ut("a base with two rates is refused", ut_refused(kua2_draw(within(d, rate_id[ua_group == "pool3"][1] <- "lit2")), "single rate"))
ut("a wrong number of bases is refused", ut_refused(kua2_draw(d[d$base_seed != own$base_seed[own$stratum == "G-lit1"][1], ]), "holds 3 bases, not 4"))
ut("numbers of option B are one table away", { sb <- KUA2_STRATA; sb$n_pilot <- c(2L, 1L, 1L, 1L, 1L, 2L); sb$n_heldout <- c(2L, 2L, 3L, 3L, 3L, 2L); x <- kua2_draw(d, sb)$bases; sum(x$group == "pool3" & x$ua_half == "pilot") == 8L })
e <- kua2_cross_eligible(d, b)
ut("eligible margins: held-out G controls at lit3 are empty and shown, no new draw", any(e$half == "heldout" & e$group == "bg-G" & e$margin == "rate" & e$value == "lit3" & e$datasets_in_half == 0L))

# the script end to end, in a made-up study folder
sha <- function(f) digest::digest(file = f, algo = "sha256")
study <- ut_study(file.path(work, "study"), R)
invisible(file.copy(file.path(R, c("kn_ua_split_lib_Ver3.R", "kn_ua_split_Ver3.R")), file.path(study, "R")))
inv <- file.path(study, "inv"); dir.create(inv)
ut_write(d, file.path(inv, "ua_inventory_datasets.tsv"))
ct <- data.frame(item = c("a", "b"), expected = 1, found = 1, equal = "yes", decides = "yes", stringsAsFactors = FALSE)
have <- tryCatch(kua_counts_table(d), error = function(e) NULL)
if (!is.null(have)) { ct <- have; ct$equal <- "yes" }
ut_write(ct, file.path(inv, "ua_inventory_counts.tsv"))
mf <- function() ut_write(data.frame(role = "output", file = c("ua_inventory_datasets.tsv", "ua_inventory_counts.tsv"), sha256 = c(sha(file.path(inv, "ua_inventory_datasets.tsv")), sha(file.path(inv, "ua_inventory_counts.tsv"))), stringsAsFactors = FALSE), file.path(inv, "ua_inventory_manifest.tsv"))
mf()
run <- function(o) suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(shQuote(file.path(study, "R", "kn_ua_split_Ver3.R")), "--inventory", shQuote(inv), "--out", shQuote(o)), stdout = TRUE, stderr = TRUE))
st <- function(x) { s <- attr(x, "status"); if (is.null(s)) 0L else s }
o1 <- run(file.path(study, "out"))
ut("the script runs and writes six files", st(o1) == 0L && all(file.exists(file.path(study, "out", KUA2$files))))
if (st(o1) != 0L) print(utils::tail(o1, 8))
ut("a second run refuses to overwrite", { x <- run(file.path(study, "out")); st(x) == 1L && any(grepl("overwritten", x)) })
ut("a second folder gives the same bytes", { x <- run(file.path(study, "out2")); f <- setdiff(KUA2$files, "ua_tables_manifest.tsv"); st(x) == 0L && identical(unname(vapply(file.path(study, "out", f), sha, "")), unname(vapply(file.path(study, "out2", f), sha, ""))) })
cat("x\n", file = file.path(inv, "ua_inventory_counts.tsv"), append = TRUE)
ut("an inventory file that differs from its manifest is refused", { x <- run(file.path(study, "out3")); st(x) == 1L && any(grepl("manifest", x)) })

ut("readable controls first, for each pair of the four G-lit3 bases", all(apply(combn(4L, 2L), 2L, function(k) { x <- d; g <- x$ua_group == "bg-G" & x$base_seed %in% G3; x$oracle_K0_unit_day[g] <- x$base_seed[g] %in% G3[k]
  y <- kua2_draw(x)$bases; setequal(y$base_seed[y$group == "bg-G" & y$stratum == "G-lit3" & y$ua_half == "pilot"], G3[k]) })))
ut("two slots, one data set: one filled, one empty", { q1 <- b$base_seed[b$group == "bg-G" & b$ua_half == "pilot"][1L]; x <- d; x$oracle_K0_unit_day[x$ua_group == "bg-G" & x$base_seed == q1 & grepl("-i1-", x$design_id) & x$design_id != "T2-i1-d1"] <- FALSE
  z <- kua_pilot(x, b); z <- z[z$ua_group == "bg-G" & z$base_seed == q1 & z$wanted_interval == 1L, ]; nrow(z) == 2L && sum(is.na(z$dataset_id)) == 1L })
ut("an empty margin gives a new draw, one that no draw can fill stops", { h <- own$base_seed[own$stratum == "MG-lit1" & own$ua_half == "pilot"]; x <- d; x$generator[x$ua_group == "pool3" & x$base_seed %in% h] <- "abm_alfak"
  y <- d; y$generator[y$ua_group == "pool3" & y$base_seed == h[1L]] <- "abm_alfak"; kua2_draw(x)$attempt > 1L && ut_refused(kua2_draw(y), "no draw without an empty margin") })
ut("a base seed shared with a coupled base of another half is refused", ut_refused(kua2_draw(within(d, base_seed[ua_group == "stageC_new" & base_seed == "2016"] <- own$base_seed[1L])), "two halves"))
mf(); ct$equal[ct$decides == "yes"][1L] <- "no"; ut_write(ct, file.path(inv, "ua_inventory_counts.tsv")); mf()
ut("unequal counts are refused", { x <- run(file.path(study, "out4")); st(x) == 1L && any(grepl("not all equal", x)) })
ct$equal <- "yes"; ut_write(ct, file.path(inv, "ua_inventory_counts.tsv")); ut_write(within(d, split[seq(1, nrow(d), 9)] <- "sealed"), file.path(inv, "ua_inventory_datasets.tsv")); mf()
ut("a table with sealed rows is refused by the script", { x <- run(file.path(study, "out5")); st(x) == 1L && any(grepl("does not give the inventory's counts", x)) })
ct$equal <- "yes"; ut_write(ct, file.path(inv, "ua_inventory_counts.tsv")); ut_write(d, file.path(inv, "ua_inventory_datasets.tsv")); mf()
ut("KN_SUPERSEDE set: refused", { Sys.setenv(KN_SUPERSEDE = "1"); x <- run(file.path(study, "out6")); Sys.unsetenv("KN_SUPERSEDE"); st(x) == 1L && any(grepl("never overwritten", x)) })
ut("a renamed flag column is refused", { x <- d; names(x)[names(x) == "oracle_K0_unit_day"] <- "flag"; ut_write(x, file.path(inv, "ua_inventory_datasets.tsv")); mf(); y <- run(file.path(study, "out7")); st(y) == 1L })
ut("the slot check refuses option B's 300 slots", { sb <- KUA2_STRATA; sb$n_pilot <- c(2L, 1L, 1L, 1L, 1L, 2L); sb$n_heldout <- c(2L, 2L, 3L, 3L, 3L, 2L); x <- kua_pilot(d, kua2_draw(d, sb)$bases); isTRUE(kua2_check_slots(p)) && ut_refused(kua2_check_slots(x), "does not have 120, 180, 30, 30") })
ut("bases_in_half counts bases", { x <- kua2_cross(d, b, "heldout"); v <- function(g, m, w) x$bases_in_half[x$group == g & x$margin == m & x$value == w]; v("pool3", "rate", "lit2") == 3L && v("bg-G", "rate", "lit2") == 1L && v("pool3", "design", "T2-i1-d1") == 11L && v("stageC_old", "design", "T2-i1-d1") == 9L })
ut("the bases table names both readable flags", all(c("control_readable", "event_readable") %in% names(b)) && all(b$control_readable[b$group == "pool3" & b$base_seed %in% G3[c(1, 4)]] == "no") && all(b$event_readable[b$group == "pool3"] == "yes"))
ut("the draw does not change against version 2", { e2 <- new.env(); source(file.path(R, "kn_ua_lib_Ver2.R"), local = e2); sys.source(file.path(R, "kn_ua_split_lib_Ver2.R"), envir = e2); w <- e2$kua2_draw(d)$bases; identical(w, b[, names(w)]) })
ut("sourcing the library twice changes nothing", { source(file.path(R, "kn_ua_split_lib_Ver3.R")); identical(kua_pilot(d, b), p) })
cat(sprintf("passed %d, failed %d\n", ut_n$pass, ut_n$fail)); if (ut_n$fail > 0L) quit(status = 1L)
