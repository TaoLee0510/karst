# task_facts.R K N -- part K of N of the development data sets: what the training counts of each one are like. Input facts only: no fit, no score, no truth value.
# A data set that cannot be used keeps its row with the reason, so planned failures are known before any run. Library: the baseline build (its domain rule is applied, nothing is fitted).
source(file.path(Sys.getenv("CODE"), "R", "boot.R"))
ua_acc_main({ ua_acc_boot(packages = c("digest", "karst"), writes = "tmp"); a <- as.integer(commandArgs(TRUE)); u <- ua_acc_read_tsv(file.path(Sys.getenv("RUN"), "manifest", "lineage", "units.tsv")); u <- u[!u$reserved, ]
  if (any(!u$root %in% c("results", "results_hpc/l2d/l2d_cpl_20261220"))) ua_acc_stop("an unknown data root", "guard"); u <- u[(seq_len(nrow(u)) - 1L) %% a[2L] == a[1L] - 1L, ]
  one <- function(r) { f <- file.path(Sys.getenv("OLD"), r$root, "datasets", r$generator, paste0(r$dataset_id, ".rds")); o <- data.frame(dataset_id = r$dataset_id, exists = file.exists(f), usable = FALSE, scored_fit = NA, targets_ok = NA_integer_, targets = NA_integer_, reason = NA_character_, days = NA_character_, cells = NA_character_,
      karyotypes = NA_integer_, majors = NA_integer_, domain = NA_integer_, off_hinge = NA, counts_sha256 = NA_character_, file_sha256 = NA_character_, stringsAsFactors = FALSE)
    if (!o$exists) { o$reason <- "no data set file"; return(o) }; ua_acc_assert_read(f); d <- readRDS(f); if (!identical(d$dataset_id, r$dataset_id)) ua_acc_stop("a file holds another data set"); o$file_sha256 <- ua_acc_sha256(f)
    o$usable <- !is.null(d$counts); o$scored_fit <- isTRUE(d$scored_fit); o$targets <- length(d$scored_forecast); o$targets_ok <- sum(d$scored_forecast %in% TRUE); o$reason <- if (length(d$reasons)) paste(d$reasons, collapse = "; ") else NA
    if (!o$usable) return(o); y <- d$counts; o$days <- paste(d$days_rel, collapse = ";"); o$cells <- paste(colSums(y), collapse = ";"); o$karyotypes <- nrow(y); s <- y[order(rownames(y), method = "radix"), , drop = FALSE]
    o$counts_sha256 <- ua_acc_sha256_text(c(paste(d$days_rel, collapse = ";"), paste(rownames(s), apply(s, 1L, paste, collapse = ";"), sep = "\t")))
    top <- max(as.integer(unlist(strsplit(rownames(y), ".", fixed = TRUE)))); g <- karst:::sparse_joint_domain(y, 0.01, 3, 5000, 1L, top + 1L); o$majors <- g$n_major; o$domain <- length(g$labels)
    # off_hinge: some major has a chromosome two or more copies away from the major with the most cells, so steps on one side only are seen there
    m <- g$major; w <- rowSums(y)[match(g$labels[seq_len(g$n_major)], rownames(y))]; h <- m[order(-w, g$labels[seq_len(g$n_major)])[1L], ]; o$off_hinge <- any(abs(sweep(m, 2L, h)) >= 2); o }
  ua_acc_task_result(do.call(rbind, lapply(seq_len(nrow(u)), function(i) one(u[i, ])))) })
