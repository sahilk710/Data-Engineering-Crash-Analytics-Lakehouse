# Multi-City Traffic Crash Analytics Lakehouse

A Databricks lakehouse that turns three cities' public crash files into one comparable view of traffic safety. New York, Chicago and Austin each publish crashes with different column names, date formats, severity scales and contributing-factor codes. This project lands them unchanged, cleans and harmonizes them with DQX data quality rules, models a star schema, and answers 10 business questions in Power BI and Tableau.

DAMG 7370, Northeastern University, Fall 2026.
Team: Deep Prajapati (github.com/deep25lelouch) and Sahil (github.com/sahilk710).

## Architecture

    Volume (raw/)  ->  Parquet (all strings)  ->  Bronze (Delta, as-is + audit columns)
        ->  Silver (DQX checks, standardize, factor mapping, quarantine, union of 3 cities)
        ->  Gold (star schema: fact_crash, bridge tables, dimensions)
        ->  BI (Power BI and Tableau, reading Gold only)

Platform: Databricks Free Edition (serverless), Unity Catalog, Delta Lake, DQX. Gold stays in Databricks.

## Source data

| City | File | Records | Columns |
|---|---|---|---|
| New York | NY_Motor_Vehicle_Collisions_-_Crashes_20240326.tsv | 2,075,427 | 29 |
| Chicago | Chicago_Traffic_Crashes_-_Crashes_20240326.tsv | 817,723 | 48 |
| Austin | Austin_Crash_Report_Data_-_Crash_Level_Records_20240326.tsv | 147,750 | 54 |
| Mapping | Contributing Factor Mapping.xlsx | 85 rows | 5 |

Raw files are not stored in this repo. They live in the Unity Catalog volume `crash_lakehouse.bronze.landing/raw`.

## Unity Catalog layout

| Object | Name |
|---|---|
| Catalog | crash_lakehouse |
| Schemas | bronze, silver, gold, ops |
| Volume | crash_lakehouse.bronze.landing (raw/, parquet/) |
| Bronze | nyc_crashes, chicago_crashes, austin_crashes, factor_mapping |
| Silver | crash_unified, crash_quarantine |
| Gold | fact_crash, bridge_crash_factor, dim_* |
| Ops | check_results, pipeline_runs |

## Repository layout

| Folder | Contents |
|---|---|
| config/ | project_config: shared names, expected counts and helpers used by every notebook |
| 00_setup/ | Catalog, schemas, volume and ops tables |
| 01_bronze/ | Raw to Parquet, Parquet to Bronze, record reconciliation |
| 02_silver/ | DQX profiling, factor mapping fixes, standardization, DQX rules, quarantine, merge |
| 03_gold/ | Dimensions, fact and bridge tables, Gold checks |
| orchestration/ | Databricks Job that runs the notebooks in order |
| bi/ | Power BI and Tableau workbooks |
| docs/ | Data model, design answers, mapping change log, report |

## How to run

1. Run `00_setup/00_setup_catalog_volume` and upload the four source files to the volume's raw/ folder as the notebook describes.
2. Run the notebooks in folder and number order (01, 02, ... 09), or run the Job in orchestration/.
3. Every notebook starts with `%run ../config/project_config`. On a new workspace, only `CATALOG` in that file may need changing.

## Key design decisions

- Grain: one row per crash. Contributing factors sit in a bridge table because a crash can list several.
- Crash key: city prefix plus the source id (NYC, CHI, AUS), unique across cities.
- Missing values map to an Unknown member with key -1 in every dimension, never null keys.
- Dimensions are SCD Type 1: they are reference classifications, the data is one historical snapshot, and mapping corrections must apply to all crashes. The mapping change log and Delta history keep the audit trail.
- No data a city lacks is invented: Chicago has no pedestrian/cyclist/motorist counts, New York has no speed limits, and New York severity is derived from its counts.

## Status

- [ ] Phase 1: Model design
- [x] Phase 2: Volume and Bronze (3,040,900 records reconciled; NYC multi-line record handled)
- [ ] Phase 3: Silver with DQX
- [ ] Phase 4: Gold
- [ ] Phase 5: BI
- [ ] Phase 6: Report