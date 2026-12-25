T1='("single-cell"[tiab] OR "single cell"[tiab] OR "single-nucleus"[tiab] OR "single nucleus"[tiab] OR scDNA*[tiab] OR scWGS[tiab] OR "direct library preparation"[tiab] OR DLP[tiab] OR "acoustic cell tagmentation"[tiab] OR scKaryo*[tiab] OR "Strand-seq"[tiab] OR "SCI-seq"[tiab] OR "s3-WGS"[tiab]) AND ("copy number"[tiab] OR "copy-number"[tiab] OR CNV*[tiab] OR CNA*[tiab] OR aneuploid*[tiab] OR karyotyp*[tiab] OR "whole-genome sequencing"[tiab] OR "whole genome sequencing"[tiab])'
T2='("single-cell RNA"[tiab] OR "single cell RNA"[tiab] OR scRNA*[tiab] OR snRNA*[tiab] OR multiome[tiab] OR scATAC*[tiab]) AND ("copy number"[tiab] OR "copy-number"[tiab] OR inferCNV[tiab] OR CopyKAT[tiab] OR Numbat[tiab] OR SCEVAN[tiab] OR aneuploid*[tiab] OR subclon*[tiab])'
T3='("M-FISH"[tiab] OR "multicolor FISH"[tiab] OR "multicolour FISH"[tiab] OR "multiplex FISH"[tiab] OR "multiplex interphase FISH"[tiab] OR "spectral karyotyp*"[tiab] OR "G-banding"[tiab]) AND (karyotyp*[tiab] OR aneuploid*[tiab] OR "chromosomal instability"[tiab])'
TIME='(longitudinal[tiab] OR serial[tiab] OR "time series"[tiab] OR "time-series"[tiab] OR "time course"[tiab] OR "time point*"[tiab] OR timepoint*[tiab] OR passag*[tiab] OR "long-term culture"[tiab] OR "experimental evolution"[tiab] OR "in vitro evolution"[tiab] OR "clonal outgrowth"[tiab] OR "pre-treatment"[tiab] OR "post-treatment"[tiab] OR "before and after"[tiab] OR neoadjuvant[tiab] OR relapse*[tiab] OR recurren*[tiab] OR "drug holiday"[tiab] OR resistan*[tiab])'
S='(xenograft*[tiab] OR PDX[tiab] OR PDXs[tiab])'
F='(cancer OR tumor OR tumour OR neoplas* OR carcinoma OR leukemi* OR lymphoma OR myeloma OR "chromosomal instability") NOT review[pt] NOT comment[pt]'
import sys
def q(T,start): return f'({T}) AND {TIME} AND {S} AND {F} AND ("{start}"[dp] : "3000"[dp])'
Q={'pm_T1':q(T1,'2010/01/01'),'pm_T2':q(T2,'2010/01/01'),'pm_T3':q(T3,'1996/01/01')}
import json; json.dump(Q,open('queries.json','w'),indent=1)
