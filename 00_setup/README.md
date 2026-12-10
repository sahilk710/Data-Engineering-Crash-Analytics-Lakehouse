# 00_setup

`00_setup_catalog_volume` creates the catalog `crash_lakehouse`, the schemas bronze, silver, gold and ops, the volume `bronze.landing` with raw/ and parquet/ folders, and the ops tables `check_results` and `pipeline_runs`. It also grants both team members access to the catalog.

It is safe to rerun (every statement uses IF NOT EXISTS).

After it runs, upload the four source files unchanged to `landing/raw`, then run the last cell. It checks every file's name and byte size against the expected values and records the result in `ops.check_results`.