# Frames of the confirmation (brief W3.5m). New file; step 1's R/bp_frame.R is read, not edited.
# cf_frame_tbd() is bp_frame_tbd() with the manifest and the data folder as arguments, so that the SAME rule (arms A1-A3 at T15, T50, T85 main and T50 sparse,
# plus each arm's control) is applied to TB-D2's manifest. scripts/cf_make_frames.R shows that it reproduces step 1's tbd.tsv from the driver study's manifest.
cf_frame_tbd <- function(manifest, root, verify = TRUE) {
  m <- utils::read.delim(manifest, stringsAsFactors = FALSE)
  m <- m[m$set == "main", , drop = FALSE]
  d <- m[m$role == "driver" & m$arm %in% c("A1", "A2", "A3") &
           ((m$timepoint_label %in% c("T15", "T50", "T85") & m$depth == "main") | (m$timepoint_label == "T50" & m$depth == "sparse")), , drop = FALSE]
  c0 <- m[m$dataset_id %in% unique(d$control_id), , drop = FALSE]
  if (nrow(c0) != length(unique(d$control_id))) stop("A control of the frame is not in the manifest.", call. = FALSE)
  out <- rbind(d, c0)
  out <- out[order(out$landscape, out$timing, out$role, out$dataset_id, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  if (anyDuplicated(out$dataset_id)) stop("A data set is listed twice.", call. = FALSE)
  out$source_file <- out$file
  out$file <- NULL
  if (verify) {
    found <- vapply(out$source_file, function(f) digest::digest(file.path(root, f), algo = "sha256", file = TRUE), "")
    bad <- which(found != out$sha256)
    if (length(bad)) stop("The SHA-256 differs from the manifest for: ", paste(out$dataset_id[bad], collapse = ", "), call. = FALSE)
  }
  out$set <- "tbd"
  out
}
