# orchestration

Status: optional, not yet built. The brief does not require a Job; the notebooks were run in order by hand on December 13, 2026, with every check passing.

Design: one Databricks Job on serverless compute, one task per notebook, each depending on the one before:

00_setup_catalog_volume -> 01_raw_to_parquet -> 02_parquet_to_bronze -> 03_data_profiling -> 04_factor_mapping -> 05_standardize -> 06_silver_dqx_merge -> 07_dimensions -> 08_facts -> 09_gold_verification

Every notebook ends with `assert failed == 0`, so the Job stops at the first failed check and later layers are never rebuilt from bad input. Derived tables use full-refresh writes, so a run after new source files land in the Volume rebuilds every layer and re-runs every check. Set maximum concurrent runs to 1 so two runs never overwrite each other. Truly incremental loads (Auto Loader, MERGE into Silver and Gold) would be the next step for continuously growing data.
