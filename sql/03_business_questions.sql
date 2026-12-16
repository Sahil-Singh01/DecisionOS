USE decisionos;
-- Q1: Which months contributed the most order value?
SELECT purchase_month, delivered_orders, ROUND(order_value,2) AS order_value,
 ROUND(aov,2) AS aov,
 ROUND(100 * (order_value / NULLIF(LAG(order_value) OVER (ORDER BY purchase_month),0) - 1),2) AS mom_change_pct
FROM v_monthly_delivered_sales ORDER BY purchase_month;

-- Q2: Which categories contribute most to item sales?
SELECT category, orders_with_category, ROUND(item_sales_value,2) AS item_sales_value,
 ROUND(100 * item_sales_value / SUM(item_sales_value) OVER (),2) AS share_pct
FROM v_category_performance ORDER BY item_sales_value DESC LIMIT 15;

-- Q3: How concentrated is item sales value among sellers?
WITH ranked AS (
 SELECT seller_id, item_sales_value,
 ROW_NUMBER() OVER (ORDER BY item_sales_value DESC, seller_id) AS seller_rank,
 SUM(item_sales_value) OVER () AS total_value
 FROM v_seller_performance
)
SELECT SUM(CASE WHEN seller_rank <= 10 THEN item_sales_value ELSE 0 END) AS top10_item_value,
 ROUND(100 * SUM(CASE WHEN seller_rank <= 10 THEN item_sales_value ELSE 0 END)
       / NULLIF(MAX(total_value),0),2) AS top10_share_pct
FROM ranked;

-- Q4: Which states have high late-delivery rates (minimum 100 comparable deliveries)?
SELECT customer_state, comparable_deliveries, late_deliveries,
 ROUND(100 * late_delivery_rate,2) AS late_rate_pct
FROM v_delivery_by_state WHERE comparable_deliveries >= 100
ORDER BY late_delivery_rate DESC;

-- Q5: Is late delivery associated with lower customer reviews?
SELECT is_late, COUNT(*) AS reviewed_deliveries,
 ROUND(AVG(review_score),3) AS mean_review,
 ROUND(100 * AVG(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END),2) AS low_review_pct
FROM v_order_metrics WHERE is_late IS NOT NULL AND review_score IS NOT NULL
GROUP BY is_late;

-- Q6: What are the largest item-versus-payment differences?
SELECT order_id, order_status, ROUND(order_value,2) AS order_value,
 ROUND(payment_value,2) AS payment_value, ROUND(payment_gap,2) AS payment_gap
FROM v_order_metrics WHERE payment_gap IS NOT NULL AND ABS(payment_gap) > 0.01
ORDER BY ABS(payment_gap) DESC LIMIT 20;

-- Q7: Which customers have placed multiple delivered orders?
WITH customer_orders AS (
 SELECT customer_unique_id, COUNT(*) AS delivered_orders
 FROM v_order_metrics WHERE order_status = 'delivered' AND customer_unique_id IS NOT NULL
 GROUP BY customer_unique_id
)
SELECT COUNT(*) AS customers, SUM(delivered_orders >= 2) AS repeat_customers,
 ROUND(100 * AVG(delivered_orders >= 2),2) AS repeat_customer_pct
FROM customer_orders;