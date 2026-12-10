# 01_bronze

Lands the raw files in Delta with no cleaning.

| Notebook | What it does |
|---|---|
| 01_raw_to_parquet | Reads each TSV with a tab separator and every column as a string (no schema inference), handles quoted multi-line records, renames only spaces to underscores, writes Parquet to landing/parquet |
| 02_parquet_to_bronze | Loads one Delta table per city plus the mapping table, adds `_source_file`, `_ingest_ts`, `_batch_id`, and reconciles record counts against the brief |

Rules: no trimming, casing, date conversion or null filling in Bronze.