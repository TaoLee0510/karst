# Ver4 of R/tests/test_ua_m2_verdict_Ver3.R (sha256 fd0f0a5fca2d1b0a19f7f02e1d4f7af371546b4568e2c9c4e55edf2c4e5bc17b): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# test_ua_m2_verdict_Ver4.R -- line UA, module M2: the states of the readings and the verdict (spec parts 3 to 5 and C7), on made-up tables. A new file of UA_M2.3D. No record is read.
#
#   Rscript R/tests/test_ua_m2_verdict_Ver4.R       R_LIBS: a karst library and alfakR. One core. A few seconds.

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_m2_lib_Ver4.R"))
kum_load(KT_STUDY)
sys.source(kt_code_path("R/kn_ua_m2_score_Ver4.R"), globalenv())

kt_block("states of a reading", {
  kt_ok("point 1: interval below 0 and a fall of a tenth of the default's share is a fall", kum_state_fall(8, -0.001, -0.02, 0.2) == "falls")
  kt_ok("point 1: interval below 0 with a fall under a tenth of the share is not a fall", kum_state_fall(8, -0.001, -0.019, 0.2) == "not shown")
  kt_ok("point 1: interval that reaches 0 is not a fall", kum_state_fall(8, 0, -0.1, 0.2) == "not shown")
  kt_ok("point 1: fewer than 6 bases cannot pass", kum_state_fall(5, -0.5, -0.6, 0.2) == "cannot pass" && kum_state_fall(6, -0.05, -0.1, 0.2) == "falls")
  kt_ok("point 2: interval above 0 with a mean above 1 point is a rise", kum_state_rise(8, 0.001, 0.02) == "rises")
  kt_ok("point 2: interval above 0 with a mean below 1 point is not a rise", kum_state_rise(8, 0.001, 0.009) == "not shown to rise" && kum_state_rise(8, 0.001, 0.01) == "not shown to rise")
  kt_ok("point 2: interval that reaches 0 is not a rise", kum_state_rise(8, 0, 0.5) == "not shown to rise")
  kt_ok("point 2: fewer than 6 bases cannot be read", kum_state_rise(5, 0.1, 0.2) == "cannot be read")
  kt_ok("guardrail: the bound itself holds; beyond it is broken", kum_state_guard(9, 1.02, 1.02, "<=") == "holds" && kum_state_guard(9, 1.0201, 1.02, "<=") == "broken" &&
                                                                  kum_state_guard(9, -0.01, -0.01, ">=") == "holds" && kum_state_guard(9, -0.011, -0.01, ">=") == "broken")
  kt_ok("guardrail: fewer than 6 bases or no value cannot be read", kum_state_guard(5, 1, 1.02, "<=") == "cannot be read" && kum_state_guard(9, NA_real_, 1.02, "<=") == "cannot be read")
})

kt_block("intervals over bases", {
  b <- sprintf("b%02d", 1:8); d <- c(-0.3, -0.2, -0.25, -0.1, -0.15, -0.2, -0.3, -0.1)
  s <- kum_diff_stats(b, d, "UA|3M2|map|made", KUM_CONF_FALL, n_boot = 2000L)
  kt_ok("mean, median and both intervals of the mean and median", isTRUE(all.equal(s$diff_mean, mean(d))) && s$n_bases == 8L && s$lo <= s$diff_mean && s$hi >= s$diff_mean && s$hi < 0 && s$med_hi < 0)
  kt_ok("the order of the rows does not change the result", identical(kum_diff_stats(rev(b), rev(d), "UA|3M2|map|made", KUM_CONF_FALL, n_boot = 2000L), s))
  w <- kum_diff_stats(b, d, "UA|3M2|map|made", KUM_CONF_RISE, n_boot = 2000L); n <- kum_diff_stats(b, d, "UA|3M2|map|made", 0.95, n_boot = 2000L)
  kt_ok("one draw of bases per key: a higher level holds a lower one", w$lo <= n$lo && w$hi >= n$hi)
  s5 <- kum_diff_stats(b[1:5], d[1:5], "UA|3M2|map|made", KUM_CONF_FALL, n_boot = 2000L)
  kt_ok("fewer than 6 bases: the point values without an interval", isTRUE(all.equal(s5$diff_mean, mean(d[1:5]))) && is.na(s5$lo) && is.na(s5$hi) && is.na(s5$med_lo))
})

# ---- made tables --------------------------------------------------------------------------------------------------------------------------------
R <- kum_readings()
map_of <- function(falls = integer(0), rises = integer(0), unread = integer(0), few = integer(0)) {
  m <- R; m$state <- ifelse(m$point == 1L, "not shown", "not shown to rise")
  m$state[falls] <- "falls"; m$state[rises] <- "rises"; m$state[unread] <- "cannot be read"; m$state[few] <- "cannot pass"
  m
}
guard_of <- function(state = "holds", role = "rule") rbind(data.frame(id = "N-a", measure = "error ratio", set = "own_pool3", role = "rule", distance = 0L, state = "holds"),
                                                             data.frame(id = "N-d", measure = "share of steps called large, G3 minus default", set = "bg-G", role = role, distance = NA_integer_, state = state))
fc_of <- function(word = "level", state = "holds", records = "holds", role = "rule", set = "own_pool3")
  data.frame(kind = c("log_score", "log_score", "records"), set = c("cpl_old15", set, set), rate = c("true", "true", "true"), role = c("rule", role, role), word = c("level", word, NA), state = c("holds", state, records))
v_of <- function(x) x$value[x$item == "verdict"]
has <- function(x, item, pattern = "") any(x$item == item & grepl(pattern, x$value, fixed = TRUE))

kt_block("the verdict, row by row", {
  kt_ok("there are 3 readings of point 1 and 10 of point 2", sum(R$point == 1L) == 3L && sum(R$point == 2L) == 10L)
  x <- kum_verdict(map_of(falls = 1L), guard_of(), fc_of())
  kt_ok("all hold and a fault falls: passes on development data", v_of(x) == "passes on development data" && has(x, "map", "a fault falls"))
  kt_ok("only E true falls: helps a user who knows the rate, and no word on wrong signs", has(x, "reading", "knows the rate") && !has(x, "reading", "wrong signs"))
  x <- kum_verdict(map_of(falls = 2L), guard_of(), fc_of())
  kt_ok("a wrong-sign reading falls: fewer wrong signs, not the cause removed", has(x, "reading", "fewer wrong signs (not: the cause is removed)") && !has(x, "reading", "knows the rate"))
  kt_ok("the three known limits and the next step", sum(x$item == "known limit") == 3L && has(x, "next", "Tao decides"))
  x <- kum_verdict(map_of(), guard_of(), fc_of())
  kt_ok("no fault falls: does not pass", v_of(x) == "does not pass" && has(x, "why", "no fault is shown to fall") && has(x, "map", "no fault is shown to fall"))
  x <- kum_verdict(map_of(falls = 1L, rises = 5L), guard_of(), fc_of())
  kt_ok("a rise on the map: does not pass, the reading named", v_of(x) == "does not pass" && has(x, "broken", "map point 2: E own_pool3 default rate") && has(x, "map", "rises"))
  x <- kum_verdict(map_of(falls = 1L), guard_of("broken"), fc_of())
  kt_ok("a broken guardrail: does not pass, named", v_of(x) == "does not pass" && has(x, "broken", "guardrail N-d share of steps called large, G3 minus default, bg-G"))
  x <- kum_verdict(map_of(falls = 1L), guard_of("broken", "beside"), fc_of())
  kt_ok("a row beside that is broken does not change the verdict", v_of(x) == "passes on development data")
  x <- kum_verdict(map_of(falls = 1L), guard_of(), fc_of("worse", "broken"))
  kt_ok("a forecast word 'worse' on a main set: does not pass", v_of(x) == "does not pass" && has(x, "broken", "forecast log_score own_pool3 true rate") && has(x, "forecast", "own_pool3 true rate: worse"))
  x <- kum_verdict(map_of(falls = 1L), guard_of(), fc_of(records = "broken"))
  kt_ok("more than 5% failed records: does not pass", v_of(x) == "does not pass" && has(x, "broken", "forecast records own_pool3 true rate"))
  x <- kum_verdict(map_of(falls = 1L), guard_of(), fc_of("worse", "broken", role = "beside"))
  kt_ok("a broken forecast row beside (a control set) does not change the verdict", v_of(x) == "passes on development data")
  for (z in list(list(map_of(falls = 1L, unread = 6L), guard_of(), fc_of()), list(map_of(falls = 1L), guard_of("cannot be read"), fc_of()), list(map_of(falls = 1L), guard_of(), fc_of(state = "cannot be read"))))
    kt_ok("nothing broken, a reading unreadable: not decided", v_of(kum_verdict(z[[1L]], z[[2L]], z[[3L]])) == "not decided")
  x <- kum_verdict(map_of(falls = 1L, unread = 6L, rises = 7L), guard_of(), fc_of())
  kt_ok("a broken reading wins over an unreadable one", v_of(x) == "does not pass" && has(x, "cannot be read", "map point 2"))
  x <- kum_verdict(map_of(few = 2L), guard_of(), fc_of())
  kt_ok("fewer than 6 bases in point 1: does not pass, listed", v_of(x) == "does not pass" && has(x, "fewer than 6 bases, cannot pass", "map point 1: S own_pool3 default rate"))
  x <- kum_verdict(map_of(falls = 1L, few = 2L), guard_of(), fc_of())
  kt_ok("fewer than 6 bases in one reading of point 1 does not stop a fall of another", v_of(x) == "passes on development data")
})

kt_block("the records of the forecast", {
  W <- expand.grid(uid = sprintf("u%02d", 1:40), arm = c("F1b-m", "G3"), set = "own_pool3", engine = "abm5", stringsAsFactors = FALSE)
  W$valid <- TRUE; W$ls <- -1; W$base <- paste0("b", as.integer(substring(W$uid, 2L)) %% 7L)
  W$ls[W$arm == "G3" & W$uid %in% c("u01", "u02")] <- NA_real_
  k <- kum_record_counts(W, "own_pool3", "true")
  kt_ok("two of 40 valid units of G3 without a score (5%)", k$n == 40L && k$missing == 2L && k$n_base == 7L)
  W$ls[W$arm == "F1b-m" & W$uid == "u03"] <- NA_real_; W$ls[W$arm == "G3" & W$uid == "u03"] <- NA_real_
  k <- kum_record_counts(W, "own_pool3", "true")
  kt_ok("a unit without a score of F1b-m is not in the count", k$n == 39L && k$missing == 2L)
  W$arm <- paste0(W$arm, "+default")
  kt_ok("the default rate reads the '+default' arms", kum_record_counts(W, "own_pool3", "default")$missing == 2L)
})

quit(status = as.integer(kt_done() > 0L))
