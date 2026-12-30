# Longitudinal single-cell datasets in haematological malignancies usable as KARST input

Scope: published (2014–2026), publicly accessible single-cell datasets with the same patient at >= 2 time points, from which per-cell whole-chromosome or arm-level integer copy number can be measured or inferred. Compiled 2026-12-04.

Method notes for the report writer:
- pmc.ncbi.nlm.nih.gov refused automated fetches. Full texts were read through Europe PMC (`/europepmc/webservices/rest/PMCxxxx/fullTextXML`) or NCBI E-utilities efetch. Where a full text could not be read, the item is marked UNVERIFIED.
- GEO pages were partly behind a bot check. Some GEO series were verified through the GEO FTP SOFT files, filelist.txt or E-utilities esummary.
- Storage country of a repository:
  - EGA: the central nodes are run by EMBL-EBI (Hinxton, UK) and CRG (Barcelona, Spain), and access is controlled by each study's Data Access Committee ([EMBL-EBI announcement](https://www.ebi.ac.uk/about/news/announcements/federated-ega/); [EGA paper, PubMed 26111507](https://pubmed.ncbi.nlm.nih.gov/26111507/)).
  - From general knowledge, NOT verified from a source this session: GEO, SRA and dbGaP are NCBI (USA); ENA is EMBL-EBI (UK); Zenodo is CERN (Switzerland); the HTAN portal is NCI (USA); KoNA is South Korea. The hosting country of figshare was not verified.
- "Contact country" on a GEO record is the submitter's country, not where the data are stored.

---

## Q1. Which studies profiled the same patient at >= 2 time points with per-cell copy number available or inferable?

### Takeaway
About 30 candidate studies were checked. Only three give **measured** per-cell copy number in the same patient at >= 2 time points:
- **Lee et al. 2023** (myeloma, 10x scCNV, open on GEO).
- **Leppä et al. 2024** (complex-karyotype AML, Strand-seq, controlled on EGA; about 20–90 cells per time point).
- **Aertgeerts et al. 2025** (high-hyperdiploid B-ALL, Tapestri, chromosome-level copy number per subclone, EGA).

A fourth, **Lannes et al. 2023** (myeloma single-cell copy-number sequencing), has one serial patient, but its data access is unverified.

All other usable series are scRNA-seq or scATAC-seq, where copy number has to be inferred. The strongest of these are:
- Myeloma: Poos 2023 and Tirier 2021 (one Heidelberg cohort, open processed data).
- CLL: Penter 2021.
- AML with a chromosome 7 loss: Naldini 2023, Beneyto-Calabuig 2023, Mumme 2023 and van Galen 2019.
- B-ALL: Witkowski 2020.

Tapestri studies of myeloid disease (Morita 2020, Miles 2020 and others) have many longitudinal patients, but their myeloid panels give no whole-chromosome copy number per cell.

### Cited Findings

**Measured per-cell copy number (scDNA)**
- **Lee H et al., Nat Med 2023 (myeloma, antigen escape after BCMA/GPRC5D therapy)**
  - Design: 10x Genomics Single Cell CNV (cellranger-dna v1.1.0) on CD138+ cells, before therapy and at progression. 24,643 myeloma cells in total by scCNV-seq. The text reports pre- and post-relapse scCNV for MM-1, MM-2, MM-3, MM-15 and MM-18. Copy number above 4 is shown as "≥4". Source: [Europe PMC full text PMC10504087](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10504087/fullTextXML)
  - Data: "ScCNV-seq and scRNA-seq datasets are available at the NCBI's Gene Expression Omnibus … under … GSE226336". Source: [Europe PMC full text PMC10504087](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10504087/fullTextXML)
  - GEO GSE226336 holds 37 scCNV samples (28 "pre", 9 "post"), so there are at most 9 pre/post pairs. Sample titles are numbers, so pairing needs the paper's Supplementary Table 1. Source: [GEO SOFT file](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE226nnn/GSE226336/soft/GSE226336_family.soft.gz); [GEO file list](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE226nnn/GSE226336/suppl/filelist.txt)
- **Leppä AM, Grimes K, Jeong H et al., Nat Genet 2024 (complex-karyotype AML, Strand-seq/scNOVA plus CITE-seq)**
  - Cohort: 855 single-cell genomes from 8 primary CK-AML patients, 5 matched patient-derived xenografts (PDXs) and 2 matched relapse/refractory samples.
  - Patient P5: diagnosis (63 cells) and relapse (54 cells). P5 "relapsed 167 days later"; the paper is ambiguous whether this counts from diagnosis or from remission.
  - Patient P9: diagnosis and a refractory sample (21 cells) after 12 days of venetoclax plus azacitidine.
  - Copy number per cell from 1-Mb bins (whole chromosomes, arms and finer).
  - Source: [Europe PMC full text PMC11631769](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11631769/fullTextXML)
- **Aertgeerts M … Cools J, HemaSphere 2025 (high-hyperdiploid B-ALL, Tapestri custom panel)**
  - Time points: 9 of 13 patients sampled at diagnosis and day 15 / end of induction / end of consolidation.
  - Copy number: from amplicon depth over 16 of 22 autosomes plus chrX, "limited mostly to whole chromosomal gains or losses", called per DNA subclone and not per cell.
  - Leukaemic cells after treatment are few, except XI148 day 15 (685 cells) and XJ175 end of induction (281 cells).
  - Data: EGA EGAS50000000580.
  - Source: [KU Leuven Lirias PDF](https://lirias.kuleuven.be/server/api/core/bitstreams/b701e84f-4875-4d5c-a1c0-26640a33e6b6/content); [Wiley](https://onlinelibrary.wiley.com/doi/10.1002/hem3.70085)
- **Lannes R … Avet-Loiseau H, J Clin Oncol 2023;41:1695 (myeloma)**
  - Single-cell copy-number sequencing of 81 patients (52,176 myeloma cells); 91% had 2–16 subclones.
  - One patient sampled at diagnosis, after induction and at relapse: the 1q-gain subclone grew from 16% to 92%.
  - Platform and data availability not shown on the record. Source: [Université de Montpellier record](https://esploro.umontpellier.fr/esploro/outputs/journalArticle/In-Multiple-Myeloma-High-Risk-Secondary-Genetic/99222486709311)
- **McPherson A, Maclachlan KH … Maura F, Landgren O, Blood 2023 suppl. (ASH abstract 4722)**
  - DLP+ scWGS of 7 myeloma patients, 800–1,600 cells each; 1–15 subclones (mean 6).
  - No serial sampling described and no data accession. Source: [University of Miami record](https://scholarship.miami.edu/esploro/outputs/journalArticle/Single-Cell-Whole-Genome-Measurement-of/991032860884402976)

**Tapestri (targeted scDNA) longitudinal studies without whole-chromosome per-cell copy number**
- **Morita K et al., Nat Commun 2020 (AML)**
  - 15 patients with >= 2 time points (46 samples); median 6,102 cells per sample.
  - Copy number by bulk SNP array only; the authors say "concurrent copy number analysis is necessary".
  - Data: SRA PRJNA648656. Source: [Europe PMC PMC7577981](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7577981/fullTextXML)
- **Sollier E … Jahn K, Nat Commun 2023 (COMPASS)**
  - Inferred per-cell gain, loss and copy-neutral LOH from Tapestri read depth, but only at the regions the panel covers. Applied to Morita's data, including a chr8 gain across 5 longitudinal samples of one patient.
  - Processed inputs on GitHub (cbg-ethz/COMPASS). Source: [Europe PMC PMC10427627](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10427627/fullTextXML)
- **Miles LA et al., Nature 2020 (myeloid malignancies)**
  - Panel of 109 amplicons over 31 genes; 6 MPN→AML pairs and 3 pre/post-gilteritinib pairs; no per-cell copy number.
  - Data: dbGaP phs002049. Source: [Europe PMC PMC7677169](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7677169/fullTextXML)
- **McMahon CM et al., Cancer Discov 2019; Robinson TM et al., Sci Adv 2023; Xu L et al., Sci Rep 2019**
  - Tapestri myeloid panels, serial samples in 3, 1 and 2 patients respectively; no per-cell copy number. Sources: [McMahon efetch PMC11994087](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=11994087); [Robinson PMC10881057](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10881057/fullTextXML); [Xu efetch PMC6668401](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=6668401)
- **Exp Hematol Oncol 2025 (core-binding factor AML; first author not verified, the GitHub user is RaphaelHablesreiter)**
  - Patient-specific Tapestri panels include 7 somatic copy-number alterations found by whole-exome sequencing. Copy number per cell only for those regions.
  - Diagnosis, complete remission and relapse for patients 01, 02 and 05. Data: ENA PRJEB75961. Source: [Europe PMC PMC12570578](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC12570578/fullTextXML)
- **Int J Mol Sci 2022 (MDS → sAML on azacitidine; Hong Kong authors)**
  - Tapestri AML panel (20 genes, 127 amplicons), copy number at gene/amplicon level, 2 patients.
  - Data: SRA PRJNA748569 (US repository, so kept). Source: [Europe PMC PMC9100947](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9100947/fullTextXML)
- **Nadeu F et al., Nat Med 2022 (CLL → Richter)**
  - 16 longitudinal Tapestri samples from 4 patients, with a 32-gene panel used for mutations only, not copy number. Source: [Europe PMC PMC9388377](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9388377/fullTextXML)

**scRNA / scATAC series where copy number is inferred or inferable**
- Myeloma (details in Q2):
  - Poos 2023 Blood: 12 patients with scATAC at T1 and T2.
  - Tirier 2021 Nat Commun: 14 patients with >= 2 time points.
  - Liu R 2021 Nat Commun: 9 patients with >= 2 time points.
  - Cohen 2021 Nat Med: 9 of 20 with clonal dynamics, MARS-seq.
  - Frede 2021 Nat Cell Biol.
  - Long-term survivors, Nat Commun 2024: 11 patients.
  - Sources: [Poos PMC10733835](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10733835/fullTextXML); [Tirier PMC8630108](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8630108/fullTextXML); [Liu PMC8105337](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8105337/fullTextXML)
- CLL and lymphoma:
  - Penter 2021 Cancer Discov: 9 patients, 26 serial samples.
  - Nadeu 2022 Nat Med: 5 patients with scRNA.
  - Rendeiro 2020 Nat Commun: 4 patients with scRNA on ibrutinib.
  - Parry 2023 Nat Med (CLL → Richter).
  - Zhang 2021 Nat Commun (mantle cell lymphoma, MCL, on ibrutinib).
  - Sources: [Penter PDF](https://escholarship.org/content/qt0bf6t8v2/qt0bf6t8v2.pdf); [Rendeiro PMC6989523](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC6989523/fullTextXML); [Zhang PMC8128874](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8128874/fullTextXML)
- AML and MDS:
  - van Galen 2019 Cell: 11 patients with serial days.
  - Naldini 2023 Nat Commun.
  - Beneyto-Calabuig 2023 Cell Stem Cell: 4 patients.
  - Mumme 2023 Nat Commun: 9 patients.
  - Abbas 2021 Nat Commun: 8 patients.
  - Zhai 2022 Mol Cancer: 6 pairs.
  - Lambo 2023 Cancer Cell: 28 patients, pairing UNVERIFIED.
  - Rodriguez-Meira 2023 Nat Genet (TP53 MPN → sAML).
  - Bae 2023 Mol Cells.
  - Sources: [GEO GSE116256](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE116256); [Naldini PMC9995364](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9995364/fullTextXML); [Beneyto-Calabuig OA PDF](https://edoc.mdc-berlin.de/id/eprint/23316/1/23316oa.pdf); [Mumme PMC10556066](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10556066/fullTextXML)
- ALL:
  - Witkowski 2020 Cancer Cell: 7 patients at diagnosis and relapse.
  - Mehtonen 2020 Genome Med: 2 patients, diagnosis and day 15.
  - Turati 2021 Nat Cancer: 2 patients in vivo, plus xenografts.
  - Chen C 2022 Blood: 2 patients with KMT2A-r lineage switch.
  - Rabilloud 2021 Nat Commun: 1 patient, CAR-T relapse.
  - Sources: [GEO esummary GSE134759](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=gds&id=200134759&retmode=json); [Mehtonen PMC7679990](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7679990/fullTextXML)

**Checked and found not longitudinal at single-cell level (excluded on design)**
- Woodward EL et al., Nat Commun 2023 (high-hyperdiploid ALL, scWGS):
  - 2,847 cells from 9 cases, at diagnosis only.
  - Relapse pairs were analysed with bulk SNP array / WES / WGS, not single-cell. Source: [Europe PMC PMC10039905](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10039905/fullTextXML)
- Dang M et al., Cancer Cell 2023 (myeloma precursors): states "absence of longitudinally collected samples". Source: [Europe PMC PMC10317474](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10317474/fullTextXML)
- Landau HJ et al., Nat Commun 2020: bulk WGS of warm-autopsy samples, no single-cell data. Source: [Europe PMC PMC7368016](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7368016/fullTextXML)
- Candelli T et al., Leukemia 2022 (KMT2A-r infant ALL): diagnosis samples only; relapse is an outcome label. Source: [Europe PMC PMC8727302](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8727302/fullTextXML)
- Velten L et al., Nat Commun 2021 (AML MutaSeq): no time series. Source: [Europe PMC PMC7921413](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7921413/fullTextXML)
- Petti AA et al., Nat Commun 2019: no time series (dbGaP phs000159). Source: [Europe PMC PMC6694122](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC6694122/fullTextXML)
- Xu J … Teachey DT, Nat Cancer 2025 (T-ALL atlas): the pairs are primary vs PDX, not serial samples from the patient. Source: [Europe PMC PMC11779640](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11779640/fullTextXML)
- Penter L et al., Blood 2021 (CTLA-4 blockade after transplant): deposited data (dbGaP phs002377) are bulk RNA.

### Inferences
- No heme dataset combines everything KARST wants: open access, integer per-cell copy number over the whole genome, >= 2 time points per patient, many malignant cells per time point, and stated day intervals.
  - Lee 2023 comes closest on data type.
  - Poos 2023 / Tirier 2021 come closest on number of patients with serial samples.
- Post-induction or remission time points (AML day 14–35, ALL day 15/29, myeloma long-term survivors) usually hold too few malignant cells to estimate karyotype frequencies. The most useful pairs are diagnosis → relapse/progression, or serial samples during non-eradicating therapy (CLL, relapsed/refractory myeloma, RRMM).
- Tapestri myeloid studies are a dead end for KARST unless a whole-chromosome CNV panel (e.g., the KaryoTap arm-covering design, seen only as a 2026 bioRxiv preprint) is used on serial patient samples. No such patient series was found.

### Gaps
- Exact intervals in days are missing from almost all main texts; they sit in supplementary tables (Poos, Tirier, Liu, Lee, Penter, Morita, Mumme, Beneyto-Calabuig), which were not opened.
- These were not checked within the budget:
  - Goicoechea 2021 Blood (myeloma MRD vs diagnosis scRNA; DOI 10.1182/blood.2020006731; accession unconfirmed).
  - Guess 2022 and Menssen 2022, Blood Cancer Discov (MDS → sAML paired single-cell; full text returned HTTP 500).
  - Penter 2023 Blood (decitabine plus ipilimumab; dbGaP phs003015 UNVERIFIED).
  - Lasry 2023 Nat Cancer and Pei 2020 Cancer Discov.
  - Gaiti 2019 Nat Genet, Thijssen 2022 Blood, and the Strand-seq CLL studies.
  - CML blast crisis, FL → DLBCL transformation, and DLBCL CAR-T relapse single-cell studies.
- Leads seen but not read:
  - Blood 2023 abstract "Clonal Heterogeneity and Evolution during Treatment in High Hyperdiploid B-ALL" (doi 10.1182/blood-2023-180760).
  - VASA-seq paediatric T-ALL diagnosis/relapse (bioRxiv 10.1101/2024.06.24.600391).
  - González-Gil HemaSphere 2025 (T-ALL pairs).
  - PMC12648095 (high-risk B-ALL relapse multi-omics).
  - medRxiv 10.1101/2025.11.04.25339472, a WGS reanalysis of the Lambo cohort reporting more copy-number changes at relapse.

---

## Q2. Dataset inventory: citation, design, platform, access and KARST suitability

### Takeaway
Ranked by KARST suitability. Ratings are this researcher's assessment from the cited facts.
- **High:** Lee 2023 (myeloma 10x scCNV, GEO open; pairing still to confirm).
- **Medium-high:** Poos 2023 (myeloma scATAC fragments T1/T2, GEO open), Penter 2021 (CLL mtscATAC, GEO open).
- **Medium:**
  - Leppä 2024: best data type, too few cells, controlled.
  - Tirier 2021: open per-cell clone labels with time points.
  - Liu 2021: access unclear.
  - Lannes 2023: data unverified.
  - Naldini 2023, Beneyto-Calabuig 2023 and Mumme 2023: chromosome 7 loss AML.
  - Nadeu 2022.
  - Witkowski 2020.
  - Abbas 2021 and Zhai 2022: controlled.
  - Zhang 2021 MCL: controlled.
  - Aertgeerts 2025: HeH ALL, few cells after treatment.
- Everything else is low or unknown.

### Cited Findings

#### Summary table (details and sources in the entries below)

| # | Study | Disease | Patients with >=2 tp | Platform / copy number | Access (country) | KARST |
|---|---|---|---|---|---|---|
| 1 | Lee 2023 Nat Med | RRMM, BCMA/GPRC5D therapy | >=5 named; <=9 by GEO counts | 10x scCNV, measured | GEO GSE226336, open (USA) | High* |
| 2 | Poos 2023 Blood | RRMM | 12 (T1/T2 scATAC) | scATAC+scRNA, inferred | GEO GSE235783 + GSE161801 open; EGA controlled (UK/ES) | Medium-high |
| 3 | Penter 2021 Cancer Discov | CLL (1 Richter) | 9 (26 samples) | mtscATAC+scRNA, inferred arm-level | GEO GSE163579/GSE165087 open; dbGaP WES | Medium-high |
| 4 | Leppä 2024 Nat Genet | CK-AML | 2 (+5 PDX pairs) | Strand-seq, measured | EGA EGAS00001007436, controlled | Medium |
| 5 | Tirier 2021 Nat Commun | RRMM | 14 | scRNA, inferCNV | GEO GSE161801 open; EGA controlled | Medium |
| 6 | Liu R 2021 Nat Commun | SMM→MM, MM→relapse | 9 | scRNA, inferCNV (+NUMBAT reanalysis) | SRA PRJNA694128, access UNVERIFIED | Medium |
| 7 | Lannes 2023 JCO | MM | 1 described | single-cell CN sequencing, measured | UNVERIFIED | Medium (if obtainable) |
| 8 | Naldini 2023 Nat Commun | AML del(7) | 2 (dx→d14/d30) | scRNA, chr7 module score | GEO GSE185993, public per paper | Medium |
| 9 | Beneyto-Calabuig 2023 Cell Stem Cell | AML | 4 | scRNA+CITE, CloneTracer CN | EGA controlled; figshare processed open | Medium (B.4, -7) |
| 10 | Mumme 2023 Nat Commun | paediatric AML | 9 (2 with relapse) | scRNA, inferCNV | GEO GSE235923 processed open | Medium |
| 11 | Nadeu 2022 Nat Med | CLL→Richter | 5 scRNA | scRNA, inferCNV (relative) | Zenodo processed open; EGA raw | Medium |
| 12 | Witkowski 2020 Cancer Cell | B-ALL (ETV6-RUNX1, Ph+) | 7 | scRNA, CN not inferred | GEO GSE134759 open | Medium |
| 13 | Abbas 2021 Nat Commun | R/R AML, aza+nivolumab | 8 | 5' scRNA, inferCNV | EGA controlled | Medium |
| 14 | Zhai 2022 Mol Cancer | AML dx/relapse | 6 | SORT-seq, CN from WES | EGA controlled | Medium |
| 15 | Zhang 2021 Nat Commun | MCL on ibrutinib | >=2 | scRNA, inferCNV | EGA controlled | Medium |
| 16 | Aertgeerts 2025 HemaSphere | HeH B-ALL | 9 | Tapestri, chromosome-level per subclone | EGA EGAS50000000580 | Medium-low |
| 17 | van Galen 2019 Cell | AML | 11 | Seq-Well, no CNV tool | GEO GSE116256 open | Low-medium |
| 18 | Rodriguez-Meira 2023 Nat Genet | TP53 MPN→sAML | 5 transformers | TARGET-seq, inferCNV | GEO/SRA/Zenodo open | Medium-low |
| 19 | Lambo 2023 Cancer Cell | paediatric AML | UNVERIFIED (28 pts dx/remission/relapse) | scRNA+scATAC | EGA EGAS00001007323 (UNVERIFIED) | Unknown, possibly high |
| 20 | Rendeiro 2020 Nat Commun | CLL ibrutinib | 4 scRNA | scRNA, custom CN | GEO GSE111015 open | Medium-low |
| 21 | Parry 2023 Nat Med | CLL→Richter | UNVERIFIED | scRNA, CN per cell (tool UNVERIFIED) | dbGaP phs002458 | Medium (provisional) |
| 22 | Morita 2020 / COMPASS 2023 | AML | 15 | Tapestri; CN only at panel loci | SRA PRJNA648656; GitHub | Low / medium-low |
| 23 | Miles 2020 Nature | myeloid | 9 pairs | Tapestri, no CN | dbGaP phs002049 | Low |
| 24 | Others (Cohen 2021, Frede 2021, MM survivors 2024, Mehtonen 2020, Turati 2021, Chen C 2022, Rabilloud 2021, Albertí-Servera 2021, Giustacchini 2017, McMahon 2019, Robinson 2023, Xu 2019, Hablesreiter 2025, IJMS 2022, Bae 2023, Ganan-Gomez 2022) | various | see below | see below | see below | Low |

\*High for data type; pre/post pairing per patient and intervals must come from the supplement.

#### Myeloma
- **1. Lee H et al., Nat Med 2023;29:2295–2306, doi [10.1038/s41591-023-02491-5](https://doi.org/10.1038/s41591-023-02491-5)**
  - Disease: relapsed/refractory myeloma (RRMM), 30 patients on anti-BCMA and/or anti-GPRC5D CAR T or T-cell engager (TCE) therapy. Bone marrow or plasmacytoma sampled "before the start of therapy and at the time of progressive disease when feasible".
  - Platform: 10x scCNV-seq on CD138+ cells (cellranger-dna v1.1.0), plus WGS. 24,643 myeloma cells by scCNV overall; cells per sample not stated.
  - Copy number: measured, integer, whole genome (focal events about 180–220 kb resolvable).
  - Pre/post pairs named in the text: MM-1, -2, -3, -15, -18.
    - MM-2 had monosomy 16 in 92.4% of cells at baseline and relapsed 6 months after anti-BCMA TCE.
    - Single-cell copy-number gains at the FCRL5/SLAMF7 loci on 1q were seen at relapse.
  - Intervals: not reported as sampling intervals.
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10504087/fullTextXML)
  - Access: GEO GSE226336 (SuperSeries of GSE226327 and GSE226335; BioProject PRJNA939715), open. Per-sample `cnv_data.h5`, raw tar about 35 GB. Submitter in Canada, stored at NCBI (USA). Code: github.com/nbahlis/Myeloma_Immunotherapy_Antigen_Escape. Sources: [GEO SOFT](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE226nnn/GSE226336/soft/GSE226336_family.soft.gz); [GEO file list](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE226nnn/GSE226336/suppl/filelist.txt)
  - KARST: **High** for data type. Integer per-cell karyotypes can be summed to chromosomes or arms directly from released files.
    - Limits: at most 9 pairs, strong therapy bottleneck, intervals not in the main text.
- **2. Poos AM et al., Blood 2023;142(19):1633–1646, doi [10.1182/blood.2023019758](https://doi.org/10.1182/blood.2023019758)**
  - Disease: RRMM, 15 patients; "Serial samples were collected for 12 of 15 patients", before salvage therapy (T1) and at relapse (T2).
  - Treatments: heterogeneous, for example carfilzomib, MEK/BRAF inhibitors, an MCL-1 inhibitor.
  - Platforms: 10x scRNA 3′ v2, 10x scATAC v1.0, bulk WGS, mtDNA variants. 44,637 scATAC and 37,280 scRNA tumour cells after QC in total.
  - Copy number: inferred (inferCNV on scRNA; Lareau-style coverage on scATAC). Subclones were defined by "supervised iterative hierarchical WGS-guided clustering of specific chromosomes or chromosomal regions".
  - Change from T1 to T2: stable 5, clonal selection 4, branching 3.
  - WGS covers 6 patients "over a time span of up to 3899 days".
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10733835/fullTextXML)
  - Access:
    - Open: GEO GSE235783 (scATAC fragments.tsv.gz, peak matrices, per-barcode csv; submitter in Germany) and GSE161801 (scRNA).
    - Controlled: EGA EGAS00001006538, EGAS00001005973, EGAS00001004805, EGAS00001004363.
    - Per-cell subclone assignments released only for RRMM15 (about 4,265 cells, T1/T2) at github.com/a-poos/MM_subclones.
    - Sources: [GEO file list](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE235nnn/GSE235783/suppl/filelist.txt); [GitHub](https://github.com/a-poos/MM_subclones)
  - Overlap: same Heidelberg cohort as Tirier 2021 (shared EGAS00001004805; RRMM15 = TS6ZX9).
  - KARST: **Medium-high.** Open fragment files at two time points for 12 patients allow arm-level copy number to be re-called per cell (e.g., epiAneufinder). Myeloma is karyotypically rich. Intervals are in Supplemental Table 1 (not read).
- **5. Tirier SM et al., Nat Commun 2021, doi [10.1038/s41467-021-26951-z](https://doi.org/10.1038/s41467-021-26951-z)**
  - Disease: RRMM, 20 patients; "Paired samples before the last treatment and at relapse were analyzed."
  - Patients with >= 2 time points: 14 in the open GEO per-cell metadata. RRMM06 and RRMM19 have 3 time points.
  - Cells: 83,201 plasma cells (median 2,189 per sample). Example from the metadata: RRMM03 4,769 pre / 1,185 post.
  - Platform: 10x 3′ v2.
  - Copy number: inferred with inferCNV (regional, not integer); subclones of at least 40 cells, median 3 per patient; +1q in 17/20; 5/20 hyperdiploid.
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8630108/fullTextXML)
  - Access:
    - Open: GEO GSE161801, including `GSE161801_K43R_metadata_table.csv.gz` with per-cell `timepoint`, `tumor_clone` and `sc_gain_1q`.
    - Controlled: EGA EGAS00001004805 (raw data, EU data-protection rules).
    - Code: github.com/RippeLab/RRMM; Zenodo 10.5281/zenodo.5532552.
    - Sources: [GEO metadata file](https://ftp.ncbi.nlm.nih.gov/geo/series/GSE161nnn/GSE161801/suppl/GSE161801_K43R_metadata_table.csv.gz); [GitHub](https://github.com/RippeLab/RRMM)
  - KARST: **Medium.** Clone counts per time point are open, but clone copy-number vectors are relative and need re-deriving. Intervals not verified.
- **6. Liu R et al., Nat Commun 2021;12:2559, doi [10.1038/s41467-021-22804-x](https://doi.org/10.1038/s41467-021-22804-x)**
  - Design: 29 longitudinal samples from 14 patients; "nine patients have data from two or more time points" (3 smouldering myeloma to primary, 6 primary to relapse). 17,267 plasma cells in total.
  - Platforms: 10x scRNA, 10x linked-read WGS and others. Copy number inferred with inferCNV v0.8.2.
  - Data: SRA PRJNA694128 per the paper. Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8105337/fullTextXML)
  - Access check: on 2026-12-04, NCBI E-utilities returned no public SRA or BioProject record for PRJNA694128, so the access type is UNVERIFIED (possibly dbGaP-controlled or not released).
  - NUMBAT (Gao T et al., Nat Biotechnol 2023) reanalysed this cohort. Patient 27522 has four sequential samples (primary, remission, first relapse, second relapse) and three subclones:
    - g1: del chr13 and chr22;
    - g2: g1 + del 1p;
    - g3: g1 + del 16q.
    - Source: [NUMBAT efetch PMC10289836](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=10289836)
  - KARST: **Medium** if the data are obtainable. It is the only smouldering-to-active-myeloma transition found.
- **7. Lannes R et al., J Clin Oncol 2023;41(9):1695–1702, doi [10.1200/JCO.21.01987](https://doi.org/10.1200/JCO.21.01987)**
  - Design: 81 patients (66 at diagnosis, 9 at first relapse, 6 presymptomatic per a secondary summary); 52,176 myeloma cells.
  - One patient was sampled at diagnosis, after induction and at relapse, with the 1q-gain subclone going from 16% to 92%.
  - Platform, resolution and data availability: UNVERIFIED (PMC10043564 full text returned HTTP 500). Group based in France (IFM / Toulouse).
  - Source: [Montpellier record](https://esploro.umontpellier.fr/esploro/outputs/journalArticle/In-Multiple-Myeloma-High-Risk-Secondary-Genetic/99222486709311)
  - KARST: **Medium** if data can be obtained. Only one serial patient is described.
- **Low-suitability myeloma series**
  - Cohen YC et al., Nat Med 2021: MARS-seq of CD38+CD138+ cells at baseline, cycle 4 and cycle 10 of DARA-KRD; "clonal dynamics … in 9 of 20 patients"; no copy-number inference. GEO GSE161195, open (submitter in Israel). Source: [efetch PMC7612793](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=7612793)
  - Frede J et al., Nat Cell Biol 2021: SmartSeq2 at screening and cycle 5 day 1 of Elo-PVD; 6,955 cells; InferCNV/CONICSmat. Where the patient scRNA sits in GEO GSE162337 / SCP1511 is UNVERIFIED. Source: [Europe PMC PMC8764878](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8764878/fullTextXML)
  - Nat Commun 2024 (doi 10.1038/s41467-024-54543-0), long-term survivors: 11 patients paired at diagnosis and 7–17 years later; very few malignant cells at the late time point. EGA EGAS00001006980 controlled; figshare 10.6084/m9.figshare.26935744 open. Source: [efetch PMC11607340](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=11607340)
  - iScience 2022 (doi 10.1016/j.isci.2022.104781): one patient at onset and recurrence; GEO GSE193695 (submitter in Japan).

#### CLL, Richter transformation and lymphoma
- **3. Penter L et al., Cancer Discov 2021;11(12):3048–63, doi [10.1158/2159-8290.CD-21-0276](https://doi.org/10.1158/2159-8290.CD-21-0276)**
  - Design: 9 patients, 26 serial samples (24 blood, 1 marrow, 1 lymph node); 163,279 scATAC cells, median 5,425 per sample.
  - Example time series:
    - CLL1: 5 samples over 10 years.
    - CLL6: relapse before ibrutinib, ibrutinib day 20, relapse after 656 days.
    - CLL9: CLL samples, then Richter at 20 months with no therapy in between.
  - Copy number: inferred per cell from scATAC coverage against the patient's own non-CLL cells, at arm/chromosome level.
    - CLL4: del 4p in all CLL cells at both time points; del 11q before FCR only; del 17p in most cells at relapse.
    - CLL9 at Richter: new del 8p, 9q and 14q on top of del 17p.
  - Treatments: watch-and-wait, FCR, allo-HSCT, ibrutinib.
  - Access: GEO GSE163579 and GSE165087, open; WES on dbGaP phs001431 and phs002458 (controlled). Exact dates are in Suppl. Table 1 (not read).
  - Source: [eScholarship PDF](https://escholarship.org/content/qt0bf6t8v2/qt0bf6t8v2.pdf)
  - KARST: **Medium-high.** Open, thousands of cells per time point, arm-level copy-number changes appear and disappear between time points. CLL karyotypes are simpler than myeloma's, and copy number must be recomputed from fragments.
- **11. Nadeu F et al., Nat Med 2022;28:1662–71, doi [10.1038/s41591-022-01927-8](https://doi.org/10.1038/s41591-022-01927-8)**
  - Design: scRNA on 19 longitudinal samples from 5 patients (24,800 tumour cells; mean 1,305 per sample), spanning up to 19 years. Patient 19: relapse at 7.2 years, Richter at 14.4 years.
  - Copy number: inferCNV v1.11.1 with HMM off (relative, not integer).
  - Access: processed matrices and Seurat objects on Zenodo 10.5281/zenodo.6631966 (open, CC BY 4.0, 9 GB); raw data on EGA EGAS00001006327.
  - Sources: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9388377/fullTextXML); [Zenodo](https://zenodo.org/records/6631966); [GitHub](https://github.com/massonix/richter_transformation)
  - KARST: **Medium.**
- **20. Rendeiro AF et al., Nat Commun 2020, doi [10.1038/s41467-019-14081-6](https://doi.org/10.1038/s41467-019-14081-6)**
  - Design: CLL on ibrutinib; time course days 0, 1, 2, 3, 8, 30, 120/150, 240; scRNA (10x 3′ v2) on 4 patients (12 samples), 43,049 cells.
  - Copy number: inferred with a custom rolling mean; del11q, del17p and trisomy 12 are mentioned.
  - Access: GEO GSE111015, open. Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC6989523/fullTextXML)
  - KARST: **Medium-low.** Exact days, but karyotypes are probably stable over 4–8 months.
- **21. Parry EM et al., Nat Med 2023;29:158–69, doi [10.1038/s41591-022-02113-6](https://doi.org/10.1038/s41591-022-02113-6)**
  - CLL → Richter; copy-number changes assigned to single cells (per the PubMed figure legend); data on dbGaP phs002458.v2.p1 (per search snippet).
  - Patient numbers and intervals: UNVERIFIED. Source: [PubMed 36624313](https://pubmed.ncbi.nlm.nih.gov/36624313/)
  - KARST: **Medium (provisional).**
- **15. Zhang S, Jiang VC … Wang M, Nat Commun 2021;12:2877, doi [10.1038/s41467-021-22872-z](https://doi.org/10.1038/s41467-021-22872-z)**
  - MCL on ibrutinib; patient V with samples V0–V6; patient B with B0/B1 → B4 progression (B3 about 3 months before B4).
  - inferCNV shows acquired 12p and 17q gains in B4 (17q confirmed by WES in B3/B4, absent in B0).
  - Access: EGA EGAS00001005019, controlled. Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8128874/fullTextXML)
  - KARST: **Medium.**
- **Giustacchini A et al., Nat Med 2017, doi [10.1038/nm.4336](https://doi.org/10.1038/nm.4336)**
  - CML stem cells at diagnosis and on TKI (BCR-ABL tSS2); GEO GSE76312; 2,070 stem cells at diagnosis from 20 patients.
  - A later reanalysis says GSE76312 covers 27 patients at diagnosis and after 3–60 months of TKI. Same-patient pairing UNVERIFIED; no copy-number analysis.
  - Sources: [Nat Rev Cancer note](https://www.nature.com/articles/nrc.2017.44); [reanalysis](https://pmc.ncbi.nlm.nih.gov/articles/PMC13126564/)
  - KARST: **Low.**

#### AML / MDS / MPN
- **4. Leppä AM et al., Nat Genet 2024, doi [10.1038/s41588-024-01999-x](https://doi.org/10.1038/s41588-024-01999-x)**
  - Design and copy number: see Q1. Per-cell copy number in 1-Mb bins; trisomy 8 and the chr11 amplification are called per cell.
  - Access: EGA EGAS00001007436, controlled (EGA DAC, "typically within 2 weeks"); bulk RNA on ArrayExpress E-MTAB-14420; notebooks at github.com/amleppa/scNOVA-CITE_paper. Whether processed per-cell copy-number matrices are released is not stated.
  - Sources: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11631769/fullTextXML); [EGA metadata](https://metadata.ega-archive.org/studies/EGAS00001007436)
  - KARST: **Medium.** Ideal data type and complex karyotypes, but only 2 patient series with about 20–90 cells per time point. PDX intervals not stated.
- **8. Naldini MM et al., Nat Commun 2023, doi [10.1038/s41467-023-36969-0](https://doi.org/10.1038/s41467-023-36969-0)**
  - Adult AML, 10x 3′ v3, time points diagnosis, day 14 and day 30.
  - "In the del(7) cohort, we obtained 8970 cells at day 14 and 3930 cells at day 30, from 2 patients each." Chromosome 7 loss scored per cell by "the module score of genes located on chromosome 7".
  - NPM1-mutant pairs at diagnosis and relapse: PT08 and PT15.
  - Access: GEO GSE185993, "public access" per the paper; the GEO page was not checked.
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9995364/fullTextXML)
  - KARST: **Medium** for the 2 del(7) patients. A single chromosome event, and intervals are fixed by design (day 14 / day 30).
- **9. Beneyto-Calabuig S et al., Cell Stem Cell 2023, doi [10.1016/j.stem.2023.04.001](https://doi.org/10.1016/j.stem.2023.04.001)**
  - "Cohort B included paired longitudinal samples from four individual patients at the time of diagnosis, after therapy, and (in one case) at the time of relapse."
  - Platform: 10x plus CITE-seq; median 12,034 cells per patient.
  - Copy number: CloneTracer infers copy number when present. Patient B.4 (longitudinal) has monosomy 7, confirmed by FISH.
  - Access: EGA EGAS00001007078, controlled. Seurat objects with clone assignments are open on figshare (10.6084/m9.figshare.20291628), as is the CloneTracer input and output (10.6084/m9.figshare.21982496).
  - Source: [MDC open-access PDF](https://edoc.mdc-berlin.de/id/eprint/23316/1/23316oa.pdf)
  - KARST: **Medium** (patient B.4).
- **10. Mumme H et al., Nat Commun 2023, doi [10.1038/s41467-023-41994-0](https://doi.org/10.1038/s41467-023-41994-0)**
  - Paediatric AML: 20 patients, 31 marrows. 9 patients with diagnosis and end-of-induction samples; patients 5 and 6 also have relapse.
  - Copy number: inferCNV v1.3.3 with per-cell counts of altered chromosomes. Patient 6 has a chromosome 7q aberration at relapse; patients 3 and 5 have chromosome 15 deletions.
  - Access: GEO GSE235923, processed matrices open; FASTQs on request with IRB approval.
  - Sources: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10556066/fullTextXML); [GEO](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE235923)
  - KARST: **Medium.**
- **13. Abbas HA et al., Nat Commun 2021, doi [10.1038/s41467-021-26282-z](https://doi.org/10.1038/s41467-021-26282-z)**
  - Relapsed/refractory AML on azacitidine plus nivolumab; 22 aspirates from 8 patients before and after treatment; 60,753 AML cells.
  - inferCNV concordant with cytogenetics; chromosome 7/7q loss in 3 of 3 non-responders.
  - Access: EGA EGAS00001004894, controlled. Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8524723/fullTextXML)
  - KARST: **Medium.**
- **14. Zhai Y et al., Mol Cancer 2022, doi [10.1186/s12943-022-01635-4](https://doi.org/10.1186/s12943-022-01635-4)**
  - 6 paired diagnosis/relapse marrows (SORT-seq); some patients "gained large-scale copy number variations at relapse" (by WES).
  - Access: EGA EGAD00001008373 (scRNA), controlled. Per-cell copy-number inference UNVERIFIED.
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9389773/fullTextXML)
  - KARST: **Medium.**
- **17. van Galen P et al., Cell 2019, doi [10.1016/j.cell.2019.01.031](https://doi.org/10.1016/j.cell.2019.01.031)**
  - Time points: 11 of 16 patients with serial days, e.g., AML328 D0/D29/D113/D171, AML707B D0/D18/D41/D97/D113.
  - Copy number: no CNV tool used ("AMLs frequently lack CNVs"). AML328 has a chromosome 7 deletion (LOH at an ACTB SNP).
  - Access: GEO GSE116256, open, with expression matrices and cell annotations.
  - Sources: [GEO](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE116256); [efetch PMC6515904](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=6515904)
  - KARST: **Low-medium.** Exact day intervals, but most later time points are remission marrow.
- **18. Rodriguez-Meira A et al., Nat Genet 2023;55:1531–41, doi [10.1038/s41588-023-01480-1](https://doi.org/10.1038/s41588-023-01480-1)**
  - TP53-mutant MPN → secondary AML; TARGET-seq.
  - 5 chronic-phase patients who later transformed, and 6 with TP53 clones who did not.
  - Copy number: inferCNV on transcriptomes (segment/arm scale). 87% (20/23) of TP53-sAML had a complex karyotype by SNP array.
  - Access, open: SRA PRJNA930152; GEO GSE226340; Zenodo 10.5281/zenodo.8060602 (processed genotypes). Intervals in the supplement (UNVERIFIED).
  - Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10484789/fullTextXML)
  - KARST: **Medium-low** (few serial patients; copy number inferred from expression).
- **19. Lambo S et al., Cancer Cell 2023;41(12):2117–2135, doi [10.1016/j.ccell.2023.10.008](https://doi.org/10.1016/j.ccell.2023.10.008)**
  - Paediatric AML: scRNA and scATAC of 28 patients at diagnosis, remission and relapse; relapse hierarchies shifted toward primitive states. Not in PMC; listed as not open access in Europe PMC.
  - Source: [Europe PMC record](https://www.ebi.ac.uk/europepmc/webservices/rest/search?format=json&resultType=core&query=EXT_ID:37977148)
  - Accession EGA EGAS00001007323 (found by web search; [EGA page](https://ega-archive.org/studies/EGAS00001007323) not reached). Pair count and copy-number inference UNVERIFIED.
  - KARST: **Unknown, possibly high.** Paired scATAC would allow epiAneufinder.
- **22. Morita K et al., Nat Commun 2020, doi [10.1038/s41467-020-19119-8](https://doi.org/10.1038/s41467-020-19119-8)**
  - 15 longitudinal patients; Tapestri; SRA PRJNA648656. Processed loom files not public; shared with the COMPASS authors (per-cell copy number at panel loci on GitHub cbg-ethz/COMPASS).
  - Sources: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7577981/fullTextXML); [COMPASS](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10427627/fullTextXML)
  - KARST: **Low / medium-low.**
- **23. Miles LA et al., Nature 2020, doi [10.1038/s41586-020-2864-x](https://doi.org/10.1038/s41586-020-2864-x)**
  - dbGaP phs002049 (controlled, USA); processed files at github.com/bowmanr/scDNA_myeloid. No per-cell copy number. Source: [Europe PMC full text](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7677169/fullTextXML)
  - KARST: **Low.**
- **Other low-suitability myeloid studies**
  - McMahon 2019 Cancer Discov (no data statement found); Robinson 2023 Sci Adv (dbGaP phs003233); Xu L 2019 Sci Rep (no data statement); Chen J 2019 Nat Med (single-cell targeted genotyping only; dbGaP "pending").
  - Exp Hematol Oncol 2025 CBF-AML (ENA PRJEB75961; low-medium); IJMS 2022 MDS (SRA PRJNA748569).
  - Bae SG 2023 Mol Cells (DNMT3A AML remission → relapse, inferCNV; Korean archive KoNA PRJKA220155, South Korea).
  - Ganan-Gomez 2022 Nat Med (whether the scRNA is longitudinal is UNVERIFIED).
  - Sources: [Chen J PMC6436966](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC6436966/fullTextXML); [Bae PMC10590706](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10590706/fullTextXML)

#### ALL
- **12. Witkowski MT et al., Cancer Cell 2020, doi [10.1016/j.ccell.2020.04.015](https://doi.org/10.1016/j.ccell.2020.04.015)**
  - B-ALL, 5 ETV6-RUNX1 and 2 Ph+ patients: diagnosis for all 7, remission for 6, relapse for all 7 (by GEO sample titles); 10x scRNA.
  - Access: GEO SuperSeries GSE134759, open with processed matrices. A CNGB mirror exists, but the primary deposit is GEO, so the dataset is kept.
  - Copy number: not inferred. Intervals UNVERIFIED.
  - Source: [GEO esummary](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=gds&id=200134759&retmode=json)
  - KARST: **Medium.** The only open B-ALL dataset with diagnosis and relapse in the same patients, but the subtypes have few whole-arm changes.
- **16. Aertgeerts M et al., HemaSphere 2025;9(2):e70085, doi [10.1002/hem3.70085](https://doi.org/10.1002/hem3.70085)**
  - Design and copy number: see Q1. Treatment ALLTogether1 / EORTC 58081 / HOVON100.
  - Access: EGA EGAS50000000580. The paper says "openly available in EGA", so the access tier is UNVERIFIED.
  - Source: [Lirias PDF](https://lirias.kuleuven.be/server/api/core/bitstreams/b701e84f-4875-4d5c-a1c0-26640a33e6b6/content)
  - KARST: **Medium-low.**
    - For: whole-chromosome resolution in high-hyperdiploid ALL, intervals known (day 15 / end of induction about day 30).
    - Against: only 2 patients have enough leukaemic cells after treatment, and chromosome gains are "mostly stable over all the leukemia cells".
- **Low-suitability ALL series**
  - Mehtonen 2020 Genome Med: ETV6-RUNX1, 2 patients at diagnosis and day 15; GEO GSE148218 open. Source: [Europe PMC PMC7679990](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7679990/fullTextXML)
  - Turati 2021 Nat Cancer:
    - scWGS (Ginkgo) of 756 cells from 6 cases at diagnosis only.
    - Serial scRNA in 2 patients (diagnosis and day 28).
    - mFISH copy number per cell in xenografts at day 0 and day 28.
    - EGA EGAS00001004407.
    - Source: [Europe PMC PMC7611923](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7611923/fullTextXML)
  - Chen C 2022 Blood: KMT2A-r, 2 lineage-switch patients; HTAN portal. Source: [Europe PMC PMC8990373](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8990373/fullTextXML)
  - Rabilloud 2021 Nat Commun: 1 patient before CAR-T and at CD19-negative relapse; GEO GSE153697. Source: [GEO esummary](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=gds&id=200153697&retmode=json)
  - Albertí-Servera 2021 Blood: T-ALL Tapestri, 8 patients, 25 samples, 108,188 cells; EGA EGAS00001004440. Per-cell copy number and per-patient time points UNVERIFIED (full text HTTP 500). Source: [Europe PMC record](https://www.ebi.ac.uk/europepmc/webservices/rest/search?format=json&resultType=core&query=EXT_ID:32812017)

#### Exclusions under the China-repository rule
- No kept dataset is deposited only in a Chinese repository. Every repository above is GEO/SRA/dbGaP (USA), EGA (UK/Spain), ENA (UK), Zenodo, figshare, the HTAN portal or KoNA (South Korea).
- Possibly excluded, not fully checked:
  - The Richter syndrome scRNA study in Biomarker Research 2025 (PMC11756191), likely linked to CNCB BioProject PRJCA015982 ([NGDC page](https://ngdc.cncb.ac.cn/bioproject/browse/PRJCA015982)).
  - A GSA-Human record HRA006326 ([NGDC page](https://ngdc.cncb.ac.cn/gsa-human/browse/HRA006326)) surfaced in a myeloma single-cell copy-number search.
  - Both are excluded if their data are only in CNCB/GSA.

### Inferences
- **Practical shortlist for a first KARST heme conversion**, in order:
  1. **Lee 2023**: download `cnv_data.h5` per sample, collapse to arm or chromosome integers, pair pre/post using Supplementary Table 1.
  2. **Poos 2023 + Tirier 2021**: re-call arm-level copy number from the open scATAC fragments (GSE235783) and match it to the open per-cell clone and time-point labels (GSE161801).
  3. **Penter 2021**: open mtscATAC fragments; arm-level changes over years.
  4. **Leppä 2024**: through an EGA application; complex karyotypes, small cell numbers.
- **Day intervals**: none of these give them in the main text. Every candidate needs the supplementary clinical tables.
  - Fixed-day designs (van Galen, Naldini, Rendeiro, Aertgeerts) give exact intervals but mostly sample post-treatment remission, when few malignant cells remain.
- **Inferred copy number** from scRNA (inferCNV) is relative and noisy. Converting it to integer karyotype vectors needs an allele-aware caller (NUMBAT) on BAMs, which are almost always controlled access (EGA/dbGaP). scATAC fragment files, open in Poos and Penter, are the main open route to re-calling.

### Gaps
- Lee 2023: per-patient pairing, intervals and cells per sample (Supplementary Table 1 not read).
- Access type of Liu 2021 PRJNA694128 (no public record found), of Aertgeerts EGAS50000000580, and of Lannes 2023 data.
- Lambo 2023: pair count, copy-number inference and EGA access not verified (the article is paywalled in Europe PMC).
- Whether Naldini GSE185993 includes the del(7) day-14 and day-30 samples as open processed data (GEO page not checked).
- Whether processed per-cell copy-number calls are released for Leppä 2024 (12 supplementary tables not checked).

---

## Q3. Which haematological diseases are karyotypically rich enough for a landscape, and which are mostly diploid?

### Takeaway
- **Most karyotypically rich:**
  - multiple myeloma (trisomies in about 42%; +1q in most relapsed cases; several copy-number subclones per patient);
  - complex-karyotype and TP53-mutant AML/sAML;
  - high-hyperdiploid B-ALL (about 25% of childhood B-ALL), though its gains are early and mostly clonal, with little heterogeneity within a patient.
- **Mostly near-diploid at single-cell scale:** de novo AML (about 74% normal karyotype in one cohort), and most myeloid Tapestri cohorts.
- CLL, CML chronic phase, ETV6-RUNX1/KMT2A-r ALL and T-ALL appear karyotypically simple, but no primary citation was obtained this session.

### Cited Findings
- **Myeloma**
  - Trisomies in 42% of patients (table in the Rajan & Rajkumar review). Source: [Blood Cancer J 2015, PMC4635200](https://pmc.ncbi.nlm.nih.gov/articles/PMC4635200/)
  - In 20 RRMM patients: hyperdiploidy (gains of at least two of chromosomes 5, 9, 15) in 5/20, +1q in 17/20, median 3 copy-number subclones per patient. Source: [Tirier 2021](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC8630108/fullTextXML)
  - Single-cell copy-number sequencing of 81 patients: 91% had 2–16 subclones; 1q-gain frequency rose from 30.2% at diagnosis to 43.6% at relapse in the 956-patient clinical cohort. Source: [Lannes 2023 record](https://esploro.umontpellier.fr/esploro/outputs/journalArticle/In-Multiple-Myeloma-High-Risk-Secondary-Genetic/99222486709311)
  - DLP+ scWGS of 7 patients: 1–15 subclones (mean 6); hypodiploidy before the latest clonal expansion in 3/7; whole-genome-doubled subclones in 2. Source: [McPherson/Maura/Landgren ASH 2023](https://scholarship.miami.edu/esploro/outputs/journalArticle/Single-Cell-Whole-Genome-Measurement-of/991032860884402976)
- **AML / MDS / MPN**
  - Morita cohort (123 AML): normal karyotype 74%, complex 10%. Source: [Morita 2020](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7577981/fullTextXML)
  - Miles 2020: all samples had normal karyotype except 4 with complex karyotype or TP53 mutation. Source: [Miles 2020](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC7677169/fullTextXML)
  - van Galen 2019: "AMLs frequently lack CNVs". Source: [efetch PMC6515904](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=6515904)
  - TP53-mutant sAML after MPN: 87% (20/23) complex karyotype. Source: [Rodriguez-Meira 2023](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10484789/fullTextXML)
  - CK-AML by Strand-seq: per-cell karyotypes with subclonal evolution, including chromothripsis; copy number alone misses some of the structural heterogeneity. Source: [Leppä 2024](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC11631769/fullTextXML)
  - After gilteritinib, 16 of 29 patients (55.2%) acquired new chromosomal abnormalities by metaphase cytogenetics. Source: [McMahon 2019](https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id=11994087)
- **High-hyperdiploid ALL**
  - About 25% of childhood B-ALL and 15–25% of childhood B-ALL relapses. Modal number about 51/52–67. Usual gains: +4, +6, +10, +14, +17, +18, +X and +21 (tetrasomy). Source: [Aertgeerts 2025](https://lirias.kuleuven.be/server/api/core/bitstreams/b701e84f-4875-4d5c-a1c0-26640a33e6b6/content)
  - scWGS of 9 cases:
    - 5 of 9 had identical chromosomal content in more than 99% of cells; the other 4 had 3–5 numerical subclones (major clone 55–88%).
    - Non-clonal numerical changes in 0.47% of leukaemic cells.
    - 72% of 577 cases showed no bulk-detectable whole-chromosome subclonality.
    - Source: [Woodward 2023](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10039905/fullTextXML)
- **CLL**
  - Serial scATAC showed arm-level losses (del 4p, 11q, 17p, 8p, 9q, 14q) gained or lost across therapy and Richter transformation. Source: [Penter 2021](https://escholarship.org/content/qt0bf6t8v2/qt0bf6t8v2.pdf)

### Inferences
- For KARST, myeloma is the best heme disease: many patients carry several whole-chromosome or arm events (odd-chromosome trisomies, 1q gain, 13 / 16q / 1p / 17p loss), with documented subclonal shifts under therapy.
- Complex-karyotype or TP53 AML is rich but rare (about 10% of AML), and single-cell copy-number data for it are tiny (Leppä).
- High-hyperdiploid ALL has many whole-chromosome gains but little within-patient diversity. A karyotype landscape would be near-degenerate (one dominant karyotype plus a few one-chromosome neighbours), and post-treatment time points hold few cells.
- Normal-karyotype AML, CML chronic phase, ETV6-RUNX1/KMT2A-r ALL and T-ALL would give landscapes with almost all mass on the diploid karyotype. This is consistent with the cited AML figures; for the other diseases it is UNVERIFIED.

### Gaps
- No primary source was obtained for:
  - the complex-karyotype frequency in CLL or MDS (the MDS IPSS-R paper, Schanz 2012 JCO, was found, but the complex-karyotype rate was not in its abstract);
  - CML additional chromosomal abnormalities at blast crisis (+8, i(17q), +Ph, +19);
  - the near-diploid status of ETV6-RUNX1, KMT2A-r and T-ALL.
- The typical myeloma odd-chromosome set (3, 5, 7, 9, 11, 15, 19, 21) and a 40–57% hyperdiploidy prevalence came only from search snippets: UNVERIFIED.
