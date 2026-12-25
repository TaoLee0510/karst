# kn_l2d_toy_Ver2.R -- (fix round L2D_2.3_fix of kn_l2d_toy.R, which stays unchanged) code of the synthetic study L2D_TOY_v1 (line L2d, stage 2, step 2.3).
#
# Specification: design/D2d_FORM_r2.md (sha256 6e35234d0b13468acc2e34bc6dfe76f8e6cd80d3222b6af602f1f2ac756b7b3a),
# part B (B1 protocol, B2 rule, B3 budget and checks), and of part A what part B cites (A1.4, A1.6, A3.3, A3.4, A4).
# Tao's ruling (2026-12-18) carried by this code:
#   * clause 1 is judged in the reading `opp` (class opp, R3 and the four primary R4 cells). The verdict words
#     of B2.5 for U1 and U2 that count are those of the reading `opp`. The readings `plan`, `forced` and
#     `forced_opp` are computed and reported beside, exactly as B2.3 defines them. Column `in_force` of
#     l2d_toy_clauses.tsv: 1 for `opp`, 0 for the others.
#   * majors as sides (m1) in the primary cells, m0 beside. N0 is exempt from clause 1; clauses 2, 3, 4 bind it.
#   * every other default of r2 stands (v1 and v3 primary; R5 curvature share 0; net from the nearest major;
#     U2 reference and shape; information of eligible states; precondition P1, P2).
#
# Modes (one R process, no parallel workers):
#   Rscript R/kn_l2d_toy_Ver2.R --protocol [--info-file=PATH] [--key-col=] [--elig-col=] [--info-col=] [--info-scale=g|f]
#                                     [--fval-col=] [--state-col=NAME[,NAME]|none]
#       reads the information file through the split guard; writes l2d_toy_protocol.json and .sha256; nothing else.
#   Rscript R/kn_l2d_toy_Ver2.R --time
#       200 replicates of (R5, main, m1, v1); writes l2d_toy_time.txt; stops if the projection is 4 CPU-h or more.
#   Rscript R/kn_l2d_toy_Ver2.R --run
#       checks of B3.4 that need a generator, then all cells (a cell whose output exists is skipped); refuses if the
#       protocol json's sha256 changed; checks the information file's sha256 again at the end.
#   Rscript R/kn_l2d_toy_Ver2.R --rule
#       from the replicate table only: summary, precondition, clauses, checks file.
# When the file is source()d it only defines functions (the tests use it that way).

# ------------------------------------------------------------------------------------------------------------
# 0. Where things are
# ------------------------------------------------------------------------------------------------------------
.l2d_script_path <- function() {
  a <- commandArgs(FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f) == 1L && nzchar(f)) normalizePath(f, mustWork = FALSE) else NA_character_
}
.l2d_find_study <- function() {
  s <- Sys.getenv("KN_STUDY", unset = "")
  if (nzchar(s)) return(normalizePath(s, mustWork = FALSE))
  for (i in rev(seq_len(sys.nframe()))) {              # the folder of this file when it was sourced
    f <- tryCatch(sys.frame(i)$ofile, error = function(e) NULL)
    if (is.character(f) && length(f) == 1L && grepl("kn_l2d_toy_Ver2\\.R$", f))
      return(normalizePath(file.path(dirname(f), ".."), mustWork = FALSE))
  }
  p <- .l2d_script_path()
  if (!is.na(p)) return(normalizePath(file.path(dirname(p), ".."), mustWork = FALSE))
  normalizePath(getwd(), mustWork = FALSE)
}
L2D_STUDY <- .l2d_find_study()
l2d_set_study <- function(path) { assign("L2D_STUDY", normalizePath(path, mustWork = FALSE), envir = globalenv()); invisible(L2D_STUDY) }
l2d_outdir <- function() file.path(get("L2D_STUDY", envir = globalenv()), "results_local", "l2d_toy", "L2D_TOY_v1")

# ------------------------------------------------------------------------------------------------------------
# 1. Constants (B1 to B3). Every number names its source in D2d_FORM_r2.md.
# ------------------------------------------------------------------------------------------------------------
L2D <- local({
  sqrtV1 <- sqrt(0.0144^2 + 0.00980^2)                       # B1.2: v1 = sqrt(0.0144^2 + 0.00980^2)
  list(
    id = "L2D_TOY_v1",
    note = "design/D2d_FORM_r2.md",
    note_sha256 = "6e35234d0b13468acc2e34bc6dfe76f8e6cd80d3222b6af602f1f2ac756b7b3a",
    n_chr = 22L, n_side = 44L,
    L = 0.5^2,                                               # B1.6: prior variance of the level (shell_sd 0.5)
    sqrtV = c(v1 = sqrtV1, v3 = 3 * sqrtV1),                 # B1.2
    steps = c(s13 = log(1.3), s20 = log(2)),                 # B1.3 R4
    shifts = c(n1 = 0.005, n3 = 0.015),                      # B1.3 R6
    mix_dosage_share = 0.531,                                # B1.3 mixture (report 3.2), curvature share 0
    n_none = 163829L, n_units = 233460L, n_major_units = 10927L,   # B1.4
    pat = list(main = c(o = 0.628, h = 0.461), sparse = c(o = 0.856, h = 0.436)),
    major_x = 0.5,                                           # B1.4: offset of a chromosome with a major side
    s0 = 0.005,                                              # A3.4: prior SD of the net coefficient
    log_scale_mean = log(0.01), log_scale_sd = 1.5,          # B1.6, A1.1
    bound_lo = log(1e-4), bound_hi = log(0.5),               # B1.6
    ctl = list(eval.max = 200, iter.max = 150, rel.tol = 1e-10),   # B1.6
    alt_starts = list(c(0.03, 0.003, 0.01), c(0.003, 0.03, 0.01)), # B1.8 (sigma_b, sigma_q, sigma_e)
    alt_reps = 200L, alt_tol = 1e-6,                         # B1.8
    n_boot = 2000L,                                          # B2.1
    thr = list(c1 = 0.90, c2 = 1.02, c3 = 1.02, c4a = 1.02, c4b = 1, c4b_added = 1.02, c1_oppother = 1.02),
    pre = list(p1 = c(-0.858, -0.553), p2 = c(0.957, 0.988)),# B2.2
    attainable_hi = 0.90,                                    # B2.4
    cov_z = 1.96,
    time_stop_cpu_h = 4,                                     # B3.3
    n_rep = c(primary = 4000L, secondary_forced = 2000L, secondary_m0 = 500L, secondary_sparse = 500L),  # B3.1
    preds = c("U0", "U1", "U2", "N0", "LVL", "ORC"),
    forms = c("U0", "U1", "U2", "N0"),
    classes = c("inf", "opp", "none", "uninf", "opp_mm", "event_opp", "opp_other"),
    readings = c("plan", "opp", "forced", "forced_opp"),
    reading_in_force = "opp"
  )
})
L2D_K6 <- c("inf", "opp", "none", "opp_mm", "event_opp", "opp_other")
L2D_COLS <- c(paste0("n_", L2D_K6), paste0("sse_", L2D_K6),
              "sum_err_opp", "n_cov95_opp", "n_mm", "sym", "ls_1", "ls_2", "ls_res", "s_hat", "net_hat",
              "objective", "convergence", "kappa_hat", "alt_better", "sum_IU", "sum_II")

# Fixed geometry: side j = 2(c-1)+1 gain, 2(c-1)+2 loss.
.SG <- rep(c(1, -1), 22L)
.CHR <- rep(1:22, each = 2L)
.PIDX <- seq_len(44L) + rep(c(1L, -1L), 22L)           # index of the partner side (same chromosome)
.SC <- outer(.CHR, .CHR, "==") * 1
.G1B <- .SC * outer(.SG, .SG)                           # dosage columns b_c (+1 / -1)
.EYE44 <- diag(44L)

l2d_q_mm <- function() L2D$n_major_units / (L2D$n_units - L2D$n_none)       # B1.4: 10927/69631 = 0.156927

l2d_regimes <- function() {
  data.frame(
    regime = c("R1", "R2", "R3", "R4_R1_s13", "R4_R1_s20", "R4_R3_s13", "R4_R3_s20", "R5", "R6_n1", "R6_n3",
               "R4f_R1_s13", "R4f_R1_s20", "R4f_R3_s13", "R4f_R3_s20"),
    background = c("dosage", "curvature", "independent", "dosage", "dosage", "independent", "independent",
                   "mixture", "mixture", "mixture", "dosage", "dosage", "independent", "independent"),
    step = c(NA, NA, NA, L2D$steps[["s13"]], L2D$steps[["s20"]], L2D$steps[["s13"]], L2D$steps[["s20"]], NA, NA, NA,
             L2D$steps[["s13"]], L2D$steps[["s20"]], L2D$steps[["s13"]], L2D$steps[["s20"]]),
    shift = c(0, 0, 0, 0, 0, 0, 0, 0, L2D$shifts[["n1"]], L2D$shifts[["n3"]], 0, 0, 0, 0),
    forced = c(rep(0L, 10L), rep(1L, 4L)), stringsAsFactors = FALSE)
}

# B1.2: the 58 cells
l2d_cells <- function() {
  rg <- l2d_regimes(); out <- list()
  mk <- function(rows, pat, mset, vset, role) {
    d <- rg[rows, , drop = FALSE]
    data.frame(cell_id = sprintf("%s|%s|%s|%s", d$regime, pat, mset, vset), regime = d$regime, background = d$background,
               step = d$step, shift = d$shift, forced = d$forced, pat = pat, mset = mset, vset = vset, role = role,
               n_rep = L2D$n_rep[[role]], stringsAsFactors = FALSE)
  }
  for (v in c("v1", "v3")) out[[length(out) + 1L]] <- mk(1:10, "main", "m1", v, "primary")
  for (v in c("v1", "v3")) out[[length(out) + 1L]] <- mk(11:14, "main", "m1", v, "secondary_forced")
  for (v in c("v1", "v3")) out[[length(out) + 1L]] <- mk(1:10, "main", "m0", v, "secondary_m0")
  out[[length(out) + 1L]] <- mk(1:10, "sparse", "m1", "v1", "secondary_sparse")
  res <- do.call(rbind, out); res$n_rep <- as.integer(res$n_rep); rownames(res) <- NULL; res
}

# ------------------------------------------------------------------------------------------------------------
# 2. Seeds and hashes (B1.7)
# ------------------------------------------------------------------------------------------------------------
l2d_sha256_string <- function(s) digest::digest(s, algo = "sha256", serialize = FALSE)
l2d_seed <- function(key) strtoi(substr(l2d_sha256_string(key), 1L, 7L), 16L)
l2d_rep_key <- function(cell_id, r) sprintf("L2D_TOY_v1|%s|rep=%d", cell_id, as.integer(r))
l2d_boot_key <- function(cell_id) sprintf("L2D_TOY_v1|boot|%s", cell_id)
l2d_set_seed <- function(seed) { RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(seed) }
# Fix item 2: the information file is hashed only after kn_assert_dev_path() on its path.
l2d_info_sha256 <- function(rel) {
  full <- file.path(get("L2D_STUDY", envir = globalenv()), rel)
  kn_assert_dev_path(full)
  l2d_sha256_file(full)
}
l2d_sha256_file <- function(path) {                       # file bytes, not through an R reader
  if (nzchar(Sys.which("shasum"))) out <- system2("shasum", c("-a", "256", shQuote(path)), stdout = TRUE)
  else if (nzchar(Sys.which("sha256sum"))) out <- system2("sha256sum", shQuote(path), stdout = TRUE)
  else return(digest::digest(file = path, algo = "sha256"))
  strsplit(out[1L], " ", fixed = TRUE)[[1L]][1L]
}

# ------------------------------------------------------------------------------------------------------------
# 3. The information table (B1.5): read through the split guard only
# ------------------------------------------------------------------------------------------------------------
.l2d_guard_loaded <- function() exists("kn_split_guard_start", mode = "function")
l2d_guard_start <- function() {
  study <- get("L2D_STUDY", envir = globalenv())
  if (!nzchar(Sys.getenv("KN_STUDY", unset = ""))) Sys.setenv(KN_STUDY = study)
  if (!.l2d_guard_loaded()) source(file.path(study, "R", "kn_split_guard.R"))
  kn_split_guard_start()
}

l2d_read_info_table <- function(path) {                  # path relative to the study
  full <- file.path(get("L2D_STUDY", envir = globalenv()), path)
  kn_assert_dev_path(full)
  tab <- utils::read.delim(full, stringsAsFactors = FALSE, quote = "", comment.char = "", check.names = FALSE)
  used <- "split" %in% names(tab)
  if (used) tab <- kn_dev_rows(tab)                         # a table with a split column: development rows only
  attr(tab, "split_used") <- used
  tab
}

.CAND <- list(
  key = c("dataset_id", "dataset", "data_set", "data_set_id", "dataset_key", "ds_id", "ds"),
  elig = c("eligible", "is_eligible", "elig", "eligible_flag", "eligible_state", "is_elig"),
  state = c("state", "state_id", "karyotype", "karyotype_id", "state_key", "kary", "kary_id"),
  fval = c("fitness", "f", "f_hat", "fitness_hat", "fitness_value"),
  info_g = c("info_g", "j_g", "information_g", "info_log_birth", "info_logbirth", "info_birth_g"),
  info_f = c("info_f", "j_f", "information_f", "info_fitness", "fitness_info"),
  info_any = c("information", "info", "j", "fisher", "fisher_info"))

# Roles by name. Returns list(ok, reason, key, elig, info, scale, fval, state). Never chooses between two candidates.
l2d_detect_roles <- function(nm, ov = list()) {
  pick <- function(role, cand) {
    if (!is.null(ov[[role]])) return(if (all(ov[[role]] %in% nm) || identical(ov[[role]], "none")) ov[[role]] else NA_character_)
    h <- nm[tolower(nm) %in% cand]
    if (length(h) == 1L) h else if (length(h) == 0L) character(0) else NA_character_
  }
  r <- list(ok = FALSE, reason = character(0))
  for (role in c("key", "elig", "state")) {
    v <- pick(role, .CAND[[role]])
    if (length(v) == 1L && any(is.na(v))) { r$reason <- c(r$reason, sprintf("%s: ambiguous or not in the file", role)); v <- NA_character_ }
    if (length(v) == 0L) { r$reason <- c(r$reason, sprintf("%s: no column", role)); v <- NA_character_ }
    r[[role]] <- v
  }
  # information column and its scale
  if (!is.null(ov$info)) {
    ic <- ov$info; if (!all(ic %in% nm)) { ic <- NA_character_; r$reason <- c(r$reason, "info: named column not in the file") }
    sc <- ov$scale
  } else {
    hg <- nm[tolower(nm) %in% .CAND$info_g]; hf <- nm[tolower(nm) %in% .CAND$info_f]; ha <- nm[tolower(nm) %in% .CAND$info_any]
    all_h <- c(hg, hf, ha)
    if (length(all_h) != 1L) { ic <- NA_character_; sc <- NULL
      r$reason <- c(r$reason, if (length(all_h) == 0L) "info: no column" else "info: more than one candidate column") }
    else { ic <- all_h; sc <- if (length(hg)) "g" else if (length(hf)) "f" else ov$scale }
  }
  if (!is.na(ic[1L]) && (is.null(sc) || !sc %in% c("g", "f"))) { r$reason <- c(r$reason, "info: the scale of the column is not known (give --info-scale=g or f)"); sc <- NA_character_ }
  r$info <- ic; r$scale <- if (is.null(sc)) NA_character_ else sc
  r$fval <- NA_character_
  if (identical(r$scale, "f")) {
    v <- pick("fval", .CAND$fval)
    if (length(v) != 1L || is.na(v)) r$reason <- c(r$reason, "scale f: no (unique) column with the fitness value for the derivative (give --fval-col=)")
    else r$fval <- v
  }
  r$ok <- !is.na(r$key) && !is.na(r$elig) && !is.na(r$info[1L]) && !is.na(r$scale) && (!identical(r$scale, "f") || !is.na(r$fval))
  r
}

l2d_parse_elig <- function(x) {
  if (is.logical(x)) return(!is.na(x) & x)
  if (is.numeric(x)) { if (!all(x[!is.na(x)] %in% c(0, 1))) stop("l2d: eligibility column holds numbers other than 0 and 1", call. = FALSE); return(!is.na(x) & x == 1) }
  s <- tolower(trimws(as.character(x)))
  yes <- c("true", "t", "1", "yes", "y", "eligible"); no <- c("false", "f", "0", "no", "n", "ineligible", "not_eligible", "")
  if (!all(s[!is.na(s)] %in% c(yes, no))) stop("l2d: eligibility column holds values this code does not read as a flag: ",
                                               paste(utils::head(unique(s[!is.na(s)][!(s[!is.na(s)] %in% c(yes, no))]), 5L), collapse = ", "), call. = FALSE)
  !is.na(s) & s %in% yes
}

# B1.5: eligible states with a finite J_g > 0; keys sorted in the C locale; J ascending within a data set.
l2d_info_from_table <- function(tab, roles) {
  key <- as.character(tab[[roles$key]]); el <- l2d_parse_elig(tab[[roles$elig]])
  Jraw <- suppressWarnings(as.numeric(tab[[roles$info]]))
  J <- if (identical(roles$scale, "f")) Jraw * suppressWarnings(as.numeric(tab[[roles$fval]]))^2 else Jraw     # J_g = J_f (df/dg)^2, df/dg = f
  st <- if (length(roles$state) == 1L && identical(roles$state, "none")) as.character(seq_len(nrow(tab)))
        else do.call(paste, c(lapply(roles$state, function(cn) as.character(tab[[cn]])), sep = "\r"))
  n_rows_elig <- sum(el & !is.na(key))
  e <- which(el & !is.na(key))
  kk <- paste(key[e], st[e], sep = "\r")
  if (anyDuplicated(kk)) {                                   # one state on several rows: they must carry one value
    d <- split(J[e], kk)
    same <- vapply(d, function(v) { v <- v[!is.na(v)]; length(v) <= 1L || diff(range(v)) <= 1e-9 * max(abs(v)) }, TRUE)
    if (!all(same)) stop("l2d: a state is listed on several rows with different information values (", sum(!same), " states); stop and report (B1.5)", call. = FALSE)
    e <- e[!duplicated(kk)]
  }
  keep <- e[is.finite(J[e]) & J[e] > 0]
  res <- l2d_info_build(key[keep], J[keep], n_rows_elig = n_rows_elig, n_states_elig = length(e))
  # Fix item 3: the table of kept rows by data-set key AND state (B1.5), for the comparison of two files. With no state column
  # (state = "none") the state is empty and the table is compared by key and J.
  stl <- if (length(roles$state) == 1L && identical(roles$state, "none")) rep("", length(keep)) else st[keep]
  res$table_sha256 <- l2d_sha256_string(paste(sort(paste(key[keep], stl, sprintf("%.17g", J[keep]), sep = "\t"), method = "radix"), collapse = "\n"))
  res
}
l2d_info_build <- function(key, J, n_rows_elig = NA, n_states_elig = NA) {
  keys <- sort(unique(key), method = "radix")
  o <- order(key, J, method = "radix")
  Jl <- split(J[o], factor(key[o], levels = keys))
  Jl <- lapply(Jl, function(v) sort(v))
  names(Jl) <- keys
  info <- list(keys = keys, J = Jl, Jmax = vapply(Jl, max, 0), n_states = length(J), n_rows_elig = n_rows_elig, n_states_elig = n_states_elig)
  info$derived_sha256 <- l2d_sha256_string(paste(vapply(keys, function(k) paste(k, paste(sprintf("%.17g", Jl[[k]]), collapse = ","), sep = ":"), ""), collapse = "\n"))
  info
}

# ------------------------------------------------------------------------------------------------------------
# 4. One replicate: draws (B1.3, B1.4, B1.5, B1.7)
# ------------------------------------------------------------------------------------------------------------
l2d_classes <- function(u, pat) {                         # 1 both, 2 gain only, 3 loss only, 4 none
  P <- L2D$pat[[pat]]; pinf <- 1 - L2D$n_none / L2D$n_units
  pb <- pinf * (1 - P[["o"]]); pg <- pinf * P[["o"]] * P[["h"]]; pl <- pinf * P[["o"]] * (1 - P[["h"]])
  cl <- rep(4L, length(u)); cl[u < pb + pg + pl] <- 3L; cl[u < pb + pg] <- 2L; cl[u < pb] <- 1L
  cl
}
l2d_class_probs <- function(pat) {
  P <- L2D$pat[[pat]]; pinf <- 1 - L2D$n_none / L2D$n_units
  c(both = pinf * (1 - P[["o"]]), gain = pinf * P[["o"]] * P[["h"]], loss = pinf * P[["o"]] * (1 - P[["h"]]), none = L2D$n_none / L2D$n_units)
}
# major side per unit (B1.4); returns logical vectors per chromosome
l2d_majors <- function(cl, v, w, mset) {
  if (mset != "m1") return(list(gain = rep(FALSE, length(cl)), loss = rep(FALSE, length(cl))))
  mu <- cl != 4L & v < l2d_q_mm()
  list(gain = mu & (cl == 2L | (cl == 1L & w < 0.5)), loss = mu & (cl == 3L | (cl == 1L & w >= 0.5)))
}
l2d_truth_sd <- function(background, V) {                 # sigma_a, sigma_q, sigma_r (B1.3)
  switch(background,
         dosage = c(a = sqrt(V), q = 0, r = 0), curvature = c(a = 0, q = sqrt(V), r = 0), independent = c(a = 0, q = 0, r = sqrt(V)),
         mixture = c(a = sqrt(L2D$mix_dosage_share * V), q = 0, r = sqrt((1 - L2D$mix_dosage_share) * V)),
         stop("l2d: unknown background ", background))
}

l2d_gen <- function(cell, r, info) {
  seed <- l2d_seed(l2d_rep_key(cell$cell_id, r)); l2d_set_seed(seed)
  z <- rnorm(88L); u <- runif(22L); ev <- runif(2L); v <- runif(22L); w <- runif(22L); ud <- runif(1L); uj <- runif(44L); e <- rnorm(44L)
  V <- L2D$sqrtV[[cell$vset]]^2
  sd <- l2d_truth_sd(cell$background, V)
  za <- z[1:22]; zq <- z[23:44]; zg <- z[45:66]; zl <- z[67:88]
  t <- numeric(44L)
  t[seq(1L, 43L, 2L)] <- sd[["a"]] * za + sd[["q"]] * zq + sd[["r"]] * zg
  t[seq(2L, 44L, 2L)] <- -sd[["a"]] * za + sd[["q"]] * zq + sd[["r"]] * zl
  cstar <- floor(22 * ev[1L]) + 1L; est_gain <- ev[2L] < 0.5
  estar <- 2L * (cstar - 1L) + (if (est_gain) 1L else 2L)
  is_r4 <- !is.na(cell$step)
  if (is_r4) t[estar] <- t[estar] + cell$step
  if (cell$shift != 0) t <- t + cell$shift * .SG                      # R6: + n on gain sides, - n on loss sides
  cl <- l2d_classes(u, cell$pat)
  mj <- l2d_majors(cl, v, w, cell$mset)
  ig <- cl %in% c(1L, 2L); il <- cl %in% c(1L, 3L)
  if (cell$forced == 1L) {                                            # B1.4: the unit of c*: event side informed, not a major, partner not informed
    ig[cstar] <- est_gain; il[cstar] <- !est_gain; mj$gain[cstar] <- FALSE; mj$loss[cstar] <- FALSE
  }
  inf <- logical(44L); inf[seq(1L, 43L, 2L)] <- ig; inf[seq(2L, 44L, 2L)] <- il
  maj <- logical(44L); maj[seq(1L, 43L, 2L)] <- mj$gain; maj[seq(2L, 44L, 2L)] <- mj$loss
  x <- ifelse(mj$gain, -L2D$major_x, ifelse(mj$loss, L2D$major_x, 0))
  d <- info$keys[floor(length(info$keys) * ud) + 1L]
  Jd <- info$J[[d]]
  J <- Jd[floor(length(Jd) * uj) + 1L]
  J[maj] <- info$Jmax[[d]]                                            # B1.5: a major side takes the largest J of d
  y <- t + e / sqrt(J); y[!inf] <- NA_real_
  tau2 <- 1 / J; tau2[!inf] <- NA_real_
  list(t = t, y = y, inf = inf, maj = maj, x = x, tau2 = tau2, J = J, cstar = cstar, estar = estar, is_r4 = is_r4,
       forced = cell$forced == 1L, seed = seed, ds = d, cell = cell)
}

# classes of sides (B1.9)
l2d_side_classes <- function(g) {
  inf <- g$inf; pinf <- inf[.PIDX]
  opp <- !inf & pinf; none <- !inf & !pinf
  opp_mm <- opp & g$maj[.PIDX]
  event_opp <- rep(FALSE, 44L); opp_other <- rep(FALSE, 44L)
  if (g$is_r4) {
    pe <- .PIDX[g$estar]
    if (inf[g$estar] && !inf[pe]) event_opp[pe] <- TRUE
    opp_other <- opp & (.CHR != g$cstar)
  }
  m <- list(inf = inf, opp = opp, none = none, opp_mm = opp_mm, event_opp = event_opp, opp_other = opp_other)
  list(masks = m, n = vapply(m, sum, 0))
}

# ------------------------------------------------------------------------------------------------------------
# 5. The forms and their fit (B1.6)
# ------------------------------------------------------------------------------------------------------------
l2d_grams <- function(x) {
  qq <- 1 + .SG * 2 * rep(x, each = 2L)                   # q_c column: 1 + 2x_c at the gain side, 1 - 2x_c at the loss side
  list(G1 = .G1B, G2 = .SC * outer(qq, qq))
}
l2d_form_bounds <- function(form) {
  r2 <- sqrt(2)
  switch(form,
         U0 = , N0 = list(mu = rep(L2D$log_scale_mean, 3L), lower = rep(L2D$bound_lo, 3L), upper = rep(L2D$bound_hi, 3L)),
         U1 = list(mu = rep(L2D$log_scale_mean, 2L), lower = rep(L2D$bound_lo, 2L), upper = rep(L2D$bound_hi, 2L)),
         U2 = list(mu = c(log(0.01 * r2), L2D$log_scale_mean), lower = c(log(1e-4 * r2), L2D$bound_lo), upper = c(log(0.5 * r2), L2D$bound_hi)),
         stop("l2d: unknown form ", form))
}
# spec of a fit problem. maj, inf: logical(44). y, tau2: numeric(44) (read at informed sides only).
l2d_spec <- function(form, x, maj, inf, y, tau2, L = L2D$L, s0 = L2D$s0, gr = NULL) {
  if (is.null(gr)) gr <- l2d_grams(x)
  h <- as.numeric(!maj); I <- which(inf); nv <- .SG * (1 - as.numeric(maj))
  Gfix <- L * outer(h, h)
  G1 <- gr$G1; G2 <- gr$G2
  if (form == "U1") { G1 <- gr$G1 + gr$G2; G2 <- NULL }
  if (form == "U2") { G1 <- .EYE44; G2 <- NULL }
  if (form == "N0") Gfix <- Gfix + s0^2 * outer(nv, nv)
  b <- l2d_form_bounds(form)
  list(form = form, Gfix = Gfix, G1 = G1, G2 = G2, h = h, I = I, y = y[I], tau2 = tau2[I], nv = nv, L = L, s0 = s0,
       mu = b$mu, lower = b$lower, upper = b$upper, np = length(b$mu))
}
l2d_sigma_full <- function(sp, th) {
  S <- sp$Gfix + exp(2 * th[1L]) * sp$G1
  if (!is.null(sp$G2)) S <- S + exp(2 * th[2L]) * sp$G2
  S
}
# Gaussian engine: prediction of all 44 states from the observations at I. Sig: covariance of the 44 steps (without the
# residual); se2: residual variance of a state (added to the diagonal of C and of the state variance).
l2d_gauss <- function(Sig, I, y, tau2, se2) {
  m <- length(I); dg <- diag(Sig)
  if (m == 0L) return(list(pred = numeric(44L), v = dg + se2, alpha = numeric(0)))
  C <- Sig[I, I, drop = FALSE]; diag(C) <- diag(C) + se2 + tau2
  K <- Sig[, I, drop = FALSE]
  if (se2 != 0) K[cbind(I, seq_len(m))] <- K[cbind(I, seq_len(m))] + se2
  ch <- chol(C)
  alpha <- backsolve(ch, backsolve(ch, y, transpose = TRUE))
  W <- backsolve(ch, t(K), transpose = TRUE)
  list(pred = drop(K %*% alpha), v = dg + se2 - colSums(W * W), alpha = alpha)
}
l2d_predict <- function(sp, th) {
  se2 <- exp(2 * th[sp$np]); Sig <- l2d_sigma_full(sp, th)
  g <- l2d_gauss(Sig, sp$I, sp$y, sp$tau2, se2)
  shat <- if (length(sp$I)) sp$L * sum(sp$h[sp$I] * g$alpha) else 0
  nethat <- if (sp$form == "N0" && length(sp$I)) sp$s0^2 * sum(sp$nv[sp$I] * g$alpha) else NA_real_
  list(pred = g$pred, v = g$v, shat = shat, nethat = nethat)
}
# objective of B1.6: 0.5 log det C + 0.5 y' C^-1 y + sum (th - mu)^2 / (2 * 1.5^2)
l2d_objective <- function(sp) {
  I <- sp$I; FII <- sp$Gfix[I, I, drop = FALSE]; G1II <- sp$G1[I, I, drop = FALSE]
  G2II <- if (!is.null(sp$G2)) sp$G2[I, I, drop = FALSE] else NULL
  y <- sp$y; tau2 <- sp$tau2; mu <- sp$mu; np <- sp$np; sd2 <- 2 * L2D$log_scale_sd^2
  function(th) {
    C <- FII + exp(2 * th[1L]) * G1II
    if (!is.null(G2II)) C <- C + exp(2 * th[2L]) * G2II
    diag(C) <- diag(C) + exp(2 * th[np]) + tau2
    ch <- tryCatch(chol(C), error = function(e) NULL)
    if (is.null(ch)) return(1e12)
    z <- backsolve(ch, y, transpose = TRUE)
    sum(log(diag(ch))) + 0.5 * sum(z * z) + sum((th - mu)^2) / sd2
  }
}
l2d_nlminb <- function(sp, obj, start) {
  suppressWarnings(stats::nlminb(start, obj, lower = sp$lower, upper = sp$upper, control = L2D$ctl))
}
l2d_fit <- function(sp, start = sp$mu) {
  if (length(sp$I) == 0L) { th <- sp$mu; o <- 0; cv <- 0L }       # no observation: scales stay at their prior means
  else { res <- l2d_nlminb(sp, l2d_objective(sp), start); th <- res$par; o <- res$objective; cv <- res$convergence }
  p <- l2d_predict(sp, th)
  c(list(th = th, objective = o, convergence = cv), p)
}
l2d_ls <- function(form, th) {                            # ls_1, ls_2, ls_res (B1.9)
  if (form %in% c("U0", "N0")) th[1:3] else c(th[1L], NA_real_, th[2L])
}

# reference oracle (B1.6): the true covariance T of the 44 steps of the cell's background
l2d_trueT <- function(background, V) {
  sd <- l2d_truth_sd(background, V)
  vv <- sd[["a"]]^2 + sd[["q"]]^2 + sd[["r"]]^2; cv <- sd[["q"]]^2 - sd[["a"]]^2
  blk <- matrix(c(vv, cv, cv, vv), 2L); Tm <- matrix(0, 44L, 44L)
  for (c in 1:22) Tm[(2L * c - 1L):(2L * c), (2L * c - 1L):(2L * c)] <- blk
  Tm
}
l2d_orc <- function(g) {
  cell <- g$cell; V <- L2D$sqrtV[[cell$vset]]^2
  h <- as.numeric(!g$maj); Sig <- L2D$L * outer(h, h) + l2d_trueT(cell$background, V)
  I <- which(g$inf); sh <- if (cell$shift != 0) cell$shift * .SG else numeric(44L)
  e <- l2d_gauss(Sig, I, g$y[I] - sh[I], g$tau2[I], 0)
  list(pred = e$pred + sh, v = e$v)
}

# one row of L2D_COLS
l2d_pack <- function(pred, v, g, cl, form, fit = NULL, shat = NA_real_, kappa = NA_real_, alt = NA_real_, iu = NA_real_, ii = NA_real_) {
  err <- pred - g$t
  sse <- vapply(cl$masks, function(mk) sum(err[mk]^2), 0)
  opp <- cl$masks$opp
  ncov <- if (is.null(v)) NA_real_ else sum(abs(err[opp]) <= L2D$cov_z * sqrt(v[opp]))
  ls <- if (is.null(fit)) c(NA_real_, NA_real_, NA_real_) else l2d_ls(form, fit$th)
  c(cl$n, sse, sum(err[opp]), ncov, sum(g$maj), as.numeric(g$sym),
    ls, shat, if (is.null(fit)) NA_real_ else fit$nethat,
    if (is.null(fit)) NA_real_ else fit$objective, if (is.null(fit)) NA_real_ else fit$convergence, kappa, alt, iu, ii)
}

l2d_fit_rep <- function(g, alt = FALSE, tm = NULL) {
  gr <- l2d_grams(g$x); cl <- l2d_side_classes(g)
  g$sym <- !any(g$inf[seq(1L, 43L, 2L)] & g$inf[seq(2L, 44L, 2L)]) && !any(g$maj)
  fits <- list(); rows <- matrix(NA_real_, 6L, length(L2D_COLS), dimnames = list(L2D$preds, L2D_COLS))
  for (f in L2D$forms) {
    sp <- l2d_spec(f, g$x, g$maj, g$inf, g$y, g$tau2, gr = gr)
    fits[[f]] <- l2d_fit(sp)
    if (f == "U0") {
      u0 <- fits$U0; th <- u0$th
      kappa <- (exp(2 * th[2L]) - exp(2 * th[1L])) / (exp(2 * th[2L]) + exp(2 * th[1L]))
      altb <- NA_real_
      if (length(sp$I) == 0L) { if (isTRUE(alt)) altb <- 0 }
      else if (isTRUE(alt)) {
        t0 <- proc.time()[["elapsed"]]; obj <- l2d_objective(sp); better <- FALSE
        for (s in L2D$alt_starts) { r2 <- l2d_nlminb(sp, obj, log(s)); if (r2$objective < u0$objective - L2D$alt_tol) better <- TRUE }
        altb <- as.numeric(better)
        if (!is.null(tm)) tm$alt <- tm$alt + (proc.time()[["elapsed"]] - t0)
      }
      # I, U for the units with exactly one informed side that is not a major (B1.8)
      ig <- g$inf[seq(1L, 43L, 2L)]; il <- g$inf[seq(2L, 44L, 2L)]
      sideI <- ifelse(ig & !il, seq(1L, 43L, 2L), ifelse(il & !ig, seq(2L, 44L, 2L), NA_integer_))
      ok <- !is.na(sideI); ok[ok] <- !g$maj[sideI[ok]]
      Iv <- u0$pred[sideI[ok]] - u0$shat; Uv <- u0$pred[.PIDX[sideI[ok]]] - u0$shat
      rows["U0", ] <- l2d_pack(u0$pred, u0$v, g, cl, f, u0, u0$shat, kappa, altb, sum(Iv * Uv), sum(Iv * Iv))
    } else rows[f, ] <- l2d_pack(fits[[f]]$pred, fits[[f]]$v, g, cl, f, fits[[f]], fits[[f]]$shat)
  }
  lv <- fits$U0$pred; lv[!g$inf] <- fits$U0$shat
  rows["LVL", ] <- l2d_pack(lv, NULL, g, cl, "LVL", NULL, fits$U0$shat)
  oc <- l2d_orc(g)
  rows["ORC", ] <- l2d_pack(oc$pred, oc$v, g, cl, "ORC", NULL, NA_real_)
  rows
}
l2d_run_cell <- function(cell, info, tm = NULL, from = 1L, to = NULL) {
  n <- if (is.null(to)) cell$n_rep else to
  out <- vector("list", n - from + 1L); seeds <- integer(n - from + 1L)
  for (r in from:n) {
    g <- l2d_gen(cell, r, info)
    out[[r - from + 1L]] <- l2d_fit_rep(g, alt = r <= L2D$alt_reps, tm = tm); seeds[r - from + 1L] <- g$seed
  }
  m <- do.call(rbind, out)
  d <- data.frame(cell_id = cell$cell_id, rep = rep(from:n, each = 6L), seed = rep(seeds, each = 6L),
                  predictor = rep(L2D$preds, times = n - from + 1L), stringsAsFactors = FALSE)
  data.frame(d, as.data.frame(m, stringsAsFactors = FALSE), check.names = FALSE, stringsAsFactors = FALSE)
}

# ------------------------------------------------------------------------------------------------------------
# 6. Checks of B3.4 that need a generator (run before the cells; results in l2d_toy_checks_prerun.txt)
# ------------------------------------------------------------------------------------------------------------
.chk <- function(id, pass, detail) data.frame(id = id, pass = isTRUE(pass), detail = detail, stringsAsFactors = FALSE)
.cellrow <- function(cells, id) cells[cells$cell_id == id, , drop = FALSE]
.close <- function(a, b, tol) all(abs(a - b) <= tol)

l2d_chk_T1 <- function() {
  keys <- c("L2D_TOY_v1|R5|main|m1|v1|rep=1", "L2D_TOY_v1|R3|main|m0|v3|rep=250", "L2D_TOY_v1|boot|R1|main|m1|v1")
  a <- vapply(keys, l2d_seed, 0L)
  b <- vapply(keys, function(k) {                           # a second code path: bytes to a file, then the system hash tool
    sd1 <- file.path(get("L2D_STUDY", envir = globalenv()), "results_local", "l2d_toy", "dev_scratch"); dir.create(sd1, recursive = TRUE, showWarnings = FALSE)
    f <- file.path(sd1, paste0("t1_", Sys.getpid(), "_", basename(tempfile()))); writeBin(charToRaw(k), f); on.exit(unlink(f)); strtoi(substr(l2d_sha256_file(f), 1L, 7L), 16L) }, 0L)
  .chk("T1", identical(unname(a), unname(b)) && all(!is.na(a)), sprintf("seeds %s | %s", paste(a, collapse = ","), paste(b, collapse = ",")))
}
.reps_of <- function(cells, id, info, n, from = 1L) { cell <- .cellrow(cells, id); lapply(from:(from + n - 1L), function(r) l2d_gen(cell, r, info)) }
l2d_chk_T2 <- function(info, n = 200L) {
  cells <- l2d_cells(); ids <- c(sprintf("%s|main|m0|v1", l2d_regimes()$regime[1:10]), "R3|main|m0|v3", "R5|main|m0|v3")
  worst_p <- 0; worst_s <- 0; used <- 0L
  for (id in ids) for (g in .reps_of(cells, id, info, n)) {
    sp1 <- l2d_spec("U1", g$x, g$maj, g$inf, g$y, g$tau2); sp2 <- l2d_spec("U2", g$x, g$maj, g$inf, g$y, g$tau2)
    f1 <- l2d_fit(sp1); f2 <- l2d_fit(sp2); used <- used + 1L
    worst_p <- max(worst_p, max(abs(f1$pred - f2$pred)))
    worst_s <- max(worst_s, abs(exp(f2$th[1L]) / (sqrt(2) * exp(f1$th[1L])) - 1))
  }
  .chk("T2", worst_p <= 1e-6 && worst_s <= 1e-4, sprintf("%d replicates; max |pred U1 - pred U2| = %.3g (tol 1e-6); max rel dev of sigma_u from sqrt2*sigma = %.3g (tol 1e-4)", used, worst_p, worst_s))
}
l2d_chk_T3 <- function(info, n = 200L) {
  cells <- l2d_cells(); worst <- 0
  for (g in .reps_of(cells, "R5|main|m1|v1", info, n)) {
    a <- l2d_fit(l2d_spec("U2", g$x, g$maj, g$inf, g$y, g$tau2)); b <- l2d_fit(l2d_spec("U2", rep(0, 22L), g$maj, g$inf, g$y, g$tau2))
    worst <- max(worst, max(abs(a$pred - b$pred)))
  }
  .chk("T3", worst == 0 || worst <= 1e-12, sprintf("U2 fitted with x and with x = 0: max |difference| = %.3g", worst))
}
# closed forms of A4 / A1.4 with fixed scales and L = 1e-12
l2d_chk_T4 <- function() {
  sb <- 0.0144; sq <- 0.0098; se <- 0.01; J <- 1000; yv <- 0.03; worst <- 0
  for (x in c(0, 0.25)) {
    xx <- rep(0, 22L); xx[1L] <- x
    inf <- rep(FALSE, 44L); inf[1L] <- TRUE; y <- rep(NA_real_, 44L); y[1L] <- yv; tau2 <- rep(NA_real_, 44L); tau2[1L] <- 1 / J
    sp <- l2d_spec("U0", xx, rep(FALSE, 44L), inf, y, tau2, L = 1e-12)
    th <- log(c(sb, sq, se)); p <- l2d_predict(sp, th)
    Vg <- sb^2 + (1 + 2 * x)^2 * sq^2; kap <- ((1 - 4 * x^2) * sq^2 - sb^2) / Vg; lam <- Vg / (Vg + se^2 + 1 / J)
    worst <- max(worst, abs(p$pred[2L] - kap * lam * yv))
  }
  .chk("T4", worst <= 1e-10, sprintf("max |value at the opposite side - kappa(x) lambda D| = %.3g (x = 0 and 0.25)", worst))
}
l2d_chk_T5 <- function(info, n = 200L) {
  cells <- l2d_cells(); worst <- 0
  for (g in .reps_of(cells, "R3|main|m1|v1", info, n)) {
    s0 <- l2d_spec("U0", g$x, g$maj, g$inf, g$y, g$tau2); f0 <- l2d_fit(s0)
    sn <- l2d_spec("N0", g$x, g$maj, g$inf, g$y, g$tau2, s0 = 1e-8)
    worst <- max(worst, max(abs(l2d_predict(sn, f0$th)$pred - f0$pred)))
  }
  .chk("T5", worst <= 1e-8, sprintf("N0 (s0 = 1e-8) against U0, scales fixed at U0's: max |difference| = %.3g", worst))
}
l2d_chk_T6 <- function(info, n = 200L, ell = -0.1) {
  cells <- l2d_cells(); worst <- 0; used <- 0L
  for (g in .reps_of(cells, "R5|main|m1|v1", info, n)) {
    hI <- as.numeric(!g$maj)[g$inf]; if (!any(hI == 1)) next
    for (f in c("U0", "U1", "U2")) {
      sp <- l2d_spec(f, g$x, g$maj, g$inf, g$y, g$tau2); fit <- l2d_fit(sp)
      y2 <- g$y; y2[g$inf & !g$maj] <- y2[g$inf & !g$maj] + ell
      sp2 <- l2d_spec(f, g$x, g$maj, g$inf, y2, g$tau2)
      d <- (l2d_predict(sp2, fit$th)$pred - l2d_predict(sp, fit$th)$pred)
      cls <- l2d_side_classes(g)$masks$none
      if (!any(cls)) next
      th <- fit$th; se2 <- exp(2 * th[sp$np]); I <- sp$I
      R <- (l2d_sigma_full(sp, th) - sp$L * outer(sp$h, sp$h))[I, I, drop = FALSE]; diag(R) <- diag(R) + se2 + sp$tau2
      a <- as.numeric(t(hI) %*% solve(R, hI)); expd <- ell * sp$L * a / (1 + sp$L * a)
      worst <- max(worst, max(abs(d[cls] - expd))); used <- used + 1L
    }
  }
  .chk("T6", used > 0 && worst <= 1e-10, sprintf("%d fits; max |change at a side of class none - l L a/(1 + L a)| = %.3g", used, worst))
}
l2d_chk_T7 <- function(info, n_gen = 2000L, need = 5L) {
  cells <- l2d_cells(); cell <- .cellrow(cells, "R5|main|m1|v1"); worst <- 0; used <- 0L
  for (r in seq_len(n_gen)) {
    g <- l2d_gen(cell, r, info)
    if (any(g$inf[seq(1L, 43L, 2L)] & g$inf[seq(2L, 44L, 2L)]) || any(g$maj) || !any(g$inf)) next
    for (f in c("U0", "N0")) {
      sp <- l2d_spec(f, g$x, g$maj, g$inf, g$y, g$tau2); ob <- l2d_objective(sp)
      th <- c(log(0.013), log(0.021), log(0.008)); worst <- max(worst, abs(ob(th) - ob(th[c(2L, 1L, 3L)])))
    }
    used <- used + 1L; if (used >= 60L) break
  }
  .chk("T7", used >= need && worst <= 1e-10, sprintf("%d replicates with sym = 1; max |objective - swapped objective| = %.3g", used, worst))
}
l2d_chk_T8 <- function(N = 100000L) {
  worst <- 0; txt <- character(0); ok <- TRUE
  for (pat in c("main", "sparse")) {
    set.seed(8L); u <- runif(N); v <- runif(N); w <- runif(N)
    cl <- l2d_classes(u, pat); p <- l2d_class_probs(pat)
    fr <- tabulate(cl, 4L) / N; z <- abs(fr - p) / sqrt(p * (1 - p) / N)
    mj <- l2d_majors(cl, v, w, "m1"); nin <- sum(cl != 4L); sh <- (sum(mj$gain) + sum(mj$loss)) / nin; q <- l2d_q_mm()
    zq <- abs(sh - q) / sqrt(q * (1 - q) / nin)
    both_ok <- sum(mj$gain & mj$loss) == 0L
    ok <- ok && all(z < 4) && zq < 4 && both_ok
    txt <- c(txt, sprintf("%s: max z of class shares %.2f, z of major share %.2f (share %.5f vs %.5f)", pat, max(z), zq, sh, q))
  }
  .chk("T8", ok, paste(txt, collapse = "; "))
}
l2d_chk_T10_gen <- function(info, n = 300L) {
  cells <- l2d_cells(); ok <- TRUE; bad <- 0L
  for (id in cells$cell_id[cells$forced == 1L]) for (g in .reps_of(cells, id, info, n)) {
    e <- g$estar; pe <- .PIDX[e]
    if (!(g$inf[e] && !g$maj[e] && !g$inf[pe] && !g$maj[pe])) { ok <- FALSE; bad <- bad + 1L }
  }
  .chk("T10_gen", ok, sprintf("%d replicates of each of the %d R4f cells generated; violations: %d", n, sum(cells$forced == 1L), bad))
}
l2d_chk_T12 <- function() {
  pen <- function(p, sqV) { h <- function(u) log(sqV / 0.01) + 0.5 * log(u); h(p)^2 + h(1 - p)^2 }
  p <- seq(0.01, 0.99, by = 0.01)
  loc_min <- function(f) which(f[-c(1, length(f))] < f[-c(1, 2)] & f[-c(1, length(f))] < f[-c(length(f) - 1, length(f))]) + 1L
  loc_max <- function(f) which(f[-c(1, length(f))] > f[-c(1, 2)] & f[-c(1, length(f))] > f[-c(length(f) - 1, length(f))]) + 1L
  f1 <- pen(p, 0.0174); f2 <- pen(p, 0.05); mid <- which(abs(p - 0.5) < 1e-12)
  ok <- identical(loc_min(f1), mid) && length(loc_max(f1)) == 0L && (mid %in% loc_max(f2)) && !(mid %in% loc_min(f2))
  .chk("T12", ok, sprintf("sqrt(V) = 0.0174: local minima at p = %s; sqrt(V) = 0.05: local maxima at p = %s", paste(p[loc_min(f1)], collapse = ","), paste(p[loc_max(f2)], collapse = ",")))
}
l2d_chk_T13 <- function() {
  sb <- 0.0144; se <- 0.01; J <- 800; yv <- 0.04; worst <- 0
  for (sq in c(0.004, 0.05)) {
    xx <- rep(0, 22L); xx[1L] <- -0.5
    inf <- rep(FALSE, 44L); inf[1L] <- TRUE; maj <- rep(FALSE, 44L); maj[1L] <- TRUE
    y <- rep(NA_real_, 44L); y[1L] <- yv; tau2 <- rep(NA_real_, 44L); tau2[1L] <- 1 / J
    sp <- l2d_spec("U0", xx, maj, inf, y, tau2, L = 1e-12)
    p <- l2d_predict(sp, log(c(sb, sq, se)))
    worst <- max(worst, abs(p$pred[2L] - (-sb^2 / (sb^2 + se^2 + 1 / J)) * yv))
  }
  .chk("T13", worst <= 1e-10, sprintf("max |value at the loss side + sigma_b^2/(sigma_b^2 + sigma_e^2 + tau^2) y| = %.3g (two sigma_q)", worst))
}
l2d_prerun_checks <- function(info, n_small = 200L) {
  rbind(l2d_chk_T1(), l2d_chk_T2(info, n_small), l2d_chk_T3(info, n_small), l2d_chk_T4(), l2d_chk_T5(info, n_small),
        l2d_chk_T6(info, n_small), l2d_chk_T7(info), l2d_chk_T8(), l2d_chk_T10_gen(info), l2d_chk_T12(), l2d_chk_T13())
}
l2d_format_checks <- function(d) sprintf("%s\t%s\t%s", d$id, ifelse(d$pass, "PASS", "FAIL"), d$detail)

# ------------------------------------------------------------------------------------------------------------
# 7. The rule (B2): errors, ratios, paired bootstrap, precondition, clauses, verdict words
# ------------------------------------------------------------------------------------------------------------
.class_n <- function(x, k) if (k == "uninf") x$n_opp + x$n_none else x[[paste0("n_", k)]]
.class_sse <- function(x, k) if (k == "uninf") x$sse_opp + x$sse_none else x[[paste0("sse_", k)]]

# d: rows of one cell of the replicate table. Returns the summary rows and the precondition numbers of the cell.
l2d_rule_cell <- function(d, cell_id, n_boot = L2D$n_boot) {
  preds <- L2D$preds; cls <- L2D$classes
  by <- lapply(preds, function(p) { x <- d[d$predictor == p, , drop = FALSE]; x[order(x$rep), , drop = FALSE] }); names(by) <- preds
  nrep <- nrow(by$U0)
  stopifnot(all(vapply(by, nrow, 0L) == nrep), all(vapply(by, function(x) identical(x$rep, by$U0$rep), TRUE)))
  cols <- list()
  for (k in cls) cols[[paste0("n|", k)]] <- .class_n(by$U0, k)
  for (p in preds) for (k in cls) cols[[paste0("sse|", p, "|", k)]] <- .class_sse(by[[p]], k)
  cols[["sumIU"]] <- by$U0$sum_IU; cols[["sumII"]] <- by$U0$sum_II
  S <- do.call(cbind, cols)
  l2d_set_seed(l2d_seed(l2d_boot_key(cell_id)))
  B <- matrix(0, nrep, n_boot)
  for (b in seq_len(n_boot)) B[, b] <- tabulate(sample.int(nrep, nrep, replace = TRUE), nbins = nrep)
  SB <- crossprod(B, S); pt <- colSums(S); rm(B)
  rm_ <- function(sums, p, k) { n <- sums[[paste0("n|", k)]]; s <- sums[[paste0("sse|", p, "|", k)]]; if (n > 0) sqrt(s / n) else NA_real_ }
  rmB <- function(p, k) { n <- SB[, paste0("n|", k)]; s <- SB[, paste0("sse|", p, "|", k)]; ifelse(n > 0, sqrt(s / n), NA_real_) }
  qi <- function(x) { x <- x[is.finite(x)]; if (length(x) < 10L) c(NA_real_, NA_real_) else unname(stats::quantile(x, c(0.025, 0.975), type = 7)) }
  rows <- list(); kap <- by$U0$kappa_hat
  m2 <- pt[["sumIU"]] / pt[["sumII"]]; m2b <- SB[, "sumIU"] / SB[, "sumII"]
  for (p in preds) for (k in cls) {
    n_sides <- pt[[paste0("n|", k)]]; r_p <- rm_(pt, p, k); r_u <- rm_(pt, "U0", k); r_l <- rm_(pt, "LVL", k); r_o <- rm_(pt, "ORC", k)
    ratio <- r_p / r_u; ci <- qi(rmB(p, k) / rmB("U0", k)); ratio_o <- r_o / r_u; cio <- qi(rmB("ORC", k) / rmB("U0", k))
    if (n_sides == 0) { ratio <- ratio_o <- NA_real_; ci <- cio <- c(NA_real_, NA_real_) }
    xs <- by[[p]]; xu <- by$U0
    ok <- (.class_n(xs, k) >= 1) & (.class_sse(xu, k) > 0)
    mrr <- if (any(ok)) stats::median(sqrt(.class_sse(xs, k)[ok] / .class_sse(xu, k)[ok])) else NA_real_
    rows[[length(rows) + 1L]] <- data.frame(
      cell_id = cell_id, predictor = p, class = k, n_rep = nrep, n_sides = n_sides,
      rmse = if (n_sides > 0) r_p else NA_real_,
      mean_err = if (k == "opp" && n_sides > 0) sum(xs$sum_err_opp) / n_sides else NA_real_,
      cover95 = if (k == "opp" && n_sides > 0 && p != "LVL") sum(xs$n_cov95_opp) / n_sides else NA_real_,
      ratio_U0 = ratio, lo = ci[1L], hi = ci[2L],
      ratio_LVL = if (n_sides > 0) r_p / r_l else NA_real_,
      ratio_ORC = ratio_o, lo_ORC = cio[1L], hi_ORC = cio[2L],
      median_rep_ratio = mrr, n_rep_ratio = sum(ok),
      share_nonconv = if (p %in% L2D$forms) mean(xs$convergence != 0) else NA_real_,
      share_alt_better = if (p == "U0" && any(!is.na(xs$alt_better))) mean(xs$alt_better, na.rm = TRUE) else NA_real_,
      median_kappa_hat = if (p == "U0") stats::median(kap) else NA_real_,
      m2_toy = if (p == "U0") m2 else NA_real_, stringsAsFactors = FALSE)
  }
  m4 <- rm_(pt, "U0", "opp") / rm_(pt, "LVL", "opp"); m4b <- rmB("U0", "opp") / rmB("LVL", "opp")
  pre <- list(m2 = m2, m2_lo = qi(m2b)[1L], m2_hi = qi(m2b)[2L], m4 = m4, m4_lo = qi(m4b)[1L], m4_hi = qi(m4b)[2L])
  list(summary = do.call(rbind, rows), pre = pre)
}

l2d_rule <- function(rep_tab, n_boot = L2D$n_boot, verbose = FALSE) {
  cells <- l2d_cells(); present <- intersect(cells$cell_id, unique(rep_tab$cell_id))
  sp <- split(seq_len(nrow(rep_tab)), rep_tab$cell_id)
  S <- list(); P <- list()
  for (id in present) {
    if (verbose) message("rule: ", id)
    r <- l2d_rule_cell(rep_tab[sp[[id]], , drop = FALSE], id, n_boot); S[[id]] <- r$summary; P[[id]] <- r$pre
  }
  summ <- do.call(rbind, S); rownames(summ) <- NULL
  prec <- l2d_precondition(P, cells)
  cl <- l2d_clauses(summ, prec, cells)
  list(summary = summ, precondition = prec, clauses = cl)
}

# B2.2
l2d_precondition <- function(P, cells) {
  sets <- list(list("v1", "primary", "R5|main|m1|v1"), list("v3", "primary", "R5|main|m1|v3"),
               list("v1", "m0", "R5|main|m0|v1"), list("v3", "m0", "R5|main|m0|v3"), list("v1", "sparse", "R5|sparse|m1|v1"))
  rows <- list()
  for (s in sets) {
    p <- P[[s[[3L]]]]; if (is.null(p)) next
    p1 <- is.finite(p$m2) && p$m2 >= L2D$pre$p1[1L] && p$m2 <= L2D$pre$p1[2L]
    p2 <- is.finite(p$m4) && p$m4 >= L2D$pre$p2[1L] && p$m4 <= L2D$pre$p2[2L]
    rows[[length(rows) + 1L]] <- data.frame(vset = s[[1L]], set = s[[2L]], m2_toy = p$m2, m4_toy = p$m4, p1 = as.integer(p1), p2 = as.integer(p2),
                                            representative = as.integer(p1 && p2), m2_lo = p$m2_lo, m2_hi = p$m2_hi, m4_lo = p$m4_lo, m4_hi = p$m4_hi,
                                            stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}

# B2.3, B2.4, B2.5, Tao's ruling: in_force = 1 for the reading `opp`
l2d_clauses <- function(summ, prec, cells) {
  key <- paste(summ$cell_id, summ$predictor, summ$class, sep = "~")
  get <- function(cell, pred, cls) summ[match(paste(cell, pred, cls, sep = "~"), key), , drop = FALSE]
  rmse <- function(cell, pred, cls) get(cell, pred, cls)$rmse
  cid <- function(reg, v) sprintf("%s|main|m1|%s", reg, v)
  rows <- list()
  add <- function(reading, v, form, clause, cell, cls, thr, strict = FALSE) {
    s <- get(cell, form, cls)
    pass <- is.finite(s$hi) && (if (strict) s$hi < thr else s$hi <= thr)
    att <- if (clause == "1") is.finite(s$hi_ORC) && s$hi_ORC <= L2D$attainable_hi else NA
    rows[[length(rows) + 1L]] <<- data.frame(
      reading = reading, in_force = as.integer(reading == L2D$reading_in_force), vset = v, form = form, clause = clause, cell_id = cell, class = cls,
      ratio = s$ratio_U0, lo = s$lo, hi = s$hi, threshold = thr, pass = as.integer(pass), attainable = if (is.na(att)) NA_integer_ else as.integer(att),
      orc_over_u0 = s$ratio_ORC, orc_over_lvl = rmse(cell, "ORC", cls) / rmse(cell, "LVL", cls), verdict = NA_character_, stringsAsFactors = FALSE)
  }
  r1 <- c("R3", "R4_R1_s13", "R4_R1_s20", "R4_R3_s13", "R4_R3_s20"); r1f <- c("R3", "R4f_R1_s13", "R4f_R1_s20", "R4f_R3_s13", "R4f_R3_s20")
  all10 <- l2d_regimes()$regime[1:10]; noshift <- all10[1:8]
  for (rd in L2D$readings) for (v in c("v1", "v3")) {
    regs <- if (rd %in% c("plan", "opp")) r1 else r1f; cls1 <- if (rd %in% c("plan", "forced")) "uninf" else "opp"
    for (f in c("U1", "U2")) for (rg in regs) {
      add(rd, v, f, "1", cid(rg, v), cls1, L2D$thr$c1)
      if (rd == "forced_opp" && grepl("^R4f", rg)) add(rd, v, f, "1_oppother", cid(rg, v), "opp_other", L2D$thr$c1_oppother)
    }
    for (f in c("U1", "U2", "N0")) {
      for (k in c("uninf", "opp")) add(rd, v, f, "2", cid("R5", v), k, L2D$thr$c2)
      for (rg in all10) add(rd, v, f, "3", cid(rg, v), "inf", L2D$thr$c3)
    }
    for (rg in noshift) for (k in c("inf", "opp", "none")) add(rd, v, "N0", "4a", cid(rg, v), k, L2D$thr$c4a)
    add(rd, v, "N0", "4b", cid("R6_n3", v), "uninf", L2D$thr$c4b, strict = TRUE)
    add(rd, v, "N0", "4b_added", cid("R6_n1", v), "uninf", L2D$thr$c4b_added)
  }
  cl <- do.call(rbind, rows)
  repr <- stats::setNames(prec$representative[prec$set == "primary"], prec$vset[prec$set == "primary"])
  # verdict rows
  vr <- list()
  for (rd in L2D$readings) {
    for (f in c("U1", "U2", "N0")) {
      word <- function(vs) {                                           # vs: configurations that enter
        x <- cl[cl$reading == rd & cl$form == f & cl$vset %in% vs, , drop = FALSE]
        if (f == "N0") return(if (nrow(x) && all(x$pass == 1L)) "passes" else "fails")
        vs <- vs[!is.na(repr[vs]) & repr[vs] == 1L]                    # representative ones only
        if (!length(vs)) return("toy not representative")
        x <- x[x$vset %in% vs, , drop = FALSE]
        c1 <- x[x$clause %in% c("1", "1_oppother"), , drop = FALSE]; c23 <- x[x$clause %in% c("2", "3"), , drop = FALSE]
        c1cells <- split(c1, paste(c1$vset, c1$cell_id)); c1pass <- vapply(c1cells, function(z) all(z$pass == 1L), TRUE)
        att <- vapply(c1cells, function(z) isTRUE(all(z$attainable[z$clause == "1"] == 1L)), TRUE)
        if (all(c1pass) && all(c23$pass == 1L)) "passes"
        else if (all(c23$pass == 1L) && all(!att[!c1pass])) "clause 1 not attainable"
        else "fails; U0 stays"
      }
      for (v in c("v1", "v3", "all")) {
        vs <- if (v == "all") c("v1", "v3") else v
        w <- if (f != "N0" && v != "all" && !isTRUE(unname(repr[v]) == 1L)) "toy not representative" else word(vs)
        vr[[length(vr) + 1L]] <- data.frame(reading = rd, in_force = as.integer(rd == L2D$reading_in_force), vset = v, form = f, clause = "verdict",
                                            cell_id = NA, class = NA, ratio = NA, lo = NA, hi = NA, threshold = NA, pass = NA_integer_, attainable = NA_integer_,
                                            orc_over_u0 = NA, orc_over_lvl = NA, verdict = w, stringsAsFactors = FALSE)
      }
    }
  }
  cl$representative <- unname(repr[cl$vset])
  vv <- do.call(rbind, vr); vv$representative <- ifelse(vv$vset == "all", NA_integer_, unname(repr[vv$vset]))
  rbind(cl, vv)
}

# T9, T10 (table), T11 on the tables
l2d_chk_T9 <- function(summ) {
  regs <- c("R1", "R2", "R3", "R5", "R6_n1", "R6_n3"); worst <- Inf; at <- ""
  for (v in c("v1", "v3")) for (rg in regs) for (k in c("uninf", "inf")) for (f in L2D$forms) {
    id <- sprintf("%s|main|m1|%s", rg, v)
    a <- summ$rmse[summ$cell_id == id & summ$predictor == f & summ$class == k]; b <- summ$rmse[summ$cell_id == id & summ$predictor == "ORC" & summ$class == k]
    if (length(a) == 1L && length(b) == 1L && is.finite(a / b) && a / b < worst) { worst <- a / b; at <- paste(id, f, k) }
  }
  .chk("T9", is.finite(worst) && worst >= 0.985, sprintf("smallest error(form)/error(ORC) = %.4f at %s (needs >= 0.985)", worst, at))
}
l2d_chk_T10_tab <- function(rep_tab) {
  cells <- l2d_cells(); ids <- cells$cell_id[cells$forced == 1L]; bad <- 0L; n <- 0L
  for (id in ids) { x <- rep_tab[rep_tab$cell_id == id & rep_tab$predictor == "U0", ]; n <- n + nrow(x); bad <- bad + sum(x$n_event_opp != 1) }
  .chk("T10_tab", n > 0 && bad == 0L, sprintf("%d replicates of the R4f cells in the table; replicates without event_opp = 1: %d", n, bad))
}
l2d_chk_T11 <- function(tabs, json_file = NULL) {
  pat <- "(^|[\\s\"'=:(,])(/Users/|/home/|/share/|/mnt/|/private/|/tmp/|/var/|/opt/|/usr/|[A-Za-z]:\\\\)"
  msg <- character(0)
  for (nm in names(tabs)) {
    d <- tabs[[nm]]
    if ("split" %in% names(d)) msg <- c(msg, paste(nm, "has a split column"))
    for (cn in names(d)) if (is.character(d[[cn]]) && any(grepl(pat, d[[cn]], perl = TRUE))) msg <- c(msg, paste(nm, cn, "holds an absolute path"))
    if (any(grepl(pat, names(d), perl = TRUE))) msg <- c(msg, paste(nm, "a column name holds an absolute path"))
  }
  if (!is.null(json_file) && file.exists(json_file)) { txt <- readLines(json_file, warn = FALSE); if (any(grepl(pat, txt, perl = TRUE))) msg <- c(msg, "protocol json holds an absolute path"); if (any(grepl("\"split\"", txt))) msg <- c(msg, "protocol json has a field named split") }
  .chk("T11", length(msg) == 0L, if (length(msg)) paste(msg, collapse = "; ") else sprintf("%d tables (and the protocol json) checked: no split column, no absolute path", length(tabs)))
}

# ------------------------------------------------------------------------------------------------------------
# 8. Protocol file (B1.9)
# ------------------------------------------------------------------------------------------------------------
l2d_constants <- function() {
  cells <- l2d_cells(); cells$step <- ifelse(is.na(cells$step), "NA", format(cells$step, digits = 17))
  list(
    id = L2D$id, note = L2D$note, note_sha256 = L2D$note_sha256,
    ruling_20261218 = list(
      text = paste("Tao 2026-12-18: clause 1 is judged in the reading opp (class opp on R3 and the four primary R4 cells).",
                   "The verdict words of B2.5 for U1 and U2 that count are those of the reading opp.",
                   "The readings plan (class uninf), forced and forced_opp are computed and reported beside as B2.3 defines them.",
                   "Majors as sides (m1) in the primary cells, m0 beside. N0 is exempt from clause 1; clauses 2, 3, 4 bind it.",
                   "Every other default of r2 stands."),
      reading_in_force = L2D$reading_in_force, in_force_column = "in_force (1 for opp, 0 for plan, forced, forced_opp) in l2d_toy_clauses.tsv"),
    n_chr = L2D$n_chr, n_side = L2D$n_side, L = L2D$L, sqrtV = as.list(L2D$sqrtV), steps = as.list(L2D$steps), shifts = as.list(L2D$shifts),
    mix_dosage_share = L2D$mix_dosage_share, mix_curvature_share = 0,
    classes_from_M1 = list(n_none = L2D$n_none, n_units = L2D$n_units, n_major_units = L2D$n_major_units, q_mm = l2d_q_mm(),
                           pat = lapply(L2D$pat, as.list), p_main = as.list(l2d_class_probs("main")), p_sparse = as.list(l2d_class_probs("sparse"))),
    major_x = L2D$major_x, major_weights = "equal (x = -1/2 at a major gain side, +1/2 at a major loss side)",
    s0 = L2D$s0, net_column = "N-m: +1 gain / -1 loss, 0 at a side that is a major",
    scale_prior = list(mean_log = L2D$log_scale_mean, sd = L2D$log_scale_sd, mean_log_U2_sigma_u = log(0.01 * sqrt(2))),
    bounds = list(lower_log = L2D$bound_lo, upper_log = L2D$bound_hi, lower_log_U2_sigma_u = log(1e-4 * sqrt(2)), upper_log_U2_sigma_u = log(0.5 * sqrt(2))),
    ctl = L2D$ctl, optimiser = "stats::nlminb(start = prior means, objective, lower, upper, control = ctl); no gradient, no Hessian, no scale",
    alt_starts = L2D$alt_starts, alt_reps = L2D$alt_reps, alt_tol = L2D$alt_tol,
    seeds = list(key = "L2D_TOY_v1|<cell_id>|rep=<r>", boot_key = "L2D_TOY_v1|boot|<cell_id>", rule = "first 7 hex digits of sha256 as integer",
                 rng = "Mersenne-Twister, Inversion, Rejection", draw_order = c("rnorm(88)", "runif(22)", "runif(2)", "runif(22)", "runif(22)", "runif(1)", "runif(44)", "rnorm(44)")),
    bootstrap = list(n_boot = L2D$n_boot, quantile_type = 7),
    thresholds = L2D$thr, precondition = list(p1_band = L2D$pre$p1, p2_band = L2D$pre$p2), attainable_hi = L2D$attainable_hi,
    clause_class_note = "reading plan: uninf; opp: opp; forced: R3 and R4f, uninf; forced_opp: R3 and R4f, opp, and R4f also opp_other <= 1.02",
    n_rep = as.list(L2D$n_rep), time_stop_cpu_h = L2D$time_stop_cpu_h,
    cells = cells)
}
# Fix item 1: not read at run time. Value and source as found at development: R/sparse-joint.R line 1009, in the signature of
# fit_sparse_joint() (defined at line 989): control = list(eval.max = 200, iter.max = 100).
l2d_package_default_control <- function() {
  list(value = list(eval.max = 200, iter.max = 100),
       source = "R/sparse-joint.R line 1009, signature of fit_sparse_joint() (defined at line 989), argument control; copied at development, not read at run time",
       read_at_runtime = FALSE, text = "control = list(eval.max = 200, iter.max = 100)")
}

# ------------------------------------------------------------------------------------------------------------
# 9. Modes
# ------------------------------------------------------------------------------------------------------------
.parse_args <- function(argv) {
  kv <- list(); flags <- character(0)
  for (a in argv) {
    if (grepl("^--[A-Za-z-]+=", a)) { k <- sub("^--([A-Za-z-]+)=.*$", "\\1", a); kv[[k]] <- sub("^--[A-Za-z-]+=", "", a) } else flags <- c(flags, a)
  }
  list(kv = kv, flags = flags)
}
.json <- function(x) jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, pretty = TRUE, null = "null", na = "string")
.canon <- function(x) as.character(jsonlite::toJSON(jsonlite::fromJSON(as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, na = "string")), simplifyVector = FALSE), auto_unbox = TRUE, digits = NA))
l2d_stop <- function(...) { cat("L2D STOP: ", ..., "\n", sep = ""); quit(status = 2L) }

l2d_info_default_files <- function() c("results_local/l1e_toy/input/information_classes.tsv", "results_local/l1e_toy/input/information_classes_side.tsv")

l2d_mode_protocol <- function(a) {
  out <- l2d_outdir(); dir.create(out, recursive = TRUE, showWarnings = FALSE)
  if (dir.exists(file.path(out, "parts")) && length(list.files(file.path(out, "parts")))) l2d_stop("cell outputs exist; the protocol is not rewritten after the first replicate")
  l2d_guard_start()
  ov <- list(); kv <- a$kv
  if (!is.null(kv[["key-col"]])) ov$key <- kv[["key-col"]]
  if (!is.null(kv[["elig-col"]])) ov$elig <- kv[["elig-col"]]
  if (!is.null(kv[["info-col"]])) ov$info <- kv[["info-col"]]
  if (!is.null(kv[["info-scale"]])) ov$scale <- kv[["info-scale"]]
  if (!is.null(kv[["fval-col"]])) ov$fval <- kv[["fval-col"]]
  if (!is.null(kv[["state-col"]])) ov$state <- strsplit(kv[["state-col"]], ",", fixed = TRUE)[[1L]]
  files <- if (!is.null(kv[["info-file"]])) kv[["info-file"]] else l2d_info_default_files()
  cand <- list()
  for (f in files) {
    full <- file.path(L2D_STUDY, f)
    if (!file.exists(full)) { cat("information file not found: ", f, "\n", sep = ""); next }
    tab <- l2d_read_info_table(f)
    cat("file ", f, ": ", nrow(tab), " rows after the split rule (split column used: ", attr(tab, "split_used"), "); columns: ", paste(names(tab), collapse = ", "), "\n", sep = "")
    ro <- l2d_detect_roles(names(tab), ov)
    cat("  roles ok: ", ro$ok, if (length(ro$reason)) paste0(" (", paste(ro$reason, collapse = "; "), ")") else "", "\n", sep = "")
    cand[[f]] <- list(tab = tab, roles = ro)
  }
  holds <- Filter(function(z) z$roles$ok, cand)
  if (!length(holds)) l2d_stop("neither information file holds the three roles (data-set key, eligibility flag, information); see the lines above (B1.5: stop)")
  # a state column is needed to apply the one-row-per-state rule
  for (nm in names(holds)) { st <- holds[[nm]]$roles$state; if (length(st) == 1L && is.na(st)) l2d_stop("no state column found in ", nm, "; give --state-col=NAME (or --state-col=none if every row is one state)") }
  infos <- lapply(holds, function(z) l2d_info_from_table(z$tab, z$roles))
  use <- names(holds)[1L]
  if (length(holds) == 2L) {
    if (!identical(infos[[1L]]$table_sha256, infos[[2L]]$table_sha256)) l2d_stop("both information files hold the roles but their eligible rows disagree (data-set key, state or information); B1.5: stop")
    use <- l2d_info_default_files()[1L]; if (!use %in% names(holds)) use <- names(holds)[1L]
    cat("both files hold the roles and agree; using ", use, "\n", sep = "")
  }
  info <- infos[[use]]; ro <- holds[[use]]$roles
  Jall <- unlist(info$J, use.names = FALSE)
  rec <- list(file = use, sha256 = l2d_info_sha256(use), split_column_used = isTRUE(attr(holds[[use]]$tab, "split_used")),
              columns = list(key = ro$key, eligible = ro$elig, information = ro$info, scale = ro$scale, fitness_value = ro$fval, state = as.list(ro$state)),
              conversion = if (identical(ro$scale, "f")) "J_g = J_f * f^2 (df/dg = f), f = the fitness value column, per state" else "none: the information column is on the scale of g",
              header = names(holds[[use]]$tab), n_rows_read = nrow(holds[[use]]$tab), n_rows_eligible = info$n_rows_elig, n_states_eligible = info$n_states_elig,
              n_states_kept = info$n_states, n_data_sets = length(info$keys), J_g_min = min(Jall), J_g_median = stats::median(Jall), J_g_max = max(Jall),
              derived_sha256 = info$derived_sha256, table_sha256 = info$table_sha256, major_J = "the largest J_g of the data set d",
              draws = "keys sorted ascending (C locale); within a data set J_g ascending; one data set per replicate uniformly; J of each side from d's kept states with replacement")
  proto <- list(constants = l2d_constants(), package_default_control = l2d_package_default_control(), information = rec)
  pj <- file.path(out, "l2d_toy_protocol.json"); writeLines(as.character(.json(proto)), pj)
  h <- l2d_sha256_file(pj); writeLines(paste0(h, "  l2d_toy_protocol.json"), file.path(out, "l2d_toy_protocol.sha256"))
  cat("protocol written; sha256 ", h, "\n", sep = "")
  invisible(h)
}

# read the protocol back, verify its hash and the information file; returns list(proto, info)
l2d_load_protocol <- function(check_info = TRUE) {
  out <- l2d_outdir(); pj <- file.path(out, "l2d_toy_protocol.json"); ph <- file.path(out, "l2d_toy_protocol.sha256")
  if (!file.exists(pj) || !file.exists(ph)) l2d_stop("no protocol file; run --protocol first")
  want <- strsplit(readLines(ph, warn = FALSE)[1L], " ", fixed = TRUE)[[1L]][1L]; have <- l2d_sha256_file(pj)
  if (!identical(want, have)) l2d_stop("the protocol json's sha256 changed (", have, " against ", want, "); refusing")
  proto <- jsonlite::fromJSON(pj, simplifyVector = FALSE)
  if (!identical(.canon(proto$constants), .canon(l2d_constants()))) l2d_stop("the constants of the code differ from the constants in the protocol json; refusing")
  info <- NULL
  if (check_info) {
    rec <- proto$information
    h <- l2d_info_sha256(rec$file); if (!identical(h, rec$sha256)) l2d_stop("the information file's sha256 changed since the protocol was written; refusing")
    tab <- l2d_read_info_table(rec$file)
    ro <- list(key = rec$columns$key, elig = rec$columns$eligible, info = rec$columns$information, scale = rec$columns$scale,
               fval = if (is.null(rec$columns$fitness_value) || identical(rec$columns$fitness_value, "NA")) NA_character_ else rec$columns$fitness_value,
               state = unlist(rec$columns$state))
    info <- l2d_info_from_table(tab, ro)
    if (!identical(info$derived_sha256, rec$derived_sha256) || !identical(info$table_sha256, rec$table_sha256)) l2d_stop("the information derived from the file differs from the protocol's; refusing")
  }
  list(proto = proto, info = info, dir = out)
}

l2d_mode_time <- function() {
  l2d_guard_start(); P <- l2d_load_protocol(); info <- P$info
  cells <- l2d_cells(); cell <- .cellrow(cells, "R5|main|m1|v1"); tm <- new.env(); tm$alt <- 0
  c0 <- proc.time(); d <- l2d_run_cell(cell, info, tm = tm, from = 1L, to = 200L); c1 <- proc.time()
  cpu <- (c1[["user.self"]] + c1[["sys.self"]]) - (c0[["user.self"]] + c0[["sys.self"]]); el <- c1[["elapsed"]] - c0[["elapsed"]]
  alt_share <- min(1, tm$alt / max(el, 1e-9)); cpu_alt <- cpu * alt_share; cpu_main <- cpu - cpu_alt
  tot_rep <- sum(l2d_cells()$n_rep); n_alt <- sum(pmin(l2d_cells()$n_rep, L2D$alt_reps))
  proj <- (cpu_main / 200 * tot_rep + cpu_alt / 200 * n_alt) / 3600
  txt <- c(sprintf("replicates timed: 200 of R5|main|m1|v1 (all six predictors, with the extra starts of B1.8)"),
           sprintf("cpu seconds: %.3f; elapsed seconds: %.3f; of the elapsed time, extra starts: %.3f", cpu, el, tm$alt),
           sprintf("cpu seconds per replicate without extra starts: %.5f", cpu_main / 200), sprintf("cpu seconds per replicate for the extra starts: %.5f", cpu_alt / 200),
           sprintf("replicates in the plan: %d; with extra starts: %d", tot_rep, n_alt),
           sprintf("projected total CPU-h (B3.3, without the bootstrap of --rule): %.3f", proj), sprintf("limit: %g CPU-h", L2D$time_stop_cpu_h))
  writeLines(txt, file.path(P$dir, "l2d_toy_time.txt")); cat(paste(txt, collapse = "\n"), "\n")
  if (proj >= L2D$time_stop_cpu_h) l2d_stop(sprintf("the projection is %.3f CPU-h, which is %g or more; not going on (B3.3)", proj, L2D$time_stop_cpu_h))
  invisible(proj)
}

.part_file <- function(dir, cell_id) file.path(dir, "parts", paste0(gsub("|", "__", cell_id, fixed = TRUE), ".tsv.gz"))
.write_gz <- function(d, f) { tmp <- paste0(f, ".tmp"); con <- gzfile(tmp, "w"); utils::write.table(d, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); close(con); file.rename(tmp, f) }
.read_gz <- function(f) {
  hd <- strsplit(readLines(gzfile(f), n = 1L), "\t", fixed = TRUE)[[1L]]
  cc <- rep("numeric", length(hd)); cc[hd %in% c("cell_id", "predictor")] <- "character"; cc[hd %in% c("rep", "seed")] <- "integer"
  utils::read.delim(gzfile(f), stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}

l2d_mode_run <- function() {
  l2d_guard_start(); P <- l2d_load_protocol(); info <- P$info; out <- P$dir
  # Fix item 4 (B3.3): --run goes on only if l2d_toy_time.txt exists and shows a projection under the limit.
  tf <- file.path(out, "l2d_toy_time.txt")
  if (!file.exists(tf)) l2d_stop("no l2d_toy_time.txt; run --time first (B3.3)")
  pl <- grep("^projected total CPU-h", readLines(tf, warn = FALSE), value = TRUE)
  pv <- if (length(pl) == 1L) suppressWarnings(as.numeric(sub("^.*: ", "", pl))) else NA_real_
  if (!is.finite(pv) || pv >= L2D$time_stop_cpu_h) l2d_stop("l2d_toy_time.txt does not show a projection under ", L2D$time_stop_cpu_h, " CPU-h (found: ", if (is.finite(pv)) pv else "none", ")")
  dir.create(file.path(out, "parts"), showWarnings = FALSE)
  cells <- l2d_cells(); cf <- file.path(out, "l2d_toy_cells.tsv")
  if (!file.exists(cf)) utils::write.table(cells, cf, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  pre_f <- file.path(out, "l2d_toy_checks_prerun.txt")
  if (!file.exists(pre_f) || any(grepl("\tFAIL\t", readLines(pre_f, warn = FALSE)))) {
    cat("checks of B3.4 that need a generator ...\n"); ck <- l2d_prerun_checks(info)
    writeLines(c(sprintf("information file sha256 at the start\t%s", P$proto$information$sha256), sprintf("protocol sha256 at the start\t%s", l2d_sha256_file(file.path(out, "l2d_toy_protocol.json"))), l2d_format_checks(ck)), pre_f)
    cat(paste(l2d_format_checks(ck), collapse = "\n"), "\n")
    if (!all(ck$pass)) l2d_stop("a check of B3.4 failed; the step stops and reports (see l2d_toy_checks_prerun.txt)")
  }
  for (i in seq_len(nrow(cells))) {
    cell <- cells[i, , drop = FALSE]; pf <- .part_file(out, cell$cell_id)
    if (file.exists(pf)) { cat(sprintf("[%d/%d] %s: exists, skipped\n", i, nrow(cells), cell$cell_id)); next }
    t0 <- proc.time()[["elapsed"]]; d <- l2d_run_cell(cell, info); .write_gz(d, pf)
    cat(sprintf("[%d/%d] %s: %d replicates in %.0f s\n", i, nrow(cells), cell$cell_id, cell$n_rep, proc.time()[["elapsed"]] - t0))
  }
  rf <- file.path(out, "l2d_toy_rep.tsv.gz")
  all_d <- do.call(rbind, lapply(cells$cell_id, function(id) .read_gz(.part_file(out, id))))
  .write_gz(all_d, rf)
  # end checks
  h_end <- l2d_sha256_file(file.path(out, "l2d_toy_protocol.json")); h_want <- strsplit(readLines(file.path(out, "l2d_toy_protocol.sha256"), warn = FALSE)[1L], " ", fixed = TRUE)[[1L]][1L]
  i_end <- l2d_info_sha256(P$proto$information$file)
  end <- c(sprintf("protocol sha256 at the end\t%s\t%s", h_end, if (identical(h_end, h_want)) "unchanged" else "CHANGED"),
           sprintf("information file sha256 at the end\t%s\t%s", i_end, if (identical(i_end, P$proto$information$sha256)) "unchanged" else "CHANGED"))
  cat(paste0(end, collapse = "\n"), "\n"); cat(end, file = pre_f, sep = "\n", append = TRUE)
  if (!identical(h_end, h_want) || !identical(i_end, P$proto$information$sha256)) l2d_stop("a hash changed during the run")
  invisible(TRUE)
}

l2d_mode_rule <- function() {
  l2d_guard_start(); P <- l2d_load_protocol(check_info = FALSE); out <- P$dir
  rf <- file.path(out, "l2d_toy_rep.tsv.gz"); if (!file.exists(rf)) l2d_stop("no replicate table; run --run first")
  cat("reading the replicate table ...\n"); rep_tab <- .read_gz(rf)
  r <- l2d_rule(rep_tab, verbose = TRUE)
  w <- function(d, nm) utils::write.table(d, file.path(out, nm), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  w(r$summary, "l2d_toy_summary.tsv"); w(r$precondition, "l2d_toy_precondition.tsv"); w(r$clauses, "l2d_toy_clauses.tsv")
  pre_f <- file.path(out, "l2d_toy_checks_prerun.txt")
  ck <- rbind(l2d_chk_T9(r$summary), l2d_chk_T10_tab(rep_tab),
              l2d_chk_T11(list(rep = rep_tab, summary = r$summary, precondition = r$precondition, clauses = r$clauses, cells = utils::read.delim(file.path(out, "l2d_toy_cells.tsv"), stringsAsFactors = FALSE)),
                          file.path(out, "l2d_toy_protocol.json")))
  h_end <- l2d_sha256_file(file.path(out, "l2d_toy_protocol.json")); h_want <- strsplit(readLines(file.path(out, "l2d_toy_protocol.sha256"), warn = FALSE)[1L], " ", fixed = TRUE)[[1L]][1L]
  ck <- rbind(ck, .chk("protocol_hash", identical(h_end, h_want), sprintf("protocol json sha256 %s against the recorded %s", h_end, h_want)))
  pre <- if (file.exists(pre_f)) readLines(pre_f, warn = FALSE) else "MISSING: l2d_toy_checks_prerun.txt (the checks of --run)"
  writeLines(c("# checks before and during the run (written by --run)", pre, "# checks on the tables (written by --rule)", l2d_format_checks(ck)), file.path(out, "l2d_toy_checks.txt"))
  cat(paste(l2d_format_checks(ck), collapse = "\n"), "\n")
  v <- r$clauses[r$clauses$clause == "verdict" & r$clauses$vset == "all", c("reading", "in_force", "form", "verdict")]
  print(v, row.names = FALSE)
  invisible(r)
}

l2d_main <- function(argv) {
  a <- .parse_args(argv); modes <- intersect(a$flags, c("--protocol", "--time", "--run", "--rule"))
  if (length(modes) != 1L) { cat("usage: Rscript R/kn_l2d_toy_Ver2.R --protocol | --time | --run | --rule\n"); return(invisible(2L)) }
  res <- tryCatch({
    switch(modes, "--protocol" = l2d_mode_protocol(a), "--time" = l2d_mode_time(), "--run" = l2d_mode_run(), "--rule" = l2d_mode_rule())
    0L
  }, kn_sealed_split_read = function(e) {                  # the guard refused a read: stop and report, never go around it
    cat("L2D STOP: the split guard refused a read: ", conditionMessage(e), "\n", sep = ""); 3L
  }, error = function(e) { cat("L2D ERROR: ", conditionMessage(e), "\n", sep = ""); 1L })
  invisible(res)
}

.l2d_args <- commandArgs(trailingOnly = FALSE)
.l2d_self <- sub("^--file=", "", .l2d_args[grep("^--file=", .l2d_args)])
if (!interactive() && length(.l2d_self) == 1L && basename(.l2d_self) == "kn_l2d_toy_Ver2.R") {
  quit(status = l2d_main(commandArgs(trailingOnly = TRUE)))
}
