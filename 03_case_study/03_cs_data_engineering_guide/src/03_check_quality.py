""" Run from root python src/03_check_quality.py oltp
                 or python src/03_check_quality.py olap

Runs the checks in src/sql/checks and fails if a critical one finds any rows.
"""

import argparse
import sys
import duckdb
from pathlib import Path

###############################################################
# 01 - LOADING ENVIRONMENT AND CONSTANT VARIABLES
###############################################################
SQL_FILE_PATH = "src/sql/checks"
DUCKDB_OLTP_CONNECTION = "asb_oltp.duckdb"
DUCKDB_OLAP_CONNECTION = "asb_olap.duckdb"

if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("database", choices=["oltp", "olap"])
    parser.add_argument("--warehouse", default=DUCKDB_OLAP_CONNECTION)
    args = parser.parse_args()

    # The source checks do not need a warehouse, which may not exist yet
    if args.database == "olap":
        conn = duckdb.connect(args.warehouse, read_only=True)
    else:
        conn = duckdb.connect()
    conn.execute(f"ATTACH '{DUCKDB_OLTP_CONNECTION}' AS asb_oltp (READ_ONLY);")

    sql = Path(f"{SQL_FILE_PATH}/{args.database}.sql").read_text(encoding="utf-8")
    results = conn.execute(sql).fetchall()

    failed = 0
    for severity, check_name, failed_rows in results:
        if failed_rows == 0:
            status = "PASS"
        elif severity == "critical":
            status = "FAIL"
            failed += 1
        else:
            status = "WARN"
        print(f"{status}  {check_name}: {failed_rows:,}")

    print(f"{len(results)} checks, {failed} critical failures")
    if failed:
        sys.exit(1)
