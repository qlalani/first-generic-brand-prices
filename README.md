# What happens to a brand drug's price after its first generic arrives?

**Prices of these brands slowed sharply, but most did not fall.** Over the three years after the first generic, Medicaid's payment per unit for the brand averaged **7.7% lower**, measured against brands with no generic (95% interval: 10.3% to 5.0% lower).

![Price paths](outputs/figures/1_price_paths.png)

Three years after entry:

- **Average brand:** 1.3% above its starting price. Brands with no generic were 16.2% above.
- **Typical (median) brand:** 6.9% above, against 16.8%. A third of brands were below their starting price, against 9% of the others.
- **Prescriptions moved fast.** In the typical market the brand had 49% of prescriptions after one quarter and 10% after three years.
- **For the typical drug, payment per unit for brand and generic together roughly halved.**

**This is not proof that generics caused the change.** The brands were already on a different path before entry, by a test set in advance. From an earlier starting point (check 5), the gap is 4.8%, not 7.7%.

## Results

| Payment per unit, brand against comparison brands | Change | 95% interval |
| :--- | ---: | ---: |
| **Main result, quarters 1 to 12** | **−7.7%** | −10.3% to −5.0% |
| Year 1 | −3.6% | −5.3% to −1.8% |
| Year 2 | −7.4% | −10.1% to −4.7% |
| Year 3 | −11.9% | −16.4% to −7.0% |
| Check 5: start from quarters −8 to −5 | −4.8% | −8.4% to −1.1% |
| Check 2: compare within the same state | −16.5% | −20.0% to −12.7% |
| Check 6: only markets with no authorized generic | −8.5% | −11.7% to −5.1% |
| Added later: remove each brand's earlier trend | −13.4% | −17.2% to −9.4% |

The 117 markets that can be followed for four years were at −3.2%, −5.9%, −9.9% and −15.0% in years 1 to 4. All checks are in [outputs/tables](outputs/tables).

**Why is the state number larger?** In some states the payment for the brand dropped by more than half. That is about 10% of brand and state pairs after three years, against 1% for comparison brands. This looks like state payment caps. It is not proven. (A first run of check 2 weighted states wrongly and gave −16.9%.)

## How it was done

1. **Start from my [Medicaid Drug Price Panel](https://github.com/qlalani/medicaid-drug-price-panel).** It is a separate project that says what every drug code is and when each first generic went on sale. The date is the first sale, not the FDA approval.
2. **Pick the brands:** 157 markets with a first generic between 2016Q3 and 2022Q4, and 317 comparison markets with no generic.
3. **Get prices:** Medicaid payments divided by units, by drug and quarter, nationally.
4. **Compare** the two groups from three years before to three years after.
5. **Check** other rules, drugs, dates and weights.

[METHODS.md](docs/METHODS.md) explains the model with an example.

**Planned or added later?** The question, model, main result and checks 1 to 8 were [planned](docs/PLAN.md) before prices were seen. Added after: the price paths and medians, the state payment drops, and the checks marked "added later". Every change is in [CHANGES.md](docs/CHANGES.md).

## Limits

- **Medicaid only, and before rebates.** The data cannot show what Medicaid paid in the end.
- **Payment caps** may explain part of the fall. That is a payment rule, not a price cut.
- **Some calls were made by hand,** each listed with its reason in [manual_rulings.csv](data/manual_rulings.csv).

## Run it

Needs R with `data.table`, `fixest`, `nanoparquet` and `ggplot2`.

```
./run.sh          # models, figures and tests, from the files in data/
./run.sh panel    # first rebuild data/ from the panel (needs Python with duckdb)
```

To rebuild `data/`, put the [panel](https://github.com/qlalani/medicaid-drug-price-panel) next to this folder and build it first. `sql/` picks the brands and gets their prices, in number order. `R/` has the models and figures.

## How it was made

Mo Lalani did the original 2024 research, data work and analysis. This version was rebuilt with AI tools: two AI models built the drug list and the estimates separately and got the same main result, and a third checked a sample of the list. Earlier versions, and what was wrong with them, are in [archive/](archive/README.md).
