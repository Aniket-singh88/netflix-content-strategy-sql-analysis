# Netflix Content Strategy & Catalog Analysis (PostgreSQL)

An end-to-end SQL data analytics and ETL project examining **8,807 Netflix movies and TV shows**. The pipeline profiles raw CSV staging data, repairs schema-shift and formatting anomalies, normalizes multi-valued fields into First Normal Form (1NF) views, and answers **10 core business questions** around content mix, international expansion, release freshness, seasonality, and maturity targeting.

---

## Project Structure

```text
netflix-content-strategy-sql-analysis/
├── README.md
└── sql/
    ├── 01_schema_and_audit.sql        # Staging DDL, CSV load instructions & raw data profiling
    ├── 02_etl_cleaning_and_views.sql  # ETL cleaning (netflix_clean), indexes & 1NF views
    └── 03_business_analysis.sql       # 10 business & exploratory SQL queries (Basic -> Advanced)
```

---

## Tech Stack & SQL Concepts Used

- **Database:** PostgreSQL / pgAdmin 4
- **Data Cleaning & ETL:** Staging-to-production pipeline (`CREATE TABLE AS`), `TRIM()`, `NULLIF()`, `COALESCE()`, `TO_DATE()`, `SPLIT_PART()`, `CASE WHEN`
- **Data Modeling & Performance:** Primary key enforcement, B-tree indexes (`type`, `year_added`, `rating`), 1NF normalization views via `STRING_TO_ARRAY()` + `UNNEST()`
- **Advanced Analytics:** Common Table Expressions (CTEs), Window Functions (`SUM() OVER`, `LAG()`, `DENSE_RANK()`), `FILTER (WHERE ...)`, `PERCENTILE_CONT(0.5)` median lag, and Case-Insensitive Regex (`~*`)

---

## Data Quality Audit & ETL Cleaning Log

Before running any analysis (`sql/01_schema_and_audit.sql` → `sql/02_etl_cleaning_and_views.sql`), the raw `netflix` staging table was profiled and standardized into `netflix_clean`:

1. **Missing Value Imputation:** Replaced `NULL` / blank entries in `director` (2,634 rows), `country` (831 rows), and `castt` (825 rows) with `'Unknown'`, and missing `rating` values with `'Not Rated'`.
2. **Shifted Column Repair:** Identified and repaired 3 records (`s5542`, `s5795`, `s5814`) where movie runtimes (`74 min`, `84 min`, `66 min`) had shifted into the `rating` column—recovering `duration_value` and relabeling `rating` as `'UR'`.
3. **Whitespace & Date Standardization:** Stripped leading whitespace across 88 `date_added` records using `TRIM()` before parsing into ISO `DATE` (`TO_DATE(..., 'Month DD, YYYY')`) and extracting `year_added`.
4. **Duration Parsing:** Split mixed text durations (`'90 min'`, `'2 Seasons'`) into integer `duration_value` and standardized `duration_unit` (`'Minutes'` / `'Seasons'`).
5. **1NF Normalization Views:** Built `netflix_genres` and `netflix_countries` using `STRING_TO_ARRAY()` + `UNNEST()` so multi-genre and multi-country co-productions are counted accurately without aggregation bias.

---

## Business Questions Covered (`sql/03_business_analysis.sql`)

| # | Business Question | Key SQL Concepts |
| :--- | :--- | :--- |
| **Q1** | Catalog content mix (Movies vs. TV Shows share) | `GROUP BY`, `SUM(COUNT(*)) OVER ()` |
| **Q2** | Top 10 content-producing countries & format split | `FILTER (WHERE ...)`, 1NF `netflix_countries` view |
| **Q3** | Year-over-Year (YoY) catalog growth & cumulative library size | CTE, `LAG()`, running `SUM() OVER (ORDER BY ...)` |
| **Q4** | Top 3 most popular genres across top 5 producing countries | Multi-view `JOIN`, `DENSE_RANK() OVER (PARTITION BY ...)` |
| **Q5** | Content freshness & release-to-Netflix lag (Mean vs. Median) | `CASE` bucketing, `AVG()`, `PERCENTILE_CONT(0.5)` |
| **Q6** | Maturity rating distribution by content type | Window percentage share (`PARTITION BY type`) |
| **Q7** | Top 10 most prolific directors (excluding `'Unknown'`) | `UNNEST(STRING_TO_ARRAY(...))`, `FILTER` |
| **Q8** | Monthly seasonality of catalog additions | `EXTRACT(MONTH ...)`, `TO_CHAR()`, `OVER ()` |
| **Q9** | Content theme classification via description keywords | PostgreSQL Regex (`~*` with `\m...\M` word boundaries) |
| **Q10** | Longest-running TV shows & average movie runtime by top genres | `JOIN`, `HAVING COUNT(*) >= 100`, `MIN/AVG/MAX` |

---

## Key Business Findings & Recommendations

- **Catalog Mix:** Movies make up **69.62%** (6,131 titles) of the catalog and TV Shows **30.38%** (2,676 titles), with rapid TV expansion during 2016–2020.
- **Regional Localization Strategy:** While the US leads total volume and India ranks #2 (heavily Movie-driven), **South Korea** and **Japan** skew strongly toward **TV Shows** (K-dramas and Anime), highlighting strong demand for serialized regional originals.
- **Audience & Maturity Positioning:** **TV-MA** is the single largest rating category (3,207 titles / 36.4%), reflecting Netflix's emphasis on mature, adult-targeted programming.
- **Release Freshness:** Over half of TV Shows arrive on Netflix in the **same calendar year** as their original release (`median lag: 0 years`), whereas feature films typically carry multi-year licensing delays.

---

## How to Run Locally

1. Download the public Netflix Movies and TV Shows dataset (`netflix_titles.csv`, 8,807 rows) from Kaggle (Shivam Bansal's Netflix dataset).
2. Create a PostgreSQL database (e.g., `netflix_db`) in pgAdmin 4 or `psql`.
3. Update the CSV file path in `sql/01_schema_and_audit.sql` and run the scripts in order:
   1. `sql/01_schema_and_audit.sql` — creates the `netflix` staging table, loads `netflix_titles.csv`, and runs data quality checks.
   2. `sql/02_etl_cleaning_and_views.sql` — builds `netflix_clean`, creates indexes, and creates `netflix_genres` & `netflix_countries`.
   3. `sql/03_business_analysis.sql` — executes all 10 analytical queries.
