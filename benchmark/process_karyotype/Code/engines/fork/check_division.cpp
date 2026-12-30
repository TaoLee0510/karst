// SPDX-License-Identifier: MIT
#include "karyotype.hpp"

#include <array>
#include <cmath>
#include <fstream>
#include <iostream>
#include <stdexcept>

namespace ev = CLONES::Mutants::Evolutions;
constexpr int chromosomes = ev::num_karyotype_chromosomes;
constexpr uint64_t divisions = 1000000;
constexpr int max_cn = 8;

void check_conservation()
{
    std::mt19937_64 random(97221);
    const std::vector<double> rates(chromosomes, 0.01);
    const ev::Karyotype parent(chromosomes, 2);
    uint64_t segregation_count = 0;
    uint64_t multi_chromosome = 0;
    for (uint64_t i = 0; i < divisions; ++i) {
        const auto daughters = ev::split_karyotype(parent, rates, max_cn, random);
        int changes = 0;
        for (int c = 0; c < chromosomes; ++c) {
            const int a = daughters.first[c] - parent[c];
            const int b = daughters.second[c] - parent[c];
            if (a != -b || std::abs(a) > 1 || !daughters.first_viable ||
                !daughters.second_viable) {
                throw std::runtime_error("The diploid daughter pair violates conservation");
            }
            changes += a != 0;
        }
        segregation_count += changes;
        multi_chromosome += changes > 1;
    }
    if (multi_chromosome == 0) {
        throw std::runtime_error("The conservation trial did not exercise multi-chromosome divisions");
    }
    std::cout << "conservation\t" << divisions << '\t' << divisions * chromosomes
              << '\t' << segregation_count << '\t' << multi_chromosome << '\n';
}

void check_viability()
{
    std::mt19937_64 random(97251);
    std::vector<double> rates(chromosomes, 0.0);
    constexpr double probability = 0.01;
    rates.front() = probability;
    const double mean = divisions * probability;
    const double sd = std::sqrt(divisions * probability * (1.0 - probability));
    for (const int endpoint : {1, max_cn}) {
        ev::Karyotype parent(chromosomes, 2);
        parent.front() = endpoint;
        uint64_t nonviable = 0;
        for (uint64_t i = 0; i < divisions; ++i) {
            auto daughters = ev::split_karyotype(parent, rates, max_cn, random);
            const auto viable = [](const ev::Karyotype& copies) {
                return copies.front() >= 1 && copies.front() <= max_cn;
            };
            if (daughters.first_viable != viable(daughters.first) ||
                daughters.second_viable != viable(daughters.second)) {
                throw std::runtime_error("Daughter viability disagrees with the copy limits");
            }
            nonviable += !daughters.first_viable;
            nonviable += !daughters.second_viable;
        }
        std::cout << "viability\t" << endpoint << '\t' << divisions << '\t'
                  << nonviable << '\t' << mean << '\t' << sd << '\n';
        if (std::abs(nonviable - mean) > 3 * sd) {
            throw std::runtime_error("The nonviable count is outside three standard deviations");
        }
    }
}

int main()
{
    try {
        check_conservation();
        check_viability();
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
