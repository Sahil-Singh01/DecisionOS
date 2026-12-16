# DecisionOS | MySQL source contract and source checks

December 16, 2026 · **Phase 1 passed.** The authenticated read-only transaction on localhost port 3306 reached decisionos on MySQL 8.0.42. All [39 controls](mysql-reconciliation.csv) matched the CSV reference with zero differences. The server reported REPEATABLE-READ isolation. All nine source tables use InnoDB. Eight analytical views were present. No database objects or report files changed.

## Live verification

The [54 base-table columns](mysql-columns.csv) match the [original schema](../sql/01_schema.sql) in name, type and nullability. The [index inventory](mysql-indexes.csv) confirms nine primary keys and eight secondary indexes, including the expected item and payment primary key sequences. No foreign key constraints were returned. All required Power BI input columns are present.

The 39 comparisons include all nine row counts, order populations, delivery timing, buyers, payments, merchandise, freight, review weighting, translation gaps and orphan checks. A supplementary read-only query found zero orders missing customers, zero invalid or null scores, zero items missing price or freight and zero missing payment amounts. Thirteen products lack a translation for a populated category in both sources. Preserve fallback labels. The matched payment gap and unmatched populations are documented in the [KPI guide](kpi-definitions.md).

This check establishes aggregate parity. Row-level identity, view calculations and Power BI refresh were outside the test. Keep the relationship and type-conversion safeguards below.

## Semantic model and filter direction

The [pipeline overview](../README.md#data-and-architecture) shows the two analytical paths. In the imported model, arrows below follow filters from the unique key to the many side. The dotted delivery-date path is inactive by default. The model also contains automatic date helpers for cohort and promised dates. See the [relationship definitions](../powerbi/DecisionOS.SemanticModel/definition/relationships.tmdl).

```mermaid
flowchart LR
    Calendar -->|Purchase date| Orders
    Calendar -. Delivery date .-> Orders
    Destinations -->|State and ZIP| Orders
    Orders -->|Order ID| Items
    Orders -->|Order ID| Reviews
    Orders -->|Order ID| Payments
    Products -->|Product ID| Items
    Sellers -->|Seller ID| Items
```

| Semantic table | One row represents | Interpretation |
|---|---|---|
| Orders | One placed order | Buyer ID is customer_unique_id. Order status determines delivery scope. Purchase date drives the calendar. Cohort month is the earliest observed purchase month. Months since first purchase is a calendar month offset. Delivery timing is blank without a comparable delivery. |
| Items | One item number in one order | Price is merchandise in BRL. Freight is the amount charged in BRL. Product and seller selections filter these rows. |
| Payments | One payment sequence in an order | Amount is the recorded payment in BRL. Counting instalments as separate payments would inflate totals. |
| Reviews | One source response | Rating is a score from 1 to 5. Written response flags nonempty comments. An order can have multiple responses. |
| Products | One product | Category is translated with a source-name fallback. Weight is in grams. |
| Sellers | One seller | State and city identify seller location, distinct from customer destination. |
| Destinations | One customer state and five-digit ZIP prefix | Latitude and longitude are medians of bounded source coordinates. Missing coordinates retain the key. |
| Calendar | One date | Purchase date is active. Orders by delivery date explicitly uses the other relationship. |
| Top N, Price change, Volume change, Scenario steps | One independent selector or waterfall step | Disconnected tables feed measure calculations. They do not filter the underlying order records directly. |

The seller timing measure transfers the distinct participating order IDs from Items to Orders. A multi-seller order can count for more than one seller. For monetary reconciliation, pair totals at order grain before comparing payments to merchandise plus freight.

## Import contract

Use decisionos with Power BI Import. Keep model table names, output columns, relationships and lineage. SQL names below are required input columns. Counts are parsed CSV records, including multiline review text. The source filename is olist_ followed by the table name and _dataset.csv except category_translation, which uses product_category_name_translation.csv.

| MySQL source | CSV and MySQL rows | Verified primary key | Required additional columns | Model destination |
|---|---:|---|---|---|
| orders | 99,441 | order_id | customer_id, order_status, order_purchase_timestamp, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date | Orders, Calendar |
| customers | 99,441 | customer_id | customer_unique_id, customer_state, customer_zip_code_prefix | Orders, Destinations |
| order_items | 112,650 | order_id + order_item_id | price, freight_value, product_id, seller_id | Items |
| order_payments | 103,886 | order_id + payment_sequential | payment_type, payment_installments, payment_value | Payments |
| order_reviews | 99,224 | source_row_id, generated | order_id, review_id, review_score, review_comment_message | Reviews |
| products | 32,951 | product_id | product_category_name, product_weight_g | Products |
| category_translation | 71 | product_category_name | product_category_name_english | Products |
| sellers | 3,095 | seller_id | seller_state, seller_city | Sellers |
| geolocation | 1,000,163 | source_row_id, generated | geolocation_state, geolocation_zip_code_prefix, geolocation_lat, geolocation_lng | Destinations |

No required model input is missing from the declared schema. The two generated BIGINT keys are absent from CSV by design. Exclude them from model projections. No foreign keys are declared in the original script. Continue monitoring orphan keys on future refreshes.

## Type conversions and relationships

- IDs are CHAR(32) text except integer item numbers and payment sequences. Keep state CHAR(2) and ZIP VARCHAR(10) as text. Trim and left-pad ZIP to five digits before forming state-ZIP. Check nulls, ambiguous casing and duplicates after normalization.
- Orders joins customers many-to-one on customer_id. Keep order_id, order_status, customer_unique_id and customer_state. Derive zip_key, purchase_date, cohort_month, age, delivery_date, promise, timing, days, transit and handoff as defined in the [KPI guide](kpi-definitions.md). Reject missing customer joins before cohort assignment.
- DATETIME columns arrive as typed values. Replace Orders DateTime.FromText and Calendar Text.Start / Date.FromText with null-safe native datetime and date conversions. Keep time for durations. Generate Calendar from January of the earliest purchase year to December of the latest purchase or delivery year. Keep date, year, month, month_number and year_month. Purchase date is active and delivery date inactive. Keep scenario and Top N selectors disconnected.
- Items and Payments keep their listed source names and keys. Map DECIMAL(14,2) to fixed decimal currency. Use whole numbers for INT columns. Distinguish SQL NULL from zero. Avoid text-only empty-string transformations on numeric or datetime columns.
- Reviews keeps order_id, review_id, review_score and derived written. Use trimmed nonempty message for the flag and exclude free text from the output. Neither review_id nor order_id identifies a unique response. Preserve every row.
- Products retains product_id, category and nullable numeric product_weight_g from DECIMAL(12,2). Left join translation once. Thirteen CSV products have a nonempty category without a translation. Fall back to the source label, use Uncategorized for missing categories and preserve the enhanced display formatting. Reconcile the SQL Unknown label by key. Sellers retains seller_id, seller_state and trimmed Portuguese title-case seller_city.
- Destinations starts with distinct customer zip_key values. Filter DECIMAL(12,8) coordinates to latitude âˆ’34 through 6 and longitude âˆ’74 through âˆ’32 inclusive. Compute separate median lat and lng per state-ZIP before left joining. Preserve missing coordinates. Recheck boundary rounding and median precision against CSV. Never join raw geography to orders.
- Use single-direction one-to-many filtering from Calendar and Destinations to Orders, Orders to each fact, Products and Sellers to Items. Do not create fact-to-fact joins. CSV checks found zero orphan item rows against orders, products or sellers and zero orphan payment or review order IDs. MySQL confirmed all three zero counts. Use explicit order sets for cross-fact questions.
- Existing v_order_metrics is a useful order-level control. It omits carrier and destination detail and uses timestamp lateness. It cannot replace the source tables. Scope measures according to the KPI guide.

## Repeat the read-only check

Use an existing account with SELECT access to decisionos. No password reset, account changes, schema execution or reload is required. Adjust the client path if needed. In PowerShell run the following from the consolidated folder. Enter the account name locally and type the password only at the hidden MySQL prompt. The output goes to the Windows temporary directory.

```powershell
# Run from the project root
$client = Join-Path $env:ProgramFiles 'MySQL\MySQL Server 8.0\bin\mysql.exe'
$account = Read-Host 'Existing MySQL user'
$result = Join-Path $env:TEMP 'decisionos-phase1.tsv'
& $client --no-defaults --protocol=TCP --host=127.0.0.1 --port=3306 --user=$account --password --database=decisionos --batch --default-character-set=utf8mb4 --execute="source validation/phase1_readonly.sql" | Set-Content -Encoding utf8 $result
if ($LASTEXITCODE -eq 0) { python validation/compare_controls.py $result }
```

Alternatively use an authenticated MySQL Workbench connection to the same host, select decisionos as the default schema, open [the read-only script](../validation/phase1_readonly.sql) and execute the entire file in a fresh query tab. Inspect each result grid. Compare the last grid to [CSV controls](csv-controls.csv). Keep credentials and connection settings private.

If error 1045 persists, verify the saved Workbench connection's host, port and account. For 1044 or 1142 use an existing authorized reader. For 1049 verify the instance and database name. For 1146 inspect the metadata grids for missing or renamed tables. Stop on discrepancies and document the difference. Do not initialize the schema or run the loader.

## Acceptance procedure

1. Verify selected database, server version, table types and engines. A consistent transaction snapshot needs transactional tables and repeatable-read isolation. Avoid concurrent changes during checks.
2. Compare the column, index and foreign-key grids against the source contract and original DDL. Verify both composite keys in sequence, generated keys, nullability, decimal precision, date types and join collations. Information schema visibility depends on grants.
3. Use the existing CSV reference or run python validation/csv_controls.py from the project root to rebuild only docs/csv-controls.csv from the unchanged files. Python standard library only.
4. Require all 39 controls to agree. The comparison reads numeric values exactly, with the SQL and Python order-rating means rounded to eight places. A matching control set does not prove row-level equivalence. Investigate discrepancies before report migration.
5. Record the comparison and exceptions separately for each new snapshot. The Phase 1 comparison is preserved in [mysql-reconciliation.csv](mysql-reconciliation.csv).
