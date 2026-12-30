# As-run task table (not used in benchmark_rc)

`salehi_rc_freeze_35_windows.tsv` is the rc freeze's task table of C4's
Salehi step (`scripts/salehi_task.R`): the 35 windows chosen in Ver10 from the
old, unseeded ALFA-K fits, with the as-run map paths. benchmark_rc re-selects
the windows from its seeded fits (DECISIONS.md, 2026-12-03 10:34), so this
table no longer matches the maps the Fig. 2c chain makes. C4's Salehi step
reads instead the table the chain writes,
`Results/rc/part1_paper/round_6ae2a24/analysis/fig2c_two_timepoints/shared_full_parent/fr_salehi_tasks.tsv`
(`Code/rc/brc_dev.sh patch_fits`). This file is kept for the record only.
