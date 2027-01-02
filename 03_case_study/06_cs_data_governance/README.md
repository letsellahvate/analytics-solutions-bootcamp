# Olist data governance

**Can we trust the data behind the dashboard? Yes.** 99.5% of the 550,688 records passed my checks. The other 2,483 are in quarantine and don't reach the operations dashboard. Removing them lowers sales by only 0.17%.

This project rebuilds my [Module 4 dashboard](../04_cs02_business_intelligence/) in Databricks. The difference is that the data is now checked before anyone uses it.

## Where to find things

| Required output | File |
|---|---|
| Databricks pipeline | [notebooks](notebooks/) |
| Data quality rules | [docs/data_quality_rules.md](docs/data_quality_rules.md) |
| Data model | [docs/data_model.md](docs/data_model.md) |
| Architecture | [docs/architecture.md](docs/architecture.md) |
| Dashboard files | [dashboards](dashboards/) |
| Dashboard pictures | [screenshots](screenshots/) |

## Dashboards

**Data quality:** [Can we trust the data?](screenshots/6_can_we_trust_the_data.png), [Rules](screenshots/7_rules.png), [Quarantined records](screenshots/8_quarantined_records.png)

![Data quality dashboard](screenshots/6_can_we_trust_the_data.png)

**Operations:** [Overview](screenshots/1_overview.png), [Customers](screenshots/2_customers.png), [Products and sellers](screenshots/3_products_and_sellers.png), [Delivery](screenshots/4_delivery.png), [Reviews](screenshots/5_reviews.png)

![Operations dashboard](screenshots/1_overview.png)

## How it works

1. [01_raw](notebooks/01_raw.sql) loads the files without changing them.
2. [02_profiling](notebooks/02_profiling.sql) looks for missing, repeated and strange values.
3. [03_quality_rules](notebooks/03_quality_rules.sql) lists the 38 rules.
4. [04_quality_checks](notebooks/04_quality_checks.sql) checks every record and splits them into valid and quarantine.
5. [05_model](notebooks/05_model.sql) builds the facts and dimensions from valid records only.
6. [06_semantic_layer](notebooks/06_semantic_layer.sql) makes two simple views for the dashboard.
7. [07_final_checks](notebooks/07_final_checks.sql) runs 16 tests on the pipeline. If one fails, the run stops.

## Data quality approach

I looked at the data first, then wrote the rules. For each rule I asked: **would this problem make a dashboard number wrong?**

- **Yes: quarantine (30 rules).** Example: an order that was shipped before it was bought.
- **No: warning (8 rules).** Example: a product with no category. The sale is still real, so I keep it and show the category as Unknown.

| Table | Checked | Quarantined | Pass rate |
|---|---|---|---|
| Reviews | 99,224 | 1,824 | 98.16% |
| Order items | 112,650 | 245 | 99.78% |
| Payments | 103,886 | 214 | 99.79% |
| Orders | 99,441 | 200 | 99.80% |
| Customers | 99,441 | 0 | 100% |
| Products | 32,951 | 0 | 100% |
| Sellers | 3,095 | 0 | 100% |

The biggest problem is reviews. 1,603 review rows share a review ID with another order, so we can't tell which order the review is about.

## What happens to quarantined records

They are never deleted or fixed by guessing. The `quarantine` table keeps the original record, its ID, the rules it failed, how many, and which file it came from.

If an order is quarantined, its items, payments and review are too. This way, we never show half an order.

Here is how the dashboard changed (January 2017 to August 2018):

| | Before the checks | After the checks | Change |
|---|---|---|---|
| Orders | 97,905 | 97,712 | -0.20% |
| Sales | R$ 13,449,530 | R$ 13,426,001 | -0.17% |
| Late deliveries | 6.79% | 6.80% | almost the same |
| Average review | 4.089 | 4.093 | almost the same |

## Fact tables

- `fact_order`: one row is one order.
- `fact_order_item`: one row is one item in an order.

## Semantic layer

The operations dashboard reads only these two views. They have plain column names and the calculations are already done, so every chart uses the same definitions.

- `orders_report`: one row per order, for sales, customers, delivery and reviews.
- `order_items_report`: one row per item, for categories and sellers.

## Key metrics

| Metric | Meaning |
|---|---|
| Sales | Item prices, without freight. Canceled and unavailable orders are not counted |
| Orders | Orders that count as a sale |
| Average order | Sales ÷ orders |
| Customers | People who bought, counted once each |
| Late deliveries | Delivered after the estimated date, as a share of delivered orders |
| Low reviews | 1 or 2 stars, as a share of orders with a review |
| Pass rate | Valid records ÷ all records checked |

## Assumptions

- If an order has more than one valid review, the latest one counts.
- A missing delivery date is fine if the order has not been delivered yet.
- A parcel can be shipped before the payment is approved. This happened 1,359 times, so I made it a warning.
- Canceled and unavailable orders can have no items.

## Limitations

- The rules find values that don't make sense. They can't find a wrong value that looks normal.
- Every run replaces the old results, so there is no history of quality over time.
- The pass rate counts all tables together. Look at the results by table too.
- The short answer at the top of the quality dashboard is typed text. Someone must read the numbers again if the data changes.
- Olist's data ends in 2018, so this shows the past and not today.
- I left out the geolocation file because the dashboard only needs state and city.

## How to run it

You need a Databricks workspace, the [Databricks CLI](https://docs.databricks.com/dev-tools/cli/) and the [Olist files](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce).

1. Log in with `databricks auth login`.
2. Run the first two cells of `01_raw` to make the schemas and the `files` volume, then upload the CSV files there.
3. Run `databricks bundle deploy`, then `databricks bundle run olist_pipeline`.

To change a dashboard, edit `src/build_dashboards.py`, run it, and deploy again.

## AI use

I used Claude (an AI assistant) to help with the code and draft the answers. I reviewed the report before submitting it.
