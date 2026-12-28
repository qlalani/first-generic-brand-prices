"""Tests that need the full database made by python/build.py. Run from the repo folder: python tests/test_build.py"""
import duckdb

con = duckdb.connect("work/study.duckdb", read_only=True)
one = lambda sql: con.execute(sql).fetchone()[0]


def check(what, ok):
    assert ok, "FAILED: " + what
    print("ok  ", what)


check("every NDC9 has one row", one("select count(*) = count(distinct ndc9) from link"))
check("phenytoin 51672414601 is not linked to atropine",
      one("select base_ingredient = 'PHENYTOIN' from link where ndc9 = '516724146'"))
check("Orgovyx is not linked to Alimta's application 21462",
      one("select count(*) = 0 from link where name like '%ORGOVYX%' and application = 21462"))
check("the clindamycin package with a Torisel number is not linked to Torisel",
      one("select coalesce(max(base_ingredient), '') <> 'TEMSIROLIMUS' from link where ndc9 = '651620468'"))
check("no comparison brand has a generic on sale in its window", one("""
    select count(*) = 0 from lists c join generic_on_sale g using (base_ingredient)
    where list = 'base' and treated = 0 and from_q <= least(stack + 16, 8106) and to_q >= stack - 12"""))
# The national rows must hold the small counts that are hidden for single states, so they can never be below the visible states.
low = con.execute("""
    with t as (
        select "Year" as y, "NDC", "Quarter", "Utilization Type", sum("Number of Prescriptions"::double) filter ("State" = 'XX') as national,
            sum("Number of Prescriptions"::double) filter ("State" <> 'XX') as states
        from read_parquet('raw/sdud_20??.parquet') group by all)
    select y, count(*) from t where national < states group by 1""").fetchall()
check("national counts are never below the visible states, in any year", not low)
print("All tests passed.")
