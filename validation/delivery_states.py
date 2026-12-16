"""Screen customer states using the Excel calendar scenario. Run from project root."""
import csv
import sys
from collections import defaultdict
from datetime import datetime
from pathlib import Path
from statistics import mean

RAW = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("data/raw")
MIN_ORDERS = 100  # Same volume floor as SQL business question 4
COST_CENTS, BENEFIT_CENTS, REDUCTION_PCT = 50, 800, 20


def records(name):
    with (RAW / f"olist_{name}_dataset.csv").open(encoding="utf-8-sig", newline="") as f:
        yield from csv.DictReader(f)


def add_days(values, start, end):
    if start and end and end >= start:
        elapsed = datetime.fromisoformat(end) - datetime.fromisoformat(start)
        values.append(elapsed.total_seconds() / 86400)


def average(values):
    return round(mean(values), 4) if values else ""


states = {}
for row in records("customers"):
    if row["customer_id"] in states or not row["customer_state"]:
        raise ValueError("Check customer keys and states")
    states[row["customer_id"]] = row["customer_state"]

reviews = defaultdict(list)
for row in records("order_reviews"):
    if row["review_score"] in {"1", "2", "3", "4", "5"}:
        reviews[row["order_id"]].append(int(row["review_score"]))

groups = defaultdict(lambda: defaultdict(list))
seen = set()
for row in records("orders"):
    oid = row["order_id"]
    actual = row["order_delivered_customer_date"]
    promise = row["order_estimated_delivery_date"]
    if row["order_status"] != "delivered" or not (actual and promise):
        continue
    if oid in seen:
        raise ValueError("Duplicate eligible order")
    seen.add(oid)
    group = groups[states[row["customer_id"]]]
    group["late"].append(actual[:10] > promise[:10])
    if oid in reviews:
        group["reviewed_late"].append(group["late"][-1])
        group["ratings"].append(mean(reviews[oid]))
    carrier = row["order_delivered_carrier_date"]
    add_days(group["handoff"], row["order_purchase_timestamp"], carrier)
    add_days(group["transit"], carrier, actual)

with Path("docs/phase4-matrix.csv").open(encoding="utf-8-sig") as f:
    controls = {r["metric"]: r["python"] for r in csv.DictReader(f)}
totals = {"eligible": len(seen), "calendar_late": sum(sum(g["late"]) for g in groups.values()),
          "calendar_late_n": sum(sum(g["reviewed_late"]) for g in groups.values()),
          "calendar_ontime_n": sum(g["reviewed_late"].count(False) for g in groups.values())}
for key, value in totals.items():
    if value != int(controls[key]):
        raise ValueError(f"Control mismatch for {key}")

writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow("state eligible late late_pct meets_volume_floor reviewed mean_stars "
                "handoff_n handoff_days transit_n transit_days expected_avoided "
                "benefit_brl cost_brl net_brl max_cost_per_order_brl".split())
for state, g in sorted(groups.items(), key=lambda p: (-sum(p[1]["late"]), p[0])):
    n, late = len(g["late"]), sum(g["late"])
    benefit = late * REDUCTION_PCT * BENEFIT_CENTS / 10000
    cost = n * COST_CENTS / 100
    writer.writerow([state, n, late, round(100 * late / n, 4), n >= MIN_ORDERS,
                     len(g["ratings"]), average(g["ratings"]), len(g["handoff"]),
                     average(g["handoff"]), len(g["transit"]), average(g["transit"]),
                     late * REDUCTION_PCT / 100, f"{benefit:.2f}", f"{cost:.2f}",
                     f"{benefit - cost:.2f}", round(benefit / n, 4)])
