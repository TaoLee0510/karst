#!/usr/bin/env python3
"""Package compact, institute-internal review results and verify each member."""

# benchmark_rc: this builder assembles Ver8 from the archived Ver7 sources,
# i.e. results that benchmark_rc discards. It must not run here; Ver9 is
# built from benchmark_rc results only (Code/report).
import sys as _sys
_sys.exit("wp7_report is not used in benchmark_rc: Ver9 is built by Code/report from benchmark_rc results")

import argparse
import csv
import gzip
import io
import tarfile
from hashlib import file_digest, sha256
from pathlib import Path

from build import sha

ROUND = Path(__file__).resolve().parents[1]
NAME = "review_2026_12_tables_v1.tar.gz"
MANIFEST = "MANIFEST.tsv"
CALLING_ERROR = (
    "tables/wp4/calling_error_summary.md",
    "tables/wp4/calling_error_profile_differences.tsv",
    "tables/wp4/calling_error_mismatch_coverage.tsv",
    "scores/wp4/calling_error/profiles_abm_karst.tsv",
    "scores/wp4/calling_error/profiles_abm_alfak.tsv",
)
REQUIRED = (
    "DECISIONS.md", "env/builds.tsv", "archive/Ver8/panel_ledger.tsv",
    "ledger/outputs_outside_git.tsv", "ledger/slurm_accounting.tsv",
    "tables/wp1/inclusion_summary.tsv", "tables/wp1/zero_rate_u3_summary.tsv", "tables/wp2/evidence_matrix.tsv",
    "tables/wp3/pilot/forecast_summary.tsv", "tables/wp4/u1_design_effects.tsv",
    "tables/wp4/u2_family_summary.tsv", "tables/wp4/sealed_U2.tsv",
    "tables/wp4/u3_rate_sensitivity.tsv", "tables/wp4/u3_pattern_pairs.tsv",
    "tables/wp4/closest_design_recovery.tsv",
    "tables/wp4/alfak_main_matrix_failures_karst_U0_U2.tsv",
    "tables/wp4/simulation_retrospective_summary.tsv", "tables/wp4/simulation_forecast_summary.tsv",
    "tables/wp4/simulation_forecast_plot_data.tsv",
    "tables/wp5/rate_sensitivity.tsv", "tables/wp5/rate_sensitivity_low_inputs.tsv",
    "scores/wp5/salehi_rate_grid/analysis/fig2c_paired.tsv",
    "scores/wp5/salehi_rate_grid/analysis/fig2c_rule.tsv",
    "scores/wp5/salehi_rate_grid/analysis/fig2d_rule.tsv",
    "scores/wp5/salehi_rate_grid/analysis/fig2d_noise_rho.tsv",
    "scores/wp5/salehi_rate_grid/analysis/fig2d_noise_differences.tsv",
    "scores/wp5/salehi_rate_grid/analysis/failures.tsv",
    "scores/wp5/low_sim_summary/low_core.tsv", "scores/wp5/low_sim_summary/paper_accuracy.tsv",
    "scores/wp5/low_sim_summary/paper_fig2d.tsv", "scores/wp5/low_sim_summary/paper_w1_ratio.tsv",
    "scores/wp5/low_sim_summary/paper_forecast_status.tsv",
    "tables/wp6/contrast_summary.tsv", "tables/wp7/legacy_label_copies.tsv",
)
COMPACT = (
    "ledger/*summary.md", "ledger/*notes.md", "tables/wp1/*summary.tsv", "tables/wp1/*notes.md",
    "tables/wp1/worked_example/*.tsv", "tables/wp1/salehi_worked_example*.tsv",
    "tables/wp2/*.tsv", "tables/wp2/*.md",
    "tables/wp3/curtis_inventory.md", "tables/wp3/trajectories.tsv", "tables/wp3/pilot/*summary.tsv",
    "tables/wp3/pilot/calling_sensitivity_landscape.tsv", "tables/wp3/pilot/r2_t2_well_noise.tsv",
    "tables/wp4/mismatch_*.tsv", "tables/wp4/closest_designs_*.tsv", "tables/wp4/profiles_compare_*.tsv",
    "tables/wp4/u1_dynamics.tsv", "tables/wp4/u0_simulator_bridge.tsv", "tables/wp4/sim_window_designs.tsv",
    "tables/wp4/simulation_forecast_availability.tsv", "tables/wp4/simulation_forecast_u1_dynamics.tsv",
    "tables/wp4/simulation_u0_between_*.tsv",
    "tables/wp4/forecast_timing/*.tsv",
    "tables/wp5/*.tsv", "tables/wp5/*.md", "tables/wp6/*summary.tsv", "tables/wp6/draw_covariance_gate.tsv",
    "tables/wp6/contrast_plot_data.tsv",
    "scores/wp5/forecast_rate_low/q3_low.tsv", "scores/wp5/forecast_rate_low/salehi_summary_low.tsv",
    "scores/wp5/own_rate_low/landscape_summary.tsv", "scores/wp5/own_rate_low/completeness.tsv",
    "scores/wp5/salehi_rate_grid/analysis/*.tsv",
    "scores/wp5/low_sim_summary/*.tsv",
)


def main(version=1):
    required = REQUIRED if version == 1 else (*REQUIRED, *CALLING_ERROR)
    files = {ROUND / name for name in required}
    missing = sorted(str(f.relative_to(ROUND)) for f in files if not f.is_file())
    if missing:
        raise FileNotFoundError(f"required review outputs are missing: {', '.join(missing)}")
    for pattern in COMPACT:
        files.update(f for f in ROUND.glob(pattern) if f.is_file())
    files = sorted(files)
    if any(f.suffix not in {".md", ".tsv"} for f in files):
        raise ValueError("compact archive expects text source and summary tables")
    index = [(str(p.relative_to(ROUND)), p.stat().st_size, sha(p)) for p in files]
    inventory = io.StringIO(newline="")
    writer = csv.writer(inventory, delimiter="\t", lineterminator="\n")
    writer.writerow(("path", "bytes", "sha256", "local"))
    writer.writerows((*item, "yes") for item in index)
    inventory_bytes = inventory.getvalue().encode("utf-8")
    archive_index = [*index, (MANIFEST, len(inventory_bytes), sha256(inventory_bytes).hexdigest())]
    name = NAME if version == 1 else "review_2026_12_tables_v2.tar.gz"
    out = ROUND / "archive" / name
    manifest = out.with_name(name + ".manifest.tsv")
    checksum = out.with_name(name + ".sha256")
    inventory_path = ROUND / (MANIFEST if version == 1 else "MANIFEST_v2.tsv")
    if any(path.exists() for path in (out, manifest, checksum, inventory_path)):
        raise FileExistsError(f"version {version} already exists")
    with out.open("xb") as stream, gzip.GzipFile(fileobj=stream, mode="wb", filename="", mtime=0) as zipped:
        with tarfile.open(fileobj=zipped, mode="w") as tar:
            for p, (name, _, _) in zip(files, index, strict=True):
                info = tar.gettarinfo(str(p), arcname=name)
                info.uid = info.gid = info.mtime = 0
                info.uname = info.gname = ""
                with p.open("rb") as data:
                    tar.addfile(info, data)
            info = tarfile.TarInfo(MANIFEST)
            info.size = len(inventory_bytes)
            tar.addfile(info, io.BytesIO(inventory_bytes))
    with tarfile.open(out) as tar:
        for member, (name, expected_size, digest) in zip(tar.getmembers(), archive_index, strict=True):
            assert member.name == name and member.size == expected_size and member.isfile()
            with tar.extractfile(member) as stream:
                if file_digest(stream, "sha256").hexdigest() != digest:
                    raise ValueError(f"archive verification failed for {name}")
    with manifest.open("x", newline="") as stream:
        writer = csv.writer(stream, delimiter="\t")
        writer.writerow(("file", "bytes", "sha256"))
        writer.writerows(archive_index)
    checksum.write_text(f"{sha(out)}  {out.name}\n")
    with inventory_path.open("xb") as stream:
        stream.write(inventory_bytes)
    print(f"Verified {len(archive_index)} compact files in {out}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", type=int, choices=(1, 2), default=1)
    main(parser.parse_args().version)
