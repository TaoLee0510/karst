"""Derive the analysis-only ABM input loader from alfakR dev2 f93b2d2.

    python3 -I prepare_abm_source.py /path/to/alfakR_checkout abm_input_lookup.cpp

Reads src/abm_core.cpp at commit f93b2d2 of an alfakR git checkout and makes
three exact replacements (each must occur once):

1. Constant-time map loading (the original analysis change): the fitness map
   entry is read by its position i instead of a search of the whole list by
   name, which is slow for maps of 1e5-1e6 karyotypes. k_str is
   names(fitness_map_r)[i]; prepare.R and simulate.R reject duplicate keys,
   so both give the same value.
2. and 3. benchmark_rc: no std::random_device and no "seed = -1" default (the
   static check Code/common/check_rng.R fails on both). The default seed
   becomes NA_INTEGER and a negative or missing seed stops the call; a given
   seed seeds std::mt19937 exactly as before. The chain always passes seeds
   1-5, so simulations are unchanged (simulate.R replays the stock package's
   archived forecasts day by day, verify_stock.R compares with the stock
   simulator).

The simulation, random-number generation, map insertion order and population
updates are otherwise the original source. The script prints the sha256 of
the original and of the derived file; build.R holds the derived file's value
(LOADER_SHA256) and refuses a file whose sha256 differs.
"""
import hashlib
import pathlib
import subprocess
import sys

COMMIT = "f93b2d2"
REPLACEMENTS = [
    ("Rcpp::as<double>(fitness_map_r[k_str])", "Rcpp::as<double>(fitness_map_r[i])"),
    ("    int         seed                        = -1,\n",
     "    int         seed                        = NA_INTEGER,\n"),
    ("  if (seed == -1) {\n    std::random_device rd;\n    rng_engine.seed(rd());\n  } else {\n"
     "    rng_engine.seed(static_cast<unsigned int>(seed));\n  }\n",
     "  // benchmark_rc: a seed must be given (no seed from the hardware entropy source).\n"
     "  if (seed == NA_INTEGER || seed < 0) {\n"
     "    Rcpp::stop(\"`seed` must be a non-negative integer.\");\n  }\n"
     "  rng_engine.seed(static_cast<unsigned int>(seed));\n"),
]


def main():
    checkout, destination = sys.argv[1:]
    source = subprocess.check_output(["git", "-C", checkout, "show", COMMIT + ":src/abm_core.cpp"], text=True)
    derived = source
    for old, new in REPLACEMENTS:
        assert derived.count(old) == 1, old
        derived = derived.replace(old, new)
    assert "random_device" not in derived
    pathlib.Path(destination).write_text(derived)
    for name, text in (("original", source), ("derived", derived)):
        print(name, hashlib.sha256(text.encode()).hexdigest())


if __name__ == "__main__":
    main()
