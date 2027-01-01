"""Download the Olist files, build the star schema and check it.

Run from the project folder: python src/build_model.py
"""
import shutil
import sys
from pathlib import Path

import duckdb

PROJECT = Path(__file__).resolve().parent.parent
DATA = PROJECT / "data"
DATABASE = PROJECT / "olist.duckdb"
SQL = PROJECT / "src" / "sql"

# Zip codes are text, because they can start with 0.
FILES = {
    "customers": "olist_customers_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "orders": "olist_orders_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "product_category_name_translation": "product_category_name_translation.csv",
}


def download():
    if all((DATA / name).exists() for name in FILES.values()):
        return
    import kagglehub

    DATA.mkdir(exist_ok=True)
    folder = Path(kagglehub.dataset_download("olistbr/brazilian-ecommerce"))
    for name in FILES.values():
        shutil.copy(folder / name, DATA / name)


def main():
    download()

    # Build a new file first, so a failed run doesn't replace a good database.
    new_database = DATABASE.with_suffix(".new.duckdb")
    new_database.unlink(missing_ok=True)

    with duckdb.connect(str(new_database)) as con:
        con.execute("CREATE SCHEMA raw")
        for table, name in FILES.items():
            con.execute(
                f"""CREATE TABLE raw.{table} AS
                SELECT * FROM read_csv(?, header = true, quote = '"', escape = '"')""",
                [str(DATA / name)],
            )
        con.execute((SQL / "01_model.sql").read_text())

        checks = con.execute((SQL / "02_checks.sql").read_text()).fetchall()
        failed = [name for name, bad_rows in checks if bad_rows != 0]
        for name, bad_rows in checks:
            print(f"{'PASS' if bad_rows == 0 else 'FAIL'}  {name} ({bad_rows})")

        for table in ["dim_date", "dim_customer", "dim_product", "dim_seller", "fact_order", "fact_order_item"]:
            rows = con.execute(f"SELECT count(*) FROM {table}").fetchone()[0]
            print(f"{table}: {rows:,} rows")

    if failed:
        new_database.unlink()
        sys.exit(f"{len(failed)} check(s) failed. The database was not replaced.")

    new_database.replace(DATABASE)
    print(f"Saved {DATABASE.name}")


if __name__ == "__main__":
    main()
