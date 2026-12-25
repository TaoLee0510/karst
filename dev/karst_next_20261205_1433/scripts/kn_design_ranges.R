# kn_design_ranges.R -- package B5: cards/DESIGN_RANGES.tsv and cards/DESIGN_RANGES_rows.tsv
#
# Run from STUDY:  Rscript scripts/kn_design_ranges.R
# Reads:  cards/*.yml (the verified cards of B4), survey/verified/{cell_lines,organoids,pdx,patients}.tsv
#         (only the columns row_id and notes, for the biased_sampling flag of B2/B3).
# Writes: cards/DESIGN_RANGES.tsv       long table read by R/kn_tables_lib.R (kt_read_ranges)
#         cards/DESIGN_RANGES_rows.tsv  the value of every data set and whether it entered each quantity
# Does not read the Salehi summary or the interval table (their role is the span check of DESIGN.md 8.2).
#
# Rules (design/DESIGN.md 7.2, 7.3, 7.7; ruling m3):
#  - a data set enters with its median; when the median is not_reported, with the midpoint of min and max;
#    with neither it is left out (and is not counted in n);
#  - cells counted before QC (qc: before_qc) are included and counted in n_before_qc;
#  - data sets flagged biased_sampling (survey/verified notes) are left out of the cells rows only;
#  - quantiles: R type 7 (R's default), over the data sets' values; n = number of data sets that entered.
# The external missegregation-rate rows are hand-entered from the literature at the end of this file.

suppressPackageStartupMessages(library(yaml))
stopifnot(file.exists("PLAN.md"), dir.exists("cards"))

num_or_na <- function(x) if (is.numeric(x) && length(x) == 1L) as.numeric(x) else NA_real_

# value of a range field under ruling m3; returns c(value, used_midpoint)
range_value <- function(f) {
  v <- f$value
  if (!is.list(v)) return(c(NA_real_, NA_real_))
  med <- num_or_na(v$median); lo <- num_or_na(v$min); hi <- num_or_na(v$max)
  if (!is.na(med)) return(c(med, 0))
  if (!is.na(lo) && !is.na(hi)) return(c((lo + hi) / 2, 1))
  c(NA_real_, NA_real_)
}

# ---- biased_sampling flags (B2/B3 notes) ----------------------------------------------------------
biased <- character(0)
for (s in c("cell_lines", "organoids", "pdx", "patients")) {
  x <- utils::read.delim(file.path("survey/verified", paste0(s, ".tsv")), quote = "", stringsAsFactors = FALSE,
                         colClasses = "character", check.names = FALSE)
  stopifnot(all(c("row_id", "notes") %in% names(x)))
  biased <- c(biased, x$row_id[grepl("biased_sampling", x$notes, fixed = TRUE)])
}
biased <- sort(unique(biased))

# ---- one row per data set ----------------------------------------------------------------------------
files <- sort(list.files("cards", pattern = "\\.yml$", full.names = TRUE))
rows <- list()
for (fl in files) {
  cd <- yaml::read_yaml(fl)
  stopifnot(identical(cd$fictitious, FALSE))
  for (ds in cd$data_sets) {
    iv <- range_value(ds$interval_days); ip <- range_value(ds$interval_passages)
    idv <- range_value(ds$interval_divisions_est); cv <- range_value(ds$cells_per_timepoint_qc)
    rid <- paste(unlist(ds$row_ids), collapse = ";")
    rows[[length(rows) + 1L]] <- data.frame(
      card_id = cd$card_id, row_id = rid, system = ds$system$value, technology = ds$technology$value,
      tier = as.integer(ds$tier$value), use_tier = if (is.null(ds$use_tier)) NA_character_ else ds$use_tier$value,
      seen_by_karst = ds$seen_by_karst$value,
      n_timepoints = num_or_na(ds$n_timepoints$value),
      interval_days = iv[1], interval_days_midpoint = iv[2],
      interval_passages = ip[1], interval_passages_midpoint = ip[2],
      interval_divisions_est = idv[1], interval_divisions_est_midpoint = idv[2],
      cells_per_timepoint_qc = cv[1], cells_midpoint = cv[2],
      cells_basis = if (is.null(ds$cells_per_timepoint_qc$basis)) NA_character_ else ds$cells_per_timepoint_qc$basis,
      cells_qc = if (is.null(ds$cells_per_timepoint_qc$qc)) NA_character_ else ds$cells_per_timepoint_qc$qc,
      biased_sampling = any(unlist(ds$row_ids) %in% biased),
      stringsAsFactors = FALSE)
  }
}
R <- do.call(rbind, rows)
R$cells_entered <- !is.na(R$cells_per_timepoint_qc) & !R$biased_sampling

sys_key <- c(patient = "patient", PDX = "pdx", organoid = "organoid", cell_line = "cell_line")
stopifnot(all(R$system %in% names(sys_key)))
tech_key <- function(t) gsub("[^A-Za-z0-9]+", "_", t)

# ---- subsets -----------------------------------------------------------------------------------------
subsets <- list(all = rep(TRUE, nrow(R)), tier1 = R$tier == 1L, tier2 = R$tier == 2L,
                tier1_pdx_organoid_cellline = R$tier == 1L & R$system %in% c("PDX", "organoid", "cell_line"))
for (s in names(sys_key)) {
  subsets[[paste0("system_", sys_key[[s]])]] <- R$system == s
  subsets[[paste0("tier1_system_", sys_key[[s]])]] <- R$tier == 1L & R$system == s
}
tech_subsets <- list()
for (t in sort(unique(R$technology))) {
  tech_subsets[[paste0("technology_", tech_key(t))]] <- R$technology == t
  if (any(R$tier == 1L & R$technology == t)) tech_subsets[[paste0("tier1_technology_", tech_key(t))]] <- R$tier == 1L & R$technology == t
}

quantities <- list(
  interval_days = list(col = "interval_days", mid = "interval_days_midpoint", unit = "days"),
  interval_passages = list(col = "interval_passages", mid = "interval_passages_midpoint", unit = "passages"),
  interval_divisions_est = list(col = "interval_divisions_est", mid = "interval_divisions_est_midpoint", unit = "divisions"),
  n_timepoints = list(col = "n_timepoints", mid = NA, unit = "time points"),
  cells_per_timepoint_qc = list(col = "cells_per_timepoint_qc", mid = "cells_midpoint", unit = "cells"))

out <- list()
for (qn in names(quantities)) {
  q <- quantities[[qn]]
  ss <- if (qn == "cells_per_timepoint_qc") c(subsets, tech_subsets) else subsets
  for (sn in names(ss)) {
    inn <- ss[[sn]]
    v <- R[[q$col]]
    excl_b <- if (qn == "cells_per_timepoint_qc") inn & R$biased_sampling & !is.na(v) else rep(FALSE, nrow(R))
    use <- inn & !is.na(v) & !excl_b
    x <- v[use]
    qs <- if (length(x)) round(stats::quantile(x, c(.1, .25, .5, .75, .9), type = 7, names = FALSE), 4) else rep(NA_real_, 5)  # 4 decimals: removes float noise only
    out[[length(out) + 1L]] <- data.frame(
      quantity = qn, subset = sn, n = length(x),
      q10 = qs[1], q25 = qs[2], q50 = qs[3], q75 = qs[4], q90 = qs[5],
      min = if (length(x)) min(x) else NA_real_, max = if (length(x)) max(x) else NA_real_,
      unit = q$unit, n_in_subset = sum(inn), n_no_value = sum(inn & is.na(v)),
      n_midpoint = if (is.na(q$mid)) 0L else sum(R[[q$mid]][use] == 1, na.rm = TRUE),
      n_before_qc = if (qn == "cells_per_timepoint_qc") sum(R$cells_qc[use] == "before_qc", na.rm = TRUE) else NA_integer_,
      n_excluded_biased = if (qn == "cells_per_timepoint_qc") sum(excl_b) else NA_integer_,
      stringsAsFactors = FALSE)
  }
}
D <- do.call(rbind, out)

# ---- external missegregation rates (literature; DESIGN_RANGES.md section 4) -----------------------
# Unit: missegregations per chromosome copy per division (the unit of KARST's beta). One row per source
# value ("missegregation_rate_source") and one summary row per system ("missegregation_rate").
lyn <- "https://doi.org/10.7554/eLife.69799"; lynx <- "https://cdn.elifesciences.org/articles/69799/elife-69799-v2.xml"
src <- read.delim(text = paste(
"id\tspecies\tsystem\tmodel\tlow\thigh\tmethod\tflag\tsource_quote\tsource_link\tnote",
paste0("thompson2008_stable\thuman\tcell_line_noncancer_or_stable\tRPE-1, HCT116 (near-diploid, chromosomally stable)\t0.00025\t0.00025\tFISH on daughter-cell pairs (chr 2, 7, 8, 15)\t\tthe rate of chromosome missegregation in untreated RPE-1 and HCT116 cells is ∼0.025% per chromosome\thttps://doi.org/10.1083/jcb.200712029\tThompson & Compton 2008 J Cell Biol 180:665; HCT116 is a cancer line but chromosomally stable (MIN)"),
paste0("thompson2008_cin\thuman\tcell_line_cancer\tHT29, MCF-7, Caco2\t0.003\t0.01\tFISH on daughter-cell pairs (chr 2, 7, 8, 15)\t\tChromosome missegregation rates in three aneuploid tumor cell lines with CIN range from ∼0.3 to ∼1.0% per chromosome\thttps://doi.org/10.1083/jcb.200712029\tThompson & Compton 2008; the authors note FISH misses chromosomes in micronuclei (underestimate)"),
paste0("lynch_t5_orr2016_noncancer\thuman\tcell_line_noncancer_or_stable\tRPE1, BJ\t0.00054\t0.00174\tlagging chromosomes, converted by Lynch 2022\t\tTable 5 | rows Orr, RPE1 and BJ | Non-tumor | Approx. Mean | Lagging | 2.5 and 8 | 46 | 0.00054 and 0.00174\t", lynx, "\tprimary: Orr 2016 Cell Rep, https://doi.org/10.1016/j.celrep.2016.10.030; conversion = frequency / modal number (Lynch 2022)"),
paste0("lynch_t5_worrall2018\thuman\tcell_line_noncancer_or_stable\tRPE1, BJ\t0.00109\t0.00109\tunspecified error, converted by Lynch 2022\t\tTable 5 | rows Worrall, BJ and RPE1 | Non-tumor | Approx. Mean | Unspecified Error | 5 | 46 | 0.00109\t", lynx, "\tprimary: Worrall 2018 Cell Rep, https://doi.org/10.1016/j.celrep.2018.05.047"),
paste0("lynch_t5_nicholson2015_amniocyte\thuman\tcell_line_noncancer_or_stable\tprimary amniocytes\t0\t0\tlagging chromosomes, converted by Lynch 2022\t\tTable 5 | row Nicholson, Amniocyte | Non-tumor | Approx. Mean | Lagging | 0 | 46 | 0.00000\t", lynx, "\tprimary: Nicholson 2015 eLife, https://doi.org/10.7554/eLife.05068"),
paste0("lynch_t5_orr2016_cancer\thuman\tcell_line_cancer\tU2OS, HeLa, SW-620\t0.00268\t0.00707\tlagging chromosomes, converted by Lynch 2022\t\tTable 5 | rows Orr, U2OS, HeLa, SW-620 | Tumor | Approx. Mean | Lagging | 0.00707, 0.00268, 0.00450\t", lynx, "\tprimary: Orr 2016 Cell Rep"),
paste0("lynch_t5_bakhoum2014\thuman\tcell_line_cancer\tHCT116, DLD1, HT29, SW-620, MCF-7, HeLa\t0.00043\t0.0024\tlagging chromosomes, converted by Lynch 2022\t\tTable 5 | rows Bakhoum (10.1016/j.cub.2014.01.019) | Tumor | Approx. Mean | Lagging | 0.00133, 0.00043, 0.00197, 0.00240, 0.00207, 0.00159\t", lynx, "\tprimary: Bakhoum 2014 Curr Biol, https://doi.org/10.1016/j.cub.2014.01.019"),
paste0("lynch_t5_dewhurst2014\thuman\tcell_line_cancer\tHCT116 diploid and tetraploid\t0.00511\t0.00556\tlagging/bridging, converted by Lynch 2022\t\tTable 5 | rows Dewhurst, HCT116-Diploid and HCT116-Tetraploid | Tumor | Approx. Mean | Lagging/Bridging | 23 and 50 | 45 and 90 | 0.00511 and 0.00556\t", lynx, "\tprimary: Dewhurst 2014 Cancer Discov, https://doi.org/10.1158/2159-8290.CD-13-0285"),
paste0("lynch_t5_bakhoum2009\thuman\tcell_line_cancer\tU2OS\t0.01\t0.01\tlagging chromosomes, reported\t\tTable 5 | row Bakhoum (10.1038/ncb1809), U2OS | Tumor | Reported | Lagging | 46 | 0.01000\t", lynx, "\tprimary: Bakhoum 2009 Nat Cell Biol, https://doi.org/10.1038/ncb1809"),
paste0("lynch_t5_low_cancer\thuman\tcell_line_cancer\tCAL51 (Zasadil 2014), DLD1 (Nicholson 2015)\t0.00011\t0.00022\tlagging chromosomes, converted by Lynch 2022\t\tTable 5 | rows Zasadil, CAL51 | Tumor | Lagging | 0.5 | 44 | 0.00011; Nicholson, DLD1 | Tumor | Lagging | 1 | 46 | 0.00022\t", lynx, "\tprimary: Zasadil 2014 Sci Transl Med, https://doi.org/10.1126/scitranslmed.3007965; Nicholson 2015 eLife; near-diploid lines with low CIN"),
paste0("lynch_t5_bakhoum2011_dlbcl\thuman\tpatient\tdiffuse large B-cell lymphoma, tumour tissue (54 patients)\t0.0068\t0.0068\tlagging/bridging anaphases in fixed tumour sections, converted by Lynch 2022\t\tTable 5 | row Bakhoum (10.1158/1078-0432.CCR-11-2049), Tumor-TMA | Tumor | Reported | Lagging/Bridging | 31.3 | 46 | 0.00680\t", lynx, "\tprimary: Bakhoum 2011 Clin Cancer Res 17:7704, https://doi.org/10.1158/1078-0432.CCR-11-2049; a cohort value, not per patient"),
paste0("lynch2022_abc_pdo_biopsy\thuman\torganoid\tcolorectal cancer PDOs (Bolhaqueiro 2019) and one breast biopsy (Navin 2011)\t0.001\t0.006\tABC inference from single-cell karyotypes (Lynch 2022)\toverlaps_test_data\tWith ABC, inferred parameters fall within rates of mis-segregation of about 0.001–0.006.\t", lynx, "\tDOI https://doi.org/10.7554/eLife.69799; the PDOs are those of card organoids_004 (Bolhaqueiro 2019); estimated from a test data set; the range pools the PDOs with one breast biopsy"),
paste0("lynch2022_abc_pdo_clones\thuman\torganoid\tthree clones of one colorectal cancer PDO line (Bolhaqueiro 2019)\t0.0042\t0.0051\tABC inference from single-cell karyotypes (Lynch 2022)\toverlaps_test_data\tInferred Pmisseg values for (A) clone 1, (B) clone 2, and (C) clone 3 were 0.0042, 0.0046, and 0.0051 respectively.\t", lynx, "\tFigure 6-figure supplement 4 legend; estimated from a test data set (card organoids_004)"),
paste0("bakker2023_cinsim_tall\tmouse\tnonhuman_mouse_T-ALL\tMps1-mutant mouse T-ALL (primary tumours and cultured T302 cells)\t0.00621\t0.00621\tforward-simulation fit to single-cell karyotypes (CINsim)\t\tand a pmisseg of 6.21×10-3 the simulated karyotype landscape most closely resembled that of primary T-ALL\thttps://doi.org/10.1101/2023.02.14.528596\tquote taken from the bioRxiv PDF v1 (posted 2023-02-15); not re-verified at the link by B6 (bioRxiv answers HTTP 403 to scripts); non-human, listed separately; Bakker, Schubert, ..., Foijer 2023 bioRxiv; pmisseg is per chromosome copy; live imaging of T302: 24% of mitoses unbalanced"),
paste0("bakker2016_tall_mitoses\tmouse\tnonhuman_mouse_T-ALL\tprimary mouse T-ALL (Mps1; p53; Lck-Cre)\t0.0125\t0.0125\tfraction of divisions with mitotic abnormalities, divided by 40 (derived here)\t\twe confirm ongoing CIN by showing that 50 % of the primary T-ALL cell divisions display mitotic abnormalities\thttps://europepmc.org/article/PMC/PMC4888588\tDOI https://doi.org/10.1186/s13059-016-0971-7; derived: 0.50 / 40 chromosomes (mouse diploid number), one chromosome per abnormal division assumed; an upper-type figure"),
sep = "\n"), sep = "\t", quote = "", stringsAsFactors = FALSE, colClasses = "character")
src$low <- as.numeric(src$low); src$high <- as.numeric(src$high)

detail <- data.frame(quantity = "missegregation_rate_source", subset = paste(src$system, src$id, sep = "|"), n = 1L,
                     q10 = NA_real_, q25 = NA_real_, q50 = NA_real_, q75 = NA_real_, q90 = NA_real_,
                     min = src$low, max = src$high, unit = "per chromosome copy per division",
                     n_in_subset = 1L, n_no_value = 0L, n_midpoint = 0L, n_before_qc = NA_integer_, n_excluded_biased = NA_integer_,
                     species = src$species, model = src$model, method = src$method, flag = src$flag,
                     source_quote = src$source_quote, source_link = src$source_link, note = src$note, stringsAsFactors = FALSE)
# Summary rows use only sources without the flag overlaps_test_data (ruling of 17:27, log/MAIN.md;
# B6 finding B5-1). Flagged sources stay as missegregation_rate_source rows, listed only.
summ <- do.call(rbind, lapply(split(src, src$system), function(s_all) {
  s <- s_all[s_all$flag != "overlaps_test_data", , drop = FALSE]
  listed <- s_all$id[s_all$flag == "overlaps_test_data"]
  note <- if (nrow(s)) "range = lowest and highest source value; not quantiles" else
    "no source without overlaps_test_data; no range"
  if (length(listed)) note <- paste0(note, "; listed only (overlaps_test_data): ", paste(listed, collapse = ", "))
  data.frame(quantity = "missegregation_rate", subset = s_all$system[1], n = nrow(s),
             q10 = NA_real_, q25 = NA_real_, q50 = NA_real_, q75 = NA_real_, q90 = NA_real_,
             min = if (nrow(s)) min(s$low) else NA_real_, max = if (nrow(s)) max(s$high) else NA_real_,
             unit = "per chromosome copy per division",
             n_in_subset = nrow(s_all), n_no_value = 0L, n_midpoint = 0L, n_before_qc = NA_integer_, n_excluded_biased = NA_integer_,
             species = s_all$species[1], model = paste(s$model, collapse = "; "), method = paste(unique(s$method), collapse = "; "),
             flag = "", source_quote = if (nrow(s)) paste0("see rows missegregation_rate_source ", paste(s$id, collapse = ", ")) else "",
             source_link = paste(unique(s$source_link), collapse = " ; "), note = note,
             stringsAsFactors = FALSE)
}))
pdx_row <- data.frame(quantity = "missegregation_rate", subset = "pdx", n = 0L,
                      q10 = NA_real_, q25 = NA_real_, q50 = NA_real_, q75 = NA_real_, q90 = NA_real_, min = NA_real_, max = NA_real_,
                      unit = "per chromosome copy per division", n_in_subset = 0L, n_no_value = 0L, n_midpoint = 0L,
                      n_before_qc = NA_integer_, n_excluded_biased = NA_integer_, species = "human", model = "", method = "", flag = "",
                      source_quote = "", source_link = "", note = "no published per-division rate for a PDX was found (DESIGN_RANGES.md 4.3)",
                      stringsAsFactors = FALSE)
for (k in c("species", "model", "method", "flag", "source_quote", "source_link", "note")) D[[k]] <- ""
OUT <- rbind(D, summ, pdx_row, detail)
txt_cols <- vapply(OUT, is.character, TRUE)
OUT[txt_cols] <- lapply(OUT[txt_cols], function(z) gsub("[\t\r\n\"]", " ", z))
utils::write.table(OUT, "cards/DESIGN_RANGES.tsv", sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
utils::write.table(R, "cards/DESIGN_RANGES_rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat("data sets:", nrow(R), " biased flagged:", paste(biased, collapse = ","), "\n")
cat("rows written:", nrow(OUT), "\n")
