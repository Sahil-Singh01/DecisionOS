# DecisionOS — Business Decision Intelligence Platform

![DecisionOS marketplace analytics for Brazil](docs/banner.svg)

![Python](https://img.shields.io/badge/Python-134B49?style=flat-square) ![MySQL](https://img.shields.io/badge/MySQL-134B49?style=flat-square) ![SQL](https://img.shields.io/badge/SQL-134B49?style=flat-square) ![Power BI](https://img.shields.io/badge/Power%20BI-AD431D?style=flat-square) ![DAX](https://img.shields.io/badge/DAX-AD431D?style=flat-square) ![Excel](https://img.shields.io/badge/Excel-35484A?style=flat-square) ![Jupyter](https://img.shields.io/badge/Jupyter-35484A?style=flat-square)

**Should a marketplace pay to prevent late deliveries?** I analysed 99,441 Olist orders and found a two-star review gap between late and on-time deliveries. I would hold funding and investigate Rio de Janeiro first. Even the highest state late rate fell short of the proposed intervention’s break-even point.

[Executive brief](docs/executive-brief.md) · [State economics](docs/delivery-economics.md) · [Dashboard tour](#dashboard-tour) · [Excel simulator](#excel-business-scenario-simulator) · [Validation](#validation-and-limitations) · [Setup](docs/setup.md)

![Executive Overview with delivered merchandise, placed orders, on-time deliveries and review scores](screenshots/dashboard/Executive%20Overview.png)

## What I found

| Business question | Finding |
|---|---|
| How often did orders miss the promise? | **6,534 of 96,470** eligible deliveries arrived after the promised day. Timestamp comparison adds 1,292 same-day arrivals. |
| How did customers rate late orders? | **2.27 vs 4.29 stars** on reviewed orders. The association alone cannot tell us how ratings would change after an intervention. |
| Would targeting a state cover costs? | **0 of 27** destinations reached the 31.25% break-even late rate. Rio recorded 1,495 delays on 12,350 deliveries. At the assumed 20% reduction and BRL 8 per avoidance, Rio could support about BRL 0.19 per order against a proposed BRL 0.50. |
| Where did payments diverge from item charges? | **BRL 162,591.95** of the BRL 165,318.88 difference came from 775 orders with payments but no item records. |

<details>
<summary>Operational recommendations, repeat purchases and sales concentration</summary>

| Decision | Evidence | What I would do |
|---|---|---|
| How should operations measure lateness? | Of 96,470 eligible deliveries, 6,534 arrived after the promised day. Comparing timestamps classified another 1,292 as late, even though they arrived on that day. | Use the calendar rule for a day-level customer promise. Retain timestamps for investigating operational delays. |
| Where should the team investigate customer experience? | Among reviewed deliveries, late orders averaged 2.27 stars and on-time orders 4.29. Low ratings occurred on 62.36% of late orders and 9.23% of on-time orders. | Compare handoff and transit delays by seller and destination, prioritizing high-volume segments. Check current route economics before funding a controlled trial. |
| Is a broad intervention justified? | At the modelled 20% relative reduction, BRL 8 benefit per avoidance and BRL 0.50 cost per eligible order, hypothetical net value is **−BRL 37,780.60**. | Estimate the benefit from observed support and retention outcomes. At this reduction and cost, the model needs about BRL 36.91 per avoided late delivery to break even. |
| What explains the payment difference? | The BRL 165,318.88 overall difference includes BRL 162,591.95 of payments on 775 orders without item records. | Investigate those orders by status and source completeness before interpreting the difference as a business loss. |

| How much repeat purchasing is visible? | 2,997 of 96,096 buyers placed multiple orders (3.12%). Requiring multiple delivered orders gives 2,801 of 93,358 (3.00%). | Track second purchases at the same cohort age. Short observation windows can make recent buyers look less loyal. |
| Where is merchandise value concentrated? | At the default Top 10 setting, leading categories account for 62.4% of delivered merchandise and leading sellers for 13.3%. | Start with the largest categories, then compare sellers within each one. A seller-only programme would reach a smaller share of sales. |

</details>

### Following the money

I use **BRL 13,221,498.11** as the delivered merchandise baseline. Across 96,478 delivered orders with items, merchandise AOV is BRL 137.04. Including BRL 2,198,275.64 of freight charged raises AOV to BRL 159.83. Neither figure establishes profit. [KPI dictionary](docs/kpi-definitions.md) · [Reconciliation evidence](docs/methodology.md)

Across **all order statuses**, recorded payments totalled BRL 16,008,872.12. Subtracting merchandise of BRL 13,591,643.70 and freight of BRL 2,251,909.54 leaves BRL 165,318.88. I split that difference by whether each order had records on both sides.

| Order coverage | Orders | Payments less item charges including freight |
|---|---:|---:|
| Items and payments | 98,665 | +BRL 2,870.39 |
| Payments only | 775 | +BRL 162,591.95 |
| Items only | 1 | −BRL 143.46 |

The first investigation belongs with the payment-only orders. Treating the entire difference as a pricing error would obscure the much smaller matched-order gap.

## Data and architecture

| Data and analysis | Reporting | Quality assurance |
|---|---|---|
| 1.5M+ source records · 9 notebooks · 9 MySQL tables · 8 views | 50 DAX measures · 8 interactive pages | 82 reconciled comparisons · 114 verified Excel formulas |


The [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) contains nine files covering 2016–2018. I worked with 99,441 orders, 112,650 item rows, 103,886 payment records and 99,224 review responses. The remaining files describe customers, products, sellers, category translations and locations.

```mermaid
flowchart LR
    A["Olist · nine CSV files"] --> B["Python · nine notebooks"]
    A -->|Historical load| C["MySQL 8 · nine source tables"]
    C --> D["Eight analytical views"]
    C -->|Power Query Import| E["Power BI · 50 DAX measures"]
    E --> F["Eight report pages"]
    B --> G["Python, SQL and DAX comparison"]
    D --> G
    C --> G
    E --> G
    G -->|Verified snapshot| H["Excel · two scenario models"]
```

I used **Python** with pandas, NumPy, SciPy and Matplotlib for diagnostics, statistical testing and independent controls. **MySQL** holds the relational source. **Power Query** imports the nine tables into the editable **Power BI** model. The **Excel** workbook uses a fixed set of verified inputs and recalculates locally.

### Why the order grain matters

An order can have multiple items, payment sequences and reviews. Joining all three directly would multiply rows. In SQL I aggregate each separately before combining them at order level. In Power BI I retain separate fact tables so users can investigate an individual product, seller or payment method without losing detail.

The [schema](sql/01_schema.sql) and [eight views](sql/02_analytical_views.sql) cover order-level item, payment and review summaries, consolidated order metrics, monthly sales, seller performance, category performance and delivery by state. The [business questions](sql/03_business_questions.sql) and [diagnostics](sql/04_validation.sql) show how I use them. See the [source dictionary and relationship map](docs/mysql-mapping.md) for field types, keys and filter direction.

### Python analysis

| Notebook | Question |
|---|---|
| [01 · Data checks](notebooks/01_data_check.ipynb) | What does each row represent, and where are values missing? |
| [02 · Sales](notebooks/02_sales_analysis.ipynb) | How do merchandise, freight and order value change by month and category? |
| [03 · Delivery](notebooks/03_delivery_analysis.ipynb) | Where are late deliveries concentrated, and how do ratings differ? |
| [04 · Order reconciliation](notebooks/04_order_value_reconciliation.ipynb) | Which baskets and payments match at order level? |
| [05 · Sellers and categories](notebooks/05_seller_and_category_diagnostics.ipynb) | How concentrated is merchandise value, and where is freight high relative to price? |
| [06 · Delivery and reviews](notebooks/06_delivery_review_diagnostics.ipynb) | How large and uncertain is the observed rating gap? |
| [07 · KPI anomalies](notebooks/07_kpi_anomaly_detection.ipynb) | Which monthly changes merit review under a median absolute deviation screen? |
| [08 · Hypothesis testing](notebooks/08_statistical_hypothesis_testing.ipynb) | How do late and on-time orders compare on mean scores and low ratings? |
| [09 · Scenario modelling](notebooks/09_business_scenario_modelling.ipynb) | What assumptions would make a delivery intervention break even? |

### How sensitive is the rating gap to the delivery rule?

For the review analysis, I averaged valid responses within each order and retained 95,824 reviewed deliveries. I resampled each group 1,000 times with seed 42. Under the calendar rule, the late-minus-on-time gap was **−2.019 points** with a 95% percentile interval of **−2.055 to −1.979**. A chi-square test of ratings at or below two versus higher ratings gave p < 0.001. The original timestamp analysis produced a gap of −1.728 points. I preserved both results. Seller mix, product type, destination and who chooses to review could all influence the association. [Method and sensitivity analysis](docs/methodology.md#delivery-and-review-sensitivity)

## Dashboard tour

Open the [editable Power BI project](powerbi/DecisionOS.pbip) in Desktop. Download the entire repository and [refresh from MySQL](docs/setup.md#mysql-and-the-editable-project) before exploring. Use Ctrl+click on sidebar buttons in edit mode. The eight visible pages share twelve hidden exact-value tooltips.

### 01 · Executive Overview

Start with the order funnel. Placed orders and delivered merchandise use different populations, so I check status before investigating a monthly change. Select Watches Gifts and follow the change in the monthly trend.

[View Executive Overview at full size](screenshots/dashboard/Executive%20Overview.png)

<details>
<summary>02 · Sales and Revenue Analytics</summary>

Use the status breakdown to decide whether a difference belongs in the commercial trend or the payment reconciliation. Compare merchandise, freight and recorded payments by order status.

![02 · Sales and Revenue Analytics](screenshots/dashboard/Sales%20and%20Revenue%20Analytics.png)

</details>

<details>
<summary>03 · Customer Intelligence</summary>

Read across a cohort row to follow the same buyers over time. Compare cohorts down a single month-of-age column to hold follow-up constant. Compare buyer counts, repeat purchases and retention by acquisition cohort.

![03 · Customer Intelligence](screenshots/dashboard/Customer%20Intelligence.png)

</details>

<details>
<summary>04 · Product and Category Performance</summary>

A category can contribute substantial value through many small baskets. Compare value and distinct orders before selecting products for review. Drill through from a category and expand its product rows.

![04 · Product and Category Performance](screenshots/dashboard/Product%20and%20Category%20Performance.png)

</details>

<details>
<summary>05 · Seller Performance</summary>

Use seller volume alongside service levels to distinguish a high-impact delay problem from a volatile rate on a handful of orders. Change Top N to compare seller concentration and on-time performance.

![05 · Seller Performance](screenshots/dashboard/Seller%20Performance.png)

</details>

<details>
<summary>06 · Logistics and Delivery Analytics</summary>

Separate time before carrier handoff from time in transit to decide which part of the delivery process to investigate. Compare delivery duration, late volumes and individual orders.

![06 · Logistics and Delivery Analytics](screenshots/dashboard/Logistics%20and%20Delivery%20Analytics.png)

</details>

<details>
<summary>07 · Customer Satisfaction</summary>

Check how many orders received feedback before interpreting the rating distribution. The review sample may differ from all deliveries. Inspect response coverage, rating mix and delivery timing.

![07 · Customer Satisfaction](screenshots/dashboard/Customer%20Satisfaction.png)

</details>

<details>
<summary>08 · Business Scenario Simulator</summary>

The waterfall separates the price effect from the effect of changing volume at the new price. Use it to discuss how much demand could fall before the price increase stops helping. Change price and volume, inspect the waterfall and reset both controls.

![08 · Business Scenario Simulator](screenshots/dashboard/Business%20Scenario%20Simulator.png)

</details>

## Excel business scenario simulator

In the [five-sheet workbook](excel/DecisionOS_Scenario_Simulator.xlsx), I separated verified controls from editable assumptions. Peach cells accept changes. The [commercial simulator](screenshots/excel/Commercial%20Simulator.png) applies price and volume changes multiplicatively. A 10% price increase and 5% volume decrease imply a 4.5% increase in merchandise value. The sensitivity grid compares 49 combinations. The [delivery simulator](screenshots/excel/Delivery%20Improvement.png) compares timing rules and calculates break-even thresholds.

![Excel executive summary at the saved defaults](screenshots/excel/Executive%20Summary.png)

At the default calendar settings, a 20% reduction represents 1,306.8 expected avoidances. The intervention applies to every eligible order, so the assumed BRL 48,235 outlay exceeds the BRL 10,454.40 modelled benefit. Switching to timestamps increases the number of potential avoidances, but the net remains negative.

<details>
<summary>Compare the commercial and delivery input sheets</summary>

![Commercial price and volume inputs](screenshots/excel/Commercial%20Simulator.png)

![Delivery assumptions and break-even thresholds](screenshots/excel/Delivery%20Improvement.png)

</details>

## Validation and limitations

I checked [39 source controls](docs/mysql-reconciliation.csv), evaluated [41 DAX tests](docs/phase6-live-dax.csv) after a Desktop refresh and reconciled [82 comparison rows](docs/phase4-matrix.csv). These sets overlap. Of the 82 rows, 69 compare all three tools and 13 compare Python and SQL only. **Zero unexplained discrepancies** remained. Three currency differences fell within the documented precision tolerance. The [Excel tests](docs/simulator.md) explain why the commercial example rounds to BRL 13,816,465.52 in Excel and BRL 13,816,465.53 in DAX.

The first purchase in this dataset may miss earlier purchases. Recent cohorts have less follow-up. Item charges and payment records cannot establish recognized revenue, margins or intervention costs. Scenario inputs are assumptions rather than measured treatment effects.

## Run the project

1. Download or clone this repository. Open the [Excel simulator](excel/DecisionOS_Scenario_Simulator.xlsx) locally to test scenarios without a database.
2. For the notebooks, download the [original Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), extract the nine CSVs into `data/raw/` and follow the [isolated Python setup](docs/setup.md). Run notebooks in order in a working copy to protect the [historical outputs](outputs/).
3. For Power BI, follow the [MySQL and Desktop guide](docs/setup.md#mysql-and-the-editable-project). Use a read-only account for refresh. The editable project ships without imported customer data.

> **Database safety** — [load_mysql.py](load_mysql.py) truncates all nine tables before loading. Never run it against a populated database. Truncation commits implicitly and a failed load can leave incomplete data.

### Repository guide

| Folder | Contents |
|---|---|
| [notebooks](notebooks/) · [outputs](outputs/) | Python analyses, summary tables and charts |
| [sql](sql/) · [validation](validation/) | Schema, views, business queries and reproducible checks |
| [powerbi](powerbi/) · [screenshots](screenshots/) | PBIP, report definitions, semantic model and full-size captures |
| [excel](excel/) · [docs](docs/) | Simulator, KPI dictionary, source contracts and reconciliation evidence |

### Data attribution

I used the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). I joined, filtered, translated, aggregated and visualised the data for this noncommercial portfolio. I share the adapted data in the outputs, evidence, screenshots and workbook under the same terms. Please credit Olist, indicate changes and preserve the licence when sharing adaptations. Olist has not endorsed this analysis.
