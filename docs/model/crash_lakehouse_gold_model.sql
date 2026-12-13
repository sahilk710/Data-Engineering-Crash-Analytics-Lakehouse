-- =====================================================================
-- Multi-City Traffic Crash Analytics Lakehouse  |  Gold star schema
-- Physical model for Navicat (reverse-engineer this into a diagram).
-- Mirrors crash_lakehouse.gold as built by 03_gold/07_dimensions and
-- 08_facts (batch 20261213_044357 / 20261213_044524). Column names and
-- order match Databricks exactly; types are the Navicat-side equivalents
-- (Databricks STRING -> VARCHAR, INT -> INTEGER, DOUBLE, BOOLEAN, DATE).
--
-- Grain: one row in fact_crash per crash (3,039,081 rows).
-- Every dimension has an Unknown member with key -1, so no FK is null.
-- SCD Type 1 for all dimensions (dim_date / dim_time are Type 0 in practice).
-- =====================================================================

-- ---------- Dimensions ----------

-- 4,750 rows: 2012-01-01 .. 2024-12-31 plus Unknown (-1)
CREATE TABLE dim_date (
  date_key          INTEGER      NOT NULL,   -- YYYYMMDD, -1 = Unknown
  full_date         DATE,
  year              INTEGER,
  quarter           INTEGER,
  month             INTEGER,
  month_name        VARCHAR(10),
  day_of_month      INTEGER,
  day_of_week       INTEGER,                 -- 1 = Sunday .. 7 = Saturday
  day_name          VARCHAR(10),
  is_weekend        BOOLEAN,
  year_month        VARCHAR(7),              -- 'YYYY-MM'
  is_analysis_year  BOOLEAN,                 -- TRUE for 2015..2023 (brief's BI window)
  PRIMARY KEY (date_key)
);

-- 25 rows: hours 0..23 plus Unknown (-1)
CREATE TABLE dim_time (
  time_key    INTEGER     NOT NULL,          -- hour of day, -1 = Unknown
  hour_24     INTEGER,
  hour_label  VARCHAR(10),
  day_part    VARCHAR(20),
  PRIMARY KEY (time_key)
);

-- 4 rows
CREATE TABLE dim_city (
  city_key   INTEGER     NOT NULL,
  city       VARCHAR(10),                    -- nyc / chicago / austin
  city_name  VARCHAR(20),
  state      CHAR(2),
  PRIMARY KEY (city_key)
);

-- 7 rows; key doubles as sort order (1 Fatal .. 6 No Injury)
CREATE TABLE dim_severity (
  severity_key    INTEGER     NOT NULL,
  severity        VARCHAR(20),
  severity_group  VARCHAR(10),               -- Fatal / Injury / No Injury / Unknown
  PRIMARY KEY (severity_key)
);

-- 86 rows: 85 workbook codes plus UNMAPPED (-1)
CREATE TABLE dim_factor (
  factor_key      INTEGER      NOT NULL,     -- workbook code, -1 = Unknown
  factor_code     VARCHAR(10),
  factor_desc     VARCHAR(120),
  factor_group    VARCHAR(40),               -- 13 analysis groups + Unknown
  is_informative  BOOLEAN,                   -- FALSE for 101, 132, -1
  PRIMARY KEY (factor_key)
);

-- ---------- Fact ----------

-- 3,039,081 rows (= silver.crash_unified)
CREATE TABLE fact_crash (
  crash_key                 VARCHAR(140) NOT NULL,  -- degenerate dim: NYC_/CHI_/AUS_ + source id
  date_key                  INTEGER      NOT NULL,
  time_key                  INTEGER      NOT NULL,
  city_key                  INTEGER      NOT NULL,
  severity_key              INTEGER      NOT NULL,
  primary_factor_key        INTEGER      NOT NULL,  -- role: primary contributing factor
  persons_injured           INTEGER,                -- measure
  persons_killed            INTEGER,                -- measure
  speed_limit               INTEGER,                -- null for NYC (not published)
  latitude                  DOUBLE,
  longitude                 DOUBLE,
  borough                   VARCHAR(20),            -- NYC only
  street_name               VARCHAR(200),
  warn_invalid_coords       BOOLEAN,
  warn_invalid_speed        BOOLEAN,
  warn_unmapped_primary     BOOLEAN,
  warn_empty_factor_codes   BOOLEAN,
  warn_missing_borough      BOOLEAN,
  warn_coords_outside_city  BOOLEAN,
  warn_midnight_time        BOOLEAN,
  warn_date_estimated       BOOLEAN,
  _batch_id                 VARCHAR(20),            -- lineage
  PRIMARY KEY (crash_key),
  FOREIGN KEY (date_key)           REFERENCES dim_date (date_key),
  FOREIGN KEY (time_key)           REFERENCES dim_time (time_key),
  FOREIGN KEY (city_key)           REFERENCES dim_city (city_key),
  FOREIGN KEY (severity_key)       REFERENCES dim_severity (severity_key),
  FOREIGN KEY (primary_factor_key) REFERENCES dim_factor (factor_key)
);

-- ---------- Bridge ----------

-- 3,648,983 rows: one per crash and distinct mapped factor,
-- plus one (crash_key, -1) row for crashes with no mapped factor.
-- Count DISTINCT crash_key through this table; never SUM fact measures across it.
CREATE TABLE bridge_crash_factor (
  crash_key   VARCHAR(140) NOT NULL,
  factor_key  INTEGER      NOT NULL,
  PRIMARY KEY (crash_key, factor_key),
  FOREIGN KEY (crash_key)  REFERENCES fact_crash (crash_key),
  FOREIGN KEY (factor_key) REFERENCES dim_factor (factor_key)
);

-- ---------- Reference rows (copied from the 07_dimensions output) ----------

INSERT INTO dim_city VALUES
  (-1, 'unknown', 'Unknown',  NULL),
  ( 1, 'nyc',     'New York', 'NY'),
  ( 2, 'chicago', 'Chicago',  'IL'),
  ( 3, 'austin',  'Austin',   'TX');

INSERT INTO dim_severity VALUES
  (-1, 'Unknown',           'Unknown'),
  ( 1, 'Fatal',             'Fatal'),
  ( 2, 'Incapacitating',    'Injury'),
  ( 3, 'Nonincapacitating', 'Injury'),
  ( 4, 'Possible',          'Injury'),
  ( 5, 'Injury',            'Injury'),
  ( 6, 'No Injury',         'No Injury');
