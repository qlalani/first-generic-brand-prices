# First Generics and Brand Drug Prices

When the first generic version of a drug is approved, does the price Medicaid pays for the brand fall?

**Short answer:** not clearly. The best estimate is a drop of about 5% in the first year, which is not statistically different from zero.

I first studied this in a graduate paper in May 2024. Going back to it, I found an error in how the paper picked its treated drugs, fixed it, and rebuilt the study. Both the original and the corrected results are here.

**Paper as submitted:** [paper/First-Generic-Entry-Brand-Prices-2024.pdf](paper/First-Generic-Entry-Brand-Prices-2024.pdf)

## Method

- **Data:** Medicaid payments for brand drugs in 2022 and 2023, from my [Medicaid Drug Price Panel](https://github.com/qlalani/medicaid-drug-price-panel)
- **Outcome:** log of the amount paid per unit
- **Treated:** brand drugs whose first generic was approved in 2022
- **Model:** difference-in-differences, 2023 against 2022

## Results

| Model | Effect on log price | p-value |
| :--- | ---: | ---: |
| Main model | −0.051 | 0.221 |
| Main model, weighted by prescriptions | −0.051 | 0.130 |
| Each package compared with itself within a state | −0.003 | 0.943 |
| Only generics on sale by the end of 2022 | −0.106 | 0.206 |
| Only generics on sale by the end of 2022, weighted | −0.131 | 0.047 |

![Price gap by quarter](outputs/figures/price_gap_by_quarter.png)

**There is no clear drop in brand prices in the first year.** The main estimate is about −5%, far smaller than the original paper's, and it is not significant.

Approval is not the same as sale: several generics approved in 2022 reached the market in 2023 or later. Among brands whose generic was on sale by the end of 2022, the estimated drop is larger. One of those two estimates just passes the 5% level, but it loses significance when some single drugs, such as Alimta, are left out. I read it as a lead to follow, not a finding.

## What the paper found

Brand prices fell in every model, but none of the drops was significant at the 5% level.

| Model | Paper | Rebuilt |
| :--- | ---: | ---: |
| Difference-in-differences | −0.823 (p = 0.077) | −0.768 (p = 0.067) |
| + route of administration | −0.651 (p = 0.103) | −0.671 (p = 0.063) |
| + quarter | −0.650 (p = 0.103) | −0.670 (p = 0.063) |
| + weighted by prescriptions | −0.903 (p = 0.136) | −0.918 (p = 0.110) |

The match is close but not exact. Medicaid has revised its files since 2024, and I no longer have the national files I used. The rebuild uses 2023 data through June, which comes closest to the paper.

## What I corrected

1. **Most treated drugs were missed.** The code compared two lists of different lengths row by row, so a brand was flagged only when the lists happened to line up. A proper match on ingredient flags 0.21% of rows instead of 0.04%.
2. **Generics were in the comparison group.** The corrected models compare brands only with other brands.
3. **"Drug-specific effects" were really route effects** (oral, injection and so on). The corrected models compare each drug package with itself.
4. **Time effects were too loose.** The paper controlled for quarter of the year. The corrected models give each of the eight quarters its own effect.
5. **Standard errors** are now clustered by ingredient, because that is the level where a generic enters.

## Limits

- Payments are before rebates. Medicaid rebates on brand drugs are large, so net prices may have moved differently.
- Only 18 treated ingredients appear in the data, and some generics launched partway through 2022. That leaves little time before treatment to check trends.
- Only 37 of the 53 first-generic applications on the 2022 list were found in the April 2024 FDA directory.
- Brands and generics are matched on ingredient name and route, so a brand listed under a different ingredient name is missed.
- Medicaid hides small prescription counts, so rarely used drugs are underrepresented.

## Run it

You need R 4.3 or newer and these packages: `dplyr`, `readr`, `stringr`, `fixest`, `ggplot2`, `scales`, `testthat`. Rebuilding the data also needs `nanoparquet`.

```bash
Rscript run_all.R             # corrected models, from the brand panel included here
Rscript tests/test_results.R  # checks the code and results
```

To refresh the data or rerun the original models, see [data/README.md](data/README.md).

## Files

| Step | File |
| :--- | :--- |
| Take the brand drugs from the dataset and mark the treated ones | `R/01_brand_panel.R` |
| Models as submitted, including the error | `R/02_original_models.R` |
| Corrected models | `R/03_corrected_models.R` |
| Chart | `R/04_figure.R` |
| Code and drug lists from 2024 | `original/` |
