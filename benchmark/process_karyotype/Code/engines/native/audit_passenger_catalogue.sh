#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute path to the project directory.}
software="$project/Data/software"
results="$project/Results/01_engine_qualification/native"
mkdir -p "$results"
if command -v sha256sum >/dev/null; then
  (cd "$software" && sha256sum -c SHA256SUMS)
else
  (cd "$software" && shasum -a 256 -c SHA256SUMS)
fi
scratch=$(mktemp -d "$results/.catalogue-audit.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

mkdir "$scratch/process" "$scratch/clones"
tar -xzf "$software/ProCESS-1.1.6.tar.gz" --strip-components 1 -C "$scratch/process"
tar -xzf "$software/CLONES-c28cebd.tar.gz" --strip-components 1 -C "$scratch/clones"
clones="$scratch/clones"
sed -e 's/@WITH_INDICATORS@/0/' -e 's/@WITH_MATPLOT@/0/' \
  "$clones/include/variables.hpp.in" > "$scratch/variables.hpp"

# Use the exact upstream function bodies. Only the R error-reporting boundary
# is replaced so the valid-input parser check can run without an R installation.
cat > "$scratch/audit.cpp" <<'CPP'
#include <iostream>
#include <stdexcept>
#include "csv_reader.hpp"
#include "cna.hpp"

using CLONES::Mutations::CNA;

namespace Rcpp {
[[noreturn]] void stop(const std::string& message) { throw std::runtime_error(message); }
}
CPP
sed -n '/^CLONES::Mutations::GenomicRegion get_CNA_region(/,/^void MutationEngine::init_mutation_engine(/{ /^void MutationEngine::init_mutation_engine(/d; p; }' \
  "$scratch/process/src/mutation_engine.cpp" >> "$scratch/audit.cpp"
cat >> "$scratch/audit.cpp" <<'CPP'
int main(int argc, char** argv) {
    if (argc != 2) return 2;
    const auto templates = load_passenger_CNAs(argv[1], "");
    std::cout << "templates_loaded\t" << templates.size() << '\n';
    std::size_t gains = 0, losses = 0, fixed_alleles = 0;
    for (const auto& cna : templates) {
        gains += cna.type == CLONES::Mutations::CNA::Type::AMPLIFICATION;
        losses += cna.type == CLONES::Mutations::CNA::Type::DELETION;
        fixed_alleles += cna.source != RANDOM_ALLELE || cna.dest != RANDOM_ALLELE;
    }
    std::cout << "gains_loaded\t" << gains << "\nlosses_loaded\t" << losses
              << "\nfixed_allele_templates\t" << fixed_alleles << '\n';
}
CPP

case $(uname -s) in
  Darwin) strip_unused=-Wl,-dead_strip ;;
  Linux) strip_unused=-Wl,--gc-sections ;;
  *) echo 'Unsupported host for the catalogue probe.' >&2; exit 2 ;;
esac
"${CXX:-c++}" -std=c++17 -include iostream -ffunction-sections -fdata-sections "$strip_unused" \
  -I"$scratch" -I"$clones/include" "$scratch/audit.cpp" \
  "$clones/src/"{csv_reader,genomic_position,genomic_region,mutation,cna}.cpp \
  -o "$scratch/audit"

# End positions are synthetic. The allele column is the only difference
# between the two rows for each chromosome and event type.
awk 'BEGIN {
    OFS = "\t";
    print "chr", "begin", "end", "major", "minor", "tumour_type", "allele";
    for (chr = 1; chr <= 22; ++chr) {
        print chr, 1, 100000000 + chr, 2, 1, "GN", "A";
        print chr, 1, 100000000 + chr, 2, 1, "GN", "B";
        print chr, 1, 100000000 + chr, 1, 0, "GN", "A";
        print chr, 1, 100000000 + chr, 1, 0, "GN", "B";
    }
}' > "$scratch/audit.tsv"
printf 'input_rows\t%s\n' "$(awk 'END { print NR-1 }' "$scratch/audit.tsv")"
"$scratch/audit" "$scratch/audit.tsv"
