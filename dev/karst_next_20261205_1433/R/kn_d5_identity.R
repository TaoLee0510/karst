# kn_d5_identity.R -- items 2 to 4 of the L2 identity check (step D6 of karst_next writes it; design/D5_L2.md 8.1; stop rule
# "bit identity" of PLAN_Ver6 13). Item 1 (off = base) is stage 2's own script, R/kn_d2_identity.R, run on the three
# libraries; hpc/d5_identity.sh (build/d5/identity_local.sh on the Mac) runs all items and writes the gate.
#
#   Rscript R/kn_d5_identity.R oracle OUT.rds
#       item 2 ("oracle options unchanged"): with the karst that R_LIBS puts first, on the two-time-point synthetic data sets
#       of R/kn_d2_identity.R (at each beta of theirs), one fit with `driver_chromosomes = 3` alone and one with
#       `initial_prior_override` alone (the made-up frame: every karyotype of the counts; mean log(count at the first time
#       point + 0.5); sd 0.5), each followed by as_alfak() and predict() as in R/kn_d2_identity.R. Writes OUT.rds in the
#       format of R/kn_d2_identity.R `fit`, so that its `compare` compares lib_d5_l2 with lib_d2_oracle.
#   Rscript R/kn_d5_identity.R screen OUT.tsv
#       items 3 and 4, inside lib_d5_l2 (one process; KnD5Build must be "l2"): on the same cases,
#         3. `chromosome_screen = list(threshold = Inf, max = 3)` and `list(threshold = Inf, max = 1)` (the calibration
#            pass): the returned fit equals the default fit of the same build in every element but
#            settings$chromosome_screen, diagnostics$chromosome_screen and diagnostics$seconds;
#         4. `chromosome_screen = list(threshold = 1e-300, max = 3)` with S its returned set: the returned fit equals
#            fit_sparse_joint(driver_chromosomes = S) of the same build, with the same three exceptions.
#       Every comparison is identical(). Prints SAME / DIFF lines, how many cases moved a chromosome, and "SCREEN PASS" or
#       "SCREEN FAIL"; exit 0 only on PASS. If no case moves a chromosome, item 4 is "not shown here" (note 8.1: item 5, the
#       free check of every array, then carries it) and the script says so; that is not a failure.
#
# Data: SYNTHETIC counts only (kn_d2_identity_datasets() of R/kn_d2_identity.R, the dry-run data sets of RUN-2, made again
# with the same seed). No population, data set, fit or result of the study is read. Setup: the strict guard first
# (R/kn_boot_guard.R); KN_STUDY is found from this file's path. Seeds: set.seed(4000 + 10 i) before the i-th fit, as stage 2;
# as_alfak(seed = that + 1). The fits use no random number (R/tests/test_kn_d5.R section 6); the seeds keep as_alfak's draws
# the same in both libraries.

KD5_ID <- list(
  version = "D6 identity Ver1",
  driver = 3L,                                   # item 2: driver_chromosomes = 3
  override_sd = 0.5,                             # item 2: the made-up frame
  strip_settings = "chromosome_screen", strip_diagnostics = c("chromosome_screen", "seconds")
)

# The two-time-point cases of the stage-2 identity data sets: list(key, counts, beta, seed).
kn_d5_id_cases <- function() {
  out <- list(); i <- 0L
  for (ds in kn_d2_identity_datasets()) for (beta in ds$betas) {
    i <- i + 1L
    if (ncol(ds$counts) != 2L) next
    out[[length(out) + 1L]] <- list(key = sprintf("%s|beta=%s", ds$name, format(beta, scientific = TRUE)), counts = ds$counts, beta = beta,
                                    seed = 4000L + 10L * i)
  }
  out
}

# The made-up initial_prior_override frame of item 2.
kn_d5_id_frame <- function(counts) {
  data.frame(karyotype = rownames(counts), mean = log(as.numeric(counts[, 1L]) + 0.5), sd = KD5_ID$override_sd, stringsAsFactors = FALSE)
}

# One fit as R/kn_d2_identity.R makes it (kn_d2_identity_fit_one), with `extra` arguments added to the fit call.
kn_d5_id_fit_one <- function(counts, beta, seed, extra = list()) {
  storage.mode(counts) <- "double"
  times <- as.numeric(colnames(counts))
  set.seed(seed)
  warned <- character(0)
  fit <- withCallingHandlers(do.call(karst::fit_sparse_joint, c(list(counts, dt = diff(times), beta = beta), extra)),
                             warning = function(w) { warned <<- c(warned, conditionMessage(w)); invokeRestart("muffleWarning") })
  out <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = times[1L], xval = FALSE, seed = seed + 1L)
  pred <- stats::predict(fit, as.character(out$landscape$k))
  seconds <- fit$diagnostics$seconds
  fit$diagnostics$seconds <- NULL
  list(fit = fit, landscape = out$landscape, bootstrap_res = out$bootstrap_res, prediction = pred, warnings = warned, seconds = seconds)
}

# A fit object without the three elements note 8.1 items 3 and 4 except.
kn_d5_id_strip <- function(fit) {
  for (k in KD5_ID$strip_settings) fit$settings[[k]] <- NULL
  for (k in KD5_ID$strip_diagnostics) fit$diagnostics[[k]] <- NULL
  fit
}

# The names of the top-level elements (and of the elements of settings and diagnostics) where two fits differ.
kn_d5_id_where <- function(a, b) {
  top <- union(names(a), names(b))
  d <- top[!vapply(top, function(k) identical(a[[k]], b[[k]]), NA)]
  sub <- unlist(lapply(intersect(d, c("settings", "diagnostics", "trend")), function(k) {
    n <- union(names(a[[k]]), names(b[[k]])); paste0(k, "$", n[!vapply(n, function(j) identical(a[[k]][[j]], b[[k]][[j]]), NA)])
  }))
  paste(utils::head(c(setdiff(d, c("settings", "diagnostics", "trend")), sub), 8L), collapse = ",")
}

kn_d5_id_info <- function() {
  d <- utils::packageDescription("karst")
  dir <- system.file(package = "karst")
  sha <- function(f) if (file.exists(f)) digest::digest(file = f, algo = "sha256") else NA_character_
  build <- if (!is.null(d$KnD5Build)) paste0("d5:", d$KnD5Build) else if (!is.null(d$KnD2Build)) d$KnD2Build else NA_character_
  list(build = build, version = d$Version, so_sha256 = sha(file.path(dir, "libs", "karst.so")), rdb_sha256 = sha(file.path(dir, "R", "karst.rdb")),
       options_present = intersect(c("driver_chromosomes", "initial_prior_override", "chromosome_prior", "chromosome_df", "chromosome_screen"),
                                   names(formals(karst::fit_sparse_joint))),
       R = R.version.string, platform = R.version$platform, node = Sys.info()[["nodename"]], identity_version = KD5_ID$version)
}

kn_d5_id_main <- function(argv) {
  if (length(argv) != 2L || !(argv[[1L]] %in% c("oracle", "screen"))) stop("usage: kn_d5_identity.R oracle OUT.rds | screen OUT.tsv", call. = FALSE)
  suppressPackageStartupMessages(requireNamespace("karst"))
  info <- kn_d5_id_info()
  cat(sprintf("karst %s, build %s, options: %s\n", info$version, info$build, paste(info$options_present, collapse = ", ")))
  cases <- kn_d5_id_cases()
  if (argv[[1L]] == "oracle") {
    res <- list()
    for (cs in cases) {
      for (opt in c("driver", "override")) {
        extra <- if (opt == "driver") list(driver_chromosomes = KD5_ID$driver) else list(initial_prior_override = kn_d5_id_frame(cs$counts))
        key <- sprintf("%s|%s", cs$key, opt)
        r <- kn_d5_id_fit_one(cs$counts, cs$beta, cs$seed, extra)
        cat(sprintf("  %s: %d states, convergence %s, %.1f s\n", key, nrow(r$fit$summary), format(r$fit$diagnostics$convergence), r$seconds))
        res[[key]] <- r
      }
    }
    info$cases <- "all two-time-point cases; driver_chromosomes = 3 and initial_prior_override, each alone"
    dir.create(dirname(argv[[2L]]), recursive = TRUE, showWarnings = FALSE)
    saveRDS(list(info = info, fits = res), argv[[2L]])
    cat("written ", argv[[2L]], "\n", sep = "")
    return(invisible(0L))
  }
  if (!identical(info$build, "d5:l2")) stop("items 3 and 4 run in lib_d5_l2 only (KnD5Build l2); this karst is ", info$build, call. = FALSE)
  rows <- list(); moved_cases <- 0L
  fit <- function(cs, extra) {
    storage.mode(cs$counts) <- "double"
    set.seed(cs$seed)
    suppressWarnings(do.call(karst::fit_sparse_joint, c(list(cs$counts, dt = diff(as.numeric(colnames(cs$counts))), beta = cs$beta), extra)))
  }
  add <- function(case, item, check, a, b, note = "") {
    same <- identical(kn_d5_id_strip(a), kn_d5_id_strip(b))
    rows[[length(rows) + 1L]] <<- data.frame(case = case, item = item, check = check, identical = same,
                                             differs_in = if (same) "" else kn_d5_id_where(kn_d5_id_strip(a), kn_d5_id_strip(b)), note = note, stringsAsFactors = FALSE)
  }
  for (cs in cases) {
    t0 <- proc.time()[["elapsed"]]
    f0 <- fit(cs, list())
    f_inf3 <- fit(cs, list(chromosome_screen = list(threshold = Inf, max = 3)))
    f_inf1 <- fit(cs, list(chromosome_screen = list(threshold = Inf, max = 1)))
    add(cs$key, 3L, "threshold Inf, max 3 = default", f_inf3, f0, sprintf("stages %d, moved %d", nrow(f_inf3$diagnostics$chromosome_screen$stages), length(f_inf3$diagnostics$chromosome_screen$moved)))
    add(cs$key, 3L, "threshold Inf, max 1 = default", f_inf1, f0, sprintf("stages %d, moved %d", nrow(f_inf1$diagnostics$chromosome_screen$stages), length(f_inf1$diagnostics$chromosome_screen$moved)))
    f_tiny <- fit(cs, list(chromosome_screen = list(threshold = 1e-300, max = 3)))
    S <- f_tiny$settings$driver_chromosomes
    if (length(S)) {
      moved_cases <- moved_cases + 1L
      fS <- fit(cs, list(driver_chromosomes = S))
      add(cs$key, 4L, sprintf("threshold 1e-300, max 3 = driver_chromosomes %s", paste(S, collapse = ",")), f_tiny, fS,
          sprintf("moved %s; stop: %s", paste(f_tiny$diagnostics$chromosome_screen$moved, collapse = ","), f_tiny$diagnostics$chromosome_screen$stop))
    } else {
      rows[[length(rows) + 1L]] <- data.frame(case = cs$key, item = 4L, check = "threshold 1e-300, max 3: no chromosome moved", identical = NA,
                                              differs_in = "", note = paste("stop:", f_tiny$diagnostics$chromosome_screen$stop), stringsAsFactors = FALSE)
    }
    cat(sprintf("  %s: %.1f s\n", cs$key, proc.time()[["elapsed"]] - t0))
  }
  tab <- do.call(rbind, rows)
  for (i in seq_len(nrow(tab))) cat(sprintf("%s item %d | %s | %s%s%s\n", if (is.na(tab$identical[i])) "NONE" else if (tab$identical[i]) "SAME" else "DIFF", tab$item[i], tab$case[i], tab$check[i],
                                            if (nzchar(tab$note[i])) paste0(" (", tab$note[i], ")") else "", if (nzchar(tab$differs_in[i])) paste0(" differs in: ", tab$differs_in[i]) else ""))
  dir.create(dirname(argv[[2L]]), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(tab, argv[[2L]], sep = "\t", quote = FALSE, row.names = FALSE)
  pass <- all(tab$identical[!is.na(tab$identical)]) && any(tab$item == 3L)
  cat(sprintf("cases that moved a chromosome (item 4 shown): %d of %d%s\n", moved_cases, length(cases),
              if (moved_cases == 0L) "; item 4 is not shown here: the free check of every array (note 8.1 item 5) carries it" else ""))
  cat(sprintf("%s: %d of %d comparisons identical\n", if (pass) "SCREEN PASS" else "SCREEN FAIL", sum(tab$identical, na.rm = TRUE), sum(!is.na(tab$identical))))
  invisible(if (pass) 0L else 1L)
}

# Run only when this file is the script of the Rscript call (the tests source it for its functions).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_d5_identity.R")) {
    if (!nzchar(Sys.getenv("KN_STUDY", ""))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))           # the strict guard, first
    suppressPackageStartupMessages(library(digest))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_d2_identity.R"))          # kn_d2_identity_datasets (functions only when sourced)
    status <- kn_d5_id_main(commandArgs(trailingOnly = TRUE))
    quit(status = status)
  }
})
