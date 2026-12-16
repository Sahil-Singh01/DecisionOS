# DecisionOS | Excel scenario simulator

[Open the workbook](../excel/DecisionOS_Scenario_Simulator.xlsx) in Excel with automatic calculation enabled. It uses a fixed historical snapshot from the [Phase 4 matrix](phase4-matrix.csv). It has no database connection, external workbook links or macros.

## Operating guide

Start on Executive Summary. Edit only the peach cells. If an assumption fails validation, correct it before interpreting the results. The reference cases on Assumptions and Validation stay fixed as the active case changes.

| Sheet | Cells | Saved values and limits |
|---|---|---|
| Commercial Simulator | D6 and D7 | Price and volume both 0%, each from −50% to +50% |
| Delivery Improvement | D6 | Calendar by default, or Timestamp for the historical rule |
| Delivery Improvement | D7 | 20% relative reduction, from 0% to 100% |
| Delivery Improvement | D8 and D9 | BRL 0.50 per eligible order and BRL 8.00 per avoidance. The BRL 0–1,000,000 range is an input guardrail. |

Commercial Sensitivity shows the change in BRL from the same historical baseline for 49 fixed price and volume combinations. The active case appears below the grid. Neither scenario establishes actual profit, savings or ROI.

## Reconciliation and Excel tests

Excel 16.0 recalculated the workbook, saved it with defaults restored and reopened the final file read-only. The [Phase 4 comparison](methodology.md) and [notebook 09](../notebooks/09_business_scenario_modelling.ipynb) supplied the reference methodology. No analytical profiling or source refresh was required.

| Test | Observed result |
|---|---|
| Zero commercial adjustments | BRL 13,221,498.11 projected, unchanged from baseline |
| Price +10%, volume −5% | BRL 13,816,465.52495, up 4.5%. The summary and chart updated. |
| Both commercial changes −50% | −75% combined change |
| Price +51% | Excel validation rejected the value as invalid and the input status flagged it |
| Sensitivity | All 49 results matched baseline × ((1 + price change) × (1 + volume change) − 1) within BRL 0.000001 |
| Calendar, 6,534 late among 96,470 | 1,306.8 modelled avoidances, BRL 10,454.40 assumed benefit, BRL 48,235 cost and −BRL 37,780.60 net |
| Timestamp, 7,826 late among 96,470 | 1,565.2 modelled avoidances and −BRL 35,713.40 net |
| Break-even at calendar defaults | BRL 36.91 benefit per avoidance, BRL 0.1084 maximum cost per eligible order, 92.28% required reduction or 6,029.4 expected avoidances. Display values are rounded. |
| Boundary cases | Zero reduction or benefit with positive cost showed Unreachable for the affected threshold. Zero cost allowed zero required reduction. Full reduction gave a 0% revised late rate. |

Python, SQL and Excel retain the commercial reference value through the final calculation. The existing DAX measure returns BRL 13,816,465.5250 at four decimal places. Rounding each to cents gives BRL 13,816,465.52 and BRL 13,816,465.53 respectively. The workbook checks these separately. The historical timestamp case uses Python and MySQL evidence because the report does not retain both timestamps.

The final workbook passed ZIP integrity inspection. All 114 formula cells held cached results with no Excel error cells. Both charts retained their worksheet references. On reopening in Excel, all six input cells passed validation, all eight workbook checks passed and both charts returned the saved baseline data.
