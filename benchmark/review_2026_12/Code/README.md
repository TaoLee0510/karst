# KARST standalone review layout

The numbered directories in `Code/steps/` and `Results/` follow the
standalone forecasting plan. During migration, `Results/<step>/historical/`
provides relative links to the preserved predecessor layout. Each step's
`historical_links.tsv` records the target, available sizes and digests, the
matching prefix in the RED file inventory, and the historical producer
reference. The frozen Ver8 panel ledger supplies panel-specific inputs and
scripts. The producer references do not certify an exact source revision for
every historical artifact.

On RED, the predecessor inventory and the verified panel provenance table are
available under `Results/00_provenance/historical/predecessor/`. On the Mac,
the compact Ver8 panel ledger and report are available through the historical
links. The historical full-resolution trajectories, counts, fits and draws
are accessed on RED. The new RED `Data/` layout has reference, software and
manifest directories. Keep real-data assets under the established RED access
rules.

From the round root, install the initial layout and validate the links and
manifests with the matching site argument:

```sh
python3 Code/legacy/migrate.py --site red
python3 Code/legacy/migrate.py --site red --verify
```

Use `--site mac` for the compact Mac layout. RED directory totals come from
the frozen predecessor inventory. File checksums in that inventory cover
regular files smaller than 64 KiB. A blank directory digest points to the
per-file inventory where available. For historical replay, bind the legacy
sources read-only and send regenerated outputs to a separate directory.

The initial layout provides historical access. The isolated rebuild requires
the ported producing commands, pinned runtime dependencies and numerical
tolerances before the workflow can switch to the standalone layout.
