-- Step 5. Treated brands: when did the first generic arrive, was it really the first, and does the brand qualify?

-- Entry is the earliest Medicaid market date of any ANDA generic in the market. FDA approval dates are never used.
create or replace table entry as
select market_id, min(market_q) as e from on_market where class = 'anda' and market_id in (from markets select market_id) and market_q is not null
group by 1;

-- With several brands in a market, the generics copy the one with an "A" equivalence code (or the one that has left the market).
create or replace table original_brand as
with b as (
    select o.market_id, o.ndc9, o.application,
        exists (from products p where p.application = o.application and p.market_id = o.market_id and p.code like 'A%')
        or not exists (from products p where p.application = o.application and p.market_id = o.market_id and p.status <> 'DISCN') as copied
    from on_market o join entry using (market_id) where class = 'brand')
from b qualify copied or not bool_or(copied) over (partition by market_id);

-- A brand strength is treated only if a generic of the same strength arrives in quarters 0 to 2.
create or replace table brand_strengths as
with first_generics as (
    select distinct o.market_id, p.strength
    from entry join on_market o using (market_id) join link_products l using (ndc9) join products p on p.application = l.application and p.product = l.product
    where o.class = 'anda' and o.market_q between e and e + 2
        and (select count(distinct p2.strength) from link_products l2 join products p2 using (application, product) where l2.ndc9 = o.ndc9) = 1)
select b.market_id, b.ndc9, any_value(e) as e,
    bool_and(exists (from first_generics g join same_strength s using (market_id, strength)
                     where g.market_id = b.market_id and s.other = p.strength)) as matched,
    list(distinct p.name) as names
from original_brand b join entry using (market_id) join link_products l using (ndc9)
join products p on p.application = l.application and p.product = l.product and p.market_id = b.market_id
group by all;

-- Medicaid's file must list it as a brand (S or I) in the year before, with one unit type for the whole window.
create or replace table brand_coding as
select b.*, coalesce((select bool_and(category in ('S', 'I')) from mdrp m where m.ndc9 = b.ndc9 and q between e - 4 and e - 1), false) as coded,
    (select count(distinct unit) from mdrp m where m.ndc9 = b.ndc9 and q between e - 12 and e + 12) <= 1 as one_unit
from brand_strengths b where matched;

create or replace table brand_sales as
with by_quarter as (
    select market_id, q - e as k, sum(rx) as rx from brand_coding join rx using (ndc9) where coded and one_unit and q between e - 8 and e - 1 group by all)
select market_id, count(*) = 8 as visible, sum(rx) filter (k >= -4) as pre_rx from by_quarter group by 1;

-- National prescriptions of the alternatives before entry, in this form and in others. Quarter -1 counts for the "first" test,
-- because it is the reference quarter (Taclonex suspension and Combigan are out for this reason).
create or replace table earlier_sales as
with sales as (
    select market_id, o.class, q - e as k, sum(rx) filter (same_form) as this_form,
        sum(rx) filter (could_be_same_form and ruled_other_form) as ruled
    from entry join alternatives using (market_id) join on_market o using (ndc9) join rx using (ndc9) where q < e group by all)
select market_id, bool_or(this_form >= earlier) as not_first,
    bool_or(k <= -2 and class = 'authorized_generic' and this_form >= earlier) as authorized_first,
    bool_or(k <= -2 and ruled >= earlier) as form_judged
from sales, settings group by 1;

create or replace table first_sales as
select market_id, max(rx) as best_quarter from (
    select market_id, q, sum(rx) as rx from entry join on_market o using (market_id) join rx using (ndc9)
    where o.class = 'anda' and q between e and e + 2 group by all) group by 1;

create or replace table treated as
with other_form as (
    select market_id, bool_or(rx >= earlier) as sold from (
        select market_id, q, sum(rx) as rx from entry join alternatives using (market_id) join rx using (ndc9)
        where not same_form and q <= e - 2 group by all), settings group by 1)
select e.market_id, e.e as entry_q,
    case when e.e not between first_quarter and last_quarter then '1 entry outside the study window'
         when coalesce(f.best_quarter, 0) < confirm then '2 under 50 generic prescriptions in each of the first 3 quarters'
         when s.not_first then '3 another version was already sold'
         when not exists (from brand_coding b where b.market_id = e.market_id) then '4 no brand strength matches the first generics'
         when not exists (from brand_coding b where b.market_id = e.market_id and coded) then '5 not coded S or I in the year before'
         when b.market_id is null and not exists (from brand_coding b where b.market_id = e.market_id and coded and one_unit) then '6 unit type changes'
         when not coalesce(b.visible, false) then '7 brand not seen in all 8 quarters before'
         when b.pre_rx < size then '8 under 1,000 brand prescriptions in the year before'
         when exists (from rulings r where r.action = 'drop_treated' and r.market_id = e.market_id) then '9 dropped by a ruling' end as problem,
    b.pre_rx, coalesce(o.sold, false) as other_form_generic, coalesce(s.form_judged, false) as form_judged
from settings, entry e left join first_sales f using (market_id) left join earlier_sales s using (market_id)
left join brand_sales b using (market_id) left join other_form o using (market_id);
