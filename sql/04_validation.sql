USE decisionos;
-- Expected: zero rows in each duplicate check.
SELECT order_id, COUNT(*) AS n FROM orders GROUP BY order_id HAVING n > 1;
SELECT order_id, order_item_id, COUNT(*) AS n FROM order_items
GROUP BY order_id, order_item_id HAVING n > 1;

-- Order-level view must not multiply rows.
SELECT (SELECT COUNT(*) FROM orders) AS source_orders,
       (SELECT COUNT(*) FROM v_order_metrics) AS view_orders;

-- Item totals should reconcile with the order-level item view.
SELECT (SELECT ROUND(SUM(price),2) FROM order_items) AS raw_item_value,
       (SELECT ROUND(SUM(item_value),2) FROM v_order_item_totals) AS aggregated_item_value;

-- Payments should reconcile independently.
SELECT (SELECT ROUND(SUM(payment_value),2) FROM order_payments) AS raw_payment_value,
       (SELECT ROUND(SUM(payment_value),2) FROM v_order_payment_totals) AS aggregated_payment_value;

-- Check unmatched keys; these are diagnostics, not automatic deletion rules.
SELECT COUNT(*) AS orphan_items FROM order_items i LEFT JOIN orders o ON o.order_id=i.order_id WHERE o.order_id IS NULL;
SELECT COUNT(*) AS orphan_payments FROM order_payments p LEFT JOIN orders o ON o.order_id=p.order_id WHERE o.order_id IS NULL;
SELECT COUNT(*) AS orphan_reviews FROM order_reviews r LEFT JOIN orders o ON o.order_id=r.order_id WHERE o.order_id IS NULL;

-- Review cardinality is intentionally not one review row per order.
SELECT COUNT(*) AS review_rows, COUNT(DISTINCT order_id) AS reviewed_orders FROM order_reviews;
