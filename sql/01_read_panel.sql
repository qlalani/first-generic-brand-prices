-- Step 1. Read the Medicaid Drug Price Panel, a separate project that links every drug code to what it is and dates each first generic.
-- Quarters are whole numbers here: year * 4 + quarter - 1, so 2019Q3 is 8078 and one quarter later is + 1.
create or replace macro quarter_label(q) as (q // 4) || 'Q' || (q % 4 + 1);
create or replace macro quarter_of(d) as year(d) * 4 + quarter(d) - 1;
create or replace macro quarter_number(s) as left(s, 4)::int * 4 + right(s, 1)::int - 1;

-- One row per product code (NDC9). Biologics, vitamins and over-the-counter products are not part of the study.
create or replace table drugs as
select ndc9, drug_type, market_id, ingredient as base_ingredient, route_group, name, application, generic_like,
    quarter_number(first_sale) as market_q, quarter_number(last_sale) as end_q, quarter_number(first_seen) as first_seen
from '{panel}/data/published/drugs.parquet' where drug_type not in ('biologic', 'vitamin', 'over the counter');

-- One row per brand market: ingredient with its salt, form, route and equivalence group. first_generic_rx is the best of the generics'
-- first three quarters. The earlier_ columns are the best quarter of other versions before the generic.
create or replace table markets as
select * exclude (first_generic) rename (ingredient_no_salt as base_ingredient), quarter_number(first_generic) as first_generic_q
from '{panel}/data/published/brand_markets.parquet';

-- FDA products, which of them each product code is, and which strengths are the same.
create or replace table products as from '{panel}/data/published/fda_products.parquet';
create or replace table link_products as from '{panel}/data/published/drug_products.parquet';
create or replace table same_strength as from '{panel}/data/published/same_strength.parquet';

-- How Medicaid listed each product code, by quarter: category (S and I are brands) and unit type.
create or replace table listings as
select ndc9, quarter_number(quarter) as q, category, unit from '{panel}/data/published/listings.parquet';

-- National payments. These already hold the small counts that are hidden for single states.
create or replace table national as
select left(ndc, 9) as ndc9, year::int * 4 + quarter - 1 as q, sum(prescriptions)::double as rx, sum(amount_paid)::double as paid,
    sum(units)::double as units, sum(prescriptions_priced)::double as rx_priced
from '{panel}/data/published/national_payments.parquet' group by all;
create or replace table rx as select ndc9, q, rx from national where rx > 0;

-- Every judgment made by hand in this study, with its reason and source.
create or replace table rulings as
select * from read_csv('data/manual_rulings.csv', header = true, all_varchar = true);
