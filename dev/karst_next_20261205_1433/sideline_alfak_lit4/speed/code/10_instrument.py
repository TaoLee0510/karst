# Adds counters and timers to a copy of the base simulator (no change of rules or draws). Usage: 10_instrument.py IN OUT
import sys
s = open(sys.argv[1]).read()
def sub(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
sub('#include "landscape.h"\n', '#include "landscape.h"\n#include <chrono>\nstatic inline double know(){return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();}\n')
sub('  for (int step = 1; step <= n_steps; ++step) {\n', '''  std::vector<double> P; const int NP = 15;
  for (int step = 1; step <= n_steps; ++step) {
    double t0 = know(), t1, t2, t3, t4, t5, t6; long long c_div = 0, c_err = 0; double c_clones = population.size(), c_cells = 0;
''')
B = 'CloneState' in s
loop = '    for (auto& parent_entry : population) {\n' if B else '    for (const auto& parent_cn : current_karyotypes_vec) {\n'
sub(loop, '    t1 = know();\n' + loop)
sub('      if (n_divs <= 0) continue;\n', '      if (n_divs <= 0) continue;\n      c_div += n_divs;\n')
if B: sub('        if (k_errors_this_division == 0) {\n', '        c_err += k_errors_this_division > 0;\n        if (k_errors_this_division == 0) {\n')
else: sub('        daughters =\n          generate_misseg_daughters(', '        c_err += k_errors_this_division > 0;\n        daughters =\n          generate_misseg_daughters(')
sub('    for(const auto& pair_change : net_changes_this_step) {', '    t2 = know();\n    for(const auto& pair_change : net_changes_this_step) {')
sub('    long long current_total_pop = 0; // Renamed from next_total_pop\n', '    t3 = know(); double c_after_apply = population.size();\n    long long current_total_pop = 0; // Renamed from next_total_pop\n')
sub('    if (max_population_size > 0 && current_total_pop > max_population_size) {\n', '    t4 = know(); c_cells = current_total_pop;\n    if (max_population_size > 0 && current_total_pop > max_population_size) {\n')
sub('    if (record_requested) {\n      while', '    t5 = know();\n    if (record_requested) {\n      while')
sub('    Rcpp::checkUserInterrupt();\n', '''    t6 = know();
    double longest = NA_REAL;
    if (step % 100 == 0) { std::size_t m = 0; for (std::size_t b = 0; b < population.bucket_count(); ++b) m = std::max(m, population.bucket_size(b)); longest = m; }
    { double row[NP] = {(double)step, c_clones, c_cells, (double)c_div, (double)c_err, (double)net_changes_this_step.size(), c_after_apply - c_clones,
      (double)population.bucket_count(), longest, t1 - t0, t2 - t1, t3 - t2, t4 - t3, t5 - t4, t6 - t5}; P.insert(P.end(), row, row + NP); }
    Rcpp::checkUserInterrupt();
''')
sub('  return results_over_time;\n}', '  results_over_time.attr("prof") = Rcpp::NumericMatrix(NP, (int)(P.size() / NP), P.begin());\n  return results_over_time;\n}')
open(sys.argv[2], 'w').write(s)
