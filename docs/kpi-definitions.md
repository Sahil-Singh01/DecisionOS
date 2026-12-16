# DecisionOS | KPI definitions and reconciliation

Phase 4 · December 16, 2026 · Consolidated KPI dictionary

See the [cross-platform matrix](phase4-matrix.csv) and [filter, statistical and precision checks](methodology.md). The historical baselines below come from the nine local CSVs. [All 39 controls](csv-controls.csv) are independent of the database. The [live MySQL comparison](mysql-reconciliation.csv) matched all 39 controls. See [source contracts and verification](mysql-mapping.md) for the scope of the checks. These definitions do not change historical SQL, notebook outputs or DAX.

## Scope and arithmetic

Use purchase date and the selected order population unless a metric explicitly uses delivery date. Placed includes every status, including canceled and unavailable. Delivered requires order_status = delivered. Report all monetary amounts in BRL, keep cents through aggregation and round ratios only for display. Return blank on an empty denominator. Never sum distinct counts or average monthly ratios to produce a total. Compare counts exactly, money to the cent and order rating means to eight decimal places. Treat missing amounts and invalid ratings as data-quality exceptions before accepting comparisons.

## Sales and freight

| Metric | Calculation | Full CSV baseline |
|---|---|---:|
| Placed orders | Distinct order IDs in orders | 99,441 |
| Delivered orders | Distinct delivered order IDs | 96,478 |
| Item rows | Count order and item-number pairs, all statuses | 112,650 |
| Orders with items | Distinct order IDs in items | 98,666 |
| Delivered item orders | Delivered IDs with an item in scope | 96,478 |
| Merchandise value | Sum item price across statuses | 13,591,643.70 |
| Freight charged | Sum item freight across statuses | 2,251,909.54 |
| Delivered merchandise value | Sum delivered item prices | 13,221,498.11 |
| Delivered freight | Sum delivered freight | 2,198,275.64 |
| Delivered order value | Delivered merchandise plus delivered freight | 15,419,773.75 |
| Merchandise AOV | Delivered merchandise / delivered item orders | 137.04 |
| Freight-inclusive AOV | Delivered order value / delivered item orders | 159.83 |

Notebook 02, notebook 07 and the monthly SQL view use freight-inclusive order value for AOV. The enhanced delivered AOV is merchandise-only. Preserve both names. The monthly SQL view also requires a purchase timestamp. Reconcile this exclusion explicitly if future dates are missing.

Freight share divides freight by merchandise plus freight. Freight-to-merchandise ratio divides freight by merchandise alone. The original category SQL uses the latter for delivered items. Apply the same status and category scope to both sides. Freight charged is a customer-facing amount. Actual logistics expense, recognized revenue, margin and profit are unknown.

## Payments and unmatched orders

Group items and payments separately by order ID before matching. Use all statuses and preserve every payment sequence. A missing side is detected by key absence, even if a recorded payment has zero value.

| Population | Order IDs | BRL contribution to aggregate difference |
|---|---:|---:|
| Both sides, sum of payment less merchandise and freight | 98,665 | +2,870.39 |
| Payments only, sum of payments | 775 | +162,591.95 |
| Items only, subtract merchandise plus freight | 1 | −143.46 |
| Neither side, count separately for completeness | 0 | 0.00 |

Recorded payments total 16,008,872.12 across 103,886 rows. The all-status difference equals 16,008,872.12 − 13,591,643.70 − 2,251,909.54 = **165,318.88**. It also equals 2,870.39 + 162,591.95 − 143.46. The existing DAX subtraction gives the aggregate difference. Notebook 04 and v_order_metrics compare matched orders. The matched amount is a signed net and can mask offsetting discrepancies. No loss or gain is established.

For a seller or product selection, either suppress payment comparisons or explicitly select distinct participating orders and include their entire baskets and payments. Never subtract partial merchandise from whole payments. For payment method filters, avoid comparing a partial tender to a whole order.

## Delivery and reviews

Eligible deliveries are delivered orders with both actual and estimated delivery dates. Eight delivered orders lack a required date. Missing timing stays blank. Compare local source dates without timezone conversion.

| Definition | Late | On time | Late rate |
|---|---:|---:|---:|
| Primary, actual calendar date after promised date | 6,534 | 89,936 | 6.7731% |
| Historical, actual timestamp after estimated timestamp | 7,826 | 88,644 | 8.1124% |

Both use 96,470 eligible orders. The 1,292 reclassified deliveries fall on the promised calendar day. On-time rate equals on-time orders divided by eligible deliveries. Keep the timestamp label on original notebooks 03, 06, 08, 09, SQL is_late and historical exports. Do not transfer their subgroup findings to the calendar definition.

Delivery days measure purchase to delivery, handoff days purchase to carrier and transit days carrier to delivery. Use delivered orders and elapsed seconds / 86,400, excluding missing or reversed endpoints per interval. Use median delivery days and mean handoff and transit days. SQL TIMESTAMPDIFF in whole hours loses fractional hours. The historical state mean also restricts to comparable deliveries.

| Review metric | Definition | All statuses |
|---|---|---:|
| Review responses | Source rows | 99,224 |
| Reviewed orders | Distinct orders with a response | 98,673 |
| Review coverage | Reviewed orders / placed orders | 99.23% |
| Response-weighted rating | Sum valid scores / valid responses | 4.08642062 |
| Order-weighted rating | Mean of per-order mean valid scores | 4.08679342 |
| Low responses | Scores ≤ 2 / valid responses | 14,575 / 99,224 |
| Low-rated orders | Per-order mean ≤ 2 / orders with valid scores | 14,449 / 98,673 |

Valid scores range from 1 to 5. The CSV controls use the supplied numeric scores. Order-weighted low-rating rate divides orders with mean score ≤ 2 by valid reviewed orders. Response-weighted low-rating rate divides individual scores ≤ 2 by valid responses. Investigate invalid values before using either denominator with new data. Retain response weighting for the existing Power BI rating and order weighting for the SQL review summary. For delivery comparisons, intersect eligible deliveries with reviewed orders before grouping. Preserve notebook 08's order-level bootstrap and chi-square procedure. Interpret differences as associations. No treatment effect follows from observational reviews.

## Customers, product mix and time

| Buyer population | Distinct customer_unique_id | At least two orders | Repeat rate |
|---|---:|---:|---:|
| Placed, enhanced dashboard | 96,096 | 2,997 | 3.1188% |
| Delivered, SQL question 7 | 93,358 | 2,801 | 3.0003% |

Use customer_id only to join orders to customers. Compute repeat counts inside the selected status and time range. For cohorts, assign first observed purchase month across available history, then count distinct active buyers by integer month offset divided by the same cohort's month-zero buyers. Avoid treating unobserved future months as churn.

Products sold counts distinct delivered product IDs. Seller and category shares divide delivered merchandise by the corresponding selected total. Rank descending with dense ties. Pareto share sums values at or above the current category's value over the selected total. Ties can extend a Top N cutoff. Seller on-time rate uses distinct participating eligible orders. Multi-seller orders can appear in multiple groups.

Monthly merchandise growth equals change versus prior month divided by prior month, with blank for unavailable or zero prior values. Flag incomplete boundary months. Keep notebook 07 anomaly flags tied to their original monthly series and method. They identify observations for investigation.

## Scenarios

**Commercial sensitivity.** Projected delivered merchandise equals baseline × (1 + price change) × (1 + volume change). Impact equals projected minus baseline. Zero inputs return baseline. At +10% and −5%, the unrounded projection is BRL 13,816,465.52495. The existing fixed-decimal DAX result is BRL 13,816,465.525. Round only at the chosen reporting precision and retain the source precision in comparisons. Inputs are independent assumptions with no inferred demand elasticity.

**Delivery improvement.** Expected avoided late orders equal baseline late orders × assumed reduction. Scenario late rate equals remaining late orders / eligible orders. Hypothetical net equals avoided orders × assumed value per avoidance less eligible orders × assumed intervention cost. Notebook 09 defaults are 20%, BRL 8.00 and BRL 0.50 respectively. Use calendar timing for the primary case and timestamp timing for historical reproduction. Keep fractional expected counts until display. These assumptions do not establish actual costs, profit or ROI.
