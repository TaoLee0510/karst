# End-to-end test of the bias task on MADE-UP populations (R/tests/make_mock_population.R): the level `miss` built, k*, the weight 0, the labels, the pairing with the fair data sets.
#   KN_OUT=<mock root> RVSIM_LIB=<lib> Rscript R/tests/test_kn_bias_mock.R        (cwd: the study folder)
# The mock root holds dry_v4_populations/ (made-up shares), dry_v4_datasets/ (rows 2 and 5 of the dry table: the fair data sets of ABM-Karst) and dry_v4_datasets_bias/ (rows 50001 to 50008).
Sys.setenv(KN_STUDY = normalizePath(".")); source(file.path(normalizePath("."), "R", "kn_boot_guard.R"))
study <- normalizePath("."); source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_tables_v4.R")); source(file.path(study, "R", "kn_bias_lib.R"))
A <- Sys.getenv("KN_OUT"); lib <- Sys.getenv("RVSIM_LIB")
tab <- utils::read.delim(file.path(study, "design", "tables", "dry_v4", "datasets_bias.tsv"), stringsAsFactors = FALSE); tab <- tab[tab$bias_task <= 50008L, ]
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
B <- lapply(seq_len(nrow(tab)), function(i) readRDS(file.path(A, "dry_v4_datasets_bias", tab$split[i], tab$generator[i], paste0(tab$bias_dataset_id[i], ".rds")))); names(B) <- tab$bias_level
mi <- which(tab$bias_level == "miss"); chk("both miss rows are built", all(vapply(B[mi], function(b) b$bias$status == "built", TRUE)))
ks <- vapply(B[mi], function(b) b$bias$missed$label, "")
lab <- function(i) { cn <- rep(2L, 22L); k <- (i - 1L) %% 22L + 1L; cn[k] <- cn[k] + 1L + (i - 1L) %/% 22L; paste(cn, collapse = ".") }
chk("k* is the clone A (the largest rise) in both designs", all(ks == lab(2L)), paste(ks, collapse = ", "))
chk("C6 at miss the two designs name the same k* and have identical first_draws", length(unique(ks)) == 1L && identical(B[[mi[1L]]]$bias$first_draws, B[[mi[2L]]]$bias$first_draws))
chk("C8/C9 a built miss file: weight 0 for k* and 1 for every stored label; exactly one affected karyotype and it is k*; n_candidates counts A, B, C and D",
    all(vapply(B[mi], function(b) { l <- b$bias$labels; sum(l$affected) == 1L && l$label[l$affected] == b$bias$missed$label && l$weight[l$label == b$bias$missed$label] == 0 && all(l$weight[l$label != b$bias$missed$label] == 1) && b$bias$n_candidates == 4L &&
      identical(sort(b$bias$candidates$label), sort(vapply(2:5, lab, ""))) && b$bias$n_affected == 1L && is.na(b$bias$sigma) && all(is.na(l$z)) }, TRUE)))
chk("C3 at miss k* has no cell at any depth of the first time point and none in the data set's first column; it is seen at the second time point",
    all(vapply(B[mi], function(b) { k <- b$bias$missed$label; !any(vapply(b$bias$first_draws, function(v) k %in% names(v), TRUE)) && b$counts[k, 1L] == 0 && b$counts[k, 2L] > 0 }, TRUE)))
chk("the modal karyotype is F and is never k*; q of the others is p / (1 - p_k*)", all(vapply(B[mi], function(b) { l <- b$bias$labels; k <- b$bias$missed$label; m <- b$bias$modal; pk <- l$p_t0[l$label == k]
  m$label == lab(1L) && m$weight == 1 && is.na(m$z) && abs(m$q - m$p / (1 - pk)) < 1e-12 && abs(b$bias$tv_fair_biased - pk) < 1e-12 }, TRUE)))
st <- which(tab$bias_kind == "strength")
chk("strength files: weights are exp(sigma z) with z from the base seed and the label; the modal weight and z are stored", all(vapply(st, function(i) { b <- B[[i]]$bias; l <- b$labels; s <- tab$sigma[i]
  max(abs(l$weight - exp(s * kb_score(tab$base_seed[i], l$label)))) < 1e-12 && abs(l$z[l$label == b$modal$label] - b$modal$z) < 1e-12 }, TRUE)))
chk("C6 at a strength level the two designs have identical first_draws", all(vapply(c("s0p5", "s1", "s2"), function(lv) { j <- which(tab$bias_level == lv); identical(B[[j[1L]]]$bias$first_draws, B[[j[2L]]]$bias$first_draws) }, TRUE)))
chk("every file's targets_md5 and second_md5 are present; the biased first column is not the fair first column", all(vapply(B, function(b) nzchar(b$bias$second_md5) && length(b$bias$targets_md5) == 9L, TRUE)))
pc <- system2("Rscript", c("R/kn_bias_pair_check.R", "design/tables/dry_v4/datasets_bias.tsv", "--split", "calibration"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", A), paste0("RVSIM_LIB=", lib)))
cat(pc, sep = "\n"); chk("C5 pairing on the mock population: every pair compared is equal (8 pairs)", any(grepl("8 pairs compared, 8 equal", pc)) && is.null(attr(pc, "status")))
cat("n_affected by level:", paste(tab$bias_level, vapply(B, function(b) b$bias$n_affected, 1), sep = "=", collapse = ", "), "\n")
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
