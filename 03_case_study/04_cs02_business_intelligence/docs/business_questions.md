# Business questions

These cover January 2017 to August 2018. The full tables are in [query_results.md](../results/query_results.md).

## Overall performance

**1. How are orders and sales changing over time?**
They grew fast in 2017, then levelled off in 2018 at around R$ 840,000 to R$ 990,000 a month. January to August 2018 sales were 2.4 times the same months in 2017.

**2. Which months were the highest and lowest?**
Highest: November 2017 (R$ 1.0 million), the month of Black Friday. Lowest: January 2017 (R$ 120,000).

**3. What is the average value of an order?**
R$ 137, or R$ 160 with freight. The median is only R$ 87, so a few big orders pull the average up.

**4. How many unique customers are there?**
94,703.

**5. What proportion of orders are in each status?**
97.1% are delivered, 1.1% shipped, 0.6% unavailable and 0.6% canceled. The rest are still being processed.

## Customers

**1. Where are the customers?**
Mostly in the southeast. São Paulo state alone has 42% of them.

**2. Which places have the most customers, orders and sales?**
São Paulo (38% of sales), Rio de Janeiro (13%) and Minas Gerais (12%). The top city is São Paulo, then Rio de Janeiro. The order is the same for customers, orders and sales.

**3. How many customers bought again?**
2,884, or 3%.

**4. How are repeat customers different?**
They spend less per order (R$ 123 vs R$ 138) but more in total (R$ 260 vs R$ 138). Their reviews are about the same (4.2 vs 4.1). For 30% of them, the second order was within a day, so it may be part of the same shopping trip.

## Products and sellers

**1. Which categories sell the most?**
By sales: health and beauty, watches and gifts, then bed, bath and table. By orders: bed, bath and table is first.

**2. Which have the highest and lowest order values?**
Highest: computers (R$ 1,232). Lowest: electronics (R$ 62). I only compared categories with at least 100 orders.

**3. Which sellers contribute the most?**
The top seller is `4869f7a5`, with R$ 229,000. That is only 1.7% of sales, so no single seller is too big.

**4. Are sales concentrated?**
Yes. The top 20% of sellers make 83% of sales. The top 20% of products make 75%, and the top 20% of categories 76%.

## Delivery

**1. How long does delivery take?**
Usually 10 days (median). One in ten orders takes more than 23 days.

**2. How many orders are late?**
6.8%. Customers are promised 24 days on average, so most orders arrive early. When an order is late, it is usually late by 7 days.

**3. Where are the most delays?**
- **States:** Alagoas (21.5%), Maranhão (17.5%) and Sergipe (15.4%). Rio de Janeiro has a lower rate (12.1%) but far more late orders (1,495).
- **Categories:** audio (11.8%) and home comfort (9.4%).
- **Sellers:** `06a2c3af` (19%) and `88460e8e` (17.1%).

**4. When does delivery get worse?**
November 2017 (12.4%), February 2018 (14.1%) and March 2018 (19%). Carrier time was longer than usual in all three. In August 2018 delivery was the fastest, but 6.2% were still late because the promised time was cut to 16 days.

## Reviews

**1. How are the scores spread?**
58% give 5 stars and 11% give 1 star. The average is 4.1.

**2. Which categories and sellers have the best and worst reviews?**
- **Best categories:** general interest books (4.5) and luggage (4.4).
- **Worst categories:** office furniture (3.7) and audio (3.8).
- **Best seller:** `ac350871` (4.6). **Worst seller:** `1ca7077d` (2.4).

**3. Do late orders get lower reviews?**
Yes. Late orders average 2.3 and on-time orders 4.3. Orders late by 8 days or more average only 1.7.

**4. What else goes with low reviews?**
I looked at on-time orders only:

- **More than one seller:** 47% low reviews, compared with 9% for one seller.
- **Three or more items:** 29%, compared with 8% for one item.
- **More than 21 days to arrive:** 15%, compared with 7% for a week or less.

Orders from several sellers usually arrive in separate parcels. Maybe customers review before everything arrives, but the data can't confirm that.
