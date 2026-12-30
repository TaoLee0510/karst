// SPDX-License-Identifier: MIT
#include <array>
#include <cmath>
#include <iostream>
#include <stdexcept>

#include "simulation.hpp"

namespace ev = CLONES::Mutants::Evolutions;
using CLONES::Mutants::CellEventType;
using CLONES::Mutants::SpeciesId;

constexpr int chromosomes = ev::num_karyotype_chromosomes;
constexpr int max_cn = 8;

struct Division {
    SpeciesId parent_species;
    ev::Karyotype parent;
    std::vector<ev::Karyotype> daughters;
};

class HomogeneousAudit : public ev::Simulation {
public:
    HomogeneousAudit(int seed, ev::AxisSize width, const std::vector<double>& beta,
                     const ev::Karyotype& founder) : Simulation(seed) {
        set_tissue("Homogeneous division qualification", {width, width});
        duplicate_internal_cells = true;
        get_statistics().set_history_delta(0);
        ev::KaryotypeLandscape landscape;
        landscape.family = 4;
        landscape.d0 = 0;
        landscape.selection = 0;
        enable_karyotypes(beta, max_cn, landscape);
        const auto centre = static_cast<ev::AxisPosition>(width / 2);
        place_karyotype_cell(founder, {centre, centre}, "founder", "");
    }

    Division divide() {
        const auto event = select_next_event();
        if (event.type != CellEventType::DUPLICATION) {
            throw std::runtime_error("The homogeneous pure-birth fixture selected a different event");
        }
        const auto parent = karyotypes.entries.at(event.initial_species).copies;
        time += event.delay;
        // Run the production division and bookkeeping paths while observing the daughter states.
        const auto affected = simulate_duplication(event.position);
        update_karyotype_counts(event, affected);
        Division result{event.initial_species, parent, {}};
        for (const auto& cell : affected.new_cells) {
            result.daughters.push_back(karyotypes.entries.at(cell.get_species_id()).copies);
        }
        return result;
    }
};

void check_pair()
{
    std::vector<double> rates(chromosomes, 0.0);
    rates.front() = rates.back() = 1.0;
    HomogeneousAudit simulation(97222, 80, rates, ev::Karyotype(chromosomes, 2));
    const auto result = simulation.divide();
    if (result.daughters.size() != 2 || simulation.get_karyotypes().live != 2) {
        throw std::runtime_error("The forced two-chromosome split did not retain both daughters");
    }
    for (int chromosome = 0; chromosome < chromosomes; ++chromosome) {
        const int a = result.daughters[0][chromosome] - result.parent[chromosome];
        const int b = result.daughters[1][chromosome] - result.parent[chromosome];
        const int expected = static_cast<int>(rates[chromosome]);
        if (a != -b || std::abs(a) != expected) {
            throw std::runtime_error("The tissue daughter pair violates chromosome conservation");
        }
    }
    std::cout << "v2_tissue_pair\t22\t0\n";
}

void check_rates()
{
    constexpr double rate = 0.001;
    constexpr uint64_t attempts = 250000;
    HomogeneousAudit simulation(97231, 1200, std::vector<double>(chromosomes, rate),
                                ev::Karyotype(chromosomes, 2));
    std::array<uint64_t, chromosomes> missegregated{}, one_step_daughters{};
    uint64_t unobserved = 0;
    for (uint64_t trial = 0; trial < attempts; ++trial) {
        const auto result = simulation.divide();
        if (result.daughters.empty()) {
            ++unobserved;
            continue;
        }
        int changed = 0, latest = -1;
        for (int c = 0; c < chromosomes; ++c) {
            const int step = result.daughters[0][c] - result.parent[c];
            if (std::abs(step) > 1 || (result.daughters.size() == 2 &&
                result.daughters[1][c] - result.parent[c] != -step)) {
                throw std::runtime_error("A homogeneous-growth split violated chromosome conservation");
            }
            if (step != 0) {
                ++missegregated[c];
                ++changed;
                latest = c;
            }
        }
        if (changed == 1) {
            // A one-chromosome change implies two complementary candidate daughters.
            one_step_daughters[latest] += 2;
        }
    }
    if (simulation.get_karyotypes().live == 0) {
        throw std::runtime_error("The homogeneous qualification tissue died out");
    }
    const double expected = attempts * rate;
    const double sd = std::sqrt(attempts * rate * (1 - rate));
    const double expected_one_step = 2 * rate * std::pow(1 - rate, chromosomes - 1);
    unsigned failures = 0;
    std::cout << "v3_attempts\t" << attempts << '\n'
              << "v3_unobserved\t" << unobserved << '\n'
              << "v3_live_cells\t" << simulation.get_karyotypes().live << '\n'
              << "v3_chr\tchromosome\tmissegregated\tfraction\tz\tone_step_per_division"
                 "\texpected_one_step_per_division\tpass\n";
    for (int c = 0; c < chromosomes; ++c) {
        const bool pass = std::abs(missegregated[c] - expected) + unobserved <= 3 * sd;
        failures += !pass;
        std::cout << "v3_chr\t" << c + 1 << '\t' << missegregated[c] << '\t'
                  << static_cast<double>(missegregated[c]) / attempts << '\t'
                  << (missegregated[c] - expected) / sd << '\t'
                  << static_cast<double>(one_step_daughters[c]) / attempts << '\t'
                  << expected_one_step << '\t' << pass << '\n';
    }
    if (failures > 0) {
        throw std::runtime_error("At least one chromosome exceeded three binomial standard errors");
    }
}

void check_removal()
{
    std::vector<double> rates(chromosomes, 0.0);
    rates.front() = 1.0;
    for (const int limit : {1, max_cn}) {
        ev::Karyotype founder(chromosomes, 2);
        founder.front() = limit;
        HomogeneousAudit simulation(97252, 80, rates, founder);
        const auto result = simulation.divide();
        const auto& parent = simulation.get_karyotypes().entries.at(result.parent_species);
        const int expected = limit == 1 ? 2 : max_cn - 1;
        if (result.daughters.size() != 1 || result.daughters.front().front() != expected ||
            simulation.get_karyotypes().live != 1 || simulation.tissue().num_of_mutated_cells() != 1 ||
            parent.counts.nonviable != 1 || parent.counts.live != 0) {
            throw std::runtime_error("The copy-limit test did not remove and count its nonviable daughter");
        }
        std::cout << "v5_tissue\t" << limit << '\t' << parent.counts.nonviable
                  << '\t' << expected << "\t1\n";
    }
}

int main()
{
    try {
        check_pair();
        check_removal();
        check_rates();
        return 0;
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
