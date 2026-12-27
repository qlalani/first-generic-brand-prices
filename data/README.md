# Data

All sources are public. Nothing here describes a patient: Medicaid publishes totals by state, drug and quarter, and hides small counts.

## Included

| File | What it is |
| :--- | :--- |
| `first_generics_2022.csv` | FDA application numbers for first generics approved in 2022, collected in April 2024 |
| `processed/ndc_crosswalk.csv.gz` | FDA drug packages with 11-digit codes, ingredient, route and application |
| `processed/first_generic_markets.csv` | Ingredients and routes with a 2022 first generic, and the date it went on sale |
| `processed/brand_panel.csv.gz` | Medicaid payments for brand drugs by state, package and quarter |

## Rebuild from the raw files

Put these four files in `data/raw/`, or set `DRUG_RAW_DIR` to another folder, then run `Rscript run_all.R --raw`.

| File | Source |
| :--- | :--- |
| `sdud_2022.csv` | <https://download.medicaid.gov/data/sdud2022_updated11242026.csv> |
| `sdud_2023.csv` | <https://download.medicaid.gov/data/sdud2023_updated11242026.csv> |
| `package.csv`, `product.csv` | FDA National Drug Code directory, April 2024 copy, saved as CSV |

Medicaid changes the date in its links when it revises the files. The FDA directory is updated often and lists only current products, so a new download will not match the April 2024 copy. The processed crosswalk is included for that reason.
