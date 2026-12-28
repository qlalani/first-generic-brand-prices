-- Step 2. Treated brands: when did the first generic arrive, was it really the first, and does the brand qualify?

-- With several brands in a market, the generics copy the one with an "A" equivalence code (or the one that has left the market).
create or replace table original_brand as
with b as (
    select o.market_id, o.ndc9, o.application,
        exists (from products p where p.application = o.application and p.market_id = o.market_id and p.code like 'A%')
        or not exists (from products p where p.application = o.application and p.market_id = o.market_id and p.status <> 'DISCN') as copied
    from drugs o join markets using (market_id) where drug_type = 'brand' and first_generic_q is not null)
from b qualify copied or not bool_or(copied) over (partition by market_id);

-- A brand strength is treated only if a generic of the same strength arrives in quarters 0 to 2.
create or replace table brand_strengths as
with first_generics as (
    select distinct o.market_id, p.strength
    from markets m join drugs o using (market_id) join link_products l using (ndc9) join products p on p.application = l.application and p.product = l.product
    where o.drug_type = 'generic' and o.market_q between first_generic_q and first_generic_q + 2
        and (select count(distinct p2.strength) from link_products l2 join products p2 using (application, product) where l2.ndc9 = o.ndc9) = 1)
select b.market_id, b.ndc9, any_value(first_generic_q) as e,
    bool_and(exists (from first_generics g join same_strength s using (market_id, strength)
                     where g.market_id = b.market_id and s.other = p.strength)) as matched,
    list(distinct p.name) as names
from original_brand b join markets using (market_id) join link_products l using (ndc9)
join products p on p.application = l.application and p.product = l.product and p.market_id = b.market_id
group by all;

-- Medicaid's file must list it as a brand (S or I) in the year before, with one unit type for the whole window.
create or replace table brand_coding as
select b.*, coalesce((select bool_and(category in ('S', 'I')) from listings m where m.ndc9 = b.ndc9 and q between e - 4 and e - 1), false) as coded,
    (select count(distinct unit) from listings m where m.ndc9 = b.ndc9 and q between e - 12 and e + 12) <= 1 as one_unit
from brand_strengths b where matched;

create or replace table brand_sales as
with by_quarter as (
    select market_id, q - e as k, sum(rx) as rx from brand_coding join rx using (ndc9) where coded and one_unit and q between e - 8 and e - 1 group by all)
select market_id, count(*) = 8 as visible, sum(rx) filter (k >= -4) as pre_rx from by_quarter group by 1;

-- The settings say how many prescriptions confirm an entry, and how many make another version count as sold earlier. Quarter -1 counts for
-- the "first" test, because it is the reference quarter (Taclonex suspension and Combigan are out for this reason).
create or replace table treated as
select m.market_id, m.first_generic_q as entry_q,
    case when m.first_generic_q not between first_quarter and last_quarter then '1 entry outside the study window'
         when coalesce(m.first_generic_rx, 0) < confirm then '2 under 50 generic prescriptions in each of the first 3 quarters'
         when m.earlier_rx >= earlier then '3 another version was already sold'
         when not exists (from brand_coding b where b.market_id = m.market_id) then '4 no brand strength matches the first generics'
         when not exists (from brand_coding b where b.market_id = m.market_id and coded) then '5 not coded S or I in the year before'
         when b.market_id is null and not exists (from brand_coding b where b.market_id = m.market_id and coded and one_unit) then '6 unit type changes'
         when not coalesce(b.visible, false) then '7 brand not seen in all 8 quarters before'
         when b.pre_rx < size then '8 under 1,000 brand prescriptions in the year before'
         when exists (from rulings r where r.action = 'drop_treated' and r.market_id = m.market_id) then '9 dropped by a ruling' end as problem,
    b.pre_rx, coalesce(m.earlier_other_form_rx >= earlier, false) as other_form_generic, coalesce(m.earlier_ruled_out_rx >= earlier, false) as form_judged
from settings, markets m left join brand_sales b using (market_id) where m.first_generic_q is not null;
