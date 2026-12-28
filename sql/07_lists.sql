-- Step 7. Add this run's treated and comparison packages to the table of lists. The first run ("base") is the main study.
create table if not exists lists (list varchar, stack int, treated int, market_id varchar, base_ingredient varchar, ndc9 varchar);
insert into lists
select list, entry_q, 1, market_id, any_value(base_ingredient), ndc9
from treated join brand_coding b using (market_id) join markets using (market_id) join rx using (ndc9), settings
where problem is null and coded and one_unit and rx.q between entry_q - 12 and entry_q + 12
    and not exists (from rulings r where r.action = 'drop_package' and r.ndc9 = b.ndc9)
group by all
union all
select list, stack, 0, market_id, base_ingredient, ndc9 from comparison c, settings
where not exists (from rulings r where r.action = 'comparison_one_build' and r.market_id = c.market_id
    and coalesce(r.ndc9, c.ndc9) = c.ndc9 and (r.quarters is null or contains(r.quarters, quarter_label(stack))));
