# Step 3 of the beyond-prior study, plan section 8.4: the combination stage. One combination,
# C1 = K0c + K1a_wide @A0 (array s3_C1, table results/step3/dev/tasks_84.tsv). From C1's records and the
# development per-data-set outputs to the checks O-1, O-2, O-3 and the rule of 8.4 (PLAN_Ver4.md 8.3-8.5,
# section 6 statistics, log 2026-12-06 04:28 rulings, Tao's choice (b) of 11:43 and its extension of 13:03;
# brief W3.6s; main-session rulings on W3.6s's questions, log/W3.6s.md). Written by W3.6s (claude-opus-5-5).
#
# Needs R/bp_measures.R, R/bp_analyse.R and R/s3_analyse.R sourced first (none of them is changed here).
#
#   Per data set  s84_dataset_task(): s3_dataset_task() on the data set's A0 row and its C1 row (C1 given to it
#                 as a K0c row, so its path is read by the same code as K0c's), then C1's path labels renamed
#                 "C1.S<s>@A0"; plus C1's pool level per path stage.
#   Collect       s84_collect(): C1 read at the frozen T with s3_k0c_apply() (the K0c reader), the development
#                 labels A0, K0c@A0 (read at T), K1a_wide@A0 from their existing per-data-set outputs; O-1 (s3_c3),
#                 O-2 (s84_o2), O-3 (s3_na, s3_nb, s3_nc, s3_nd with the time part of N-c reported only), the
#                 tables reported beside, and the rule (s84_rule).

# ---- 0. Constants ------------------------------------------------------------------------------------------

s84_config <- "C1"
s84_label <- "C1@A0"
s84_components <- c("K0c", "K1a_wide")         # its single candidates, labels <form>@A0
s84_dev_labels <- c("A0", "K0c@A0", paste0("K0c.S", 0:3, "@A0"), "K1a_wide@A0")
s84_dev_expected <- c("A0", "K0c@A0", "K1a_wide@A0")

# s3_rules plus 8.4's numbers. N-c's median-time part is reported only for K0c and for every configuration
# containing K0c (Tao 2026-12-06 11:43, choice b; extended 13:03 to combinations).
s84_rules <- utils::modifyList(s3_rules, list(
  nc_time_reported_only = c("K0c", "C1"),
  o2_gain = 0.03,                # O-2: median paired gain over the better part >= 0.03
  o2_floor = -0.01,              # O-2: exact 2.5% point strictly above -0.01
  inputs_tol = 1e-9))            # Q3 ruling: recomputed part G-b medians against inputs_8_4.tsv

# ---- 1. Per data set ---------------------------------------------------------------------------------------

s84_to_k0c <- function(x) sub("^C1[.]S([0-3])@", "K0c.S\\1@", x)
s84_to_c1 <- function(x) sub("^K0c[.]S([0-3])@", "C1.S\\1@", x)

# C1's pool per path stage: the level (mu), level_sd and pooled count of every reached stage's fit, read from
# its extract (diagnostics_extra$initial_pool), and the returned fit's forms$pool (= stage 0 at threshold Inf).
s84_pool_rows <- function(raw, dataset_id, label = s84_label) {
  if (is.null(raw) || !identical(as.character(raw$status), "ok")) return(NULL)
  g <- function(ip, nm) if (!is.null(ip) && nm %in% names(ip)) as.numeric(ip[[nm]]) else NA_real_
  p <- s3_k0c_path(raw)
  rows <- list()
  for (s in 0:3) {
    e <- if (length(p) >= s + 1L) p[[s + 1L]] else NULL
    if (!s3_k0c_reached(e)) next
    ip <- e$extract$diagnostics_extra$initial_pool
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = dataset_id, label = label, stage = as.character(s), level = g(ip, "level"),
                                            level_sd = g(ip, "level_sd"), n_pooled = g(ip, "pooled"), stringsAsFactors = FALSE)
  }
  pl <- raw$forms$pool
  if (!is.null(pl)) {
    ip <- pl$initial_pool
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = dataset_id, label = label, stage = "returned",
                                            level = as.numeric(pl$level %||% pl$mu %||% g(ip, "level")),
                                            level_sd = g(ip, "level_sd"), n_pooled = g(ip, "pooled"), stringsAsFactors = FALSE)
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# Everything per data set for C1. `a0_path`: the data set's A0 record (development array s3_comp), read so that
# the kinds of pair come from A0's domain as for every other label (bp_dataset_task); `c1_path`: its C1 record.
# C1 is passed to s3_dataset_task() as a K0c row (label C1@A0, base A0): its path fits become "K0c.S<s>@A0",
# renamed here to "C1.S<s>@A0". K0c's path is read only with T frozen (k0c_frozen = TRUE).
s84_dataset_task <- function(ds, set, a0_path, c1_path, k0c_frozen = TRUE, read_raw = NULL, rules = s84_rules) {
  if (!isTRUE(k0c_frozen)) stop("C1's path is read only with K0c's T frozen.", call. = FALSE)
  if (is.null(read_raw)) read_raw <- function(p) if (!is.na(p) && file.exists(p)) readRDS(p) else NULL
  rows <- data.frame(label = c("A0", s84_label), variant = c("A0", "K0c"), base = c("", "A0"), path = c(a0_path, c1_path),
                     stringsAsFactors = FALSE)
  res <- s3_dataset_task(ds, set, rows, k0c_frozen = TRUE, read_raw = read_raw, rules = rules)
  if (!is.null(res$fits)) {
    res$fits$label <- s84_to_c1(res$fits$label)
    res$fits$fit_label <- s84_to_c1(res$fits$fit_label)
  }
  if (!is.null(res$values)) res$values$label <- s84_to_c1(res$values$label)
  if (!is.null(res$scales)) res$scales$label <- s84_to_c1(res$scales$label)
  res$pool84 <- s84_pool_rows(read_raw(c1_path), ds$dataset_id)
  res$config <- s84_config
  res
}

# ---- 2. Inputs: staleness, the development table -----------------------------------------------------------

# A per-data-set output is stale when an input file's MD5 differs from the one stored when the task ran (as
# scripts/s3_analysis.R `collect`). Returns the data set ids of the stale outputs.
s84_stale <- function(results) {
  md5 <- function(p) vapply(p, function(x) if (!is.na(x) && file.exists(x)) unname(tools::md5sum(x)) else NA_character_, character(1),
                            USE.NAMES = FALSE)
  ids <- character()
  for (r in results) if (is.null(r$inputs) || !identical(md5(r$inputs$path), r$inputs$md5)) ids <- c(ids, r$info$dataset_id %||% NA_character_)
  ids
}

# inputs_8_4.tsv of the development collect, with `chosen` as logical.
s84_read_inputs <- function(path) {
  x <- utils::read.delim(path, stringsAsFactors = FALSE)
  x$chosen <- as.logical(x$chosen)
  x$Gb_a <- as.numeric(x$Gb_a)
  x
}

# The better part(s) of C1: the component(s) with the largest timing-(a) G-b median in inputs_8_4.tsv. On an
# exact tie every tied part is returned (ruling Q1: O-2 must pass against all of them).
s84_better_parts <- function(inputs84, components = s84_components) {
  x <- inputs84[inputs84$form %in% components, , drop = FALSE]
  if (!all(components %in% x$form)) stop("inputs_8_4.tsv lacks a component of C1: ", paste(setdiff(components, x$form), collapse = ", "), call. = FALSE)
  if (any(!is.finite(x$Gb_a))) stop("inputs_8_4.tsv has no finite timing-(a) G-b median for: ", paste(x$form[!is.finite(x$Gb_a)], collapse = ", "), call. = FALSE)
  x$form[x$Gb_a == max(x$Gb_a)]
}

# ---- 3. The checks -------------------------------------------------------------------------------------------

# O-2: paired gain of C1 over a part on G-b's cell and measure in timing (a) (driver part of M1, pooled x1.3 + x2,
# P-A; the cell s3_gb reads): median >= 0.03 and exact 2.5% point > -0.01. Deciding rows against the better
# part(s); the other part's row beside.
s84_o2 <- function(ctx, inputs84, label = s84_label, form = s84_config, components = s84_components, decides = TRUE) {
  r <- ctx$rules
  better <- s84_better_parts(inputs84, components)
  cell <- s3_cell(ctx$driver_cells, "a", r$pooled, "P-A")
  out <- list()
  for (p in components) {
    st <- s3_cell_paired(ctx, cell, label, paste0(p, "@A0"), "driver_part_all")
    row <- s3_row("O-2", form, if (p %in% better) "gain over the better part" else "gain over the other part (beside)", label, paste0(p, "@A0"),
                  "driver_part_all", "paired_difference", cell %||% list(timing = "a", effect = r$pooled, test = "P-A"), st, r$o2_gain,
                  "median >= 0.03 and ci_low > -0.01", st$median >= r$o2_gain - r$eps && st$ci_low > r$o2_floor, decides && p %in% better)
    row$comparator_value <- inputs84$Gb_a[match(p, inputs84$form)]   # the part's development G-b median (why it is or is not the better)
    out[[length(out) + 1L]] <- row
  }
  do.call(rbind, out)
}

# Pass of a set of rows: at least one deciding row, every deciding row passes. Status: pass / fail / not evaluable.
s84_all_pass <- function(x) !is.null(x) && nrow(x) > 0 && any(x$decides) && all(x$pass[x$decides])
s84_status <- function(x) {
  if (s84_all_pass(x)) return("pass")
  d <- x[x$decides, , drop = FALSE]
  if (any(d$status == "fail")) "fail" else "not evaluable"
}

# All rows for C1 in one context: O-1, O-2, O-3 (deciding), and beside: G-c, G-a, G-b against A0. Each row gets a
# `check` column. Returns rows and the summary (O1, O2, O3, their status, the failing deciding rows).
s84_criteria <- function(ctx, inputs84, label = s84_label, form = s84_config) {
  tag <- function(x, check) { x$check <- check; x }
  o1 <- tag(s3_c3(ctx, form, label, decides = TRUE, criterion = "O-1"), "O-1")
  o2 <- tag(s84_o2(ctx, inputs84, label, form), "O-2")
  o3 <- tag(rbind(s3_na(ctx, form, label), s3_nb(ctx, form, label), s3_nc(ctx, form, label), s3_nd(ctx, form, label)), "O-3")
  beside <- tag(rbind(s3_gc(ctx, form, label, decides = FALSE), s3_ga(ctx, form, label, decides = FALSE),
                      s3_gb(ctx, form, label, decides = FALSE)), "beside")
  rows <- rbind(o1, o2, o3, beside)
  # The failing deciding rows: the failed ones listed first, then the not evaluable ones (at most 8 listed in all).
  fails <- function(x) { d <- x[x$decides & !x$pass, , drop = FALSE]
    if (!nrow(d)) return("")
    d <- d[order(d$status != "fail"), , drop = FALSE]
    txt <- unique(sprintf("%s %s %s%s: %s", d$criterion, d$part, d$measure,
      ifelse(is.na(d$timing), "", paste0(" ", d$timing, " ", d$effect, " ", d$cell)), d$status))
    paste0(sprintf("%d failed, %d not evaluable: ", sum(d$status == "fail"), sum(d$status != "fail")),
           paste(head(txt, 8), collapse = "; "), if (length(txt) > 8) sprintf("; ... (%d more)", length(txt) - 8) else "") }
  summary <- data.frame(check = c("O-1", "O-2", "O-3"), pass = c(s84_all_pass(o1), s84_all_pass(o2), s84_all_pass(o3)),
                        status = c(s84_status(o1), s84_status(o2), s84_status(o3)),
                        n_deciding_rows = c(sum(o1$decides), sum(o2$decides), sum(o3$decides)),
                        failing = c(fails(o1), fails(o2), fails(o3)), stringsAsFactors = FALSE)
  o3s <- vapply(c("N-a", "N-b", "N-c", "N-d"), function(k) s84_all_pass(o3[o3$criterion == k, , drop = FALSE]), logical(1))
  list(rows = rows, summary = summary, o3_parts = o3s)
}

# ---- 4. The rule ---------------------------------------------------------------------------------------------

# 8.4: C1 passes O-1, O-2 and O-3 -> C1. Otherwise the single candidate with the largest timing-(a) G-b median
# (inputs_8_4.tsv) among those that passed 8.2 and 8.3 (rows with chosen = TRUE), with the reason why C1 was not
# kept. Exactly one configuration; an exact tie between single candidates is not broken here (named NA, flagged).
s84_rule <- function(summary, inputs84, gb_c1 = NA_real_, components = s84_components) {
  passed <- setNames(summary$pass, summary$check)
  all_ok <- all(passed[c("O-1", "O-2", "O-3")] %in% TRUE)
  why <- if (all_ok) "" else paste(sprintf("%s %s: %s", summary$check[!summary$pass], summary$status[!summary$pass],
                                          summary$failing[!summary$pass]), collapse = " | ")
  base <- data.frame(O1 = passed[["O-1"]], O2 = passed[["O-2"]], O3 = passed[["O-3"]], C1_Gb_a = gb_c1, stringsAsFactors = FALSE)
  if (all_ok) return(cbind(data.frame(configuration = s84_config, components = paste(components, collapse = "+"), base_setting = "A0",
                                      kind = "combination", Gb_a = gb_c1, reason = "C1 passes O-1, O-2 and O-3: C1 goes to confirmation",
                                      why_not_C1 = "", stringsAsFactors = FALSE), base))
  cand <- inputs84[inputs84$chosen %in% TRUE & is.finite(inputs84$Gb_a), , drop = FALSE]
  if (!nrow(cand)) return(cbind(data.frame(configuration = NA_character_, components = NA_character_, base_setting = NA_character_,
                                           kind = "none", Gb_a = NA_real_, reason = "C1 not kept and no single candidate passed 8.2 and 8.3",
                                           why_not_C1 = why, stringsAsFactors = FALSE), base))
  top <- cand[cand$Gb_a == max(cand$Gb_a), , drop = FALSE]
  if (nrow(top) > 1L) return(cbind(data.frame(configuration = NA_character_, components = paste(top$form, collapse = ","), base_setting = "A0",
                                              kind = "tie", Gb_a = top$Gb_a[[1L]],
                                              reason = "C1 not kept; single candidates tie on the timing-(a) G-b median: the main session must rule",
                                              why_not_C1 = why, stringsAsFactors = FALSE), base))
  cbind(data.frame(configuration = top$form, components = top$form, base_setting = "A0", kind = "single candidate", Gb_a = top$Gb_a,
                   reason = sprintf("C1 not kept; the single candidate with the largest timing-(a) G-b median among those that passed 8.2 and 8.3 (%s)",
                                    paste(sprintf("%s %.4f", cand$form, cand$Gb_a), collapse = ", ")),
                   why_not_C1 = why, stringsAsFactors = FALSE), base)
}

# ---- 5. Beside: moves, mu, health ---------------------------------------------------------------------------

# C1 read at T with the K0c reader: C1's path labels are given to s3_k0c_apply() under K0c's names (only C1's
# rows are in the frames, so nothing collides), then renamed back.
s84_apply_c1 <- function(values, fits, k0c, info, T, rules = s84_rules) {
  values$label <- s84_to_k0c(values$label)
  fits$label <- s84_to_k0c(fits$label)
  fits$fit_label <- s84_to_k0c(fits$fit_label)
  ap <- s3_k0c_apply(values, fits, k0c, info, T, rules)
  ap$values$label <- s84_to_c1(ap$values$label)
  ap$fits$label <- s84_to_c1(ap$fits$label)
  ap$fits$fit_label <- s84_to_c1(ap$fits$fit_label)
  ap
}

# The screen's moves of C1 against K0c's, per data set and per group (TB-O class, TB-D controls per timing,
# TB-D driver timing x effect x test).
s84_moves <- function(read_c1, read_k0c, info) {
  if (is.null(read_c1) || !nrow(read_c1)) return(list(rows = NULL, groups = NULL))
  k <- if (is.null(read_k0c)) read_c1[0, ] else read_k0c
  m <- merge(read_c1[c("dataset_id", "stage", "moved", "n_moved", "moved_driver", "moved_other", "seconds_at_T")],
             k[c("dataset_id", "stage", "moved", "n_moved", "moved_driver", "moved_other", "seconds_at_T")], by = "dataset_id", all.x = TRUE,
             suffixes = c("_C1", "_K0c"))
  m$same_stage <- m$stage_C1 == m$stage_K0c
  m$same_set <- ifelse(is.na(m$moved_K0c), NA, m$moved_C1 == m$moved_K0c)
  m <- merge(m, info[c("dataset_id", "set", "role", "timing", "scenario_class", "test", "effect")], by = "dataset_id")
  m$group <- ifelse(m$set == "TB-O", paste("TB-O", m$scenario_class), ifelse(m$role == "control", paste("TB-D controls", m$timing),
                    ifelse(is.na(m$test), paste("TB-D driver", m$timing, "no test"), paste("TB-D driver", m$timing, m$effect, m$test))))
  g <- do.call(rbind, lapply(split(m, m$group), function(x) data.frame(group = x$group[[1L]], n = nrow(x), n_with_K0c = sum(!is.na(x$stage_K0c)),
    share_moved_C1 = mean(x$n_moved_C1 > 0), share_moved_K0c = mean(x$n_moved_K0c > 0, na.rm = TRUE),
    share_moved_driver_C1 = mean(x$moved_driver_C1 %in% TRUE), share_moved_driver_K0c = mean(x$moved_driver_K0c %in% TRUE),
    share_moved_other_C1 = mean(x$moved_other_C1 %in% TRUE), share_moved_other_K0c = mean(x$moved_other_K0c %in% TRUE),
    share_same_stage = mean(x$same_stage, na.rm = TRUE), share_same_set = mean(x$same_set, na.rm = TRUE),
    median_seconds_at_T_C1 = stats::median(x$seconds_at_T_C1, na.rm = TRUE), median_seconds_at_T_K0c = stats::median(x$seconds_at_T_K0c, na.rm = TRUE),
    stringsAsFactors = FALSE)))
  rownames(g) <- NULL
  list(rows = m, groups = g)
}

# mu of C1 (at the stage read at T, and at S_0) against K1a_wide@A0's, per data set and per group.
s84_mu <- function(pool84, read_c1, pool_dev, info) {
  if (is.null(pool84) || !nrow(pool84) || is.null(read_c1)) return(list(rows = NULL, groups = NULL))
  ids <- unique(read_c1$dataset_id)
  pick <- function(id, st) { x <- pool84[pool84$dataset_id == id & pool84$stage == st, , drop = FALSE]; if (nrow(x)) x[1L, ] else NULL }
  kw <- if (!is.null(pool_dev)) pool_dev[pool_dev$label == "K1a_wide@A0", , drop = FALSE] else NULL
  rows <- do.call(rbind, lapply(ids, function(id) {
    s <- read_c1$stage[read_c1$dataset_id == id][[1L]]
    a <- pick(id, as.character(s)); z <- pick(id, "0")
    w <- if (!is.null(kw)) kw[kw$dataset_id == id, , drop = FALSE] else NULL
    data.frame(dataset_id = id, stage_at_T = s, mu_C1_at_T = a$level %||% NA_real_, n_pooled_C1_at_T = a$n_pooled %||% NA_real_,
               mu_C1_S0 = z$level %||% NA_real_, mu_K1a_wide = if (!is.null(w) && nrow(w)) w$level[[1L]] else NA_real_,
               n_pooled_K1a_wide = if (!is.null(w) && nrow(w)) w$n_pooled[[1L]] else NA_real_, stringsAsFactors = FALSE)
  }))
  rows$diff_at_T <- rows$mu_C1_at_T - rows$mu_K1a_wide
  rows$S0_identical_K1a_wide <- ifelse(is.na(rows$mu_C1_S0) & is.na(rows$mu_K1a_wide), TRUE, rows$mu_C1_S0 == rows$mu_K1a_wide)
  rows <- merge(rows, info[c("dataset_id", "set", "role", "timing", "scenario_class", "test", "effect")], by = "dataset_id")
  rows$group <- ifelse(rows$set == "TB-O", paste("TB-O", rows$scenario_class), ifelse(rows$role == "control", paste("TB-D controls", rows$timing),
                       paste("TB-D driver", rows$timing)))
  g <- do.call(rbind, lapply(split(rows, rows$group), function(x) data.frame(group = x$group[[1L]], n = nrow(x),
    n_mu_both = sum(is.finite(x$diff_at_T)), median_mu_C1_at_T = stats::median(x$mu_C1_at_T, na.rm = TRUE),
    median_mu_K1a_wide = stats::median(x$mu_K1a_wide, na.rm = TRUE), median_diff_at_T = stats::median(x$diff_at_T, na.rm = TRUE),
    share_stage_moved = mean(x$stage_at_T > 0), n_S0_identical = sum(x$S0_identical_K1a_wide %in% TRUE),
    max_abs_S0_minus_K1a_wide = s3_max_or_na(abs(x$mu_C1_S0 - x$mu_K1a_wide)), stringsAsFactors = FALSE)))
  rownames(g) <- NULL
  list(rows = rows, groups = g)
}

# ---- 6. Collect ----------------------------------------------------------------------------------------------

s84_bind <- function(results, k) { x <- lapply(results, `[[`, k); x <- x[!vapply(x, is.null, TRUE)]; if (length(x)) do.call(rbind, x) else NULL }

# The 8.4 analysis. `c1_results`: s84_dataset_task() outputs; `dev_results`: the development per-data-set outputs
# (s3_dataset_task(), results/step3/dev/analysis/tasks); `expected_c1`, `expected_dev`: (dataset_id, label) rows
# that must be available (C1@A0 on every tasks_84 row; A0, K0c@A0, K1a_wide@A0 on the same data sets); `inputs84`:
# the development inputs_8_4.tsv; `T`, `k0c_state`: K0c's frozen T. `stale`: data set ids of stale outputs found by
# the caller (refuses). Refuses with missing fits (unless allow_incomplete), more than one CPU model / karst.so /
# build (unless allow_platform_mix), a stale input, T not frozen, inconsistent K0c or C1 path records (ruling Q2),
# development info or A0 values that differ between the C1 and development outputs, or recomputed part G-b medians
# that differ from inputs_8_4.tsv by more than 1e-9 (ruling Q3).
s84_collect <- function(c1_results, dev_results, expected_c1, expected_dev, inputs84, out_dir, T, k0c_state = "frozen",
                        stale = character(), inputs84_md5 = NA_character_, allow_incomplete = FALSE, allow_platform_mix = FALSE,
                        label_note = "", rules = s84_rules) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  unlink(file.path(out_dir, c("INCOMPLETE.md", "incomplete.tsv", "PLATFORM.md", "REFUSED.md", "LABEL.md")))
  stamp <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
  refuse <- function(why, extra = list()) {
    writeLines(c(sprintf("# REFUSED (%s)", stamp), "", why, "", "No rule table written."), file.path(out_dir, "REFUSED.md"))
    invisible(c(list(complete = NA, refused = TRUE, why = why), extra))
  }
  if (length(stale)) return(refuse(sprintf("Stale per-data-set outputs (inputs changed since the task ran): %s", paste(head(stale, 20), collapse = ", "))))
  if (!identical(k0c_state, "frozen") || !is.finite(T)) return(refuse(sprintf("K0c's T is not frozen (state %s): C1's path cannot be read.", k0c_state)))
  if (!length(c1_results) || !length(dev_results)) {
    writeLines(c(sprintf("# INCOMPLETE (%s)", stamp), "", "No C1 or no development task output at all. No tables written."), file.path(out_dir, "INCOMPLETE.md"))
    return(invisible(list(complete = FALSE)))
  }
  info_c <- s84_bind(c1_results, "info"); fits_c <- s84_bind(c1_results, "fits"); values_c <- s84_bind(c1_results, "values")
  k0c_c <- s84_bind(c1_results, "k0c"); pool84 <- s84_bind(c1_results, "pool84")
  info_d <- s84_bind(dev_results, "info"); fits_d <- s84_bind(dev_results, "fits"); values_d <- s84_bind(dev_results, "values")
  k0c_d <- s84_bind(dev_results, "k0c"); pool_d <- s84_bind(dev_results, "pool")
  # From the C1 outputs only C1's own labels enter the tables (A0, recomputed there for the reference domain, is
  # compared with the development A0 below; E1@A0 is A0's E1 record and is dropped).
  is_c1 <- function(l) grepl("^C1(@|[.]S[0-3]@)", l)
  a0c <- values_c[values_c$label == "A0", c("dataset_id", "measure", "value")]
  fits_c <- fits_c[is_c1(fits_c$label), , drop = FALSE]
  values_c <- values_c[is_c1(values_c$label), , drop = FALSE]
  fits_d <- fits_d[fits_d$label %in% s84_dev_labels, , drop = FALSE]
  values_d <- values_d[values_d$label %in% s84_dev_labels, , drop = FALSE]
  if (!is.null(k0c_d)) k0c_d <- k0c_d[k0c_d$label == "K0c@A0", , drop = FALSE]
  # Completeness: every expected C1 fit and every expected development fit available.
  miss <- function(exp, fits) { ka <- paste(fits$dataset_id, fits$fit_label)[fits$available %in% TRUE]; exp[!paste(exp$dataset_id, exp$label) %in% ka, , drop = FALSE] }
  missing <- rbind(miss(expected_c1, fits_c), miss(expected_dev, fits_d))
  complete <- !nrow(missing)
  if (!complete) {
    utils::write.table(missing, file.path(out_dir, "incomplete.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    writeLines(c(sprintf("# INCOMPLETE (%s)", stamp), "", sprintf("%d expected fits missing (%d C1).", nrow(missing), sum(missing$label == s84_label)),
                 if (allow_incomplete) "Tables written anyway (S3_ALLOW_INCOMPLETE): SMOKE, NOT A RESULT." else "No tables written."),
               file.path(out_dir, "INCOMPLETE.md"))
    if (!allow_incomplete) return(invisible(list(complete = FALSE, missing = missing)))
  }
  # One platform over every scored fit of the tables (C1 with its path fits, A0, K0c with its path fits, K1a_wide).
  fits_all <- rbind(fits_c, fits_d)
  plat <- bp_platform_check(fits_all)
  s3_write(plat$table, out_dir, "platform")
  if (!plat$ok) {
    writeLines(c(sprintf("# PLATFORM CHECK FAILED (%s)", stamp), "", paste("Fields:", paste(plat$problems, collapse = ", ")),
                 if (allow_platform_mix) "Tables written anyway (S3_ALLOW_PLATFORM_MIX): SMOKE, NOT A RESULT." else "No tables written."),
               file.path(out_dir, "PLATFORM.md"))
    if (!allow_platform_mix) return(invisible(list(complete = complete, platform_ok = FALSE)))
  }
  smoke <- !complete || !plat$ok
  banner <- if (smoke) "SMOKE, NOT A RESULT" else ""
  if (nzchar(label_note) || smoke) writeLines(c(if (smoke) sprintf("# SMOKE, NOT A RESULT (%s)", stamp), label_note), file.path(out_dir, "LABEL.md"))
  # The C1 outputs and the development outputs must describe the same data sets in the same way.
  common <- intersect(info_c$dataset_id, info_d$dataset_id)
  ic <- info_c[match(common, info_c$dataset_id), , drop = FALSE]; idv <- info_d[match(common, info_d$dataset_id), names(info_c), drop = FALSE]
  rownames(ic) <- rownames(idv) <- NULL
  if (!identical(ic, idv)) return(refuse("The data-set info of the C1 outputs differs from the development outputs' (stale or mismatched inputs)."))
  a0d <- values_d[values_d$label == "A0" & values_d$dataset_id %in% common, c("dataset_id", "measure", "value")]
  srt <- function(x) { x <- x[order(x$dataset_id, x$measure), , drop = FALSE]; rownames(x) <- NULL; x }
  if (!identical(srt(a0c), srt(a0d))) return(refuse("A0's values recomputed in the C1 tasks differ from the development outputs' A0 values."))
  # K0c's and C1's path records must be consistent before any reading at T (W3.3b R4; ruling Q2).
  nmis <- function(k, col) if (!is.null(k) && col %in% names(k)) sum(k[[col]] %in% TRUE | (is.numeric(k[[col]]) & k[[col]] > 0), na.rm = TRUE) else 0L
  mis <- c(C1_chosen = nmis(k0c_c, "chosen_mismatch"), C1_gain = nmis(k0c_c, "g_mismatch"), C1_eligible = nmis(k0c_c, "eligible_mismatch"),
           K0c_chosen = nmis(k0c_d, "chosen_mismatch"), K0c_gain = nmis(k0c_d, "g_mismatch"), K0c_eligible = nmis(k0c_d, "eligible_mismatch"))
  if (any(mis > 0)) return(refuse(sprintf("Path records inconsistent (%s): C1 / K0c not read at T. The main session decides (ruling Q2).",
                                          paste(names(mis), mis, sep = " ", collapse = ", "))))
  info <- info_d
  # K0c read at T on the development outputs; C1 read at T with the same reader.
  ap_d <- s3_k0c_apply(values_d, fits_d, k0c_d, info, T, rules)
  ap_c <- s84_apply_c1(values_c, fits_c, k0c_c, info, T, rules)
  values <- rbind(ap_d$values, ap_c$values)
  fits <- rbind(ap_d$fits, ap_c$fits)
  s3_write(info, out_dir, "datasets"); s3_write(fits, out_dir, "fits"); s3_write(values, out_dir, "values")
  # Q3: the parts' timing-(a) G-b medians recomputed from the development outputs must equal inputs_8_4.tsv.
  ctx <- s3_context(info, values, fits, rules, FALSE)
  parts <- do.call(rbind, lapply(s84_components, function(p) { x <- s3_gb(ctx, p, paste0(p, "@A0"), "A0", decides = FALSE); x$check <- "parts (development, recomputed)"; x }))
  pa <- parts[parts$part == "a pooled P-A", , drop = FALSE]
  tab_gb <- inputs84$Gb_a[match(pa$form, inputs84$form)]
  dgb <- abs(pa$median - tab_gb)
  # (Checked whenever every expected development fit is present; a smoke chain with C1 records missing still checks it.)
  dev_complete <- !any(missing$label != s84_label)
  if (dev_complete && (!all(is.finite(dgb)) || any(dgb > rules$inputs_tol)))
    return(refuse(sprintf("Recomputed timing-(a) G-b medians of the parts (%s) differ from inputs_8_4.tsv (%s): stale development table (ruling Q3).",
                          paste(sprintf("%s %.12g", pa$form, pa$median), collapse = ", "), paste(sprintf("%.12g", tab_gb), collapse = ", "))))
  # The checks, and the code-0 sensitivity beside (decides nothing).
  cr <- s84_criteria(ctx, inputs84)
  ctx0 <- s3_context(info, values, fits, rules, TRUE)
  cr0 <- s84_criteria(ctx0, inputs84)
  cr0$rows$decides <- FALSE
  gb_c1 <- cr$rows$median[cr$rows$criterion == "G-b" & cr$rows$part == "a pooled P-A"][[1L]]
  rule <- s84_rule(cr$summary, inputs84, gb_c1)
  rule$banner <- banner
  o <- cbind(cr$summary, banner = banner)
  o0 <- cr0$summary; o0$note <- "code-0 sensitivity (fits with convergence code 0 on both sides only): reported, decides nothing"
  s3_write(rbind(cr$rows, parts), out_dir, "criteria_84")
  s3_write(o, out_dir, "o_checks")
  s3_write(data.frame(criterion = names(cr$o3_parts), pass = unname(cr$o3_parts)), out_dir, "o3_parts")
  s3_write(cr0$rows, out_dir, "criteria_84_code0_beside")
  s3_write(o0, out_dir, "o_checks_code0_beside")
  s3_write(rule, out_dir, "rule_8_4")
  # Beside: moves, mu, fit health, landscapes lost, C1's path table.
  mv <- s84_moves(ap_c$readings, ap_d$readings, info)
  s3_write(ap_c$readings, out_dir, "c1_readings")
  s3_write(mv$rows, out_dir, "c1_moves")
  s3_write(mv$groups, out_dir, "c1_moves_by_group")
  mu <- s84_mu(pool84, ap_c$readings, pool_d, info)
  s3_write(mu$rows, out_dir, "c1_mu")
  s3_write(mu$groups, out_dir, "c1_mu_by_group")
  s3_write(pool84, out_dir, "c1_pool_by_stage")
  s3_write(k0c_c, out_dir, "c1_paths")
  hl <- c("A0", s84_label, "K0c@A0", "K1a_wide@A0")
  s3_write(bp_health_table(fits[fits$label %in% hl, , drop = FALSE], info), out_dir, "fit_health")
  s3_write(s3_landscapes_lost(ctx, s84_label), out_dir, "fit_health_landscapes_lost")
  checks <- data.frame(check = c("complete", "platform_ok", "banner", "k0c_T", "C1_records", "C1_read_at_T", "path_mismatches",
                                 "inputs_8_4_md5", "parts_Gb_a_recomputed", "parts_Gb_a_table", "parts_Gb_a_check", "better_part", "analysis_time"),
                       value = c(as.character(complete), as.character(plat$ok), banner, format(T), as.character(length(c1_results)),
                                 as.character(if (is.null(ap_c$readings)) 0L else nrow(ap_c$readings)), paste(names(mis), mis, collapse = ", "),
                                 inputs84_md5, paste(sprintf("%s %.12g", pa$form, pa$median), collapse = ", "),
                                 paste(sprintf("%s %.12g", pa$form, tab_gb), collapse = ", "),
                                 if (dev_complete) sprintf("equal within %g (max |diff| %.3g)", rules$inputs_tol, max(dgb)) else "not checked: development fits missing",
                                 paste(s84_better_parts(inputs84), collapse = ","), stamp), stringsAsFactors = FALSE)
  s3_write(checks, out_dir, "checks")
  invisible(list(complete = complete, platform_ok = plat$ok, refused = FALSE, summary = cr$summary, rule = rule, rows = cr$rows,
                 parts = parts, moves = mv, mu = mu))
}
