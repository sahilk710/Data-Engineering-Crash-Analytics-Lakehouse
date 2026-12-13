# bi

Dashboards answering the 10 business questions, reading Gold tables only.

| Tool | Owner | File kept in Git |
|---|---|---|
| Power BI (Windows) | Deep | `.pbit` template (no data) |
| Tableau (Mac) | Sahil | `.twb` workbook (no extract) |

## Gold tables to load

`gold.fact_crash`, `gold.bridge_crash_factor`, `gold.dim_date`, `gold.dim_time`, `gold.dim_city`, `gold.dim_severity`, `gold.dim_factor`.

Relationships (all many-to-one into the dimension):
- `fact_crash.date_key` -> `dim_date.date_key`
- `fact_crash.time_key` -> `dim_time.time_key`
- `fact_crash.city_key` -> `dim_city.city_key`
- `fact_crash.severity_key` -> `dim_severity.severity_key`
- `fact_crash.primary_factor_key` -> `dim_factor.factor_key`
- `bridge_crash_factor.crash_key` -> `fact_crash.crash_key`
- `bridge_crash_factor.factor_key` -> `dim_factor.factor_key`

## Field guide per question

| # | Question | Fields | Watch out for |
|---|---|---|---|
| 1 | Annual counts 2015 to 2023, and 2020 | crashes by `dim_date.year`, `city_name`; index 2019 = 100 | raw counts are not comparable across cities |
| 2 | Share of crashes with injury or death | `dim_severity.severity_group` | Unknown severity is mostly Chicago and Austin |
| 3 | Deaths per year and per 1,000 crashes | `SUM(persons_killed)`, `1000 * SUM(persons_killed) / COUNT(crash_key)` | use persons_killed, not the fatal crash count |
| 4 | Day of week by hour, fatal vs all | `dim_date.day_name` (sort by `day_of_week`), `dim_time.hour_24`, severity filter | hour comes from the parsed timestamp; consider excluding `warn_midnight_time` (default 00:00) |
| 5 | Riskiest months | crashes by `dim_date.month` as share of the year | full years only (`is_analysis_year`) |
| 6 | Top 10 factors per city | bridge + `dim_factor.factor_desc` where `is_informative`, distinct crashes | count each crash once per factor |
| 7 | Factor groups with highest injury or fatal share | bridge + `factor_group`, fact `severity_group` | hide groups with fewer than 500 crashes |
| 8 | Alcohol or drug crashes by hour, weekday vs weekend | bridge, `factor_group = 'Alcohol / Drugs'`, `hour_24`, `is_weekend` | needs the bridge and factor group |
| 9 | Where crashes concentrate | `latitude`, `longitude`, `street_name`, NYC `borough` | null coordinates cannot be plotted; exclude `warn_coords_outside_city`; 31% of NYC has no borough |
| 10 | Speed limit bands vs fatal share | `speed_limit` bands, Chicago and Austin | New York has no speed data |

## Shared rules for both tools
- Year views use 2015 to 2023 (`dim_date.is_analysis_year`); cities are compared with rates, shares or indexes.
- The title states the finding; axes are labelled; a city filter is on every view.
- One color per city everywhere: New York #2F6DB5, Chicago #E8833A, Austin #2A9D8F.
- A one-sentence takeaway under each view.
- No typed-in numbers; everything comes from Gold.
- Never sum casualties after joining the bridge; use the fact table for totals.
- A final page lists sources, the limits found, and three key assumptions.
