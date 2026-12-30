// SPDX-License-Identifier: MIT
#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>
#include <unordered_map>

#include "simulation.hpp"

namespace ev = CLONES::Mutants::Evolutions;
using CLONES::Mutants::CellId;
using CLONES::Mutants::SpeciesId;

ev::Simulation load_checkpoint(const std::filesystem::path& path)
{
    CLONES::Archive::Binary::In archive(path);
    return ev::Simulation::load(archive);
}

int main(int argc, char** argv)
{
    if (argc != 2) {
        std::cerr << "Provide the V6 checkpoint file\n";
        return 2;
    }
    const std::filesystem::path checkpoint(argv[1]);
    try {
        auto preview = load_checkpoint(checkpoint);
        const auto sizes = preview.tissue().size();
        const CLONES::Mutants::RectangleSet box({0, 0}, {
            static_cast<ev::AxisPosition>(sizes[0] - 1),
            static_cast<ev::AxisPosition>(sizes[1] - 1)});
        const ev::SampleSpecification biopsy("biopsy", box, 200);
        const auto& statistics = preview.get_statistics();
        std::unordered_map<CellId, SpeciesId> cell_species;
        size_t missing_species = 0, missing_cells = 0, wrong_counts = 0;
        for (const auto& species : preview.tissue()) {
            const auto id = species.get_id();
            for (const auto& cell : species) {
                cell_species.emplace(cell.get_id(), id);
            }
            if (species.num_of_cells() == 0) {
                continue;
            }
            if (!statistics.contains_data_for(id)) {
                ++missing_species;
                missing_cells += species.num_of_cells();
            } else if (statistics.at(id).curr_cells != species.num_of_cells()) {
                ++wrong_counts;
            }
        }
        std::cout << "checkpoint_live\t" << cell_species.size() << '\n'
                  << "active_species_missing_statistics\t" << missing_species << '\n'
                  << "cells_in_missing_species\t" << missing_cells << '\n'
                  << "active_species_with_mismatched_statistics\t" << wrong_counts << '\n';

        // The non-destructive sampler uses the same saved RNG and draw order.
        // It lets us identify which draw first reaches the missing record.
        const auto sample = preview.simulate_sampling(biopsy);
        size_t draw = 0;
        bool missing_draw = false;
        for (const auto cell : sample.get_cell_ids()) {
            ++draw;
            const auto id = cell_species.at(cell);
            if (statistics.contains_data_for(id)) {
                continue;
            }
            const auto& registry = preview.get_karyotypes();
            const auto& species = preview.tissue().get_species(id);
            std::cout << "first_missing_draw\t" << draw << '\n'
                      << "cell_id\t" << cell << '\n'
                      << "species_id\t" << id << '\n'
                      << "active_species_cell_count\t" << species.num_of_cells() << '\n'
                      << "registry_cell_count\t" << registry.entries.at(id).counts.live << '\n'
                      << "species_name\t" << species.get_name() << '\n'
                      << "statistics_present\tfalse\n";
            missing_draw = true;
            break;
        }
        if (!missing_draw) {
            throw std::runtime_error("No selected biopsy cell lacks statistics");
        }

        auto replay = load_checkpoint(checkpoint);
        try {
            replay.sample_tissue(biopsy);
        } catch (const std::out_of_range& error) {
            // Verify the regular sampling routine stops at the same draw,
            // before the cell with the missing record has been removed.
            const auto removals = cell_species.size() - replay.get_karyotypes().live;
            std::cout << "replayed_exception\t" << error.what() << '\n'
                      << "cells_removed_before_exception\t" << removals << '\n';
            return removals + 1 == draw ? 0 : 1;
        }
        throw std::runtime_error("The biopsy unexpectedly completed");
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
