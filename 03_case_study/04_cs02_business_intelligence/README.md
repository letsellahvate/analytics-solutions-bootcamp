# Olist marketplace dashboard

Module 4 case study, Analytics Solutions Bootcamp.

Olist connects small Brazilian sellers to online marketplaces. Its management has the raw data, but no single place to see how the business is doing. This dashboard shows sales, customers, products, delivery and reviews in one place.

- [Answers to the business questions](docs/business_questions.md)
- [Answers to the solution questions](docs/solution_questions.md)
- [Query results](results/query_results.md)

![Dashboard overview](screenshots/1_overview.png)

## Objectives

1. Show how sales and orders change over time.
2. Show who buys, what sells and which sellers matter most.
3. Find where deliveries are late and why.
4. Find what goes with low reviews.

## How to run it

You need Python 3.11. From this folder:

```bash
python -m venv env
source env/bin/activate
pip install -r requirements.txt

python src/build_model.py            # download the data, build and check the model
python src/run_analysis.py           # save the query results
python src/export_powerbi.py         # make the Excel file for Power BI
```

To see the dashboard, open `powerbi/olist_dashboard.pbix` in Power BI. The data is inside the file. If you don't have Power BI, there is a simpler version in the browser: `streamlit run dashboard/app.py`.

To rebuild it in Power BI, upload `powerbi/olist_model.xlsx` as a semantic model, apply `powerbi/model.tmdl` in TMDL view, and refresh. Then download the report as a `.pbix` and run `src/build_powerbi_report.py` to add the pages.

## Tools

| Part | Tool | Why |
|---|---|---|
| Data and model | DuckDB and SQL | Fast, and needs no server |
| Dashboard | Power BI | Common in business, and easy to filter and share. I used the browser version because Power BI Desktop is Windows only |
| Backup dashboard | Streamlit | Opens without a Power BI account |
| Steps | Python | Runs everything in order |

## Data preparation

I used 8 of the 9 Olist files. I left out geolocation because state and city were enough.

| What I found | What I did |
|---|---|
| `customer_id` is new for every order | Used `customer_unique_id` to count people and repeat buyers |
| Some orders have more than one review | Kept the latest one |
| Estimated delivery dates are saved as midnight | Compared dates only. Comparing times would show 8.1% late instead of 6.8% |
| Products with no category | Labelled them "unknown" |
| Two categories had no English name, and some had typos | Translated and fixed them |
| 775 orders have no items | Kept them in the status count, but not in sales |
| 8 delivered orders have no delivery date | Left them out of the delivery numbers |
| Very few orders before January 2017 and after August 2018 | Left those months out of the dashboard |

The raw files are never changed.

## Data model

```mermaid
erDiagram
    dim_customer ||--o{ fact_order : places
    dim_date ||--o{ fact_order : "purchase date"
    fact_order ||--o{ fact_order_item : contains
    dim_product ||--o{ fact_order_item : "is sold in"
    dim_seller ||--o{ fact_order_item : sells
```

| Table | One row is | Rows |
|---|---|---|
| `fact_order` | one order | 99,441 |
| `fact_order_item` | one item in an order | 112,650 |
| `dim_customer` | one person | 96,096 |
| `dim_product` | one product | 32,951 |
| `dim_seller` | one seller | 3,095 |
| `dim_date` | one day | 821 |

An order can have many items, payments and reviews. I reduced each of them to one row per order before joining, so nothing is counted twice. In Power BI, orders and items filter each other both ways, so late deliveries and reviews can be shown by category and seller. `build_model.py` runs 19 checks, including that sales, freight and payments match the raw files. If one fails, the old database is kept.

## Key metrics

| Metric | Definition |
|---|---|
| Sales | Product prices, without freight. Canceled and unavailable orders are not counted |
| Average order value | Sales ÷ orders |
| Repeat customer | A person with more than one order |
| Late delivery | Delivered after the estimated date, as a share of delivered orders |
| Low review | 1 or 2 stars |

The Power BI formulas are in [model.tmdl](powerbi/model.tmdl).

## Dashboard

You can filter by order date, customer state and product category. The filters stay the same when you change page. The short notes under the titles update with the filters, and orange marks a problem, such as a late rate above the overall rate.

| Page | What it shows |
|---|---|
| [Overview](screenshots/1_overview.png) | Monthly sales and orders, top categories, order status |
| [Customers](screenshots/2_customers.png) | Top states and cities, one-time and repeat customers |
| [Products and sellers](screenshots/3_products_and_sellers.png) | Top categories and sellers, how concentrated sales are |
| [Delivery](screenshots/4_delivery.png) | Late deliveries by month, place, category and seller |
| [Reviews](screenshots/5_reviews.png) | Scores, the effect of delays, other factors |

## Insights

**1. Late orders get much lower reviews.** Late orders average 2.3 stars, and on-time orders 4.3. Only 6.8% of orders are late, but they make up 33% of the low reviews. This matters because fixing a small group of orders could remove many bad reviews.

**2. Most delays happen after the seller ships.** In 72% of late orders, the seller handed the parcel over on time. In February and March 2018, late orders went up to 14% and 19%, while carrier time rose to about 13 days. This matters because pushing sellers alone won't fix it.

**3. Almost nobody buys again.** Only 3% of customers bought more than once. This matters because sales growth depends on always finding new customers.

## Recommendations

1. **Fix delivery in Rio de Janeiro first.** It has 13% of delivered orders but 23% of the late ones. Review the carriers there, and give longer delivery estimates until it improves.
2. **Plan extra carrier capacity before busy months.** In November 2017, orders rose 63% in one month and late deliveries went from 4% to 12%.
3. **Send a second-purchase offer about three to four weeks after the first order.** Half of the repeat customers came back within 28 days. Test it on a small group first.

## Assumptions and limitations

- The data shows what happens together, not what causes it. Late orders have lower reviews, but other things could also play a part.
- Customers who bought near the end of the data had less time to buy again, so the 3% repeat rate could be a bit low.
- There is no profit, cost or website visit data.
- Charts marked "100+ orders" can be empty when you filter to a small group. This avoids ranking on very few orders.
- Seller names are hidden, so the dashboard shows the first 8 characters of their ID.
- The data is from 2016 to 2018.

## Source

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), Kaggle.

## AI use

I used Claude (an AI assistant) to help build this dashboard and draft the written answers.
