{{ config(materialized='table') }}

select
    *,
    case
        when r_score >= 4 and f_score >= 4 then 'Champions'
        when r_score >= 3 and f_score >= 3 then 'Loyal'
        when r_score >= 4 and f_score <= 2 then 'Promising / New'
        when r_score <= 2 and f_score >= 4 then 'At Risk'
        when r_score <= 2 and f_score = 3 then 'Needs Attention'
        when r_score >= 3 and f_score = 1 then 'One-Time (Recent)'
        when r_score <= 2 and f_score <= 2 then 'Lost / Dormant'
        when r_score = 3 and f_score = 2 then 'Developing'
        else 'Other'
    end as segment
from {{ ref('rfm_scored') }}