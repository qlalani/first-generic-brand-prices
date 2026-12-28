# Data

`brand_panel.csv.gz` holds Medicaid payments for brand drugs by state, program, drug package and quarter, with a flag for brands that faced a first generic approved in 2022. It contains totals only, with no patient information.

It comes from the first version of the [Medicaid Drug Price Panel](https://github.com/qlalani/medicaid-drug-price-panel), which covered 2022 and 2023 only. The panel has since been rebuilt, so to refresh this file, check out commit `cbb905b` of that project next to this one, or set `DRUG_PANEL_DIR` to its folder, and run:

```bash
Rscript run_all.R --panel
```

To rerun the 2024 models as well, download the raw Medicaid files into that project's `data/raw/` folder and add `--original`.
