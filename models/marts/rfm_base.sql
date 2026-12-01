

{{ config(materialized='table') }}

WITH snapshot AS (SELECT MAX(invoice_date)+INTERVAL'1 day' AS snapshot_date FROM {{ ref('stg_retail') }})
SELECT customer_id, DATE_DIFF('day',MAX(invoice_date),s.snapshot_date) AS recency,
COUNT(DISTINCT Invoice) AS frequency,
SUM(total_price) AS monetary
FROM {{ ref('stg_retail') }}
CROSS JOIN snapshot s
GROUP BY customer_id, s.snapshot_date


