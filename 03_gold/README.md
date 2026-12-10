# 03_gold

Builds the star schema at one row per crash.

| Notebook | What it does |
|---|---|
| 07_gold_dimensions | dim_date (2012 to 2024), dim_time (24 hours), and the dimensions built from Silver and the mapping, each with an Unknown row (key -1) |
| 08_gold_fact_bridge | fact_crash with every key looked up, and bridge_crash_factor with one row per crash and distinct factor |
| 09_gold_checks | Row count, killed and injured totals per city, orphan keys, key uniqueness, and bridge coverage, all written to `ops.check_results` |