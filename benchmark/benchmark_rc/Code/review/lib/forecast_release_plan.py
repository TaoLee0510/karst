"""Build a disjoint production roster from a completed forecast timing phase."""

import argparse
import csv
import math
from pathlib import Path


PHASES = {
    "later": {"U0 late forecasts", "U0 no later record"},
    "early_between": {"U0 early forecasts and between"},
    "early_ends": {"U0 early forecasts"},
    "early_all": {"U0 early forecasts"},
    "u1": {"U1 forecasts", "U1 forecasts and between"},
}


def read_tsv(path):
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))


def write_tsv(path, rows):
    with path.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, rows[0], delimiter="\t", lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def phase_of(file):
    name = Path(file).stem.split("__")
    if name[1] == "U1":
        return "u1"
    if name[1] != "U0":
        raise ValueError(f"Unexpected forecast design: {file}")
    design = name[-1]
    if design.startswith("O-"):
        return "later"
    if design == "P-w2_ends":
        return "early_ends"
    return "early_between" if design in {"P-w4_ends", "P-w8_ends"} else "early_all"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("simulator", choices=("karst", "alfak"))
    parser.add_argument("phase", choices=PHASES)
    args = parser.parse_args()
    tasks = Path("tasks/sim_scoring")
    timing = Path("work/timing_sim_score")
    name = f"{args.simulator}_forecasts"
    full = read_tsv(tasks / f"{name}.tsv")
    part = {i for i, row in enumerate(full) if phase_of(row["file"]) == args.phase}
    pilots = [row for row in read_tsv(timing / f"{name}_workload_v2.tsv")
              if row["workload"] in PHASES[args.phase] and int(row["index"]) in part]
    indices = {int(row["index"]) for row in pilots}
    if (not indices or len(indices) != len(pilots) or not indices < part
            or not math.isclose(sum(float(row["represented"]) for row in pilots), len(part))):
        raise ValueError("Phase timing coverage does not match the production roster")

    seconds = {}
    for path in sorted(timing.glob(f"{name}-*.tsv")):
        for row in read_tsv(path):
            index = int(row["index"])
            if index not in indices:
                continue
            value = float(row["seconds"])
            if index in seconds or row["status"] != "0" or not math.isfinite(value) or value <= 0:
                raise ValueError(f"Invalid or duplicated timing for row {index} in {path}")
            seconds[index] = value
    if set(seconds) != indices:
        raise ValueError(f"Waiting for timing rows: {sorted(indices - set(seconds))}")

    # Account only for work remaining after these exact pilot rows are reused.
    estimate = sum((float(row["represented"]) - 1) * seconds[int(row["index"])]
                   for row in pilots) / 3600
    write_tsv(timing / f"{name}_{args.phase}_reuse_plan.tsv", pilots)
    release = [full[i] for i in sorted(part - indices)]
    write_tsv(tasks / f"{name}_{args.phase}_release.tsv", release)
    print(f"{args.simulator}\t{args.phase}\t{len(part)}\t{len(pilots)}\t{len(release)}"
          f"\t{estimate:.3f}\t{max(seconds.values()):.2f}")


if __name__ == "__main__":
    main()
