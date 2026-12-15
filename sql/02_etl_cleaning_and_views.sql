-- ============================================================================
-- PHASE 2 & 3: ETL CLEANING, INDEXING & 1NF NORMALIZATION VIEWS
-- Requires: Staging table `netflix` populated via 01_schema_and_audit.sql
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2. PRODUCTION TABLE CREATION (ETL: netflix -> netflix_clean)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS netflix_clean CASCADE;

CREATE TABLE netflix_clean AS
SELECT
    TRIM(show_id) AS show_id,
    TRIM(type) AS type,
    TRIM(title) AS title,
    COALESCE(NULLIF(TRIM(director), ''), 'Unknown') AS director,
    COALESCE(NULLIF(TRIM(castt), ''), 'Unknown') AS cast_members,
    COALESCE(NULLIF(TRIM(country), ''), 'Unknown') AS country,
    TO_DATE(NULLIF(TRIM(date_added), ''), 'Month DD, YYYY') AS date_added,
    EXTRACT(YEAR FROM TO_DATE(NULLIF(TRIM(date_added), ''), 'Month DD, YYYY'))::INT AS year_added,
    release_year,
    -- Repair 3 records where duration shifted into rating; label remaining NULLs
    CASE
        WHEN rating LIKE '%min%' THEN 'UR'
        ELSE COALESCE(NULLIF(TRIM(rating), ''), 'Not Rated')
    END AS rating,
    -- Recover shifted durations & safely parse numeric duration
    CASE
        WHEN duration IS NULL AND rating LIKE '%min%'
            THEN NULLIF(SPLIT_PART(TRIM(rating), ' ', 1), '')::INT
        ELSE NULLIF(SPLIT_PART(TRIM(duration), ' ', 1), '')::INT
    END AS duration_value,
    CASE
        WHEN TRIM(type) = 'Movie' THEN 'Minutes'
        ELSE 'Seasons'
    END AS duration_unit,
    TRIM(listed_in) AS listed_in,
    TRIM(description) AS description
FROM netflix;

ALTER TABLE netflix_clean ADD PRIMARY KEY (show_id);

-- Indexes to optimize filtering and grouping in downstream analytical queries
CREATE INDEX idx_netflix_clean_type ON netflix_clean (type);
CREATE INDEX idx_netflix_clean_year_added ON netflix_clean (year_added);
CREATE INDEX idx_netflix_clean_rating ON netflix_clean (rating);


-- ----------------------------------------------------------------------------
-- 3. DATA NORMALIZATION (1NF VIEWS FOR MULTI-VALUED COLUMNS)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW netflix_genres AS
SELECT
    show_id,
    type,
    release_year,
    year_added,
    TRIM(UNNEST(STRING_TO_ARRAY(listed_in, ','))) AS genre
FROM netflix_clean;

CREATE OR REPLACE VIEW netflix_countries AS
SELECT
    show_id,
    type,
    rating,
    year_added,
    TRIM(UNNEST(STRING_TO_ARRAY(country, ','))) AS country
FROM netflix_clean
WHERE country <> 'Unknown';
