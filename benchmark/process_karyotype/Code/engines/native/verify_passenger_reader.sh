#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
image=${2:?Provide the RED image path.}
results="$project/Results/01_engine_qualification/native"
scratch=$(mktemp -d "$results/.reader-verification.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

software="$project/Data/software"
(cd "$software" && sha256sum -c SHA256SUMS)
mkdir "$scratch/process" "$scratch/clones"
tar -xzf "$software/ProCESS-1.1.6.tar.gz" --strip-components 1 -C "$scratch/process"
tar -xzf "$software/CLONES-c28cebd.tar.gz" --strip-components 1 -C "$scratch/clones"

apptainer exec --cleanenv --no-home --bind "$scratch:$scratch" --pwd "$scratch" \
  "$image" bash -s <<'CONTAINER'
set -eo pipefail
source /usr/local/lib/pancankfls-runtime-env.sh
set -u

r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/R
rscript=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
"$rscript" --vanilla -e 'cat(R.version.string, "\nRcpp ", as.character(packageVersion("Rcpp")), "\n", sep="")'
rcpp=$($rscript --vanilla -e 'cat(system.file("include", package="Rcpp", mustWork=TRUE))')
r_cppflags=$($r CMD config --cppflags)
r_ldflags=$($r CMD config --ldflags)
read -r -a cppflags <<< "$r_cppflags"
read -r -a ldflags <<< "$r_ldflags"

sed -e 's/@WITH_INDICATORS@/0/' -e 's/@WITH_MATPLOT@/0/' \
  clones/include/variables.hpp.in > variables.hpp
cat > reader.cpp <<'CPP'
#include <Rcpp.h>
#include "csv_reader.hpp"
#include "cna.hpp"

using CLONES::Mutations::CNA;
CPP
# Copy both complete function definitions verbatim from the pinned source.
sed -n '/^CLONES::Mutations::GenomicRegion get_CNA_region(/,/^void MutationEngine::init_mutation_engine(/{ /^void MutationEngine::init_mutation_engine(/d; p; }' \
  process/src/mutation_engine.cpp >> reader.cpp
cat >> reader.cpp <<'CPP'
RcppExport SEXP read_catalogue(SEXP file) {
    BEGIN_RCPP
    const auto templates = load_passenger_CNAs(Rcpp::as<std::string>(file), "");
    Rcpp::IntegerVector chr(templates.size()), start(templates.size()), end(templates.size());
    Rcpp::LogicalVector gain(templates.size()), fixed_allele(templates.size());
    for (std::size_t i = 0; i < templates.size(); ++i) {
        const auto& cna = templates[i];
        chr[i] = cna.chr_id;
        start[i] = cna.begin();
        end[i] = cna.end();
        gain[i] = cna.type == CNA::Type::AMPLIFICATION;
        fixed_allele[i] = cna.source != RANDOM_ALLELE || cna.dest != RANDOM_ALLELE;
    }
    return Rcpp::DataFrame::create(Rcpp::Named("chr") = chr, Rcpp::Named("start") = start,
        Rcpp::Named("end") = end, Rcpp::Named("gain") = gain,
        Rcpp::Named("fixed_allele") = fixed_allele);
    END_RCPP
}
CPP
g++ -std=c++17 -fPIC -shared -fvisibility=hidden -include iostream \
  -ffunction-sections -fdata-sections -Wl,--gc-sections -Wl,-z,defs \
  "${cppflags[@]}" -I"$rcpp" -I. -Iclones/include reader.cpp \
  clones/src/{csv_reader,genomic_position,genomic_region,mutation,cna}.cpp \
  "${ldflags[@]}" -o reader.so

"$rscript" --vanilla - <<'R'
library(Rcpp)
dyn.load("reader.so")

run_case <- function(name, input) {
  file <- paste0(name, ".tsv")
  write.table(input, file, sep = "\t", quote = FALSE, row.names = FALSE)
  parsed <- .Call("read_catalogue", normalizePath(file))
  cat(name, nrow(input), nrow(parsed), sum(parsed$gain), sum(!parsed$gain),
      sum(parsed$fixed_allele), sep = "\t")
  cat("\n")
  parsed
}

base <- data.frame(chr = rep(1:22, each = 2L), begin = 1L,
                   end = rep(100000L + 1:22, each = 2L), major = c(2L, 1L),
                   minor = c(1L, 0L), tumour_type = "GN")
allele_labels <- rbind(transform(base, allele = "A"), transform(base, allele = "B"))
coordinate_control <- rbind(base, transform(base, begin = 2L))
cat("case\trows\ttemplates\tgains\tlosses\tfixed_allele\n")
plain <- run_case("six_columns", base)
labelled <- run_case("allele_column", allele_labels)
reversed <- run_case("reversed_allele_rows", allele_labels[nrow(allele_labels):1L, ])
coordinates <- run_case("distinct_coordinates", coordinate_control)
stopifnot(nrow(plain) == 44L, identical(plain, labelled), identical(plain, reversed),
          nrow(coordinates) == 88L, !any(coordinates$fixed_allele))
write.table(base[, 1:5], "short.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
error <- tryCatch(.Call("read_catalogue", normalizePath("short.tsv")), error = conditionMessage)
stopifnot(is.character(error), grepl("at least 6 columns", error, fixed = TRUE))
cat("six_column_and_allele_column_return_identical_templates\tTRUE\n")
cat("native_Rcpp_error_path\t", error, "\n", sep = "")
R
CONTAINER
