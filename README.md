# Olist E-commerce Analysis: Revenue, Delivery Delays, Retention and Customer Segmentation

An end-to-end analysis of about 100,000 orders from Olist, a Brazilian online marketplace, using **MySQL**, **Python (pandas)** and **Power BI**.

![Executive Summary dashboard](dashboard/page1_executive_summary.png)

## Business problem

You are an analyst at a marketplace. Leadership wants to know where revenue comes from, why customer satisfaction is uneven, and why so few customers come back. This project answers those questions with SQL, then turns the results into a three-page dashboard and a set of recommendations.

## Tools

| Tool | Used for |
|---|---|
| MySQL 8 | Database, data-quality checks, business queries (joins, CTEs, window functions) |
| Python (pandas, SQLAlchemy) | Loading data, RFM customer segmentation |
| Power BI Desktop | Three-page interactive dashboard (DAX measures, slicers, relationships) |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle: orders from 2016 to 2018 across 9 related tables (8 used here; the geolocation table was not needed).

| Table | Rows |
|---|---|
| customers | 99,441 |
| orders | 99,441 |
| order_items | 112,650 |
| order_payments | 103,886 |
| order_reviews | 99,224 |
| products | 32,951 |
| sellers | 3,095 |
| category_translation | 71 |

The data files are not included in this repository. Download them from Kaggle.

All money values are in **Brazilian reais (R$)**.

## Data quality checks and cleaning decisions

Before any analysis I checked what was inside the data:

1. **Order status:** 97.02% of orders (96,478) are `delivered`. The rest never completed.
2. **Missing delivery dates:** 8 orders are marked `delivered` but have no delivery date. They are excluded from delivery analysis, which leaves **96,470** orders.
3. **Duplicates:** no duplicate `order_id` or `customer_id`. But 547 orders have more than one review, so reviews are reduced to **one per order (the most recent)** using `ROW_NUMBER()` before joining.
4. **Customers:** `customer_id` is created per order, so people are counted by **`customer_unique_id`**.
5. **Orders with no items:** 775, almost all `unavailable` (603) or `canceled` (164), none delivered. Revenue is therefore calculated on delivered orders only.
6. **Definitions:** revenue = sum of item prices (freight excluded). An order is **late** if it arrived on a later calendar date than the estimated delivery date.
7. **Late 2016** has almost no orders (1 in September, 265 in October, 1 in December), so trends use January 2017 to August 2018.

## Key findings

| # | Question | Finding |
|---|---|---|
| 1 | Revenue trend | Orders grew about 10x during 2017 (750 in January to 7,289 in November), then stayed at roughly 6,000 to 7,000 a month in 2018. Average order value stayed between about R$124 and R$152. Growth came from more orders, not bigger baskets. |
| 2 | Top categories | Revenue is spread out: the top 10 categories make up about 62% of revenue, led by health_beauty (9.3%) and watches_gifts (8.8%). |
| 3 | Top states | São Paulo generates 38% of revenue. SP, RJ and MG together generate about 63%, and the top 10 states about 88%. |
| 4 | Late deliveries | 6.77% of delivered orders (6,534 of 96,470) arrived late. Average delivery took 12.5 days. |
| 5 | Late by state | Among states with 500 or more orders, Maranhão (MA) has the highest late rate at 17.4%. Rio de Janeiro (RJ) has the most late orders (1,495) at a 12.1% rate. |
| 6 | Reviews | Late orders average **2.27 stars** versus **4.29** for on-time orders. 62% of late orders get a 1 or 2 star review, versus 9% of on-time orders. |
| 7 | Repeat purchases | Only **3.0%** of customers (2,801 of 93,358) ordered more than once. |
| 8 | Cohort retention | In the 2017 cohorts I checked (January to April and October to December), month-1 retention was between 0.18% and 0.72%, with no recovery in later months. For example, 40 of 7,060 customers from the November 2017 cohort ordered again the next month. |
| 9 | Payments | Credit card is used in about 77% of delivered orders and is the only method with installments (3.5 on average). Boleto is second at about 20% of orders. |

Delivery time and satisfaction, from the dashboard:

| Delivery time | Orders | Avg review score |
|---|---|---|
| 0 to 7 days | about 31K | 4.41 |
| 8 to 14 days | about 38K | 4.30 |
| 15 to 21 days | about 16K | 4.12 |
| 22+ days | about 12K | 3.06 |

Regions differ too: Pará averages 23.7 days and Maranhão 21.5, while Minas Gerais and Paraná average 11.9.

## RFM customer segmentation

Each customer is scored on **Recency** (days since last order, measured from 2018-08-30), **Frequency** (number of orders) and **Monetary** (total item spend). Recency and Monetary are split into quartiles. Because 97% of customers ordered once, Frequency uses fixed rules instead of quartiles.

| Segment | Rule | Customers | Avg spend (R$) | Total spend (R$) |
|---|---|---|---|---|
| Promising | 1 order, recent (top half by recency) | 45,298 | 138.1 | 6.26M |
| Lost | 1 order, not recent, low spend | 23,283 | 47.2 | 1.10M |
| Win-back | 1 order, not recent, high spend | 21,976 | 233.7 | 5.14M |
| Champions | 2+ orders, recent | 1,549 | 264.1 | 0.41M |
| At Risk | 2+ orders, not recent | 1,252 | 255.0 | 0.32M |

The segment rules are my own choices to keep the groups simple and explainable. They are not an industry standard.

![Customer segments](dashboard/page3_segments.png)

## Dashboard

Three Power BI pages: **Executive Summary** (KPIs, monthly orders, late rate by state, top categories, review score), **Delivery and Satisfaction**, and **Customer Segments**. The file is `dashboard/olist_dashboard.pbix`.

![Delivery and satisfaction](dashboard/page2_delivery.png)

## Recommendations

Each recommendation points back to a finding above. These are ideas to test, not guaranteed results.

1. **Warn customers proactively in slow regions.** Late orders get far lower ratings (2.27 vs 4.29). Maranhão, Ceará and Bahia have the highest late rates among states with 500+ orders, so start delay notifications there.
2. **Review delivery estimates in Rio de Janeiro.** It has the most late orders (1,495) even though its average delivery time (15.2 days) is not among the longest, so the estimates may be too optimistic. This needs checking.
3. **Target the Win-back segment first.** 21,976 customers averaged R$234 in past spend, about R$5.1M in total, but have not ordered for about a year. They look more valuable than the Lost segment, which averaged R$47.
4. **Offer recent one-time buyers a reason to return.** The 45,298 Promising customers bought recently and only once. A second-purchase incentive soon after the first order could lift the 3.0% repeat rate.
5. **Set seller and carrier targets on delivery time.** About 12K orders took more than 21 days and averaged 3.06 stars. Tracking the share of orders over 21 days by region would show where to act.

## Limitations

- The data covers about two years, so the 3.0% repeat rate is within this window only. Customers who joined late had little time to return.
- Late deliveries are strongly **associated** with low ratings. This analysis does not prove lateness alone causes them, since late orders may have other problems too.
- The dashboard excludes the 8 delivered orders with no delivery date, so its revenue differs very slightly from the SQL revenue queries.
- State-level rates only include states with at least 500 delivered orders, to avoid misleading percentages from small samples.

## Repository structure

```
olist-ecommerce-analysis/
├── README.md
├── sql/
│   └── queries.sql          # data checks and the 9 business queries
├── notebooks/
│   └── rfm_analysis.ipynb   # RFM segmentation in Python
└── dashboard/
    ├── olist_dashboard.pbix
    ├── page1_executive_summary.png
    ├── page2_delivery.png
    └── page3_segments.png
```

## How to reproduce

1. Download the dataset from Kaggle and load the 8 tables into a MySQL database named `olist`.
2. Run the data-quality checks and queries in `sql/queries.sql`.
3. In `notebooks/rfm_analysis.ipynb`, replace `your_password` with your own MySQL password and run all cells.
4. Open `dashboard/olist_dashboard.pbix` in Power BI Desktop. It was built on CSV exports of the query and RFM results.

## Author

Fazulur Rahmaan, [LinkedIn](https://www.linkedin.com/in/fazulur-rahmaan)
