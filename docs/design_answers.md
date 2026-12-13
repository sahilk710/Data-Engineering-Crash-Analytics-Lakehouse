# Phase 1: Dimensional model and design answers

Gold lives in Databricks (Unity Catalog, catalog `crash_lakehouse`, schema `gold`). The model below is what `03_gold/07–09` build and verify; the Navicat diagram documents it. The Navicat model is `docs/model/crash_lakehouse_gold_model.ndm2` (diagram exported as `.svg` and `.pdf` beside it). It was reverse-engineered from `docs/model/crash_lakehouse_gold_model.sql` through a SQLite copy, `crash_lakehouse_gold_model.db`.

## Model for Navicat

Grain: **one row in `fact_crash` per crash**. Contributing factors sit in `bridge_crash_factor`, one row per crash and distinct factor.

| Table | Column | Type | Key |
|---|---|---|---|
| **fact_crash** | crash_key | VARCHAR(140) | PK (degenerate dimension) |
| | date_key | INT | FK -> dim_date |
| | time_key | INT | FK -> dim_time |
| | city_key | INT | FK -> dim_city |
| | severity_key | INT | FK -> dim_severity |
| | primary_factor_key | INT | FK -> dim_factor |
| | persons_injured | INT | measure |
| | persons_killed | INT | measure |
| | speed_limit | INT | attribute (null for NYC) |
| | latitude, longitude | DOUBLE | attributes |
| | borough | VARCHAR(20) | attribute (NYC only) |
| | street_name | VARCHAR(200) | attribute |
| | warn_invalid_coords, warn_invalid_speed, warn_unmapped_primary, warn_empty_factor_codes, warn_missing_borough, warn_coords_outside_city, warn_midnight_time, warn_date_estimated | BOOLEAN | quality flags |
| | _batch_id | VARCHAR(20) | lineage |
| **bridge_crash_factor** | crash_key | VARCHAR(140) | PK part, FK -> fact_crash |
| | factor_key | INT | PK part, FK -> dim_factor |
| **dim_date** | date_key | INT (YYYYMMDD, -1 Unknown) | PK |
| | full_date | DATE | |
| | year, quarter, month, day_of_month, day_of_week | INT | |
| | month_name, day_name | VARCHAR(10) | |
| | is_weekend, is_analysis_year | BOOLEAN | |
| | year_month | VARCHAR(7) | |
| **dim_time** | time_key | INT (0–23, -1 Unknown) | PK |
| | hour_24 | INT | |
| | hour_label | VARCHAR(10) | |
| | day_part | VARCHAR(20) | |
| **dim_city** | city_key | INT | PK |
| | city | VARCHAR(10) | |
| | city_name | VARCHAR(20) | |
| | state | CHAR(2) | |
| **dim_severity** | severity_key | INT (1 Fatal .. 6 No Injury, -1 Unknown) | PK |
| | severity | VARCHAR(20) | |
| | severity_group | VARCHAR(10) | |
| **dim_factor** | factor_key | INT (workbook code, -1 Unknown) | PK |
| | factor_code | VARCHAR(10) | |
| | factor_desc | VARCHAR(120) | |
| | factor_group | VARCHAR(40) | |
| | is_informative | BOOLEAN | |

Relationships (all one-to-many): dim_date, dim_time, dim_city, dim_severity -> fact_crash; dim_factor -> fact_crash (primary factor role); fact_crash -> bridge_crash_factor; dim_factor -> bridge_crash_factor (all-factors role).

## Design answers

**1. Why is one row per crash the right grain, when New York records factors per vehicle?**
Every business question counts crashes or the people hurt in them, and the only casualty measures all three cities share (total injured, total killed) are recorded per crash. A per-vehicle grain would exist only for New York, would repeat each crash's casualties once per vehicle, and could not be filled for Chicago or Austin without inventing vehicles. The per-vehicle factors are kept without changing the grain: they move to the bridge, deduplicated to one row per crash and factor.

**2. How do you build a surrogate key that is unique across cities?**
The sources share no key and their ids can collide, so the crash key is the city prefix plus the source id: `NYC_` + COLLISION_ID, `CHI_` + CRASH_RECORD_ID, `AUS_` + crash_id. DQX enforces `crash_key` not null and unique (error rule), and Gold re-checks uniqueness in `fact_crash`. Dimensions use small integer keys: `date_key` YYYYMMDD, `time_key` = hour, the workbook code for `factor_key`, and fixed integers for city and severity (severity's key doubles as sort order).

**3. How do you handle missing values?**
Every dimension has an Unknown member with key -1, and every fact or bridge key that cannot be resolved points to it, so no foreign key is ever null and no row disappears in an inner join. Measures and attributes are never invented: a null coordinate stays null and is flagged, NYC has no speed limit and stays null, Chicago and Austin have no borough. Rows missing the core casualty counts are quarantined in Silver (errors); imperfect but usable rows stay with `warn_*` flags.

**4. Why do you need a bridge table, and what can go wrong in sums when you join it?**
A crash can have several contributing factors (up to five in New York, two in Chicago and Austin), and a fact row cannot hold a multi-valued attribute. The bridge holds one row per crash and distinct factor; a crash with no mapped factor gets one Unknown (-1) row so every crash is covered. The danger: joining fact to bridge repeats each crash once per factor, so `SUM(persons_killed)` over that join counts a crash's deaths two to five times. Factor questions therefore count `DISTINCT crash_key` through the bridge, and casualty totals come from `fact_crash` alone. Factor shares can add up to more than 100%, and that is stated on the dashboards.

**5. Which slowly changing dimension type fits, and why is it enough?**
Type 1. The dimensions are reference data (calendar, hours, three cities, a fixed severity scale, one snapshot of the factor workbook). There is no business history of changes to preserve, and when a description or mapping is corrected (as with the eight NYC factor corrections) every historical crash should show the corrected value, which is exactly Type 1's overwrite. Date and time never change (Type 0 in practice). The audit trail of what changed lives in `silver.factor_mapping_changes`, `ops.check_results` and Delta table history, so Type 2 versioning would add complexity without answering any question.
