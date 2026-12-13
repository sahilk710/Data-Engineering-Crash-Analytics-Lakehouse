# orchestration

Databricks Job that runs the pipeline end to end on serverless compute, one task per notebook:

00_setup_catalog_volume -> 01_raw_to_parquet -> 02_parquet_to_bronze -> 03_data_profiling -> 04_factor_mapping -> 05_standardize -> 06_silver_dqx_merge -> 07_dimensions -> 08_facts -> 09_gold_verification

Every notebook ends with an assertion on its own checks, so the Job stops at the first failed check and later layers are never rebuilt from bad input. Status: planned.
