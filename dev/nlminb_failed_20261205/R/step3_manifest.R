# Step 3 manifest (PLAN.md): every fit found failed in steps 1 and 2 (at most
# 60, seeded), with its truth where it exists. Writes step3_manifest.tsv.
# Rscript R/step3_manifest.R   (on the HPC, after R/analyse.R)
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
here <- normalizePath(".")
paper <- utils::read.delim("report/step1_failed_fits.tsv", stringsAsFactors = FALSE)
own <- utils::read.delim("report/step2_refits.tsv", stringsAsFactors = FALSE)
own <- own[own$nlminb_failed %in% TRUE, , drop = FALSE]
wavelength <- function(input) as.numeric(sub("p", ".", sub("^w_([0-9]+p[0-9]+)_.*$", "\\1", input)))
rows <- list(
  if (nrow(paper)) data.frame(
    id = paste(paper$part, paper$source, paper$input, paper$design, paper$method, sep = "__"),
    kind = paper$part, fit_path = file.path(paper$path, "karst_fit.Rds"),
    truth_kind = ifelse(paper$source %in% c("abm", "misseg"), paper$source, "none"),
    truth_path = ifelse(paper$source == "abm", file.path(brc, "Data/rc/paper/raw/ABM", paste0(paper$input, ".Rds")),
                        ifelse(paper$source == "misseg",
                               file.path(brc, "Data/rc/paper/raw/ABM_varyMisseg", paste0(paper$input, ".Rds")), NA)),
    wavelength = ifelse(paper$source %in% c("abm", "misseg"), wavelength(paper$input), NA),
    stringsAsFactors = FALSE),
  if (nrow(own)) data.frame(
    id = paste0("own__", own$dataset_id, "__", own$method), kind = "own",
    fit_path = file.path(here, "own_fits", paste0(own$dataset_id, "__", own$method), "karst_fit.Rds"),
    truth_kind = "own", truth_path = file.path(brc, "Data/rc/own_benchmark/datasets", paste0(own$dataset_id, ".rds")),
    wavelength = NA, stringsAsFactors = FALSE))
manifest <- do.call(rbind, Filter(Negate(is.null), rows))
set.seed(20261205L)
if (nrow(manifest) > 60L) manifest <- manifest[sort(sample.int(nrow(manifest), 60L)), , drop = FALSE]
stopifnot(all(file.exists(manifest$fit_path)), all(is.na(manifest$truth_path) | file.exists(manifest$truth_path)))
manifest <- cbind(task = seq_len(nrow(manifest)), manifest)
utils::write.table(manifest, "step3_manifest.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat(nrow(manifest), "step 3 tasks\n")
print(table(manifest$kind, manifest$truth_kind))
