"""Build CSV reference controls. No database access. Run from project root."""
from pathlib import Path
import csv
from collections import defaultdict, Counter
from decimal import Decimal as D

raw = Path("data/raw")
controls = {}
def read(table):
    name = "product_category_name_translation" if table=="category_translation" else f"olist_{table}_dataset"
    with (raw/(name+".csv")).open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        count = 0
        for row in reader:
            count += 1
            yield row
        controls[table+"_rows"] = count

customers = {r["customer_id"]:r["customer_unique_id"] for r in read("customers")}
orders = {r["order_id"]:r for r in read("orders")}
delivered = {k for k,r in orders.items() if r["order_status"]=="delivered"}
eligible = [orders[k] for k in delivered if orders[k]["order_delivered_customer_date"] and orders[k]["order_estimated_delivery_date"]]
controls.update(delivered=len(delivered), eligible=len(eligible))
for n,label in [(10,"calendar"),(19,"timestamp")]:
    controls[label+"_late"] = sum(r["order_delivered_customer_date"][:n]>r["order_estimated_delivery_date"][:n] for r in eligible)
for label,keys in [("placed",orders),("delivered",delivered)]:
    buyers = Counter(customers[orders[k]["customer_id"]] for k in keys)
    controls[label+"_buyers"] = len(buyers)
    controls[label+"_repeat"] = sum(v>1 for v in buyers.values())
translations = {r["product_category_name"] for r in read("category_translation")}
products = {r["product_id"]:r["product_category_name"] for r in read("products")}
controls["missing_translation"] = sum(bool(v) and v not in translations for v in products.values())
sellers = {r["seller_id"] for r in read("sellers")}
items, freight, payments = (defaultdict(D) for _ in range(3))
orphans = 0
for r in read("order_items"):
    k = r["order_id"]
    items[k] += D(r["price"])
    freight[k] += D(r["freight_value"])
    orphans += k not in orders or r["product_id"] not in products or r["seller_id"] not in sellers
controls["orphan_items"] = orphans
for r in read("order_payments"):
    payments[r["order_id"]] += D(r["payment_value"])
matched = items.keys() & payments.keys()
controls.update(item_orders=len(items),delivered_item_orders=len(delivered & items.keys()),
    merchandise=sum(items.values()),freight=sum(freight.values()),
    delivered_merchandise=sum(items[k] for k in delivered if k in items),
    delivered_freight=sum(freight[k] for k in delivered if k in items),
    payments=sum(payments.values()),matched_orders=len(matched),
    matched_gap=sum(payments[k]-items[k]-freight[k] for k in matched),
    payments_only=sum(payments[k] for k in payments.keys()-items.keys()),
    items_only=sum(items[k]+freight[k] for k in items.keys()-payments.keys()),
    payment_only_orders=len(payments.keys()-items.keys()),item_only_orders=len(items.keys()-payments.keys()),
    orphan_payment_orders=len(payments.keys()-orders.keys()))
scores = defaultdict(list)
for r in read("order_reviews"):
    scores[r["order_id"]].append(int(r["review_score"]))
controls.update(reviewed_orders=len(scores),rating_sum=sum(map(sum,scores.values())),
    low_responses=sum(v<=2 for a in scores.values() for v in a),
    low_orders=sum(sum(a)<=2*len(a) for a in scores.values()),
    orphan_review_orders=len(scores.keys()-orders.keys()))
controls["order_rating_mean"] = round(sum(D(sum(a))/len(a) for a in scores.values())/len(scores),8)
for _ in read("geolocation"):
    pass
with Path("docs/csv-controls.csv").open("w", newline="", encoding="utf8") as f:
    w = csv.writer(f,lineterminator="\n")
    w.writerow(["control","csv_value"])
    w.writerows(sorted(controls.items()))
