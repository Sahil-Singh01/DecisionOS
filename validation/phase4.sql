-- MySQL 8, decisionos. Supplement to the Phase 1 controls.
START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY;
WITH
d AS (
 SELECT order_id, order_purchase_timestamp AS purchased, order_delivered_customer_date AS arrived,
        order_estimated_delivery_date AS promised, customer_state
 FROM decisionos.orders JOIN decisionos.customers USING(customer_id)
 WHERE order_status='delivered'
),
b AS (
 SELECT d.*, price, freight_value, seller_id,
        COALESCE(product_category_name_english, NULLIF(product_category_name,''),'Uncategorized') AS category
 FROM d JOIN decisionos.order_items USING(order_id)
 JOIN decisionos.products USING(product_id)
 LEFT JOIN decisionos.category_translation USING(product_category_name)
),
g AS (
 SELECT 'month' AS scope, order_id, price, freight_value FROM b WHERE purchased>='2017-04-01' AND purchased<'2017-05-01'
 UNION ALL SELECT 'state',order_id,price,freight_value FROM b WHERE customer_state='SP'
 UNION ALL SELECT 'category',order_id,price,freight_value FROM b WHERE category='watches_gifts'
 UNION ALL SELECT 'seller',order_id,price,freight_value FROM b WHERE seller_id='53243585a1d6dc2643021fd1853d8905'
),
s AS (SELECT scope, COUNT(DISTINCT order_id) AS n,SUM(price) AS value_brl,SUM(freight_value) AS freight FROM g GROUP BY scope),
ranked AS (
 SELECT 'seller' AS kind,seller_id AS k,DENSE_RANK() OVER(ORDER BY SUM(price) DESC) AS pos FROM b GROUP BY seller_id
 UNION ALL SELECT 'category',category,DENSE_RANK() OVER(ORDER BY SUM(price) DESC) FROM b GROUP BY category
),
r AS (SELECT order_id,AVG(CAST(review_score AS DECIMAL(20,12))) AS score FROM decisionos.order_reviews WHERE review_score BETWEEN 1 AND 5 GROUP BY order_id),
coh AS (
 SELECT IF(DATE(arrived)>DATE(promised),'calendar_late','calendar_ontime') AS grp,score
 FROM d JOIN r USING(order_id) WHERE arrived IS NOT NULL AND promised IS NOT NULL
 UNION ALL SELECT IF(arrived>promised,'timestamp_late','timestamp_ontime'),score
 FROM d JOIN r USING(order_id) WHERE arrived IS NOT NULL AND promised IS NOT NULL
),
dur AS (SELECT TIMESTAMPDIFF(SECOND,purchased,arrived) AS secs FROM d WHERE arrived>=purchased),
sorted AS (SELECT secs,ROW_NUMBER() OVER(ORDER BY secs) AS rn,COUNT(*) OVER() AS n FROM dur)
SELECT CONCAT(scope,'_orders') AS metric,CAST(n AS DECIMAL(32,12)) AS reading FROM s
UNION ALL SELECT CONCAT(scope,'_price'), value_brl FROM s
UNION ALL SELECT CONCAT(scope,'_freight'), freight FROM s
UNION ALL SELECT CONCAT(kind,'_rank'),pos FROM ranked WHERE (kind='seller' AND k='53243585a1d6dc2643021fd1853d8905') OR (kind='category' AND k='watches_gifts')
UNION ALL SELECT CONCAT(grp,'_n'),COUNT(*) FROM coh GROUP BY grp
UNION ALL SELECT CONCAT(grp,'_mean'),AVG(score) FROM coh GROUP BY grp
UNION ALL SELECT CONCAT(grp,'_low'),SUM(score<=2) FROM coh GROUP BY grp
UNION ALL SELECT 'duration_n',COUNT(*) FROM dur
UNION ALL SELECT 'duration_mean',AVG(CAST(secs AS DECIMAL(22,10)))/86400 FROM dur
UNION ALL SELECT 'duration_median',AVG(CAST(secs AS DECIMAL(22,10)))/86400 FROM sorted WHERE rn IN ((n+1) DIV 2,(n+2) DIV 2)
UNION ALL SELECT 'whole_hour_mean',AVG(CAST(secs DIV 3600 AS DECIMAL(22,10)))/24 FROM dur
UNION ALL SELECT 'commercial',SUM(price)*1.10*0.95 FROM b
UNION ALL SELECT 'merch_aov',SUM(CAST(price AS DECIMAL(24,10)))/COUNT(DISTINCT order_id) FROM b
UNION ALL SELECT 'basket_aov',SUM(CAST(price+freight_value AS DECIMAL(24,10)))/COUNT(DISTINCT order_id) FROM b
UNION ALL SELECT 'freight_to_price',SUM(CAST(freight_value AS DECIMAL(24,10)))/SUM(price) FROM b
UNION ALL SELECT 'freight_share',SUM(CAST(freight_value AS DECIMAL(24,10)))/SUM(price+freight_value) FROM b
UNION ALL SELECT 'calendar_net',SUM(DATE(arrived)>DATE(promised))*0.20*8-COUNT(*)*0.50 FROM d WHERE arrived IS NOT NULL AND promised IS NOT NULL
UNION ALL SELECT 'timestamp_net',SUM(arrived>promised)*0.20*8-COUNT(*)*0.50 FROM d WHERE arrived IS NOT NULL AND promised IS NOT NULL;
ROLLBACK;
