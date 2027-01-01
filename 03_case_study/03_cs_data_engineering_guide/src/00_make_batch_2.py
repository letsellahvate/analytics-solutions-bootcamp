""" Run from root python src/00_make_batch_2.py

Creates data/batch_2, a second full extract dated 1 June 2016, to demonstrate SCD Type 2.

THE CHANGES BELOW ARE MADE UP. The Kaggle dataset has only one snapshot, so this script
copies it, changes three customers, and gives each of them one new order and invoice by
repeating their latest invoiced order. The original files in data/ are not modified.
Customer and stock transactions are not created for the new invoices.
"""

import csv
import shutil
from pathlib import Path

CSV_FILE_PATH = "data"
BATCH_PATH = "data/batch_2"
BATCH_DATE = "01/06/2016"

CUSTOMER_CHANGES = {
    # Category: Corporate to Wholesaler (Type 2), plus a new phone number (Type 1)
    "831": {"CustomerCategoryID": "2", "PhoneNumber": "(308) 555-0199"}
    # Joins the Tailspin Toys buying group, whose members have no credit limit of their own
    ,"910": {"BuyingGroupID": "1", "CreditLimit": "NULL"}
    # Higher credit limit
    ,"975": {"CreditLimit": "5000.00"}
}

def read_rows(name: str) -> list[dict]:
    with open(f"{CSV_FILE_PATH}/{name}.csv", encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f, delimiter=";"))

def write_rows(name: str, rows: list[dict]):
    with open(f"{BATCH_PATH}/{name}.csv", "w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), delimiter=";")
        writer.writeheader()
        writer.writerows(rows)

def next_id(rows: list[dict], column: str) -> int:
    return max(int(r[column]) for r in rows) + 1

if __name__=="__main__":
    Path(BATCH_PATH).mkdir(parents=True, exist_ok=True)
    for f in Path(CSV_FILE_PATH).glob("*.csv"):
        shutil.copy2(f, f"{BATCH_PATH}/{f.name}")

    customers = read_rows("Sales.Customers")
    orders = read_rows("Sales.Orders")
    order_lines = read_rows("Sales.OrderLines")
    invoices = read_rows("Sales.Invoices")
    invoice_lines = read_rows("Sales.InvoiceLines")

    for customer in customers:
        customer.update(CUSTOMER_CHANGES.get(customer["CustomerID"], {}))

    for customer_id in CUSTOMER_CHANGES:
        # Repeat the customer's latest invoiced order, with new IDs and dates
        old_invoice = max(
            (i for i in invoices if i["CustomerID"] == customer_id)
            ,key=lambda i: int(i["InvoiceID"])
        )
        old_order = next(o for o in orders if o["OrderID"] == old_invoice["OrderID"])
        order_id = str(next_id(orders, "OrderID"))
        invoice_id = str(next_id(invoices, "InvoiceID"))

        orders.append({
            **old_order
            ,"OrderID": order_id
            ,"BackorderOrderID": "NULL"
            ,"OrderDate": BATCH_DATE
            ,"ExpectedDeliveryDate": "02/06/2016"
            ,"PickingCompletedWhen": "2016-06-01 11:00:00.0000000"
        })
        # Not delivered yet
        invoices.append({
            **old_invoice
            ,"InvoiceID": invoice_id
            ,"OrderID": order_id
            ,"InvoiceDate": BATCH_DATE
            ,"ConfirmedDeliveryTime": "NULL"
            ,"ConfirmedReceivedBy": "NULL"
        })
        for line in [l for l in order_lines if l["OrderID"] == old_order["OrderID"]]:
            order_lines.append({
                **line
                ,"OrderLineID": str(next_id(order_lines, "OrderLineID"))
                ,"OrderID": order_id
                ,"PickingCompletedWhen": "2016-06-01 11:00:00.0000000"
            })
        for line in [l for l in invoice_lines if l["InvoiceID"] == old_invoice["InvoiceID"]]:
            invoice_lines.append({
                **line
                ,"InvoiceLineID": str(next_id(invoice_lines, "InvoiceLineID"))
                ,"InvoiceID": invoice_id
            })

    write_rows("Sales.Customers", customers)
    write_rows("Sales.Orders", orders)
    write_rows("Sales.OrderLines", order_lines)
    write_rows("Sales.Invoices", invoices)
    write_rows("Sales.InvoiceLines", invoice_lines)
    print(f"Created {BATCH_PATH}: {len(CUSTOMER_CHANGES)} changed customers, each with one new order.")
