{{ config(materialized='table') }}

select
    a.priority,
    s.segment,
    count(*) as customers,
    round(100.0 * count(*) / sum(count(*)) over (), 1) as pct_customers,
    round(sum(s.monetary), 0) as total_value,
    round(100.0 * sum(s.monetary) / sum(sum(s.monetary)) over (), 1) as pct_value,
    a.recommended_action
from {{ ref('rfm_segments') }} s
join {{ ref('segment_actions') }} a
    on s.segment = a.segment
group by a.priority, s.segment, a.recommended_action
order by a.priority