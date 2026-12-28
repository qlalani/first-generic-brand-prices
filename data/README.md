# Data

All payments are Medicaid payments to pharmacies, before rebates. Quarters in the parquet files are whole numbers: year × 4 + quarter − 1, so 2019Q3 is 8078.

| File | One row is | Notes |
| :--- | :--- | :--- |
| `treated.csv` | a brand market with a first generic | 157 markets, with entry quarter, NDC9s and flags |
| `comparison.csv` | an entry quarter and a comparison NDC9 | 317 markets |
| `manual_rulings.csv` | one decision made by hand | reason and source for each |
| `second_build_comparison.csv` | a comparison NDC9 only the second build accepted | used in check 7h |
| `lists.parquet` | a list, stack and NDC9 | the main list (`base`) and the lists for checks 6 and 7 |
| `prices.parquet` | an NDC9 and quarter, national | prescriptions, payments, units |
| `state_prices.parquet` | an NDC9, state and quarter | used in check 2; small counts are hidden by Medicaid |

Rulings: `drop_treated`, `drop_package` and `drop_comparison` remove a market or package. `comparison_one_build` removes comparison brands that only one of the two builds accepted. `treated_one_build` removes nothing. It sets `both_builds` to 0.

Source: the [Medicaid Drug Price Panel](https://github.com/qlalani/medicaid-drug-price-panel), built from Medicaid State Drug Utilization Data 2011 to 2026, the Medicaid Drug Rebate Program product file for 2026Q3, the FDA Orange Book, Drugs@FDA, and the NDC directory. Rulings about how a drug code is linked are kept there.
