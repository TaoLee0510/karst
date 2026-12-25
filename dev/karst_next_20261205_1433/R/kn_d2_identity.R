# kn_d2_identity.R -- the identity check of the D2 builds (step D2; PLAN_Ver5 8.2 D2, stop rule "bit identity" of 13):
# with every option off, a fit of the oracle build is bit-identical to the base build.
#
#   Rscript R/kn_d2_identity.R fit OUT.rds
#       fits the synthetic data sets below with the karst that R_LIBS puts first and writes OUT.rds
#       (one call per library, each in its own R process: two builds of one package cannot share a session)
#   Rscript R/kn_d2_identity.R compare REF.rds NEW.rds [MORE.rds ...] [--out FILE.tsv]
#       compares every later file with the first, object by object, with identical(); prints one line per object
#       and "IDENTITY PASS" or "IDENTITY FAIL"; exit 0 only when everything is identical
#
# Data: SYNTHETIC counts only, the three data sets of RUN-2's dry run (R/tests/test_kn_run2.R section 5: the founder
# and six of its one-step neighbours with made-up cell counts; two two-time-point designs and one four-time-point
# design), made again here with the same seed and the same random calls (R/tests/test_kn_d2.R tests that the counts
# are equal). No population, data set, fit or result of the study is read; no landscape is needed.
# Fits: E2's KARST call (R/kn_e2_fit.R): fit_sparse_joint(counts, dt = diff(times), beta[, series = "anchored"]), then
# as_alfak(minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time, xval = FALSE, seed), then
# predict() on the landscape's karyotypes. Each data set at 5e-5 (the default arm) and at the rate of its made-up
# level where that differs (the oracle arm), and the second data set once more at 0.0022, the highest rate an oracle
# fit is run at (lit3; added in version 2, D3 F11): 6 fits per library. The first five are those of version 1
# (kept in log/D2_work/Ver1/R/, sha256 ee408e07...), with the same seeds.
# Compared: the fit object (all of it but diagnostics$seconds), as_alfak's landscape and bootstrap_res, the prediction.
# Setup: the strict guard first (R/kn_boot_guard.R); KN_STUDY is found from this file's path.
# KN_D2_IDENTITY_CASES=<n> (tests only, R/tests/test_d2_hpc.sh): the first n of the 6 fits; the files record it.

kn_d2_identity_datasets <- function() {
  old <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv()) else NULL
  kind <- RNGkind()
  on.exit({ suppressWarnings(RNGkind(kind[1L], kind[2L], kind[3L])); if (is.null(old)) { if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()) } else assign(".Random.seed", old, envir = globalenv()) })
  suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
  founder <- paste(rep(2, 22), collapse = ".")
  nb_all <- character(0)                                  # the founder's one-step neighbours in the order of the copied scorer helper:
  for (chr in 1:22) for (d in c(-1, 1)) { k <- rep(2, 22); k[chr] <- k[chr] + d; nb_all <- c(nb_all, paste(k, collapse = ".")) }   # chromosome by chromosome, one copy fewer then one more
  set.seed(20261212)
  mk_pop <- function() {
    nb <- sample(nb_all, 6)
    stats::setNames(lapply(c(0, 30, 41, 56, 100), function(d) { x <- c(5e4 - d * 300, round(stats::runif(6, 10, 50 + 40 * d))); stats::setNames(x, c(founder, nb)) }),
                    c("0", "30", "41", "56", "100"))
  }
  mk_counts <- function(snaps, days, depth) {
    cols <- lapply(days, function(d) { s <- snaps[[as.character(d)]]; x <- stats::rmultinom(1, depth, s / sum(s))[, 1]; x[x > 0] })
    labs <- unique(unlist(lapply(cols, names)))
    m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
    matrix(m, nrow = length(labs), dimnames = list(labs, as.character(days - days[1])))
  }
  P <- list(mk_pop(), mk_pop(), mk_pop())
  d <- list(list(name = "dry1_T2-i1-d2_r1", counts = mk_counts(P[[1]], c(30, 41), 220), betas = 5e-5),
            list(name = "dry2_T2-i2-d2_lit2", counts = mk_counts(P[[2]], c(30, 56), 220), betas = c(5e-5, 0.00049)),
            list(name = "dry3_S4-d2_lit1", counts = mk_counts(P[[3]], c(0, 30, 56, 100), 220), betas = c(5e-5, 0.00011)))
  c(d, list(list(name = "dry2_T2-i2-d2_at_lit3_rate", counts = d[[2L]]$counts, betas = 0.0022)))   # the sixth fit: the same counts as the second data set
}

kn_d2_identity_fit_one <- function(counts, beta, seed) {
  storage.mode(counts) <- "double"
  times <- as.numeric(colnames(counts))
  set.seed(seed)
  args <- list(counts, dt = diff(times), beta = beta)
  if (ncol(counts) > 2L) args$series <- "anchored"
  warned <- character(0)
  fit <- withCallingHandlers(do.call(karst::fit_sparse_joint, args), warning = function(w) { warned <<- c(warned, conditionMessage(w)); invokeRestart("muffleWarning") })
  out <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = times[1L], xval = FALSE, seed = seed + 1L)
  pred <- stats::predict(fit, as.character(out$landscape$k))
  seconds <- fit$diagnostics$seconds
  fit$diagnostics$seconds <- NULL
  list(fit = fit, landscape = out$landscape, bootstrap_res = out$bootstrap_res, prediction = pred, warnings = warned, seconds = seconds)
}

kn_d2_identity_main <- function(argv) {
  if (!length(argv) || !(argv[[1L]] %in% c("fit", "compare"))) stop("usage: kn_d2_identity.R fit OUT.rds | compare REF.rds NEW.rds [MORE.rds ...] [--out FILE.tsv]", call. = FALSE)
  if (argv[[1L]] == "fit") {
    if (length(argv) != 2L) stop("usage: kn_d2_identity.R fit OUT.rds", call. = FALSE)
    suppressPackageStartupMessages(requireNamespace("karst"))
    d <- utils::packageDescription("karst")
    dir <- system.file(package = "karst")
    sha <- function(f) if (file.exists(f)) digest::digest(file = f, algo = "sha256") else NA_character_
    info <- list(build = if (is.null(d$KnD2Build)) NA_character_ else d$KnD2Build, version = d$Version,
                 order_sha256 = if (is.null(d$KnD2OrderSha256)) NA_character_ else d$KnD2OrderSha256,
                 source_tree_sha256 = if (is.null(d$KnD2SourceTreeSha256)) NA_character_ else d$KnD2SourceTreeSha256,
                 so_sha256 = sha(file.path(dir, "libs", "karst.so")), rdb_sha256 = sha(file.path(dir, "R", "karst.rdb")),
                 options_present = intersect(c("driver_chromosomes", "initial_prior_override", "residual_wide", "neighbourhood_scale", "parent_shift"), names(formals(karst::fit_sparse_joint))),
                 R = R.version.string, platform = R.version$platform, node = Sys.info()[["nodename"]])
    cat(sprintf("karst %s, build %s, options in fit_sparse_joint(): %s\n", info$version, info$build, if (length(info$options_present)) paste(info$options_present, collapse = ", ") else "none"))
    res <- list(); i <- 0L
    n_cases <- suppressWarnings(as.integer(Sys.getenv("KN_D2_IDENTITY_CASES", "")))    # tests only: the first cases; unset on the HPC (all 6)
    for (ds in kn_d2_identity_datasets()) for (beta in ds$betas) {
      i <- i + 1L
      if (!is.na(n_cases) && i > n_cases) next
      key <- sprintf("%s|beta=%s", ds$name, format(beta, scientific = TRUE))
      r <- kn_d2_identity_fit_one(ds$counts, beta, seed = 4000L + 10L * i)
      cat(sprintf("  %s: %d time points, %d states, convergence %s, %.1f s\n", key, ncol(ds$counts), nrow(r$fit$summary), format(r$fit$diagnostics$convergence), r$seconds))
      res[[key]] <- r
    }
    dir.create(dirname(argv[[2L]]), recursive = TRUE, showWarnings = FALSE)
    info$cases <- if (is.na(n_cases)) "all" else sprintf("the first %d (KN_D2_IDENTITY_CASES)", n_cases)
    saveRDS(list(info = info, fits = res), argv[[2L]])
    cat("written ", argv[[2L]], "\n", sep = "")
    return(invisible(0L))
  }
  out_file <- NULL
  if ("--out" %in% argv) { j <- match("--out", argv); out_file <- argv[[j + 1L]]; argv <- argv[-c(j, j + 1L)] }
  files <- argv[-1L]
  if (length(files) < 2L) stop("compare needs a reference file and at least one other file", call. = FALSE)
  x <- lapply(files, readRDS)
  ref <- x[[1L]]
  rows <- list()
  for (j in seq_along(x)[-1L]) for (key in union(names(ref$fits), names(x[[j]]$fits))) for (obj in c("fit", "landscape", "bootstrap_res", "prediction")) {
    a <- ref$fits[[key]][[obj]]; b <- x[[j]]$fits[[key]][[obj]]
    same <- !is.null(a) && !is.null(b) && identical(a, b)
    where <- ""
    if (!same && is.list(a) && is.list(b)) where <- paste(utils::head(names(a)[!vapply(names(a), function(k) identical(a[[k]], b[[k]]), NA)], 6L), collapse = ",")
    rows[[length(rows) + 1L]] <- data.frame(reference = basename(files[[1L]]), reference_build = ref$info$build, file = basename(files[[j]]), build = x[[j]]$info$build,
                                            case = key, object = obj, identical = same, differs_in = where, stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, rows)
  for (i in seq_len(nrow(tab))) cat(sprintf("%s %s vs %s | %s | %s%s\n", if (tab$identical[i]) "SAME" else "DIFF", tab$file[i], tab$reference[i], tab$case[i], tab$object[i],
                                             if (nzchar(tab$differs_in[i])) paste0(" (differs in: ", tab$differs_in[i], ")") else ""))
  for (j in seq_along(x)) cat(sprintf("# %s: build %s, karst.so %s, %s, %s, cases %s\n", basename(files[[j]]), x[[j]]$info$build, substr(x[[j]]$info$so_sha256, 1L, 12L), x[[j]]$info$R, x[[j]]$info$platform,
                                      if (is.null(x[[j]]$info$cases)) "all" else x[[j]]$info$cases))
  if (!is.null(out_file)) { dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE); utils::write.table(tab, out_file, sep = "\t", quote = FALSE, row.names = FALSE) }
  pass <- all(tab$identical) && nrow(tab) > 0L
  cat(sprintf("%s: %d of %d objects identical (%d fits per library, %d libraries against the reference)\n", if (pass) "IDENTITY PASS" else "IDENTITY FAIL",
              sum(tab$identical), nrow(tab), length(ref$fits), length(x) - 1L))
  invisible(if (pass) 0L else 1L)
}

# Run only when this file is the script of the Rscript call (R/tests/test_kn_d2.R sources it for the data sets).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_d2_identity.R")) {
    if (!nzchar(Sys.getenv("KN_STUDY", ""))) Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))           # the strict guard, first
    suppressPackageStartupMessages(library(digest))
    status <- kn_d2_identity_main(commandArgs(trailingOnly = TRUE))
    quit(status = status)
  }
})
