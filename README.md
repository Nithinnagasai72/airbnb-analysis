# Airbnb Listings Analysis — NYC (SQL · Snowflake · dbt · Power BI)

End-to-end data project on NYC Airbnb listings, built in two versions:

- **v1 — Analysis:** raw data cleaned and queried in PostgreSQL, then visualized in a Power BI dashboard to answer a pricing question.
- **v2 — Cloud data pipeline:** the same data loaded into **Snowflake**, transformed and tested with **dbt** (staging → marts), and served to a **Power BI** dashboard connected directly to Snowflake.

## Objective

**Business question:** Which factor drives Airbnb pricing more in NYC — location, room type, or stay length?

v1 answers that question end-to-end. v2 rebuilds the data preparation as a reproducible, tested pipeline, the way it would run in a data team.

## Tools Used

| Area | v1 | v2 |
|---|---|---|
| Storage | PostgreSQL | Snowflake (database `AIRBNB`, schemas `RAW` and `STAGING`) |
| Transformation | SQL scripts | dbt (`dbt-snowflake`), Jinja `source()` / `ref()` |
| Data quality | Manual checks | dbt tests (`not_null`, `accepted_values`) |
| Documentation | README | dbt docs + lineage graph |
| Dashboard | Power BI (DAX, `RANKX`) | Power BI connected to Snowflake (Import mode, DAX measure) |
| Security | — | Snowflake service user with RSA key-pair authentication |

## Project Structure

```
airbnb-analysis/
├── sql/                               # v1 — PostgreSQL scripts
│   ├── data_cleaning.sql              # Deduplication, null handling, text cleanup
│   ├── analysis_queries.sql           # Core business-question queries
│   ├── advanced_queries.sql           # Window functions, CTEs, ranking
│   └── dashboard_insight_queries.sql  # Price distribution, occupancy, demand-vs-price
├── dbt/                               # v2 — dbt project (Snowflake)
│   ├── dbt_project.yml
│   └── models/
│       ├── staging/
│       │   ├── sources.yml            # raw.listings → AIRBNB.RAW.LISTINGS
│       │   ├── stg_listings.sql       # cleaning model
│       │   └── schema.yml             # data tests
│       └── marts/
│           ├── mart_quartiers.sql     # one row per neighbourhood (30+ listings)
│           └── mart_boroughs.sql      # one row per borough
├── powerbi/
│   ├── airbnb_analysis.pbix           # v1 dashboard (PostgreSQL)
│   └── airbnb_dashboards.pbix         # v2 dashboard (Snowflake)
├── screenshots/
│   ├── power_bi dashboard/            # v1 dashboard export
│   ├── sql_queries_analysis_otput/    # v1 query results from pgAdmin
│   ├── dbt/                           # v2 lineage graph
│   └── power_bi_snowflake/            # v2 dashboard export
└── README.md
```

## Dataset

NYC Airbnb listings (Kaggle "Airbnb Open Data", ~102,600 rows). The raw file is not committed to this repo due to size — download it, then load it into PostgreSQL (v1) or Snowflake (v2) as described below.

---

# v2 — Cloud Data Pipeline (Snowflake + dbt + Power BI)

## Architecture

```
CSV ──► Snowflake RAW.LISTINGS ──► dbt staging ──► dbt marts ──► Power BI
         (102,591 rows)          stg_listings     mart_quartiers   KPI cards
                                 (102,562 rows)   mart_boroughs    + charts
                                  + 4 tests
```

![dbt lineage graph](screenshots/dbt/lineage_graph.png)

## dbt Models

**`stg_listings`** (staging, materialized as a table) reads the raw table through `{{ source('raw', 'listings') }}` and:
- fixes misspelled borough names (`Manhatan` → `Manhattan`, `Brookln` → `Brooklyn`) with `CASE WHEN`
- fixes a casing issue in neighbourhood names from the source file (`Hell'S Kitchen` → `Hell's Kitchen`) with `REPLACE`
- removes rows with an `Unknown` borough or a missing price
- → **102,562 rows** (29 rows removed from 102,591)

**`mart_quartiers`** (`ref('stg_listings')`): number of listings and average price per neighbourhood, keeping only neighbourhoods with **more than 30 listings** (`HAVING COUNT(*) > 30`) so that averages are reliable → **154 rows**.

**`mart_boroughs`** (`ref('stg_listings')`): number of listings, average price and number of distinct neighbourhoods (`COUNT(DISTINCT neighbourhood)`) per borough → **5 rows**.

## Data Quality

Tests defined in `models/staging/schema.yml`, run with `dbt build` (run + test):
- `not_null` on `id`, `price` and `neighbourhood_group`
- `accepted_values` on `neighbourhood_group`: Manhattan, Brooklyn, Queens, Bronx, Staten Island

Result: **PASS=7** (3 models + 4 tests).

Reconciliation check: the listings in `mart_boroughs` add up to **102,562**, exactly the row count of `stg_listings` — no listing lost or counted twice.

## Power BI Dashboard (connected to Snowflake)

![Airbnb Snowflake Dashboard](screenshots/power_bi_snowflake/dashboard.png)

- Connected with the Snowflake connector (key-pair authentication), **Import mode**
- **KPI cards:** Total listings **102,562** · Average weighted price **$625.29** · Total neighbourhoods **226**
- **Listings by borough** (column chart)
- **Top 10 neighbourhoods** by number of listings (bar chart with a Top N filter)

The average price card uses a DAX measure weighted by the number of listings, instead of averaging the borough averages:

```DAX
Prix Moyen Pondere =
DIVIDE(
    SUMX(MART_BOROUGHS, MART_BOROUGHS[NB_ANNONCES] * MART_BOROUGHS[PRIX_MOYEN]),
    SUM(MART_BOROUGHS[NB_ANNONCES])
)
```

It returns $625.29, consistent with the v1 portfolio-wide average ($625.30). A simple average of the five borough averages would give $626.29 (each borough counted equally, so Staten Island — under 1% of listings — would weigh 20%).

## v2 Insights

- **Supply is concentrated:** Manhattan (43,789) and Brooklyn (41,840) hold about **83%** of all listings; Staten Island has only 955.
- **Top neighbourhoods by supply:** Bedford-Stuyvesant (7,936), Williamsburg (7,770) and Harlem (5,463).
- **Average prices are almost identical across boroughs** ($622–$630). In real NYC data, Manhattan would be far more expensive, which suggests the prices in this public dataset are partly synthetic — worth keeping in mind before drawing pricing conclusions.

## Problems Solved

- **A test failed because the rule was wrong, not the data:** the first `accepted_values` list forgot Queens.
- **KPI card showed 5 instead of 102,562:** the column was set to "Don't summarize", so Power BI counted rows instead of summing them. Fixed the column's summarization (Sum) and data type (Whole number); caught by comparing with the known total.
- **Average of averages:** replaced a simple average of borough averages with a weighted DAX measure.
- **Top 10 sorted alphabetically:** the Top N filter was ranking by `First QUARTIER` (name) instead of `Sum of NB_ANNONCES`.
- **Data issue fixed at the source:** `Hell'S Kitchen` appeared in the dashboard; it came from the raw file, so it was fixed once in `stg_listings` and flowed through the marts to Power BI after `dbt build` and a refresh, with row counts unchanged.

## How to Reproduce (v2)

1. Load the CSV into Snowflake as `AIRBNB.RAW.LISTINGS`.
2. Create a `profiles.yml` (outside the repo) for the `airbnb_project` profile, pointing to your Snowflake account, warehouse and the `STAGING` schema.
3. From the `dbt/` folder: `dbt debug`, then `dbt build`, then `dbt docs generate` and `dbt docs serve` for the lineage graph.
4. Open `powerbi/airbnb_dashboards.pbix`, point the Snowflake source to your account and refresh.

Credentials (`profiles.yml`, private keys) are never committed to this repository.

---

# v1 — SQL Analysis (PostgreSQL + Power BI)

## Data Cleaning (`sql/data_cleaning.sql`)

- Created a working table (`airbnb_cleaned`) separate from the raw import
- Filled missing `reviews_per_month` values with `0`
- Trimmed whitespace from the `neighbourhood` field
- Checked for duplicate listing IDs

## Analysis Performed

**Core queries** (`sql/analysis_queries.sql`):
- Average price and total listings by neighbourhood
- Average price by room type
- Top 10 most expensive listings
- Availability distribution and availability-based price segmentation
- Estimated revenue by neighbourhood
- Price behavior by stay length (short / medium / long stay)
- High-price outlier detection (>$500/night)

**Advanced queries** (`sql/advanced_queries.sql`):
- Top 5 priciest and top 10 highest-supply neighbourhoods
- Room type distribution and average reviews by room type
- Listings ranked by price using `RANK() OVER (...)`
- Above-average and above-threshold pricing using subqueries and CTEs

**Insight queries** (`sql/dashboard_insight_queries.sql`):
- Price distribution buckets (for a histogram)
- Median price (robust to outliers)
- Estimated occupancy rate by neighbourhood
- Demand (reviews per month) vs. price tier

## Key Insights

- **Location is the dominant price driver.** Among neighbourhoods with a reliable sample size (30+ listings), average price ranges from ~$472 (Randall Manor) to ~$743 (Morris Heights) — a swing of about **$270**.
- **Room type has a much smaller effect.** Hotel Room averages $668/night versus ~$625/night for Private Room and Entire Home/Apt — a range of only about **$43**.
- **Stay length barely moves price at all.** Short-, medium-, and long-stay listings average $627, $623, and $619/night respectively — a range of just **$7**, suggesting minimum-night requirements aren't a meaningful pricing lever.
- **Bottom line:** location swings price roughly **6x more than room type** and **38x more than stay length** — where a listing is matters far more than what kind of space it is or how long guests stay.
- **Portfolio-wide average price is $625.30/night** across the dataset.

Note: extreme neighbourhoods with very few listings (e.g. a single listing at $1,042/night) were excluded from the location comparison, since an average of 1–4 listings isn't a reliable price signal. Only neighbourhoods with 30+ listings were used for the highest/lowest price comparison above.

## Power BI Dashboard (v1)

![Airbnb Dashboard](screenshots/power_bi%20dashboard/dashboard.png)

The dashboard (single page) is built entirely around the business question above:
- **A business-question header** stating what the dashboard answers, before any chart
- **Bottom 5 Lowest-Priced Neighbourhoods** and **Top 5 Highest-Priced Neighbourhoods** — both filtered to neighbourhoods with 30+ listings, using a small pre-aggregated summary table and DAX `RANKX` ranking columns
- **Avg price by room type** — bar chart across the four room types
- **AVG PRICE KPI card** — portfolio-wide benchmark
- **An insights panel** stating the single headline finding: location vs. room type vs. stay length, with the exact dollar ranges

## How to Reproduce (v1)

1. Load the raw CSV into PostgreSQL as a table named `airbnb_data`
2. Run `sql/data_cleaning.sql` to produce the cleaned `airbnb_cleaned` table
3. Run `sql/analysis_queries.sql` and `sql/advanced_queries.sql` to reproduce the analysis
4. Open `powerbi/airbnb_analysis.pbix` in Power BI Desktop, point the data source at your PostgreSQL database, and refresh

## Possible Next Steps

- Add more dbt tests (e.g. `unique` on `id`, price range checks) and a least-privilege read-only role for Power BI.
- Layer in occupancy/demand data (already covered in `sql/dashboard_insight_queries.sql`) to also answer "where should a new host list," not just "how should they price."
- Add a price-distribution histogram to complement the neighbourhood comparison.

## Author

Nithin Naga Sai
