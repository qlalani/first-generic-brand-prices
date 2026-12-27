# First Generics and Brand Drug Prices

When the first generic version of a drug is approved, does the price Medicaid pays for the brand fall?

This is my graduate research paper from May 2024, with the R and Stata code rebuilt as one R project. Going back to it, I found an error in how the paper picked its treated drugs. Both the original and the corrected results are here.

**Paper as submitted:** [paper/First-Generic-Entry-Brand-Prices-2024.pdf](paper/First-Generic-Entry-Brand-Prices-2024.pdf)

## Method

- **Data:** Medicaid State Drug Utilization Data for 2022 and 2023, linked to the FDA's National Drug Code directory
- **Outcome:** log of the amount paid per unit
- **Treated:** brand drugs whose first generic was approved in 2022
- **Model:** difference-in-differences, 2023 against 2022

The hard part is the link. The FDA writes drug codes with 10 digits in three layouts, and Medicaid uses 11. The code converts every layout, then uses the FDA application number and ingredient to find the brand behind each first generic.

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

## Corrected results

| Model | Effect on log price | p-value |
| :--- | ---: | ---: |
| Main model | −0.051 | 0.221 |
| Main model, weighted by prescriptions | −0.051 | 0.130 |
| Each package compared with itself within a state | −0.003 | 0.943 |
| Only generics on sale by the end of 2022 | −0.106 | 0.206 |
| Only generics on sale by the end of 2022, weighted | −0.131 | 0.047 |

![Price gap by quarter](outputs/figures/price_gap_by_quarter.png)

**There is no clear drop in brand prices in the first year.** The main estimate is about −5%, far smaller than the paper's, and it is not significant.

Approval is not the same as sale: several generics approved in 2022 reached the market in 2023 or later. Among brands whose generic was on sale by the end of 2022, the estimated drop is larger. One of those two estimates just passes the 5% level, but it loses significance when some single drugs, such as Alimta, are left out. I read it as a lead to follow, not a finding.

## Limits

- Payments are before rebates. Medicaid rebates on brand drugs are large, so net prices may have moved differently.
- Only 18 treated ingredients appear in the data, and some generics launched partway through 2022. That leaves little time before treatment to check trends.
- Only 37 of the 53 first-generic applications on the 2022 list were found in the FDA directory file I saved.
- Brands and generics are matched on ingredient name and route, so a brand listed under a different ingredient name is missed.
- Medicaid hides small prescription counts, so rarely used drugs are underrepresented.

## Run it

You need R 4.3 or newer and these packages: `dplyr`, `readr`, `stringr`, `fixest`, `ggplot2`, `scales`, `testthat`.

```bash
Rscript run_all.R             # corrected models, from the brand panel included here
Rscript tests/test_results.R  # checks the code and results
```

To rebuild everything, including the original models, see [data/README.md](data/README.md).

## Files

| Step | File |
| :--- | :--- |
| Link FDA packages to 11-digit Medicaid codes | `R/01_ndc_crosswalk.R` |
| Find ingredients with a 2022 first generic | `R/02_treatment.R` |
| Build the Medicaid brand panel | `R/03_medicaid_panel.R` |
| Models as submitted, including the error | `R/04_original_models.R` |
| Corrected models | `R/05_corrected_models.R` |
| Chart | `R/06_figure.R` |
| Code as submitted in 2024 | `original/` |
