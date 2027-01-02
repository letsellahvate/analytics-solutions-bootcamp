"""Write the two Databricks dashboards to dashboards/*.lvdash.json.

Run from the project folder: python src/build_dashboards.py
Then deploy with: databricks bundle deploy
"""
import json
from pathlib import Path

OUTPUT = Path(__file__).resolve().parent.parent / "dashboards"
BLUE, ORANGE, GREEN, GREY = "#257de0", "#f47230", "#00b894", "#9aa5b1"   # orange marks problems
MART, DQ = "workspace.olist_mart", "workspace.olist_processed"

WHOLE = {"type": "number-plain", "abbreviation": "none", "decimalPlaces": {"type": "max", "places": 0}}
DECIMAL = {"type": "number-plain", "abbreviation": "none", "decimalPlaces": {"type": "max", "places": 2}}
PERCENT = {"type": "number-percent", "decimalPlaces": {"type": "max", "places": 2}}
MONEY = {"type": "number-currency", "currencyCode": "BRL", "abbreviation": "compact",
         "decimalPlaces": {"type": "max", "places": 2}}

count = 0


def new_name():
    global count
    count += 1
    return f"w{count:03d}"


def query(dataset, fields, raw=False, keep=None):
    """keep: optional condition, used to leave out empty groups"""
    result = {"datasetName": dataset, "disaggregated": raw,
              "fields": [{"name": name, "expression": expression} for name, expression in fields]}
    if keep:
        result["filters"] = [{"expression": keep}]
    return [{"name": "main_query", "query": result}]


def place(widget, x, y, width, height):
    return {"widget": {"name": new_name(), **widget}, "position": {"x": x, "y": y, "width": width, "height": height}}


def frame(title, note=None):
    result = {"showTitle": True, "title": title}
    if note:
        result |= {"showDescription": True, "description": note}
    return result


def text(*lines):
    return {"multilineTextboxSpec": {"lines": [line + "\n" for line in lines]}}


def counter(dataset, title, expression, style=WHOLE, note=None):
    return {"queries": query(dataset, [("value", expression)]), "spec": {
        "version": 2, "widgetType": "counter", "frame": frame(title, note),
        "encodings": {"value": {"fieldName": "value", "displayName": title, "format": style}}}}


def bars(dataset, title, category, value, label, style=WHOLE, colour=BLUE, note=None, by_name=False, keep=None):
    """Horizontal bars, longest at the top (or sorted by name)."""
    sort = {"by": "natural-order"} if by_name else {"by": "x-reversed"}
    return {"queries": query(dataset, [(category, f"`{category}`"), ("value", value)], keep=keep), "spec": {
        "version": 3, "widgetType": "bar", "frame": frame(title, note), "mark": {"colors": [colour]},
        "encodings": {
            "x": {"fieldName": "value", "scale": {"type": "quantitative"}, "displayName": label, "format": style},
            "y": {"fieldName": category, "scale": {"type": "categorical", "sort": sort}, "displayName": category},
            "label": {"show": True}}}}


def months(dataset, title, value, label, style=WHOLE, kind="bar", colour=BLUE, note=None):
    return {"queries": query(dataset, [("Order month", "`Order month`"), ("value", value)]), "spec": {
        "version": 3, "widgetType": kind, "frame": frame(title, note), "mark": {"colors": [colour]},
        "encodings": {
            "x": {"fieldName": "Order month", "scale": {"type": "temporal"}, "displayName": "Order month"},
            "y": {"fieldName": "value", "scale": {"type": "quantitative"}, "displayName": label, "format": style}}}}


def table(dataset, title, columns, note=None):
    """columns: list of (field, type, format or None)"""
    encoded = []
    for order, (field, kind, style) in enumerate(columns):
        column = {"fieldName": field, "title": field, "displayName": field, "type": kind, "visible": True,
                  "order": order, "displayAs": "number" if kind != "string" else "string",
                  "alignContent": "right" if kind != "string" else "left"}
        if style:
            column["numberFormat"] = style
        encoded.append(column)
    return {"queries": query(dataset, [(field, f"`{field}`") for field, _, _ in columns], raw=True), "spec": {
        "version": 1, "widgetType": "table", "frame": frame(title, note), "encodings": {"columns": encoded},
        "itemsPerPage": 25, "condensed": True, "withRowNumber": False, "allowHTMLByDefault": False,
        "invisibleColumns": [], "paginationSize": "default"}}


def filter_box(title, field, datasets, kind="filter-multi-select"):
    queries, fields = [], []
    for dataset in datasets:
        name = f"filter_{dataset}_{field.lower().replace(' ', '_')}"
        columns = [{"name": field, "expression": f"`{field}`"}]
        if kind == "filter-multi-select":
            columns.append({"name": f"{field}_associativity",
                            "expression": "COUNT_IF(`associative_filter_predicate_group`)"})
        queries.append({"name": name, "query": {"datasetName": dataset, "fields": columns, "disaggregated": False}})
        fields.append({"fieldName": field, "displayName": field, "queryName": name})
    return {"queries": queries, "spec": {"version": 2, "widgetType": kind, "frame": frame(title),
                                         "encodings": {"fields": fields}}}


def page(name, title, layout, kind="PAGE_TYPE_CANVAS"):
    return {"name": name, "displayName": title, "pageType": kind, "layout": layout}


def dataset(name, title, sql):
    return {"name": name, "displayName": title, "queryLines": [line + "\n" for line in sql.strip().split("\n")]}


def save(name, datasets, pages):
    OUTPUT.mkdir(exist_ok=True)
    content = {"datasets": datasets, "pages": pages,
               "uiSettings": {"theme": {"widgetHeaderAlignment": "ALIGNMENT_UNSPECIFIED"}}}
    (OUTPUT / f"{name}.lvdash.json").write_text(json.dumps(content, indent=2, ensure_ascii=False) + "\n")


# ---------- Operational dashboard: uses the semantic layer only ----------
orders, items = f"{MART}.orders_report", f"{MART}.order_items_report"
operations_data = [
    dataset("orders", "Orders", f"SELECT * FROM {orders}"),
    dataset("top_states", "Top 10 states", f"""
SELECT * FROM {orders}
WHERE `Customer state` IN (SELECT `Customer state` FROM {orders} GROUP BY 1 ORDER BY count(*) DESC LIMIT 10)"""),
    dataset("top_cities", "Top 10 cities", f"""
SELECT *, concat(`Customer city`, ', ', `Customer state`) AS `City` FROM {orders}
WHERE concat(`Customer city`, ', ', `Customer state`) IN (
  SELECT concat(`Customer city`, ', ', `Customer state`) FROM {orders} GROUP BY 1 ORDER BY sum(`Sales`) DESC LIMIT 10)"""),
    dataset("top_categories", "Top 10 categories", f"""
SELECT * FROM {items}
WHERE `Product category` IN (SELECT `Product category` FROM {items} GROUP BY 1 ORDER BY sum(`Sales`) DESC LIMIT 10)"""),
    dataset("top_sellers", "Top 10 sellers", f"""
SELECT * FROM {items}
WHERE `Seller` IN (SELECT `Seller` FROM {items} GROUP BY 1 ORDER BY sum(`Sales`) DESC LIMIT 10)"""),
    # One row per order and category, so an order with several items counts once.
    dataset("category_orders", "Orders by category (100+ delivered orders)", f"""
WITH pairs AS (
  SELECT DISTINCT `Order ID`, `Product category` FROM {items}
), joined AS (
  SELECT p.`Product category`, o.* FROM pairs p JOIN {orders} o ON p.`Order ID` = o.`Order ID`
), worst_late AS (
  SELECT `Product category` FROM joined GROUP BY 1 HAVING count(`Late`) >= 100 ORDER BY avg(`Late`) DESC LIMIT 10
), worst_review AS (
  SELECT `Product category` FROM joined GROUP BY 1 HAVING count(`Review score`) >= 100 ORDER BY avg(`Review score`) LIMIT 10
)
SELECT *, `Product category` IN (SELECT * FROM worst_late) AS `Most late`,
  `Product category` IN (SELECT * FROM worst_review) AS `Lowest reviewed`
FROM joined"""),
]
# Two small datasets, so each chart only holds its own 10 categories.
base = "".join(operations_data.pop()["queryLines"])
operations_data += [dataset("late_categories", "Categories with the most late orders", f"SELECT * FROM (\n{base}) WHERE `Most late`"),
                    dataset("low_categories", "Categories with the lowest reviews", f"SELECT * FROM (\n{base}) WHERE `Lowest reviewed`")]
every = [d["name"] for d in operations_data]

operations = [
    page("overview", "Overview", [
        place(text("# Olist operations", "Sales, customers, delivery and reviews for January 2017 to August 2018. "
                   "Only records that passed the quality checks are included."), 0, 0, 6, 2),
        place(counter("orders", "Sales", "SUM(`Sales`)", MONEY), 0, 2, 1, 3),
        place(counter("orders", "Orders", "COUNT(DISTINCT `Sale order ID`)"), 1, 2, 1, 3),
        place(counter("orders", "Average order", "AVG(`Sales`)", MONEY), 2, 2, 1, 3),
        place(counter("orders", "Customers", "COUNT(DISTINCT `Buyer ID`)"), 3, 2, 1, 3),
        place(counter("orders", "Late deliveries", "AVG(`Late`)", PERCENT), 4, 2, 1, 3),
        place(counter("orders", "Average review", "AVG(`Review score`)", DECIMAL), 5, 2, 1, 3),
        place(months("orders", "Sales by month", "SUM(`Sales`)", "Sales", MONEY), 0, 5, 3, 7),
        place(months("orders", "Orders by month", "COUNT(DISTINCT `Sale order ID`)", "Orders"), 3, 5, 3, 7),
        place(bars("top_categories", "Top 10 categories by sales", "Product category", "SUM(`Sales`)", "Sales", MONEY), 0, 12, 3, 8),
        place(bars("orders", "Orders by status", "Order status", "COUNT(DISTINCT `Order ID`)", "Orders"), 3, 12, 3, 8),
    ]),
    page("customers", "Customers", [
        place(counter("orders", "Customers", "COUNT(DISTINCT `Buyer ID`)"), 0, 0, 3, 3),
        place(counter("orders", "Customers who bought again", "COUNT(DISTINCT `Repeat buyer ID`)"), 3, 0, 3, 3),
        place(bars("top_states", "Top 10 states by customers", "Customer state", "COUNT(DISTINCT `Buyer ID`)", "Customers"), 0, 3, 3, 8),
        place(bars("top_cities", "Top 10 cities by sales", "City", "SUM(`Sales`)", "Sales", MONEY), 3, 3, 3, 8),
        place(bars("orders", "Average order by customer type", "Customer type", "AVG(`Sales`)", "Average order", MONEY, keep="`Sales` IS NOT NULL"), 0, 11, 3, 6),
        place(bars("orders", "Orders by main payment type", "Payment type", "COUNT(DISTINCT `Sale order ID`)", "Orders", keep="`Payment type` IS NOT NULL"), 3, 11, 3, 6),
    ]),
    page("products", "Products and sellers", [
        place(bars("top_categories", "Top 10 categories by sales", "Product category", "SUM(`Sales`)", "Sales", MONEY), 0, 0, 3, 8),
        place(bars("top_categories", "Orders in the same categories", "Product category", "COUNT(DISTINCT `Sale order ID`)", "Orders"), 3, 0, 3, 8),
        place(bars("top_sellers", "Top 10 sellers by sales", "Seller", "SUM(`Sales`)", "Sales", MONEY), 0, 8, 3, 8),
        place(bars("top_sellers", "Orders from the same sellers", "Seller", "COUNT(DISTINCT `Sale order ID`)", "Orders"), 3, 8, 3, 8),
    ]),
    page("delivery", "Delivery", [
        place(counter("orders", "Late deliveries", "AVG(`Late`)", PERCENT), 0, 0, 2, 3),
        place(counter("orders", "Late orders", "SUM(`Late`)"), 2, 0, 2, 3),
        place(counter("orders", "Typical delivery time (days)", "MEDIAN(`Delivery days`)", DECIMAL), 4, 0, 2, 3),
        place(months("orders", "Late deliveries by month", "AVG(`Late`)", "Late", PERCENT, "line", ORANGE), 0, 3, 6, 7),
        place(bars("top_states", "Late rate in the 10 biggest states", "Customer state", "AVG(`Late`)", "Late", PERCENT, ORANGE), 0, 10, 2, 8),
        place(bars("late_categories", "Categories with the highest late rate", "Product category", "AVG(`Late`)", "Late", PERCENT, ORANGE,
                   "Categories with 100 or more delivered orders"), 2, 10, 2, 8),
        place(bars("orders", "Did the seller ship late orders on time?", "Late order cause", "SUM(`Late`)", "Late orders", WHOLE, ORANGE, keep="`Late order cause` IS NOT NULL"), 4, 10, 2, 8),
    ]),
    page("reviews", "Reviews", [
        place(counter("orders", "Average review", "AVG(`Review score`)", DECIMAL), 0, 0, 3, 3),
        place(counter("orders", "Low reviews (1 or 2 stars)", "AVG(`Low review`)", PERCENT), 3, 0, 3, 3),
        place(bars("orders", "Orders by review score", "Review score", "COUNT(`Review score`)", "Orders", by_name=True, keep="`Review score` IS NOT NULL"), 0, 3, 3, 7),
        place(bars("orders", "Average review by delivery result", "Delivery result", "AVG(`Review score`)", "Average review", DECIMAL, by_name=True), 3, 3, 3, 7),
        place(months("orders", "Average review by month", "AVG(`Review score`)", "Average review", DECIMAL, "line"), 0, 10, 3, 8),
        place(bars("low_categories", "Share of low reviews in the lowest-rated categories", "Product category", "AVG(`Low review`)", "Low reviews", PERCENT, ORANGE,
                   "Categories with 100 or more reviews"), 3, 10, 3, 8),
    ]),
    page("filters", "Filters", [
        place(filter_box("Order date", "Order date", every, "filter-date-range-picker"), 0, 0, 1, 2),
        place(filter_box("Customer state", "Customer state", every), 0, 2, 1, 2),
    ], "PAGE_TYPE_GLOBAL_FILTERS"),
]
save("olist_operations", operations_data, operations)

# ---------- Data quality dashboard ----------
quality_data = [
    dataset("totals", "Totals", f"""
SELECT sum(records) AS records, sum(valid_records) AS valid_records, sum(quarantined_records) AS quarantined_records,
  sum(valid_with_warning) AS warnings, sum(valid_records) / sum(records) AS pass_rate,
  sum(quarantined_records) / sum(records) AS failure_rate
FROM {DQ}.dq_table_results"""),
    dataset("tables", "Results by table", f"""
SELECT table_name AS `Table`, records AS `Checked`, valid_records AS `Valid`, quarantined_records AS `Quarantined`,
  valid_with_warning AS `Valid with a warning`, valid_records / records AS `Pass rate`
FROM {DQ}.dq_table_results ORDER BY quarantined_records DESC"""),
    dataset("rules", "Results by rule", f"""
SELECT rule_id AS `Rule`, concat(rule_id, ' ', table_name, ': ', rule) AS `Rule name`, dimension AS `Dimension`, table_name AS `Table`, field AS `Field`,
  rule AS `Condition`, reason AS `Why it matters`, action AS `Action`, failures AS `Failures`, failure_rate AS `Failure rate`
FROM {DQ}.dq_rule_results ORDER BY failures DESC, rule_id"""),
    dataset("blocking", "Quarantine rules that failed", f"""
SELECT rule_id AS `Rule`, concat(rule_id, ' ', rule) AS `Rule name`, dimension AS `Dimension`, table_name AS `Table`, failures AS `Failures`
FROM {DQ}.dq_rule_results WHERE action = 'Quarantine' AND failures > 0"""),
    dataset("warning_rules", "Warnings", f"""
SELECT concat(rule_id, ' ', rule) AS `Rule name`, table_name AS `Table`, failures AS `Failures`
FROM {DQ}.dq_rule_results WHERE action = 'Warning' AND failures > 0"""),
    dataset("impact", "Effect on the dashboard", f"""
SELECT metric AS `Metric`, before_checks AS `Before the checks`, after_checks AS `After the checks`,
  (after_checks - before_checks) / before_checks AS `Change`
FROM {DQ}.dq_impact ORDER BY position"""),
    dataset("pipeline", "Pipeline checks", f"""
SELECT count(*) AS checks, count_if(problems = 0) AS passed, count_if(problems > 0) AS failed FROM {DQ}.pipeline_checks"""),
    dataset("quarantine", "Quarantined records", f"""
SELECT table_name AS `Table`, record_key AS `Record`, failed_rule_count AS `Rules failed`, why_it_failed AS `Why it failed`,
  source_file AS `Source file`, record AS `Original record`
FROM {DQ}.quarantine ORDER BY failed_rule_count DESC, table_name, record_key"""),
]
quality = [
    page("trust", "Can we trust the data?", [
        place(text("# Can we trust the data?", "**Yes, for the operational dashboard.** Almost all records pass, and the ones that fail are kept out of it. "
                   "Removing them changes sales by less than 1%. Reviews need the most attention."), 0, 0, 6, 2),
        place(counter("totals", "Records checked", "SUM(`records`)"), 0, 2, 1, 3),
        place(counter("totals", "Valid", "SUM(`valid_records`)"), 1, 2, 1, 3),
        place(counter("totals", "Quarantined", "SUM(`quarantined_records`)"), 2, 2, 1, 3),
        place(counter("totals", "Pass rate", "MAX(`pass_rate`)", PERCENT), 3, 2, 1, 3),
        place(counter("totals", "Failure rate", "MAX(`failure_rate`)", PERCENT), 4, 2, 1, 3),
        place(counter("totals", "Valid with a warning", "SUM(`warnings`)"), 5, 2, 1, 3),
        place(table("impact", "Did removing bad records change the dashboard?", [
            ("Metric", "string", None), ("Before the checks", "float", DECIMAL), ("After the checks", "float", DECIMAL),
            ("Change", "float", PERCENT)]), 0, 5, 3, 6),
        place(bars("tables", "Quarantined records by table", "Table", "SUM(`Quarantined`)", "Records", WHOLE, ORANGE), 3, 5, 3, 6),
        place(table("tables", "Results by table", [
            ("Table", "string", None), ("Checked", "integer", WHOLE), ("Valid", "integer", WHOLE), ("Quarantined", "integer", WHOLE),
            ("Valid with a warning", "integer", WHOLE), ("Pass rate", "float", PERCENT)]), 0, 11, 4, 7),
        place(counter("pipeline", "Pipeline checks passed", "SUM(`passed`)", note="Tests that no record was lost or counted twice"), 4, 11, 1, 7),
        place(counter("pipeline", "Pipeline checks failed", "SUM(`failed`)"), 5, 11, 1, 7),
    ]),
    page("rules", "Rules", [
        place(bars("blocking", "Most failed rules (quarantined)", "Rule name", "SUM(`Failures`)", "Failures", WHOLE, ORANGE,
                   "A record can fail more than one rule"), 0, 0, 4, 9),
        place(bars("blocking", "Failures by dimension", "Dimension", "SUM(`Failures`)", "Failures", WHOLE, ORANGE), 4, 0, 2, 9),
        place(bars("warning_rules", "Warnings (still valid, but worth checking)", "Rule name", "SUM(`Failures`)", "Warnings", WHOLE, GREY), 0, 9, 6, 7),
        place(table("rules", "All rules", [
            ("Rule", "string", None), ("Dimension", "string", None), ("Table", "string", None), ("Field", "string", None),
            ("Condition", "string", None), ("Why it matters", "string", None), ("Action", "string", None),
            ("Failures", "integer", WHOLE), ("Failure rate", "float", PERCENT)]), 0, 16, 6, 12),
    ]),
    page("quarantine", "Quarantined records", [
        place(text("## Quarantined records", "Use the filter to pick a table. Each row shows the record, every rule it failed, and the original data."), 0, 0, 4, 2),
        place(filter_box("Table", "Table", ["quarantine"]), 4, 0, 2, 2),
        place(table("quarantine", "Records to investigate", [
            ("Table", "string", None), ("Record", "string", None), ("Rules failed", "integer", WHOLE), ("Why it failed", "string", None),
            ("Source file", "string", None), ("Original record", "string", None)]), 0, 2, 6, 14),
    ]),
]
save("olist_data_quality", quality_data, quality)
print("Saved 2 dashboards")
