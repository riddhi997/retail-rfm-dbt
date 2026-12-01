{{ config(materialized='table') }}

select
    customer_id,
    recency,
    frequency,
    monetary,
    -- r_score: NTILE(5) over recency, descending (recent = high)
    NTILE(5) OVER (ORDER BY recency DESC) AS r_score,
    -- m_score: NTILE(5) over monetary, ascending (high spend = high)
    NTILE(5) OVER (ORDER BY monetary ASC) AS m_score,
    -- f_score: CASE bands — 1→1, 2→2, 3-4→3, 5-10→4, 11+→5
    CASE WHEN frequency=1 THEN 1
    WHEN frequency=2 THEN 2
    WHEN frequency BETWEEN 3 AND 4 THEN 3
    WHEN frequency BETWEEN 5 AND 10 THEN 4
    ELSE 5
    END AS f_score
from {{ ref('rfm_base') }}