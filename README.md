# Multi-City Traffic Crash Analytics Lakehouse

![Databricks](https://img.shields.io/badge/Databricks-Free%20Edition-FF3621?logo=databricks&logoColor=white) ![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white) ![PySpark](https://img.shields.io/badge/PySpark-E25A1C?logo=apachespark&logoColor=white) ![Delta Lake](https://img.shields.io/badge/Delta%20Lake-003366) ![DQX](https://img.shields.io/badge/DQX-0.17.2-64748B) ![SQL](https://img.shields.io/badge/SQL-336791) ![Tableau](https://img.shields.io/badge/Tableau-Dashboard-E97627) ![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811) ![Navicat](https://img.shields.io/badge/Navicat-Data%20Model-3979A8) ![Graphviz](https://img.shields.io/badge/Graphviz-Diagrams-555555) ![Git LFS](https://img.shields.io/badge/Git%20LFS-Workbook-F05032?logo=git&logoColor=white)

An end-to-end data engineering and business intelligence project integrating **3.04 million traffic crash records** from New York, Chicago and Austin into a governed Databricks lakehouse. The pipeline preserves raw source data, harmonizes incompatible reporting conventions, applies structured data-quality rules, and delivers a validated dimensional model for comparative road-safety dashboards in Tableau and Power BI.

**Course:** DAMG 7370 · Northeastern University · Fall 2026  
**Team:** [Sahil Kasliwal](https://github.com/sahilk710) · [Deep Prajapati](https://github.com/deep25lelouch)  
**Status:** Engineering, BI dashboards and final report completed (team-reported, December 2026). The Tableau workbook and report are documented repository deliverables. Power BI completion is team-reported; its file path has not been supplied. Optional automated Job orchestration remains unimplemented.

**Deliverables:** [Tableau workbook](bi/Crash_Analytics_Dashboard.twbx) · [BI documentation](bi/README.md) · [Navicat model](docs/model/crash_lakehouse_gold_model.ndm2) · [Final report](docs/report/Final_Report.pdf)

## Engineering highlights

| Metric | Result |
|---|---:|
| Source crash records | 3,040,900 |
| Validated Silver records | 3,039,081 |
| Quarantined records preserved | 1,819 |
| Silver retention | 99.94% |
| Gold fact records | 3,039,081 |
| Common 2015–2023 window, before Chicago BI scope filter | 2,472,904 |
| Gold dimensions | 5 |
| Silver validation checks passed | 169 / 169 |
| Gold validation checks passed | 117 / 117 |
| Total Silver and Gold checks | 286 / 286 |
| Documented mapping corrections | 8 |
| Tableau views / analytical dashboards | 12 / 4 |
| Business questions addressed in Tableau | 10 |

These are reported dataset and execution metrics, not performance benchmarks. The common-year totals are not identical to the final dashboard scope, which excludes Chicago before 2018.

## Contents

- [Business problem](#business-problem)
- [Architecture](#architecture)
- [Technology stack](#technology-stack)
- [Source data](#source-data)
- [Pipeline implementation](#pipeline-implementation)
- [Gold dimensional model](#gold-dimensional-model)
- [Data quality and reconciliation](#data-quality-and-reconciliation)
- [Business intelligence](#business-intelligence)
- [Repository structure](#repository-structure)
- [How to run](#how-to-run)
- [Final report and project status](#final-report-and-project-status)

## Business problem

The three cities publish crash-level records with different identifiers, timestamp formats, severity classifications, casualty definitions and contributing factors. Directly combining them can produce misleading comparisons and duplicate counts. Our solution establishes a shared analytical vocabulary, preserves lineage, separates critical defects from noncritical uncertainty, and centralizes reusable business definitions in Gold.

## Architecture

![End-to-end lakehouse architecture](docs/diagrams/architecture.svg)

Raw TSV and Excel files are staged as all-string Parquet, ingested into Bronze Delta tables, standardized and validated in Silver, and modeled into a Gold star schema. The `ops` schema records execution and quality evidence. Gold remains in Databricks; Tableau uses an extract sourced from the governed Gold tables. The analytical time-window filter is downstream of the complete Gold fact, not a destructive filter on historical records.

## Technology stack

| Technology | Role |
|---|---|
| Databricks Free Edition | Serverless notebooks and lakehouse execution |
| Python, PySpark, Spark SQL | ETL, joins, type conversion, aggregation and validation |
| Apache Parquet | Compressed columnar staging |
| Delta Lake | Transactional tables, schema enforcement and retention-dependent version history |
| Unity Catalog | Catalog, schemas, volumes, governance and access management |
| Databricks Labs DQX 0.17.2 | Full-source profiling and structured error/warning rules |
| pandas / openpyxl | Small Excel reference ingestion |
| Tableau Desktop | Gold-backed workbook, 12 views and four analytical dashboards |
| Power BI | Completed companion BI dashboard (team-reported) |
| Databricks ODBC / SQL warehouse | Tableau connectivity and extract refresh |
| Navicat | Gold dimensional model and DDL documentation |
| Graphviz | Editable architecture and star-schema diagrams |
| Git, GitHub, Git LFS | Version control and packaged workbook storage |

## Source data

| Source | File | Records | Columns | Coverage |
|---|---|---:|---:|---|
| NYC | `NY_Motor_Vehicle_Collisions_-_Crashes_20240326.tsv` | 2,075,427 | 29 | Jul 2012–Mar 2024 |
| Chicago | `Chicago_Traffic_Crashes_-_Crashes_20240326.tsv` | 817,723 | 48 | Mar 2013–Mar 2024 |
| Austin | `Austin_Crash_Report_Data_-_Crash_Level_Records_20240326.tsv` | 147,750 | 54 | Mar 2014–Mar 2024 |
| Reference | `Contributing Factor Mapping.xlsx` | 85 | 5 | Single snapshot |

Raw files are supplied through the course, not committed to Git. Land them under `/Volumes/crash_lakehouse/bronze/landing/raw/`. The reference workbook is not included in crash record totals.

## Pipeline implementation

### Setup and Bronze (00–02)

`config/project_config` centralizes names, expected counts, date boundaries, the Unknown key and audit helpers. Setup creates the catalog, schemas, volume and operational tables using rerun-safe creation statements.

| Notebook | Responsibility |
|---|---|
| `00_setup_catalog_volume` | Create and verify storage and audit objects |
| `01_raw_to_parquet` | Parse source files as strings and stage Parquet |
| `02_parquet_to_bronze` | Write four Bronze Delta tables and reconcile counts |

All source values remain strings before Silver. Column-name spaces become underscores. NYC multiline parsing preserves a quoted street value containing a newline; Austin quote/escape handling preserves embedded JSON. The mapping workbook is read as text using pandas/openpyxl, including its trailing-space header. Bronze adds `_source_file`, `_ingest_ts`, `_batch_id` for lineage. All 3,040,900 crashes reconcile.

### Silver (03–06)

| Notebook | Responsibility | Passed checks |
|---|---|---:|
| `03_data_profiling` | Full-source DQX profiling and Spark checks | 24 |
| `04_factor_mapping` | Normalize aliases, apply eight corrections, verify lookup uniqueness | 19 |
| `05_standardize` | Harmonize schemas, dates, casualties, street names and factor arrays | 47 |
| `06_silver_dqx_merge` | DQX validation, quarantine, union and reconciliation | 79 |
| **Total** | | **169** |

#### Factor mapping and semantic corrections

The 85-code workbook becomes a 166-row lookup: 85 Austin, 40 Chicago and 41 NYC entries. Normalized city-specific labels are matched without inventing missing meanings. NYC occurrence coverage is 35.7% (1,434,600 / 4,013,123); Chicago coverage is 100% (1,635,446 / 1,635,446). Occurrence coverage is not distinct-category coverage.

Eight source-label corrections are recorded in `silver.factor_mapping_changes`, preserving the original Bronze workbook:

| NYC source label | Original code | Corrected code |
|---|---:|---:|
| Drugs (illegal) | 42 | 68 |
| Failure to Yield Right-of-Way | 23 | 126 |
| Passenger Distraction | 59 | 19 |
| Other Electronic Device | 78 | 123 |
| Using On Board Navigation Device | 78 | 123 |
| Passing Too Closely | 58 | 53 |
| Unsafe Lane Changing | 65 | 4 |
| Shoulders Defective/Improper | 79 | 130 |

#### Standardization and joins

| Concept | NYC | Chicago | Austin |
|---|---|---|---|
| ID | COLLISION_ID | CRASH_RECORD_ID | crash_id |
| Timestamp | Date + time | CRASH_DATE | crash_date |
| Nonfatal injuries | NUMBER_OF_PERSONS_INJURED | INJURIES_TOTAL − INJURIES_FATAL | tot_injry_cnt |
| Deaths | NUMBER_OF_PERSONS_KILLED | INJURIES_FATAL | death_cnt |
| Severity | Derived from counts | Mapped labels | Mapped numeric codes |
| Speed limit | Not published | POSTED_SPEED_LIMIT | crash_speed_limit |
| Factors | Up to five | Two causes | Two numeric codes |

A city-prefixed `crash_key` preserves source identity and cross-city uniqueness. Tolerant timestamp parsing retains local-clock semantics (`TIMESTAMP_NTZ`). Invalid speeds and coordinates are normalized and flagged. The common 15-column intermediate schema includes `street_name` and Chicago's `date_estimated` field. Factor arrays preserve the one-crash grain. Left joins retain unmatched factors; lookup uniqueness prevents fan-out. `unionByName` stacks the standardized city datasets. All 3,040,900 rows survive standardization.

#### DQX quality gate

Eight error rules cover missing/duplicate IDs, missing/out-of-range timestamps, missing casualty counts, negative casualties and inconsistent fatal severity. Errors enter `crash_quarantine`; warnings retain records.

Eight warning flags: `warn_invalid_coords`, `warn_coords_outside_city`, `warn_invalid_speed`, `warn_unmapped_primary`, `warn_empty_factor_codes`, `warn_missing_borough`, `warn_midnight_time`, `warn_date_estimated`.

Two team-defined rules derive from profiling: midnight timestamps (potential defaults, not proof of incorrect time) and Chicago's estimated-date indicator. City-specific availability is respected: missing NYC speed or non-NYC borough information is not itself a defect. A smoke test checks DQX null and duplicate behavior before full execution.

### Gold (07–09)

| Notebook | Responsibility | Passed checks |
|---|---|---:|
| `07_dimensions` | Five dimensions with Unknown members | 29 |
| `08_facts` | Full-history fact and complete factor bridge | 46 |
| `09_gold_verification` | Reconciliation, measures, key integrity and star joins | 42 |
| **Total** | | **117** |

Gold contains all valid Silver records. `dim_date.is_analysis_year` selects 2015–2023 for comparable full-year reporting, rather than excluding history from the fact. Small dimensions are broadcast for efficient Spark joins; no measured speedup is claimed.

## Gold dimensional model

![Gold star schema](docs/model/crash_lakehouse_gold_model.svg)

The authoritative physical design is documented in the [Navicat model](docs/model/crash_lakehouse_gold_model.ndm2) and [DDL](docs/model/crash_lakehouse_gold_model.sql). The Graphviz illustration shows logical relationships.

| Table | Grain | Rows |
|---|---|---:|
| `dim_date` | Calendar day or Unknown | 4,750 |
| `dim_time` | Clock hour or Unknown | 25 |
| `dim_city` | City or Unknown | 4 |
| `dim_severity` | Severity member | 7 |
| `dim_factor` | Canonical factor or UNMAPPED | 86 |
| `fact_crash` | One crash | 3,039,081 |
| `bridge_crash_factor` | Distinct crash-factor pair | See latest `ops.check_results` |

The bridge covers every crash, with exactly one `-1` association when no factor maps. No crash has both a real factor and the UNMAPPED fallback. `factor_group` simplifies analysis; `is_informative` excludes non-specific codes 101, 132 and Unknown from actionable factor rankings. `severity_group` harmonizes detailed injuries into common comparison categories. `crash_key` is a degenerate dimension retained in the fact for drill-through.

### SCD strategy and aggregation safety

SCD Type 1 is appropriate for mutable reference descriptions because the source is a single classification snapshot and corrections should apply consistently to historical facts. Fixed calendar and clock attributes exhibit Type 0 behavior. Current reference tables are rebuilt deterministically; no separately tested incremental SCD MERGE or Type 2 history is claimed. Delta history and mapping logs provide technical auditability.

Every dimension has an explicit `-1` Unknown member. This preserves fact rows during dimension joins without fabricating casualty counts. The bridge models many-to-many factors without changing the fact grain. Use distinct crash keys for factor counts; never sum fact casualties directly after a one-to-many bridge join. For selected factors, identify distinct crashes first and aggregate at the fact grain.

## Data quality and reconciliation

| City | Bronze | Silver unified | Quarantine | Gold fact | 2015–2023 window |
|---|---:|---:|---:|---:|---:|
| NYC | 2,075,427 | 2,075,390 | 37 | 2,075,390 | 1,545,466 |
| Chicago | 817,723 | 815,943 | 1,780 | 815,943 | 792,870 |
| Austin | 147,750 | 147,748 | 2 | 147,748 | 134,568 |
| **Total** | **3,040,900** | **3,039,081** | **1,819** | **3,039,081** | **2,472,904** |

```text
Bronze = Silver unified + quarantine
3,040,900 = 3,039,081 + 1,819
Silver unified = Gold fact_crash = 3,039,081
```

Gold verifies per-city counts and injury/death totals, unique dimension keys, zero orphan keys, unique bridge pairs and complete bridge coverage. The common-year window (before Chicago's BI scope filter) contains 733,123 injured persons, 4,126 deaths and 3,925 fatal crashes. `ops.check_results` and `ops.pipeline_runs` retain expected/actual checks, batch identifiers and failed attempts. Full-refresh writes are intentional for deterministic derived tables; raw/Bronze remain the source of truth.

## Business intelligence

### Tableau — completed

[Open the packaged workbook](bi/Crash_Analytics_Dashboard.twbx) · [Field guide and formulas](bi/README.md)

The workbook contains a Gold extract and is stored with Git LFS (approximately 226 MB). Open it using Tableau Desktop 2026.1 or newer. It contains 12 views answering ten business questions across four dashboards, plus a fifth Sources and Assumptions page. The documented PDF export is `bi/Crash_Analytics_Dashboard.pdf`; it was not visible in the supplied repository listing.

| Dashboard | Views and purpose |
|---|---|
| 1 — Trends and severity | Q1–Q3: annual trends, injury/fatal shares and death rates |
| 2 — When crashes happen | Q4–Q5: weekday/hour heatmaps and monthly patterns |
| 3 — Why crashes happen | Q6–Q8: top factors, severe outcomes and alcohol/drug timing |
| 4 — Where and speed | Q9a map, Q9b top streets, Q9c NYC boroughs, Q10 speed bands |
| 5 — Sources and assumptions | Data limitations and analytical methodology |

### Power BI — completed (team-reported)

The companion Power BI dashboard is reported complete. The intended shared analytical source is the Gold model and its validated business definitions. The supplied repository listing does not identify a `.pbix` file, Power BI report URL, screenshots or independently checked Power BI measures; those links should be added when available. Tableau findings below are not presented as independently verified Power BI findings.

### Ten business questions and reported Tableau findings

| # | Question | Finding |
|---|---|---|
| 1 | Annual trends, 2019 = 100 | 2020 index: NYC 53, Chicago 78, Austin 74; 2023: 46, 94, 77 respectively |
| 2 | Injury or fatal crash share | Austin 44.2%, NYC 23.9%, Chicago 14.7% |
| 3 | Deaths and deaths per 1,000 crashes | NYC rose from 1.15 in 2019 to 2.84 in 2023; Austin peaked at 8.66 in 2021 |
| 4 | Weekday and hour patterns | All crashes peak Friday 4–5 PM; fatal crashes peak Sunday 1–4 AM |
| 5 | Riskiest months | May–October exceed winter in Chicago and NYC; October high across cities |
| 6 | Top contributing factors | Driver Inattention leads NYC and Austin; Failing to Yield leads Chicago |
| 7 | Factor groups with severe outcomes | Pedestrian/cyclist actions 75.5%; disregarded traffic controls 37.8% |
| 8 | Alcohol/drug timing | Weekday peak 11 PM; weekend peak 3–4 AM |
| 9 | Location hotspots | Belt Parkway, Western Ave and IH0035 lead their respective cities; 33.6% of NYC crashes lack borough in the BI scope |
| 10 | Speed bands vs fatal share | Austin 0.23% at ≤20 mph vs 0.84% at 51+; Chicago reaches 0.39% at 41–50 |

Findings are reported in the supplied final README and depend on its scope filters and definitions. They describe recorded crashes and associations, not causal effects or exposure-adjusted road risk.

### BI model and calculated fields

Load `gold.fact_crash`, `gold.bridge_crash_factor`, `gold.dim_date`, `gold.dim_time`, `gold.dim_city`, `gold.dim_severity`, `gold.dim_factor`. Dimension relationships match corresponding keys; primary factor and all-factor analysis use separate logical roles of `dim_factor` to avoid ambiguous paths.

| Measure / field | Definition |
|---|---|
| Crashes | `COUNTD([Crash Key])` |
| In Scope | `NOT ([City Name] = "Chicago" AND [Year] < 2018)` |
| Index (2019 = 100) | `100 * [Crashes] / MIN({ FIXED [City Name] : COUNTD(IF [Year] = 2019 THEN [Crash Key] END) })` |
| Deaths per 1,000 crashes | `1000 * SUM([Persons Killed]) / [Crashes]` (fact grain) |
| Injury or Fatal % | Distinct injury/fatal crashes divided by distinct crashes |
| Factor rank | `RANK_UNIQUE([Crashes])`, computed along the relevant dimension |
| Speed band | ≤20, 21–30, 31–40, 41–50, 51+ mph |
| Fatal % | Distinct fatal crashes divided by distinct crashes |

**Scope and assumptions:** 2015–2023 analysis-year filter; exclude Chicago before 2018 because district coverage was incomplete until September 2017. Exclude midnight default-time candidates from hour views, use distinct crashes per factor, and hide factor groups with fewer than 500 crashes in severe-outcome comparisons. Exclude invalid/out-of-city coordinates from maps. NYC speed data is unavailable. Low NYC factor coverage limits cross-city cause comparisons. Consistent colors: NYC `#2F6DB5`, Chicago `#E8833A`, Austin `#2A9D8F`.

### Reproduce dashboard totals

```sql
SELECT c.city_name, s.severity_group,
       COUNT(*) AS crashes,
       SUM(f.persons_injured) AS injured,
       SUM(f.persons_killed) AS killed
FROM crash_lakehouse.gold.fact_crash f
JOIN crash_lakehouse.gold.dim_city c ON f.city_key = c.city_key
JOIN crash_lakehouse.gold.dim_severity s ON f.severity_key = s.severity_key
JOIN crash_lakehouse.gold.dim_date d ON f.date_key = d.date_key
WHERE d.is_analysis_year
  AND NOT (c.city_name = 'Chicago' AND d.year < 2018)
GROUP BY c.city_name, s.severity_group;
```

Use the same filters as the relevant view when validating its numbers; the query assumes the documented `city_name` and `year` fields.

## Unity Catalog layout

| Object | Contents |
|---|---|
| Catalog | `crash_lakehouse` |
| Volume | `bronze.landing` (`raw/`, `parquet/`) |
| Bronze | `nyc_crashes`, `chicago_crashes`, `austin_crashes`, `factor_mapping` |
| Silver | `factor_lookup`, `factor_mapping_changes`, `std_nyc_crashes`, `std_chicago_crashes`, `std_austin_crashes`, `crash_unified`, `crash_quarantine` |
| Gold | Five dimensions, `fact_crash`, `bridge_crash_factor` |
| Ops | `check_results`, `pipeline_runs` |

## Repository structure

```text
Data-Engineering-Crash-Analytics-Lakehouse/
├── 00_setup/                 # Catalog, schemas, volumes, audit tables
├── 01_bronze/                # Raw → Parquet → Delta
├── 02_silver/                # Profiling, mapping, standardization, DQX
├── 03_gold/                  # Dimensions, fact, bridge, verification
├── config/                   # Shared project configuration
├── bi/
│   ├── Crash_Analytics_Dashboard.twbx
│   └── README.md
├── docs/
│   ├── diagrams/             # Graphviz DOT, SVG, PNG
│   ├── model/                # Navicat model, DDL and diagram exports
│   ├── report/               # Final_Report.pdf
│   └── design_answers.md
├── orchestration/            # Optional Job design
├── .gitattributes            # Git LFS configuration
└── README.md
```

## How to run

1. Obtain authorized Databricks and private repository access. Clone the repository into a Databricks Git folder; configure your own Git credentials.
2. Review `config/project_config`; adjust `CATALOG` if required. Run setup and upload the four original files into the raw volume.
3. Execute notebooks 01–09 in order, checking the operational tables after each phase. DQX is pinned to `0.17.2`.
4. Verify the final fact count, per-city measures, bridge coverage and all dimension relationships.
5. For local Git clones, install Git LFS and run `git lfs pull` to fetch the packaged Tableau workbook. Open it in Tableau Desktop 2026.1 or newer.
6. To refresh the Tableau extract, use the Databricks connector and ODBC driver with your authorized Serverless Starter SQL warehouse, catalog `crash_lakehouse`, schema `gold`. Apply the analysis-year and scope filters.

Never commit access tokens, connection secrets or credentials. Optional Databricks Job orchestration would chain 00–09 and stop on a failed assertion; serialize full-refresh runs to avoid overlapping writes. See [orchestration notes](orchestration/README.md).

### Regenerate Graphviz diagrams

```bash
# macOS: brew install graphviz
for name in architecture star-schema; do
  dot -Tsvg "docs/diagrams/$name.dot" -o "docs/diagrams/$name.svg"
  dot -Tpng -Gdpi=120 "docs/diagrams/$name.dot" -o "docs/diagrams/$name.png"
done
```

## Final report and project status

The [final report](docs/report/Final_Report.pdf) documents the pipeline, reconciliation, dimensional design, DQX rules, platform decision, ten business findings and analytical assumptions, with model and dashboard material in its appendix.

- [x] Catalog setup and Bronze ingestion
- [x] Silver harmonization and DQX validation
- [x] Gold v2 dimensional model and verification
- [x] Navicat model and Graphviz diagrams
- [x] Tableau dashboard workbook
- [x] Power BI dashboard (team-reported; artifact link pending)
- [x] Final project report
- [ ] Optional automated Databricks Job

**Contributors:** [Sahil Kasliwal](https://github.com/sahilk710) and [Deep Prajapati](https://github.com/deep25lelouch). Shared engineering project for Northeastern University.

## References

Course brief: Crash Analytics Lakehouse Project — DAMG 7370 (Northeastern Canvas); [Databricks](https://docs.databricks.com/), [Apache Spark](https://spark.apache.org/docs/latest/), [Delta Lake](https://docs.delta.io/), [DQX](https://databrickslabs.github.io/dqx/), [Graphviz](https://graphviz.org/documentation/).

Source datasets retain their original terms; no new redistribution license is asserted.
