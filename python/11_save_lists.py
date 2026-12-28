"""Step 11. Writes the treated and comparison lists to data/ as readable tables, with the flags used in check 6."""
import csv

from database import connect

con = connect()


def write(name, sql, folder="data"):
    cur = con.execute(sql)
    with open(f"{folder}/{name}.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow([d[0] for d in cur.description])
        w.writerows(cur.fetchall())


con.execute("""create or replace temp table named as
    select t.market_id, string_agg(distinct p.name, ' / ' order by p.name) as names
    from lists t join link_products l using (ndc9) join products p on p.application = l.application and p.product = l.product
    where list = 'base' and treated = 1 and p.market_id = t.market_id group by 1""")
con.execute("create or replace temp table title_case (market_id varchar, names varchar)")
con.executemany("insert into title_case values (?, ?)", [(m, n.title()) for m, n in con.execute("from named").fetchall()])

write("treated", """
    with brand as (
        select market_id, any_value(stack) as e, string_agg(ndc9, ';' order by ndc9) as brand_ndc9
        from lists where list = 'base' and treated = 1 group by 1),
    flags as (
        select b.market_id,
            exists (from on_market a where a.market_id = b.market_id and class = 'authorized_generic' and first_seen <= e + 12) as authorized_generic,
            exists (from on_market a where a.base_ingredient = m.base_ingredient and a.route_group = m.route_group and class = 'brand' and market_q <= e + 12
                and a.application not in (select application from original_brand_main o where o.market_id = b.market_id)) as brand_competitor
        from brand b join markets m using (market_id))
    select b.market_id, n.names || ' (' || lower(m.form) || ', ' || lower(m.route) || ')' as drug, m.base_ingredient as ingredient_no_salt,
        m.form as form_release, m.route, quarter_label(e) as entry_quarter, brand_ndc9, t.pre_rx::int as pre_entry_rx,
        f.authorized_generic::int as flag_authorized_generic, f.brand_competitor::int as flag_brand_competitor,
        t.other_form_generic::int as flag_other_form_generic, t.form_judged::int as flag_form_judged,
        (b.market_id not in (select market_id from rulings where action = 'treated_one_build'))::int as both_builds
    from brand b join flags f using (market_id) join treated_main t using (market_id) join markets m using (market_id) join title_case n using (market_id)
    order by entry_quarter, drug""")
write("comparison", """
    select quarter_label(stack) as entry_quarter, market_id, base_ingredient as ingredient_no_salt, ndc9 as brand_ndc9
    from lists where list = 'base' and treated = 0 order by entry_quarter, brand_ndc9""")
write("entries", """
    select market_id, quarter_label(entry_q) as entry_quarter, coalesce(problem[3:], 'treated') as result
    from treated_main where problem is null or problem not like '1%' order by entry_q, market_id""", "outputs/tables")
write("markets_lost", """
    with steps as (
        select 0 as step, 'brand markets' as reason, 0 as lost, (select count(*) from markets) as total
        union all select 1, 'no generic on sale, or first one outside 2016Q3 to 2022Q4',
            (select count(*) from markets) - (select count(*) from treated_main where problem is null or problem not like '1%'), null
        union all select problem[1]::int, problem[3:], count(*), null from treated_main where problem not like '1%' group by all)
    select reason, lost, first_value(total) over (order by step) - sum(lost) over (order by step) as markets_left from steps order by step""", "outputs/tables")
