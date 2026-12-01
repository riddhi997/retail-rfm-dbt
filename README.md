# Retail Customer Segmentation — RFM Pipeline (dbt + DuckDB)

An end-to-end analytics-engineering pipeline that turns raw retail transaction data into customer segments and recommended actions. It takes ~1 million messy sales rows and produces, for each customer, a recency/frequency/monetary profile, a named segment (Champions, At Risk, Lost/Dormant, …), and a prioritised action a marketing team can act on.

Built with **dbt** and **DuckDB**, the entire transformation — cleaning, scoring, segmentation — is written in **SQL**, versioned, tested, and documented.

---

## Why this matters

Most customers never come back, and a small share drive most of the value. A business that treats every customer the same wastes marketing spend on people who are already loyal (and need no nudge) or on people who are long gone (and won't return). Segmenting customers by behaviour lets a business point its limited resources where they actually change the outcome — winning back valuable customers who are slipping away, and converting newcomers into regulars.

This pipeline produces that segmentation, and attaches a recommended action to each segment so the analysis ends in something an owner can act on, not just a table of numbers.

---

## What this project demonstrates

- Cleaning a **real, messy** public dataset with explicit, defensible rules.
- Modelling a full **raw → staging → marts** pipeline in dbt.
- **Advanced SQL**: window functions (`NTILE`), aggregations, CASE logic, joins.
- **Data quality tests** that encode the pipeline's assumptions and catch drift.
- **Documentation** with descriptions and an auto-generated lineage graph.
- A **reusable template**: any transactional business can run the same pipeline on its own sales data.

---

## The data

[**Online Retail II**](https://archive.ics.uci.edu/dataset/502/online+retail+ii) (UCI Machine Learning Repository) — real transactions from a UK-based online gift retailer, **December 2009 to December 2011**. Roughly **1,067,000 rows** across two Excel sheets; one row is a single line item on an invoice.

It is genuinely messy — guest checkouts with no customer ID, cancellations and returns, administrative line items, and Excel-encoded dates — which makes the cleaning layer a real part of the work rather than a formality.

---

## Pipeline

![Pipeline lineage](dbt pipeline.webp)

\```
raw Excel (2 sheets)
        │
        ▼
   stg_retail        cleaned transactions (typed, filtered)
        │
        ▼
   rfm_base          one row per customer: recency, frequency, monetary
        │
        ▼
   rfm_scored        1–5 scores for R, F, M
        │
        ▼
   rfm_segments      named segment per customer
        │
        ▼
   segment_summary   segments + counts + value + recommended action
        ▲
        │
   segment_actions   (seed) segment → priority → action
\```

**Models**

| Model | What it does |
|---|---|
| `stg_retail` | Reads both Excel sheets directly, casts types (including Excel serial dates → timestamps), and removes rows that would distort the analysis: guest checkouts (no customer ID), cancellations/returns, non-positive quantities and prices, and non-product admin codes. ~1.07M → **802,638** rows, **5,852** customers. |
| `rfm_base` | Collapses transactions to one row per customer — **recency** (days since last purchase, vs. a snapshot date), **frequency** (distinct invoices), **monetary** (total spend). |
| `rfm_scored` | Assigns 1–5 scores. Recency and monetary via `NTILE(5)` quintiles; frequency via business-rule bands (ties at low visit counts make quintiles unreliable). |
| `rfm_segments` | Maps score combinations to named segments. Segments are defined on **recency × frequency** (lifecycle), with monetary reserved for prioritising within a segment. |
| `segment_summary` | Final deliverable: each segment with customer count, share of customers, total and share of value, priority, and recommended action (joined from the seed). |
| `segment_actions` *(seed)* | Hand-maintained mapping of segment → priority → recommended action. |

---

## Key findings

Value is **heavily concentrated**. Champions are ~24% of customers but ~68% of revenue; the largest segment by headcount (Lost/Dormant, ~28% of customers) accounts for only ~4% of value.

| Segment | Customers | % customers | % of value |
|---|--:|--:|--:|
| Champions | 1,390 | 23.8% | 68.5% |
| Loyal | 1,188 | 20.3% | 14.5% |
| At Risk | 287 | 4.9% | 5.7% |
| Lost / Dormant | 1,631 | 27.9% | 4.0% |
| Needs Attention | 424 | 7.2% | 3.4% |
| Promising / New | 509 | 8.7% | 2.6% |
| Developing | 176 | 3.0% | 0.7% |
| One-Time (Recent) | 247 | 4.2% | 0.6% |

*Caveat: the Champion value share is inflated by a few very large accounts (wholesale-scale orders), so "~two-thirds of value concentrates in Champions" is the honest reading rather than a precise figure.*

**Prioritisation** is by *where action changes the outcome*, not by raw value: At Risk first (valuable customers actively leaving), then the on-the-fence segments where a nudge has leverage, with Champions lower — not because they matter less, but because they are already loyal and need protecting cheaply, not winning back.

---

## Tech stack

- **dbt** (dbt-core) — transformation, testing, documentation
- **DuckDB** — local analytical database; reads the source Excel directly
- **SQL** — all transformation logic
- **DBeaver** — querying and inspecting the built tables

No Excel work was done by hand — the raw spreadsheets are read and transformed entirely in SQL.

---

## Data quality tests

Run with `dbt test`. The pipeline asserts:

- `customer_id` is **unique** and **not null** in the RFM models (one row per customer).
- `r_score`, `f_score`, `m_score` fall within **1–5**.
- `segment` is always one of the **eight** defined segment names.

These encode the pipeline's assumptions, so if future data violates one, the failure surfaces immediately instead of silently producing wrong output.

---

## Running it

Requires Python with `dbt-duckdb` installed.

\```bash
pip install dbt-duckdb

# point the source at your local copy of online_retail_II.xlsx
# (configured in models/sources.yml)

dbt seed     # load the segment_actions reference table
dbt run      # build the pipeline, raw → segment_summary
dbt test     # run the data quality checks
dbt docs generate && dbt docs serve   # browse docs + lineage graph
\```

---

## Roadmap

- **Interactive dashboard** (Tableau) on the segment models, so an owner can explore the segments visually.
- **K-means clustering** on the RFM features, as a data-driven comparison against the rule-based segments — validating whether the hand-defined boundaries match the structure in the data.
