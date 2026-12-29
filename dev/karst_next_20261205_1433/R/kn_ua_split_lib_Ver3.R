# kn_ua_split_lib_Ver3.R -- line UA, step 0.3, version 3: the pilot and held-out base landscapes, drawn per base seed. Author: main session of line UA.
# Version 2 (never run on real tables) with the points S1 to S5, R1, R2 and R6 of log/UA_0.3_audit.md; the draw itself is unchanged.
# Replaces the draw of R/kn_ua_split.R (version 1, never run on real tables). Why: an event landscape and the driver-free control that share a base seed are one base landscape; version 1 drew
# them apart, so a base could be pilot in one group and held out in another. Tao's decision: see log/UA_MAIN.md (option A; the numbers are KUA2_STRATA and KUA2_OWN_SLOTS below).
# Source AFTER R/kn_ua_lib_Ver2.R. Sourcing runs nothing. Pure functions of the data-set table; no random numbers; no score, no truth.
# Reused unchanged from R/kn_ua_lib_Ver2.R: kua_split_input, kua_split_bases (coupled groups), kua_eligible, kua_fill_slot, kua_pilot, kua_cross, kua_background, kua_sha_text.
# kua_pilot() looks up KUA_SLOTS and kua_slots() when it is called; this file replaces those two (coupled and control slots as before, `pool3` new). Another number of pilot bases needs KUA2_STRATA AND a new slot rule:
# kua2_check_slots() refuses a pilot table that does not have 120, 180, 30, 30 slots.
# Bases whose control has a readable forecast go first. That acts in one stratum only, G at lit3: there pilot and held-out bases differ by whether the default method gives a forecast, not by chance.
# `oracle_K0_unit_day` = the stored score unit of default KARST has status ok on at least one day: the forecast exists on that day and the target record keeps the day as one that can be scored. No score value, no true value.

KUA2 <- list(own_key = "UA|split|own|", max_attempts = 20L,
             files = c("ua_split_bases.tsv", "ua_pilot_360.tsv", "ua_cross_pilot.tsv", "ua_cross_heldout.tsv", "ua_cross_eligible.tsv", "ua_tables_manifest.tsv"))
# Own base landscapes: background (of the condition) x rate. Pilot and held-out numbers.
KUA2_STRATA <- data.frame(background = rep(c("G", "MG"), each = 3L), rate = rep(c("lit1", "lit2", "lit3"), 2L),
                          n_pilot = c(2L, 2L, 2L, 2L, 2L, 2L), n_heldout = c(2L, 1L, 2L, 2L, 2L, 2L), stringsAsFactors = FALSE)
KUA2_COUPLED <- KUA_STRATA[KUA_STRATA$group %in% c("stageC_old", "stageC_new"), , drop = FALSE]
KUA2_CONTROL <- c(G = "bg-G", MG = "bg-MG")
KUA2_OWN_SLOTS <- 10L
KUA_SLOTS <- c(pool3 = KUA2_OWN_SLOTS, stageC_old = 30L, `bg-G` = 5L, `bg-MG` = 5L)
if (!exists("kua_slots_v1", inherits = FALSE)) kua_slots_v1 <- kua_slots               # sourced twice: the first version stays
KUA2_WANT_SLOTS <- c(pool3 = 120L, stageC_old = 180L, `bg-G` = 30L, `bg-MG` = 30L)
# The columns the draw may see; everything else of the inventory (among it the level ratio and the class by the true landscape) is dropped before the draw.
KUA2_COLUMNS <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "which", "ua_group", "group", "level", "event", "twin", "rate_id", "generator", "design_id", "n_tp", "beta_own", "split",
                  "oracle_K0_done", "oracle_K0_unit_day", "default_K0_unit_day")

# The ten slots of a pilot base with an event: each interval x depth once, the landscape group by a Latin square that shifts with the base's place `p` (0-based), so each group has three; the
# tenth slot takes interval and depth in turn over the bases and the group after the one that cell already has.
kua2_own_slots <- function(p) {
  cell <- function(a, b) (a - 1L + b - 1L + p) %% 3L
  g <- expand.grid(b = 1:3, a = 1:3)
  a10 <- p %% 3L + 1L; b10 <- (p %/% 3L) %% 3L + 1L
  data.frame(interval = c(g$a, a10), depth = c(g$b, b10), lgroup = KUA$own_groups[c(cell(g$a, g$b), (cell(a10, b10) + 1L) %% 3L) + 1L],
             level = NA_character_, event = NA_character_, generator = NA_character_, stringsAsFactors = FALSE)
}
kua_slots <- function(group, p, sims) if (group == "pool3") kua2_own_slots(as.integer(p)) else kua_slots_v1(group, p, sims)

# One row per own base seed: background, rate, whether its control has a true-rate default forecast on at least one day (`control_readable`).
kua2_own_bases <- function(d) {
  own <- d[d$ua_group %in% c("pool3", unname(KUA2_CONTROL)) & d$rate_id %in% KUA$own_rates, , drop = FALSE]
  el <- kua_eligible(own)
  one <- function(x, what, s) { x <- unique(x); if (length(x) != 1L || is.na(x)) kua_defect(sprintf("base %s has no single %s", s, what)); x }
  rows <- lapply(sort(unique(as.character(own$base_seed)), method = "radix"), function(s) {
    x <- own[as.character(own$base_seed) == s, , drop = FALSE]
    bg <- one(kua_background(x$condition_id), "background", s); rate <- one(as.character(x$rate_id), "rate", s)
    if (!setequal(unique(x$ua_group), c("pool3", KUA2_CONTROL[[bg]]))) kua_defect(sprintf("base %s does not have both the event landscapes and the control of its background", s))
    data.frame(base_seed = s, background = bg, rate = rate, control_readable = any(el$ua_group == KUA2_CONTROL[[bg]] & as.character(el$base_seed) == s),
               event_readable = any(el$ua_group == "pool3" & as.character(el$base_seed) == s), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# The joint draw. Within a stratum: bases with a readable control first, then by the SHA-256 of `UA|split|own|<background>-<rate>|<base_seed>` (from the second attempt on with `|<attempt>` at the end).
kua2_draw_own <- function(b, attempt = 1L, strata = KUA2_STRATA) {
  b$stratum <- paste(b$background, b$rate, sep = "-")
  want <- paste(strata$background, strata$rate, sep = "-")
  if (!setequal(unique(b$stratum), want)) kua_defect("the strata of the own bases are not the expected ones")
  b$hash <- kua_sha_text(paste0(KUA2$own_key, b$stratum, "|", b$base_seed, if (attempt > 1L) paste0("|", attempt) else ""))
  b$ua_half <- NA_character_
  for (i in seq_along(want)) {
    k <- which(b$stratum == want[i])
    if (length(k) != strata$n_pilot[i] + strata$n_heldout[i]) kua_defect(sprintf("stratum %s holds %d bases, not %d", want[i], length(k), strata$n_pilot[i] + strata$n_heldout[i]))
    k <- k[order(!b$control_readable[k], b$hash[k], method = "radix")]
    b$ua_half[k] <- ifelse(seq_along(k) <= strata$n_pilot[i], "pilot", "heldout")
  }
  b[order(match(b$stratum, want), b$ua_half != "pilot", !b$control_readable, b$hash, method = "radix"), , drop = FALSE]
}

# All bases with their half, in the format kua_pilot() and kua_cross() take: one row per data group and base.
kua2_bases <- function(d, attempt = 1L, strata = KUA2_STRATA) {
  d <- kua_split_input(d)
  own <- kua2_draw_own(kua2_own_bases(d), attempt, strata)
  own_rows <- do.call(rbind, lapply(c("pool3", unname(KUA2_CONTROL)), function(g) {
    x <- if (g == "pool3") own else own[KUA2_CONTROL[own$background] == g, , drop = FALSE]
    data.frame(group = g, stratum = x$stratum, base_seed = x$base_seed, rate_or_level_set = x$rate, simulators = vapply(x$base_seed, function(s)
      paste(sort(unique(d$generator[d$ua_group == g & as.character(d$base_seed) == s]), method = "radix"), collapse = ";"), ""),
      hash = x$hash, ua_half = x$ua_half, control_readable = ifelse(x$control_readable, "yes", "no"), event_readable = ifelse(x$event_readable, "yes", "no"), stringsAsFactors = FALSE)
  }))
  cpl <- kua_split_bases(d[d$ua_group %in% KUA2_COUPLED$group, , drop = FALSE], KUA2_COUPLED)
  cpl <- cpl[, c("group", "stratum", "base_seed", "rate_or_level_set", "simulators", "hash", "ua_half")]
  cpl$control_readable <- NA_character_; cpl$event_readable <- NA_character_
  out <- rbind(own_rows, cpl)
  half_of <- tapply(out$ua_half, out$base_seed, function(h) length(unique(h)))
  if (any(half_of != 1L)) kua_defect("a base seed is in two halves")
  out$attempt <- attempt
  rownames(out) <- NULL
  out
}

# kua_cross with the number of bases behind each count (`bases_in_half`): a reading needs 6 bases, not 6 data sets.
kua2_cross <- function(d, bases, half, pilot = NULL) {
  x <- kua_cross(d, bases, half, pilot)
  d <- kua_split_input(d)
  dp <- kua_design_parts(d$design_id)
  d <- d[!is.na(dp$a) & d$rate_id %in% KUA$own_rates, , drop = FALSE]
  margins <- c(rate = "rate_id", lgroup = "group", level = "level", event = "event", simulator = "generator", design = "design_id")
  val <- function(v) ifelse(is.na(v), "-", as.character(v))
  x$bases_in_half <- vapply(seq_len(nrow(x)), function(i) {
    bs <- bases$base_seed[bases$group == x$group[i] & bases$ua_half == half]
    k <- d$ua_group == x$group[i] & as.character(d$base_seed) %in% bs & val(d[[margins[[x$margin[i]]]]]) == x$value[i]
    length(unique(as.character(d$base_seed[k])))
  }, 0L)
  x
}

# Draws until no margin cell (kua_cross on the planned data sets) that the whole group fills is empty in a half; at most KUA2$max_attempts.
kua2_draw <- function(d, strata = KUA2_STRATA) {
  for (t in seq_len(KUA2$max_attempts)) {
    bases <- kua2_bases(d, t, strata)
    miss <- do.call(rbind, lapply(c("pilot", "heldout"), function(h) { x <- kua_cross(d, bases, h); x <- x[x$miss == "yes", , drop = FALSE]; if (nrow(x)) cbind(half = h, x[, c("group", "margin", "value")]) }))
    if (is.null(miss)) return(list(bases = bases, attempt = t))
  }
  kua_defect(sprintf("no draw without an empty margin in %d attempts; empty in the last one: %s", KUA2$max_attempts, paste(miss$half, miss$group, miss$margin, miss$value, collapse = "; ")))
}
kua2_check_slots <- function(pilot, want = KUA2_WANT_SLOTS) {
  got <- vapply(names(want), function(g) sum(pilot$ua_group == g), 0L)
  if (!identical(got, want) || nrow(pilot) != sum(want)) kua_defect(paste("refused: the pilot table does not have", paste(want, collapse = ", "), "slots but", paste(got, collapse = ", ")))
  invisible(TRUE)
}

# The same counts on the data sets that have a true-rate default forecast; beside, never a reason to draw again.
kua2_cross_eligible <- function(d, bases) {
  e <- kua_eligible(kua_split_input(d))
  do.call(rbind, lapply(c("pilot", "heldout"), function(h) { x <- kua2_cross(e[, setdiff(names(e), c("a", "b")), drop = FALSE], bases, h); cbind(half = h, x[, names(x) != "drawn"], stringsAsFactors = FALSE) }))
}
