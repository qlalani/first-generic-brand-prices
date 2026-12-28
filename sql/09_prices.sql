-- Step 9. The data the models need, small enough to keep in data/. This is the first step that uses payments.
-- rx = all prescriptions. paid, units and rx_priced = only packages with both a payment and units.

-- National totals for every NDC9 on any list.
copy (
    select ndc9, q, sum(rx) as rx, sum(paid) as paid, sum(units) as units, sum(rx_priced) as rx_priced
    from national where ndc9 in (select ndc9 from lists) group by all order by ndc9, q
) to 'data/prices.parquet' (format parquet, compression zstd);

-- The same by state (50 states and DC), for the main list only. Hidden small counts are not included.
copy (
    with packages as (
        select left("NDC", 9) as ndc9, "State" as state, "Year"::int * 4 + "Quarter"::int - 1 as q, "Number of Prescriptions"::double as rx,
            "Total Amount Reimbursed"::double as paid, "Units Reimbursed"::double as units, paid > 0 and units > 0 as priced
        from read_parquet('raw/sdud_20??.parquet')
        where "State" not in ('XX', 'PR') and length("NDC") = 11 and left("NDC", 9) in (select ndc9 from lists where list = 'base')
            and "Number of Prescriptions"::double > 0)
    select ndc9, state, q, sum(rx)::int as rx, sum(paid) filter (priced)::decimal(12, 2) as paid, sum(units) filter (priced)::decimal(14, 3) as units,
        sum(rx) filter (priced)::int as rx_priced
    from packages where q between quarter_number('2013Q3') and quarter_number('2025Q4') group by all order by ndc9, state, q
) to 'data/state_prices.parquet' (format parquet, compression zstd, compression_level 19);

copy (select * from lists order by all) to 'data/lists.parquet' (format parquet, compression zstd);
