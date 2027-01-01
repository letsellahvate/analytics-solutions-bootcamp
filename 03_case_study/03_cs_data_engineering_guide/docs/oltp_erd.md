# Source database diagram

The tables from `asb_oltp.duckdb` that feed the warehouse, with their keys and main columns. Purchasing orders, stock movements, payments and temperature readings are also loaded, but are not shown. The full definitions are in `src/sql/oltp`.

```mermaid
erDiagram
    countries ||--o{ state_provinces : has
    state_provinces ||--o{ cities : has
    cities ||--o{ customers : "delivery city"
    customer_categories ||--o{ customers : groups
    buying_groups |o--o{ customers : "buys for"
    customers ||--o{ customers : "bill to"

    customers ||--o{ orders : places
    people ||--o{ orders : "salesperson, picker"
    orders |o--o| orders : "backorder"
    orders ||--|{ order_lines : contains
    orders ||--o| invoices : "invoiced as"
    customers ||--o{ invoices : receives
    people ||--o{ invoices : "salesperson, packer"
    invoices ||--|{ invoice_lines : contains

    stock_items ||--o{ order_lines : "ordered in"
    stock_items ||--o{ invoice_lines : "sold in"
    suppliers ||--o{ stock_items : supplies
    colors |o--o{ stock_items : colours
    package_types ||--o{ stock_items : "unit, outer package"
    stock_items ||--o{ stock_item_stock_groups : "belongs to"
    stock_groups ||--o{ stock_item_stock_groups : includes

    countries {
        int CountryID PK
        string CountryName
        string Region
    }
    state_provinces {
        int StateProvinceID PK
        int CountryID FK
        string StateProvinceName
        string SalesTerritory
    }
    cities {
        int CityID PK
        int StateProvinceID FK
        string CityName
    }
    customer_categories {
        int CustomerCategoryID PK
        string CustomerCategoryName
    }
    buying_groups {
        int BuyingGroupID PK
        string BuyingGroupName
    }
    customers {
        int CustomerID PK
        int BillToCustomerID FK
        int CustomerCategoryID FK
        int BuyingGroupID FK
        int DeliveryCityID FK
        string CustomerName
        decimal CreditLimit
        date AccountOpenedDate
    }
    people {
        int PersonID PK
        string FullName
        boolean IsEmployee
        boolean IsSalesperson
    }
    orders {
        int OrderID PK
        int CustomerID FK
        int SalespersonPersonID FK
        int PickedByPersonID FK
        int BackorderOrderID FK
        date OrderDate
        date ExpectedDeliveryDate
    }
    order_lines {
        int OrderLineID PK
        int OrderID FK
        int StockItemID FK
        int Quantity
        int PickedQuantity
        decimal UnitPrice
        decimal TaxRate
    }
    invoices {
        int InvoiceID PK
        int OrderID FK
        int CustomerID FK
        int SalespersonPersonID FK
        int PackedByPersonID FK
        date InvoiceDate
        timestamp ConfirmedDeliveryTime
    }
    invoice_lines {
        int InvoiceLineID PK
        int InvoiceID FK
        int StockItemID FK
        int Quantity
        decimal UnitPrice
        decimal TaxAmount
        decimal LineProfit
        decimal ExtendedPrice
    }
    stock_items {
        int StockItemID PK
        int SupplierID FK
        int ColorID FK
        int UnitPackageID FK
        int OuterPackageID FK
        string StockItemName
        string Brand
    }
    suppliers {
        int SupplierID PK
        string SupplierName
    }
    colors {
        int ColorID PK
        string ColorName
    }
    package_types {
        int PackageTypeID PK
        string PackageTypeName
    }
    stock_groups {
        int StockGroupID PK
        string StockGroupName
    }
    stock_item_stock_groups {
        int StockItemStockGroupID PK
        int StockItemID FK
        int StockGroupID FK
    }
```
