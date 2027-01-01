""" Run from root python src/02_ingest_olap.py

Loads the warehouse, asb_olap.duckdb, from asb_oltp.duckdb.

The warehouse is kept between runs so that SCD Type 2 history survives. Each script in
src/sql/olap should create its table only if it does not exist, then add or update rows.
In those scripts, read source tables as asb_oltp.<schema>.<table>.
"""

import argparse
import re
import duckdb
from pathlib import Path

###############################################################
# 01 - LOADING ENVIRONMENT AND CONSTANT VARIABLES
###############################################################
SQL_FILE_PATH = "src/sql/olap"
DUCKDB_OLTP_CONNECTION = "asb_oltp.duckdb"
DUCKDB_OLAP_CONNECTION = "asb_olap.duckdb"

# Dimensions come before facts, because facts look up the dimension keys
LOAD_ORDER = [
    "dim_date"
    ,"dim_city"
    ,"dim_customer"
    ,"dim_employee"
    ,"dim_stock_item"
    ,"bridge_stock_item_group"
    ,"fact_order"
    ,"fact_sale"
]

# Statements that would wipe the history kept in the warehouse
WIPES_TABLE = re.compile(r"\b(CREATE\s+OR\s+REPLACE\s+TABLE|DROP\s+TABLE|TRUNCATE)\b", re.IGNORECASE)

###############################################################
# 02 - DEFINING HELPER FUNCTIONS
###############################################################
def read_sql(name: str) -> str:
    """Return the script without its -- comments."""
    sql = Path(f"{SQL_FILE_PATH}/{name}.sql").read_text(encoding="utf-8")
    return re.sub(r"--[^\n]*", "", sql).strip()

def check_extract_date(conn: duckdb.DuckDBPyConnection):
    """Refuse an extract older than the last one loaded, as it would corrupt the history."""
    conn.execute("CREATE TABLE IF NOT EXISTS load_history (extract_date DATE NOT NULL, loaded_at TIMESTAMP NOT NULL);")
    extract_date = conn.execute("SELECT MAX(extract_date) FROM asb_oltp.etl.load_log").fetchone()[0]
    last_date = conn.execute("SELECT MAX(extract_date) FROM load_history").fetchone()[0]
    if last_date and extract_date < last_date:
        raise ValueError(f"This extract is dated {extract_date}, but the warehouse already has {last_date}.")
    conn.execute("INSERT INTO load_history VALUES (?, CURRENT_LOCALTIMESTAMP())", [extract_date])
    print(f"Extract date: {extract_date}")

def load_table(conn: duckdb.DuckDBPyConnection, name: str):
    """Run one script as a single transaction, so a failure leaves the table unchanged."""
    sql = read_sql(name)
    if not sql:
        print(f"{name}: skipped, no SQL written yet")
        return

    if WIPES_TABLE.search(sql):
        raise ValueError(f"{name}.sql would wipe its table. Use CREATE TABLE IF NOT EXISTS instead.")

    conn.execute("BEGIN;")
    try:
        conn.execute(sql)
        conn.execute("COMMIT;")
    except Exception as e:
        conn.execute("ROLLBACK;")
        raise Exception(f"Error in SQL execution {name}.sql: {e}") from e

    rows = conn.execute(f"SELECT COUNT(*) FROM {name}").fetchone()[0]
    print(f"{name}: {rows:,} rows")

if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--warehouse", default=DUCKDB_OLAP_CONNECTION)
    args = parser.parse_args()

    if not Path(DUCKDB_OLTP_CONNECTION).exists():
        raise FileNotFoundError(f"{DUCKDB_OLTP_CONNECTION} not found. Run src/01_ingest_csv.py first.")

    print("Loading Wide World Importers OLAP tables...")
    with duckdb.connect(args.warehouse) as conn:
        conn.execute(f"ATTACH '{DUCKDB_OLTP_CONNECTION}' AS asb_oltp (READ_ONLY);")
        check_extract_date(conn)
        for name in LOAD_ORDER:
            load_table(conn, name)
