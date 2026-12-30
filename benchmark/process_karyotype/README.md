# ProCESS karyotype benchmark

This standalone project evaluates KARST on spatial tumour simulations for the paper comparisons. Native ProCESS supports a passenger copy-number control. The planned ProCESS and CLONES extensions add whole-chromosome missegregation at division and karyotype-dependent selection for the spatial experiments.

- [Decision log](DECISIONS.md) records project choices and their evidence.
- [P0 notes](NOTES.md) record the source and RED environment checks.
- `Code/` contains experiment configurations, engine drivers, observation code, RED scripts and analysis steps. P0 establishes the layout.
- `Data/software/` holds pinned source archives and their SHA-256 checksums. `Data/reference/` and `Data/manifests/` hold future local inputs and manifests.
- `Results/` contains provenance, engine qualification, design, simulations, observations, fits, forecasts, scores and the report. Its [README](Results/README.md) lists the stage paths.
- `env/lib/process-native` and `env/lib/process-karyotype` are separate R libraries. `env/tools/` is available for locally built tools if the RED image requires them.

The paper comparisons use the review round's image and method libraries read-only. The approved plan and handoff are in `doc/plan/` in the KARST checkout. The project RED directory is `/share/lab_crd/taoli/Project/karst/benchmark/process_karyotype`.
