# How the study works

This page is for someone who knows regression but has not used an event study.

## The idea

A brand's price moves for many reasons. To see what is different after a generic arrives, compare the brand with other brands that have no generic yet, over the same quarters. This is difference-in-differences. An event study is the same thing with one estimate for each quarter before and after, in place of one estimate for "after".

## One drug, by hand

The first generic of **Strattera** (atomoxetine capsules) went on sale in 2017Q2. That is quarter 0. Quarter −1 is the starting point.

- Strattera has seven package codes, one for each strength. The 40 mg capsule cost Medicaid $14.17 in quarter −1 and $13.02 in quarter +12.
- Average the log change over the seven codes. Weight each by its prescriptions in the year before entry: 28.5% for the 40 mg.
- Do the same for about 150 comparison brands that had no generic from 2014Q2 to 2021Q2.
- The gap is Strattera's change divided by the comparison brands' change.

| Quarter | Strattera | Comparison brands | Gap |
| ---: | ---: | ---: | ---: |
| −12 | −42.7% | −26.3% | −22.2% |
| −4 | −12.1% | −6.6% | −6.0% |
| −1 | 0 | 0 | 0 |
| +4 | −4.0% | −3.9% | −0.1% |
| +8 | −8.5% | +11.8% | −18.2% |
| +12 | −6.7% | +10.8% | −15.8% |

The last gap is 0.933 / 1.108 − 1 = −15.8%. Strattera's payment fell a little while other brands went up.

Look at the rows before entry too. Strattera had been rising faster than the others for three years. If the two groups were not moving together before, we cannot be sure they would have moved together after. This one drug shows the main weakness of the whole study.

## All 157 markets at once

Each entry quarter gets its own small data set, called a **stack**: the brands that got a generic that quarter, and the comparison brands for the same dates, from quarter −12 to +12. There are 26 stacks, put one under the other.

Why not one plain regression with all brands? Then brands that got a generic early would become comparisons for brands that got one later. Their prices are still changing, so they are poor comparisons. In a stack, every comparison brand is free of generics for the whole window.

The regression is

```
log(payment per unit) = package × stack effects + calendar quarter × stack effects
                        + one coefficient per quarter from entry, for treated brands
```

- **Package × stack effects** compare each package with itself, so expensive and cheap drugs can sit together.
- **Calendar quarter × stack effects** remove what happened to all brands in that quarter.
- The **24 coefficients** are the gaps in the table above, averaged over markets. Quarter −1 is left out, so it is 0.

In R it is one line (`R/functions.R`):

```r
feols(log_price ~ i(event, treated, ref = -1) | ndc9^stack + q^stack, weights = ~w, cluster = ~base_ingredient)
```

**Weights.** Each treated market counts once, however large it is. In each stack the comparison side has the same total weight as the treated side. Weights are fixed before entry, so losing prescriptions to the generic cannot change them.

**Standard errors** are clustered by ingredient, because the same drug appears in several packages and several stacks.

**Main result.** The average of the coefficients for quarters +1 to +12. In logs it is −0.0799, and exp(−0.0799) − 1 = −7.7%. Quarter 0 is left out because the generic was on sale for only part of it.

## The test before entry

If the comparison is fair, the gaps before entry should be near zero. The plan set two limits in advance. Failing either one means the result may not be called an effect of generics.

| Limit | Result |
| :--- | :--- |
| Joint F test of quarters −12 to −2 gives p of 0.05 or more | p = 0.015, failed |
| Average gap in −12 to −5 is at most a third of the main result | half of it, failed |

The gap was closing before entry: these brands were raising prices faster than the others. After entry it opened the other way. Starting from quarters −8 to −5, before the last rise, gives −4.8% (−8.4% to −1.1%).

## Words

- **NDC9**: the first nine digits of a drug code. It names the company and the product strength, not the box size.
- **Market**: ingredient with its salt, dosage form, route, and FDA equivalence group.
- **ANDA**: FDA approval of a generic. **NDA**: approval of a brand.
- **Authorized generic**: the brand's own product sold without the brand name.
