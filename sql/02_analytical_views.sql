USE decisionos;
-- Each aggregate has one row per order before joining: no item x payment fanout.
CREATE OR REPLACE VIEW v_order_item_totals AS
SELECT order_id, COUNT(*) AS item_rows, SUM(price) AS item_value,
 SUM(freight_value) AS freight_charged, SUM(price + freight_value) AS order_value
FROM order_items GROUP BY order_id;

CREATE OR REPLACE VIEW v_order_payment_totals AS
SELECT order_id, COUNT(*) AS payment_records, SUM(payment_value) AS payment_value
FROM order_payments GROUP BY order_id;

-- Multiple review rows are reduced to one order-level observation.
CREATE OR REPLACE VIEW v_order_review_summary AS
SELECT order_id, COUNT(*) AS review_records, AVG(review_score) AS review_score
FROM order_reviews WHERE review_score BETWEEN 1 AND 5 GROUP BY order_id;

CREATE OR REPLACE VIEW v_order_metrics AS
SELECT o.order_id, o.customer_id, c.customer_unique_id, c.customer_state,
 o.order_status, o.order_purchase_timestamp, o.order_delivered_customer_date,
 o.order_estimated_delivery_date, i.item_rows, i.item_value, i.freight_charged,
 i.order_value, p.payment_records, p.payment_value,
 CASE WHEN i.order_id IS NOT NULL AND p.order_id IS NOT NULL
      THEN p.payment_value - i.order_value ELSE NULL END AS payment_gap,
 r.review_records, r.review_score,
 CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
       AND o.order_estimated_delivery_date IS NOT NULL
      THEN CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END
      ELSE NULL END AS is_late,
 CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
       AND o.order_purchase_timestamp IS NOT NULL
      THEN TIMESTAMPDIFF(HOUR, o.order_purchase_timestamp, o.order_delivered_customer_date) / 24.0
      ELSE NULL END AS delivery_days
FROM orders o
LEFT JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN v_order_item_totals i ON i.order_id = o.order_id
LEFT JOIN v_order_payment_totals p ON p.order_id = o.order_id
LEFT JOIN v_order_review_summary r ON r.order_id = o.order_id;

-- Historical purchase-month view. 'Order value' is not recognized revenue.
CREATE OR REPLACE VIEW v_monthly_delivered_sales AS
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS purchase_month,
 COUNT(*) AS delivered_orders, SUM(item_value) AS item_sales_value,
 SUM(freight_charged) AS freight_charged, SUM(order_value) AS order_value,
 SUM(order_value) / NULLIF(COUNT(*), 0) AS aov
FROM v_order_metrics
WHERE order_status = 'delivered' AND order_purchase_timestamp IS NOT NULL
 AND item_rows IS NOT NULL
GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m');

CREATE OR REPLACE VIEW v_seller_performance AS
SELECT i.seller_id, s.seller_state, COUNT(*) AS item_rows,
 COUNT(DISTINCT i.order_id) AS orders_with_seller,
 SUM(i.price) AS item_sales_value, SUM(i.freight_value) AS freight_charged
FROM order_items i JOIN orders o ON o.order_id = i.order_id
LEFT JOIN sellers s ON s.seller_id = i.seller_id
WHERE o.order_status = 'delivered'
GROUP BY i.seller_id, s.seller_state;

CREATE OR REPLACE VIEW v_category_performance AS
SELECT COALESCE(t.product_category_name_english, pr.product_category_name, 'Unknown') AS category,
 COUNT(*) AS item_rows, COUNT(DISTINCT i.order_id) AS orders_with_category,
 SUM(i.price) AS item_sales_value, SUM(i.freight_value) AS freight_charged,
 SUM(i.freight_value) / NULLIF(SUM(i.price),0) AS freight_to_item_ratio
FROM order_items i JOIN orders o ON o.order_id = i.order_id
LEFT JOIN products pr ON pr.product_id = i.product_id
LEFT JOIN category_translation t ON t.product_category_name = pr.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY COALESCE(t.product_category_name_english, pr.product_category_name, 'Unknown');

CREATE OR REPLACE VIEW v_delivery_by_state AS
SELECT customer_state, COUNT(*) AS comparable_deliveries,
 SUM(is_late) AS late_deliveries, AVG(is_late) AS late_delivery_rate,
 AVG(delivery_days) AS mean_delivery_days
FROM v_order_metrics WHERE is_late IS NOT NULL
GROUP BY customer_state;
