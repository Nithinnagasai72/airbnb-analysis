# Airbnb Listings Analysis — NYC (SQL + Power BI)

End-to-end data analysis project on NYC Airbnb listings: raw data is cleaned and queried in PostgreSQL, then visualized in an interactive Power BI dashboard to surface pricing, availability, and supply patterns across neighbourhoods.

## Objective

**Business question:** Which factor drives Airbnb pricing more in NYC — location, room type, or stay length?

This project answers that question end-to-end: raw listings data is cleaned and analyzed in PostgreSQL, then visualized in Power BI to directly compare how much each factor actually moves the average nightly price.

## Tools Used

- **SQL (PostgreSQL)** — data cleaning and business-question queries, including window functions and CTEs
- **Power BI** — interactive dashboard with KPI cards and DAX measures (including a pre-aggregated summary table with `RANKX`-based rankings)

## Project Structure

```
airbnb_analysis/
├── data/                          # Raw dataset (not included — see Dataset section)
├── sql/
│   ├── data_cleaning.sql              # Deduplication, null handling, text cleanup
│   ├── analysis_queries.sql           # Core business-question queries
│   ├── advanced_queries.sql           # Window functions, CTEs, ranking
│   └── dashboard_insight_queries.sql  # Price distribution, occupancy, demand-vs-price
├── powerbi/
│   └── airbnb_analysis.pbix       # Power BI dashboard
├── screenshots/
│   ├── power_bi_dashboard/        # Dashboard export
│   └── sql_queries_analysis_output/ # Query results from pgAdmin
└── README.md
```

## Dataset

NYC Airbnb listings data covering **225 distinct neighbourhoods**. The raw file is not committed to this repo due to size — download an NYC Airbnb listings dataset (e.g. Inside Airbnb or the Kaggle "NYC Airbnb" datasets), save it as `data/airbnb_data.csv`, and load it into PostgreSQL as `airbnb_data` before running the scripts below.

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

## Power BI Dashboard

![Airbnb Dashboard](screenshots/power_bi_dashboard/dashboard.png)

The dashboard (single page) is built entirely around the business question above:
- **A business-question header** stating what the dashboard answers, before any chart
- **Bottom 5 Lowest-Priced Neighbourhoods** and **Top 5 Highest-Priced Neighbourhoods** — both filtered to neighbourhoods with 30+ listings, using a small pre-aggregated summary table and DAX `RANKX` ranking columns
- **Avg price by room type** — bar chart across the four room types
- **AVG PRICE KPI card** — portfolio-wide benchmark
- **An insights panel** stating the single headline finding: location vs. room type vs. stay length, with the exact dollar ranges

## How to Reproduce

1. Load the raw CSV into PostgreSQL as a table named `airbnb_data`
2. Run `sql/data_cleaning.sql` to produce the cleaned `airbnb_cleaned` table
3. Run `sql/analysis_queries.sql` and `sql/advanced_queries.sql` to reproduce the analysis
4. Open `powerbi/airbnb_analysis.pbix` in Power BI Desktop, point the data source at your PostgreSQL database, and refresh

## Possible Next Steps

- Layer in occupancy/demand data (already covered in `sql/dashboard_insight_queries.sql`) to also answer "where should a new host list," not just "how should they price."
- Add a price-distribution histogram to complement the neighbourhood comparison.

## Author

Nithin Naga Sai
