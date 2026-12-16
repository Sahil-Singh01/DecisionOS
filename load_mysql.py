"""Load the original Olist CSVs into an existing DecisionOS MySQL schema.

Run 01_schema.sql first. Set DB_HOST, DB_USER, DB_PASSWORD and optionally DB_PORT.
The loader clears and reloads source tables, so do not run it against a database
containing other work you want to keep.
"""
import csv
import os
from pathlib import Path

import mysql.connector

ROOT = Path(__file__).resolve().parent
DATA = ROOT / "data" / "raw"

# Load parent/reference tables before transactions. Geography is large but kept raw.
FILES = [
    ("olist_customers_dataset.csv", "customers"),
    ("olist_products_dataset.csv", "products"),
    ("olist_sellers_dataset.csv", "sellers"),
    ("product_category_name_translation.csv", "category_translation"),
    ("olist_orders_dataset.csv", "orders"),
    ("olist_order_items_dataset.csv", "order_items"),
    ("olist_order_payments_dataset.csv", "order_payments"),
    ("olist_order_reviews_dataset.csv", "order_reviews"),
    ("olist_geolocation_dataset.csv", "geolocation"),
]

# Original CSV headers are trusted here; table names are fixed in FILES.
# Auto-increment source_row_id columns are deliberately omitted.
COLUMN_MAP = {
    "customers": ["customer_id", "customer_unique_id", "customer_zip_code_prefix", "customer_city", "customer_state"],
    "products": ["product_id", "product_category_name", "product_name_lenght", "product_description_lenght", "product_photos_qty", "product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm"],
    "sellers": ["seller_id", "seller_zip_code_prefix", "seller_city", "seller_state"],
    "category_translation": ["product_category_name", "product_category_name_english"],
    "orders": ["order_id", "customer_id", "order_status", "order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date", "order_delivered_customer_date", "order_estimated_delivery_date"],
    "order_items": ["order_id", "order_item_id", "product_id", "seller_id", "shipping_limit_date", "price", "freight_value"],
    "order_payments": ["order_id", "payment_sequential", "payment_type", "payment_installments", "payment_value"],
    "order_reviews": ["review_id", "order_id", "review_score", "review_comment_title", "review_comment_message", "review_creation_date", "review_answer_timestamp"],
    "geolocation": ["geolocation_zip_code_prefix", "geolocation_lat", "geolocation_lng", "geolocation_city", "geolocation_state"],
}


def main():
    conn = mysql.connector.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD", ""),
        database="decisionos",
    )
    try:
        cur = conn.cursor()
        for filename, table in FILES:
            path = DATA / filename
            columns = COLUMN_MAP[table]
            placeholders = ", ".join(["%s"] * len(columns))
            query = f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({placeholders})"
            count = 0
            # TRUNCATE commits implicitly; only run this on the intended local project database.
            cur.execute(f"TRUNCATE TABLE {table}")
            with path.open(encoding="utf-8-sig", newline="") as handle:
                reader = csv.DictReader(handle)
                batch = []
                for row in reader:
                    batch.append(tuple(row[col] if row[col] != "" else None for col in columns))
                    if len(batch) == 2000:
                        cur.executemany(query, batch)
                        conn.commit()
                        count += len(batch)
                        batch.clear()
                if batch:
                    cur.executemany(query, batch)
                    conn.commit()
                    count += len(batch)
            print(f"{table}: {count:,} rows loaded")
        cur.close()
    finally:
        conn.close()


if __name__ == "__main__":
    main()
