# 03_gold

Builds the star schema at one row per crash from `silver.crash_unified`. Run in order; each notebook logs its checks to `ops.check_results` and stops if any check fails.

| Notebook | What it does | Checks |
|---|---|---:|
| 07_dimensions | `dim_date` (2012 to 2024, `is_analysis_year` = 2015 to 2023), `dim_time` (24 hours), `dim_severity` (with `severity_group`), `dim_factor` (85 codes with `factor_group` and `is_informative`), `dim_city`; each with an Unknown row (key -1) | 29 |
| 08_facts | `fact_crash` with every key looked up for all 3,039,081 unified crashes; `bridge_crash_factor` with one row per crash and distinct factor, and a -1 row for crashes with no mapped factor; proves the 2015 to 2023 view matches the previous verified figures; carries the 8 quality flags | 46 |
| 09_gold_verification | The brief's checks: row count, killed and injured totals per city, orphan keys, key uniqueness, bridge coverage; plus star-join and sample BI queries | 42 |

Rules for BI:
- Year views filter `dim_date.is_analysis_year = true`.
- Count crashes by factor with `COUNT(DISTINCT crash_key)` through the bridge; take injury and death totals from `fact_crash` only.
- Hide or label Unknown members (-1) explicitly; never drop them through inner joins.
