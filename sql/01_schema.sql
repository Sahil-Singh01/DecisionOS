CREATE DATABASE IF NOT EXISTS decisionos CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE decisionos;

-- Raw source tables: preserve each CSV's natural grain.
CREATE TABLE IF NOT EXISTS customers (
 customer_id CHAR(32) PRIMARY KEY, customer_unique_id CHAR(32) NOT NULL,
 customer_zip_code_prefix VARCHAR(10), customer_city VARCHAR(100), customer_state CHAR(2),
 INDEX ix_customer_unique (customer_unique_id)
);
CREATE TABLE IF NOT EXISTS orders (
 order_id CHAR(32) PRIMARY KEY, customer_id CHAR(32) NOT NULL, order_status VARCHAR(30),
 order_purchase_timestamp DATETIME, order_approved_at DATETIME,
 order_delivered_carrier_date DATETIME, order_delivered_customer_date DATETIME,
 order_estimated_delivery_date DATETIME,
 INDEX ix_orders_purchase (order_purchase_timestamp), INDEX ix_orders_customer (customer_id),
 INDEX ix_orders_status (order_status)
);
CREATE TABLE IF NOT EXISTS products (
 product_id CHAR(32) PRIMARY KEY, product_category_name VARCHAR(120),
 product_name_lenght INT, product_description_lenght INT, product_photos_qty INT,
 product_weight_g DECIMAL(12,2), product_length_cm DECIMAL(12,2),
 product_height_cm DECIMAL(12,2), product_width_cm DECIMAL(12,2)
);
CREATE TABLE IF NOT EXISTS sellers (
 seller_id CHAR(32) PRIMARY KEY, seller_zip_code_prefix VARCHAR(10),
 seller_city VARCHAR(100), seller_state CHAR(2)
);
CREATE TABLE IF NOT EXISTS order_items (
 order_id CHAR(32) NOT NULL, order_item_id INT NOT NULL, product_id CHAR(32),
 seller_id CHAR(32), shipping_limit_date DATETIME, price DECIMAL(14,2),
 freight_value DECIMAL(14,2), PRIMARY KEY (order_id, order_item_id),
 INDEX ix_items_product (product_id), INDEX ix_items_seller (seller_id)
);
CREATE TABLE IF NOT EXISTS order_payments (
 order_id CHAR(32) NOT NULL, payment_sequential INT NOT NULL,
 payment_type VARCHAR(30), payment_installments INT, payment_value DECIMAL(14,2),
 PRIMARY KEY (order_id, payment_sequential)
);
-- review_id isn't a safe unique key: a review can be associated with multiple records.
CREATE TABLE IF NOT EXISTS order_reviews (
 source_row_id BIGINT AUTO_INCREMENT PRIMARY KEY, review_id CHAR(32), order_id CHAR(32),
 review_score INT, review_comment_title TEXT, review_comment_message TEXT,
 review_creation_date DATETIME, review_answer_timestamp DATETIME,
 INDEX ix_reviews_order (order_id)
);
CREATE TABLE IF NOT EXISTS category_translation (
 product_category_name VARCHAR(120) PRIMARY KEY, product_category_name_english VARCHAR(120)
);
-- Geography can have multiple rows per postal prefix. Never join raw geography directly to sales.
CREATE TABLE IF NOT EXISTS geolocation (
 source_row_id BIGINT AUTO_INCREMENT PRIMARY KEY, geolocation_zip_code_prefix VARCHAR(10),
 geolocation_lat DECIMAL(12,8), geolocation_lng DECIMAL(12,8),
 geolocation_city VARCHAR(100), geolocation_state CHAR(2),
 INDEX ix_geo_zip (geolocation_zip_code_prefix)
);
