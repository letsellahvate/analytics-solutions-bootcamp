""" Run from root python src/04_run_queries.py

Runs every query in src/sql/queries against the warehouse, and saves the results to
results/business_questions.md.

The first comment line in each query is its title. Any other comment lines before the SQL
are shown as notes under it. Sales are excluding tax.
"""

import duckdb
from pathlib import Path

###############################################################
# 01 - LOADING ENVIRONMENT AND CONSTANT VARIABLES
###############################################################
SQL_FILE_PATH = "src/sql/queries"
RESULT_FILE = "results/business_questions.md"
DUCKDB_OLAP_CONNECTION = "asb_olap.duckdb"

###############################################################
# 02 - DEFINING HELPER FUNCTIONS
###############################################################
def read_header(sql: str) -> list[str]:
    """Return the comment lines at the top of a query, without the dashes."""
    header = []
    for line in sql.splitlines():
        if not line.startswith("--"):
            break
        header.append(line.lstrip("- "))
    return header

def show(value) -> str:
    """Format one value for a Markdown table."""
    return "" if value is None else str(value).replace("|", "\\|")

def to_markdown(columns: list[str], rows: list[tuple]) -> str:
    lines = [columns, ["---"] * len(columns)] + [[show(v) for v in row] for row in rows]
    return "\n".join("| " + " | ".join(line) + " |" for line in lines)

if __name__=="__main__":
    sections = [
        "# Business questions\n\n"
        "Created by `src/04_run_queries.py`. Sales are excluding tax. "
        "The queries are in `src/sql/queries`."
    ]
    with duckdb.connect(DUCKDB_OLAP_CONNECTION, read_only=True) as conn:
        for file in sorted(Path(SQL_FILE_PATH).glob("*.sql")):
            sql = file.read_text(encoding="utf-8")
            title, *notes = read_header(sql)
            result = conn.execute(sql)
            columns = [c[0] for c in result.description]
            rows = result.fetchall()
            parts = [f"## {title}", " ".join(notes), to_markdown(columns, rows), f"Query: `{file.name}`"]
            sections.append("\n\n".join(p for p in parts if p))
            print(f"{file.name}: {len(rows)} rows")

    Path(RESULT_FILE).parent.mkdir(exist_ok=True)
    Path(RESULT_FILE).write_text("\n\n".join(sections) + "\n", encoding="utf-8")
    print(f"Saved to {RESULT_FILE}")
