# D1c frozen frame, allocation and diagnostics. Pure functions on development rows.
d2c_variants <- c("O-L1c", "O-L1c+B7b")
d2c_metrics <- c(paste0("r_large_", c("all","obs","unobs")), paste0("n_large_", c("all","obs","unobs")),
                 paste0("rmse_d", 0:2), paste0("n_nodes_d", 0:2))
d2c_equal <- function(x, y, label) {
  if (!identical(x, y, num.eq = FALSE)) stop("D2c mismatch in ", label, call. = FALSE)
}
d2c_frame <- function(b) {
  dom <- b$domain
  old <- b$info[["O-L1b"]]
  w <- old$wide
  j <- dom$reference
  stopifnot(length(j) == 1L, length(dom$total) == length(dom$labels),
            !anyDuplicated(dom$labels), !anyNA(dom$labels), all(is.finite(dom$total)),
            j == which.max(dom$total), dom$total[j] > 0, is.character(w), !anyDuplicated(w),
            identical(w, sort(w, method = "radix")), all(w %in% dom$labels), length(w) == old$n_wide,
            old$acts == (length(w) > 0L), old$wide_sd == 1)
  r <- dom$labels[[j]]
  hit <- r %in% w
  stopifnot(identical(r, b$info$domain$reference), hit == old$reference_wide)
  wc <- w[w != r]
  stopifnot(!r %in% wc, length(wc) == length(w) - hit, setequal(wc, setdiff(w, r)))
  list(reference = r, reference_wide = hit, n_wide = length(w), n_effective = length(wc),
       old_sha256 = kn_d2_frame_sha256(w), effective_sha256 = kn_d2_frame_sha256(wc),
       acts = length(wc) > 0L, frame_group = if (!hit) "A" else if (!length(wc)) "B" else "C",
       wide = wc)
}
d2c_check_frame <- function(f, row) {
  required <- c("reference", "reference_wide", "n_wide", "n_effective", "old_sha256",
                "effective_sha256", "acts", "frame_group")
  stopifnot(all(required %in% names(f)), all(required %in% names(row)))
  if ("wide_sd" %in% names(f)) stopifnot(identical(f$wide_sd, 1))
  for (k in required) {
    stopifnot(length(row[[k]]) == 1L, row[[k]] == f[[k]])
  }
}
d2c_filter <- function(b, row) {
  f <- d2c_frame(b)
  d2c_check_frame(f, row)
  cross <- endsWith(row$variant, "+B7b")
  stopifnot(cross == !is.null(b$args$initial_prior_override))
  if (cross) stopifnot(kn_d2_frame_sha256(b$args$initial_prior_override) == row$b7_sha256)
  b$args$residual_wide <- b$args$residual_wide_sd <- NULL
  if (f$acts) {
    b$args <- c(list(residual_wide = f$wide, residual_wide_sd = 1), b$args)
  }
  b$frame_sha256 <- c(if (f$acts) c("O-L1c" = f$effective_sha256), if (cross) c(B7b = row$b7_sha256))
  b$info$variant <- row$variant
  b$info$original_L1b <- b$info[["O-L1b"]]
  b$info[["O-L1b"]] <- NULL
  b$info[["O-L1c"]] <- c(f, list(wide_sd = 1))
  b$info$options[["O-L1b"]] <- FALSE
  b$info$options <- c(b$info$options, "O-L1c" = TRUE)
  b$info$acts <- c("O-L1c" = f$acts, if (cross) c(B7b = TRUE))
  b
}

# Maximise the prescribed sum. With two factors each with two levels the
# upper bound is attainable in three rows: one first row and up to two complements.
d2c_triple <- function(x) {
  x <- x[order(x$dataset_id, method = "radix"), ]
  n <- nrow(x)
  ng <- length(unique(x$generator)); ne <- length(unique(x$effect))
  stopifnot(n >= 3L, ng <= 2L, ne <= 2L, !anyDuplicated(x$dataset_id))
  for (j in 2:(n - 1L)) for (k in (j + 1L):n) {
    ix <- c(1L, j, k)
    if (length(unique(x$generator[ix])) + length(unique(x$effect[ix])) == ng + ne)
      return(x$dataset_id[ix])
  }
  stop("No pilot triple")
}
d2c_allocate <- function(tab) {
  x <- tab[tab$variant == "O-L1c", ]
  x <- x[order(x$dataset_id, method = "radix"), ]
  stopifnot(!anyNA(x$effect), !anyDuplicated(x$dataset_id))
  y <- x[x$frame_group == "C", ]
  pilot <- unlist(lapply(split(y, y$rate_id), d2c_triple), use.names = FALSE)
  cls <- ifelse(x$n_wide == 0L, "A-empty", ifelse(x$frame_group == "A", "A-acting", x$frame_group))
  ids <- x$dataset_id[!duplicated(paste(x$rate_id, cls))]
  tab$pilot <- tab$dataset_id %in% pilot
  tab$identity_case <- tab$dataset_id %in% ids
  tab
}

d2c_diag <- function(labels, e, reference) {
  stopifnot(length(labels) == length(e), !anyDuplicated(labels), all(is.finite(e)))
  n <- length(e)
  j <- match(reference, labels)
  out <- list(reference_in_d0 = !is.na(j), ref_contrast = NA_real_, ref_abs = NA_real_,
              ref_rms = NA_real_, centred_xref_d0 = NA_real_, pair_rms = NA_real_, rms_check = NA_real_)
  if (n >= 5L) {
    out$rms_check <- sqrt(mean(e^2))
    out$pair_rms <- sqrt(2 * sum((e - mean(e))^2) / (n - 1L))
    if (!is.na(j) && n >= 6L) {
      z <- e[-j]
      out$ref_contrast <- e[j] - mean(z)
      out$ref_abs <- abs(out$ref_contrast)
      out$ref_rms <- sqrt(mean((e[j] - z)^2))
      out$centred_xref_d0 <- sqrt(mean((z - mean(z))^2))
    }
  }
  out
}
d2c_score <- function(fit, tr, edges, row, expected = NULL) {
  ok <- identical(fit$status, "ok")
  vals <- as.list(setNames(rep(NA_real_, length(d2c_metrics)), d2c_metrics))
  er <- list(karyotype = character(0), e = numeric(0))
  if (ok) {
    stopifnot(!is.null(fit$prediction), identical(fit$prediction_on, "nodes"))
    row$fit_id <- fit$fit_id
    row$row_id <- paste0(fit$fit_id, "__score")
    row$variant <- fit$variant
    s <- kd4b_score_fit(fit, tr, edges, row, NA_character_, NULL)
    stopifnot(nrow(s$measures) == 1L, s$truth_valid == row$truth_valid_object)
    vals <- as.list(s$measures[1, d2c_metrics, drop = FALSE])
    er <- kl1d_errors_d0(tr$truth$nodes, fit$prediction)
  }
  diag <- d2c_diag(er$karyotype, er$e, row$reference)
  kl1d_assert_same(diag$rms_check, vals$rmse_d0, "RMSE_d0", row$dataset_id)
  if (!is.null(expected)) for (k in d2c_metrics)
    d2c_equal(as.numeric(vals[[k]]), as.numeric(expected[[k]]), paste(row$dataset_id, fit$variant, k))
  as.data.frame(c(vals, diag))
}

# Stage 1 stores its split-bearing design rows inside the two RDS objects.
# Filter the original rows before any use. Keep only the validated rows in ctx.
d2c_embedded <- function(obj) {
  kn_run2_assert_guard()
  original <- obj[["row"]]
  stopifnot(is.data.frame(original), nrow(original) == 1L)
  obj$row <- kn_dev_rows(original)
  stopifnot(nrow(obj$row) == 1L)
  obj
}
d2c_key <- function(a, b, keys) {
  for (k in keys) {
    left <- a[[k]]; right <- b[[k]]
    if (length(left) != 1L || length(right) != 1L || !isTRUE(as.character(left) == as.character(right)))
      stop("D2c mismatched key ", k)
  }
}
d2c_validate_truth <- function(truth, r) {
  d2c_key(truth, r, c(setdiff(KR2$id_fields, "cutoff_day"), "base_id", "beta_own"))
  stopifnot(identical(truth$group, "iso"), identical(truth$rate_level, r$rate_id),
            isTRUE(truth$last_training_day == r$cutoff_day), isTRUE(truth$beta_own == r$beta_fit),
            isTRUE(as.character(truth$base_id) == as.character(r$base_seed)))
}
d2c_lineage <- function(ds, pop, r, ds_log, pop_log) {
  ds <- d2c_embedded(ds)
  pop <- d2c_embedded(pop)
  a <- ds$row; b <- pop$row
  d2c_key(a, r, c(KR2$id_fields, "n_tp"))
  d2c_key(b, r, c("population_id","base_seed","condition_id","set","rate_id","generator","split"))
  d2c_key(ds, a, c("dataset_id","t0","depth","cutoff_day"))
  d2c_key(a, b, "t0")
  stopifnot(isTRUE(as.character(r$base_id) == as.character(r$base_seed)),
            isTRUE(b$task == a$population_task), isTRUE(b$beta == r$beta_own), isTRUE(r$beta_fit == r$beta_own),
            isTRUE(b$beta == KR2$beta_levels[[r$rate_id]]),
            identical(b$landscape_id, sprintf("%s__S%d", r$condition_id, r$base_seed)),
            identical(b$population_id, paste(r$generator, b$landscape_id, r$rate_id, sep = "__")),
            identical(ds$dataset_id, paste(b$population_id, a$design_id, sep = "__")),
            length(ds$days) == 2L, max(ds$days) == a$cutoff_day, ncol(ds$counts) == 2L,
            is.data.frame(pop$digests), nrow(pop$digests) > 0L)
  check <- function(log, k, value) {
    stopifnot(length(value) == 1L, !is.na(value), sum(log$item == k) == 1L)
    d2c_equal(kn_run2_record_value(log,k), as.character(value), k)
  }
  check(ds_log, "task_id", ds$dataset_id)
  check(pop_log, "task_id", b$population_id)
  check(ds_log, "cmp:code_hash", ds$code_hash)
  check(pop_log, "cmp:code_hash", pop$code_hash)
  check(ds_log, "cmp:population_content_md5", digest::digest(pop$digests, algo = "md5"))
  check(ds_log, "cmp:population_code_hash", pop$code_hash)
  list(ds = ds, pop = pop)
}

# Lower bound on scheduler failures. Count missing records, never method errors.
d2c_check_health <- function(h, prior) {
  stopifnot(nrow(h) == 544L, !anyDuplicated(h$row_id), !anyDuplicated(h$task),
            sum(h$pilot) == 24L, all(h$status %in% c("ok","error","missing")),
            nrow(prior) == 24L, !anyDuplicated(prior$row_id), all(prior$pilot),
            all(prior$status %in% c("ok","error")), !anyNA(prior$sha256))
  retained <- h[h$pilot, ]
  retained <- retained[match(prior$row_id,retained$row_id), ]
  for (k in c("task","row_id","dataset_id","split","rate_id","arm","variant","status","sha256")) {
    stopifnot(k %in% names(prior), k %in% names(h))
    d2c_equal(as.character(retained[[k]]), as.character(prior[[k]]), paste("retained pilot", k))
  }
  group <- ifelse(h$pilot, "pilot", h$rate_id)
  stopifnot(setequal(group, c("pilot","r1","lit1","lit2","lit3")))
  counts <- table(group, factor(h$status, levels = c("ok","error","missing")))
  bad <- 20 * counts[,"missing"] > rowSums(counts)
  if (any(bad)) stop("More than 5% missing fits in array(s) ",paste(rownames(counts)[bad],collapse = ", "))
  invisible(counts)
}
