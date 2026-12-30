#!/usr/bin/env python3
"""register_refs.py -- writes config/refs.tsv: every file outside this folder that the study reads as code or as a design table, with its sha256 and use.
Run on the Mac when the list below changes. boot.R refuses a file of the old study that is not listed or whose hash differs. Reads the files as bytes only."""
import hashlib, os, sys
code = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
dev = os.path.dirname(code); root = os.path.dirname(dev); old = os.path.join(dev, "karst_next_20261205_1433")
refs = [("OLD", p, u) for p, u in [
    ("R/kn_boot_guard.R", "guard"), ("R/kn_guard.R", "guard"), ("R/kn_split_guard.R", "guard"), ("isolation/SEALED.tsv", "guard"),
    ("R/kn_tables_lib.R", "census: 75 conditions, designs, record days"), ("R/kn_tables_v4.R", "census: allocation of version 4"),
    ("R/kn_l2d_cpl_tables_Ver2.R", "census: coupled conditions"), ("R/kn_l2d_cpl_landscape.R", "generator: coupled landscapes"),
    ("R/kn_population_task.R", "generator: populations"), ("R/kn_dataset_task.R", "generator: data sets"),
    ("R/kn_l2d_cpl_population_task_Ver2.R", "generator: coupled populations"), ("R/kn_l2d_cpl_dataset_task_Ver2.R", "generator: coupled data sets"),
    ("landscape/code/sim/sim_api.R", "generator"), ("landscape/code/sim/landscape/landscape.R", "generator: components"), ("landscape/code/sim/landscape/kn_landscape.R", "generator: gating and drivers"),
    ("R/kn_run2_lib.R", "seeds and records of the old runs"), ("R/kn_run2_truth_lib.R", "truth, scoring nodes"),
    ("R/kn_e2_lib.R", "adapters: settings, R_d, support"), ("R/kn_e2_fit.R", "adapters: karst, alfak-dev, alfak-main fits"), ("R/kn_e2_forecast.R", "adapters: engine and references"),
    ("R/kn_measures.R", "scoring: edges, signs, large steps"), ("R/kn_forecast_measures.R", "scoring: log score, run check"), ("R/kn_l2d_m1_score_Ver3.R", "scoring: rate transform of line L2d"),
    ("R/kn_ua_fit.R", "adapter: repaired map (R2)"), ("R/kn_ua_s2a_lib.R", "adapter: constants of the repaired map"), ("R/kn_ua_s1_io.R", "adapter: input and output of line UA"),
    ("R/kn_ua_m2_run_Ver4.R", "adapter: comparator UAC"), ("R/kn_ua_2a2_fit.R", "inventory: routing of the 1,014 fits"), ("R/kn_ua_2a2_lib.R", "inventory: refit files"),
    ("R/kn_ua_2a2_score_Ver2.R", "scoring: movement check of line UA"), ("R/kn_ua_s2a_units_Ver2.R", "scoring: error at frequent karyotypes"), ("src/kn_ua_det.cpp", "engine: deterministic kernel"),
    ("design/tables/conditions.tsv", "census: stored condition table"), ("design/tables/observation_designs.tsv", "census: the 11 designs"),
    ("design/tables/populations.tsv", "census: development populations (split guard)"), ("design/tables/datasets.tsv", "census: development data sets (split guard)"),
    ("design/tables/landscapes.tsv", "census: development landscapes (split guard)"), ("design/tables/ua_split_bases.tsv", "census: halves of line UA"), ("design/tables/ua_pilot_360.tsv", "census: the 338 pilot data sets"),
    ("results_local/ua/s0/inventory/ua_inventory_datasets.tsv", "census: data sets of line UA"),
    ("R/kn_l2d_m1_tables_Ver2.R", "census: rates per chromosome"), ("R/kn_trj_lib.R", "census: landscape types of line TRJ"), ("R/kn_e2_plugins.R", "adapters: plug-ins of the forecast engine")]]
refs += [("ROOT", p, u) for p, u in [
    ("benchmark/sparse_two_timepoint/landscape.R", "census: earlier sparse round"), ("benchmark/sparse_two_timepoint/config.R", "census: earlier sparse round"),
    ("dev/R/families.R", "census: non-GRF families D1"), ("dev/phase0/d1_families.R", "census: non-GRF families D1"),
    ("dev/driver_landscape_20261204_1610/PLAN_Ver2.md", "census: driver study"), ("dev/driver_landscape_20261204_1610/R/dl_design.R", "census: arms of the driver study"),
    ("dev/R/r10_wgd.R", "census: genome doubling"), ("benchmark/paper/R/abm.R", "census: simulations of the ALFA-K paper"), ("benchmark/paper/R/config.R", "census: designs of the ALFA-K paper"),
    ("benchmark/benchmark_rc/Code/expansion/design/10_conditions.R", "census: expansion round"), ("benchmark/benchmark_rc/Code/review/sim/design/10_design.R", "census: simulation sets U0 to U4"),
    ("benchmark/benchmark_rc/Code/review/sim/design/11_design_low_rate.R", "census: low rates"),
    ("validation/sparse_joint/short_interval/setup.R", "census: short intervals"), ("validation/sparse_joint/lattice_residual/setup.R", "census: rugged landscapes"),
    ("validation/sparse_joint/multi_timepoint/setup.R", "census: series"), ("validation/sparse_joint/patient_regrowth/setup.R", "census: regrowth"), ("validation/sparse_joint/cloud_level/setup.R", "census: diverse populations"), ("dev/beyond_prior_20261205_0433/PLAN.md", "census: aliases"),
    ("dev/PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1.md", "the plan"), ("dev/PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1_AMENDMENT_1.md", "amendment 1")]]
# Files that exist on RED only, below OLD there: the hashes were taken on RED on 2026-12-29; those of the coupled simulator agree with its own list SOURCES_PATCHED.tsv.
red = [("lib_l2d_cpl_code/sim/sim_api.R", "97adc831da15caf79db0cc4fa0e2566e8403eb2c5587ecb98067a97b7bd79f19", "generator: coupled landscapes, patched code"),
       ("lib_l2d_cpl_code/sim/landscape/landscape.R", "3a93ffa0f5789195397cc6c33dc8ed8ee790e35e0f43ebffde9ae12a5fed34ef", "generator: coupled landscapes, patched code"),
       ("lib_l2d_cpl_code/sim/landscape/kn_landscape.R", "0870c100cfc65649621e7c5f214087ead240db9373d4731305258b0ab45edace", "generator: coupled landscapes, patched code")]
out = ["root\tpath\tsha256\tuse"]
for r, p, u in refs:
    f = os.path.join(old if r == "OLD" else root, p)
    if not os.path.isfile(f): sys.exit("missing: " + f)
    out.append("\t".join([r, p, hashlib.sha256(open(f, "rb").read()).hexdigest(), u]))
out += ["\t".join(["OLD", p, h, u]) for p, h, u in red]
open(os.path.join(code, "config", "refs.tsv"), "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(refs) + len(red), "references registered")
