# DecisionOS DAX measures

The 50 measures below use the original table and column names. See the [relationship map](../docs/mysql-mapping.md#semantic-model-and-filter-direction), [KPI definitions](../docs/kpi-definitions.md) and [dashboard gallery](../README.md#dashboard-tour) for context.

[Items (10)](#items) · [Orders (19)](#orders) · [Payments (1)](#payments) · [Products (6)](#products) · [Reviews (6)](#reviews) · [Scenario steps (3)](#scenario-steps) · [Sellers (5)](#sellers)

## Items

### Merchandise value

~~~dax
Merchandise value =
SUM ( Items[Price] )
~~~

### Delivered merchandise value

~~~dax
Delivered merchandise value =
CALCULATE ( [Merchandise value], KEEPFILTERS ( Orders[Order status] = "delivered" ) )
~~~

### Freight charged

~~~dax
Freight charged =
SUM ( Items[Freight] )
~~~

### Delivered average order value

~~~dax
Delivered average order value =
DIVIDE ( [Delivered merchandise value], [Delivered item orders] )
~~~

### Payment reconciliation gap

~~~dax
Payment reconciliation gap =
[Recorded payments] - [Merchandise value] - [Freight charged]
~~~

### Scenario merchandise value

~~~dax
Scenario merchandise value =
[Delivered merchandise value] * (1 + SELECTEDVALUE('Price change'[Percent],0)/100) * (1 + SELECTEDVALUE('Volume change'[Percent],0)/100)
~~~

### Scenario impact

~~~dax
Scenario impact =
[Scenario merchandise value] - [Delivered merchandise value]
~~~

### Items sold

~~~dax
Items sold =
COUNTROWS(Items)
~~~

### Item orders

~~~dax
Item orders =
DISTINCTCOUNT(Items[Order ID])
~~~

### Delivered item orders

~~~dax
Delivered item orders =
CALCULATE([Item orders], KEEPFILTERS(Orders[Order status]="delivered"))
~~~

## Orders

### Placed orders

~~~dax
Placed orders =
COUNTROWS(Orders)
~~~

### Buyers

~~~dax
Buyers =
DISTINCTCOUNT(Orders[Buyer ID])
~~~

### Repeat buyers

~~~dax
Repeat buyers =
COUNTROWS(FILTER(VALUES(Orders[Buyer ID]),CALCULATE([Placed orders])>1))
~~~

### Delivered orders

~~~dax
Delivered orders =
CALCULATE([Placed orders],KEEPFILTERS(Orders[Order status]="delivered"))
~~~

### Eligible deliveries

~~~dax
Eligible deliveries =
CALCULATE([Placed orders],KEEPFILTERS(Orders[Delivery timing] IN {"Late","On time"}))
~~~

### On-time deliveries

~~~dax
On-time deliveries =
CALCULATE([Placed orders],KEEPFILTERS(Orders[Delivery timing]="On time"))
~~~

### Cohort size

~~~dax
Cohort size =
CALCULATE([Buyers],REMOVEFILTERS('Calendar'),REMOVEFILTERS(Orders[Months since first purchase]),Orders[Months since first purchase]=0)
~~~

### On-time delivery rate

~~~dax
On-time delivery rate =
DIVIDE([On-time deliveries],[Eligible deliveries])
~~~

### Repeat buyer rate

~~~dax
Repeat buyer rate =
DIVIDE([Repeat buyers],[Buyers])
~~~

### Cohort retention

~~~dax
Cohort retention =
IF(HASONEVALUE(Orders[Cohort month]) && HASONEVALUE(Orders[Months since first purchase]),DIVIDE([Buyers],[Cohort size]))
~~~

### Freight share

~~~dax
Freight share =
DIVIDE([Freight charged],[Merchandise value]+[Freight charged])
~~~

### Delivered value MoM

~~~dax
Delivered value MoM =
VAR Prior = CALCULATE([Delivered merchandise value],DATEADD('Calendar'[Date],-1,MONTH)) RETURN IF(HASONEVALUE('Calendar'[Year month]) && MAX('Calendar'[Date]) <= CALCULATE(MAX(Orders[Purchase date]),REMOVEFILTERS()) && MIN('Calendar'[Date]) >= EOMONTH(CALCULATE(MIN(Orders[Purchase date]),REMOVEFILTERS()),1)+1,DIVIDE([Delivered merchandise value]-Prior,Prior))
~~~

### Median delivery days

~~~dax
Median delivery days =
MEDIAN(Orders[Delivery days])
~~~

### Average handoff days

~~~dax
Average handoff days =
AVERAGE(Orders[Handoff days])
~~~

### Average transit days

~~~dax
Average transit days =
AVERAGE(Orders[Carrier transit days])
~~~

### Orders by delivery date

~~~dax
Orders by delivery date =
CALCULATE([Delivered orders],USERELATIONSHIP('Calendar'[Date],Orders[Delivery date]))
~~~

### New buyers

~~~dax
New buyers =
VAR PeriodStart = MIN('Calendar'[Date])
VAR EarlierBuyers = CALCULATETABLE(VALUES(Orders[Buyer ID]), REMOVEFILTERS(Orders), 'Calendar'[Date] < PeriodStart)
RETURN COUNTROWS(EXCEPT(VALUES(Orders[Buyer ID]), EarlierBuyers))
~~~

### Late orders

~~~dax
Late orders =
CALCULATE([Placed orders], KEEPFILTERS(Orders[Delivery timing]="Late"))
~~~

### Average delivery days

~~~dax
Average delivery days =
AVERAGE(Orders[Delivery days])
~~~

## Payments

### Recorded payments

~~~dax
Recorded payments =
SUM(Payments[Amount])
~~~

## Products

### Category rank

~~~dax
Category rank =
IF(ISINSCOPE(Products[Category]) && NOT ISBLANK([Delivered merchandise value]),RANKX(ALLSELECTED(Products[Category]),[Delivered merchandise value],,DESC,DENSE))
~~~

### Category in Top N

~~~dax
Category in Top N =
IF(NOT ISBLANK([Category rank]) && [Category rank]<=SELECTEDVALUE('Top N'[Count],10),1)
~~~

### Category Pareto share

~~~dax
Category Pareto share =
VAR CurrentValue = [Delivered merchandise value] VAR Population = ADDCOLUMNS(ALLSELECTED(Products[Category]), "@Value", [Delivered merchandise value]) RETURN IF(ISINSCOPE(Products[Category]) && NOT ISBLANK(CurrentValue), DIVIDE(SUMX(FILTER(Population, [@Value]>=CurrentValue),[@Value]), SUMX(Population,[@Value])))
~~~

### Products sold

~~~dax
Products sold =
CALCULATE(DISTINCTCOUNT(Items[Product ID]), KEEPFILTERS(Orders[Order status]="delivered"))
~~~

### Sales share

~~~dax
Sales share =
DIVIDE([Delivered merchandise value], CALCULATE([Delivered merchandise value], ALLSELECTED(Products)))
~~~

### Top N share

~~~dax
Top N share =
VAR Leaders = TOPN(SELECTEDVALUE('Top N'[Count],10), VALUES(Products[Category]), [Delivered merchandise value], DESC)
RETURN DIVIDE(CALCULATE([Delivered merchandise value], Leaders), [Delivered merchandise value])
~~~

## Reviews

### Review responses

~~~dax
Review responses =
COUNTROWS(Reviews)
~~~

### Reviewed orders

~~~dax
Reviewed orders =
DISTINCTCOUNT(Reviews[Order ID])
~~~

### Average rating

~~~dax
Average rating =
AVERAGE(Reviews[Rating])
~~~

### Review coverage

~~~dax
Review coverage =
DIVIDE([Reviewed orders],[Placed orders])
~~~

### Low rating share

~~~dax
Low rating share =
DIVIDE(CALCULATE([Review responses],KEEPFILTERS(Reviews[Rating]<=2)),[Review responses])
~~~

### Category rating

~~~dax
Category rating =
CALCULATE([Average rating], KEEPFILTERS(TREATAS(VALUES(Items[Order ID]), Reviews[Order ID])))
~~~

## Scenario steps

### Scenario change

~~~dax
Scenario change =
DIVIDE([Scenario impact], [Delivered merchandise value])
~~~

### Scenario interpretation

~~~dax
Scenario interpretation =
VAR Delta = [Scenario change]
RETURN IF(ISBLANK(Delta), "No delivered value in scope",
    SWITCH(TRUE(), ABS(Delta)<0.00000001, "Matches baseline",
    FORMAT(ABS(Delta),"0.00%","pt-BR") & IF(Delta>0," above baseline"," below baseline")))
~~~

### Bridge value

~~~dax
Bridge value =
VAR BaseValue = [Delivered merchandise value]
VAR PriceEffect = BaseValue * SELECTEDVALUE('Price change'[Percent],0)/100
RETURN SWITCH(SELECTEDVALUE('Scenario steps'[Step]), "Baseline",BaseValue,"Price",PriceEffect,"Volume",[Scenario impact]-PriceEffect,[Scenario merchandise value])
~~~

## Sellers

### Seller rank

~~~dax
Seller rank =
IF(ISINSCOPE(Sellers[Seller ID]) && NOT ISBLANK([Delivered merchandise value]),RANKX(ALLSELECTED(Sellers[Seller ID]),[Delivered merchandise value],,DESC,DENSE))
~~~

### Seller in Top N

~~~dax
Seller in Top N =
IF(NOT ISBLANK([Seller rank]) && [Seller rank]<=SELECTEDVALUE('Top N'[Count],10),1)
~~~

### Seller on-time rate

~~~dax
Seller on-time rate =
VAR SellerOrders = VALUES(Items[Order ID]) RETURN CALCULATE([On-time delivery rate],TREATAS(SellerOrders,Orders[Order ID]))
~~~

### Seller contribution

~~~dax
Seller contribution =
DIVIDE([Delivered merchandise value], CALCULATE([Delivered merchandise value], ALLSELECTED(Sellers[Seller ID])))
~~~

### Top seller share

~~~dax
Top seller share =
VAR SellerValues = ADDCOLUMNS(VALUES(Sellers[Seller ID]), "@Sales", [Delivered merchandise value])
VAR Amounts = DISTINCT(SELECTCOLUMNS(SellerValues, "@Amount", [@Sales]))
VAR Cutoff = MINX(TOPN(SELECTEDVALUE('Top N'[Count],10), Amounts, [@Amount], DESC), [@Amount])
RETURN DIVIDE(SUMX(FILTER(SellerValues, [@Sales] >= Cutoff), [@Sales]), [Delivered merchandise value])
~~~
