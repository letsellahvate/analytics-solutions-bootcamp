# Solution questions

## 1. Why did you choose your database, ingestion, transformation, and orchestration tools?

- **Database: DuckDB.** It is made for analysis, and it runs from a single file with no server or Docker to set up. The largest table has about 237,000 rows, which it handles in seconds. Keeping the source database and the warehouse in separate files also lets the pipeline load a copy of the warehouse, and replace the real one only if every check passes.
- **Ingestion: DuckDB's CSV reader.** It reads the files straight into typed tables, so no extra library is needed. Each column is read as text first and then converted by a rule I set, because the files mix two date formats and use decimal commas.
- **Transformation: SQL.** Most of the work is joining, filtering and comparing tables, which SQL does well. Each table has its own file, so the logic is easy to find and review.
- **Orchestration: a Python script.** The steps always run in the same order on one computer, so a tool like Airflow would add setup without much benefit. `run_pipe.py` runs the steps, stops at the first failure and logs every run.

The main drawback is that DuckDB allows only one program to write to a database file at a time. That is fine here, but not for a large team.

## 2. How did you translate the normalized OLTP structure into your dimensional model, and what is the grain of each fact table?

The source splits information across many tables to avoid repeating it. For example, finding a customer's sales territory means going through customers, cities and states. I joined these related tables into a few wide dimensions: date, city, customer, employee and product. The business events became fact tables, which hold the amounts and the keys to the dimensions.

- **`fact_order`:** one row per customer order line
- **`fact_sale`:** one row per customer invoice line

They are separate because they record different events. An order can be invoiced much later, or never: 3,085 orders have no invoice. Keeping both makes it possible to compare what was ordered with what was invoiced.

A product can be in several groups, so joining groups directly would count some sales more than once. I put the groups in a bridge table instead.

## 3. Which dimension and attributes use SCD Type 2, which use SCD Type 1, and why?

**Type 2, in `dim_customer`:** category, buying group and credit limit. These affect how sales are analysed. If a customer moves from Corporate to Wholesaler, their earlier sales should still count as Corporate. Overwriting the category would change past reports.

**Type 1, in `dim_customer`:** everything else, such as name, phone number and delivery city. For contact details, only the latest value is useful. Delivery city is also kept on each fact row through its own key, so sales already loaded stay with the original city.

**Type 1, in the other dimensions:** city, employee and product. Changes here are mostly corrections. Product prices can change too, but each fact row stores the price charged, so past sales are not affected.

## 4. How does your pipeline prevent duplicates and produce consistent results when the same input is processed more than once?

- **Source database:** it is rebuilt from the files on every run, so nothing can build up.
- **Dimensions and facts:** each row is matched on its source ID. Only IDs that are not in the warehouse yet are added. Existing rows are updated only if something changed.
- **Customer history:** a new version is added only if a tracked value is different from the current version.
- **Older files:** a batch older than the warehouse is skipped, so it cannot overwrite newer data.
- **Safety net:** primary keys block duplicate rows, and the quality checks compare row counts and totals with the source.

I tested this by running the pipeline twice. The second run finished with the same row counts, as shown in `evidence/rerun.log`.

## 5. What would you change if the source produced millions of records per day and the business required hourly warehouse updates?

The biggest problem would be that every run reloads all the files and compares every row. I would change these things, in this order:

1. **Load only what changed.** Take new and changed rows from the source since the last run, using change data capture or a last-updated time. This would also pick up deleted rows, if the source reports them.
2. **Process only those rows.** Update the facts and dimensions for the new batch, and allow for records that arrive late.
3. **Move to a shared platform.** Use a cloud warehouse such as BigQuery, Snowflake or Databricks, with the fact tables partitioned by date. It would need to support many users at once, which a DuckDB file does not.
4. **Use a proper scheduler.** Airflow or a similar tool would run the pipeline every hour, retry failed steps and send alerts.
5. **Change how checks work.** Check each new batch before it is added, and set aside bad rows instead of stopping everything. Compare full totals once a day.

Copying the whole warehouse before each load would also be too slow, so I would load into staging tables and merge from there.
