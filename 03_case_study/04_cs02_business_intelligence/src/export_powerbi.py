"""Export the star schema to one Excel file for Power BI.

Only complete months (January 2017 to August 2018) are exported, so the numbers match the analysis.
"""
from pathlib import Path

import duckdb
import pandas as pd

PROJECT = Path(__file__).resolve().parent.parent
OUTPUT = PROJECT / "powerbi" / "olist_model.xlsx"
SCOPE = "order_month BETWEEN '2017-01-01' AND '2018-08-01'"

TABLES = {
    "fact_order": f"""
        SELECT order_id, customer_unique_id, purchased_at::DATE AS purchase_date, upper(status[1]) || status[2:] AS status,
            state, city, item_count, seller_count, freight::DOUBLE AS freight, review_score,
            is_sale::INT AS is_sale, is_delivered::INT AS is_delivered, is_late::INT AS is_late,
            seller_shipped_late::INT AS seller_shipped_late,
            round(delivery_days, 2) AS delivery_days, estimated_days, delay_days,
            CASE WHEN is_delivered THEN round(date_diff('hour', purchased_at, shipped_at) / 24.0, 2) END AS seller_days,
            CASE WHEN is_delivered THEN round(date_diff('hour', shipped_at, delivered_at) / 24.0, 2) END AS carrier_days,
            CASE WHEN NOT is_delivered THEN NULL WHEN delay_days <= 0 THEN '1. On time'
                WHEN delay_days <= 3 THEN '2. 1-3 days late' WHEN delay_days <= 7 THEN '3. 4-7 days late'
                ELSE '4. 8+ days late' END AS delay_group
        FROM fact_order WHERE {SCOPE} ORDER BY order_id""",
    "fact_order_item": f"""
        SELECT i.order_id, i.order_item_id, i.product_id, i.seller_id, i.price::DOUBLE AS price
        FROM fact_order_item i JOIN fact_order o USING (order_id) WHERE {SCOPE} ORDER BY 1, 2""",
    "dim_customer": f"""
        SELECT customer_unique_id, customer_type FROM dim_customer
        WHERE customer_unique_id IN (SELECT customer_unique_id FROM fact_order WHERE {SCOPE}) ORDER BY 1""",
    "dim_product": """
        SELECT product_id, upper(category[1]) || replace(category[2:], '_', ' ') AS category
        FROM dim_product ORDER BY 1""",
    "dim_seller": "SELECT seller_id, left(seller_id, 8) AS seller, state AS seller_state FROM dim_seller ORDER BY 1",
    "dim_date": """
        SELECT date, year, month_start, month_name, year * 100 + month AS month_sort
        FROM dim_date WHERE date BETWEEN '2017-01-01' AND '2018-08-31' ORDER BY 1""",
}

with duckdb.connect(str(PROJECT / "olist.duckdb"), read_only=True) as con, pd.ExcelWriter(
    OUTPUT, engine="xlsxwriter", date_format="yyyy-mm-dd", datetime_format="yyyy-mm-dd"
) as writer:
    for name, sql in TABLES.items():
        data = con.sql(sql).df()
        data.to_excel(writer, sheet_name=name, index=False)
        # A named Excel table is easier for Power BI to recognise.
        writer.sheets[name].add_table(0, 0, len(data), len(data.columns) - 1,
                                      {"name": name, "columns": [{"header": c} for c in data.columns]})
        print(f"{name}: {len(data):,} rows")
print(f"Saved {OUTPUT.relative_to(PROJECT)}")
