"""Tests that need the full database made by python/build.py. Run from the repo folder: python tests/test_build.py"""
import hashlib

import duckdb

con = duckdb.connect("work/study.duckdb", read_only=True)
one = lambda sql: con.execute(sql).fetchone()[0]


def check(what, ok):
    assert ok, "FAILED: " + what
    print("ok  ", what)


check("no comparison brand has a generic on sale in its window", one("""
    select count(*) = 0 from lists c join generic_on_sale g using (base_ingredient)
    where list = 'base' and treated = 0 and from_q <= least(stack + 16, 8106) and to_q >= stack - 12"""))
# The lists were frozen before any price was opened. They must not change.
for name, start in (("treated", "1d8be1fda4e1"), ("comparison", "608cc6914650")):
    check(f"the {name} list is the frozen one", hashlib.sha256(open(f"data/{name}.csv", "rb").read()).hexdigest().startswith(start))
print("All tests passed.")
