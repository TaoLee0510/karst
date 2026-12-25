# W1.1 checks 3 and 4: the verdicts, from the files that checks/w11/opt_fit.R
# saved. Loads no karst.
#
#   Rscript checks/w11/opt_compare.R
#
# Per fit (limits fixed before the fits ran):
#   finite     both objectives finite; predict() finite on every scored
#              karyotype
#   settings   the fit's settings hold exactly the options asked for
#   rebuild    the fit rebuilt from its settings has the fit's states; the
#              stored mode has a gradient of at most 1e-5 in it; expected
#              counts, sd of the log birth rates, relative fitness and trend
#              covariance recomputed from it differ from the fit's by at most
#              1e-8; so does the trend the template reports from
#              sparse_joint_fit_design() times the coefficients; the model
#              variance of the relative fitness differs by at most 1e-12.
#              (The first smoke run, before any recorded fit, showed that the
#              limit of 1e-8 first written for the model sd was ill-posed:
#              the sd of the reference against itself is the square root of
#              rounding error. It is compared as a variance since; the sd
#              difference is still in the table.)
#   design     the design equals the one written by hand from NOTES.md
#              (at most 1e-12); predict() away from the domain equals the
#              hand-built trend (at most 1e-10)
#   proof      every yes/no item of the variant's proof is yes; the same-point
#              difference of the joint densities equals the hand-computed
#              prior terms (at most 1e-8); B8's weights sum to 1 and the
#              average equals the hand-made one (at most 1e-12)
# Writes out/opt.tsv (one row per fit), out/opt_proof.tsv (every item of every
# proof) and out/opt.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup(NULL)
files <- list.files(file.path(bp_out, "opt"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)
option_of <- c(A1 = "driver_chromosomes", B4 = "initial_centring", B7 = "initial_prior_override",
               B8 = "history_combine", C1 = "driver_step", C2 = "chromosome_effect", E2 = "domain",
               E3 = "domain_observed", F1 = "major_residual_scale")
runs <- if (file.exists(file.path(bp_out, "runs.tsv"))) utils::read.delim(file.path(bp_out, "runs.tsv")) else NULL

flatten <- function(x, prefix = "") {
  out <- list()
  for (name in names(x)) {
    value <- x[[name]]
    label <- if (nzchar(prefix)) paste(prefix, name, sep = ".") else name
    if (is.list(value) && !is.data.frame(value)) {
      out <- c(out, flatten(value, label))
    } else {
      text <- if (is.numeric(value)) paste(signif(value, 10), collapse = " ") else paste(as.character(value), collapse = " ")
      if (!is.null(names(value)) && length(value) > 1L) {
        text <- paste(sprintf("%s=%s", names(value), if (is.numeric(value)) signif(value, 10) else as.character(value)),
                      collapse = " ")
      }
      out[[label]] <- text
    }
  }
  out
}
all_true <- function(x) {
  flags <- unlist(lapply(x, function(v) if (is.logical(v) && length(v) == 1L) v))
  if (length(flags)) all(flags, na.rm = TRUE) else TRUE
}

rows <- list(); proofs <- list()
for (file in files) {
  o <- readRDS(file)
  parts <- strsplit(o$variant, "+", fixed = TRUE)[[1L]]
  wanted <- sort(unname(option_of[intersect(parts, names(option_of))]))
  have <- sort(strsplit(o$general$settings_options, ",", fixed = TRUE)[[1L]])
  r <- o$rebuild
  rebuilt <- max(r$expected, r$log_birth_sd, r$relative_fitness, r$covariance, r$mode_g, r$trend_report)
  p <- o$proof
  proof_flags <- all(vapply(p, all_true, logical(1)))
  same_point <- if (!is.null(p$same_point)) abs(p$same_point[["error"]]) else NA_real_
  b8 <- p$b8
  b8_ok <- is.null(b8) || (abs(b8$weight_sum - 1) <= 1e-12 && b8$weights_by_hand <= 1e-12 &&
                             b8$average_vs_hand <= 1e-12 && b8$average_sd_vs_hand <= 1e-12 &&
                             b8$summary_vs_hand <= 1e-12)
  run <- if (!is.null(runs)) runs[runs$step == paste0("opt_", o$variant) & runs$label == o$dataset_id, ] else NULL
  # How far the fit is from the default fit of the same data set (check 2,
  # lib_bp, options unset), on the states both have: a fact, not a criterion.
  default_path <- file.path(bp_out, "i1", "bp_unset", paste0(o$dataset_id, ".rds"))
  from_default <- NA_real_
  if (file.exists(default_path)) {
    d0 <- readRDS(default_path)$fit$summary
    both <- intersect(d0$karyotype, o$fit$summary$karyotype)
    from_default <- max(abs(d0$relative_fitness[match(both, d0$karyotype)] -
                              o$fit$summary$relative_fitness[match(both, o$fit$summary$karyotype)]))
  }
  row <- data.frame(
    variant = o$variant, dataset_id = o$dataset_id,
    n_states = o$general$n_states, n_major = o$general$n_major, default_n_states = o$general$default_n_states,
    convergence = o$general$convergence, default_convergence = o$general$default_convergence,
    history = o$general$history, default_history = o$general$default_history,
    objective = o$general$objective, seconds = round(o$seconds, 1),
    peak_mb = if (!is.null(run) && nrow(run)) utils::tail(run$peak_mb, 1L) else NA,
    finite = isTRUE(o$general$finite) && o$predict$not_finite == 0L,
    settings = identical(wanted, have),
    rebuild_gradient = r$gradient, rebuild_max_abs = rebuilt,
    rebuild_variance = r$relative_variance_model, rebuild_sd = r$relative_sd_model,
    rebuild = isTRUE(r$states_equal) && isTRUE(r$gradient <= 1e-5) && isTRUE(rebuilt <= 1e-8) &&
      isTRUE(r$relative_variance_model <= 1e-12),
    gradient_without_options = r$gradient_without_options,
    design_max_abs = o$design$max_abs, trend_max_abs = if (is.null(o$predict$trend_max_abs)) NA else o$predict$trend_max_abs,
    design = isTRUE(o$design$max_abs <= 1e-12) && o$design$columns == o$design$hand_columns &&
      (is.null(o$predict$trend_max_abs) || isTRUE(o$predict$trend_max_abs <= 1e-10)),
    same_point_error = same_point,
    proof = proof_flags && (is.na(same_point) || same_point <= 1e-8) && b8_ok,
    from_default = from_default, warnings = length(o$warnings), stringsAsFactors = FALSE)
  row$pass <- row$finite && row$settings && row$rebuild && row$design && row$proof
  rows[[length(rows) + 1L]] <- row
  flat <- flatten(c(list(general = o$general[setdiff(names(o$general), "scales")], scales = as.list(o$general$scales),
                         rebuild = r, design = o$design, predict = o$predict), p))
  proofs[[length(proofs) + 1L]] <- data.frame(variant = o$variant, dataset_id = o$dataset_id, item = names(flat),
                                              value = unlist(flat, use.names = FALSE), stringsAsFactors = FALSE)
}
opt <- do.call(rbind, rows)
opt <- opt[order(nchar(opt$variant) > 2L, opt$variant, opt$dataset_id), ]
proof <- do.call(rbind, proofs)
utils::write.table(opt, file.path(bp_out, "opt.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
utils::write.table(proof, file.path(bp_out, "opt_proof.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

single <- opt[!grepl("+", opt$variant, fixed = TRUE), ]
combined <- opt[grepl("+", opt$variant, fixed = TRUE), ]
lines <- c("W1.1 checks 3 and 4: options set (lib_bp)", sprintf("Compared at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), "",
           "Check 3, each option set, on a control and one data set per timing:")
for (v in unique(single$variant)) {
  d <- single[single$variant == v, ]
  lines <- c(lines, sprintf("%s  %s: %d data sets; finite %d, settings %d, rebuild %d (gradient at most %.2g, differences at most %.2g), design %d, proof %d; states %s (default %s); convergence %s (default %s); %s s",
                            if (all(d$pass)) "PASS" else "FAIL", v, nrow(d), sum(d$finite), sum(d$settings), sum(d$rebuild),
                            max(d$rebuild_gradient), max(d$rebuild_max_abs), sum(d$design), sum(d$proof),
                            paste(d$n_states, collapse = "/"), paste(d$default_n_states, collapse = "/"),
                            paste(d$convergence, collapse = "/"), paste(d$default_convergence, collapse = "/"),
                            paste(d$seconds, collapse = "/")))
}
lines <- c(lines, "", "Check 4, options together:")
for (i in seq_len(nrow(combined))) {
  d <- combined[i, ]
  lines <- c(lines, sprintf("%s  %s on %s: finite %s, settings %s, rebuild %s (gradient %.2g, differences %.2g), design %s, proof %s; %d states; convergence %d; %s s",
                            if (d$pass) "PASS" else "FAIL", d$variant, d$dataset_id, d$finite, d$settings, d$rebuild,
                            d$rebuild_gradient, d$rebuild_max_abs, d$design, d$proof, d$n_states, d$convergence, d$seconds))
}
lines <- c(lines, "", sprintf("%d of %d fits pass", sum(opt$pass), nrow(opt)))
writeLines(lines, file.path(bp_out, "opt.txt"))
cat(lines, sep = "\n")
