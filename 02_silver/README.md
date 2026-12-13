# 02_silver

Cleans, standardizes and unifies the three cities.

| Notebook | What it does |
|---|---|
| 03_data_profiling | Runs the DQX profiler (pinned 0.17.2) on each Bronze table and records findings per city |
| 04_factor_mapping | Builds `silver.factor_lookup` from the mapping workbook, matches each city's factor values, counts unmatched values per city, applies 8 documented NYC corrections (logged in `silver.factor_mapping_changes`) |
| 05_standardize | Converts each city to one 15-column Silver schema: crash key, parsed timestamp, location, street, speed limit, injured and killed counts, severity, factor codes, Chicago's date-estimated flag |
| 06_silver_dqx_merge | Applies DQX rules: 8 errors (quarantine to `silver.crash_quarantine`) and 8 warnings (`warn_*` flags), including the brief's city bounding box and our two own rules (midnight default time, Chicago estimated date); unions the cities into `silver.crash_unified` |

Reconciliation: Bronze rows = unified rows + quarantined rows, per city (3,040,900 = 3,039,081 + 1,819).
