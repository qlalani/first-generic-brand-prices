-- Step 8. Lists for the other checks, made from the main list. settings now holds one extra stack, 2023Q1, for entries that move a quarter.

-- Check 7g: entries with no generic sales seen in quarter 0 start one quarter later.
insert into lists
with base as (from lists where list = 'base'),
moved as (
    select distinct b.market_id from base b where treated = 1 and not exists (
        from on_market o join rx using (ndc9) where o.class = 'anda' and o.market_id = b.market_id and rx.q = b.stack))
select 'late_entries_moved', stack + (treated = 1 and market_id in (from moved))::int, treated, market_id, base_ingredient, ndc9 from base
union all
select 'late_entries_moved', stack, 0, market_id, base_ingredient, ndc9 from comparison where ndc9 in (select ndc9 from base where treated = 0);

-- Check 7h: comparison brands that either build of the list accepted. accepted_here is step 6 of the main run, before both builds had to agree.
insert into lists
select 'comparison_union', stack, 1, market_id, base_ingredient, ndc9 from lists where list = 'base' and treated = 1
union all
select 'comparison_union', stack, 0, market_id, base_ingredient, ndc9 from accepted_here
union all
select 'comparison_union', quarter_number(entry_quarter), 0, market_id, ingredient_no_salt, brand_ndc9
from read_csv('data/second_build_comparison.csv', all_varchar = true);

-- Check 6: comparison brands whose ingredient has an FDA-approved generic by 4 quarters after the window, sold or not.
create or replace table approved_generic as
select p.base_ingredient, min(case when o.Approval_Date like 'Approved Prior%' then quarter_number('1981Q4')
                                   else quarter_of(strptime(o.Approval_Date, '%b %d, %Y')) end) as approved_q
from orange_book o join products p on p.application = o.Appl_No::int and p.product = o.Product_No
where o.Appl_Type = 'A' group by 1;
insert into lists
with marked as (
    select b.*, treated = 0 and coalesce(approved_q <= stack + 16, false) as approved from lists b left join approved_generic using (base_ingredient) where list = 'base')
select 'no_approved_generic_rows', * exclude (list, approved) from marked where not approved
union all
select 'no_approved_generic_markets', * exclude (list, approved) from marked
qualify not bool_or(approved) over (partition by treated, market_id);
