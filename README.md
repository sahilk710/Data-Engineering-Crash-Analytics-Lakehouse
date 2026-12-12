# Multi-City Traffic Crash Analytics Lakehouse

![Databricks](https://img.shields.io/badge/Databricks-Free%20Edition-FF3621?logo=databricks&logoColor=white) ![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white) ![Apache Spark](https://img.shields.io/badge/PySpark-E25A1C?logo=apachespark&logoColor=white) ![Delta Lake](https://img.shields.io/badge/Delta%20Lake-003366) ![DQX](https://img.shields.io/badge/DQX-0.17.2-64748B) ![SQL](https://img.shields.io/badge/SQL-336791) ![Tableau](https://img.shields.io/badge/Tableau-Planned-E97627) ![Power BI](https://img.shields.io/badge/Power%20BI-Planned-F2C811) ![Graphviz](https://img.shields.io/badge/Graphviz-Diagrams-555555)

An end-to-end data engineering lakehouse that integrates **3.04 million traffic crash records** from New York, Chicago and Austin into a governed, validated dimensional model for comparative road-safety analytics. The pipeline preserves the original data, harmonizes incompatible city reporting conventions, applies data-quality rules, and produces a shared analytical foundation for planned Tableau and Power BI dashboards.

**Course:** DAMG 7370 · Northeastern University · Fall 2026  
**Team:** [Sahil Kasliwal](https://github.com/sahilk710) · [Deep Prajapati](https://github.com/deep25lelouch)  
**Status:** Bronze, Silver and Gold notebooks implemented and run; BI, orchestration and final report pending. Results below reflect the supplied December 11, 2026 execution records (Boston time).

## Engineering highlights

| Metric | Result |
|---|---:|
| Source crash records | 3,040,900 |
| Validated Silver crash records | 3,039,081 |
| Quarantined records retained for investigation | 1,819 |
| Silver retention rate | 99.94% |
| Gold crash facts (2015–2023) | 2,472,904 |
| Distinct crash-factor associations | 2,424,473 |
| Gold dimensions | 4 |
| Silver validation checks passed | 152 / 152 |
| Gold validation checks passed | 68 / 68 |
| Injuries / deaths in Gold analysis window | 733,123 / 4,126 |
| Fatal crashes in Gold analysis window | 3,925 |

> These are dataset and execution metrics, not claims of measured performance improvement. Passing the implemented checks does not establish that every assignment requirement has been met; see [limitations and completion checklist](#limitations-and-completion-checklist).

## Contents

- [Business problem](#business-problem)
- [Architecture](#architecture)
- [Technology stack](#technology-stack)
- [Source data](#source-data)
- [Pipeline implementation](#pipeline-implementation)
- [Gold dimensional model](#gold-dimensional-model)
- [Data quality and reconciliation](#data-quality-and-reconciliation)
- [Business intelligence](#business-intelligence-planned)
- [Repository and execution](#repository-structure)
- [Limitations and completion checklist](#limitations-and-completion-checklist)

## Business problem

Each city publishes crash-level data using different identifiers, timestamp formats, casualty definitions, severity scales and contributing-factor classifications. Directly combining these files would produce misleading comparisons and potentially double-count crashes or casualties.

The project aims to establish a single, explainable data model that:

- preserves raw source records and their lineage;
- standardizes the meaning, not only the names, of common attributes;
- separates critical data defects from noncritical missing information;
- supports consistent analysis across complete calendar years;
- serves both BI tools from the same Gold tables, avoiding conflicting business logic.

## Architecture

![End-to-end lakehouse architecture](docs/diagrams/architecture.svg)

*Solid arrows represent the implemented processing path. Dashed downstream BI/report paths are planned; dashed audit and exclusion paths represent supporting flows.*

The Medallion Architecture separates ingestion (Bronze), data harmonization and validation (Silver), and dimensional analytics (Gold). Gold remains in Databricks rather than being exported to a separate warehouse. The `ops` schema captures execution and quality evidence across layers.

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
| Tableau | Planned interactive road-safety dashboard (Sahil) |
| Microsoft Power BI | Planned interactive road-safety dashboard (Deep) |
| Databricks Jobs | Planned dependency-based notebook orchestration |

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
| `04_factor_mapping` | Normalize aliases, verify source categories, write a unique city-specific lookup | 14 |
| `05_standardize` | Harmonize three schemas, timestamps, casualty counts, severity and factor arrays | 44 |
| `06_silver_dqx_merge` | Apply DQX, split errors and warnings, union city tables and reconcile outputs | 70 |
| **Total** | | **152** |

#### Profiling and factor mapping

The profiling phase establishes data-driven validation rules. Examples include 645,746 NYC records with missing boroughs, Chicago's unusual speed limits and Austin's 36,104 `-1` speed-limit sentinels. These problems do not all warrant discarding the crash.

The supplied 85-row workbook becomes a 166-row `silver.factor_lookup` (85 Austin entries, 40 Chicago entries and 41 NYC entries). Lookup normalization handles case and whitespace, expands only supported aliases, and preserves punctuation within genuine labels. Unmatched factors are not assigned invented meanings. Lookup keys are checked for uniqueness to prevent join fan-out.

| Mapping result | Value |
|---|---:|
| NYC factor occurrence coverage | 35.7% (1,434,600 / 4,013,123) |
| Chicago factor occurrence coverage | 100% (1,635,446 / 1,635,446) |
| Lookup rows | 166 |

Occurrence coverage differs from distinct-category coverage; frequent unmapped NYC labels make factor comparisons particularly sensitive to missing information. The supplied code 42 association (`Drugs (illegal)` → `Fire in Vehicle`) is a documented semantic inconsistency, not silently corrected.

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

The three intermediate `std_*_crashes` tables use a common 13-column schema. All 3,040,900 rows survive standardization, and zero parsed crash timestamps are null in the reported run.

#### DQX quality gate

A five-row smoke test verifies the installed DQX behavior before running on the full dataset, including duplicate handling and the fact that a SQL expression returning null can pass. Dedicated null checks address that behavior.

| Critical error rule | Action |
|---|---|
| `crash_key_present`, `crash_key_unique` | Quarantine missing or duplicate identifiers |
| `crash_ts_present`, `crash_ts_in_window` | Quarantine missing or out-of-contract timestamps |
| `persons_injured_present`, `persons_killed_present` | Quarantine missing core measures |
| `casualties_non_negative` | Quarantine impossible casualty values |
| `deaths_are_fatal` | Quarantine inconsistent fatal severity |

Warnings retain the crash and record boolean flags: `warn_invalid_coords`, `warn_invalid_speed`, `warn_unmapped_primary`, `warn_empty_factor_codes`, and `warn_missing_borough`. Speed warnings apply only to Chicago/Austin; borough warnings apply only to NYC. Quarantine retains DQX error/warning arrays for diagnosis. No crash is permanently removed by this quality gate.

### 07–09 — Gold: model and verify

| Notebook | Implementation | Passed checks |
|---|---|---:|
| `07_dimensions` | Generate four conformed dimensions with Unknown members | 20 |
| `08_facts` | Filter complete years, resolve keys, build crash fact and distinct factor bridge | 28 |
| `09_gold_verification` | Verify lineage counts, measures, relationships and sample analytical joins | 20 |
| **Total** | | **68** |

Gold uses 2015–2023 to avoid comparing incomplete opening/closing years. The 566,177 valid out-of-window records remain available in Silver. The fact preserves casualty measures and assigns dimension keys, using broadcast joins for small dimensions where appropriate. No performance benchmark is claimed.

## Gold dimensional model

![Implemented Gold star schema](docs/diagrams/star-schema.svg)

| Table | Grain | Rows | Purpose |
|---|---|---:|---|
| `dim_date` | One calendar day or Unknown | 3,288 | Complete 2015–2023 calendar (3,287 days + Unknown) |
| `dim_city` | One city or Unknown | 4 | NYC, Chicago, Austin |
| `dim_severity` | One severity member | 7 | Detailed severity and common severity group |
| `dim_factor` | One reference code or UNMAPPED | 86 | 85 standardized codes + Unknown |
| `fact_crashes` | One crash | 2,472,904 | Event measures and dimensional keys |
| `bridge_crash_factor` | One distinct mapped crash-factor pair | 2,424,473 | Many-to-many contributing factors |

`crash_key` is a degenerate dimension retained directly in the fact. `date_key`, `city_key`, `severity_key` and `primary_factor_key` reference their corresponding dimensions. The same factor dimension serves two analytical roles: primary factor and all contributing factors through the bridge. Relationships shown are logical; validation checks establish key integrity rather than implying physical constraint enforcement.

### Unknown members and SCD strategy

Each dimension contains a `-1` Unknown member, preventing missing dimension keys from silently excluding a fact during an inner join. This convention applies to dimension keys, not casualty measurements or coordinates. In the current Gold fact, 656,353 primary factor keys are Unknown.

**SCD Type 1** is the chosen strategy for mutable reference descriptions: corrections replace earlier descriptions while preserving stable keys. The source is a single historical reference snapshot, with no business-effective dates for Type 2 versions. Calendar attributes are immutable (Type 0-like). Current notebooks rebuild deterministic reference tables; a separately tested incremental SCD merge is not claimed. Delta version history and the mapping change log serve technical audit purposes, not Type 2 business history.

### Bridge design and aggregation safety

Exploding factor arrays yields 2,801,353 elements; deduplicating repeated `(crash_key, factor_key)` combinations yields 2,424,473 associations. 1,843,814 fact crashes have at least one mapped factor. Use `COUNT(DISTINCT crash_key)` for factor-based crash counts and the fact table for total injuries/deaths. A naive fact-to-bridge join can multiply additive casualty measures. The present bridge covers mapped factors only; Unknown bridge coverage remains a completion item.

## Data quality and reconciliation

| City | Bronze | Silver unified | Quarantine | Gold fact | Outside Gold window |
|---|---:|---:|---:|---:|---:|
| NYC | 2,075,427 | 2,075,390 | 37 | 1,545,466 | 529,924 |
| Chicago | 817,723 | 815,943 | 1,780 | 792,870 | 23,073 |
| Austin | 147,750 | 147,748 | 2 | 134,568 | 13,180 |
| **Total** | **3,040,900** | **3,039,081** | **1,819** | **2,472,904** | **566,177** |

```text
Bronze = Silver unified + quarantine
3,040,900 = 3,039,081 + 1,819

Silver unified = Gold fact + outside analysis window
3,039,081 = 2,472,904 + 566,177

Bronze = Gold fact + outside analysis window + quarantine
3,040,900 = 2,472,904 + 566,177 + 1,819
```

Gold verification reported zero orphan keys, zero duplicate bridge pairs and exact preservation of Silver-window injury and death totals. A sample city/severity star join reproduced the fact count. Quarantine errors were missing casualty measures. Warnings may overlap; they are not disjoint counts.

`ops.check_results` records expected/actual results by batch. `ops.pipeline_runs` tracks notebook runs and statuses. Failed attempts remain part of the audit trail. Full-refresh writes are intentional for reproducible derived tables; pre-write schema/count assertions and post-write reconciliation reduce replacement risk. Raw/Bronze remain the source of truth.

## Business intelligence (planned)

Both BI workbooks will use the same Gold model and common metric definitions. The planned questions below are candidate dashboard coverage, to be aligned with the professor's exact ten questions before submission.

| Proposed analytical question | Visualization / measure |
|---|---|
| How do annual crash volumes change by city? | Yearly trend lines |
| Which months or weekdays have the most crashes? | Calendar or heatmap |
| What is the distribution of severity by city? | Stacked bars using `severity_group` |
| Which city has the highest fatal-crash share? | Fatal crashes / total recorded crashes |
| How do injury and death totals compare? | KPI cards and grouped bars |
| What are the most common primary factors? | Ranked bar chart, including Unknown |
| Which factors are associated with the most distinct crashes? | Bridge-based distinct counts |
| How do factors vary by city? | City-factor heatmap with coverage context |
| Where are geographic crash hotspots? | Coordinate-based map, valid locations only |
| How does severity vary by posted speed limit? | Chicago/Austin comparison; NYC excluded for this measure |

### Shared dashboard design

- Common city colors: NYC `#2F6DB5`, Chicago `#E8833A`, Austin `#2A9D8F`.
- Shared 2015–2023 filter, severity groups and denominator definitions.
- Show missing-data/factor coverage alongside results and distinguish counts from proportions. Exposure-based road-safety risk requires population or traffic-volume denominators not provided here.
- Avoid summing casualties after expanding the bridge. Display overlapping factor categories honestly.
- Planned deliverables: Tableau workbook (Sahil), Power BI workbook (Deep), dashboard screenshots and documented calculation definitions under `bi/`.

Example query for validating dashboard totals:

```sql
SELECT c.city_name,
       s.severity_group,
       COUNT(*) AS crash_count,
       SUM(f.persons_injured) AS persons_injured,
       SUM(f.persons_killed) AS persons_killed
FROM crash_lakehouse.gold.fact_crashes f
JOIN crash_lakehouse.gold.dim_city c ON f.city_key = c.city_key
JOIN crash_lakehouse.gold.dim_severity s ON f.severity_key = s.severity_key
GROUP BY c.city_name, s.severity_group;
```

## Unity Catalog layout

| Object | Name / contents |
|---|---|
| Catalog | `crash_lakehouse` |
| Volume | `crash_lakehouse.bronze.landing` (`raw/`, `parquet/`) |
| Bronze | `nyc_crashes`, `chicago_crashes`, `austin_crashes`, `factor_mapping` |
| Silver | `factor_lookup`, `std_nyc_crashes`, `std_chicago_crashes`, `std_austin_crashes`, `crash_unified`, `crash_quarantine` |
| Gold | `dim_date`, `dim_city`, `dim_severity`, `dim_factor`, `fact_crashes`, `bridge_crash_factor` |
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
├── orchestration/           # Planned Job configuration
├── bi/                      # Planned Tableau and Power BI artifacts
├── docs/                    # Model, design decisions and final report
│   └── diagrams/            # Graphviz DOT + SVG + PNG (this README bundle)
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
7. After BI integration is implemented, connect Tableau and Power BI to Gold using supported authentication and workspace permissions.

The execution records used DQX 0.17.2. For reproducibility, pin and test that version before final submission; the existing notebooks may use an unpinned installation. Full pipeline execution on a fresh workspace and actual BI connectivity remain to be confirmed. Never commit access tokens, cloud credentials or local secrets to GitHub.

### Regenerate Graphviz diagrams

Install Graphviz locally (macOS example: `brew install graphviz`), then run from the repository root:

```bash
for diagram in architecture star-schema; do
  dot -Tsvg "docs/diagrams/$diagram.dot" -o "docs/diagrams/$diagram.svg"
  dot -Tpng -Gdpi=120 "docs/diagrams/$diagram.dot" -o "docs/diagrams/$diagram.png"
done
```

## Orchestration (planned)

Create a Databricks Job with dependencies `00 → 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09`. Ensure downstream tasks do not run after a failed quality gate, capture execution identifiers in ops, and verify a full rerun without duplicate accumulation. Consider serializing overlapping runs because derived tables use full-refresh writes. Actual Job configuration and Free Edition feasibility are not yet verified.

## Final report (planned)

Prepare the course's requested 2–3 page report with supporting model and validation evidence in `docs/`. Suggested structure: business objective and source limitations; architecture and dimensional model; Silver transformations and DQX decisions; SCD rationale and reconciliation results; dashboard findings and limitations. Include the mapping change log, diagram, and key check outputs as supporting material. Do not claim dashboard findings before the workbooks have been validated.

## Limitations and completion checklist

- [x] Catalog, schemas, volume and Bronze ingestion implemented and reconciled.
- [x] Silver profiling, factor mapping, standardization, DQX gate and reconciliation implemented.
- [x] Current Gold dimensions, fact, bridge and verification implemented; 68 reported checks passed.
- [ ] Complete/verify assignment-specific model diagram and design answers (including Navicat deliverable if required).
- [ ] Verify professor-required Silver `street_name` and five factor slots against the implemented 13-column schema/array representation; extend or obtain approval for deviations.
- [ ] Verify professor-required Gold time dimension, full 2012–2024 calendar/fact coverage and hourly analytics. Current implementation has four dimensions and limits Gold to 2015–2023; consider retaining full valid history in Gold and applying the comparative window in BI if the brief requires it.
- [ ] Ensure every fact crash has a bridge member if required by the brief. Currently 629,090 Gold crashes have no mapped factor; consider explicit Unknown bridge pairs without inventing causes.
- [ ] Document low NYC factor occurrence coverage, code 42 inconsistency, unavailable city-specific measures and coordinate coverage in reports.
- [ ] Pin dependencies; verify fresh-workspace execution, job orchestration and rerun behavior.
- [ ] Complete Tableau and Power BI workbooks, reconcile their metrics to Gold, and publish screenshots.
- [ ] Complete final report and assignment submission materials.

## Team contributions

| Contributor | Reported completed work | Planned work |
|---|---|---|
| Deep Prajapati | Shared configuration, storage setup, raw-to-Parquet and Bronze ingestion | Power BI dashboard, collaborative final delivery |
| Sahil Kasliwal | Silver profiling, mapping, standardization, DQX validation; Gold modeling and verification | Tableau dashboard, collaborative final delivery |

Both contributors share responsibility for final model decisions, orchestration, documentation and validation.

## References

- Course brief: *Crash Analytics Lakehouse Project — DAMG 7370* (provided through Northeastern Canvas).
- [Databricks documentation](https://docs.databricks.com/)
- [Apache Spark documentation](https://spark.apache.org/docs/latest/)
- [Delta Lake documentation](https://docs.delta.io/)
- [Databricks Labs DQX](https://github.com/databrickslabs/dqx)
- [Graphviz documentation](https://graphviz.org/documentation/)

Academic project for Northeastern University. Source datasets retain their original terms; no new redistribution license is asserted.
