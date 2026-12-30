#!/usr/bin/env python3
import argparse
import csv
import hashlib
import pathlib


def write_tsv(path, header, rows):
    with path.open("w", newline="") as stream:
        writer = csv.writer(stream, delimiter="\t", lineterminator="\n")
        writer.writerow(header)
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("fasta", type=pathlib.Path)
    parser.add_argument("output", type=pathlib.Path)
    args = parser.parse_args()
    index = pathlib.Path(f"{args.fasta}.fai")
    entries = {}
    for line in index.read_text().splitlines():
        name, length, offset, line_bases, line_bytes = line.split("\t")[:5]
        entries[name] = tuple(map(int, (length, offset, line_bases, line_bytes)))
    autosomes = {chromosome: entries[f"chr{chromosome}"] for chromosome in range(1, 23)}
    args.output.mkdir()
    out_fasta = args.output / "GRCh38_autosomes.fa"
    digest = hashlib.sha256()
    with args.fasta.open("rb") as source, out_fasta.open("wb") as output:
        for chromosome, (length, offset, line_bases, line_bytes) in autosomes.items():
            label = f">{chromosome} dna:chromosome chromosome:GRCh38:{chromosome}:1:{length}:1 Broad\n"
            output.write(label.encode())
            digest.update(label.encode())
            source.seek(offset)
            full_lines, last_line = divmod(length, line_bases)
            remaining = full_lines * line_bytes + last_line
            while remaining:
                block = source.read(min(remaining, 4 * 1024 * 1024))
                if not block:
                    raise ValueError(f"Truncated reference on chromosome {chromosome}")
                output.write(block)
                digest.update(block)
                remaining -= len(block)
            if last_line:
                output.write(b"\n")
                digest.update(b"\n")

    write_tsv(args.output / "chromosome_lengths.tsv", ("chr", "length"),
              ((chromosome, entry[0]) for chromosome, entry in autosomes.items()))
    catalogue = ((chromosome, 1, entry[0], major, minor, "P1")
                 for chromosome, entry in autosomes.items()
                 for major, minor in ((2, 1), (1, 0)))
    write_tsv(args.output / "passenger_cnas_44.tsv",
              ("chr", "begin", "end", "major", "minor", "tumour_type"), catalogue)
    write_tsv(args.output / "drivers_empty.tsv",
              ("chr", "from", "alt", "ref", "mutation_type", "driver_code", "tumour_type"), ())

    germline = args.output / "diploid_germline"
    germline.mkdir()
    vcf_names = {chromosome: f"chr{chromosome}.vcf" for chromosome in autosomes}
    write_tsv(germline / "germlines.csv", ("chr", "file"), vcf_names.items())
    write_tsv(germline / "alleles_per_chr.csv", ("chr", "diploid"),
              ((chromosome, 2) for chromosome in autosomes))
    write_tsv(germline / "population.csv", ("sample", "pop", "super_pop", "gender"),
              (("SyntheticDiploid", "SIM", "SIM", "diploid"),))
    write_tsv(germline / "population_descriptions.csv", ("code", "description", "long description"),
              (("SIM", "Synthetic", "Variant-free diploid autosomal reference"),))
    vcf_header = "##fileformat=VCFv4.2\n"
    vcf_header += "".join(f"##contig=<ID={chromosome},length={entry[0]}>\n"
                          for chromosome, entry in autosomes.items())
    vcf_header += "#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tSyntheticDiploid\n"
    for filename in vcf_names.values():
        (germline / filename).write_text(vcf_header)
    (args.output / "reference_provenance.tsv").write_text(
        f"source_fasta\tsource_index\tautosomal_fasta_sha256\n{args.fasta}\t{index}\t{digest.hexdigest()}\n"
    )


if __name__ == "__main__":
    main()
