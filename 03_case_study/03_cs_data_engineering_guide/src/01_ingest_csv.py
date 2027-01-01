""" Run from root python src/01_ingest_csv.py

Rebuilds asb_oltp.duckdb from the raw CSV files. To load another extract, give its folder
and date: python src/01_ingest_csv.py --folder data/batch_2 --extract-date 2016-06-01

The tables are loaded into a temporary database file, which replaces the real one
only after every table has loaded and its keys check out. A failed run leaves the last good database as is.
"""

import argparse
import duckdb
from datetime import date, datetime
from pathlib import Path
from tqdm import tqdm

###############################################################
# 01 - LOADING ENVIRONMENT AND CONSTANT VARIABLES
###############################################################
CSV_FILE_PATH = "data"
EXTRACT_DATE = "2016-05-31"  # last day of sales in the Kaggle files
SQL_FILE_PATH = "src/sql/oltp"
DUCKDB_OLTP_CONNECTION = "asb_oltp.duckdb"
DUCKDB_OLTP_BUILD = "asb_oltp_build.duckdb"
WWI_SCHEMAS = ["application", "purchasing", "sales", "warehouse"]

# Parents come before children, because foreign keys are checked as rows are inserted
LOAD_ORDER = [
    "Application.Countries"
    ,"Application.StateProvinces"
    ,"Application.Cities"
    ,"Application.DeliveryMethods"
    ,"Application.PaymentMethods"
    ,"Application.People"
    ,"Application.TransactionTypes"
    ,"Purchasing.SupplierCategories"
    ,"Purchasing.Suppliers"
    ,"Warehouse.Colors"
    ,"Warehouse.PackageTypes"
    ,"Warehouse.StockGroups"
    ,"Warehouse.StockItems"
    ,"Warehouse.StockItemHoldings"
    ,"Warehouse.StockItemStockGroups"
    ,"Warehouse.ColdRoomTemperatures"
    ,"Warehouse.VehicleTemperatures"
    ,"Purchasing.PurchaseOrders"
    ,"Purchasing.PurchaseOrderLines"
    ,"Purchasing.SupplierTransactions"
    ,"Sales.BuyingGroups"
    ,"Sales.CustomerCategories"
    ,"Sales.Customers"
    ,"Sales.Orders"
    ,"Sales.OrderLines"
    ,"Sales.Invoices"
    ,"Sales.InvoiceLines"
    ,"Sales.CustomerTransactions"
    ,"Warehouse.StockItemTransactions"
]

# DuckDB cannot declare foreign keys between schemas, or bulk load a table that references
# itself, so these links are checked after loading: (child table, child column, parent table, parent column)
KEYS_CHECKED_AFTER_LOAD = [
    ("purchasing.suppliers", "PrimaryContactPersonID", "application.people", "PersonID")
    ,("purchasing.suppliers", "AlternateContactPersonID", "application.people", "PersonID")
    ,("purchasing.suppliers", "DeliveryMethodID", "application.delivery_methods", "DeliveryMethodID")
    ,("purchasing.suppliers", "DeliveryCityID", "application.cities", "CityID")
    ,("purchasing.suppliers", "PostalCityID", "application.cities", "CityID")
    ,("purchasing.purchase_orders", "DeliveryMethodID", "application.delivery_methods", "DeliveryMethodID")
    ,("purchasing.purchase_orders", "ContactPersonID", "application.people", "PersonID")
    ,("purchasing.purchase_order_lines", "StockItemID", "warehouse.stock_items", "StockItemID")
    ,("purchasing.purchase_order_lines", "PackageTypeID", "warehouse.package_types", "PackageTypeID")
    ,("purchasing.supplier_transactions", "TransactionTypeID", "application.transaction_types", "TransactionTypeID")
    ,("purchasing.supplier_transactions", "PaymentMethodID", "application.payment_methods", "PaymentMethodID")
    ,("sales.customers", "BillToCustomerID", "sales.customers", "CustomerID")
    ,("sales.customers", "PrimaryContactPersonID", "application.people", "PersonID")
    ,("sales.customers", "AlternateContactPersonID", "application.people", "PersonID")
    ,("sales.customers", "DeliveryMethodID", "application.delivery_methods", "DeliveryMethodID")
    ,("sales.customers", "DeliveryCityID", "application.cities", "CityID")
    ,("sales.orders", "SalespersonPersonID", "application.people", "PersonID")
    ,("sales.orders", "PickedByPersonID", "application.people", "PersonID")
    ,("sales.orders", "ContactPersonID", "application.people", "PersonID")
    ,("sales.orders", "BackorderOrderID", "sales.orders", "OrderID")
    ,("sales.order_lines", "StockItemID", "warehouse.stock_items", "StockItemID")
    ,("sales.order_lines", "PackageTypeID", "warehouse.package_types", "PackageTypeID")
    ,("sales.invoices", "DeliveryMethodID", "application.delivery_methods", "DeliveryMethodID")
    ,("sales.invoices", "ContactPersonID", "application.people", "PersonID")
    ,("sales.invoices", "AccountsPersonID", "application.people", "PersonID")
    ,("sales.invoices", "SalespersonPersonID", "application.people", "PersonID")
    ,("sales.invoices", "PackedByPersonID", "application.people", "PersonID")
    ,("sales.invoice_lines", "StockItemID", "warehouse.stock_items", "StockItemID")
    ,("sales.invoice_lines", "PackageTypeID", "warehouse.package_types", "PackageTypeID")
    ,("sales.customer_transactions", "TransactionTypeID", "application.transaction_types", "TransactionTypeID")
    ,("sales.customer_transactions", "PaymentMethodID", "application.payment_methods", "PaymentMethodID")
    ,("warehouse.stock_items", "SupplierID", "purchasing.suppliers", "SupplierID")
    ,("warehouse.stock_item_transactions", "TransactionTypeID", "application.transaction_types", "TransactionTypeID")
    ,("warehouse.stock_item_transactions", "CustomerID", "sales.customers", "CustomerID")
    ,("warehouse.stock_item_transactions", "InvoiceID", "sales.invoices", "InvoiceID")
    ,("warehouse.stock_item_transactions", "SupplierID", "purchasing.suppliers", "SupplierID")
    ,("warehouse.stock_item_transactions", "PurchaseOrderID", "purchasing.purchase_orders", "PurchaseOrderID")
]

###############################################################
# 02 - DEFINING HELPER FUNCTIONS
###############################################################
def check_files(folder: str):
    """Stop early if a CSV or SQL file is missing, or a SQL file is not in LOAD_ORDER."""
    missing = [
        path
        for name in LOAD_ORDER
        for path in (f"{folder}/{name}.csv", f"{SQL_FILE_PATH}/{name}.sql")
        if not Path(path).exists()
    ]
    if missing:
        raise FileNotFoundError(f"Missing files: {missing}")

    unlisted = {f.stem for f in Path(SQL_FILE_PATH).glob("*.sql")} - set(LOAD_ORDER)
    if unlisted:
        raise ValueError(f"Add these SQL files to LOAD_ORDER: {sorted(unlisted)}")

def load_tables(conn: duckdb.DuckDBPyConnection, folder: str, extract_date: date):
    """Create the schemas, then create and load every table, and log each load."""
    run_id = datetime.now().strftime("%Y%m%d%H%M%S")
    conn.execute("CREATE SCHEMA etl;")
    conn.execute("""
        CREATE TABLE etl.load_log (
            run_id         VARCHAR NOT NULL
            ,extract_date  DATE NOT NULL
            ,source_file   VARCHAR NOT NULL
            ,rows_loaded   BIGINT NOT NULL
            ,loaded_at     TIMESTAMP NOT NULL
        );
    """)
    for schema_name in WWI_SCHEMAS:
        conn.execute(f"CREATE SCHEMA {schema_name};")

    for name in tqdm(LOAD_ORDER):
        sql = Path(f"{SQL_FILE_PATH}/{name}.sql").read_text(encoding="utf-8")
        try:
            # The result of the INSERT is the number of rows it loaded
            rows = conn.execute(sql.format(folder_path=folder)).fetchone()[0]
        except Exception as e:
            raise Exception(f"Error in SQL execution {name}.sql: {e}") from e
        conn.execute(
            "INSERT INTO etl.load_log VALUES (?, ?, ?, ?, ?)"
            ,[run_id, extract_date, f"{folder}/{name}.csv", rows, datetime.now()]
        )

def check_keys(conn: duckdb.DuckDBPyConnection):
    """Fail if a row points to a parent that does not exist."""
    errors = []
    for child, child_col, parent, parent_col in KEYS_CHECKED_AFTER_LOAD:
        orphans = conn.execute(f"""
            SELECT COUNT(*)
            FROM {child} AS c
            ANTI JOIN {parent} AS p ON c.{child_col} = p.{parent_col}
            WHERE c.{child_col} IS NOT NULL
        """).fetchone()[0]
        if orphans:
            errors.append(f"{child}.{child_col}: {orphans} rows not found in {parent}")
    if errors:
        raise ValueError("Broken foreign keys:\n" + "\n".join(errors))

if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--folder", default=CSV_FILE_PATH)
    parser.add_argument("--extract-date", type=date.fromisoformat, default=EXTRACT_DATE)
    args = parser.parse_args()

    check_files(args.folder)
    print(f"All {len(LOAD_ORDER)} CSV files found in {args.folder}.")

    # Clear anything left over from an earlier failed run
    Path(DUCKDB_OLTP_BUILD).unlink(missing_ok=True)
    Path(f"{DUCKDB_OLTP_BUILD}.wal").unlink(missing_ok=True)

    print("Creating tables for Wide World Importers OLTP...")
    with duckdb.connect(DUCKDB_OLTP_BUILD) as conn:
        load_tables(conn, args.folder, args.extract_date)
        check_keys(conn)

    Path(DUCKDB_OLTP_BUILD).replace(DUCKDB_OLTP_CONNECTION)
    print(f"Done. {len(LOAD_ORDER)} tables loaded into {DUCKDB_OLTP_CONNECTION} from {args.folder}, dated {args.extract_date}.")
