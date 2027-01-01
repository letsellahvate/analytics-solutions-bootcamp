# Solution questions

**1. What are the most important KPIs, and why?**

- **Sales, orders and average order value** show if the business is growing, and if growth comes from more orders or bigger ones.
- **Customers and repeat rate** show if people come back.
- **Late delivery rate** shows if Olist keeps its promise.
- **Average review** shows if customers are happy.

**2. How did you combine datasets with different grains?**

I made two fact tables: one row per order, and one row per item. Items, payments and reviews were reduced to one row per order before joining. For category and seller reviews, each order counts once per category or seller. I then checked that the totals match the raw files.

**3. What are the most important trends or patterns?**

- Sales grew quickly in 2017 and levelled off in 2018.
- Only 3% of customers bought again.
- The top 20% of sellers make 83% of sales.
- Late deliveries jumped in November 2017 and in February and March 2018.

**4. What contributes to late delivery and low reviews?**

- **Late delivery:** mostly carrier time. In 72% of late orders, the seller shipped on time. But sellers still matter: when they ship late, 21% of orders arrive late, compared with 5%.
- **Low reviews:** mainly late delivery. Orders with several sellers or many items also get lower scores.

**5. What would you recommend?**

1. Fix delivery in Rio de Janeiro first, because it has 23% of all late orders.
2. Get extra carrier capacity before busy months like November.
3. Test a second-purchase offer about three to four weeks after the first order.
