# Wide World Importers data pipeline

Module 3 case study, Analytics Solutions Bootcamp.

This project takes raw sales files from Wide World Importers (WWI), a fictional wholesaler of novelty goods, and turns them into a data warehouse for sales analysis. One command loads the files, checks them, builds the warehouse and checks that too.

- **Results:** [answers to the 10 business questions](results/business_questions.md)
- **Evidence:** [logs of a full run and a rerun](#evidence)
- **Solution questions:** [my answers](docs/solution_questions.md)

## How it works

```mermaid
flowchart TD
    kaggle["Kaggle dataset"] -->|"00_download_csv.py"| csv1["Batch 1: original CSV files<br/>dated 31 May 2016"]
    csv1 -->|"00_make_batch_2.py"| csv2["Batch 2: copy with made-up changes<br/>dated 1 June 2016"]
    csv1 --> ingest
    csv2 --> ingest

    subgraph pipe["run_pipe.py, once per batch"]
        ingest["01_ingest_csv.py<br/>Load 29 tables"] --> oltp[("asb_oltp.duckdb<br/>source database")]
        oltp --> check1{"03_check_quality.py<br/>Source checks"}
        check1 -->|pass| load["02_ingest_olap.py<br/>Stage, then load dimensions and facts"]
        load --> build[("Copy of the warehouse")]
        build --> check2{"03_check_quality.py<br/>Warehouse checks"}
    end

    check1 -->|fail| stop["Stop. The warehouse is unchanged"]
    check2 -->|fail| stop
    check2 -->|pass| olap[("asb_olap.duckdb<br/>warehouse")]
    olap -->|"04_run_queries.py"| answers["Business questions"]
```

| Tool | Used for |
| --- | --- |
| DuckDB 1.5.6 | Source database and warehouse |
| SQL | Table definitions, transformations, checks and queries |
| Python 3.11 | Running the steps in order, and logging |
| kagglehub | Downloading the dataset |

## Run it

You need Python 3.11 or newer. Docker is not needed.

```bash
cd 03_case_study/03_cs_data_engineering_guide
python3 -m venv env
source env/bin/activate        # Windows: env\Scripts\activate
pip install -r requirements.txt

python run_pipe.py             # the whole pipeline
python src/04_run_queries.py   # the business questions
```

The first run downloads the [Kaggle dataset](https://www.kaggle.com/datasets/pauloviniciusornelas/wwimporters) into `data/`. To add the files yourself, unzip them there, so that `data/Sales.Orders.csv` exists.

Running it again is safe. Batches older than the warehouse are skipped, and rows already loaded are not added twice. To start over, delete `asb_olap.duckdb`. Each run is logged in `logs/`.

## Source database

`asb_oltp.duckdb` keeps the source's four schemas and its table structure. See the [entity-relationship diagram](docs/oltp_erd.md). Each run rebuilds it from the CSV files.

- **Blanks:** the files write blanks as the text `NULL`. These become real blanks.
- **Types:** every column has a set type. Dates come in two formats, and coordinates use decimal commas.
- **Keys:** all 29 tables have a primary key. DuckDB cannot declare foreign keys between schemas, or bulk load a table that references itself. So 24 links are declared foreign keys, and `01_ingest_csv.py` checks the other 37 after loading.
- **Load log:** `etl.load_log` records each file, its row count, the extract date, the run and the time.

## Warehouse

Two fact tables share the same dimensions.

```mermaid
erDiagram
    dim_date ||--o{ fact_order : "order, expected delivery"
    dim_customer ||--o{ fact_order : "customer version"
    dim_city ||--o{ fact_order : "delivery city"
    dim_employee ||--o{ fact_order : "salesperson, picker"
    dim_stock_item ||--o{ fact_order : product

    dim_date ||--o{ fact_sale : "order, invoice, delivery"
    dim_customer ||--o{ fact_sale : "customer version"
    dim_city ||--o{ fact_sale : "delivery city"
    dim_employee ||--o{ fact_sale : salesperson
    dim_stock_item ||--o{ fact_sale : product
    dim_stock_item ||--|{ bridge_stock_item_group : "belongs to"

    fact_order {
        int order_line_id PK
        int order_id
        int backorder_order_id
        boolean is_backorder
        int order_date_key FK
        int expected_delivery_date_key FK
        int customer_key FK
        int city_key FK
        int salesperson_key FK
        int picker_key FK
        int stock_item_key FK
        int quantity
        int picked_quantity
        decimal unit_price
        decimal tax_rate
        decimal amount_excluding_tax
        decimal tax_amount
        decimal amount_including_tax
    }
    fact_sale {
        int invoice_line_id PK
        int invoice_id
        int order_id
        int order_date_key FK
        int invoice_date_key FK
        int delivery_date_key FK
        int customer_key FK
        int city_key FK
        int salesperson_key FK
        int stock_item_key FK
        int quantity
        decimal unit_price
        decimal tax_rate
        decimal amount_excluding_tax
        decimal tax_amount
        decimal amount_including_tax
        decimal profit
        int days_order_to_invoice
        int days_invoice_to_delivery
    }
    dim_customer {
        int customer_key PK
        int customer_id
        string customer_name
        string customer_category "Type 2"
        string buying_group "Type 2"
        decimal credit_limit "Type 2"
        date effective_from
        date effective_to
        boolean is_current
    }
    dim_date {
        int date_key PK
        date full_date
        int month
        int year
        int fiscal_month
        int fiscal_quarter
        int fiscal_year
    }
    dim_city {
        int city_key PK
        int city_id
        string city_name
        string state_province
        string country
        string sales_territory
    }
    dim_employee {
        int employee_key PK
        int employee_id
        string full_name
        boolean is_salesperson
    }
    dim_stock_item {
        int stock_item_key PK
        int stock_item_id
        string stock_item_name
        string supplier_name
        string color
        string brand
    }
    bridge_stock_item_group {
        int stock_item_key PK, FK
        string stock_group_name PK
    }
```

The diagram leaves out some descriptive columns. The full definitions are in `src/sql/olap`.

### What one row means

| Table | One row per | Rows after both batches |
| --- | --- | --- |
| `fact_order` | Customer order line | 231,420 |
| `fact_sale` | Customer invoice line | 228,273 |
| `dim_customer` | Version of a customer | 667 |
| `dim_city` | City | 37,941 |
| `dim_employee` | Employee | 20 |
| `dim_stock_item` | Product | 228 |
| `bridge_stock_item_group` | Product and group | 443 |
| `dim_date` | Day, from 2013 to 2030 | 6,574 |

Apart from `dim_date`, each dimension includes an "Unknown" row with the key `-1`. Facts use it when there is no match, for example when an order has no picker. The bridge has a matching row for the unknown product.

### Source to target

| Target | Source tables |
| --- | --- |
| `dim_date` | Generated. The fiscal year starts on 1 November and is named after the year it ends in |
| `dim_city` | Cities, StateProvinces, Countries |
| `dim_customer` | Customers, CustomerCategories, BuyingGroups, Cities, StateProvinces |
| `dim_employee` | People, employees only |
| `dim_stock_item` | StockItems, Suppliers, Colors, PackageTypes |
| `bridge_stock_item_group` | StockItemStockGroups, StockGroups |
| `fact_order` | OrderLines, Orders, Customers |
| `fact_sale` | InvoiceLines, Invoices, Orders, Customers |

Dimensions and facts are always built from the source database, never straight from the CSV files.

### Product groups

A product can be in up to three groups. Joining the groups to sales directly would count some sales more than once, so they sit in a separate bridge table. Use it to compare groups. Adding the groups together gives more than total sales.

## Customer history (SCD)

| Type | Columns in `dim_customer` | When the value changes |
| --- | --- | --- |
| Type 2 | Category, buying group, credit limit | The current version is closed, and a new version is added with a new key |
| Type 1 | All the others, such as name, phone and delivery city | The old value is overwritten in every version |

The other dimensions are Type 1. Price changes do not affect past sales, because each fact row stores the price charged.

Each fact row points to the customer version that was valid on its order or invoice date.

### The second batch is made up

The Kaggle dataset has only one snapshot, so it contains no changes to track. `00_make_batch_2.py` copies it and makes up three customer changes and three new orders, dated 1 June 2016. It goes through the same pipeline as the first batch.

| Customer | Change |
| --- | --- |
| Bhaavan Rai | Category from Corporate to Wholesaler. New phone number (Type 1) |
| Elina Kaleja | Joined the Tailspin Toys buying group, so no longer has a credit limit |
| Prabodh Nair | Credit limit from 3,000 to 5,000 |

After both batches, each of them has two versions. Sales up to 31 May 2016 keep the old details, and sales from 1 June 2016 use the new ones. Questions 9 and 10 in the [results](results/business_questions.md) show this.

## Quality checks

The checks are in `src/sql/checks`: 29 on the source database and 17 on the warehouse.

- **Critical (42):** the pipeline stops if any row breaks the rule. These cover keys, links, quantities, amounts, dates, row counts, totals and customer history.
- **Warnings (4):** unusual but possible, so they are reported and the run continues.

The warehouse is loaded and checked as a copy, which replaces the real one only if every check passes. A failed run never changes it.

| Warning | Rows after both batches |
| --- | --- |
| Orders never invoiced | 3,085 |
| Invoices more than 180 days after the order | 554 |
| Invoices with no confirmed delivery | 87 |
| Invoice lines sold at a loss | 4,626 |

## Evidence

| What | Where |
| --- | --- |
| Full run from an empty folder, both batches | [evidence/full_run.log](evidence/full_run.log) |
| Second run, with the same row counts | [evidence/rerun.log](evidence/rerun.log) |
| Row counts for every source and warehouse table | [evidence/row_counts.md](evidence/row_counts.md) |
| Business question results | [results/business_questions.md](results/business_questions.md) |

## Assumptions and limitations

- The extract date of the original files is taken as 31 May 2016, the last day with sales.
- A customer's first version starts on the day their account opened.
- Sales belong to the customer's delivery city, as it was when the row was first loaded.
- If an order or invoice line is deleted in the source, it stays in the warehouse, and the row count check stops the pipeline. Deleted customers, products, cities and employees stay without a warning.
- After a fact row is loaded, only its picking, backorder and delivery details are updated. If an invoice total or profit is corrected later, the totals check stops the pipeline. A corrected order amount is not picked up.
- The second batch adds orders and invoices, but not the matching customer and stock transactions.
- Product barcodes are left out of the warehouse. Only 8 products have one, and all 8 are damaged in the source, for example `8,79E+12`.
- Some names in the source have damaged accented characters. They are kept as they are.
- Purchasing and inventory are loaded into the source database, but are not in the warehouse.

## Project files

```text
run_pipe.py              Runs the pipeline
src/
  00_download_csv.py     Downloads the dataset
  00_make_batch_2.py     Creates the made-up second batch
  01_ingest_csv.py       CSV files to source database
  02_ingest_olap.py      Source database to warehouse
  03_check_quality.py    Runs the quality checks
  04_run_queries.py      Runs the business queries
  sql/oltp/              Source tables
  sql/olap/              Dimensions and facts
  sql/checks/            Quality checks
  sql/queries/           Business queries
docs/                    Source diagram and solution questions
evidence/                Logs and row counts
results/                 Business question results
```

## Credits

- **Data:** [Wide World Importers CSV dataset](https://www.kaggle.com/datasets/pauloviniciusornelas/wwimporters) on Kaggle, by pauloviniciusornelas. The original sample database is by Microsoft.
- **Schema documentation:** Microsoft's [OLTP catalog](https://learn.microsoft.com/en-us/sql/samples/wide-world-importers-oltp-database-catalog?view=sql-server-ver15) and [data warehouse catalog](https://learn.microsoft.com/en-us/sql/samples/wide-world-importers-dw-database-catalog?view=sql-server-ver15).
- **Starter code:** the [Analytics Solutions Bootcamp](https://github.com/imjbmkz/analytics-solutions-bootcamp) Module 3 guide.

## AI use

I used Claude (an AI assistant) to help build this pipeline and draft the written answers.
