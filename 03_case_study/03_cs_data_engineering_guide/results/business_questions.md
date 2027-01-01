# Business questions

Created by `src/04_run_queries.py`. Sales are excluding tax. The queries are in `src/sql/queries`.

## 1a. Sales, quantity and profit by fiscal year

Fiscal years start on 1 November. 2013 and 2016 are part years.

| fiscal_year | first_sale | last_sale | quantity | sales | profit | profit_margin_pct |
| --- | --- | --- | --- | --- | --- | --- |
| 2013 | 2013-01-01 | 2013-10-31 | 2013906 | 38373718.70 | 19143873.90 | 49.9 |
| 2014 | 2013-11-01 | 2014-10-31 | 2526510 | 48879106.25 | 24283242.45 | 49.7 |
| 2015 | 2014-11-01 | 2015-10-31 | 2723924 | 53827320.95 | 26815310.85 | 49.8 |
| 2016 | 2015-11-02 | 2016-06-01 | 1686404 | 31184015.80 | 15488263.20 | 49.7 |

Query: `01a_sales_by_fiscal_year.sql`

## 1b. Sales, quantity and profit by month

June 2016 holds only the three made-up invoices from the second batch.

| fiscal_year | fiscal_month | year_month | quantity | sales | profit |
| --- | --- | --- | --- | --- | --- |
| 2013 | 3 | 2013-01 | 193271 | 3770410.85 | 1890687.80 |
| 2013 | 4 | 2013-02 | 142120 | 2776786.20 | 1383023.30 |
| 2013 | 5 | 2013-03 | 207486 | 3870505.30 | 1933679.05 |
| 2013 | 6 | 2013-04 | 212995 | 4059606.85 | 2011957.20 |
| 2013 | 7 | 2013-05 | 230725 | 4417965.55 | 2231604.45 |
| 2013 | 8 | 2013-06 | 213468 | 4069036.20 | 2003843.25 |
| 2013 | 9 | 2013-07 | 232599 | 4381767.45 | 2177622.75 |
| 2013 | 10 | 2013-08 | 192199 | 3495991.00 | 1735165.70 |
| 2013 | 11 | 2013-09 | 190567 | 3779040.85 | 1893782.75 |
| 2013 | 12 | 2013-10 | 198476 | 3752608.45 | 1882507.65 |
| 2014 | 1 | 2013-11 | 194290 | 3697461.90 | 1836923.30 |
| 2014 | 2 | 2013-12 | 193461 | 3636007.40 | 1787555.05 |
| 2014 | 3 | 2014-01 | 216337 | 4067538.00 | 2045397.60 |
| 2014 | 4 | 2014-02 | 182103 | 3470209.20 | 1723582.20 |
| 2014 | 5 | 2014-03 | 196451 | 3861928.75 | 1902807.75 |
| 2014 | 6 | 2014-04 | 209020 | 4095234.65 | 2027121.10 |
| 2014 | 7 | 2014-05 | 239381 | 4590639.10 | 2273988.65 |
| 2014 | 8 | 2014-06 | 223182 | 4266644.10 | 2133969.75 |
| 2014 | 9 | 2014-07 | 248966 | 4786301.05 | 2391625.15 |
| 2014 | 10 | 2014-08 | 194525 | 4085489.60 | 2009714.10 |
| 2014 | 11 | 2014-09 | 199954 | 3882968.85 | 1939203.40 |
| 2014 | 12 | 2014-10 | 228840 | 4438683.65 | 2211354.40 |
| 2015 | 1 | 2014-11 | 195892 | 4018967.45 | 1987334.15 |
| 2015 | 2 | 2014-12 | 232750 | 4364882.80 | 2182364.20 |
| 2015 | 3 | 2015-01 | 217931 | 4401699.25 | 2228239.60 |
| 2015 | 4 | 2015-02 | 203070 | 4195319.25 | 2112629.50 |
| 2015 | 5 | 2015-03 | 236872 | 4528131.65 | 2245233.95 |
| 2015 | 6 | 2015-04 | 253471 | 5073264.75 | 2530376.70 |
| 2015 | 7 | 2015-05 | 223741 | 4480730.55 | 2220597.65 |
| 2015 | 8 | 2015-06 | 223838 | 4515840.45 | 2225717.80 |
| 2015 | 9 | 2015-07 | 266768 | 5155672.00 | 2582126.75 |
| 2015 | 10 | 2015-08 | 204532 | 3938163.40 | 1962927.75 |
| 2015 | 11 | 2015-09 | 231852 | 4662600.00 | 2302806.30 |
| 2015 | 12 | 2015-10 | 233207 | 4492049.40 | 2234956.50 |
| 2016 | 1 | 2015-11 | 220911 | 4089208.50 | 2067029.60 |
| 2016 | 2 | 2015-12 | 224073 | 4458811.25 | 2244958.55 |
| 2016 | 3 | 2016-01 | 250297 | 4447705.95 | 2225355.10 |
| 2016 | 4 | 2016-02 | 216618 | 4005616.85 | 1975672.45 |
| 2016 | 5 | 2016-03 | 252408 | 4645254.00 | 2303563.60 |
| 2016 | 6 | 2016-04 | 251945 | 4563666.10 | 2226725.85 |
| 2016 | 7 | 2016-05 | 270036 | 4970932.65 | 2443448.55 |
| 2016 | 8 | 2016-06 | 116 | 2820.50 | 1509.50 |

Query: `01b_sales_by_month.sql`

## 2a. Top 10 products by sales, with their rank by profit

| stock_item_name | quantity | sales | profit | sales_rank | profit_rank |
| --- | --- | --- | --- | --- | --- |
| Air cushion machine (Blue) | 5849 | 11107251.00 | 4439391.00 | 1 | 2 |
| 32 mm Anti static bubble wrap (Blue) 50m | 60820 | 6386100.00 | 3527560.00 | 2 | 3 |
| 10 mm Anti static bubble wrap (Blue) 50m | 63930 | 6329070.00 | 3452220.00 | 3 | 4 |
| 20 mm Double sided bubble wrap 50m | 57540 | 6214320.00 | 5293680.00 | 4 | 1 |
| 32 mm Double sided bubble wrap 50m | 55270 | 6190240.00 | 2929310.00 | 5 | 5 |
| 10 mm Double sided bubble wrap 50m | 56600 | 5943000.00 | 2773400.00 | 6 | 6 |
| 20 mm Anti static bubble wrap (Blue) 50m | 56820 | 5795640.00 | 2670540.00 | 7 | 7 |
| 32 mm Anti static bubble wrap (Blue) 20m | 60420 | 2900160.00 | 1510500.00 | 8 | 8 |
| Void fill 400 L bag (White) 400L | 57430 | 2871500.00 | 1378320.00 | 9 | 9 |
| 20 mm Anti static bubble wrap (Blue) 20m | 54860 | 2468700.00 | 1316640.00 | 10 | 11 |

Query: `02a_top_products.sql`

## 2b. Sales and profit by product group

A product can be in several groups, so do not add these rows together.

| stock_group_name | products_sold | sales | profit | profit_margin_pct |
| --- | --- | --- | --- | --- |
| Packaging Materials | 67 | 100666357.05 | 51664820.25 | 51.3 |
| Clothing | 74 | 46441344.00 | 21929456.50 | 47.2 |
| Computing Novelties | 83 | 37403074.45 | 21977421.95 | 58.8 |
| Novelty Items | 91 | 34880812.65 | 12524429.15 | 35.9 |
| T-Shirts | 26 | 28466856.00 | 16587696.00 | 58.3 |
| Toys | 21 | 15077727.00 | 6245161.50 | 41.4 |
| Furry Footwear | 24 | 5134492.00 | 3766380.50 | 73.4 |
| USB Novelties | 14 | 4724985.45 | 2908387.45 | 61.6 |
| Mugs | 42 | 3172273.00 | 2074178.50 | 65.4 |

Query: `02b_product_groups.sql`

## 3a. Top 10 customers by sales

Grouped by customer_id, so all versions of a customer count as one.

| customer_id | customer_name | invoices | sales | share_of_sales_pct |
| --- | --- | --- | --- | --- |
| 149 | Tailspin Toys (Inguadona, MN) | 126 | 381585.35 | 0.22 |
| 132 | Tailspin Toys (Minidoka, ID) | 125 | 371822.30 | 0.22 |
| 977 | Mauno Laurila | 115 | 369058.30 | 0.21 |
| 580 | Wingtip Toys (Sarversville, PA) | 136 | 365427.00 | 0.21 |
| 954 | Nasrin Omidzadeh | 124 | 361939.75 | 0.21 |
| 14 | Tailspin Toys (Long Meadow, MD) | 117 | 360901.50 | 0.21 |
| 964 | Ingrida Zeltina | 135 | 359859.45 | 0.21 |
| 472 | Wingtip Toys (San Jacinto, CA) | 125 | 355293.35 | 0.21 |
| 996 | Laszlo Gardenier | 108 | 354680.80 | 0.21 |
| 841 | Camille Authier | 120 | 353499.15 | 0.21 |

Query: `03a_top_customers.sql`

## 3b. Sales by customer category

Uses the category each customer had at the time of the sale.

| customer_category | customers | sales | share_of_sales_pct | sales_per_customer |
| --- | --- | --- | --- | --- |
| Novelty Shop | 459 | 123220328.30 | 71.5 | 268453.87 |
| Supermarket | 58 | 14360495.80 | 8.3 | 247594.76 |
| Gift Store | 48 | 11683984.60 | 6.8 | 243416.35 |
| Computer Store | 51 | 11560346.80 | 6.7 | 226673.47 |
| Corporate | 47 | 11436874.20 | 6.6 | 243337.75 |
| Wholesaler | 1 | 2132.00 | 0.0 | 2132.0 |

Query: `03b_customer_categories.sql`

## 4a. Sales and profit by sales territory

| sales_territory | customers | sales | profit | sales_per_customer |
| --- | --- | --- | --- | --- |
| Southeast | 146 | 38265536.25 | 18995158.15 | 262092.71 |
| Mideast | 98 | 25758309.30 | 12843350.00 | 262839.89 |
| Southwest | 93 | 23924720.30 | 11922901.75 | 257255.06 |
| Plains | 87 | 23309625.85 | 11598304.65 | 267926.73 |
| Great Lakes | 77 | 20153233.85 | 10046782.10 | 261730.31 |
| Far West | 76 | 19879592.80 | 9923891.70 | 261573.59 |
| Rocky Mountain | 43 | 11076949.95 | 5493609.45 | 257603.49 |
| New England | 33 | 7696054.80 | 3813022.75 | 233213.78 |
| External | 10 | 2200138.60 | 1093669.85 | 220013.86 |

Query: `04a_sales_by_territory.sql`

## 4b. Top 10 states or provinces by sales

| state_province | customers | sales | profit | sales_per_customer |
| --- | --- | --- | --- | --- |
| Texas | 46 | 11957764.15 | 5965592.00 | 259951.39 |
| Pennsylvania | 37 | 9783132.70 | 4915138.00 | 264408.99 |
| California | 33 | 8831110.45 | 4434686.05 | 267609.41 |
| New York | 35 | 8772199.75 | 4371937.70 | 250634.28 |
| Florida | 21 | 5787315.30 | 2864044.80 | 275586.44 |
| Ohio | 21 | 5660985.60 | 2785127.20 | 269570.74 |
| Minnesota | 19 | 5045973.45 | 2498576.10 | 265577.55 |
| New Jersey | 18 | 5031679.95 | 2481739.00 | 279537.78 |
| Missouri | 18 | 4877587.05 | 2443205.10 | 270977.06 |
| New Mexico | 18 | 4686447.30 | 2312902.50 | 260358.18 |

Query: `04b_sales_by_state.sql`

## 4c. Top 10 cities by sales

Grouped by city_key, because different states have cities with the same name.

| city_name | state_province | sales_territory | customers | sales | profit |
| --- | --- | --- | --- | --- | --- |
| Sinclair | Wyoming | Rocky Mountain | 2 | 564498.70 | 288943.40 |
| Teutopolis | Illinois | Great Lakes | 2 | 556173.15 | 268520.65 |
| East Fultonham | Ohio | Great Lakes | 2 | 546914.25 | 280544.80 |
| Akhiok | Alaska | Far West | 2 | 542733.20 | 259554.30 |
| Cherry Grove Beach | South Carolina | Southeast | 2 | 526621.15 | 257902.75 |
| Rockwall | Texas | Southwest | 2 | 506933.10 | 253225.35 |
| Inguadona | Minnesota | Plains | 1 | 381585.35 | 189277.45 |
| Minidoka | Idaho | Rocky Mountain | 1 | 371822.30 | 185432.55 |
| North Eaton | Ohio | Great Lakes | 1 | 369058.30 | 172559.80 |
| Sarversville | Pennsylvania | Mideast | 1 | 365427.00 | 188919.75 |

Query: `04c_sales_by_city.sql`

## 5. Orders and sales by salesperson

Orders and sales are totalled separately first. Joining the two fact tables directly would repeat rows and inflate the totals.

| full_name | orders | order_value | average_order_value | sales | profit |
| --- | --- | --- | --- | --- | --- |
| Archer Lamble | 7532 | 18551146.95 | 2462.98 | 17944098.45 | 8954101.55 |
| Kayla Woodcock | 7474 | 18107095.00 | 2422.68 | 17566878.40 | 8728969.30 |
| Hudson Onslow | 7281 | 17815605.10 | 2446.86 | 17315102.70 | 8672342.65 |
| Taj Shand | 7371 | 17812364.60 | 2416.55 | 17294616.50 | 8613502.60 |
| Sophia Hinton | 7350 | 17768517.25 | 2417.49 | 17280407.45 | 8536976.50 |
| Hudson Hollinworth | 7401 | 17718486.25 | 2394.07 | 17136180.65 | 8549912.50 |
| Lily Code | 7268 | 17612639.80 | 2423.31 | 17092680.90 | 8529973.70 |
| Jack Potter | 7387 | 17621145.20 | 2385.43 | 17072518.40 | 8505753.45 |
| Amy Trefl | 7276 | 17329344.05 | 2381.71 | 16781811.25 | 8343123.90 |
| Anthony Grosse | 7258 | 17300752.70 | 2383.68 | 16779867.00 | 8296034.25 |

Query: `05_salespeople.sql`

## 6. Share of ordered quantity that was later invoiced, by the year of the order

| fiscal_year | quantity_ordered | quantity_invoiced | quantity_not_invoiced | invoiced_pct |
| --- | --- | --- | --- | --- |
| 2013 | 2072962 | 2034892 | 38070 | 98.16 |
| 2014 | 2625337 | 2540605 | 84732 | 96.77 |
| 2015 | 2853808 | 2716674 | 137134 | 95.19 |
| 2016 | 1758913 | 1658573 | 100340 | 94.3 |
| All years | 9311020 | 8950744 | 360276 | 96.13 |

Query: `06_ordered_vs_invoiced.sql`

## 7. Days from order to invoice, for orders that were invoiced

Each order counts once, however many lines it has.

| order_type | orders | average_days | median_days | longest_days | same_day_pct | over_30_days |
| --- | --- | --- | --- | --- | --- | --- |
| All invoiced orders | 70513 | 4.31 | 0.0 | 1116 | 93.7 | 1484 |
| Complete order | 58759 | 0.0 | 0.0 | 1 | 100.0 | 0 |
| Order with items missing | 7296 | 0.06 | 0.0 | 269 | 99.9 | 2 |
| Backorder | 4216 | 69.21 | 7.0 | 1116 | 0.0 | 1414 |
| Backorder with items missing again | 242 | 47.47 | 5.0 | 580 | 0.0 | 68 |

Query: `07_days_to_invoice.sql`

## 8a. Business impact of backorders

When items are missing, they move to a new order, the backorder.

| all_orders | orders_with_missing_items | missing_items_pct | backordered_quantity | backordered_value | share_of_order_value_pct | backorders_not_invoiced | value_not_invoiced |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 73598 | 7538 | 10.2 | 646708 | 9537721.10 | 5.4 | 3080 | 5354719.20 |

Query: `08a_backorder_impact.sql`

## 8b. Top 10 products by backordered value

| stock_item_name | backorders | backordered_quantity | backordered_value |
| --- | --- | --- | --- |
| Tape dispenser (Red) | 881 | 53030 | 1696960.00 |
| "The Gu" red shirt XML tag t-shirt (White) 5XL | 927 | 65256 | 1174608.00 |
| "The Gu" red shirt XML tag t-shirt (Black) 4XL | 890 | 64308 | 1157544.00 |
| "The Gu" red shirt XML tag t-shirt (Black) XL | 859 | 64152 | 1154736.00 |
| "The Gu" red shirt XML tag t-shirt (White) XS | 870 | 63912 | 1150416.00 |
| "The Gu" red shirt XML tag t-shirt (White) M | 873 | 63360 | 1140480.00 |
| "The Gu" red shirt XML tag t-shirt (White) XXS | 847 | 61356 | 1104408.00 |
| Black and orange glass with care despatch tape 48mmx75m | 785 | 112944 | 417892.80 |
| Shipping carton (Brown) 305x305x305mm | 553 | 85175 | 298112.50 |
| Air cushion machine (Blue) | 2 | 17 | 32283.00 |

Query: `08b_backordered_products.sql`

## 8c. The 10 orders with the most valuable missing items

| order_id | order_date | customer_name | backorder_order_id | missing_value | backorder_days_to_invoice |
| --- | --- | --- | --- | --- | --- |
| 491 | 2013-01-09 | Tailspin Toys (Malott, WA) | 512 | 17091.00 | 1 |
| 440 | 2013-01-08 | Wingtip Toys (Lake Ronkonkoma, NY) | 458 | 15192.00 | 1 |
| 11 | 2013-01-01 | Wingtip Toys (Lynne, FL) | 53 | 11988.00 | 1 |
| 3 | 2013-01-01 | Tailspin Toys (Tomnolen, MS) | 47 | 11020.00 | 1 |
| 260 | 2013-01-04 | Tailspin Toys (Airport Drive, MO) | 276 | 10800.00 | 3 |
| 19 | 2013-01-01 | Seo-yun Paik | 59 | 8949.60 | 1 |
| 284 | 2013-01-05 | Wingtip Toys (Sarversville, PA) | 320 | 8640.00 | 2 |
| 41 | 2013-01-01 | Elina Kaleja | 76 | 6420.00 | 1 |
| 1 | 2013-01-01 | Aakriti Byrraju | 45 | 5600.00 | 1 |
| 36169 | 2014-10-17 | Fabrice Cloutier | 36214 | 5360.00 |  |

Query: `08c_largest_backorders.sql`

## 9. How tracked customer attributes changed over time

These changes come from the made-up second batch.

| customer_id | customer_name | changed_on | old_category | new_category | old_buying_group | new_buying_group | old_credit_limit | new_credit_limit |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 831 | Bhaavan Rai | 2016-06-01 | Corporate | Wholesaler | N/A | N/A | 3885.00 | 3885.00 |
| 910 | Elina Kaleja | 2016-06-01 | Gift Store | Gift Store | N/A | Tailspin Toys | 1200.00 |  |
| 975 | Prabodh Nair | 2016-06-01 | Novelty Shop | Novelty Shop | N/A | N/A | 3000.00 | 5000.00 |

Query: `09_customer_changes.sql`

## 10. Customer attributes at the time of each sale, before and after a change

Shows the last two invoices before each change, and the first one after it.

| customer_name | invoice_id | invoice_date | sales | customer_key | category_at_sale | buying_group_at_sale | credit_limit_at_sale | change |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bhaavan Rai | 67592 | 2016-04-15 | 134.00 | 101 | Corporate | N/A | 3885.00 | Before |
| Bhaavan Rai | 69988 | 2016-05-24 | 2132.00 | 101 | Corporate | N/A | 3885.00 | Before |
| Bhaavan Rai | 70511 | 2016-06-01 | 2132.00 | 665 | Wholesaler | N/A | 3885.00 | After |
| Elina Kaleja | 69170 | 2016-05-11 | 1728.00 | 228 | Gift Store | N/A | 1200.00 | Before |
| Elina Kaleja | 70435 | 2016-05-31 | 370.50 | 228 | Gift Store | N/A | 1200.00 | Before |
| Elina Kaleja | 70512 | 2016-06-01 | 370.50 | 664 | Gift Store | Tailspin Toys |  | After |
| Prabodh Nair | 69717 | 2016-05-19 | 2511.00 | 604 | Novelty Shop | N/A | 3000.00 | Before |
| Prabodh Nair | 70463 | 2016-05-31 | 318.00 | 604 | Novelty Shop | N/A | 3000.00 | Before |
| Prabodh Nair | 70513 | 2016-06-01 | 318.00 | 666 | Novelty Shop | N/A | 5000.00 | After |

Query: `10_attributes_at_time_of_sale.sql`
