-- Step 7. Two descriptions of the treated markets, by quarters from entry (k). No model.
create or replace table market_sales as
with products_in_market as (
    select market_id, ndc9, stack as e, 'brand' as role from lists where list = 'base' and treated = 1
    union all
    select o.market_id, o.ndc9, t.entry_q, o.drug_type from drugs o join treated_main t using (market_id)
    where t.problem is null and o.drug_type in ('generic', 'authorized generic', 'NDA under a generic name') and o.name not like '%DILUENT FOR%'
        and o.ndc9 not in (select ndc9 from lists where list = 'base' and treated = 1)),
strengths as (
    select l.ndc9, min(p.strength) as strength from link_products l join products p on p.application = l.application and p.product = l.product
    group by 1 having count(distinct p.strength) = 1),
one_unit as (
    select m.ndc9, a.market_id, min(unit) as unit from listings m join products_in_market a on a.ndc9 = m.ndc9 and m.q between e - 12 and e + 12
    group by all having count(distinct unit) = 1)
select a.*, s.strength, u.unit, n.q - a.e as k, sum(n.rx) as rx, sum(paid) as paid, sum(units) as units, sum(rx_priced) as rx_priced
from products_in_market a join national n on n.ndc9 = a.ndc9 and n.q between a.e - 12 and a.e + 12
left join strengths s on s.ndc9 = a.ndc9 left join one_unit u on u.ndc9 = a.ndc9 and u.market_id = a.market_id
group by all;

-- Question 2: the brand's share of the market's prescriptions.
create or replace table shares as
select market_id, k, sum(rx) filter (role = 'brand') as brand_rx, sum(rx) filter (role = 'authorized generic') as authorized_generic_rx, sum(rx) as all_rx
from market_sales group by all having sum(rx) > 0;
copy (
    select k as quarter, count(*) as markets, median(coalesce(brand_rx, 0) / all_rx) as brand_share,
        quantile_cont(coalesce(brand_rx, 0) / all_rx, .25) as brand_p25, quantile_cont(coalesce(brand_rx, 0) / all_rx, .75) as brand_p75,
        median(coalesce(authorized_generic_rx, 0) / all_rx) as authorized_generic_share,
        quantile_cont(coalesce(authorized_generic_rx, 0) / all_rx, .75) as authorized_generic_p75
    from shares group by 1 order by 1
) to 'outputs/tables/prescription_shares.csv' (header);

-- Question 3: payment per unit for brand and generic together, and for the brand alone. Only strengths sold both ways are used, and the mix of
-- strengths is fixed at the brand's units in the year before entry, so a change in the mix cannot move the index.
create or replace table payment_index as
with usable as (                            -- the same unit rule as the main model: units per prescription within 5 times the median
    select *, median(units / rx_priced) over (partition by market_id, ndc9) as usual
    from market_sales where strength is not null and unit is not null and paid > 0
    qualify units / rx_priced between usual / 5 and usual * 5),
strengths as (
    select market_id, strength, unit, k, sum(units) filter (role = 'brand') as brand_units, sum(paid) / sum(units) as price,
        sum(paid) filter (role = 'brand') / sum(units) filter (role = 'brand') as brand_price, bool_or(role = 'generic') as has_generic
    from usable group by all),
basket as (
    select market_id, strength, unit, sum(brand_units) filter (k between -4 and -1) as fixed_units from strengths group by all
    having fixed_units > 0 and bool_or(has_generic and k >= 0) and bool_or(k = -1 and brand_price > 0)),
cost as (                                   -- a quarter is left out if any strength in the basket has no price
    select b.market_id, q.k, sum(fixed_units * price) as both, sum(fixed_units * brand_price) as brand
    from basket b cross join (select unnest(range(-12, 13)) as k) q left join strengths s using (market_id, strength, unit, k)
    group by all having count(price) = count(*) and count(brand_price) = count(*))
select c.market_id, c.k, 100 * c.both / b.both as combined, 100 * c.brand / b.brand as brand_alone
from cost c join cost b on b.market_id = c.market_id and b.k = -1;
copy (
    select k as quarter, count(*) as markets, median(combined) as combined, quantile_cont(combined, .25) as combined_p25,
        quantile_cont(combined, .75) as combined_p75, median(brand_alone) as brand_alone, quantile_cont(brand_alone, .25) as brand_alone_p25,
        quantile_cont(brand_alone, .75) as brand_alone_p75
    from payment_index group by 1 order by 1
) to 'outputs/tables/payment_index.csv' (header);
