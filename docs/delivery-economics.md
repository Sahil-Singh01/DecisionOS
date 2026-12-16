# Can geographic targeting pay for delivery improvements?

I tested the [Excel assumptions](simulator.md) on each customer state, including the Federal District. A fulfilment team can identify the destination before dispatch. Targeting orders after observing a delay would overstate what the team could have prevented.

## Compare exposure and cost

The first three rows have the most late orders. The last two have the highest late rates. I used the [SQL volume floor](../sql/03_business_questions.sql) of 100 eligible deliveries for prioritisation. The [full results](delivery-states.csv) retain all 27 destinations, including the three below that floor. None broke even.

| State | Eligible | Late | Late rate | Mean stars | Handoff / transit days | Expected avoidances | Net BRL | Maximum BRL per order |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| São Paulo | 40,494 | 1,820 | 4.49% | 4.25 | 3.17 / 5.60 | 364 | −17,335.00 | 0.0719 |
| Rio de Janeiro | 12,350 | 1,495 | 12.11% | 3.97 | 3.31 / 12.01 | 299 | −3,783.00 | 0.1937 |
| Minas Gerais | 11,354 | 519 | 4.57% | 4.19 | 3.24 / 8.78 | 103.8 | −4,846.60 | 0.0731 |
| Alagoas | 397 | 85 | 21.41% | 3.85 | 3.46 / 21.09 | 17 | −62.50 | 0.3426 |
| Maranhão | 717 | 125 | 17.43% | 3.83 | 3.62 / 17.97 | 25 | −158.50 | 0.2789 |

**Why investigate Rio first?** São Paulo has the largest count but a low late rate. Alagoas has the highest rate but only 85 delays. Rio combines substantial volume with an above-average rate. Under the model, avoiding 299 delays there yields BRL 2,392 against BRL 6,175 in costs. Even a targeted rollout across Rio would need a cheaper intervention or better evidence of benefit.

## Decision rule

For every 100 eligible orders the proposal costs BRL 50. A 20% relative reduction saves one delay per five baseline delays. At BRL 8 per avoidance, each baseline delay contributes BRL 1.60 of expected benefit.

- Break-even late rate = 0.50 ÷ (0.20 × 8) = **31.25%**.
- Maximum cost per eligible order = observed late share × 0.20 × BRL 8.
- Hypothetical net = late orders × 0.20 × BRL 8 − eligible orders × BRL 0.50.

I retained fractional expected counts. Cost, benefit and effectiveness are assumptions held constant across states. The model excludes fixed setup costs. A state average can conceal higher-risk routes. These historical results establish neither current service levels nor a causal effect.

## Reproduce the screen

After [acquiring the CSVs](setup.md#python-and-notebook-reproduction), run `python validation/delivery_states.py` from the project root. It prints aggregate CSV to standard output. An optional directory argument overrides `data/raw/`. Only orders, customers and reviews are required.

The [script](../validation/delivery_states.py) assigns each eligible delivered order once by customer ID. It compares local calendar dates, unlike the historical timestamp-based state export. Reviews are averaged within each order first. Stars cover reviewed eligible orders, including on-time orders. Handoff and transit are mean elapsed days from purchase to carrier and carrier to delivery respectively. Missing or reversed endpoints are excluded separately. The CSV records each denominator.

The screen checks eligible and late counts plus reviewed late and on-time counts against the [existing matrix](phase4-matrix.csv). The new state estimates are Python calculations outside the 82 cross-platform comparisons. The volume floor is a reporting convention, not a test of significance.
