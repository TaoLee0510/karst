# Longitudinal single-cell copy-number datasets from patient-derived models and pre-neoplasia (KARST input inventory)

Scope: one patient-derived lineage (PDX, PDO, primary culture, CTC-derived line or CDX) or one pre-neoplastic lesion/person, profiled with single-cell copy number at two or more time points with a known interval. Publications 2014–2026. Already-known datasets (Salehi 2021, Kester 2022, Karlsson 2023) are marked "known" and were not re-examined in depth.

Notes compiled 2026-12-04. Storage country: ENA = EMBL-EBI, UK; GEO and dbGaP = NCBI, USA; Zenodo = CERN, Switzerland; EGA = federated archive run by EMBL-EBI (UK) and CRG (Spain). The country assignments come from general knowledge of these repositories. I did not fetch a source for them in this session.

## Q1. Which studies profiled a patient-derived lineage or a pre-neoplastic lesion with single-cell copy number at two or more time points?

### Takeaway
Few datasets meet the criteria. Outside the three known ones, the strongest new candidate is **Usman et al. 2022 (npj Genom Med)**: two pancreatic cancer PDO lines, each profiled with 10x single-cell CNV at two passages about 10–11 weeks apart, with roughly 700–1,000 cells per time point. The second-best is **Bolhaqueiro et al. 2019 (Nat Genet)**: three clonal lines from one colorectal cancer PDO, each profiled with scKaryo-seq at two time points (t1 and t2). That data is open in ENA, but the interval is only confirmed by secondary sources. **Andel et al. 2024 (Cell Rep)** profiled rectal cancer PDOs before and after irradiation, but I could not verify its accession or interval. Every other candidate has one of three problems:
- it profiles a single time point;
- it has very few cells per time point (the CTC-derived lines);
- its copy number is only inferred from scRNA-seq (the SCLC CDX and melanoma PDX).

I found **no** longitudinal single-cell copy-number dataset from a person with pre-neoplasia (Barrett's, colorectal adenoma, IBD) or from normal tissue. Those studies are bulk or crypt-level longitudinal, or single-cell but cross-sectional.

### Cited Findings

**Known datasets (met during the search, not re-examined)**
- Salehi et al. 2021 Nature DLP+ PDX and hTERT time series (known). Funnell et al. 2022 lists EGAS00001004448 and EGAS00001003190 as "previously published single-cell sequencing data used in this study". EGAS00001003190 is the Laks 2019 accession. I infer that EGAS00001004448 is the Salehi deposit, but the statement does not say so. — [Funnell 2022, PMC9712114](https://pmc.ncbi.nlm.nih.gov/articles/PMC9712114/)
- Kabeer et al. 2024 Genome Biology (doi 10.1186/s13059-024-03318-3) is a "known"-family extension of the Salehi series:
  - It adds scRNA-seq to six TNBC PDX series over about 2.5 years. Pt1 (SA501), Pt2 (SA530) and Pt3 (SA604) are untreated. Pt4 (SA609), Pt5 (SA535) and Pt6 (SA1035) each have untreated, cisplatin (Rx) and drug-holiday (RxH) arms.
  - Cisplatin was given at 2 mg/kg IP on a Q3Dx8 schedule. Re-transplanted mice took 4–5 weeks to form tumours.
  - The DLP+ trees and fitness estimates for Pt4–6 come from a previous study (ref. 26 = Salehi 2021). Trees for Pt1–3 were rebuilt in this paper.
  - Data: EGA EGAS00001007242 and Zenodo 10.5281/zenodo.11397650 (processed files, code, results).
  - — [Kabeer 2024, PMC11256464](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/); [Kabeer 2024 search summary](https://genomebiology.biomedcentral.com/articles/10.1186/s13059-024-03318-3)
- Kester et al. 2022 (organoids) and Karlsson et al. 2023 Nature (gastric pre-neoplasia organoids, dbGaP phs003249) are known. I spent no time on them and have no new source for them.

**New: patient-derived organoids (single-cell DNA)**
- **Usman et al. 2022, npj Genomic Medicine 7:71, doi 10.1038/s41525-022-00342-9.**
  - Two patient-derived primary-tumour PDAC organoids, hPT1 and hPT2. Each was examined "at two passage numbers". — [Usman 2022, PMC9763422 via Europe PMC full text](https://europepmc.org/article/PMC/PMC9763422)
  - Design: hPT1 P3 (705 cells) and P14 (744 cells), "cultured for 11 weeks to reach hPT1 P14"; hPT2 P6 (873 cells) and P16 (999 cells). — [same](https://europepmc.org/article/PMC/PMC9763422)
- **Bolhaqueiro et al. 2019, Nature Genetics 51:824–834, doi 10.1038/s41588-019-0399-6.**
  - Single-cell karyotype sequencing "showed that monoclonal lines evolved novel karyotypes over time in vitro". — [Europe PMC record](https://europepmc.org/article/MED/31036964); [search summary of Nat Genet abstract](https://www.nature.com/articles/s41588-019-0399-6)
  - The open ENA study PRJEB27084 ("Single-cell whole genome sequencing of colorectal cancer organoids", ERIBA/UMCG Groningen, first public 2018-06-02) contains samples "P16 clone 1 t1", "P16 clone 2 t1", "P16 clone 3 t1", "P16 clone 1 t2", "P16 clone 2 t2" and "P16 clone 3 t2". — [ENA PRJEB27084](https://www.ebi.ac.uk/ena/browser/view/PRJEB27084) (run list retrieved through the ENA portal API in this session)
- **Andel et al. 2024, Cell Reports 43:113735, doi 10.1016/j.celrep.2024.113735.**
  - Rectal cancer PDOs and single-cell WGS were used "to investigate the long-term evolution of subclones in response to radiation". Unirradiated organoids were compared with irradiated organoids. — [bioRxiv API record 10.1101/2023.11.02.565315](https://api.biorxiv.org/details/biorxiv/10.1101/2023.11.02.565315); [UU research portal](https://research-portal.uu.nl/en/publications/pre-existing-subclones-determine-radioresistance-in-rectal-cancer/)
  - Baseline organoids were compared with irradiated organoids that could be re-passaged ("recurrence"). The sequencing was sparse (~0.1x) and showed arm- or chromosome-level changes in 5 of 6 organoids. These details come from a search summary of the preprint and Cell Reports pages. — [Cell Reports](https://www.cell.com/cell-reports/fulltext/S2211-1247(24)00063-9); [bioRxiv PDF](https://www.biorxiv.org/content/10.1101/2023.11.02.565315.full.pdf)

**New: CTC-derived lines (single-cell DNA, very few cells)**
- **Koch et al. 2020, EMBO Mol Med 12:e11908, doi 10.15252/emmm.201911908.**
  - The paper describes CTC-ITB-01, an ER+ breast cancer line derived from CTCs and "cultured for more than 4 years".
  - Single-cell WGS was compared between an early passage (p04) and a late passage (p30). The early and late passages cluster together, and loss of 1p is "the largest significant difference".
  - The data are in ENA PRJEB37968. — [Koch 2020, PMC7507517 via Europe PMC](https://europepmc.org/article/PMC/PMC7507517)
  - ENA PRJEB37968 holds 6 single-cell WGS samples at p04 (CL-p04-1/2/4/5/7/8) and 6 at p30 (CL-p30-2/3/4/5/6/8). It also holds patient CTC singles and pools, leukocytes, and tissue WXS. — [ENA PRJEB37968](https://www.ebi.ac.uk/ena/browser/view/PRJEB37968)
- **Soler et al. 2018, Sci Rep, doi 10.1038/s41598-018-34365-z.**
  - Nine CTC lines (CTC-MCC-41 and derivatives) were derived from one metastatic CRC patient. The blood samples were collected "before and after chemotherapy and targeted therapy, and during cancer progression".
  - Copy-number alterations were assessed "in two single cells and one colosphere for each CTC line". Copy-number aberrations "revealed no significant variation over time".
  - — [Soler 2018, PMC6206091](https://pmc.ncbi.nlm.nih.gov/articles/PMC6206091/)

**New: PDX or CDX time courses with scRNA-seq only (copy number must be inferred)**
- **Stewart et al. 2020, Nature Cancer 1:423–436 (SCLC CTC-derived xenografts).**
  - Platform: 10x Chromium v2. Treatment arms:
    - MDA-SC68s: cisplatin 4–6 mg/kg weekly from about 150 mm³ until about 1,000 mm³.
    - MDA-SC4s: talazoparib or prexasertib until relapse, compared with vehicle.
  - Patient CTCs were sampled treatment-naive, during response and at relapse (637, 1,108 and 974 cells).
  - Copy number was only estimated from expression (50-gene sliding window). The paper states true copy number cannot be obtained from scRNA-seq.
  - Data: GEO GSE138474.
  - — [Stewart 2020, PMC7842382](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/)
- **Rambow et al. 2018, Cell 174:843–855 (BRAF-mutant melanoma PDX under RAF/MEK inhibition).**
  - scRNA-seq of malignant cells across drug-tolerant states. Data: GEO GSE116237.
  - The EBI Single Cell Expression Atlas lists 667 cells "before and after treatment".
  - — [PubMed 30017245](https://pubmed.ncbi.nlm.nih.gov/30017245/); [EBI E-ENAD-20](https://www.ebi.ac.uk/gxa/sc/experiments/E-ENAD-20)
- **Nguyen et al. 2025, Cell Reports, doi 10.1016/j.celrep.2025.115699 (Caldas lab).**
  - 26 breast cancer PDTX models were barcoded. Primary xenografts were harvested 38–202 days after implantation and secondary xenografts at 84–180 days.
  - scRNA-seq covered 167,375 cells. No single-cell DNA copy number was measured.
  - Data: Zenodo 10.5281/zenodo.10978989 (public).
  - — [Nguyen 2025, PMC12117018](https://pmc.ncbi.nlm.nih.gov/articles/PMC12117018/)

**Checked and found not longitudinal, or not single-cell copy number**
- **Bollen et al. 2021, Nat Genet 53:1187–1195 (3D Live-Seq).**
  - Two clonal CRC PDO lines: PDTO-9 (MSS) and PDTO-19b (MSI).
  - "The paper does not describe repeated sequencing of the same organoid at multiple time points". Each organoid of 60–100 cells was sequenced once, and its generations were reconstructed from live imaging over days 4–11.
  - BAMs are at EGA EGAS00001003812 (controlled, UMC Utrecht). Per-cell CN segment calls are public on Zenodo 10.5281/zenodo.4732372.
  - — [Bollen 2021, PMC8346364](https://pmc.ncbi.nlm.nih.gov/articles/PMC8346364/)
- **Vias et al. 2023, eLife 12:e83867 (HGSOC PDOs).**
  - 10x single-cell CNV on PDO2 (76 cells), PDO3 (145) and PDO6 (355). No repeated single-cell profiling at different passages.
  - PDO7 and PDO8 are a pre- and post-PARPi pair, but they had no single-cell DNA profiling.
  - Data: EGA EGAS00001007189 ("non-commercial academic use only").
  - — [Vias 2023, PMC10174694](https://pmc.ncbi.nlm.nih.gov/articles/PMC10174694/)
- **Eirew et al. 2015, Nature (breast cancer PDX serial passages).**
  - The single-cell work was targeted SNV amplicon sequencing of about 210 nuclei; copy number came from bulk SNP6 arrays. These details come from a third-party summary.
  - Data: EGA EGAS00001000952.
  - — [EGA EGAS00001000952](https://ega-archive.org/studies/EGAS00001000952); [third-party summary](https://jim-bo.github.io/cbio-kb/papers/25470049.html)
- **Laks et al. 2019, Cell (DLP+ resource).**
  - The serial passages are of 184-hTERT TP53-null mammary epithelial cells ("7 additional passages"), which are not patient-derived. These are the same hTERT lines used by Salehi (known).
  - The OV2295, OV2295(R2) and TOV2295(R) HGSOC lines (Létourneau 2012, "matched cell lines from primary and recurrent serous ovarian cancer") have 891 cells in 9 clones. A per-cell CN table (ov2295_cell_cn.csv.gz) is on Zenodo 10.5281/zenodo.3445364.
  - FASTQs are at EGA EGAS00001003190.
  - — [Laks 2019, PMC6912164](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/)
- **Funnell et al. 2022, Nature (doi 10.1038/s41586-022-05249-0).**
  - Passage-number time series appear for the 184-hTERT isogenic lineages (WT → TP53 → BRCA1/BRCA2; "The greyscale passage number indicates time points"). These are not patient-derived.
  - Its PDX and patient samples are profiled as single samples in the text I read.
  - Processed total and allele-specific copy number per cell is on Zenodo record 6998936 (CC BY 4.0). Raw data are at EGA EGAS00001006343 ("available for general research use").
  - — [Funnell 2022, PMC9712114](https://pmc.ncbi.nlm.nih.gov/articles/PMC9712114/); [Zenodo 6998936](https://zenodo.org/record/6998936)

### Inferences
- Patient-derived organoid datasets with integer-convertible single-cell DNA at two or more time points and more than 100 cells per time point: Usman 2022 (new), plus Kester 2022 and Karlsson 2023 (known).
- PDX datasets of that kind: only the Salehi/Kabeer DLP+ series (known). I found no other DLP+, 10x CNV or ACT PDX time series from the Shah or Aparicio labs. Funnell 2022 and Laks 2019 time series are hTERT lines, not PDX.
- Bolhaqueiro 2019 is open (ENA) and is the only open-access new dataset with a real time series. Its t2 has only about 24 cells per clone.

### Gaps
- I searched for other Shah/Aparicio DLP+ PDX treatment time courses (ovarian, HER2+) and found none. The search matches were the Salehi 2021 preprint ("Single cell fitness landscapes…", bioRxiv 2020) and McPherson 2025 Nature (patients, cross-sectional) — [search result](https://www.nature.com/articles/s41586-025-09240-3). An unpublished or supplementary-only series cannot be excluded.
- 10x CNV or ACT PDX time series from other labs: not found in two searches.

## Q2. Per-dataset inventory with KARST suitability

### Takeaway
Rank for KARST:
1. **Usman 2022 (HIGH):** 2 lineages × 2 time points, ~700–1,000 cells each, interval in weeks, untreated, controlled EGA.
2. **Bolhaqueiro 2019 (MEDIUM–HIGH):** 3 clonal lineages × 2 time points, open ENA. The interval needs primary verification and t2 cells are few.
3. **Andel 2024 (MEDIUM, unverified):** radiation between time points; accession and interval unknown.

All others are LOW or not convertible.

### Cited Findings

| # | Dataset (citation, DOI) | System / cancer | Lineages with ≥2 tp | Time points and interval | Cells per tp | Platform | Perturbation | Repository / accession / access / country | Per-cell CN released? | KARST rating |
|---|---|---|---|---|---|---|---|---|---|---|
| K1 | Salehi 2021 Nature (known); Kabeer 2024 Genome Biol, 10.1186/s13059-024-03318-3 | TNBC PDX serial passages | 6 PDX series (3 with cisplatin arms) [Kabeer](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/) | Serial passages over ~2.5 y; 4–5 wk per transplant [Kabeer](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/) | known | DLP+ (+10x scRNA) | Cisplatin 2 mg/kg Q3Dx8, drug holiday | EGA EGAS00001007242 (+ Salehi EGA); Zenodo 10.5281/zenodo.11397650 [Kabeer](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/); EGA (UK/Spain) | Zenodo archive has processed files [Kabeer](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/) | known (high) |
| K2 | Kester 2022 (known) | Organoids | known | known | known | known | known | known | known | known |
| K3 | Karlsson 2023 Nature (known) | Gastric pre-neoplasia organoids | known | known | known | known | known | dbGaP phs003249 (USA, controlled; user-supplied) | known | known |
| 1 | Usman 2022 npj Genom Med 7:71, 10.1038/s41525-022-00342-9 | PDAC patient-derived organoids. hPT1: Barts Pancreas Tissue Bank B01P0735BOR. hPT2: ATCC/HCMI HCM-CSHL-0092-C25 [Usman](https://europepmc.org/article/PMC/PMC9763422) | 2 | hPT1 P3 → P14, "11 weeks". hPT2 P6 → P16 (10 weekly passages ≈ 10 weeks, inferred). "passaged at a 1:2 ratio weekly", doubling time ~7 days [Usman](https://europepmc.org/article/PMC/PMC9763422) | 705 / 744; 873 / 999 [Usman](https://europepmc.org/article/PMC/PMC9763422) | 10x Chromium single-cell CNV; Cell Ranger DNA v1.1; 5 Mb bins; 0.015–0.042x per cell [Usman](https://europepmc.org/article/PMC/PMC9763422) | None (untreated culture) | EGA EGAD00001009741, "subjected to a Data Access Agreement" (controlled) [Usman](https://europepmc.org/article/PMC/PMC9763422); EGA (UK/Spain) | Not as a per-cell table. Supplementary Dataset 1 gives copy-number changes per tree edge; code on GitHub (compbiofan/ITH_pancreatic_organoids) [Usman](https://europepmc.org/article/PMC/PMC9763422) | **HIGH**: two untreated lineages, about 700–1,000 cells per tp, known interval in weeks. Cons: controlled access, very low depth (5 Mb), near-triploid (~57–65 chromosomes), so per-cell integer calls must be redone from raw data |
| 2 | Bolhaqueiro 2019 Nat Genet 51:824–834, 10.1038/s41588-019-0399-6 | CRC tumour PDOs (Hubrecht/UMC Utrecht; scKaryo-seq at ERIBA Groningen) | 3 clonal lines from PDO 16T (P16 clones 1–3) [ENA](https://www.ebi.ac.uk/ena/browser/view/PRJEB27084) | t1 and t2. Secondary sources say clones were sequenced at week 3 after seeding and new karyotypes arose over 24 weeks [review](https://j-organoid.org/m/journal/view.php?number=95); not verified in primary text | ENA run counts: t1 = 96, 96, 48; t2 = 24, 24, 24 (one run per cell assumed) [ENA](https://www.ebi.ac.uk/ena/browser/view/PRJEB27084) | scKaryo-seq (single-cell low-pass WGS) | None (clonal expansion) | ENA PRJEB27084, open (per Springer page summary and ENA) [search summary](https://link.springer.com/article/10.1038/s41588-019-0399-6); UK | Not verified (no processed per-cell CN found for this paper) | **MEDIUM–HIGH**: open, 3 replicate lineages, whole-chromosome-scale CIN. Cons: interval from secondary sources only; ~24 cells at t2; clonal start means t1 is near-monoclonal |
| 3 | Andel 2024 Cell Rep 43:113735, 10.1016/j.celrep.2024.113735 | Rectal cancer PDOs (UMC Utrecht) | Up to 6 organoids, baseline vs recurrence (search summary) [Cell Rep](https://www.cell.com/cell-reports/fulltext/S2211-1247(24)00063-9) | Baseline vs irradiated "recurrence" after regrowth; interval not verified | Not verified | Sparse (~0.1x) scWGS (search summary) [bioRxiv](https://www.biorxiv.org/content/10.1101/2023.11.02.565315.full.pdf) | Irradiation | Not verified (full text blocked) | Not verified | **MEDIUM (unverified)**: a real perturbation time course in PDOs. Accession, interval and cell numbers must be checked |
| 4 | Koch 2020 EMBO Mol Med 12:e11908, 10.15252/emmm.201911908 | ER+ breast cancer CTC-derived line CTC-ITB-01 | 1 | p04 and p30; passage length not given [Koch](https://europepmc.org/article/PMC/PMC7507517) | 6 and 6 [ENA](https://www.ebi.ac.uk/ena/browser/view/PRJEB37968) | Single-cell WGS (low-pass) | None | ENA PRJEB37968, open [Koch](https://europepmc.org/article/PMC/PMC7507517); UK | No | **LOW**: 6 cells per tp; interval only in passages, passage length unknown |
| 5 | Soler 2018 Sci Rep, 10.1038/s41598-018-34365-z | Metastatic CRC CTC lines (CTC-MCC-41 family) from sequential blood draws of one patient | 9 lines, not one culture lineage | Sequential liquid biopsies before/after chemo and targeted therapy and at progression [Soler](https://pmc.ncbi.nlm.nih.gov/articles/PMC6206091/) | 2 single cells + 1 colosphere per line [Soler](https://pmc.ncbi.nlm.nih.gov/articles/PMC6206091/) | Single-cell NGS CNA | Chemo + targeted therapy (in patient) | No accession found in full text | No | **LOW**: 2 cells per line; separate derived lines |
| 6 | Stewart 2020 Nat Cancer 1:423–436 | SCLC CDX (CTC-derived xenografts) + patient CTCs | CDX vehicle vs treated-to-relapse (MDA-SC68s, MDA-SC4s); patient CTCs at 3 tp [Stewart](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/) | Treatment until ~1,000 mm³ or relapse; no durations given [Stewart](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/) | ~2,000–9,000 per CDX; CTCs 637 / 1,108 / 974 [Stewart](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/) | 10x scRNA-seq v2 (CN inferred only) | Cisplatin; talazoparib; prexasertib | GEO GSE138474 [Stewart](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/); USA (open, typical for GEO) | No (expression-based CNV estimate only) | **LOW**: no integer karyotypes; intervals unknown |
| 7 | Rambow 2018 Cell 174:843–855 | BRAF-mutant melanoma PDX | ≥1 PDX before/after RAF/MEK inhibition [PubMed](https://pubmed.ncbi.nlm.nih.gov/30017245/) | Before vs after treatment [EBI](https://www.ebi.ac.uk/gxa/sc/experiments/E-ENAD-20) | 667 cells total [EBI](https://www.ebi.ac.uk/gxa/sc/experiments/E-ENAD-20) | scRNA-seq | Dabrafenib + trametinib (RAF/MEK) | GEO GSE116237 [OmicsDI](https://www.omicsdi.org/dataset/geo/GSE116237); USA | No | **LOW**: scRNA only, few cells |
| 8 | Nguyen 2025 Cell Rep, 10.1016/j.celrep.2025.115699 | Breast cancer PDTX, barcoded clones | 4 models with secondary passaging [Nguyen](https://pmc.ncbi.nlm.nih.gov/articles/PMC12117018/) | Primary 38–202 d; secondary 84–180 d [Nguyen](https://pmc.ncbi.nlm.nih.gov/articles/PMC12117018/) | 167,375 scRNA cells over 17 xenografts | Barcodes + scRNA (no scDNA) | None stated | Zenodo 10.5281/zenodo.10978989, public; Switzerland | No | **LOW**: no single-cell DNA |
| 9 | Bollen 2021 Nat Genet 53:1187–1195, 10.1038/s41588-021-00891-2 | CRC PDOs PDTO-9 (MSS), PDTO-19b (MSI) | 0 (each organoid sequenced once) [Bollen](https://pmc.ncbi.nlm.nih.gov/articles/PMC8346364/) | Single tp; generations from imaging over days 4–11 | ~21–85 per organoid | Single-cell low-pass WGS; Ginkgo 1 Mb | None | EGA EGAS00001003812 controlled; Zenodo 10.5281/zenodo.4732372 open [Bollen](https://pmc.ncbi.nlm.nih.gov/articles/PMC8346364/) | **Yes**, per-cell segment calls (Zenodo) | **LOW** for a time series. Useful as per-division mis-segregation ground truth |
| 10 | Vias 2023 eLife 12:e83867 | HGSOC PDOs | 0 [Vias](https://pmc.ncbi.nlm.nih.gov/articles/PMC10174694/) | Single tp (passages 5–15) | 76 / 145 / 355 | 10x single-cell CNV | — | EGA EGAS00001007189 (non-commercial academic) | Not stated | **Not longitudinal** |
| 11 | Laks 2019 Cell (OV2295 lines) | HGSOC cell lines from primary and recurrent disease of one patient | 1 patient, 2 disease time points (lines derived separately) [Laks](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/) | Diagnosis vs recurrence; interval in patient not given | 891 cells in 9 clones (split by line not verified) | DLP+ | Patient treatment between (not described) | EGA EGAS00001003190; Zenodo 10.5281/zenodo.3445364 [Laks](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/) | **Yes**, ov2295_cell_cn.csv.gz [Laks](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/) | **LOW**: separately established lines; unknown in-vivo interval; culture time confounds |
| 12 | Eirew 2015 Nature, 10.1038/nature13952 | Breast cancer PDX serial passages | Several PDX series | Serial passages | ~210 nuclei (targeted SNVs) [summary](https://jim-bo.github.io/cbio-kb/papers/25470049.html) | Targeted single-nucleus SNV; bulk SNP6 CN | None | EGA EGAS00001000952 [EGA](https://ega-archive.org/studies/EGAS00001000952) | No | **Not convertible** (no single-cell CN) |

### Inferences
- Usman 2022 in KARST units: hPT1 has dt ≈ 77 days (11 weeks), about 11 doublings at the reported ~7-day doubling time. hPT2 has dt ≈ 70 days (10 weekly passages; inferred, not stated as weeks in the text).
- hPT2 is a distributed HCMI/ATCC model, so a third time point could in principle be generated by anyone (inference).
- The 10x Single Cell CNV kit was discontinued by 10x Genomics (my knowledge, not verified this session). Re-calling integer CN from EGA BAM/FASTQ with a modern single-cell caller would be needed. At 0.015–0.042x, arm-level integer states are feasible, but sub-arm states are not reliable.
- Bolhaqueiro 2019: if t1 ≈ week 3 and t2 ≈ week 24, dt ≈ 147 days for each of 3 replicate clonal lineages from one patient. Ideal as a CIN-only, selection-under-culture test. Each lineage starts from a single cell, so t1 diversity is low.
- For EGA datasets (Usman, Bollen, Kabeer/Salehi, Vias), a Data Access Committee request is needed. Kabeer/Salehi and Funnell release processed per-cell CN openly on Zenodo; Usman does not.

### Gaps
- Bolhaqueiro 2019 needs checking against the paper's own Methods and Supplementary Information (Nature paywall; the university repository PDF returned 403):
  - the exact t1 and t2 times for P16 clones 1–3;
  - the passage schedule;
  - whether processed per-cell CN calls exist;
  - whether ENA run counts equal cell counts.
- Andel 2024: data availability, accession, number of organoids with two time points, time between irradiation and sequencing, and cells per time point are all unverified. Cell.com, ScienceDirect, the bioRxiv full text and the UU repository PDF were all blocked.
- Soler 2018: no data accession found in the full text.
- Stewart 2020: durations of treatment-to-relapse were not given on the page read.
- OV2295 (Laks 2019): how the 891 cells split across the primary and recurrent lines was not verified.

## Q3. Pre-neoplasia and normal tissue: any longitudinal single-cell copy number from the same lesion or person?

### Takeaway
None found apart from Karlsson 2023 (known; in-vitro gastric organoid pre-neoplasia). Barrett's oesophagus longitudinal copy-number data are bulk shallow WGS or crypt-level. The only Barrett's single-cell copy-number data are cross-sectional: 68 cells from one patient. Colorectal adenoma, IBD and normal-tissue ageing studies are crypt-, organoid- or single-cell-level but cross-sectional, so they are "not longitudinal".

### Cited Findings
- **Barrett's oesophagus, Killcoyne et al. 2020 Nat Med (doi 10.1038/s41591-020-1033-y).**
  - Shallow WGS of 777 biopsies from 88 patients over up to 15 years. The data are bulk, not single-cell.
  - — [Nat Med](https://www.nature.com/articles/s41591-020-1033-y); [PMC7116403](https://pmc.ncbi.nlm.nih.gov/articles/PMC7116403)
- **Barrett's oesophagus, Bao et al. 2023 Nat Commun 14:6203 (doi 10.1038/s41467-023-41805-6).**
  - 68 single cells from one high-grade-dysplasia patient: cytology brushing, FACS, REPLI-g, ~1x coverage.
  - The main cohort (15 patients) is multiregional at one time point. Longitudinal analysis reused Killcoyne 2020 bulk data.
  - Per-cell SCNA lists are in Supplementary Data 3. The repository and access type were not verified.
  - — [Bao 2023, PMC10550953](https://pmc.ncbi.nlm.nih.gov/articles/PMC10550953)
- **Barrett's oesophagus, Martinez et al. 2018 Nat Commun 9:794 (doi 10.1038/s41467-017-02621-x).**
  - Single crypts and whole biopsies from eight individuals (four progressors), described as "through space and time". The data are crypt-level, not single-cell.
  - — [PMC5824808](https://pmc.ncbi.nlm.nih.gov/articles/PMC5824808); [DOAJ record](https://doaj.org/article/3f3cef910e5f438080a7e775be0b1883)
- **Barrett's oesophagus, other cohorts.** A longitudinal Barrett's whole-genome study (427 longitudinal samples, 40 stable vs 40 progressor patients) is bulk. — [PMC9050715](https://pmc.ncbi.nlm.nih.gov/articles/9050715)
- **IBD.**
  - Olafsson et al. 2020 Cell: whole-genome sequencing of 446 colonic crypts from 46 IBD patients, with aneuploidies called. Cross-sectional, crypt-level.
  - Nanki et al. 2020 Nature: 76 clonal colon organoids from UC; the abstract says whole-exome sequencing.
  - Kakiuchi et al. 2020 Nature: whole-exome sequencing of whole-genome-amplified single crypts.
  - — [search summary of the three papers](https://pmc.ncbi.nlm.nih.gov/articles/PMC7703732); [Nanki 2020 record](https://ideas.repec.org/a/nat/nature/v577y2020i7789d10.1038_s41586-019-1844-5.html)
- **Colorectal pre-neoplasia (FAP).** A 2025 study of polyclonal FAP polyps used 123 samples from six FAP patients. Its single-cell copy-number content was not verified. — [PubMed 41291291](https://pubmed.ncbi.nlm.nih.gov/41291291/)
- **Normal tissue ageing (not longitudinal).**
  - Knouse et al. 2014 PNAS: single-cell sequencing of mouse and human tissues found "aneuploidy is a rare occurrence in the liver and brain". — [ADS record](https://ui.adsabs.harvard.edu/abs/2014PNAS..11113409K); [PMC4169915](https://pmc.ncbi.nlm.nih.gov/articles/PMC4169915)
  - van den Bos et al. 2016 Genome Biol: single-cell WGS found "no evidence for common aneuploidy in normal and Alzheimer's disease neurons". — [PMC4888403](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC4888403/)

### Inferences
- Pre-neoplasia longitudinal single-cell karyotype data for KARST currently exist only as in-vitro models (Karlsson 2023, known).
- In-patient Barrett's/IBD/adenoma surveillance has not been profiled with single-cell DNA at two time points in any study I found. A KARST application there would need new data, or reuse of crypt-level data as pseudo-single-lineage samples (low suitability).
- Normal-tissue single-cell aneuploidy studies are cross-sectional by donor and are **not longitudinal**. They cannot provide time-point pairs from the same person.

### Gaps
- Not searched individually: Williams et al. 2024 Nat Genet (DLP+ normal breast in BRCA carriers) and the Navin-lab normal-breast aneuploidy study (Nature 2024). Both are cross-sectional by design to my knowledge; not verified this session.
- Haematological precursors (CHIP, MGUS/SMM) with targeted scDNA (Tapestri): not searched. Genome-wide integer karyotypes are generally not available from amplicon panels (my knowledge, unverified).
- Lung, cervical and oral pre-neoplasia longitudinal single-cell DNA: not searched; no hits surfaced incidentally.

## Q4. Repository constraint (no Chinese repositories) and storage country

### Takeaway
No kept dataset is in GSA/NGDC/CNCB, CNGB/CNSA/CNGBdb or OMIX. All kept datasets are in EGA (UK/Spain), ENA (UK), GEO (USA), dbGaP (USA) or Zenodo (Switzerland).

### Cited Findings
- Usman 2022: EGA EGAD00001009741 (controlled, DAA). — [Usman](https://europepmc.org/article/PMC/PMC9763422)
- Bolhaqueiro 2019: ENA PRJEB27084 (open). — [ENA](https://www.ebi.ac.uk/ena/browser/view/PRJEB27084)
- Koch 2020: ENA PRJEB37968 (open). — [Koch](https://europepmc.org/article/PMC/PMC7507517)
- Bollen 2021: EGA EGAS00001003812 (controlled) and Zenodo 10.5281/zenodo.4732372 (open). — [Bollen](https://pmc.ncbi.nlm.nih.gov/articles/PMC8346364/)
- Kabeer 2024: EGA EGAS00001007242 and Zenodo 10.5281/zenodo.11397650. — [Kabeer](https://pmc.ncbi.nlm.nih.gov/articles/PMC11256464/)
- Funnell 2022: EGA EGAS00001006343, and Zenodo 6998936 (CC BY 4.0). — [Funnell](https://pmc.ncbi.nlm.nih.gov/articles/PMC9712114/); [Zenodo](https://zenodo.org/record/6998936)
- Stewart 2020: GEO GSE138474. — [Stewart](https://pmc.ncbi.nlm.nih.gov/articles/PMC7842382/)
- Rambow 2018: GEO GSE116237. — [OmicsDI](https://www.omicsdi.org/dataset/geo/GSE116237)
- Vias 2023: EGA EGAS00001007189. — [Vias](https://pmc.ncbi.nlm.nih.gov/articles/PMC10174694/)

### Inferences
- The EGA-to-country mapping (EMBL-EBI Hinxton, UK, and CRG Barcelona, Spain) and ENA = UK, GEO/dbGaP = USA, Zenodo = CERN Switzerland are from general knowledge, not fetched this session.
- I did not keep any candidate whose data were deposited only in China. Candidates I saw but did not pursue were not checked for repository location: for example, the 2017 Genome Research primary-tumour-vs-CTC single-cell study ([Genome Res](https://genome.cshlp.org/content/early/2017/05/08/gr216788116)), which is patient CTCs, not a derived model.

### Gaps
- Andel 2024 and Soler 2018 repositories and storage countries are unverified (no accession found).
