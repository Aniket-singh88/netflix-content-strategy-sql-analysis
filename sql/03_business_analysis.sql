-- ============================================================================
-- PHASE 4: BUSINESS & EXPLORATORY ANALYSIS (BASIC -> ADVANCED POSTGRESQL)
-- Requires: 02_etl_cleaning_and_views.sql (`netflix_clean`, `netflix_genres`, `netflix_countries`)
-- ============================================================================

-- Q1. Catalog Content Mix (Movies vs. TV Shows with Percentage Share)
SELECT
    type,
    COUNT(*) AS total_titles,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage_share
FROM netflix_clean
GROUP BY type
ORDER BY total_titles DESC;


-- Q2. Top 10 Content-Producing Countries & Format Split
SELECT
    country,
    COUNT(*) AS total_titles,
    COUNT(*) FILTER (WHERE type = 'Movie') AS total_movies,
    COUNT(*) FILTER (WHERE type = 'TV Show') AS total_tv_shows,
    ROUND(100.0 * COUNT(*) FILTER (WHERE type = 'TV Show') / COUNT(*), 1) AS tv_show_pct
FROM netflix_countries
GROUP BY country
ORDER BY total_titles DESC
LIMIT 10;


-- Q3. Year-over-Year (YoY) Catalog Growth & Cumulative Library Size
WITH yearly_additions AS (
    SELECT
        year_added,
        COUNT(*) AS titles_added
    FROM netflix_clean
    WHERE year_added IS NOT NULL
    GROUP BY year_added
)
SELECT
    year_added,
    titles_added,
    SUM(titles_added) OVER (ORDER BY year_added) AS cumulative_catalog,
    LAG(titles_added) OVER (ORDER BY year_added) AS prev_year_added,
    ROUND(
        100.0 * (titles_added - LAG(titles_added) OVER (ORDER BY year_added))
        / NULLIF(LAG(titles_added) OVER (ORDER BY year_added), 0),
        1
    ) AS yoy_growth_pct
FROM yearly_additions
ORDER BY year_added;


-- Q4. Top 3 Most Popular Genres in Each of the Top 5 Countries
WITH country_genre_counts AS (
    SELECT
        c.country,
        g.genre,
        COUNT(DISTINCT c.show_id) AS total_titles,
        DENSE_RANK() OVER (
            PARTITION BY c.country
            ORDER BY COUNT(DISTINCT c.show_id) DESC
        ) AS genre_rank
    FROM netflix_countries c
    JOIN netflix_genres g
        ON c.show_id = g.show_id
    WHERE c.country IN ('United States', 'India', 'United Kingdom', 'Japan', 'South Korea')
    GROUP BY c.country, g.genre
)
SELECT
    country,
    genre,
    total_titles,
    genre_rank
FROM country_genre_counts
WHERE genre_rank <= 3
ORDER BY country, genre_rank;


-- Q5. Content Freshness & Release-to-Netflix Lag Analysis (Mean vs. Median)
WITH release_lag AS (
    SELECT
        type,
        (year_added - release_year) AS lag_years,
        CASE
            WHEN (year_added - release_year) <= 0 THEN 'Same Year (Originals / Day-and-Date)'
            WHEN (year_added - release_year) BETWEEN 1 AND 3 THEN '1–3 Years (Recent)'
            WHEN (year_added - release_year) BETWEEN 4 AND 10 THEN '4–10 Years (Catalog)'
            ELSE '10+ Years (Classic / Library)'
        END AS freshness_tier
    FROM netflix_clean
    WHERE year_added IS NOT NULL
      AND (year_added - release_year) >= 0
)
SELECT
    type,
    freshness_tier,
    COUNT(*) AS total_titles,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY type), 1) AS pct_within_type,
    ROUND(AVG(lag_years), 1) AS avg_lag_years,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY lag_years) AS median_lag_years
FROM release_lag
GROUP BY type, freshness_tier
ORDER BY type, total_titles DESC;


-- Q6. Maturity Rating Distribution by Content Type
SELECT
    type,
    rating,
    COUNT(*) AS total_titles,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY type), 1) AS pct_within_type
FROM netflix_clean
GROUP BY type, rating
ORDER BY type, total_titles DESC;


-- Q7. Top 10 Most Prolific Directors on Netflix (Excluding 'Unknown')
SELECT
    TRIM(UNNEST(STRING_TO_ARRAY(director, ','))) AS director_name,
    COUNT(*) AS total_titles,
    COUNT(*) FILTER (WHERE type = 'Movie') AS movies,
    COUNT(*) FILTER (WHERE type = 'TV Show') AS tv_shows
FROM netflix_clean
WHERE director <> 'Unknown'
GROUP BY director_name
ORDER BY total_titles DESC
LIMIT 10;


-- Q8. Seasonality Analysis: Which Months See the Highest Content Drops?
SELECT
    EXTRACT(MONTH FROM date_added)::INT AS month_num,
    TRIM(TO_CHAR(date_added, 'Month')) AS month_name,
    COUNT(*) AS total_titles_added,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_catalog
FROM netflix_clean
WHERE date_added IS NOT NULL
GROUP BY month_num, month_name
ORDER BY total_titles_added DESC;


-- Q9. Content Theme Classification via NLP Keyword Matching (Regex)
SELECT
    CASE
        WHEN description ~* '\m(kill|murder|violence|crime|cartel|drug|blood|gang|assassin)\M'
            THEN 'Dark / Crime & Violence'
        ELSE 'General / Family & Drama'
    END AS content_theme,
    type,
    COUNT(*) AS total_titles,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY type), 1) AS pct_within_type
FROM netflix_clean
GROUP BY content_theme, type
ORDER BY type, total_titles DESC;


-- Q10a. Longest-Running TV Shows (Top 10 by Season Count)
SELECT
    title,
    country,
    release_year,
    rating,
    duration_value AS total_seasons
FROM netflix_clean
WHERE type = 'TV Show'
  AND duration_value IS NOT NULL
ORDER BY duration_value DESC, release_year ASC
LIMIT 10;


-- Q10b. Average Movie Runtime Across Top Genres (Genres with 100+ Movies)
SELECT
    g.genre,
    COUNT(*) AS movie_count,
    ROUND(AVG(c.duration_value), 1) AS avg_runtime_minutes,
    MIN(c.duration_value) AS min_runtime,
    MAX(c.duration_value) AS max_runtime
FROM netflix_clean c
JOIN netflix_genres g
    ON c.show_id = g.show_id
WHERE c.type = 'Movie'
  AND c.duration_value IS NOT NULL
GROUP BY g.genre
HAVING COUNT(*) >= 100
ORDER BY avg_runtime_minutes DESC;
