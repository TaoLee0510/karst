// SPDX-License-Identifier: MIT
#include <cmath>
#include <iostream>
#include <stdexcept>

#include "simulation.hpp"

namespace ev = CLONES::Mutants::Evolutions;
using CLONES::Mutants::CellEventType;
using CLONES::Time;

class CheckedSimulation : public ev::Simulation {
public:
    using Simulation::Simulation;

    void check_and_step()
    {
        const auto event = select_next_event();
        Time expected = 0;
        for (const auto& species : tissue()) {
            for (const auto type : {CellEventType::DUPLICATION, CellEventType::DEATH}) {
                expected += static_cast<Time>(species.num_of_cells_available_for(type)) *
                            species.get_rate(type);
            }
        }
        const Time cached = karyotype_event_tree.total();
        if (std::abs(expected - cached) > 1e-12L * (1 + expected)) {
            throw std::runtime_error("Cached event rate differs from the complete tissue sum");
        }
        const auto& species = tissue().get_species(event.initial_species);
        const auto& cell = static_cast<const ev::CellInTissue&>(tissue()(event.position));
        if (cell.get_species_id() != event.initial_species || species.get_rate(event.type) <= 0 ||
            species.num_of_cells_available_for(event.type) == 0 ||
            !species.cell_is_available_for(cell.get_id(), event.type)) {
            throw std::runtime_error("The event tree selected an ineligible cell or event");
        }
        simulate(event);
    }
};

int main()
{
    try {
        constexpr int events = 8000;
        for (const bool homogeneous : {false, true}) {
            CheckedSimulation sim(97278 + homogeneous);
            sim.set_tissue("Event tree rate validation", {56, 56});
            sim.death_activation_level = 100;
            sim.duplicate_internal_cells = homogeneous;
            ev::KaryotypeLandscape landscape;
            landscape.family = 4;
            landscape.selection = 0;
            sim.enable_karyotypes(std::vector<double>(22, 0.001), 8, landscape);
            sim.place_karyotype_cell(ev::Karyotype(22, 2), {28, 28}, "founder", "");
            for (int count = 0; count < events; ++count) {
                if (count == 3000) {
                    const CLONES::Mutants::RectangleSet box({0, 0}, {55, 55});
                    const ev::SampleSpecification biopsy("S1", box, 100);
                    if (sim.sample_tissue(biopsy).get_cell_ids().size() != 100) {
                        throw std::runtime_error("The scheduler check took a short biopsy");
                    }
                }
                if (count == 5000) {
                    landscape.death_multiplier = 1.25;
                    landscape.resistant_gain = 0;
                    sim.switch_karyotype_landscape(landscape);
                }
                sim.check_and_step();
            }
            uint64_t deaths = 0;
            for (const auto& [id, entry] : sim.get_karyotypes().entries) {
                deaths += entry.counts.deaths;
            }
            if (deaths == 0) {
                throw std::runtime_error("The scheduler check did not exercise death");
            }
            std::cout << "event_tree\t" << (homogeneous ? "homogeneous" : "border")
                      << '\t' << events << '\t' << deaths << "\t0\n";
        }
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
