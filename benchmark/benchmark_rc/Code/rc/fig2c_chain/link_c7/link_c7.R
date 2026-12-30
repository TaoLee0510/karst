# Step `link_c7`: the Salehi fits that C7 (patch/marginal_pl/scripts/
# salehi_pl.R) reads: one file per window chosen here,
# RC_RESULTS/part4_rate_choice/marginal_pl/upstream/outside_rank_salehi_fits/
# <window>.Rds, a relative symbolic link to A1's KARST fit
# fits/salehi/<window>/ends/karst/minobs_10/karst_fit.Rds (the as-run study
# used copies of the outside_rank study's fits of the same windows and
# threshold).
#
#   Rscript link_c7/link_c7.R -
#
# The window list is alfak_windows/windows.tsv. Strict: a fit that did not
# run ok, a fit that is not a karst_sparse_joint_fit, an existing link to
# another target, or a file in the folder that is not a window of the list
# stops the step (salehi_pl.R reads every file in the folder). Writes the
# links and outside_rank_salehi_fits.tsv (window, minobs of the selection,
# link target, md5) beside the folder.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
step <- "link_c7"
inputs <- f2c_need(file.path(F2C$aw, "windows.tsv"))
f2c_skip_if_done(step)

windows <- f2c_read_tsv(inputs[1])
if (!nrow(windows) || anyDuplicated(windows$window)) stop("windows.tsv is empty or repeats a window", call. = FALSE)
dir.create(F2C$c7_dir, recursive = TRUE, showWarnings = FALSE)
present <- list.files(F2C$c7_dir)
extra <- setdiff(present, paste0(windows$window, ".Rds"))
if (length(extra)) stop("files in ", F2C$c7_dir, " that are not windows of this selection: ",
                        paste(extra, collapse = ", "), "; remove them first", call. = FALSE)
# from <results>/part4_rate_choice/marginal_pl/upstream/outside_rank_salehi_fits/ up to <results>
up <- "../../../.."
stopifnot(normalizePath(file.path(F2C$c7_dir, up)) == normalizePath(F2C$results))
rows <- lapply(seq_len(nrow(windows)), function(i) {
  w <- windows$window[i]
  dir <- file.path(F2C$fits, w, "ends", "karst", "minobs_10")
  run <- readRDS(f2c_need(dir, "run.Rds"))   # a fit that has not run stops the step
  # a KARST fit that ran and failed is a result: no link, a manifest row (C7's
  # salehi_pl.R reads A1's fits directly and records such windows itself)
  if (!identical(run$status, "ok"))
    return(data.frame(window = w, minobs_alfak = windows$minobs_alfak[i], link = NA_character_, target = NA_character_,
                      md5 = NA_character_, status = "karst fit failed", stringsAsFactors = FALSE))
  target_abs <- f2c_need(dir, "karst_fit.Rds")
  fit <- readRDS(target_abs)
  if (!inherits(fit, "karst_sparse_joint_fit")) stop("not a karst_sparse_joint_fit: ", target_abs, call. = FALSE)
  rel <- file.path(up, "part1_paper", "round_6ae2a24", "fits", "salehi", w, "ends", "karst", "minobs_10",
                   "karst_fit.Rds")
  link <- file.path(F2C$c7_dir, paste0(w, ".Rds"))
  if (file.exists(link) || nzchar(Sys.readlink(link))) {
    if (!identical(Sys.readlink(link), rel)) stop("existing ", link, " is not a link to ", rel, call. = FALSE)
  } else {
    if (!file.symlink(rel, link)) stop("could not link ", link, call. = FALSE)
  }
  if (normalizePath(link) != normalizePath(target_abs)) stop("link ", link, " does not resolve to ", target_abs,
                                                             call. = FALSE)
  data.frame(window = w, minobs_alfak = windows$minobs_alfak[i], link = link, target = rel,
             md5 = unname(tools::md5sum(target_abs)), status = "linked", stringsAsFactors = FALSE)
})
manifest <- do.call(rbind, rows)
f2c_write_tsv(manifest, F2C$c7_manifest)
f2c_mark_done(step, inputs, F2C$c7_manifest)
cat("linked", sum(manifest$status == "linked"), "KARST fits for C7 into", F2C$c7_dir, ";",
    sum(manifest$status != "linked"), "windows with a failed KARST fit\n")
