-- Step 6. The data the models need, small enough to keep in data/. This is the first step that uses payments.
-- rx = all prescriptions. paid, units and rx_priced = only packages with both a payment and units.

-- National totals for every NDC9 on any list.
copy (
    select ndc9, q, sum(rx) as rx, sum(paid) as paid, sum(units) as units, sum(rx_priced) as rx_priced
    from national where ndc9 in (select ndc9 from lists) group by all order by ndc9, q
) to 'data/prices.parquet' (format parquet, compression zstd);

-- The same by state (50 states and DC), for the main list only. Hidden small counts are not included.
copy (
    with packages as (
        select left(ndc, 9) as ndc9, state, year * 4 + quarter - 1 as q, prescriptions as rx, amount_paid as paid, units, paid > 0 and units > 0 as priced
        from '{panel}/data/*/medicaid_payments_*.parquet'
        where state <> 'PR' and length(ndc) = 11 and left(ndc, 9) in (select ndc9 from lists where list = 'base') and prescriptions > 0)
    select ndc9, state, q, sum(rx)::int as rx, sum(paid) filter (priced)::decimal(12, 2) as paid, sum(units) filter (priced)::decimal(14, 3) as units,
        sum(rx) filter (priced)::int as rx_priced
    from packages where q between quarter_number('2013Q3') and quarter_number('2025Q4') group by all order by ndc9, state, q
) to 'data/state_prices.parquet' (format parquet, compression zstd, compression_level 19);

copy (select * from lists order by all) to 'data/lists.parquet' (format parquet, compression zstd);
