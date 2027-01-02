# Architecture

```mermaid
flowchart TD
    A["Olist CSV files<br/>8 files"] --> B["Raw tables<br/>olist_raw"]
    B --> C["Profiling<br/>what does the data look like?"]
    C -. helps choose .-> D["Quality rules<br/>dq_rules"]
    B --> E["Quality checks<br/>checked_ tables"]
    D --> E
    E -->|passes| F["Valid records<br/>valid_ views"]
    E -->|fails a quarantine rule| G["Quarantine<br/>record and why it failed"]
    E --> H["Quality results<br/>dq_table_results, dq_rule_results"]
    F --> I["Facts and dimensions<br/>olist_mart"]
    I --> J["Semantic layer<br/>orders_report, order_items_report"]
    J --> K["Operations dashboard"]
    G --> L["Data quality dashboard"]
    H --> L

    style F fill:#e8f2fd,stroke:#257de0,color:#1d2733
    style J fill:#e8f2fd,stroke:#257de0,color:#1d2733
    style K fill:#257de0,stroke:#257de0,color:#ffffff
    style G fill:#fdeee6,stroke:#f47230,color:#1d2733
    style L fill:#f47230,stroke:#f47230,color:#1d2733
```

| Schema in Databricks | What it has |
|---|---|
| `workspace.olist_raw` | The files as they came, all as text, plus the file name and load time |
| `workspace.olist_processed` | Rules, checked records, valid records, quarantine and quality results |
| `workspace.olist_mart` | Facts, dimensions and the semantic layer |

A Databricks job called **Olist governed pipeline** runs the 7 notebooks in order.
