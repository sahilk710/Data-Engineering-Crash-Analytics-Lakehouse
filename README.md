# Multi-City Traffic Crash Analytics Lakehouse

![Databricks](https://img.shields.io/badge/Databricks-Free%20Edition-FF3621?logo=databricks&logoColor=white) ![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white) ![Apache Spark](https://img.shields.io/badge/PySpark-E25A1C?logo=apachespark&logoColor=white) ![Delta Lake](https://img.shields.io/badge/Delta%20Lake-003366) ![DQX](https://img.shields.io/badge/DQX-0.17.2-64748B) ![SQL](https://img.shields.io/badge/SQL-336791) ![Tableau](https://img.shields.io/badge/Tableau-Dashboards-E97627) ![Navicat](https://img.shields.io/badge/Navicat-Data%20Model-2F6DB5) ![Graphviz](https://img.shields.io/badge/Graphviz-Diagrams-555555)

An end-to-end data engineering lakehouse that integrates **3.04 million traffic crash records** from New York, Chicago and Austin into a governed, validated dimensional model for comparative road-safety analytics. The pipeline preserves the original data, harmonizes incompatible city reporting conventions, applies data-quality rules, and answers ten road-safety questions in one Tableau workbook built on the Gold star schema.

**Course:** DAMG 7370 · Northeastern University · Fall 2026  
**Team:** [Sahil Kasliwal](https://github.com/sahilk710) · [Deep Prajapati](https://github.com/deep25lelouch)  
**Status:** Complete for submission (December 13, 2026). Bronze, Silver and Gold notebooks run end to end with every check passing; the Gold model is designed in Navicat; the Tableau workbook answers all ten business questions; the final report is in [`docs/report/`](docs/report/). A Databricks Job for one-click reruns is optional and not yet built (see [Orchestration](#orchestration)).

## Engineering highlights

| Metric | Result |
|---|---:|
| Source crash records | 3,040,900 |
| Validated Silver crash records | 3,039,081 |
| Quarantined records retained for investigation | 1,819 |
| Silver retention rate | 99.94% |
| Gold crash facts (`fact_crash` = Silver unified) | 3,039,081 |
| Crashes in the 2015–2023 BI view | 2,472,904 |
| Gold dimensions | 5 (date, time, city, severity, factor) |
| Silver validation checks | 169 (03: 24, 04: 19, 05: 47, 06: 79) |
| Gold validation checks | 117 (07: 29, 08: 46, 09: 42) |
| Injuries / deaths, 2015–2023 view | 733,123 / 4,126 |
| Fatal crashes, 2015–2023 view | 3,925 |

> These are dataset and execution metrics, not claims of measured performance improvement. Assumptions and known data limits are listed under [Business intelligence](#business-intelligence).

## Contents

- [Business problem](#business-problem)
- [Architecture](#architecture)
- [Technology stack](#technology-stack)
- [Source data](#source-data)
- [Pipeline implementation](#pipeline-implementation)
- [Gold dimensional model](#gold-dimensional-model)
- [Data quality and reconciliation](#data-quality-and-reconciliation)
- [Business intelligence](#business-intelligence)
- [Repository and execution](#repository-structure)
- [Orchestration](#orchestration) and [final report](#final-report)

## Business problem

Each city publishes crash-level data using different identifiers, timestamp formats, casualty definitions, severity scales and contributing-factor classifications. Directly combining these files would produce misleading comparisons and potentially double-count crashes or casualties.

The project aims to establish a single, explainable data model that:

- preserves raw source records and their lineage;
- standardizes the meaning, not only the names, of common attributes;
- separates critical data defects from noncritical missing information;
- supports consistent analysis across complete calendar years;
- serves BI from one set of Gold tables, avoiding conflicting business logic.

## Architecture

![End-to-end lakehouse architecture](docs/diagrams/architecture.svg)

*Solid arrows represent the processing path from source files to the Tableau workbook and report; dashed arrows are audit logging and the BI year filter.*

The Medallion Architecture separates ingestion (Bronze), data harmonization and validation (Silver), and dimensional analytics (Gold). Gold stays in Databricks (Unity Catalog Delta tables) rather than being copied to Snowflake: the data never leaves the governed catalog, the ops audit trail covers every layer, and Tableau reads the same governed tables. The `ops` schema captures execution and quality evidence across layers.

## Technology stack

| Technology | Purpose in this project |
|---|---|
| Databricks Free Edition | Serverless notebook execution and integrated lakehouse environment |
| Apache Spark / PySpark | Distributed parsing, transformations, joins, aggregation and validation |
| Python | Notebook logic, mapping normalization and configuration helpers |
| Spark SQL | Catalog operations, reconciliation and analytical queries |
| Apache Parquet | Columnar staging format for raw-to-Bronze processing |
| Delta Lake | Transactional table storage and version history, subject to retention |
| Unity Catalog | Catalog, schemas, managed tables, volumes and access management |
| Databricks Labs DQX | Data profiling and declarative error/warning checks; tested version 0.17.2 |
| pandas / openpyxl | Read the Excel mapping workbook as text |
| Git / GitHub | Version control, notebook collaboration and reproducibility |
| Graphviz | Architecture and dimensional-model diagrams; editable DOT source included |
| Navicat | Gold dimensional model (`docs/model/`), reverse-engineered from the DDL |
| Tableau Desktop | One workbook with 12 views on 4 dashboards plus a sources and assumptions page |
| Databricks Jobs | Optional one-click orchestration of notebooks 00–09 (not yet built) |

## Source data

| City / reference | Source file | Records | Source columns | Observed coverage |
|---|---|---:|---:|---|
| New York | `NY_Motor_Vehicle_Collisions_-_Crashes_20240326.tsv` | 2,075,427 | 29 | Jul 2012–Mar 2024 |
| Chicago | `Chicago_Traffic_Crashes_-_Crashes_20240326.tsv` | 817,723 | 48 | Mar 2013–Mar 2024 |
| Austin | `Austin_Crash_Report_Data_-_Crash_Level_Records_20240326.tsv` | 147,750 | 54 | Mar 2014–Mar 2024 |
| Reference | `Contributing Factor Mapping.xlsx` | 85 | 5 | Single supplied snapshot |

The original files are provided through the course and are not stored in Git. Upload them to `/Volumes/crash_lakehouse/bronze/landing/raw/`. The source workbook has 85 reference codes, not 85 crash records. The common full-year analysis period is **2015–2023**. Silver preserves valid records outside this window.

## Pipeline implementation

### 00 — Shared configuration and setup

`config/project_config` centralizes catalog/schema names, source-file contracts, expected counts, valid date boundaries, analysis years, the Unknown key (`-1`) and audit helpers. Setup creates the catalog, `bronze`, `silver`, `gold`, `ops` schemas, and the `landing` volume with raw and Parquet directories. `IF NOT EXISTS` operations make the setup safe to rerun where applicable.

### 01–02 — Bronze: preserve the source

| Notebook | Responsibility |
|---|---|
| `00_setup_catalog_volume` | Create and verify storage, governance and audit objects |
| `01_raw_to_parquet` | Parse TSV/Excel inputs as strings, validate counts and stage Parquet |
| `02_parquet_to_bronze` | Write four Bronze Delta tables and reconcile source records |

- TSV parsing uses a tab separator and disables type inference. Only spaces in source column names are replaced with underscores; business-level cleaning is deferred to Silver.
- NYC contains a quoted street value with an embedded newline. Multiline parsing preserves that record rather than splitting it into two. Parsed row counts, rather than physical line counts, are authoritative.
- Austin's embedded JSON text requires appropriate quote/escape handling.
- The mapping workbook is read as text using pandas/openpyxl, preserving source meanings and handling its trailing-space header (`Austin_` after renaming).
- Bronze adds `_source_file`, `_ingest_ts` and `_batch_id` for lineage.

**Result:** 3,040,900 crash records reconciled against source expectations. The reference workbook is ingested independently.

### 03–06 — Silver: clean, harmonize and validate

| Notebook | Implementation | Passed checks |
|---|---|---:|
| `03_data_profiling` | Full-source DQX profiling with explicit row limits, plus PySpark verification | 24 |
| `04_factor_mapping` | Normalize aliases, verify source categories, apply 8 documented corrections, write a unique city-specific lookup | 19 |
| `05_standardize` | Harmonize three schemas, timestamps, casualty counts, severity, factor arrays and Chicago's date-estimated flag | 47 |
| `06_silver_dqx_merge` | Apply DQX (8 error + 8 warning rules, 2 of them our own), split, union and reconcile | 79 |
| **Total** | | **169** |

#### Profiling and factor mapping

The profiling phase establishes data-driven validation rules. Examples include 645,746 NYC records with missing boroughs, Chicago's unusual speed limits and Austin's 36,104 `-1` speed-limit sentinels. These problems do not all warrant discarding the crash.

The supplied 85-row workbook becomes a 166-row `silver.factor_lookup` (85 Austin entries, 40 Chicago entries and 41 NYC entries). Lookup normalization handles case and whitespace, expands only supported aliases, and preserves punctuation within genuine labels. Unmatched factors are not assigned invented meanings. Lookup keys are checked for uniqueness to prevent join fan-out.

| Mapping result | Value |
|---|---:|
| NYC factor occurrence coverage | 35.7% (1,434,600 / 4,013,123) |
| Chicago factor occurrence coverage | 100% (1,635,446 / 1,635,446) |
| Lookup rows | 166 |

Occurrence coverage differs from distinct-category coverage; frequent unmapped NYC labels make factor comparisons particularly sensitive to missing information.

**Mapping corrections.** The workbook's New York column files eight NYC values under codes whose descriptions state a different cause. Each is re-pointed to the existing workbook code that states the same cause, and every change is written to `silver.factor_mapping_changes`. Corrected values stay mapped, so coverage and crash counts do not change.

| NYC value | Workbook code | Corrected code |
|---|---|---|
| Drugs (illegal) | 42 Fire in Vehicle | 68 Intoxicated - Drug |
| Failure to Yield Right-of-Way | 23 Failed to Drive in Single Lane | 126 FAILING TO YIELD RIGHT-OF-WAY |
| Passenger Distraction | 59 Pedestrian FTYROW to Vehicle | 19 Distraction in Vehicle |
| Other Electronic Device | 78 Failed to slow or move over for emergency lights | 123 DISTRACTION - OTHER ELECTRONIC DEVICE |
| Using On Board Navigation Device | 78 (same cell) | 123 DISTRACTION - OTHER ELECTRONIC DEVICE |
| Passing Too Closely | 58 Passed on Shoulder | 53 Overtake and Pass Insufficient Clearance |
| Unsafe Lane Changing | 65 Turned Improperly - Wrong Lane | 4 Changed Lane when Unsafe |
| Shoulders Defective/Improper | 79 Drove on improved shoulder | 130 Pavement Defective |

#### City-specific standardization

| Concept | NYC | Chicago | Austin |
|---|---|---|---|
| Crash identifier | `COLLISION_ID` | `CRASH_RECORD_ID` | `crash_id` |
| Timestamp | `CRASH_DATE` + `CRASH_TIME` | `CRASH_DATE` | `crash_date` |
| Nonfatal injuries | `NUMBER_OF_PERSONS_INJURED` | `INJURIES_TOTAL - INJURIES_FATAL` | `tot_injry_cnt` |
| Deaths | `NUMBER_OF_PERSONS_KILLED` | `INJURIES_FATAL` | `death_cnt` |
| Severity | Derived from casualty counts | Mapped injury label | Mapped numeric code |
| Posted speed limit | Not published | `POSTED_SPEED_LIMIT` | `crash_speed_limit` |
| Factors | Up to five reported vehicle factors | Primary and secondary cause | Two numeric factor IDs |

`crash_key` combines the city prefix with the source identifier (e.g., `NYC_4455765`). Timestamps use tolerant parsing and local-clock semantics (`TIMESTAMP_NTZ`). Invalid speed and coordinate values are normalized to null and flagged, rather than treated as real measurements. Factor arrays preserve multiple mapped contributing factors at the one-crash grain. City-specific fields unavailable at source remain unavailable rather than being imputed as zero.

The three intermediate `std_*_crashes` tables use a common 15-column schema (including `street_name` and Chicago's `date_estimated`). All 3,040,900 rows survive standardization, and zero parsed crash timestamps are null in the reported run.

#### DQX quality gate

A five-row smoke test verifies the installed DQX behavior before running on the full dataset, including duplicate handling and the fact that a SQL expression returning null can pass. Dedicated null checks address that behavior.

| Critical error rule | Action |
|---|---|
| `crash_key_present`, `crash_key_unique` | Quarantine missing or duplicate identifiers |
| `crash_ts_present`, `crash_ts_in_window` | Quarantine missing or out-of-contract timestamps |
| `persons_injured_present`, `persons_killed_present` | Quarantine missing core measures |
| `casualties_non_negative` | Quarantine impossible casualty values |
| `deaths_are_fatal` | Quarantine inconsistent fatal severity |

Warnings retain the crash and record boolean flags: `warn_invalid_coords`, `warn_coords_outside_city`, `warn_invalid_speed`, `warn_unmapped_primary`, `warn_empty_factor_codes`, `warn_missing_borough`, `warn_midnight_time` and `warn_date_estimated`. Speed warnings apply only to Chicago/Austin; borough warnings only to NYC; the estimated-date warning only to Chicago. The counts of the three newest flags are recounted with plain Spark and must equal the DQX totals.

| Own rule (from profiling) | Level | Evidence | Why it matters |
|---|---|---|---|
| `time_not_midnight`: time is exactly 00:00:00 | warn | raw files: NYC 20,754, Chicago 2,100, Austin 175; far above any other single minute | a default time, not a real one; hour views (questions 4 and 8) can exclude it |
| `date_not_estimated`: Chicago `CRASH_DATE_EST_I` = 'Y' | warn | DQX profiler proposed a rule on this column; 53,267 Chicago crashes | the police estimated the date/time, which weakens day and hour analysis | Quarantine retains DQX error/warning arrays for diagnosis. No crash is permanently removed by this quality gate.

### 07–09 — Gold: model and verify

| Notebook | Implementation | Passed checks |
|---|---|---:|
| `07_dimensions` | Generate five dimensions with Unknown members: calendar 2012–2024, 24 hours, severity, factor (with groups), city | 29 |
| `08_facts` | Resolve keys for every unified crash, build `fact_crash` and the factor bridge with full coverage | 46 |
| `09_gold_verification` | Re-prove the brief's five Gold checks (row count, totals per city, orphans, uniqueness, coverage) and the BI star joins | 42 |
| **Total** | | **117** |

`fact_crash` holds every validated crash, as the brief's row-count check requires (`fact_crash` rows = `silver.crash_unified` rows). The "use 2015 to 2023 for year views" rule is applied in BI through `dim_date.is_analysis_year`, so partial first years and the three-month 2024 fragment stay queryable without distorting year comparisons. `08_facts` proves that this filter reproduces the previously verified 2015–2023 figures exactly (2,472,904 crashes, 733,123 injured, 4,126 killed, 3,925 fatal crashes). Small dimensions are broadcast in joins. No performance benchmark is claimed.

## Gold dimensional model

![Gold dimensional model (Navicat)](docs/model/crash_lakehouse_gold_model.svg)

Designed in Navicat: the model file is `docs/model/crash_lakehouse_gold_model.ndm2`, with a PDF export next to it. The DDL it was reverse-engineered from is `docs/model/crash_lakehouse_gold_model.sql`; column names, order and keys match `crash_lakehouse.gold` exactly. Column types, Unknown members and the five Phase 1 design answers are in [`docs/design_answers.md`](docs/design_answers.md).

| Table | Grain | Rows | Purpose |
|---|---|---:|---|
| `dim_date` | One calendar day or Unknown | 4,750 | Complete 2012–2024 calendar (4,749 days + Unknown); `is_analysis_year` marks 2015–2023 |
| `dim_time` | One hour of the day or Unknown | 25 | Hours 0–23 from the parsed timestamp, `hour_label`, `day_part` |
| `dim_city` | One city or Unknown | 4 | NYC, Chicago, Austin |
| `dim_severity` | One severity member | 7 | Detailed severity and the brief's four-level `severity_group` |
| `dim_factor` | One reference code or UNMAPPED | 86 | 85 workbook codes + Unknown, with `factor_group` (13 groups) and `is_informative` |
| `fact_crash` | One crash | 3,039,081 | Event measures and dimensional keys |
| `bridge_crash_factor` | One distinct crash-factor pair | see `ops.check_results` | Many-to-many contributing factors; a crash with no mapped factor has one `-1` row |

`crash_key` is a degenerate dimension retained directly in the fact. `date_key`, `time_key`, `city_key`, `severity_key` and `primary_factor_key` reference their dimensions. The same factor dimension serves two roles: primary factor on the fact and all contributing factors through the bridge. Relationships are logical; `09_gold_verification` proves key integrity rather than relying on physical constraints.

`factor_group` is a documented team grouping of the 85 workbook codes by their workbook description (for example Alcohol / Drugs = codes 45, 67, 68). It adds no data to any crash. `is_informative` is false for code 101 ("other", where Chicago's `NOT APPLICABLE` maps), code 132 (`UNABLE TO DETERMINE`) and the Unknown member, so factor rankings can exclude them.

### Unknown members and SCD strategy

Each dimension contains a `-1` Unknown member, preventing missing dimension keys from silently excluding a fact during an inner join. This convention applies to dimension keys, not casualty measurements or coordinates. In the 2015–2023 view, 656,353 primary factor keys are Unknown.

**SCD Type 1** is the chosen strategy for mutable reference descriptions: corrections replace earlier descriptions while preserving stable keys. The source is a single historical reference snapshot, with no business-effective dates for Type 2 versions. Calendar attributes are immutable (Type 0-like). Current notebooks rebuild deterministic reference tables; a separately tested incremental SCD merge is not claimed. Delta version history and the mapping change log serve technical audit purposes, not Type 2 business history.

### Bridge design and aggregation safety

Factor arrays are exploded and repeated `(crash_key, factor_key)` combinations are deduplicated: the same code listed twice for one crash is one contribution. A crash with no mapped factor gets exactly one `(crash_key, -1)` row, so every crash has at least one bridge row (the brief's coverage check) and no crash carries both `-1` and a real factor. In the 2015–2023 view, 1,843,814 crashes have at least one mapped factor (2,424,473 mapped pairs before the 04 corrections; the corrected count is logged as `window_bridge_mapped_pairs`). Use `COUNT(DISTINCT crash_key)` for factor-based crash counts and the fact table alone for injuries/deaths: joining fact to bridge and then summing multiplies a crash's casualties by its number of factors.

## Data quality and reconciliation

| City | Bronze | Silver unified | Quarantine | Gold `fact_crash` | of which 2015–2023 |
|---|---:|---:|---:|---:|---:|
| NYC | 2,075,427 | 2,075,390 | 37 | 2,075,390 | 1,545,466 |
| Chicago | 817,723 | 815,943 | 1,780 | 815,943 | 792,870 |
| Austin | 147,750 | 147,748 | 2 | 147,748 | 134,568 |
| **Total** | **3,040,900** | **3,039,081** | **1,819** | **3,039,081** | **2,472,904** |

```text
Bronze = Silver unified + quarantine
3,040,900 = 3,039,081 + 1,819

Silver unified = Gold fact_crash (one fact row per validated crash)
3,039,081 = 3,039,081
```

`09_gold_verification` re-proves the brief's five Gold checks on the live tables: row count per city, injured and killed totals per city (Gold = Silver), zero orphan fact or bridge keys, unique dimension keys and bridge pairs, and full bridge coverage. A star join through all five dimensions keeps every fact row. Quarantine errors were missing casualty measures. Warnings may overlap; they are not disjoint counts.

`ops.check_results` records expected/actual results by batch. `ops.pipeline_runs` tracks notebook runs and statuses. Failed attempts remain part of the audit trail. Full-refresh writes are intentional for reproducible derived tables; pre-write schema/count assertions and post-write reconciliation reduce replacement risk. Raw/Bronze remain the source of truth.

## Business intelligence

One Tableau workbook, [`bi/Crash_Analytics_Dashboard.twbx`](bi/) (PDF export: [`bi/Crash_Analytics_Dashboard.pdf`](bi/)), answers the ten questions from the Gold tables only. It holds 12 views on 4 dashboards (trends and severity; when; why; where and speed) plus a final page with sources, limits and three assumptions. Every number below was cross-checked against an independent query of the Gold extract.

| # | Business question | Finding |
|---|---|---|
| 1 | Annual crashes 2015–2023, and 2020 (index 2019 = 100) | 2020 fell to 53 (New York), 78 (Chicago), 74 (Austin); by 2023 Chicago recovered to 94, Austin 77, New York kept falling to 46 |
| 2 | Share of crashes with an injury or a death | Austin 44.2%, New York 23.9%, Chicago 14.7% |
| 3 | People killed per year and per 1,000 crashes | Deaths did not fall with crash counts; New York rose from 1.15 (2019) to 2.84 (2023) per 1,000 crashes; Austin is highest every year (peak 8.66 in 2021) |
| 4 | Day of week by hour, and fatal crashes | All crashes peak Friday 4–5pm; fatal crashes peak Sunday 1–4am |
| 5 | Riskiest months | May to October above winter in Chicago and New York; October high in all three |
| 6 | Top 10 contributing factors per city | Driver Inattention leads New York and Austin; Failing to Yield leads Chicago |
| 7 | Factor groups with the highest injury or fatal share | Pedestrian or cyclist actions 75.5%, then disregarded traffic controls 37.8% |
| 8 | Alcohol or drug crashes, weekday vs weekend | Weekdays peak at 11pm; weekends peak at 3–4am |
| 9 | Where crashes concentrate | Belt Parkway, Western Ave and IH0035 top their cities; 33.6% of New York crashes have no borough |
| 10 | Speed limit bands vs fatal share | Austin rises from 0.23% (20 mph or less) to 0.84% (51+); Chicago rises to 0.39% at 41–50 |

Assumptions used in every view: (1) year views use 2015–2023 and Chicago starts in 2018, because its source covers only some police districts until September 2017; (2) crash times of exactly 00:00 are treated as unknown and excluded from the hour views; (3) a crash counts once per contributing factor, so factor totals exceed crash counts. Field choices and the rules each view follows are in [`bi/README.md`](bi/README.md).

Validation query for dashboard totals (2015–2023 view):

```sql
SELECT c.city_name,
       s.severity_group,
       COUNT(*)               AS crash_count,
       SUM(f.persons_injured) AS persons_injured,
       SUM(f.persons_killed)  AS persons_killed
FROM crash_lakehouse.gold.fact_crash f
JOIN crash_lakehouse.gold.dim_city     c ON f.city_key = c.city_key
JOIN crash_lakehouse.gold.dim_severity s ON f.severity_key = s.severity_key
JOIN crash_lakehouse.gold.dim_date     d ON f.date_key = d.date_key
WHERE d.is_analysis_year
GROUP BY c.city_name, s.severity_group;
```

## Unity Catalog layout

| Object | Name / contents |
|---|---|
| Catalog | `crash_lakehouse` |
| Volume | `crash_lakehouse.bronze.landing` (`raw/`, `parquet/`) |
| Bronze | `nyc_crashes`, `chicago_crashes`, `austin_crashes`, `factor_mapping` |
| Silver | `factor_lookup`, `factor_mapping_changes`, `std_nyc_crashes`, `std_chicago_crashes`, `std_austin_crashes`, `crash_unified`, `crash_quarantine` |
| Gold | `dim_date`, `dim_time`, `dim_city`, `dim_severity`, `dim_factor`, `fact_crash`, `bridge_crash_factor` |
| Ops | `check_results`, `pipeline_runs` |

## Repository structure

```text
Data-Engineering-Crash-Analytics-Lakehouse/
├── config/
│   └── project_config
├── 00_setup/
│   └── 00_setup_catalog_volume
├── 01_bronze/
│   ├── 01_raw_to_parquet
│   └── 02_parquet_to_bronze
├── 02_silver/
│   ├── 03_data_profiling
│   ├── 04_factor_mapping
│   ├── 05_standardize
│   └── 06_silver_dqx_merge
├── 03_gold/
│   ├── 07_dimensions
│   ├── 08_facts
│   └── 09_gold_verification
├── orchestration/           # Databricks Job design (optional)
├── bi/                      # Tableau workbook (.twbx) and dashboard PDF
├── docs/                    # Model, design decisions and final report
│   ├── report/              # Final report (PDF)
│   ├── diagrams/            # Architecture diagram (Graphviz DOT + SVG + PNG)
│   └── model/               # Navicat model (.ndm2), DDL (.sql, .db), exported diagram (.svg, .pdf)
└── README.md
```

Notebook names are shown without file extensions. Existing folder READMEs and notebooks should be preserved when adding this documentation bundle.

## How to run

1. Obtain authorized access to a Databricks workspace with Unity Catalog and serverless compute; link your own GitHub credential to the private project repository.
2. Clone the repository into a Databricks Git folder. Review `config/project_config` and change `CATALOG` if your workspace requires a different catalog name.
3. Run `00_setup_catalog_volume`. Upload the four original source files to the raw volume directory and verify file checks.
4. Run `01_raw_to_parquet` and `02_parquet_to_bronze` in order. Confirm Bronze reconciliation before proceeding.
5. Run Silver notebooks `03` through `06` in order. Each loads shared configuration via `%run ../config/project_config`. Verify DQX dependencies and check outputs.
6. Run Gold notebooks `07` through `09` in order. Verify all run/check records and final counts.
7. Open `bi/Crash_Analytics_Dashboard.twbx` in Tableau Desktop 2026.1 or newer; it carries a Gold extract. To refresh it, connect to the workspace's SQL warehouse with the Databricks connector (Databricks ODBC driver required) and refresh the extract.

The notebooks pin DQX 0.17.2 (`%pip install databricks-labs-dqx==0.17.2`). The full pipeline ran top to bottom on December 13, 2026, and Tableau connected to Gold through the Serverless Starter SQL warehouse. Never commit access tokens, cloud credentials or local secrets to GitHub.

### Regenerate the architecture diagram

Install Graphviz locally (macOS example: `brew install graphviz`), then run from the repository root:

```bash
dot -Tsvg docs/diagrams/architecture.dot -o docs/diagrams/architecture.svg
dot -Tpng -Gdpi=120 docs/diagrams/architecture.dot -o docs/diagrams/architecture.png
```

## Orchestration

Not required by the brief and not yet built. The design is a Databricks Job with one task per notebook, `00 → 01 → … → 09`, on serverless compute. Each notebook ends with `assert failed == 0`, so the Job stops at the first failed check and later layers are never rebuilt from bad input. Because derived tables use full-refresh writes, a rerun after new source files land rebuilds every layer and re-runs every check; overlapping runs should be serialized (max concurrent runs = 1). See [`orchestration/README.md`](orchestration/README.md).

## Final report

The 2–3 page report is [`docs/report/Final_Report.pdf`](docs/report/). It covers the pipeline and reconciliation, the dimensional model and the five design answers, the DQX rules (including the two own rules), the choice to keep Gold in Databricks, the findings for all ten questions, and the three key assumptions, with the Navicat model and dashboards in an appendix.



## References

- Course brief: *Crash Analytics Lakehouse Project — DAMG 7370* (provided through Northeastern Canvas).
- [Databricks documentation](https://docs.databricks.com/)
- [Apache Spark documentation](https://spark.apache.org/docs/latest/)
- [Delta Lake documentation](https://docs.delta.io/)
- [Databricks Labs DQX](https://github.com/databrickslabs/dqx)
- [Graphviz documentation](https://graphviz.org/documentation/)

Academic project for Northeastern University. Source datasets retain their original terms; no new redistribution license is asserted.
