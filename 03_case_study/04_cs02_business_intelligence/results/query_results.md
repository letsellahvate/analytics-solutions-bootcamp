# Query results

Made by `src/run_analysis.py`. Sales are in Brazilian reais (R$).

## 5.1 Overall KPIs

| orders | sales | average_order | median_order | average_with_freight | customers |
| --- | --- | --- | --- | --- | --- |
| 97905 | 13449529.68 | 137.37 | 86.90 | 160.19 | 94703 |

## 5.1 Orders and sales by month

| order_month | orders | sales |
| --- | --- | --- |
| 2017-01-01 | 787 | 120098.27 |
| 2017-02-01 | 1718 | 244959.35 |
| 2017-03-01 | 2617 | 368341.32 |
| 2017-04-01 | 2377 | 353842.98 |
| 2017-05-01 | 3640 | 503159.19 |
| 2017-06-01 | 3205 | 429916.61 |
| 2017-07-01 | 3946 | 492287.30 |
| 2017-08-01 | 4272 | 568245.79 |
| 2017-09-01 | 4227 | 621415.91 |
| 2017-10-01 | 4547 | 660179.62 |
| 2017-11-01 | 7421 | 1003862.14 |
| 2017-12-01 | 5618 | 742183.79 |
| 2018-01-01 | 7187 | 945456.29 |
| 2018-02-01 | 6624 | 837895.43 |
| 2018-03-01 | 7168 | 981051.06 |
| 2018-04-01 | 6919 | 993592.98 |
| 2018-05-01 | 6833 | 992871.75 |
| 2018-06-01 | 6145 | 863265.53 |
| 2018-07-01 | 6233 | 878044.27 |
| 2018-08-01 | 6421 | 848860.10 |

## 5.1 January to August, 2017 and 2018

| year | orders | sales |
| --- | --- | --- |
| 2017 | 22562 | 3080850.81 |
| 2018 | 53530 | 7341037.41 |

## 5.1 Order status

| status | orders | percent |
| --- | --- | --- |
| delivered | 96211 | 97.09 |
| shipped | 1097 | 1.11 |
| unavailable | 602 | 0.61 |
| canceled | 580 | 0.59 |
| processing | 299 | 0.3 |
| invoiced | 296 | 0.3 |
| created | 5 | 0.01 |
| approved | 2 | 0 |

## 5.2 Top states

| state | customers | orders | sales | percent_of_sales |
| --- | --- | --- | --- | --- |
| SP | 39648 | 41021 | 5150778.70 | 38.3 |
| RJ | 12200 | 12654 | 1802436.24 | 13.4 |
| MG | 11098 | 11457 | 1568855.98 | 11.7 |
| RS | 5213 | 5395 | 739357.46 | 5.5 |
| PR | 4805 | 4962 | 674867.55 | 5 |
| SC | 3493 | 3590 | 516340.22 | 3.8 |
| BA | 3240 | 3340 | 506214.78 | 3.8 |
| DF | 2051 | 2114 | 299842.68 | 2.2 |
| GO | 1927 | 1990 | 286886.07 | 2.1 |
| ES | 1946 | 2014 | 272614.34 | 2 |

## 5.2 Top cities

| city | state | customers | orders | sales |
| --- | --- | --- | --- | --- |
| sao paulo | SP | 14731 | 15257 | 1893086.01 |
| rio de janeiro | RJ | 6518 | 6771 | 979657.95 |
| belo horizonte | MG | 2631 | 2726 | 349414.68 |
| brasilia | DF | 2045 | 2105 | 299158.99 |
| curitiba | PR | 1442 | 1496 | 207590.98 |

## 5.2 One-time and repeat customers

| customer_type | customers | percent | orders | percent_of_sales | average_order | average_review | spend_per_customer |
| --- | --- | --- | --- | --- | --- | --- | --- |
| One-time | 91819 | 97 | 91819 | 94.4 | 138.33 | 4.11 | 138.33 |
| Repeat | 2884 | 3 | 6086 | 5.6 | 123.01 | 4.18 | 259.59 |

## 5.2 Days between first and second order

| customers | median_days | percent_within_a_day |
| --- | --- | --- |
| 2874 | 28 | 30.2 |

## 5.3 Top categories

| category | orders | sales | percent_of_sales |
| --- | --- | --- | --- |
| health_beauty | 8757 | 1251145.54 | 9.3 |
| watches_gifts | 5599 | 1194824.97 | 8.9 |
| bed_bath_table | 9394 | 1035485.07 | 7.7 |
| sports_leisure | 7656 | 977728.77 | 7.3 |
| computers_accessories | 6636 | 902922.70 | 6.7 |
| furniture_decor | 6373 | 721584.27 | 5.4 |
| housewares | 5838 | 625538.73 | 4.7 |
| cool_stuff | 3609 | 619724.39 | 4.6 |
| auto | 3863 | 585177.48 | 4.4 |
| garden_tools | 3500 | 479650.06 | 3.6 |

## 5.3 Highest and lowest sales per order by category (100+ orders)

| category | orders | sales_per_order |
| --- | --- | --- |
| computers | 181 | 1,231.84 |
| home_appliances_2 | 231 | 479 |
| agro_industry_and_commerce | 182 | 398.52 |
| musical_instruments | 620 | 302.88 |
| small_appliances | 622 | 302.1 |
| electronics | 2542 | 61.75 |
| food | 448 | 65.1 |
| food_drink | 225 | 67.2 |
| christmas_supplies | 127 | 69.2 |
| books_technical | 259 | 72.7 |

## 5.3 Top sellers

| seller_id | orders | sales | percent_of_sales |
| --- | --- | --- | --- |
| 4869f7a5dfa277a7dca6462dcf3b52b2 | 1131 | 229237.63 | 1.7 |
| 53243585a1d6dc2643021fd1853d8905 | 358 | 222776.05 | 1.7 |
| 4a3ca9315b744ce9f8e9374361493884 | 1804 | 200326.12 | 1.5 |
| fa1c13f2614d7b5c4749cbc52fecda94 | 584 | 192842.13 | 1.4 |
| 7c67e1448b00f6e969d365cea6b010ab | 982 | 187923.89 | 1.4 |

## 5.3 Share of sales from the top 20%

| kind | members | top_20_percent_share | top_10_share |
| --- | --- | --- | --- |
| categories | 74 | 76.3 | 62.4 |
| products | 32578 | 74.9 | 3.3 |
| sellers | 3029 | 82.5 | 13.2 |

## 5.4 Delivery time and late rate

| delivered | median_days | average_days | slowest_10_percent_over | average_promised | late_orders | late_percent | median_delay |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 96203 | 10.21 | 12.54 | 23.06 | 24.28 | 6531 | 6.79 | 7 |

## 5.4 Late rate by state (300+ orders)

| state | delivered | late_orders | late_percent | percent_of_all_late | percent_of_delivered |
| --- | --- | --- | --- | --- | --- |
| AL | 396 | 85 | 21.5 | 1.3 | 0.4 |
| MA | 713 | 125 | 17.5 | 1.9 | 0.7 |
| SE | 332 | 51 | 15.4 | 0.8 | 0.3 |
| PI | 475 | 66 | 13.9 | 1 | 0.5 |
| CE | 1273 | 176 | 13.8 | 2.7 | 1.3 |
| BA | 3253 | 396 | 12.2 | 6.1 | 3.4 |
| RJ | 12310 | 1495 | 12.1 | 22.9 | 12.8 |
| PA | 942 | 106 | 11.3 | 1.6 | 1 |
| ES | 1992 | 214 | 10.7 | 3.3 | 2.1 |
| PB | 516 | 54 | 10.5 | 0.8 | 0.5 |
| MS | 701 | 68 | 9.7 | 1 | 0.7 |
| PE | 1587 | 153 | 9.6 | 2.3 | 1.6 |
| RN | 470 | 44 | 9.4 | 0.7 | 0.5 |
| SC | 3537 | 291 | 8.2 | 4.5 | 3.7 |
| GO | 1950 | 128 | 6.6 | 2 | 2 |
| RS | 5327 | 325 | 6.1 | 5 | 5.5 |
| MT | 885 | 53 | 6 | 0.8 | 0.9 |
| DF | 2074 | 118 | 5.7 | 1.8 | 2.2 |
| MG | 11319 | 519 | 4.6 | 7.9 | 11.8 |
| SP | 40399 | 1817 | 4.5 | 27.8 | 42 |
| PR | 4903 | 199 | 4.1 | 3 | 5.1 |

## 5.4 Late rate by category (300+ orders)

| category | delivered | late_percent |
| --- | --- | --- |
| audio | 346 | 11.8 |
| home_comfort | 392 | 9.4 |
| baby | 2800 | 8.1 |
| office_furniture | 1248 | 8.1 |
| electronics | 2516 | 7.6 |

## 5.4 Late rate by seller (100+ orders)

| seller_id | delivered | late_percent | shipped_late_percent | average_review |
| --- | --- | --- | --- | --- |
| 06a2c3af7b3aee5d69171b0e14f0ee87 | 389 | 19 | 31.1 | 4.01 |
| 88460e8ebdecbfecb5f9601833981930 | 246 | 17.1 | 47.6 | 3.43 |
| 1ca7077d890b907f89be8c954a02686a | 108 | 16.7 | 50.9 | 2.39 |
| e5a3438891c0bfdb9394643f95273d8e | 216 | 15.7 | 17.6 | 3.99 |
| cd68562d3f44870c08922d380acae552 | 122 | 15.6 | 14.8 | 4.02 |

## 5.4 Late rate and time by month

| order_month | late_percent | seller_days | carrier_days | promised_days |
| --- | --- | --- | --- | --- |
| 2017-01-01 | 2.9 | 3.4 | 9.2 | 40.2 |
| 2017-02-01 | 3 | 3.6 | 9.5 | 32.5 |
| 2017-03-01 | 4.6 | 3.1 | 9.8 | 25.4 |
| 2017-04-01 | 6.6 | 3.7 | 11.2 | 28 |
| 2017-05-01 | 3 | 3 | 8.3 | 24.9 |
| 2017-06-01 | 3 | 3.1 | 8.9 | 24.7 |
| 2017-07-01 | 2.8 | 3.1 | 8.5 | 24 |
| 2017-08-01 | 2.9 | 3.1 | 8.1 | 24.1 |
| 2017-09-01 | 4.4 | 3.2 | 8.6 | 23.1 |
| 2017-10-01 | 4.2 | 3.4 | 8.4 | 23.7 |
| 2017-11-01 | 12.4 | 4.1 | 11.1 | 23.2 |
| 2017-12-01 | 7.5 | 3.7 | 11.7 | 28.3 |
| 2018-01-01 | 5.7 | 3.6 | 10.5 | 26.9 |
| 2018-02-01 | 14.1 | 3.6 | 13.4 | 25.2 |
| 2018-03-01 | 19 | 3.3 | 13 | 22.7 |
| 2018-04-01 | 4.5 | 2.8 | 8.7 | 24.3 |
| 2018-05-01 | 6.6 | 2.7 | 8.7 | 23.5 |
| 2018-06-01 | 1.2 | 2.6 | 6.7 | 28.4 |
| 2018-07-01 | 3.4 | 2.8 | 6.1 | 20.3 |
| 2018-08-01 | 6.2 | 2.5 | 5.2 | 15.8 |

## 5.4 Did the seller ship late?

| seller_shipped_late | delivered | late_orders | late_percent |
| --- | --- | --- | --- |
| False | 87621 | 4719 | 5.4 |
| True | 8581 | 1811 | 21.1 |

## 5.5 Review scores

| review_score | orders | percent |
| --- | --- | --- |
| 1 | 10417 | 10.7 |
| 2 | 3037 | 3.1 |
| 3 | 8028 | 8.3 |
| 4 | 18942 | 19.5 |
| 5 | 56754 | 58.4 |

## 5.5 Reviews by category (300+ reviews)

| category | reviews | average_review |
| --- | --- | --- |
| books_general_interest | 491 | 4.53 |
| luggage_accessories | 1015 | 4.37 |
| food | 436 | 4.33 |
| stationery | 2251 | 4.3 |
| office_furniture | 1239 | 3.65 |
| audio | 343 | 3.83 |
| home_comfort | 390 | 3.88 |
| home_construction | 481 | 3.99 |

## 5.5 Reviews by seller (100+ reviews)

| seller_id | reviews | average_review | late_percent |
| --- | --- | --- | --- |
| ac3508719a1d8f5b7614b798f70af136 | 100 | 4.64 | 2 |
| 289cdb325fb7e7f891c38608bf9e0962 | 109 | 4.59 | 1.8 |
| 12b9676b00f60f3b700e83af21824c0e | 132 | 4.55 | 0.8 |
| 1ca7077d890b907f89be8c954a02686a | 107 | 2.39 | 16.7 |
| 2eb70248d66e0e3ef83659f71b244378 | 184 | 2.79 | 11.2 |
| 710e3548e02bc1d2831dfc4f1b5b14d4 | 128 | 3.42 | 3.9 |

## 5.5 Reviews by delay

| delivery | reviews | average_review | low_review_percent |
| --- | --- | --- | --- |
| on time | 89182 | 4.29 | 9.2 |
| late 1-3 days | 1851 | 3.29 | 32.1 |
| late 4-7 days | 1748 | 2.1 | 67.7 |
| late 8+ days | 2779 | 1.7 | 79.3 |

## 5.5 All late orders compared with on time

| is_late | reviews | average_review | low_review_percent | percent_of_low_reviews |
| --- | --- | --- | --- | --- |
| False | 89182 | 4.29 | 9.2 | 67.4 |
| True | 6378 | 2.27 | 62.4 | 32.6 |

## 5.5 Other factors, on-time orders only

| orders_with | reviews | low_review_percent |
| --- | --- | --- |
| one seller | 87936 | 8.7 |
| more than one seller | 1246 | 46.9 |
| one item | 80174 | 7.5 |
| three or more items | 2092 | 29.2 |
| three or more items, one seller | 1780 | 25.3 |
| delivery in 7 days or less | 25867 | 7.4 |
| delivery over 21 days | 6735 | 15.4 |
