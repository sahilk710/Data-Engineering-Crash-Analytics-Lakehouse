# docs

- `diagrams/`: end-to-end architecture diagram (Graphviz source + SVG + PNG)
- `model/`: the Gold dimensional model designed in Navicat
  - `crash_lakehouse_gold_model.ndm2`: Navicat model file (open in Navicat)
  - `crash_lakehouse_gold_model.svg`, `.pdf`: exported diagram
  - `crash_lakehouse_gold_model.sql`: DDL for the 7 tables (keys, Unknown members, reference rows)
  - `crash_lakehouse_gold_model.db`: SQLite database built from the DDL, used to reverse-engineer the model in Navicat
- `design_answers.md`: the Gold model spec (tables, columns, types, keys) and the five Phase 1 design answers
- DQX profile findings per city and the custom rules with their justification
- Factor mapping gap analysis, factor group assignment and change log
- Final report (2 to 3 pages): choices, issues, assumptions
