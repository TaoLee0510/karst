// SPDX-License-Identifier: MIT
#include <filesystem>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <tuple>
#include <vector>

#include "simulation.hpp"

namespace ev = CLONES::Mutants::Evolutions;
using CLONES::Mutants::CellEventType;
using CLONES::Mutants::CellId;
using CLONES::Mutants::SpeciesId;

struct Eligibility {
    SpeciesId species;
    ev::PositionInTissue position;
    bool can_divide;

    auto as_tuple() const {
        return std::tie(species, position.x, position.y, position.z, can_divide);
    }

    bool operator==(const Eligibility& other) const { return as_tuple() == other.as_tuple(); }
};

using Mask = std::map<CellId, Eligibility>;

Mask read_saved_mask(const std::filesystem::path& path)
{
    using Archive = CLONES::Archive::Binary::In;
    Archive archive(path);
    Archive::read_header(archive, "CLONES Tissue Simulation", 1);

    std::size_t tissues;
    archive & tissues;
    if (tissues != 1) {
        throw std::runtime_error("The V6 fixture must contain exactly one tissue");
    }
    std::vector<ev::AxisSize> sizes;
    std::string tissue_name;
    std::size_t species_count;
    archive & sizes & tissue_name & species_count;
    Mask mask;
    for (std::size_t index = 0; index < species_count; ++index) {
        Archive::read_header(archive, "CLONES Species", 0);
        const auto properties = CLONES::Mutants::SpeciesProperties::load(archive);
        bool death_enabled;
        CLONES::Time last_insertion;
        std::size_t simulated_cells, live;
        archive & death_enabled & last_insertion & simulated_cells & live;
        for (std::size_t i = 0; i < live; ++i) {
            const auto cell = ev::CellInTissue::load(archive);
            if (!mask.emplace(cell.get_id(), Eligibility{properties.get_id(), cell, false}).second) {
                throw std::runtime_error("Duplicate archived cell ID");
            }
        }
        std::size_t eligible;
        archive & eligible;
        for (std::size_t i = 0; i < eligible; ++i) {
            CellId id;
            archive & id;
            auto& entry = mask.at(id);
            if (entry.species != properties.get_id() || entry.can_divide) {
                throw std::runtime_error("Invalid archived division eligibility");
            }
            entry.can_divide = true;
        }
    }
    return mask;
}

ev::Simulation load_checkpoint(const std::filesystem::path& path)
{
    CLONES::Archive::Binary::In archive(path);
    return ev::Simulation::load(archive);
}

Mask live_mask(const ev::Simulation& simulation)
{
    Mask mask;
    for (const auto& species : simulation.tissue()) {
        for (const auto& cell : species) {
            const auto id = cell.get_id();
            const bool enabled = species.cell_is_available_for(id, CellEventType::DUPLICATION);
            mask.emplace(id, Eligibility{species.get_id(), cell, enabled});
        }
    }
    return mask;
}

std::size_t compare_masks(const Mask& saved, const Mask& restored)
{
    if (saved.size() != restored.size()) {
        throw std::runtime_error("Restored cell count differs from the archive");
    }
    std::size_t before = 0, after = 0, enabled = 0, disabled = 0;
    std::cout << "mismatch\tcell_id\tspecies_id\tx\ty\tz\tsaved_eligible\trestored_eligible\n";
    for (const auto& [id, old_entry] : saved) {
        const auto& new_entry = restored.at(id);
        if (old_entry.species != new_entry.species || old_entry.position.x != new_entry.position.x ||
            old_entry.position.y != new_entry.position.y || old_entry.position.z != new_entry.position.z) {
            throw std::runtime_error("Restored cell identity or position differs from the archive");
        }
        before += old_entry.can_divide;
        after += new_entry.can_divide;
        if (old_entry.can_divide != new_entry.can_divide) {
            enabled += new_entry.can_divide;
            disabled += old_entry.can_divide;
            std::cout << "mismatch\t" << id << '\t' << old_entry.species << '\t'
                      << old_entry.position.x << '\t' << old_entry.position.y << '\t'
                      << old_entry.position.z << '\t' << old_entry.can_divide << '\t'
                      << new_entry.can_divide << '\n';
        }
    }
    std::cout << "checkpoint_cells\t" << saved.size() << '\n'
              << "saved_eligible\t" << before << '\n'
              << "restored_eligible\t" << after << '\n'
              << "incorrectly_enabled\t" << enabled << '\n'
              << "incorrectly_disabled\t" << disabled << '\n';
    return enabled + disabled;
}

struct SizeTest : ev::Simulation::BasicTest {
    bool operator()(const ev::Simulation& sim) override {
        return sim.get_karyotypes().live >= 1500;
    }
    uint8_t percentage(const ev::Simulation&) override { return 0; }
};

ev::Simulation grow_to_checkpoint()
{
    ev::Simulation sim(97261);
    sim.set_tissue("V6 fixture", {180, 180});
    sim.death_activation_level = 100;
    sim.duplicate_internal_cells = false;
    sim.get_statistics().set_history_delta(3.0);
    ev::KaryotypeLandscape landscape;
    landscape.family = 4;
    landscape.selection = 0;
    sim.enable_karyotypes(std::vector<double>(22, 0.001), 8, landscape);
    sim.set_karyotype_event_tree(false);
    sim.place_karyotype_cell(ev::Karyotype(22, 2), {90, 90}, "founder", "");
    SizeTest done;
    sim.run(done);
    return sim;
}

void compare_first_event(ev::Simulation& live, ev::Simulation& restored, const char* phase)
{
    const auto first = live.select_next_event();
    const auto second = restored.select_next_event();
    const auto cell_id = [](const ev::Simulation& sim, const ev::CellEvent& event) {
        const auto& cell = static_cast<const ev::CellInTissue&>(sim.tissue()(event.position));
        return cell.get_id();
    };
    const auto first_id = cell_id(live, first);
    const auto second_id = cell_id(restored, second);
    const auto signature = [](const ev::CellEvent& event, CellId id) {
        return std::make_tuple(event.type, event.initial_species, event.final_species,
                               event.position.x, event.position.y, event.position.z,
                               event.delay, id);
    };
    const bool match = signature(first, first_id) == signature(second, second_id);
    std::cout << std::setprecision(std::numeric_limits<CLONES::Time>::max_digits10)
              << "event\t" << phase << "\tuninterrupted\t" << static_cast<int>(first.type)
              << '\t' << first.initial_species << '\t' << first.position.x << '\t'
              << first.position.y << '\t' << first.delay << '\t' << first_id << '\n'
              << "event\t" << phase << "\trestored\t" << static_cast<int>(second.type)
              << '\t' << second.initial_species << '\t' << second.position.x << '\t'
              << second.position.y << '\t' << second.delay << '\t' << second_id << '\n'
              << "event_match\t" << phase << '\t' << match << '\n';
    if (!match) {
        throw std::runtime_error("The first event differs between branches");
    }
}

int main(int argc, char** argv)
{
    if (argc != 3) {
        std::cerr << "Provide the failed V6 checkpoint and detect or verify\n";
        return 2;
    }
    try {
        const std::filesystem::path path(argv[1]);
        const std::string mode(argv[2]);
        const auto saved = read_saved_mask(path);
        auto restored = load_checkpoint(path);
        const auto changes = compare_masks(saved, live_mask(restored));
        if (mode == "detect") {
            return changes > 0 ? 0 : 1;
        }
        if (mode != "verify" || changes != 0) {
            throw std::runtime_error("The restored division eligibility differs from the archive");
        }
        auto uninterrupted = grow_to_checkpoint();
        if (live_mask(uninterrupted) != saved || uninterrupted.get_time() != restored.get_time()) {
            throw std::runtime_error("The independently grown reference differs from the saved V6 state");
        }
        compare_first_event(uninterrupted, restored, "after_restore");

        auto original_biopsy = grow_to_checkpoint();
        auto restored_biopsy = load_checkpoint(path);
        const CLONES::Mutants::RectangleSet box({0, 0}, {179, 179});
        const ev::SampleSpecification biopsy("biopsy", box, 200);
        const auto first = original_biopsy.sample_tissue(biopsy);
        const auto second = restored_biopsy.sample_tissue(biopsy);
        const bool same_biopsy = first.get_cell_ids() == second.get_cell_ids();
        const bool same_mask = live_mask(original_biopsy) == live_mask(restored_biopsy);
        std::cout << "after_biopsy_cells\t" << original_biopsy.get_karyotypes().live << '\n'
                  << "biopsy_match\t" << same_biopsy << '\n'
                  << "after_biopsy_mask_match\t" << same_mask << '\n';
        if (first.get_cell_ids().size() != 200 || !same_biopsy || !same_mask) {
            throw std::runtime_error("Biopsy identities or remaining eligibility differ");
        }
        compare_first_event(original_biopsy, restored_biopsy, "after_biopsy");
        return 0;
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
