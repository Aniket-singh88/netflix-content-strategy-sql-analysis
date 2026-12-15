-- ============================================================================
-- PHASE 0 & 1: STAGING SCHEMA & DATA AUDIT (RAW DATA PROFILING)
-- Dataset: netflix_titles.csv (8,807 rows, 12 columns)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. STAGING TABLE SETUP & DATA INGESTION
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS netflix;

CREATE TABLE netflix (
    show_id      VARCHAR(10),
    type         VARCHAR(20),
    title        VARCHAR(250),
    director     VARCHAR(250),
    castt        VARCHAR(1000),
    country      VARCHAR(200),
    date_added   VARCHAR(50),
    release_year INT,
    rating       VARCHAR(20),
    duration     VARCHAR(30),
    listed_in    VARCHAR(200),
    description  VARCHAR(500)
);

-- Load data via psql (update path to your local netflix_titles.csv):
-- \copy netflix FROM '/path/to/netflix_titles.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- Or via server-side PostgreSQL COPY:
-- COPY netflix FROM '/path/to/netflix_titles.csv' DELIMITER ',' CSV HEADER;


-- ----------------------------------------------------------------------------
-- 1. DATA AUDIT: ROW COUNTS, UNIQUENESS & DATA QUALITY ANOMALIES
-- ----------------------------------------------------------------------------

-- 1a. Verify row count & primary key uniqueness
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT show_id) AS unique_ids
FROM netflix;

-- 1b. Audit missing (NULL) values across columns
SELECT
    COUNT(*) - COUNT(director)   AS null_directors,
    COUNT(*) - COUNT(castt)      AS null_casts,
    COUNT(*) - COUNT(country)    AS null_countries,
    COUNT(*) - COUNT(date_added) AS null_date_added,
    COUNT(*) - COUNT(rating)     AS null_ratings,
    COUNT(*) - COUNT(duration)   AS null_durations
FROM netflix;

-- 1c. Identify shifted duration values inside rating (e.g., '74 min')
SELECT show_id, title, rating, duration
FROM netflix
WHERE rating LIKE '%min%';

-- 1d. Identify leading/trailing whitespace in date_added
SELECT COUNT(*) AS leading_space_dates
FROM netflix
WHERE date_added <> TRIM(date_added);
