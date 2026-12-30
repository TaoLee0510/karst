# Clinical longitudinal single-cell DNA-seq (copy number) datasets in solid tumours: inventory for KARST input

Scope: published 2014–2026 single-cell DNA (copy-number) data from the same solid-tumour patient at two or more time points. KARST needs per-cell integer copy-number vectors (whole-chromosome or arm level), counted per time point, with the time between time points known. Research done 2026-12-04. Accessions were checked against the papers' Data Availability statements. SRA run tables and Synapse entities were also queried directly where noted. "Known" datasets (Salehi 2021, Kester 2022, Karlsson 2023 dbGaP phs003249, PANcanKFLs sets) were not re-examined.

## Q1. Which studies sequenced single-cell genomes from the same patient at two or more time points?

### Takeaway
Clinical longitudinal scDNA-seq of solid tumours is rare. Only two studies have open per-cell raw data for several patients:
- Kim et al. 2018 Cell: triple-negative breast cancer (TNBC) before, during and after neoadjuvant chemotherapy (NAC). Single-nucleus sequencing (SNS), SRA SRP114962, 7 patients in SRA.
- Wang et al. 2023 Cell (Arc-well): primary DCIS and recurrence 2–16 years later. FFPE single-cell DNA, SRA PRJNA799605, 10 patients.

Smaller sources:
- Three HGSOC patients with DLP+ at diagnosis and recurrence: Williams et al. 2025 Nature (CloneSeq-SV), raw data in dbGaP (controlled).
- One cell-line triplet from one HGSOC patient (diagnosis and two relapses): Laks 2019 Cell, per-cell CN open on Zenodo.
- One osteosarcoma pair passed through a mouse expansion step (10x CNV).
- A handful of CTC case series. Most are single-patient or available only on request.

I found no published scDNA-seq time series for these, from the same patient: glioma/GBM, lung (except SCLC CTCs), colorectal, gastric (except the known organoids), pancreatic, melanoma, head and neck, or HTAN.

### Cited Findings

**Datasets kept (longitudinal, same patient, real scDNA):**

- **Kim et al. 2018, Cell, "Chemoresistance Evolution in Triple-Negative Breast Cancer Delineated by Single-Cell Sequencing", DOI 10.1016/j.cell.2018.03.041.**
  - scDNA was done on 8 TNBC patients (900 cells in total), each with pre- and post-treatment samples. P11 also had a mid-treatment sample. — [PMC6132060](https://pmc.ncbi.nlm.nih.gov/articles/PMC6132060/)
  - The SRA run table shows a different count: single-cell WGS runs for 7 patient IDs (KTN102, 126, 129, 132, 152, 302, 615), 813 single-cell runs plus population controls, every patient with 2–3 time points. Details are in Q2. — [SRA run table SRP114962](https://trace.ncbi.nlm.nih.gov/Traces/sra-db-be/runinfo?acc=SRP114962)
- **Wang, Kumar et al. 2023, Cell, "Archival single-cell genomics reveals persistent subclones during DCIS progression" (Arc-well), DOI 10.1016/j.cell.2023.07.024.**
  - 10 patients (P3–P12) with primary DCIS and a recurrence that appeared 2–16 years later. 20 FFPE samples were profiled. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
- **Williams et al. 2025, Nature, "Tracking clonal evolution during treatment in ovarian cancer using cell-free DNA" (CloneSeq-SV, MSK SPECTRUM), DOI 10.1038/s41586-025-09580-0.**
  - DLP+ data from 24 patients (21,916 tumour cells) at diagnosis.
  - For 3 patients (026, 046, 139) "with longitudinal surgical tissue collections", scWGS was also generated from a second time point. — [PMC12629990](https://pmc.ncbi.nlm.nih.gov/articles/PMC12629990/)
- **Laks et al. 2019, Cell (DLP+).**
  - 1,966 DLP+ libraries from 3 clonally related HGSOC cell lines from the same patient: OV2295, TOV2295(R) and OV2295(R2), "sourced from one primary tumor and two relapse specimens". — [PMC6912164](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/)
  - The lines were derived "at specific time points at diagnosis and relapse". The patient received cisplatin/topotecan first-line treatment. TOV2295(R) and OV2295(R2) showed acquired carboplatin resistance. — [Létourneau et al. 2012, BMC Cancer, PMC3532154](https://pmc.ncbi.nlm.nih.gov/articles/PMC3532154/)
- **Rajan et al. 2023, Cancer Research Communications (osteosarcoma, 10x Genomics scDNA + CHISEL), DOI 10.1158/2767-9764.CRC-22-0348.**
  - Pair from one patient: NCH-OS-4, taken at resection after two rounds of neoadjuvant methotrexate/doxorubicin/cisplatin, and NCH-OS-7, taken "at the time of relapse the following year". 4,238 cells were analysed jointly.
  - All tissues were expanded for one passage in SCID mice before sequencing. — [PMC10093779](https://pmc.ncbi.nlm.nih.gov/articles/PMC10093779/)
- **Welter et al. 2020, Cold Spring Harb Mol Case Stud (Kuhn lab, HD-SCA CTC platform), DOI 10.1101/mcs.a005819.**
  - One ER+/HER2− metastatic breast cancer patient: 17 blood draws over 4 years and eight treatment regimens.
  - 563 single CTCs were profiled for copy-number alterations (CNA). — [PMC7784493](https://pmc.ncbi.nlm.nih.gov/articles/PMC7784493/)
- **Dago et al. 2014, PLoS ONE (single-CTC CNV, SNS-type method), DOI 10.1371/journal.pone.0101777.**
  - One castration-resistant prostate cancer patient: 41 CTC genome-wide CNV profiles at four time points. — [PMC4118839](https://pmc.ncbi.nlm.nih.gov/articles/PMC4118839/)
- **Carter et al. 2017, Nature Medicine (SCLC CTCs), DOI 10.1038/nm.4239.**
  - CNA profiles from baseline CTCs; "CTC CNA profiles obtained at relapse from five patients with initially chemosensitive disease" were also analysed. — [PubMed 27869802](https://pubmed.ncbi.nlm.nih.gov/27869802/)
- **Su et al. 2019, Clinical Cancer Research (SCLC CTCs; Peking University), DOI 10.1158/1078-0432.CCR-18-3571.**
  - 48 patients. CNAs were "monitored by single-cell sequencing of CTCs during chemotherapy" and traced "in CTCs isolated at different time points during chemotherapy". — [PubMed 31113842](https://pubmed.ncbi.nlm.nih.gov/31113842/)
  - Storage of the data is NOT verified (see Q2 and Gaps).
- **Small CTC series, data on request only:**
  - Fernandez-Garcia et al. 2022, Br J Cancer: one patient with two draws a month apart (15 CTCs). — [PMC9643413](https://pmc.ncbi.nlm.nih.gov/articles/PMC9643413/)
  - Di Cosimo et al. 2024, Sci Rep: 35 CTCs from 12 TNBC patients "at various time points". — [PMC11372142](https://pmc.ncbi.nlm.nih.gov/articles/PMC11372142/)
  - Silvestri et al. 2022, Sci Rep: 35 CTCs from 10 TNBC patients at different time points. — [PMC8795239](https://pmc.ncbi.nlm.nih.gov/articles/PMC8795239/)
  - Salmon et al. 2026, Mol Oncol: HGSOC. Only two patients had single-CTC data at two time points plus primary tumour. — [PMC13238577](https://pmc.ncbi.nlm.nih.gov/articles/PMC13238577/)

**Candidates checked and excluded (not scDNA, not same-patient longitudinal, or bulk only):**

- **Melanoma, KEYNOTE-001 serial biopsies.** Wang Y et al. 2023, Nat Genet. One patient with pre-treatment and two on-treatment biopsies.
  - The CNVs were inferred from snRNA-seq with inferCNV; the DNA data are bulk low-pass WGS (ichorCNA). There is no scDNA. Data: GEO GSE192402 and dbGaP phs003097.v1.p1. — [PMC10155259](https://pmc.ncbi.nlm.nih.gov/articles/PMC10155259/)
  - A search-engine summary had wrongly described this study as "10x CNV".
- **GBM primary–recurrence.** Wang L et al. 2022, Nature Cancer, 86 paired primary/recurrent GBMs: snRNA-seq, snATAC-seq and spatial data, raw reads in EGA EGAS00001004909. No scDNA. — [PMC9767870](https://pmc.ncbi.nlm.nih.gov/articles/PMC9767870/)
- **Glioma scRRBS.** Johnson et al. 2021, Nat Genet: the single-cell initial and recurrent tumours are "unmatched", so not same-patient. — [PMC8570135](https://pmc.ncbi.nlm.nih.gov/articles/PMC8570135/)
- **Prostate CTCs, aggressive variant.** Malihi et al. 2020, Clin Cancer Res: 257 CTCs from 47 patients, all collected "immediately before starting treatment" (single time point). — [PMC8043601](https://pmc.ncbi.nlm.nih.gov/articles/PMC8043601/)
- **Osteosarcoma longitudinal (bulk).** Kinnaman et al. 2023, Cancer Res: 37 samples from 8 patients, bulk WGS only. — [PMC10646480](https://pmc.ncbi.nlm.nih.gov/articles/PMC10646480/)
- **Metastatic dissemination (bulk).** Zhao et al. 2025, Nat Genet, "Longitudinal and multisite sampling…": 3,732 patients, bulk clinical sequencing, not single-cell. — [PubMed 40457077](https://pubmed.ncbi.nlm.nih.gov/40457077/)
- **HTAN.** The HTAN phase-1 data paper lists these assay categories: bulk DNA-seq, H&E, bulk RNA-seq, sc/snRNA-seq, multiplexed imaging, sc/snATAC-seq and spatial transcriptomics. scDNA-seq is not listed. — [PMC12125965](https://pmc.ncbi.nlm.nih.gov/articles/PMC12125965/)
- **10x platform status.** The 10x Genomics Chromium Single Cell CNV product was discontinued as of 31 December 2020, so no new 10x-CNV longitudinal sets are expected. — [10x Genomics product page](https://www.10xgenomics.com/products/single-cell-cnv)

### Inferences
- For KARST, the two strongest clinical sources are Kim 2018 and Arc-well (Wang 2023). Both are open on SRA (USA), and both give per-cell FASTQs that can be re-binned into integer whole-chromosome or arm-level copy numbers.
  - Kim 2018 gives short, clinically defined intervals (weeks) under chemotherapy, but only ~45 cells per time point.
  - Arc-well gives more cells (~500–1,900 per sample), but intervals of years with surgery in between.
- CloneSeq-SV/SPECTRUM is the only DLP+ (highest-quality integer CN) clinical time series, but only 3 patients have a second time point, and their raw data are controlled in dbGaP.
- The CTC series are useful only as low-cell-number, many-time-point case studies. Welter 2020 is the best of them: open data, 17 draws.
- None of the kept datasets is stored in a Chinese repository. Su 2019 (Peking University) must be checked before use.

### Gaps
- No same-patient longitudinal scDNA-seq found for glioma/GBM, NSCLC tissue, colorectal, gastric (outside the known Karlsson 2023 organoids), pancreatic, head and neck, melanoma, or pediatric tumours other than the osteosarcoma pair. Searches covered PubMed/PMC, Europe PMC and general web search. The absence of these datasets is not proven.
- Not checked: Paoletti et al. 2018 Cancer Res (serial breast CTCs), Gupta et al. 2017 Clin Cancer Res (prostate CTCs), Lambros et al. 2018 (prostate CTC apheresis).
- The HTAN portal itself (as opposed to the phase-1 paper) was not queried for scDNA files.

## Q2. Dataset-level details (citation, patients, time points, intervals, cells, platform, treatment, repository, access, storage country, processed CN, KARST rating)

### Takeaway
Ratings for KARST: high for Kim 2018 (TNBC NAC) and for Arc-well DCIS→recurrence. Both have open SRA raw per-cell data from US storage. Neither releases processed per-cell copy-number calls, so re-processing is needed (varbin/CopyKit-style pipeline). Medium for CloneSeq-SV (DLP+, 3 patients, raw data controlled), the OV2295 cell-line triplet (per-cell CN open on Zenodo, but cell-line culture confounds), Welter 2020 CTCs and the osteosarcoma pair. Low for the remaining CTC series.

### Cited Findings

#### 1. Kim et al. 2018, Cell (TNBC, NAC). Rating: HIGH (short known intervals; few cells)
- **Platform:** single-nucleus sequencing (HM-SNS); aneuploid nuclei FACS-sorted; ~0.1× depth; 11,927 variable bins (median 220 kb). — [PMC6132060](https://pmc.ncbi.nlm.nih.gov/articles/PMC6132060/)
- **Treatment:** 2 cycles of epirubicin + docetaxel, then 4 cycles with bevacizumab added, then surgery after 6 cycles.
- **Sample timing:** pre-treatment biopsies were taken less than 2 weeks before treatment started. Mid-treatment samples were taken after 2 cycles. — [PMC6132060](https://pmc.ncbi.nlm.nih.gov/articles/PMC6132060/)
- **Repository and access:** SRA SRP114962 / BioProject PRJNA396019 (MD Anderson). All 6,633 runs are marked "public" in the SRA run table. Storage: NCBI, USA. — [SRA run table](https://trace.ncbi.nlm.nih.gov/Traces/sra-db-be/runinfo?acc=SRP114962), [BioProject](https://www.ncbi.nlm.nih.gov/bioproject/PRJNA396019)
- **Single-cell WGS runs per patient and time point** (counted from the run table; time-point codes 0 / 2 / OP):

  | Patient | 0 (pre) | 2 (mid) | OP (surgery) |
  |---|---|---|---|
  | KTN102 | 90 | 92 | 47 |
  | KTN126 | 46 | – | 46 |
  | KTN129 | 45 | – | 44 |
  | KTN132 | 45 | 45 | – |
  | KTN152 | 46 | 46 | 43 |
  | KTN302 | 45 | 44 | – |
  | KTN615 | 47 | 42 | – |

  Total 813 single-cell runs. Each sample also has 1–2 population ("Pop") runs. The same project holds scRNA-seq and WES. — [SRA run table](https://trace.ncbi.nlm.nih.gov/Traces/sra-db-be/runinfo?acc=SRP114962)
- **Processed per-cell CN:** the paper does not mention any release of per-cell segment or bin files. Only a supplementary PDF and tables S1–S6 exist. — [PMC6132060](https://pmc.ncbi.nlm.nih.gov/articles/PMC6132060/)

#### 2. Wang, Kumar et al. 2023, Cell (Arc-well; DCIS → recurrence). Rating: HIGH for data and access, with caveats on the long intervals
- **Platform:** Arc-well, a high-throughput single-cell DNA-seq method for FFPE tissue on the Takara ICELL8 system; copy number in ~220 kb variable bins. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
- **Cohort:** 10 patients (P3–P12) with matched primary DCIS and recurrence, from the Dutch DCIS study and a Duke Hospital cohort. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
  - 2 recurrences were DCIS (P3, P4).
  - 8 were invasive or synchronous DCIS–IDC (P5–P12).
- **Intervals confirmed in the text:**
  - P3: DCIS recurrence after 2 years
  - P5: IDC after 2 years
  - P6: IDC after 7 years
  - P7: invasive cancer 16 years after a 1990 DCIS
  - Other patients: in Table S2, not read. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
- **Treatment between time points:** surgery is stated for P3 and P7. Radiation or adjuvant therapy is not specified in the text. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
- **Cells:**
  - After QC: 10,822 aneuploid nuclei in total, a mean of 527 per primary and 555 per recurrence sample. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
  - Sequenced cells per sample (SRA run counts, before QC, primary / recurrence):

    | Patient | P (primary) | R (recurrence) |
    |---|---|---|
    | P3 | 975 | 953 |
    | P4 | 878 | 1,416 |
    | P5 | 1,164 | 1,208 |
    | P6 | 1,919 | 1,134 |
    | P7 | 719 | 1,090 |
    | P8 | 1,114 | 1,105 |
    | P9 | 1,137 | 1,134 |
    | P10 | 1,083 | 1,053 |
    | P11 | 1,051 | 556 |
    | P12 | 1,058 | 1,098 |

    — [SRA run table PRJNA799605](https://trace.ncbi.nlm.nih.gov/Traces/sra-db-be/runinfo?acc=PRJNA799605)
- **Repository and access:** SRA PRJNA799605 (one run per cell, 40,330 runs, all "public"). Storage: NCBI, USA. Code is at github.com/navinlabcode/Arc-well. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/), [SRA run table](https://trace.ncbi.nlm.nih.gov/Traces/sra-db-be/runinfo?acc=PRJNA799605)
- **Processed per-cell CN:** not stated as released; "additional information" is available from the lead contact on request. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)
- **Other samples in the same project:**
  - Single time point: P1R, P2P, Lung-P1/P2 and Prostate-P1/P2.
  - Synchronous DCIS–IDC components within P5, P7 and P10–P12. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)

#### 3. Williams et al. 2025, Nature (CloneSeq-SV; HGSOC; MSK SPECTRUM). Rating: MEDIUM (DLP+ quality; only 3 longitudinal patients; raw data controlled)
- **Platform:** DLP+ (0.5 Mb integer copy number). 21,916 tumour cells from 24 treatment-naive stage III–IV patients, 232–2,094 cells per patient. — [PMC12629990](https://pmc.ncbi.nlm.nih.gov/articles/PMC12629990/)
- **Second time points, by patient:**

  | Patient | First sample | Second sample | Interval |
  |---|---|---|---|
  | 026 | initial debulking | recurrence sample | 4.7 years |
  | 139 | debulking surgery | recurrence sample | 2.6 years |
  | 046 | laparoscopic biopsy | interval debulking | 90 days (neoadjuvant chemotherapy) |

  Cells per time point are not given in the text; they are shown in Extended Data Fig. 10. — [PMC12629990](https://pmc.ncbi.nlm.nih.gov/articles/PMC12629990/)
- **Repository and access:**
  - Raw: dbGaP phs002857.v3.p1, controlled; storage NCBI, USA.
  - Processed: Synapse syn66399325. — [PMC12629990](https://pmc.ncbi.nlm.nih.gov/articles/PMC12629990/)
  - syn66399325 is an MSK SPECTRUM cfDNA project with README.md and spectrum_cfdna.tar.gz. Synapse REST queried 2026-12-04: no access requirements registered.
  - Whether the tarball holds per-cell CN for the recurrence cells is NOT verified. — [Synapse REST](https://repo-prod.prod.sagebase.org/repo/v1/entity/syn66399325)

#### 4. Laks et al. 2019, Cell (DLP+; OV2295 / TOV2295(R) / OV2295(R2) HGSOC cell lines, one patient). Rating: MEDIUM-LOW
- **Processed per-cell CN is open:** Zenodo 10.5281/zenodo.3445364, including ov2295_cell_cn.csv.gz ("cell specific copy number") and cell metrics. — [PMC6912164](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/)
- **Raw:** EGA EGAS00001003190, controlled. — [PMC6912164](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/)
- **Cells:** 1,966 libraries; 1,345 cells passed QC; 891 cells in the merged clone analysis. — [PMC6912164](https://pmc.ncbi.nlm.nih.gov/articles/PMC6912164/)
- **Clinical timeline** (Létourneau 2012):
  - First-line cisplatin/topotecan for 4 months, then carboplatin/paclitaxel from month 4 to month 7.
  - Ovarian cytoreduction 10 months after diagnosis.
  - Relapse at 11 months, treated with doxorubicin.
  - The exact derivation time point of each line is shown in Fig. 1B.
  - Lines were assayed at passages 60–80. — [PMC3532154](https://pmc.ncbi.nlm.nih.gov/articles/PMC3532154/)
- **Also on Zenodo:** Funnell et al. 2022 Nature put total and allele-specific DLP+ copy-number profiles at zenodo.org/record/6998936 (raw: EGA EGAS00001006343 and EGAS00001003190). OV2295 was used there for SIGNALS benchmarking. — [PMC9712114](https://pmc.ncbi.nlm.nih.gov/articles/PMC9712114/)

#### 5. Rajan et al. 2023, Cancer Res Commun (osteosarcoma; 10x Genomics scDNA). Rating: MEDIUM-LOW
- **Design:** 12,019 cells from 10 expanded patient tissue samples. Within-patient pair: NCH-OS-4 (post-neoadjuvant resection) and NCH-OS-7 (relapse the following year; grown as tibia and flank expansions). 4,238 cells were analysed jointly. — [PMC10093779](https://pmc.ncbi.nlm.nih.gov/articles/PMC10093779/)
- **Mouse expansion:** passage-1 expansion in C.B-17 SCID mice for all samples except OS-17. — [PMC10093779](https://pmc.ncbi.nlm.nih.gov/articles/PMC10093779/)
- **Data:**
  - Processed CHISEL results and scripts are open on GitHub (kidcancerlab/sc-OsteoCNAs).
  - Raw: dbGaP phs003209.v1, controlled, USA. — [PMC10093779](https://pmc.ncbi.nlm.nih.gov/articles/PMC10093779/)

#### 6. Welter et al. 2020 (metastatic breast cancer; one patient; CTCs). Rating: MEDIUM (one patient but dense series)
- **Series:** 17 draws from October 2013 over 4 years, 563 single CTCs, low-pass WGS CNA. — [PMC7784493](https://pmc.ncbi.nlm.nih.gov/articles/PMC7784493/)
  - 73 CTCs were profiled at draw 1.
  - Draws 7–12 had fewer than 10 evaluable CTCs.
  - A new subclone appeared at draw 16.
- **Data:** BloodPAC Data Commons BPDC000117, via a "Public/open-links" URL. Storage: USA (inferred; see Inferences). — [PMC7784493](https://pmc.ncbi.nlm.nih.gov/articles/PMC7784493/)

#### 7. Dago et al. 2014 (castration-resistant prostate cancer; one patient; CTCs). Rating: LOW-MEDIUM
- **Platform:** CNV in 20,000 variable bins (~150 kb). — [PMC4118839](https://pmc.ncbi.nlm.nih.gov/articles/PMC4118839/)
- **Draw timing:**
  - Draw 1: before docetaxel (about 5 months after diagnosis).
  - Draw 2: at 12 months, before abiraterone.
  - Draw 3: 3 weeks into abiraterone.
  - Draw 4: 9 weeks into abiraterone.
  - A bone biopsy CNV profile was taken at diagnosis, 5 months before draw 1. — [PMC4118839](https://pmc.ncbi.nlm.nih.gov/articles/PMC4118839/)
- **Data:** "The specific data for all profiled cells is presented in the supporting information" (PLoS ONE supplement, open). No raw-data accession was found. — [PMC4118839](https://pmc.ncbi.nlm.nih.gov/articles/PMC4118839/)

#### 8. SCLC CTC series. Rating: LOW / unverified
- **Carter et al. 2017 (UK, Manchester):** training set of 88 CTCs from 13 patients; test set of 112 CTC samples from 18 patients; relapse CTC CNA profiles in 5 patients. — [PubMed 27869802](https://pubmed.ncbi.nlm.nih.gov/27869802/)
  - Data accession: NOT verified. A BioStudies/ArrayExpress search found no matching entry.
- **Su et al. 2019 (China):** 48 patients enrolled 2011–2014, serial CTCs during chemotherapy. — [PubMed 31113842](https://pubmed.ncbi.nlm.nih.gov/31113842/)
  - Repository NOT verified. It must be checked against the GSA/CNCB exclusion rule.

#### 9. Small breast and ovarian CTC series. Rating: LOW (data on request only)
- **Fernandez-Garcia 2022 (UK, Leicester/Imperial):** Ampli1 LowPass. Data are "available from the corresponding author on reasonable request". — [PMC9643413](https://pmc.ncbi.nlm.nih.gov/articles/PMC9643413/)
- **Di Cosimo 2024 (Italy, Milan):** lp-WGS of CTCs. Raw data on request. — [PMC11372142](https://pmc.ncbi.nlm.nih.gov/articles/PMC11372142/)
- **Silvestri 2022 (Italy):** CNA analysis restricted to the genomic regions of a "CCP panel" (not genome-wide). Raw data on request. Context: NAC "18–24 weeks". — [PMC8795239](https://pmc.ncbi.nlm.nih.gov/articles/PMC8795239/)
- **Salmon 2026 (Germany, Essen/Dresden):** 709 potential single CTCs assessed for genomic quality from 84 samples (42 patients before treatment, 30 after chemotherapy, 12 after bevacizumab). Raw data on request. — [PMC13238577](https://pmc.ncbi.nlm.nih.gov/articles/PMC13238577/)

### Inferences

**Interval estimates in days.** These are my own conversions or schedule estimates, not figures stated in the papers:
- **Kim 2018:**
  - pre → mid ≈ 42 days (2 three-weekly cycles).
  - pre → surgery ≈ 126 days plus the pre-surgery gap.
- **CloneSeq-SV:** 90 days, ≈ 950 days (2.6 years) and ≈ 1,717 days (4.7 years).
- **Arc-well:** ≈ 730 days (P3, P5), ≈ 2,555 days (P6) and ≈ 5,840 days (P7). Exact dates are probably in Table S2.

**Conversion to KARST input (feasibility):**
- DLP+ (HMMcopy/SIGNALS integer states, 0.5 Mb) maps directly to arm-level or whole-chromosome integer vectors.
- SNS and Arc-well data (varbin ratios + CBS) need ploidy scaling to integers, for example CopyKit/scquantum from the Navin lab — [PubMed 41534520](https://pubmed.ncbi.nlm.nih.gov/41534520/).
- CTC low-pass data give integer calls, but the cell numbers are tiny.

**Modelling caveats:**
- Arc-well and CloneSeq-SV recurrences follow surgery, so there is a resection bottleneck between time points. Kim 2018 under NAC is the cleanest case of one population sampled twice.
- Kim 2018 "extinction" patients mostly lack OP (surgery) samples. They have mid-treatment samples instead.
- The OV2295 lines spent at least 60 passages in culture, so the differences between them mix clinical evolution with in-vitro evolution.

**Storage countries** (general knowledge, not re-verified this session):
- SRA and dbGaP: NCBI, USA.
- Synapse (Sage Bionetworks): USA.
- Zenodo: CERN, Switzerland.
- EGA: EMBL-EBI (UK) and CRG (Spain).
- BloodPAC Data Commons: USA.
- None of the kept datasets is in a Chinese repository.

### Gaps
- **Kim 2018:**
  - The KTN patient IDs could not be mapped to the paper's P1–P15 labels.
  - The SRA has 7 patients and 813 single-cell runs, while the paper says 8 patients and 900 cells. The reason was not resolved.
  - The meaning of codes 0 / 2 / OP (pre / after cycle 2 / surgery) is inferred from the paper's design and the sample names.
- **Arc-well:** per-patient intervals for P4 and P8–P12, and treatment details (radiotherapy, endocrine therapy) are in Table S2, which was not read. Processed per-cell CN is not public.
- **CloneSeq-SV:** cells per second-time-point sample were not read (Extended Data Fig. 10 only). Whether Synapse holds the per-cell CN for those samples is unverified.
- **Carter 2017 and Su 2019:** data repositories not verified. Su 2019 storage country is unknown (it could be SRA or a Chinese repository).
- **Welter 2020:** BloodPAC file contents and access steps were not opened.
- **OV2295:** the exact derivation day of each line was not extracted (Létourneau Fig. 1B).

## Q3. Lower suitability: several samples from one patient taken at the same time (multi-region or synchronous metastases)

### Takeaway
Several high-quality scDNA datasets sample one patient at several sites at a single time. The largest is McPherson 2025 Nature: 41 HGSOC patients, 70 sites, 30,260 genomes, with open processed per-cell CN on Synapse. These datasets cannot supply KARST's time axis. They can serve for spatial controls or priors, or for testing whether "between-site" differences look like "between-time" differences.

### Cited Findings
- **McPherson et al. 2025, Nature, "Ongoing genome doubling shapes evolvability and immunity in ovarian cancer", DOI 10.1038/s41586-025-09240-3.** — [PMC12390843](https://pmc.ncbi.nlm.nih.gov/articles/PMC12390843/)
  - 41 treatment-naive HGSOC patients. Tissue was collected at upfront diagnostic laparoscopy or debulking, from multiple metastatic sites plus ascites.
  - scWGS of 70 sites, a mean of 1,429 cells per site.
  - Raw: dbGaP phs002857.v3.p1, controlled.
  - Processed scWGS: Synapse syn66366960.
- **McPherson Synapse contents:** syn66366960 is a Synapse Dataset of 239 items: per-patient files such as signals_SPECTRUM-OV-081.h5 (SIGNALS allele-specific per-cell CN). No access requirements registered (REST query 2026-12-04); storage USA. — [Synapse REST syn66366960](https://repo-prod.prod.sagebase.org/repo/v1/entity/syn66366960)
- **Leung et al. 2017, Genome Research (colorectal cancer, Navin lab).** — [PMC5538546](https://pmc.ncbi.nlm.nih.gov/articles/PMC5538546/)
  - 2 patients whose metastases (liver; liver and lung) were "diagnosed synchronously with the primary tumor"; no chemotherapy until after resection.
  - SRA SRP074289 (open, USA).
- **Bian et al. 2018, Science (colorectal cancer, scTrio-seq2; Peking University).**
  - GEO GSE97693, "Single-cell Multi-omics Sequencing and Analyses of Human Colorectal Cancer", 2,503 samples, released 2018-11-29. GEO storage: USA, so not excluded. — [GEO GSE97693](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE97693)
  - The multi-site design (primary, lymph node and metastases at one surgery) comes from my prior knowledge and was not re-verified this session.
- **Wang J … Navin N 2026, Molecular Cell, "Delineating the copy-number substructure of metastatic tumors with CopyKit".** — [PubMed 41534520](https://pubmed.ncbi.nlm.nih.gov/41534520/)
  - Single-cell DNA-seq of 11,845 cells from one primary breast tumour, two liver metastases, and three primary tumours with matched metastatic tissues.
  - Whether the metastases were metachronous (with dates) is not stated in the abstract.
- **Andersson et al. 2020, Cancer Research (pediatric: neuroblastoma, Wilms, rhabdomyosarcoma).** Single-cell sequencing of 547 cancer cells from 8 tumours, in a multiregional design of primary tumours. — [PubMed 32041836](https://pubmed.ncbi.nlm.nih.gov/32041836/)
- **Arc-well synchronous components.** Several recurrences (P5, P7, P10, P11, P12) are synchronous DCIS–IDC. Their within-sample DCIS and IDC compartments are synchronous, unlike the primary→recurrence comparison. — [PMC11831769](https://pmc.ncbi.nlm.nih.gov/articles/PMC11831769/)

### Inferences
- McPherson 2025 is the best synchronous resource: open per-cell allele-specific CN, many patients, DLP+ quality. Three SPECTRUM patients also have the second time points described in Q2.3, so the SPECTRUM data could pair a synchronous multi-site baseline with a later recurrence for those 3 patients.
- The CopyKit primary/metastasis sets may include metachronous metastases. If so, they would move to the longitudinal list. Dates must be checked in the full paper.

### Gaps
- The full CopyKit 2026 paper (sample timing, accession) was not read.
- The design and accession of Casasent et al. 2018 Cell (synchronous DCIS–IDC, topographic SNS) were not re-verified in this session.
- Not checked for possible longitudinal subsets: Gao Y et al. 2017 Genome Research (colorectal primary vs CTCs), and Funnell et al. 2022 patient samples (multi-site).
