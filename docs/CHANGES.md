# Changes to the plan

Every change to the locked plan (`PLAN.md`), in order, and whether prices had been seen. The notes are kept as they were written. They name the two AI models that built the study separately (Claude and GPT), the one that audited the drug list (Gemini), and working files that are not in this repo. `frozen/` is now `data/treated.csv` and `data/comparison.csv`.


**1. 2026-12-28, clarification, no prices seen.** GPT's build showed that section 4 ("any other version of the ingredient by the same route") conflicts with section 10, which keeps Banzel tablets (2021Q2) although a generic suspension came first (2020Q4). Section 10 states the intent. The "first" test therefore works like this:
- ANDA products, generic-named NDAs and authorized generics count as earlier competition only in the **same dosage form and route**, because a pharmacist cannot swap a suspension for a tablet.
- A product whose form cannot be established counts against **every** form it could be.
- An earlier generic in another form of the same ingredient and route is **flagged**, and check 6 also leaves those markets out.
- The rule for comparison brands does not change: a generic in any form still disqualifies them.

**2. 2026-12-28, settling the two builds, no prices seen.** Claude found 160 treated markets and GPT 142. They share 139, and 138 of those have the same date. Rulings:
- **Old products with no form listed.** They do not count against a form if FDA approvals show that generics existed only in other forms when the product first sold, and no unapproved version of this form is known. Example: "QUETIAPINE" rows from 2012 are regular tablets, not Seroquel XR. Markets that rest on this carry `flag_form_judged`, and check 6 also runs without them.
- **Same form and route, another salt or equivalence group** counts as earlier competition. This removes Pristiq, Renagel and Absorica. "First" has to mean first.
- **Fusilev** is out: Sandoz's generic passed 50 prescriptions in 2015Q3.
- **Lyrica** enters in 2019Q3. Where a maker corrected a market date, the latest report is used.
- A generic that changed unit type still counts when confirming entry, because entry is measured in prescriptions.
- **Comparison brands:** only brand-quarters both builds accept. The union of the two lists is an extra check.
- **Samsca** has the right date but its generic sales are hidden in the first three quarters, so it is dropped by the 50 rule.

**3. 2026-12-28, addition, no prices seen.** Medicaid rows sometimes report units in the wrong measure (for example grams against inhalers). Drop an NDC-quarter when its units per prescription are more than 5 times above or below that NDC's median across the window. The rule uses units and prescriptions only. Report how many rows it drops, and rerun the headline without it.

**4. 2026-12-28, after Gemini's audit, no prices seen.** Gemini checked 65 treated and 40 comparison rows against FDA records and launch news: 58 and 38 were right, 5 were one quarter off, 3 were wrong, 1 could not be settled. Each error type was then tested on the full list.
- **Generics from before our data starts.** Brands with an ANDA in the same form approved before 2011 were checked. Pentam is out (four generics from 1992–1995). Strattera stays: its 2010 approval did not reach the market until 2017. Comparison brands out by the same rule: corticotropin, crotamiton, dimethyl sulfoxide.
- **Audit failures on the comparison side:** Alocril (generic sold from 2012) and intravenous Radicava (could not be settled) are out.
- **A version sold in quarter −1.** The plan allowed another version one quarter early. That distorts the reference quarter, so Taclonex suspension and Combigan are out.
- **Packages with no equivalent generic:** the Restasis MultiDose bottle and the Viibryd starter pack are dropped. The drugs stay.
- **Late-quarter market dates** (Axiron, Atripla, Gilenya, Sporanox liquid) stay as planned, because quarter 0 is not in the average. New part of check 7: entries with no visible generic sales in quarter 0 start one quarter later.
- **Approved but not known to be sold.** 127 comparison markets have an FDA-approved generic by their cutoff, usually held back by a patent settlement (Eliquis, Linzess). New part of check 6: rerun without them.

The list is now frozen. Hashes are in `frozen/SHA256`.

**5. 2026-12-28, PRICES NOW SEEN.** Both builds give the same headline: −0.079852 log points (−7.7%, 95% interval −10.3% to −5.0%), equal in every quarter. The section 7 rule is triggered on both counts (joint p = 0.015; early average is 50% of the headline), so the write-up says "what happened after generics arrived". Additions made after seeing this, always labelled as added later and never a new headline:
- **A.** Average log price path of the brands and of the comparison brands on their own, to show whether brand prices fell or only rose more slowly.
- **B.** Median and middle half of the market-by-market changes, to show whether a few drugs drive the average.
- **C.** Headline without quarters where the brand had under 100 national prescriptions, because Ciprodex, Transderm Scop and Mycamine give odd prices on their last few sales.
- **D.** Headline after removing each brand's own straight-line path from quarters −12 to −1. Shown only as a rough guide to how much the earlier trend matters.

**6. 2026-12-28, corrections, prices seen.**
- Item 4 said 127 comparison markets have an FDA-approved generic by their cutoff. On the frozen list it is 121 (the 127 was counted before six markets were removed).
- Addition C means the brand's whole market had under 100 prescriptions that quarter (−8.9%). Claude's version cut each NDC9 separately (−9.5%) and stays only as a footnote.
- Check 2 as first run (−16.9%) gave each visible state row the full national weight, so brands sold in more states counted more. The plan gives each treated market a total weight of 1. It is rerun with that weight. Both numbers are kept.
- Payments for years 4 and 5 are shown only through quarter +16. By year 5, 20 comparison markets have a generic themselves.

**7. 2026-12-28, added after seeing prices: why the state version is larger.** With weights as planned, check 2 gives −16.5%, against −7.7% nationally. GPT traced it: hidden state rows and changes in which states buy explain little; what matters is averaging each state's price instead of the pooled price. A direct look (`compare/caps.py`) shows why. Among brand–state pairs with four quarters of sales before entry, the price in quarter +12 was under half its earlier level in about 10% of pairs, and those pairs had about 2% of the prescriptions. The share runs from 59% of pairs in Washington to 3% in Texas over quarters +5 to +12. The median pair was 8% higher. `compare/caps_comparison.py` gives the same figures for comparison brands. This fits payment caps in some states. It is not proof of them.

**8. 2026-12-28, prices seen: average and typical brand.** Added later. The average brand was 1.3% above its starting price in quarter +12. The typical (median) brand was 6.9% above, against 16.8% for comparison brands. A third of brands with a generic were below their starting price, against 9% of comparison brands. A minority of large drops pulls the average down, so both numbers are given (`R/5_added_later.R`).

**9. 2026-12-28, notes from the clean rebuild in this repo.** The two drug lists come out the same, byte for byte, and so does the main result. Small differences elsewhere:
- Comparison packages with no prescriptions in the year before get no weight. They are now left out of every list, as they already were in the main one.
- The combined payment index at quarter +12 is 51.9 from 120 markets. The earlier build had 51.2 from 122. This build reads strength and unit type for each NDC9, not each package.
- Item 7 gives Texas as the low end for states. Utah (2%) and DC (1%) were lower.

**10. 2026-12-28, the data build moved to its own project.** Loading the raw files, linking drug codes, and dating first generics now happen in the Medicaid Drug Price Panel. This repo reads its published tables and keeps the study's own choices: cut-offs, window, rulings and models. Nothing in the study changed. Both drug lists are the same byte for byte, all national and state prices match row for row, and every result table matches to at least 12 digits. The 24 `other_form` rulings moved with the linking code.
