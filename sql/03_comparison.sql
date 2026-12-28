-- Step 3. Comparison brands for each entry quarter ("stack"): the same tests at the same date, and no generic of the ingredient on sale,
-- in any form, from 12 quarters before to 16 after (or as far as the Medicaid file runs).

-- A generic is on sale from its market date, or its first quarter with real sales if that is earlier.
create or replace table generic_on_sale as
with sold as (select ndc9, min(q) as first_q, max(q) as last_q from rx, settings where rx >= earlier group by 1)
select base_ingredient, least(market_q, first_q) as from_q,
    case when end_q is not null then greatest(end_q, last_q) when market_q is not null then 99999 else last_q end as to_q
from drugs left join sold using (ndc9)
where generic_like and base_ingredient <> '' and (market_q is not null or first_q is not null);

create or replace table comparison as
with stacks as (select unnest(generate_series(first_quarter, last_quarter)) as stack from settings),
candidates as (
    select stack, o.market_id, o.base_ingredient, o.ndc9
    from drugs o, stacks where o.drug_type = 'brand' and o.market_id <> ''
        and not exists (from generic_on_sale g where g.base_ingredient = o.base_ingredient
            and from_q <= least(stack + 16, (select max(q) from listings)) and to_q >= stack - 12)),
listed as (
    select c.* from candidates c join listings m on m.ndc9 = c.ndc9 and m.q between stack - 12 and stack + 12
    group by all having bool_and(category in ('S', 'I')) filter (m.q between stack - 4 and stack - 1) and count(distinct unit) = 1),
sold as (
    select l.*, r.q - stack as k, r.rx from listed l join rx r on r.ndc9 = l.ndc9 and r.q between stack - 8 and stack - 1),
large_enough as (
    select stack, market_id from sold, settings group by all
    having count(distinct k) = 8 and sum(rx) filter (k >= -4) >= any_value(size))
select stack, market_id, base_ingredient, ndc9 from sold join large_enough using (stack, market_id)
where not exists (from rulings r where action = 'drop_comparison' and coalesce(r.market_id, sold.market_id) = sold.market_id
    and coalesce(r.ndc9, sold.ndc9) = sold.ndc9 and (r.quarters is null or contains(r.quarters, quarter_label(stack))))
group by all having sum(rx) filter (k >= -4) > 0;          -- a package with no sales in the year before would get no weight
