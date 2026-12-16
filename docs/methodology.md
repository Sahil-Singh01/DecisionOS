# DecisionOS | Cross-platform analytical reconciliation

December 16, 2026 · [KPI dictionary](kpi-definitions.md) · [Results matrix](phase4-matrix.csv) · [Sensitivity results](phase4-sensitivity.csv)

## Coverage and precision

The matrix contains 82 comparisons. Of these, 69 have Python, MySQL and Desktop DAX values and 13 have Python and MySQL values only. All comparisons met the listed tolerances. The commercial case has a one-cent reporting difference described below. No report measures or historical outputs were replaced.

The first 39 rows reuse [Phase 1](mysql-reconciliation.csv) and the 34 overlapping [Phase 3](phase3-comparison.csv) controls. The other 43 add 35 live DAX checks and eight Python/MySQL comparisons. The separate 41 dashboard tests from Phase 3 are not counted again. The live checks used the open DecisionOS MySQL Import snapshot without refreshing or rendering again.

Counts and ranks must agree exactly. Other rows use an absolute spread of at most 0.00000001, except for two AOVs and the commercial scenario. These three allow 0.00005001 BRL for four-place currency arithmetic. Matrix values retain source precision. N/A denotes data unavailable at the imported grain or a historical calculation intentionally left out of the report.

## Amounts, populations and weighting

- All statuses give BRL 13,591,643.70 merchandise, BRL 2,251,909.54 freight charged and BRL 16,008,872.12 recorded payments. The aggregate difference reconciles to BRL 2,870.39 matched net plus BRL 162,591.95 payments only less BRL 143.46 items only. The matched net covers 98,665 order IDs. No allocation of payments to sellers or categories is assumed.
- For 96,478 delivered orders with items, BRL 13,221,498.11 merchandise and BRL 2,198,275.64 freight give BRL 137.04 merchandise AOV and BRL 159.83 freight-inclusive AOV. Delivered freight / merchandise is 16.6265%. Delivered freight / combined value is 14.2562%. Across all statuses the latter is 14.2134%.
- Placed repeat buyers are 2,997 of 96,096 distinct buyer identities. Delivered repeat buyers are 2,801 of 93,358. Apply status before counting orders per buyer.
- Response weighting gives 4.08642062 and 14,575 low scores among 99,224 responses. Averaging by order first gives 4.08679342 and 14,449 low means among 98,673 reviewed orders. The threshold is inclusive at two.
- Purchase to actual delivery uses 96,470 nonnegative complete intervals. Mean elapsed days are 12.558217 and median days 10.217477. Truncating each interval to whole hours before division reproduces the SQL duration convention at 12.537386 days, about 30 minutes lower on average. Use this comparison on a common population. The original state view also requires comparable promised dates.

## Representative filters

Each row is an independent delivered-item filter. Count distinct orders containing selected lines. Sum only selected item prices and freight. The order count does not allocate full baskets to each seller. All three engines agreed.

| Scope | Orders | Merchandise BRL | Freight BRL |
|---|---:|---:|---:|
| April 2017 purchase dates | 2,303 | 340,669.68 | 50,142.72 |
| Customer state SP | 40,501 | 5,067,633.16 | 702,069.99 |
| Watches Gifts | 5,495 | 1,166,176.98 | 98,156.14 |
| Seller 53243585a1d6dc2643021fd1853d8905 | 348 | 217,940.44 | 12,856.58 |

Both selected entities ranked second by delivered merchandise across their respective full populations. Compute dense rank before selecting the target. The SQL translation key watches_gifts maps to the display label Watches Gifts. Notebook 05 sorts by value. Original SQL question 3 uses row number with seller ID as a tie breaker for exactly ten sellers. Dense ranking can include additional tied entities. These samples establish agreement for the selected ranks only.

## Delivery and review sensitivity

Among 96,470 eligible deliveries, 7,826 are late by full timestamp and 6,534 by calendar date. Of the 1,292 same-day reclassifications, 1,280 have a valid review. Use the same 95,824 reviewed eligible orders for both comparisons. Each order contributes one mean score.

| Definition | Late / on time | Mean score late / on time | Late minus on time (95% bootstrap interval) | Low rating late / on time |
|---|---:|---:|---:|---:|
| Historical timestamp | 7,661 / 88,163 | 2.567 / 4.294 | −1.728 [−1.765, −1.688] | 53.99% / 9.19% |
| Primary calendar | 6,381 / 89,443 | 2.272 / 4.291 | −2.019 [−2.055, −1.979] | 62.36% / 9.23% |

The timestamp results reproduce the counts, means and low-rating rates in [the original export](../outputs/delivery_and_reviews.csv). The supplementary Python analysis follows notebook 08 with seed 42, 1,000 within-group resamples and percentile intervals. The chi-square tests use SciPy’s default continuity correction with one degree of freedom. The statistics are 12,696.53 and 15,086.67 respectively, both p < 0.001. Minimum expected cell counts exceed 814. The sensitivity file records an upper bound when numerical evaluation underflows.

The calendar definition concentrates lower scores in the late group. Both definitions show an association. Neither estimates the rating change from improving delivery. These are paired definitions of the same sample, and the intervals describe each gap separately. SQL checked the group counts, low counts and means. DAX checked those calendar aggregates. The bootstrap and hypothesis tests were performed in Python only.

## Assumption checks

Commercial sensitivity applies +10% price and −5% volume multiplicatively to delivered merchandise, a 4.5% increase. Python decimal and SQL return BRL 13,816,465.52495. The existing DAX currency measure returns BRL 13,816,465.5250. Direct cent rounding gives BRL 13,816,465.52 for the first two. A live DAX ROUND of the measure to two places returned BRL 13,816,465.53. Preserve the existing measure and disclose the intermediate rounding.

Notebook 09 assumes a 20% reduction in late orders, BRL 8 per avoided late order and BRL 0.50 per eligible order. The assumed intervention outlay is BRL 48,235. Calendar timing gives 1,306.8 expected avoidances, a 5.42% remaining late rate and hypothetical net of −BRL 37,780.60. Timestamp timing gives 1,565.2, 6.49% and −BRL 35,713.40. The calendar net was also verified by a query-only DAX expression. These are modelling assumptions. They do not establish costs, savings, profit or ROI.

## Reproduce only the supplementary checks

Use the [stored exports](setup.md#python-and-notebook-reproduction) for the public workflow. Fresh exports require access to the original local model and MySQL.

1. Run [phase4.sql](../validation/phase4.sql) against decisionos using an authorized reader in MySQL batch mode. Save the metric and reading grid as UTF-8 tab-separated text with headers.
2. Run [phase4.dax](../validation/phase4.dax) in the Desktop model without additional report filters. Save its one-row result as UTF-8 CSV with column headers.
3. From a scratch copy of the repository root run `python validation/phase4.py path/to/sql.tsv path/to/dax.csv`. The script uses the two stored baseline comparisons and the local original CSVs. It writes only the Phase 4 matrix and sensitivity files.
