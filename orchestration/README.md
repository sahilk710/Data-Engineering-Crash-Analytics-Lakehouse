# orchestration

Databricks Job definition that runs the pipeline end to end on serverless compute:

00_setup -> 01_raw_to_parquet -> 02_parquet_to_bronze -> 03_bronze_profile_dqx -> 04_factor_mapping -> 05_silver_standardize -> 06_silver_dqx_merge -> 07_gold_dimensions -> 08_gold_fact_bridge -> 09_gold_checks

The Job fails if any reconciliation or Gold check fails.