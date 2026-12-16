"""Compare batch-format mysql output from phase1_readonly.sql. No network access."""
import csv
import sys
from decimal import Decimal
from pathlib import Path

with Path("docs/csv-controls.csv").open(encoding="utf8") as f:
    expected = {row["control"]:Decimal(row["csv_value"]) for row in csv.DictReader(f)}
lines = Path(sys.argv[1]).read_text(encoding="utf-8-sig").splitlines()
start = lines.index("control\tmysql_value")+1
actual = {}
for line in lines[start:]:
    key,value = line.split("\t")
    if key in actual:
        raise ValueError("Duplicate result")
    actual[key] = Decimal(value)
if actual.keys() != expected.keys():
    raise ValueError("Missing or unexpected controls")
mismatches = 0
for key,value in expected.items():
    if actual[key] != value:
        print(key, "CSV",value,"MySQL",actual[key])
        mismatches += 1
print(len(expected),"controls,",mismatches,"differences")
sys.exit(bool(mismatches))
