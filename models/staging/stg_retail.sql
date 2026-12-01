{{ config(materialized='table') }}

with raw_union as (
    select * from {{ source('raw', 'Year 2009-2010') }}
    union all
    select * from {{ source('raw', 'Year 2010-2011') }}
)

select
    Invoice,
    StockCode,
    Description,
    -- cast Quantity to integer
    CAST(Quantity AS INTEGER) AS quantity,
    -- convert the Excel serial InvoiceDate to a real timestamp days since 1899-12-30
    (DATE '1899-12-30'+CAST(InvoiceDate AS DOUBLE)*INTERVAL'1 day') AS invoice_date,
    -- cast Price to double
    CAST(Price AS DOUBLE) AS price,
    -- cast "Customer ID" to integer, alias as customer_id
    CAST("Customer ID" AS INTEGER) AS customer_id,
    Country as country,
    -- compute total_price
    (CAST(Quantity AS INTEGER)*CAST(Price AS DOUBLE)) AS total_price
from raw_union
where
    -- drop null customer ids
    "Customer ID" IS NOT NULL
    -- drop cancellations (invoice starts with C)
    AND NOT starts_with(Invoice, 'C')
    -- drop non-positive quantity
    AND CAST(Quantity AS INTEGER) > 0
    -- drop non-positive price
    AND CAST(Price AS DOUBLE) > 0
    -- drop the admin stock codes
    AND StockCode NOT IN (
        'POST','DOT','M','D','C2','S',
        'BANK CHARGES','ADJUST','AMAZONFEE','CRUK','TEST001','PADS'
    )