# 02_silver

Cleans, standardizes and unifies the three cities.

| Notebook | What it does |
|---|---|
| 03_bronze_profile_dqx | Runs the DQX profiler on each Bronze table and records findings per city |
| 04_factor_mapping | Matches each city's factor values to the mapping codes (ignoring case and spaces), counts unmatched crashes per city, and applies documented fixes |
| 05_silver_standardize | Converts each city to one Silver schema: crash key, parsed timestamp, location, speed limit, injured and killed counts, severity, factor codes |
| 06_silver_dqx_merge | Applies DQX rules (errors go to `silver.crash_quarantine`, warnings are flagged) and unions the cities into `silver.crash_unified` |

Reconciliation: Bronze rows = Silver rows + quarantined rows, per city.