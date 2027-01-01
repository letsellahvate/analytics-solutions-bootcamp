"""Run the business question queries and save the results to results/query_results.md."""
from pathlib import Path

import duckdb

PROJECT = Path(__file__).resolve().parent.parent
setup, *queries = (PROJECT / "src/sql/03_business_questions.sql").read_text().split("-- name: ")


def text(value):
    return f"{value:,.2f}".rstrip("0").rstrip(".") if isinstance(value, float) else str(value)


with duckdb.connect(str(PROJECT / "olist.duckdb"), read_only=True) as con:
    con.execute(setup)
    parts = ["# Query results\n\nMade by `src/run_analysis.py`. Sales are in Brazilian reais (R$).\n"]
    for query in queries:
        name, sql = query.split("\n", 1)
        result = con.execute(sql)
        columns = [column[0] for column in result.description]
        lines = [columns, ["---"] * len(columns), *([text(v) for v in row] for row in result.fetchall())]
        parts.append(f"## {name}\n\n" + "\n".join("| " + " | ".join(line) + " |" for line in lines) + "\n")

output = PROJECT / "results" / "query_results.md"
output.parent.mkdir(exist_ok=True)
output.write_text("\n".join(parts))
print(f"Saved {len(queries)} results to {output.relative_to(PROJECT)}")
