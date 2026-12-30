#!/usr/bin/env python3
"""make_census_sources.py -- writes config/census_sources.tsv: every folder of this repository that holds a study, round or benchmark, and what the landscape
register does with it. Written by hand, checked by R/census.R against the folders that exist (a folder without a row is an error) and against the register of
sealed real-data roots. A folder that is sealed as a whole is listed by name only (use = name_only), but for the ten code files Tao allowed on 2026-12-29. Columns: path, source_id, holds, use, reason.
use: own = its landscapes are rows of conditions.tsv; view = it only reuses landscapes of the source named in `reason`; none = no simulated landscape; name_only = sealed, not opened; out = has some, not used, with the reason."""
import os
code = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = [l.split("|") for l in """
benchmark/sparse_two_timepoint|STT|own benchmark: sine-wave landscapes, 14 scenarios|own|
benchmark/paper|PAPER|code for the simulations of the ALFA-K paper (passaging, five rates)|own|
benchmark/benchmark_rc|RC|simulation sets U0 to U4, expansion families, low rates; copies of older code; its results are sealed|own|
benchmark/rc_1.1.4|RC114|repeat of the own and paper rounds|view|STT, PAPER
benchmark/review_2026_12|REV|not opened by this study|name_only|sealed as a whole: listed by name only
benchmark/kester|KESTER|real data|none|real data
benchmark/results|OLDRES|not opened by this study|name_only|sealed as a whole: listed by name only
benchmark/process_karyotype|PROCESS|spatial tumour simulations with ProCESS|out|a project of its own by Tao's decision of 2026-12-01; its fitness is not a map from karyotype to rate that this study can score
validation/sparse_joint/beta_choice|V-BETA|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/cloud_level|V-CLOUD|diverse populations: higher rate, wavelength 2.4, calling errors|own|
validation/sparse_joint/convergence|V-CONV|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/dispersion_gate|V-GATE|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/fig4d_check|V-FIG4D|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/history_choice|V-HIST|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/lattice_residual|V-LATTICE|rugged landscapes, paper-sized populations|own|
validation/sparse_joint/model_m|V-MODELM|not opened by this study|name_only|sealed as a whole: listed by name only
validation/sparse_joint/multi_timepoint|V-MULTI|series with passaging bottlenecks|own|
validation/sparse_joint/patient_regrowth|V-REGROWTH|regrowth from few cells, on landscapes of the own benchmark|own|
validation/sparse_joint/salehi_horizon|V-SALEHI|real data|none|real data
validation/sparse_joint/series_methods|V-SERIES|sets e1 passage, e2 replacement, e3 neutral, e4 rate mismatch (names from plan 2.1)|name_only|sealed as a whole: listed by name only
validation/sparse_joint/short_interval|V-SHORT|short intervals, young and old populations|own|
validation/sparse_joint/unobserved_bias|V-UNOBS|not opened by this study|name_only|sealed as a whole: listed by name only
dev/R|DEVLIB|constructors of the rough Mount Fuji, lattice NK and genome-doubling simulations|own|
dev/abm|DEVABM|not opened by this study|name_only|sealed as a whole: listed by name only
dev/hpc|DEVHPC|not opened by this study|name_only|sealed as a whole: listed by name only
dev/patches|DEVPATCH|package patches|none|no landscape
dev/ownround|DEVOWN|not opened by this study|name_only|sealed as a whole: listed by name only
dev/phase0|DEV0|runner of the rough Mount Fuji and lattice NK sets|view|DEVLIB
dev/phase1|DEV1|not opened by this study|name_only|sealed as a whole: listed by name only
dev/phase2|DEV2|not opened by this study|name_only|sealed as a whole: listed by name only
dev/phase3|DEV3|not opened by this study|name_only|sealed as a whole: listed by name only
dev/improve|DEVIMP|not opened by this study|name_only|sealed as a whole: listed by name only
dev/realdata|NOISE|not opened by this study; by its name real data and simulations aligned to them|name_only|real data may be used for the final test only (Tao, 2026-12-05)
dev/realdata_provenance_20261205|RDPROV|list of real-data uses|none|real data
dev/results|DEVRES|outputs of the dev studies|view|STT, PAPER, DEVLIB, V-SERIES, NOISE
dev/kester_sampling|DEVKES|real data|none|real data
dev/literature_sources_20261121|DEVLIT|not opened by this study|name_only|sealed as a whole: listed by name only
dev/p1_p2_20261121_2328|DEVP12|not opened by this study|name_only|sealed as a whole: listed by name only
dev/two_timepoint_reliability_20261122_152133|DEVTTR|not opened by this study|name_only|sealed as a whole: listed by name only
dev/forecast_diag_20261123_101435|DEVFD|not opened by this study|name_only|sealed as a whole: listed by name only
dev/p1_fixed_propagation_20261123_143418|DEVPROP|not opened by this study|name_only|sealed as a whole: listed by name only
dev/multimode_20261204_1520|DEVMM|refits|view|STT, PAPER
dev/nlminb_failed_20261205|DEVNF|not opened by this study|name_only|sealed as a whole: listed by name only
dev/nlminb_fix_20261205|DEVNX|not opened by this study|name_only|sealed as a whole: listed by name only
dev/driver_landscape_20261204_1610|DL|one or three driver chromosomes on sine-wave landscapes, two timings|own|
dev/beyond_prior_20261205_0433|BP|reuses the driver study, the own benchmark and the paper simulations|view|DL, STT, PAPER
dev/karst_next_20261205_1433|KN|the 75 conditions, the 11 coupled settings, rates per chromosome|own|
dev/karst_sparse_accuracy_20261229_v1.3.1_code|THIS|this study|none|this study
dev/karst_sparse_accuracy_20261229_v1.3.1_results|THISRES|this study|none|this study
patch|PATCH|not opened by this study|name_only|sealed as a whole: listed by name only
""".strip().split("\n")]
assert all(len(r) == 5 for r in R) and len({r[1] for r in R}) == len(R)
with open(os.path.join(code, "config", "census_sources.tsv"), "w", encoding="utf-8") as f:
    f.write("path\tsource_id\tholds\tuse\treason\n" + "".join("\t".join(x if x else "NA" for x in r) + "\n" for r in R))
print(len(R), "sources")
