-- Connect with decisionos selected. MySQL 8. No writes or stored routines.
START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY;
SELECT DATABASE() AS selected_database, VERSION() AS server_version;
SELECT table_name, table_type, engine FROM information_schema.tables
WHERE table_schema='decisionos' ORDER BY table_name;
SELECT c.table_name, c.column_name, c.column_type, c.is_nullable, c.column_key, c.extra, c.collation_name
FROM information_schema.columns c WHERE c.table_schema='decisionos'
ORDER BY c.table_name,c.ordinal_position;
SELECT table_name,index_name,non_unique,seq_in_index,column_name
FROM information_schema.statistics WHERE table_schema='decisionos'
ORDER BY table_name,index_name,seq_in_index;
SELECT table_name,column_name,referenced_table_name,referenced_column_name
FROM information_schema.key_column_usage WHERE table_schema='decisionos' AND referenced_table_name IS NOT NULL;

WITH i AS (SELECT order_id,SUM(price) AS merchandise,SUM(freight_value) AS freight FROM decisionos.order_items GROUP BY order_id),
p AS (SELECT order_id,SUM(payment_value) AS paid FROM decisionos.order_payments GROUP BY order_id),
r AS (SELECT order_id,AVG(CAST(review_score AS DECIMAL(20,12))) AS rating FROM decisionos.order_reviews GROUP BY order_id),
b AS (SELECT c.customer_unique_id,COUNT(*) AS placed,SUM(o.order_status='delivered') AS delivered
FROM decisionos.orders o JOIN decisionos.customers c USING(customer_id) GROUP BY c.customer_unique_id),
e AS (SELECT order_delivered_customer_date AS actual_dt,order_estimated_delivery_date AS promised_dt
FROM decisionos.orders WHERE order_status='delivered' AND order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL)
SELECT 'calendar_late' AS control,SUM(DATE(actual_dt)>DATE(promised_dt)) AS mysql_value FROM e
UNION ALL SELECT 'category_translation_rows',COUNT(*) FROM decisionos.category_translation
UNION ALL SELECT 'customers_rows',COUNT(*) FROM decisionos.customers
UNION ALL SELECT 'delivered',COUNT(*) FROM decisionos.orders WHERE order_status='delivered'
UNION ALL SELECT 'delivered_buyers',SUM(delivered>0) FROM b
UNION ALL SELECT 'delivered_freight',SUM(freight) FROM i JOIN decisionos.orders USING(order_id) WHERE order_status='delivered'
UNION ALL SELECT 'delivered_item_orders',COUNT(*) FROM i JOIN decisionos.orders USING(order_id) WHERE order_status='delivered'
UNION ALL SELECT 'delivered_merchandise',SUM(merchandise) FROM i JOIN decisionos.orders USING(order_id) WHERE order_status='delivered'
UNION ALL SELECT 'delivered_repeat',SUM(delivered>1) FROM b
UNION ALL SELECT 'eligible',COUNT(*) FROM e
UNION ALL SELECT 'freight',SUM(freight) FROM i
UNION ALL SELECT 'geolocation_rows',COUNT(*) FROM decisionos.geolocation
UNION ALL SELECT 'item_only_orders',COUNT(*) FROM i LEFT JOIN p USING(order_id) WHERE p.order_id IS NULL
UNION ALL SELECT 'item_orders',COUNT(*) FROM i
UNION ALL SELECT 'items_only',SUM(merchandise+freight) FROM i LEFT JOIN p USING(order_id) WHERE p.order_id IS NULL
UNION ALL SELECT 'low_orders',SUM(rating<=2) FROM r
UNION ALL SELECT 'low_responses',SUM(review_score<=2) FROM decisionos.order_reviews
UNION ALL SELECT 'matched_gap',SUM(paid-merchandise-freight) FROM i JOIN p USING(order_id)
UNION ALL SELECT 'matched_orders',COUNT(*) FROM i JOIN p USING(order_id)
UNION ALL SELECT 'merchandise',SUM(merchandise) FROM i
UNION ALL SELECT 'missing_translation',COUNT(*) FROM decisionos.products a LEFT JOIN decisionos.category_translation t USING(product_category_name) WHERE a.product_category_name<>'' AND t.product_category_name IS NULL
UNION ALL SELECT 'order_items_rows',COUNT(*) FROM decisionos.order_items
UNION ALL SELECT 'order_payments_rows',COUNT(*) FROM decisionos.order_payments
UNION ALL SELECT 'order_rating_mean',ROUND(AVG(rating),8) FROM r
UNION ALL SELECT 'order_reviews_rows',COUNT(*) FROM decisionos.order_reviews
UNION ALL SELECT 'orders_rows',COUNT(*) FROM decisionos.orders
UNION ALL SELECT 'orphan_items',COUNT(*) FROM decisionos.order_items a LEFT JOIN decisionos.orders o USING(order_id) LEFT JOIN decisionos.products d USING(product_id) LEFT JOIN decisionos.sellers s USING(seller_id) WHERE o.order_id IS NULL OR d.product_id IS NULL OR s.seller_id IS NULL
UNION ALL SELECT 'orphan_payment_orders',COUNT(*) FROM p LEFT JOIN decisionos.orders o USING(order_id) WHERE o.order_id IS NULL
UNION ALL SELECT 'orphan_review_orders',COUNT(*) FROM r LEFT JOIN decisionos.orders o USING(order_id) WHERE o.order_id IS NULL
UNION ALL SELECT 'payment_only_orders',COUNT(*) FROM p LEFT JOIN i USING(order_id) WHERE i.order_id IS NULL
UNION ALL SELECT 'payments',SUM(paid) FROM p
UNION ALL SELECT 'payments_only',SUM(paid) FROM p LEFT JOIN i USING(order_id) WHERE i.order_id IS NULL
UNION ALL SELECT 'placed_buyers',COUNT(*) FROM b
UNION ALL SELECT 'placed_repeat',SUM(placed>1) FROM b
UNION ALL SELECT 'products_rows',COUNT(*) FROM decisionos.products
UNION ALL SELECT 'rating_sum',SUM(review_score) FROM decisionos.order_reviews
UNION ALL SELECT 'reviewed_orders',COUNT(*) FROM r
UNION ALL SELECT 'sellers_rows',COUNT(*) FROM decisionos.sellers
UNION ALL SELECT 'timestamp_late',SUM(actual_dt>promised_dt) FROM e
ORDER BY control;
ROLLBACK;
