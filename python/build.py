"""Builds the data from the raw files: steps 1 to 9, in order. Run from the repo folder: python python/build.py"""
import pathlib
import runpy
import time

from database import connect

START = time.time()
pathlib.Path("work").mkdir(exist_ok=True)


def sql(name, con):
    con.execute(pathlib.Path(f"sql/{name}.sql").read_text())
    print(f"{time.time() - START:5.0f}s  {name}")


def python(name):
    runpy.run_path(f"python/{name}.py")
    print(f"{time.time() - START:5.0f}s  {name}")


with connect() as con:
    sql("01_load", con)
python("02_products")
python("03_link")
with connect() as con:
    sql("04_markets", con)
    con.execute("drop table if exists lists")

    def settings(name, confirm, earlier, size, first, last):
        con.execute("""create or replace table settings as select $1 as list, $2 as confirm, $3 as earlier, $4 as size,
            quarter_number($5) as first_quarter, quarter_number($6) as last_quarter""", [name, confirm, earlier, size, first, last])

    # The main list, then the lists for check 7 with other cut-offs. confirm: generic prescriptions that confirm an entry.
    # earlier: prescriptions that make another version count as sold earlier. size: brand prescriptions in the year before.
    for name, confirm, earlier, size, first in [("base", 50, 50, 1000, "2016Q3"), ("confirm11", 11, 50, 1000, "2016Q3"),
                                                ("confirm100", 100, 50, 1000, "2016Q3"), ("both11", 11, 11, 1000, "2016Q3"),
                                                ("both100", 100, 100, 1000, "2016Q3"), ("size400", 50, 50, 400, "2016Q3"),
                                                ("from2015", 50, 50, 1000, "2015Q1")]:
        settings(name, confirm, earlier, size, first, "2022Q4")
        for step in ("05_treated", "06_comparison", "07_lists"):
            sql(step, con)
        if name == "base":
            con.execute("""create or replace table treated_main as from treated;
                create or replace table original_brand_main as from original_brand;
                create or replace table accepted_here as from comparison""")
    settings("one more stack", 50, 50, 1000, "2023Q1", "2023Q1")
    sql("06_comparison", con)
    for step in ("08_more_lists", "09_prices", "10_shares_and_index"):
        sql(step, con)
python("11_save_lists")
