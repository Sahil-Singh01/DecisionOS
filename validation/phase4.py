"""From the project root: python validation/phase4.py SQL_BATCH_TSV DAX_CSV"""
import csv
import sys
from decimal import Decimal as D
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.stats import chi2_contingency

def read(path, sep=","):
    with open(path, encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f, delimiter=sep))

def write(name, rows):
    with open(Path("docs") / name, "w", newline="", encoding="utf8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)

def raw(name, cols):
    return pd.read_csv(f"data/raw/olist_{name}_dataset.csv", usecols=cols.split())

base = read("docs/mysql-reconciliation.csv")
py = {r["control"]: D(r["csv_value"]) for r in base}
sql = {r["control"]: D(r["mysql_value"]) for r in base}
bi = {r["control"]: D(r["desktop_dax"]) for r in read("docs/phase3-comparison.csv")}
results = []
def record(keys, source):
    for k in sorted(keys):
        values = [D(str(t[k])) for t in (py,sql,bi) if k in t]
        assert k in py and k in sql
        tol = D("0.00005001") if k in ("commercial","merch_aov","basket_aov") else D("0.00000001")
        if all(v == int(v) for v in values):
            tol = D(0)
        assert max(values)-min(values) <= tol, (k,values)
        result = "SQL + Python" if k not in bi else "Three-way"
        if k in ("commercial","merch_aov","basket_aov"):
            result += " (currency precision)"
        def show(t):
            return format(D(str(t[k])).normalize(),"f") if k in t else "N/A"
        results.append(dict(metric=k,python=show(py),mysql=show(sql),power_bi=show(bi),
                            tolerance=str(tol),agreement=result,evidence=source))

record(py,"Phases 1 and 3")
before=set(py)
sql.update({r["metric"]:D(r["reading"]) for r in read(sys.argv[1],"\t")})
bi.update({k.strip("[]"):D(v) for k,v in read(sys.argv[2])[0].items()})
for t in [py,sql]:
    t.update(response_mean=t["rating_sum"]/t["order_reviews_rows"],
             response_low_rate=t["low_responses"]/t["order_reviews_rows"],
             freight_share_all=t["freight"]/(t["merchandise"]+t["freight"]),
             placed_repeat_rate=t["placed_repeat"]/t["placed_buyers"],
             delivered_repeat_rate=t["delivered_repeat"]/t["delivered_buyers"],
             overall_gap=t["payments"]-t["merchandise"]-t["freight"])
    assert t["overall_gap"]==t["matched_gap"]+t["payments_only"]-t["items_only"]

orders=raw("orders","order_id customer_id order_status order_purchase_timestamp order_delivered_customer_date order_estimated_delivery_date")
d=orders.loc[orders.order_status=="delivered"].copy()
for c in d.columns[3:]:
    d[c]=pd.to_datetime(d[c])
d=d.merge(raw("customers","customer_id customer_state"),on="customer_id",validate="m:1",how="left")
items=raw("order_items","order_id product_id seller_id price freight_value")
for k in ["price","freight_value"]:
    items[k]=(items[k]*100).round().astype("int64")
b=items.merge(d,on="order_id",validate="m:1")
products=raw("products","product_id product_category_name").merge(
    pd.read_csv("data/raw/product_category_name_translation.csv"),how="left",validate="m:1")
products["category"]=products.product_category_name_english.fillna(products.product_category_name).fillna("Uncategorized")
b=b.merge(products[["product_id","category"]],how="left",validate="m:1")
seller="53243585a1d6dc2643021fd1853d8905"
for scope,mask in dict(month=b.order_purchase_timestamp.dt.to_period("M")=="2017-04",state=b.customer_state=="SP",
                       category=b.category=="watches_gifts",seller=b.seller_id==seller).items():
    part=b[mask]
    py[scope+"_orders"]=part.order_id.nunique()
    py[scope+"_price"]=D(int(part.price.sum()))/100
    py[scope+"_freight"]=D(int(part.freight_value.sum()))/100
for key,col,target in [("category_rank","category","watches_gifts"),("seller_rank","seller_id",seller)]:
    py[key]=int(b.groupby(col).price.sum().rank(method="dense",ascending=False)[target])
m,f,n=py["delivered_merchandise"],py["delivered_freight"],py["delivered_item_orders"]
secs=(d.order_delivered_customer_date-d.order_purchase_timestamp).dt.total_seconds()
secs=secs[secs>=0]
py.update(merch_aov=m/n,basket_aov=(m+f)/n,freight_to_price=f/m,freight_share=f/(m+f),
          duration_n=len(secs),duration_mean=secs.mean()/86400,duration_median=secs.median()/86400,
          whole_hour_mean=(secs//3600).mean()/24,commercial=m*D("1.10")*D("0.95"))

reviews=raw("order_reviews","order_id review_score")
ratings=reviews[reviews.review_score.between(1,5)].groupby("order_id").review_score.mean()
eligible=d.dropna(subset=["order_delivered_customer_date","order_estimated_delivery_date"])
stats=[]
hist=read("outputs/delivery_and_reviews.csv")
for mode in ["timestamp","calendar"]:
    a,p=eligible.order_delivered_customer_date,eligible.order_estimated_delivery_date
    late=a>p if mode=="timestamp" else a.dt.normalize()>p.dt.normalize()
    assert len(eligible)==py["eligible"] and late.sum()==py[mode+"_late"]
    avoided=D(int(late.sum()))*D("0.20")
    py[mode+"_net"]=avoided*8-D(len(eligible))*D("0.50")
    groups=[]
    for flag,label in [(False,"ontime"),(True,"late")]:
        scores=eligible.loc[late==flag,"order_id"].map(ratings).dropna().to_numpy()
        groups.append(scores)
        prefix=mode+"_"+label
        py[prefix+"_n"],py[prefix+"_mean"],py[prefix+"_low"]=len(scores),scores.mean(),int((scores<=2).sum())
        if mode=="timestamp":
            old=next(r for r in hist if r["late"]==str(flag))
            assert len(scores)==int(old["orders"]) and abs(scores.mean()-float(old["average_review"]))<1e-10
            assert abs((scores<=2).mean()-float(old["low_review_rate"]))<1e-10
    on,lt=groups
    rng=np.random.default_rng(42)
    boot=[lt[rng.integers(0,len(lt),len(lt))].mean()-on[rng.integers(0,len(on),len(on))].mean() for _ in range(1000)]
    lo,hi=np.quantile(boot,[.025,.975])
    x,pval,df,exp=chi2_contingency([[(g>2).sum(),(g<=2).sum()] for g in groups])
    stats.append(dict(mode=mode,reviewed=len(on)+len(lt),late_minus_ontime=lt.mean()-on.mean(),
        ci_low=lo,ci_high=hi,late_low_rate=(lt<=2).mean(),ontime_low_rate=(on<=2).mean(),
        chi_square=x,df=df,min_expected=exp.min(),p_value=pval if pval else "<1e-300",
        modelled_avoided=avoided,modelled_late_rate=(D(int(late.sum()))-avoided)/len(eligible),net_brl=py[mode+"_net"]))
assert set(py)==set(sql) and set(bi)<=set(py)
assert len(bi)==69
record(set(py)-before,"Phase 4")
write("phase4-matrix.csv",results)
write("phase4-sensitivity.csv",stats)
print(len(results),len(bi))
