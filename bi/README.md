# bi

One Tableau workbook answers the 10 business questions, reading Gold tables only.

| File | What it is |
|---|---|
| `Crash_Analytics_Dashboard.twbx` | Packaged workbook with its Gold extract (about 226 MB, stored with Git LFS); open in Tableau Desktop 2026.1 or newer |
| `Crash_Analytics_Dashboard.pdf` | PDF export of every view and dashboard |

Workbook layout: 12 views (Q1 to Q8, Q9a map, Q9b top streets, Q9c New York boroughs, Q10) on 4 dashboards (1 Trends and severity, 2 When crashes happen, 3 Why crashes happen, 4 Where and speed) plus 5 Sources and assumptions.

Connection: Tableau Desktop, Databricks connector (Databricks ODBC driver), Serverless Starter SQL warehouse, catalog `crash_lakehouse`, schema `gold`, extract with data source filter `Is Analysis Year = True`.

Calculated fields used across the views:

| Field | Formula | Used in |
|---|---|---|
| `Crashes` | `COUNTD([Crash Key])` (fact table key) | every view |
| `In Scope` | `NOT ([City Name] = "Chicago" AND [Year] < 2018)` | global filter |
| `Index (2019 = 100)` | `100 * [Crashes] / MIN({ FIXED [City Name] : COUNTD(IF [Year] = 2019 THEN [Crash Key] END) })` | Q1 |
| `Deaths per 1,000 crashes` | `1000 * SUM([Persons Killed]) / [Crashes]` | Q3 |
| `Factor Rank` | `RANK_UNIQUE([Crashes])`, computed along the factor or street | Q6, Q9b |
| `Injury or Fatal %` | `COUNTD(IF [Severity Group] = "Fatal" OR [Severity Group] = "Injury" THEN [Crash Key] END) / [Crashes]` | Q7 |
| `Speed Band` | 20 or less, 21-30, 31-40, 41-50, 51+ from `[Speed Limit]` | Q10 |
| `Fatal %` | `COUNTD(IF [Severity Group] = "Fatal" THEN [Crash Key] END) / [Crashes]` | Q10 |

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

## Rules every view follows
- Year views use 2015 to 2023 (`dim_date.is_analysis_year`); cities are compared with rates, shares or indexes.
- The title states the finding; axes are labelled; a city filter is on every view.
- One color per city everywhere: New York #2F6DB5, Chicago #E8833A, Austin #2A9D8F.
- A one-sentence takeaway under each view.
- No typed-in numbers; everything comes from Gold.
- Never sum casualties after joining the bridge; use the fact table for totals.
- A final page lists sources, the limits found, and three key assumptions.
