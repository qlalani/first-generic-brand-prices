# What happens to a brand drug's price in the years after its first generic arrives?
**Analysis plan, LOCKED 2026-12-28.** Written after three separate critiques (`critique/`) and before anyone looked at a payment amount in the 2011–2026 data. Any later change goes in `DEVIATIONS.md` with the date, the reason, and whether prices had been seen.

What we had already seen: the earlier 2022–2023 version of this study (18 drugs, some wrongly dated), and published work saying brand prices often hold or rise after generics arrive. So this is not a blind study. The plan is fixed so results cannot steer the choices.

**Limit.** Mo must be able to explain every step. One main model, a short list of checks.

## 1. Questions
- **Q1 (main).** After the first generic goes on sale, how does Medicaid's payment per unit for the brand change over the next three years, compared with brands that have no generic yet? It could fall (competition) or hold and rise (loyal buyers remain).
- **Q2 (description only).** How fast do prescriptions move to the generic?
- **Q3 (description only).** What happens to the average payment per unit across brand and generic together?

## 2. Data (`raw/`, never edited)
- Medicaid State Drug Utilization Data (SDUD), 2011 to the latest complete quarter.
- **National numbers come from the `XX` rows.** Tested on 2024–2026 counts: XX equals the sum of states when no state is hidden, is never below the visible states, and never exceeds them by more than hidden cells could hold. So XX includes the hidden small counts. Never add XX to states. Rerun this test for every year (`work/xx.py`); if a year fails, stop and report.
- Add fee-for-service and managed care together. NDC is always 11 characters.
- Medicaid Drug Rebate Program (MDRP) product file, 2014Q3–2026Q3. Drugs@FDA, Orange Book, NDC directory.
- **Application numbers are joined as integers**, digits only, > 0. Never pad to six (Orgovyx 0214621 would become Alimta 021462). Where an NDC shows two application numbers over time, check the drug name against Drugs@FDA and keep the one that matches (phenytoin 51672414601: 20056 is an error for 200565). Unresolved: quarantine and list. An NDC never matches two products.

## 3. Definitions
- **Market** = active ingredient including salt × dosage form and release type × route × FDA equivalence group (AB1, AB2… where the Orange Book splits them). Tablet and suspension are different markets. Samsca and Jynarque are different markets.
- **Strength.** A brand NDC is treated only if a generic of its own strength arrives in the entry quarter or the next 2 quarters. Other brand strengths in that market are dropped, not used as comparisons.
- **Brand** = NDA product, coded S or I in the year before entry, sold under the innovator's brand name.
- **Generic** = ANDA product. **Authorized generic** = the brand's NDA sold under the generic name or listed as such; flagged, never a brand, never the entry event. A change of labeler alone proves nothing.
- Excluded: biologics, OTC products, NDCs whose unit type changes during the window.

## 4. Entry quarter
Entry (quarter 0) = the quarter of the **earliest MDRP market date of any ANDA product in the market**, including discontinued ones, **confirmed** by at least **50** national generic prescriptions in that quarter or one of the next 2. If not confirmed, the market is dropped and listed. Never move on to a later generic. FDA approval dates and NDC directory dates are never used as entry.

"First" must be true. Drop and list the market if any other version of the ingredient by the same route (unapproved product, unlinked product, generic-named NDA, authorized generic) or any ANDA product had 50 or more national prescriptions in any quarter more than 1 quarter before entry. Authorized-generic-first markets are listed separately. A brand-named competitor under a different NDA is flagged, not dropped.

**Main entries: 2016Q3–2022Q4**, so there are 8 quarters of MDRP history before each entry and 12 quarters of prices after.

## 5. Sample
- Brand visible nationally in each of the 8 quarters before entry, and at least **1,000** national prescriptions in the 4 quarters before entry.
- **Comparison brands** pass the same two rules at the same date and have no generic, by any definition above, through 4 quarters after the window ends (as far as the MDRP file runs, 2026Q3). A brand cannot be a comparison while a generic of the same ingredient, ignoring salt, is on sale in any form, nor if any form of it is treated in the same window.
- Report a count of markets lost at every step.

## 6. Main model
Outcome: log(total paid ÷ units), national, by 9-digit NDC (labeler + product) and quarter. This is what Medicaid pays pharmacies before rebates. It is not the manufacturer's price. Once several generics are sold, federal and state payment caps can also hold down what Medicaid pays, so a fall may be a payment rule rather than a price cut.

**Stacked event study.** For each entry quarter, take the brands entering then plus the comparison brands, from 12 quarters before to 12 after. Stack the groups. Effects: NDC-by-stack and calendar-quarter-by-stack. Reference = quarter −1. Quarter 0 shown but kept out of the average, because it is only partly exposed.

Each treated market has total weight 1, split over its NDCs by pre-entry prescriptions. Comparison markets in a stack share equal weight that adds up to the number of treated markets in that stack. Weights are fixed before entry. Standard errors clustered by ingredient, ignoring salt.

**Headline: the average of quarters +1 to +12**, with a 95% interval, shown as a percent. Also years 1, 2 and 3. Years 4 and 5 are separate, for entries through 2020Q4. Always show how many markets still contribute.

## 7. If the trends before entry do not match
Joint test of quarters −12 to −2, and the average of −12 to −5. If the joint test gives p < 0.05, or that average is larger than one third of the headline, the write-up says "what happened after generics arrived", not "the effect of generics". Passing does not prove the comparison is right.

## 8. Checks (all reported, none can replace the headline)
1. Sun and Abraham estimator (`sunab`), one line.
2. Same state only: NDC × state effects, 50 states + DC, visible rows.
3. Markets seen in all 12 quarters after entry only.
4. Stop at 2023Q4. Medicaid's rebate cap ended in January 2024 and some makers cut list prices then.
5. Reference = quarters −8 to −5, in case brands raise prices just before generics arrive.
6. Leave out one ingredient at a time; then injectables; then flagged competitors and authorized generics.
7. Entry threshold 11 and 100; brand size 400; earlier entries from 2015Q1.
8. Weighted by pre-entry spending.

Left out on purpose: a placebo date (repeats section 7), a pharmacy-cost (NADAC) version, and any model for Q2 or Q3.

## 9. Descriptions for Q2 and Q3
- Q2: brand share of the market's **prescriptions**, median and middle half of markets, authorized generics shown apart. Not a claim about patients switching.
- Q3: brand and generic together, only where strength and unit type match, strength mix fixed at pre-entry levels, indexed to 100 at quarter −1, beside brand alone.
- State that rebates are hidden, so nothing here shows net savings.

## 10. Known cases the build must get right (automatic tests)
| Drug | Must return |
|---|---|
| Banzel | Suspension 2020Q4; tablet 2021Q2. Never 2022, never 2016 |
| Tazarotene | Cream 0.1% 2017Q2; 0.05% strength dropped. Gel 2022Q3 or dropped for size. Lotion and foam: neither treated nor comparison |
| Myrbetriq tablet | Entry 2024Q2, so outside the main sample; never a comparison in a window that comes within 4 quarters of it |
| Alimta | 2022Q2, Pemfexy flagged; Alimta must not pick up Orgovyx |
| Firvanq | Neither |
| Atropine injection | Neither |
| Velcade, Bloxiverz | Dropped: earlier versions were already sold |
| Samsca, Jynarque | Samsca 2020Q2; Jynarque not treated in 2020 |
| Phenytoin 51672414601 | Never linked to atropine |

If a known case disagrees with the data, show the evidence. Do not force the answer.

## 11. Order of work
**Stage A, no prices.** Claude and GPT each build the market and entry list alone from this file. Prescription counts only. The orchestrator compares the two lists. Every difference is settled from evidence. Gemini audits a random sample against FDA sources. The agreed list is frozen.
**Stage B, prices.** Both estimate the main model separately. The numbers must agree. Then checks, charts and write-up.

## 12. Decision rule
Report the headline whatever it shows. No check gets promoted because it is significant.
