# Writes src/abm_alfak_A.cpp (snapshots built in one pass) and src/abm_alfak_B.cpp (A plus a leaner step loop) from
# src/abm_alfak_base.cpp, every replacement checked to match the stated number of times.
import os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src"))
s = open("abm_alfak_base.cpp").read()
def sub(a, b, n=1):
    global s
    assert s.count(a) == n, (s.count(a), a); s = s.replace(a, b)
# ---- A: snapshots ----
sub('''// [[Rcpp::export]]
Rcpp::List rv_abm_alfak_cpp(''', '''// karst_next speed patch: a population as a named numeric vector, in the map's
// iteration order, built in one pass. The original grew both vectors with
// Rcpp's push_back(), which copies the whole vector for every clone, so a
// snapshot cost (clones)^2. No random number is drawn here.
inline long long clone_count(long long v) { return v; }
template <typename Map>
Rcpp::NumericVector population_record(const Map& population) {
  const R_xlen_t n = static_cast<R_xlen_t>(population.size());
  Rcpp::NumericVector counts(n);
  if (n == 0) return counts;
  Rcpp::CharacterVector names(n);
  R_xlen_t i = 0;
  std::string label;
  for (const auto& entry : population) {
    label.clear();
    for (std::size_t c = 0; c < entry.first.size(); ++c) {
      if (c) label.push_back('.');
      label += std::to_string(entry.first[c]);
    }
    counts[i] = static_cast<double>(clone_count(entry.second));
    SET_STRING_ELT(names, i, Rf_mkChar(label.c_str()));
    ++i;
  }
  counts.names() = names;
  return counts;
}

// [[Rcpp::export]]
Rcpp::List rv_abm_alfak_cpp(''')
sub('''        Rcpp::NumericVector counts_cull;
        Rcpp::CharacterVector names_cull;
        for (const auto& pair_rec : population) {
          counts_cull.push_back(static_cast<double>(pair_rec.second));
          names_cull.push_back(karyotype_to_string_abm(pair_rec.first));
        }
        if (counts_cull.length() > 0) counts_cull.names() = names_cull;
''', '''        Rcpp::NumericVector counts_cull = population_record(population);
''')
sub('''        Rcpp::NumericVector counts_req;
        Rcpp::CharacterVector names_req;
        for (const auto& pair_record : population) {
          counts_req.push_back(static_cast<double>(pair_record.second));
          names_req.push_back(karyotype_to_string_abm(pair_record.first));
        }
        if (counts_req.length() > 0) counts_req.names() = names_req;
''', '''        Rcpp::NumericVector counts_req = population_record(population);
''')
sub('''      Rcpp::CharacterVector names_r_step; // Renamed
''', '')
sub('''        for(const auto& pair_record : population) { // Renamed
          counts_r_step.push_back(static_cast<double>(pair_record.second));
          names_r_step.push_back(karyotype_to_string_abm(pair_record.first));
        }
        if(counts_r_step.length() > 0) counts_r_step.names() = names_r_step;
''', '''        counts_r_step = population_record(population);
''')
open("abm_alfak_A.cpp", "w").write(s)
# ---- B: the step loop ----
# The population map keeps its key type, hasher, insertions, erasures and bucket history; only its mapped value grows.
sub('''typedef std::unordered_map<std::vector<int>, double, VectorHasher> FitnessMap;
''', '''typedef std::unordered_map<std::vector<int>, double, VectorHasher> FitnessMap;
// karst_next speed patch: the population with each clone's fitness kept after
// its first evaluation (fitness is a fixed function of the karyotype). Same
// key, hasher and sequence of insertions and erasures as PopulationMap, hence
// the same iteration order.
struct CloneState {
  long long n = 0;
  double fitness = 0.0;
  bool known = false;
};
typedef std::unordered_map<std::vector<int>, CloneState, VectorHasher> CloneMap;
''')
sub('inline long long clone_count(long long v) { return v; }\n', 'inline long long clone_count(const CloneState& v) { return v.n; }\n')
sub('  PopulationMap population;\n', '  CloneMap population;\n')
sub('population[cn] = static_cast<long long>(std::round(count_r));', 'population[cn].n = static_cast<long long>(std::round(count_r));')
sub('population[cn] = 0LL;', 'population[cn].n = 0LL;')
sub('    PopulationMap cleaned_initial_population;', '    CloneMap cleaned_initial_population;')
sub('''        if (pair.second > 0) { 
          counts_r_init.push_back(static_cast<double>(pair.second));''', '''        if (pair.second.n > 0) { 
          counts_r_init.push_back(static_cast<double>(pair.second.n));''')
sub('          initial_total += pair.second;\n', '          initial_total += pair.second.n;\n')
sub('''    std::vector<std::vector<int>> current_karyotypes_vec; // Renamed
    current_karyotypes_vec.reserve(population.size());
    for(auto const& [cn_map_key, count_map_val] : population) { // Renamed iteration vars
      if (count_map_val > 0) current_karyotypes_vec.push_back(cn_map_key);
    }
    
    for (const auto& parent_cn : current_karyotypes_vec) {
      auto parent_it = population.find(parent_cn);
      if(parent_it == population.end() || parent_it->second <=0) continue;
      long long parent_count = parent_it->second;
      
      double fitness = use_ls ? landscape.fitness(parent_cn)
      : use_grf
      ? grf_fitness(parent_cn, centroids_std, grf_lambda)
        : get_fitness_abm(parent_cn, fitness_map);
''', '''    // The population does not change inside this loop, so it is walked directly
    // (the original walked a copy of its keys, in the same order).
    for (auto& parent_entry : population) {
      const std::vector<int>& parent_cn = parent_entry.first;
      CloneState& parent_state = parent_entry.second;
      if (parent_state.n <= 0) continue;
      long long parent_count = parent_state.n;
      
      if (!parent_state.known) {
        parent_state.fitness = use_ls ? landscape.fitness(parent_cn)
        : use_grf
        ? grf_fitness(parent_cn, centroids_std, grf_lambda)
          : get_fitness_abm(parent_cn, fitness_map);
        parent_state.known = true;
      }
      const double fitness = parent_state.fitness;
''')
sub('''      net_changes_this_step[parent_cn] += (n_faithful_divs - n_divs); //''', '''      // References to map elements stay valid when the map grows.
      long long& parent_change = net_changes_this_step[parent_cn];
      parent_change += (n_faithful_divs - n_divs); //''')
sub('''      net_changes_this_step[parent_cn] -= n_divs; // All dividing parents are removed first
      
''', '''      parent_change -= n_divs; // All dividing parents are removed first
      
      // A division without an error returns two copies of the parent: counted
      // on the parent's entry, which exists already, without building them.
      const bool parent_kept = (use_open || fitness_map.count(parent_cn)) && (!use_ls || landscape.viable(parent_cn));
      // The distribution's constants once per clone; the distribution itself is
      // still new for every division, so that it carries no state over.
      const bool draw_errors = n_chrom_total_parent > 0 && p_missegregation > 0;
      const std::binomial_distribution<int>::param_type error_param(
          draw_errors ? n_chrom_total_parent : 1, draw_errors ? p_missegregation : 0.5);
''')
sub('''        if (n_chrom_total_parent > 0 && p_missegregation > 0) { // Only attempt binomial if possible errors
          std::binomial_distribution<int> division_error_count_dist(n_chrom_total_parent, p_missegregation); // Errors per chromosome
''', '''        if (draw_errors) { // Only attempt binomial if possible errors
          std::binomial_distribution<int> division_error_count_dist(error_param); // Errors per chromosome
''')
sub('''        daughters =
          generate_misseg_daughters(''', '''        if (k_errors_this_division == 0) {
          if (parent_kept) parent_change += 2;
          continue;
        }
        daughters =
          generate_misseg_daughters(''')
sub('        population[pair_change.first] += pair_change.second;\n', '        population[pair_change.first].n += pair_change.second;\n')
sub('''      if (it->second <= 0 || (!use_open''', '''      if (it->second.n <= 0 || (!use_open''')
sub('        current_total_pop += it->second;\n', '        current_total_pop += it->second.n;\n')
sub('      PopulationMap sampled_population;\n', '      CloneMap sampled_population;\n')
sub('''        for (auto const& [cn_sample, count_sample] : population) { // Renamed iteration vars
          binomial''', '''        for (auto const& [cn_sample, state_sample] : population) { // Renamed iteration vars
          const long long count_sample = state_sample.n;
          binomial''')
sub('            sampled_population[cn_sample] = sampled_count;\n', '''            CloneState& kept = sampled_population[cn_sample];
            kept = state_sample;
            kept.n = sampled_count;
''')
sub('for(const auto& pair_recalc : population) current_total_pop += pair_recalc.second;', 'for(const auto& pair_recalc : population) current_total_pop += pair_recalc.second.n;')
open("abm_alfak_B.cpp", "w").write(s)
