# Step 3: the fit configurations of the development arrays (W3.4m). One place for every argument name of the
# step-3 forms: W3.2's patches (log/W3.2.md) decide the final names; until then these are the design notes' names
# (step3/design/NOTE_P0.md, NOTE_P1.md). A rename is one edit in s3_form_args().
#
# Configurations (config id; data sets; base rows of step 1 they are built on):
#   comparators, refitted with lib_s3 (same config id, args and key as step 1, so the fit stream is the same):
#     A0 (780: TB-D 612 + TB-O development 168), A1 (307 driver data sets), B7b.A0 (307), B7.A0 (307)
#   P0 forms K0a, K0b, K0c, and the search control A0s (default initial state on the 780; the forms also under B7b and B7):
#     <F> (780), <F>.B7b (307), <F>.B7 (307)       A0s: 780 only
#   P1 forms K1a, K1a_wide:   <F> (780, A0 base), <F>.A1 (307, A1 base)
#   K1d (output option unseen_range) is added to the tasks of TB-D with config A0, A1, K1a, K1a.A1, K1a_wide,
#   K1a_wide.A1; it is kept OUT of the key and seed (column extra_hex), so a comparator's fit stream equals step 1's.

# Step-3 arrays, in the order of the plan's order of work (plan 12; SUMMARY 7, point 4).
s3_arrays <- function() c("s3_comp", "s3_cal", "s3_K0a", "s3_K0b", "s3_K0c", "s3_A0s", "s3_K1a", "s3_K1a_wide")

s3_form_ids <- function() c("K0a", "K0b", "K0c", "A0s", "K1a", "K1a_wide")

# The arguments each form adds to its base arguments. Names marked (?) are not fixed by the notes.
s3_form_args <- function(form) {
  switch(form,
    K0a = list(coefficient_prior = "student", coefficient_df = 5),                       # NOTE_P0 3.1: nu = 5, dosage and curvature groups
    K0b = list(coefficient_scales = "chromosome",                                        # NOTE_P0 4.1
               control = list(eval.max = 1000L, iter.max = 500L)),                       # the task passes nlminb's limits (W3.2, 2026-12-06)
    K0c = list(driver_screen = list(threshold = Inf, candidates = 3L, max = 3L, keep_path = TRUE)),   # NOTE_P0 5.1; development: threshold = Inf
    A0s = list(scale_search = "two_starts"),                                             # W3.2: c("single", "two_starts", "second_start"); runs alone
    K1a = list(initial_pool = "majors"),                                                 # NOTE_P1 2.1
    K1a_wide = list(initial_pool = "later"),                                             # NOTE_P1 P1-1 ("later" = the wide pool)
    stop("unknown form ", form, call. = FALSE))
}
s3_k1d_args <- function() list(unseen_range = TRUE)                                      # NOTE_P1 5.1

# The arguments fit_sparse_joint() of lib_s3 must have (hpc/s3_env.sh repeats the list).
s3_required_arguments <- function() {
  unique(c(names(s3_form_args("K0a")), names(s3_form_args("K0b")), names(s3_form_args("K0c")), names(s3_form_args("A0s")),
           names(s3_form_args("K1a")), names(s3_k1d_args())))
}

# Which base step-1 configuration a step-3 configuration is built on, and the data sets it runs on.
#   comparators: kind "comp"; forms: base config of step 1 and the suffix of the step-3 config id.
s3_config_defs <- function() {
  d <- function(config, kind, form, base, suffix) data.frame(config = config, kind = kind, form = form, base_config = base, suffix = suffix, stringsAsFactors = FALSE)
  comp <- rbind(d("A0", "comp", "", "A0", ""), d("A1", "comp", "", "A1", ""), d("B7b.A0", "comp", "", "B7b.A0", ""), d("B7.A0", "comp", "", "B7.A0", ""))
  p0 <- do.call(rbind, lapply(c("K0a", "K0b", "K0c"), function(f)
    rbind(d(f, "form", f, "A0", ""), d(paste0(f, ".B7b"), "form", f, "B7b.A0", ".B7b"), d(paste0(f, ".B7"), "form", f, "B7.A0", ".B7"))))
  a0s <- d("A0s", "form", "A0s", "A0", "")
  p1 <- do.call(rbind, lapply(c("K1a", "K1a_wide"), function(f) rbind(d(f, "form", f, "A0", ""), d(paste0(f, ".A1"), "form", f, "A1", ".A1"))))
  out <- rbind(comp, p0, a0s, p1)
  rownames(out) <- NULL
  out
}

# Configurations that also carry K1d (TB-D only: the check against the truth needs the truth).
s3_k1d_configs <- function() c("A0", "A1", "K1a", "K1a.A1", "K1a_wide", "K1a_wide.A1")

# Array of a task. K0c on TB-O development core (the calibration of T) is its own array and runs first.
s3_array_of <- function(config, set_key, scenario_role) {
  if (config %in% c("A0", "A1", "B7b.A0", "B7.A0")) return("s3_comp")
  form <- sub("\\.(B7b|B7|A1)$", "", config)
  if (form == "K0c" && config == "K0c" && set_key == "tbo" && identical(scenario_role, "core")) return("s3_cal")
  paste0("s3_", form)
}

# Per-array first memory tier and per-task time (hpc/s3_env.sh reads the same numbers through scripts/s3_env_table.R-free awk:
# they are repeated there as shell functions; keep both in step).
s3_array_resources <- function() {
  data.frame(array = s3_arrays(),
             first_memory = c("8G", "16G", "8G", "8G", "16G", "8G", "8G", "8G"),
             time_limit = c("08:00:00", "12:00:00", "08:00:00", "12:00:00", "12:00:00", "08:00:00", "08:00:00", "08:00:00"),
             stringsAsFactors = FALSE)
}

# Time multipliers of the notes (NOTE_P0 7.1, SUMMARY 6): fits per task and relative time.
s3_time_multiplier <- function(config) {
  form <- sub("\\.(B7b|B7|A1)$", "", config)
  switch(form, K0a = 1, K0b = 3, K0c = 10, A0s = 2, K1a = 1, K1a_wide = 1.2, 1)
}
