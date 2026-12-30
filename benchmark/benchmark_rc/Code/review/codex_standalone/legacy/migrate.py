#!/usr/bin/env python3
"""Install or verify links to the frozen predecessor artifacts."""

import argparse
import csv
import hashlib
import io
import os
from collections import defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
STAGING = "review_2026_12_provenance_2026-12-02"
BUNDLE = ROOT.parent / STAGING
CODE_DIRS = ("config", "env", "engines/ABM-alfak", "engines/ABM-Karst", "landscapes",
             "methods", "common", "legacy", "hpc", "steps")
MAC_LINKS = {"10_missegregation": ("tables/wp5/rate_sensitivity.tsv",)}

# Paths are relative to the round. RED-only links may reference full-size results.
STEPS = {
    "00_provenance": (
        "Trace the predecessor inventory and the displayed panels to their sources.",
        "RED inventory job 22754665 and the Ver8 panel ledger",
        ("archive/Ver8/panel_ledger.tsv",), ("../" + STAGING,),
    ),
    "01_real_data": (
        "Identify the available real-data inputs and passage series.",
        "wp2_realdata/10_inputs.R",
        ("scores/wp2/inputs.tsv", "tables/wp2/units.tsv"), (),
    ),
    "02_landscape_truth": (
        "Recover the original landscape instances and design tables.",
        "sim/design/10_design.R and sim/design/11_design_low_rate.R",
        ("data/sim/design",), (),
    ),
    "03_population_simulation": (
        "Reuse the frozen population trajectories from the two simulators.",
        "sim/20_trajectory.R",
        (), ("data/sim/abm_alfak/truth", "data/sim/abm_karst/truth"),
    ),
    "04_observation": (
        "Recover the historical observation designs and counted datasets.",
        "sim/30_datasets.R",
        ("data/sim/design/datasets.tsv", "data/sim/design/designs.tsv"),
        ("data/sim/abm_alfak/datasets", "data/sim/abm_karst/datasets"),
    ),
    "05_fits": (
        "Find the frozen fit records and native fitted objects.",
        "lib/fit_task.R, wp2_realdata/12_fit_task.R, and wp3_curtis/31_pilot_fit.R",
        (), ("fits",),
    ),
    "06_forecasts": (
        "Recover the recorded forecast outputs and their forecast origins.",
        "lib/forecast_sim_task.R and wp2_realdata/15_forecast_score.R",
        ("scores/wp2/descendants.tsv",),
        ("scores/sim/forecasts", "scores/sim/forecasts_u0_between",
         "scores/sim/forecasts_u0_early_ends", "scores/sim/forecasts_u0_later"),
    ),
    "07_benchmark": (
        "Reuse historical landscape score records and fit-inclusion checks.",
        "lib/score_task.R, lib/collect_scores.R, and the wp1_ledger producers",
        ("tables/wp1",), ("scores/sim/landscapes",),
    ),
    "08_real_validation": (
        "Replay the historical real-data evidence and Curtis pilot summaries.",
        "wp2_realdata/20_collect.R, wp2_realdata/30_evidence.R, and wp3_curtis/33_pilot_collect.R",
        ("tables/wp2",), ("tables/wp3/pilot", "scores/wp3/pilot"),
    ),
    "09_simulation_robustness": (
        "Trace the simulator robustness summaries and calling-error sensitivity.",
        "wp4_robustness/20_profiles_compare.R and wp4_robustness/22_calling_error_summary.R",
        ("tables/wp4", "figures/wp4"), ("scores/wp4",),
    ),
    "10_missegregation": (
        "Reuse the frozen fixed-rate sensitivity results.",
        "The wp5_rate producers",
        (), ("scores/wp5",),
    ),
    "11_contrast_uncertainty": (
        "Reuse historical contrast counts and uncertainty summaries.",
        "wp6_uncertainty/20_contrast_task.R and wp6_uncertainty/30_collect.R",
        ("tables/wp6",), ("scores/wp6/rows",),
    ),
    "12_report": (
        "Replay the delivered Ver8 report and compact evidence archive.",
        "wp7_report/build.py and wp7_report/archive_results.py",
        ("archive/Ver8/karst_comparison_Ver8.html", "archive/Ver8/karst_comparison_Ver8.html.sha256",
         "archive/review_2026_12_tables_v2.tar.gz", "archive/review_2026_12_tables_v2.tar.gz.sha256"), (),
    ),
}


def ensure_directory(path):
    if path.is_symlink():
        raise ValueError("Layout directory is a symlink: {}".format(path))
    path.mkdir(exist_ok=True, parents=True)


def ensure_text(path, content, verify):
    if path.is_symlink():
        raise ValueError("Unexpected symlink: {}".format(path))
    if path.exists() or verify:
        if path.read_text(encoding="utf-8") != content:
            raise ValueError("Existing file differs: {}".format(path))
    else:
        with path.open("x", encoding="utf-8", newline="") as stream:
            stream.write(content)


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(block)
    return checksum.hexdigest()


def frozen_metadata(sources):
    """Read the RED metadata snapshot without re-opening archived artifacts."""
    metadata = defaultdict(lambda: [0, 0, ""])
    with (BUNDLE / "file_inventory.tsv").open(encoding="utf-8", newline="") as stream:
        for row in csv.DictReader(stream, delimiter="\t"):
            if row["type"] != "file":
                continue
            path = row["path"]
            if path in sources:
                metadata[path][2] = row["sha256"]
            while path:
                if path in sources:
                    metadata[path][0] += int(row["size_bytes"])
                    metadata[path][1] += 1
                path = path.rpartition("/")[0]
    return metadata


def link_records(step, sources, producers, metadata, verify):
    directory = ROOT / "Results" / step / "historical"
    rows = []
    for source in sources:
        target = ROOT / source
        if not target.exists():
            raise FileNotFoundError(target)
        # Keep the source path beneath historical to avoid collisions between producers.
        alias = directory / ("predecessor" if source == "../" + STAGING else source)
        relative_target = os.path.relpath(str(target), str(alias.parent))
        if not verify:
            ensure_directory(alias.parent)
        if alias.is_symlink():
            if os.readlink(str(alias)) != relative_target or not alias.exists():
                raise ValueError("Incorrect historical link: {}".format(alias))
        elif alias.exists() or verify:
            raise ValueError("Expected a historical symlink: {}".format(alias))
        else:
            alias.symlink_to(relative_target, target_is_directory=target.is_dir())

        size, files, sha256 = metadata.get(source, ("", "", "")) if metadata else ("", "", "")
        if target.is_file():
            size, files = target.stat().st_size, 1
            if not sha256:
                sha256 = digest(target)
        inventory_prefix = source if metadata is not None and source in metadata else ""
        rows.append((str(alias.relative_to(ROOT)), source, "directory" if target.is_dir() else "file",
                     size, files, sha256, inventory_prefix, producers))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site", choices=("mac", "red"), required=True)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    red = args.site == "red"
    if red != BUNDLE.is_dir():
        parser.error("The requested site must match availability of the private RED inventory")

    sources = {source for _, _, shared, remote in STEPS.values()
               for source in shared + (remote if red else ())}
    metadata = frozen_metadata(sources) if red else None
    directories = [ROOT / "Code", ROOT / "Results"]
    directories.extend(ROOT / "Code" / name for name in CODE_DIRS)
    directories.extend(ROOT / "Code" / "steps" / step for step in STEPS)
    if red:
        directories.extend(ROOT / "Data" / name for name in ("reference", "software", "manifests"))
    for directory in directories:
        if args.verify:
            if not directory.is_dir() or directory.is_symlink():
                raise ValueError("Missing layout directory: {}".format(directory))
        else:
            ensure_directory(directory)

    total_links = 0
    for step, (purpose, producers, shared, remote) in STEPS.items():
        result = ROOT / "Results" / step
        if not args.verify:
            ensure_directory(result)
        active_sources = shared + (remote if red else MAC_LINKS.get(step, ()))
        rows = link_records(step, active_sources, producers, metadata, args.verify)
        total_links += len(rows)
        manifest = io.StringIO(newline="")
        writer = csv.writer(manifest, delimiter="\t", lineterminator="\n")
        writer.writerow(("link", "source", "type", "regular_file_bytes", "regular_files", "sha256",
                         "red_inventory_prefix", "producer_reference"))
        writer.writerows(rows)
        ensure_text(result / "historical_links.tsv", manifest.getvalue(), args.verify)
        ensure_text(result / "README.md", (
            "# {}\n\n{}\n\nHistorical producers: {}.\n\n"
            "Read historical inputs through the paths in `historical_links.tsv`. "
            "The project procedure lives in `Code/README.md`. "
            "Write any newly generated artifacts to a separate output directory.\n"
        ).format(step.split("_", 1)[1].replace("_", " ").capitalize(), purpose, producers), args.verify)
    print("{} steps and {} historical links {} on {}".format(
        len(STEPS), total_links, "verified" if args.verify else "installed", args.site))


if __name__ == "__main__":
    main()
