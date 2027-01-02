# Data model

```mermaid
erDiagram
    dim_customer ||--o{ fact_order : places
    dim_date ||--o{ fact_order : "bought on"
    fact_order ||--o{ fact_order_item : contains
    dim_product ||--o{ fact_order_item : "sold as"
    dim_seller ||--o{ fact_order_item : sells

    fact_order {
        string order_id PK "one row per order"
        string customer_unique_id FK
        date purchase_date FK
        string status
        string customer_state
        string customer_city
        decimal sales
        decimal freight
        int review_score
        double delivery_days
        boolean is_late
    }
    fact_order_item {
        string order_id PK, FK "one row per item in an order"
        int order_item_id PK
        string product_id FK
        string seller_id FK
        decimal price
        decimal freight
    }
    dim_customer {
        string customer_unique_id PK
        string customer_type "One-time or Repeat"
    }
    dim_product {
        string product_id PK
        string category
    }
    dim_seller {
        string seller_id PK
        string seller
        string seller_state
    }
    dim_date {
        date date PK
        date month_start
        string month_name
    }
```

The diagram shows the main columns only.

| Table | One row is | Key |
|---|---|---|
| `fact_order` | one order | `order_id` |
| `fact_order_item` | one item in an order | `order_id` + `order_item_id` |
| `dim_customer` | one person | `customer_unique_id` |
| `dim_product` | one product | `product_id` |
| `dim_seller` | one seller | `seller_id` |
| `dim_date` | one day | `date` |

- **Why two fact tables:** reviews, payments and delivery belong to the whole order, but products and sellers belong to each item. Keeping them apart means nothing is counted twice.
- **Why `customer_unique_id`:** `customer_id` changes with every order, so it can't show who bought again.
- **Why state and city are in `fact_order`:** some people move, so I keep where each order was sent.
