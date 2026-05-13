# 🛒 Brazil Olist E-Commerce Analysis Project

## 📊 Dashboard Pages

### 1. Executive Summary
High-level KPIs and temporal trends for business performance at a glance.
- Total Revenue · Total Orders · Avg Order Value · Avg Review Score · Late Deliveries %
- Monthly Revenue & Orders trend line (Oct 2016 – Aug 2018)
- Orders by Day of Week and Hour of Day distribution
<img width="868" height="486" alt="Screenshot 2026-05-13 225209" src="https://github.com/user-attachments/assets/76ea8309-2f67-4ecf-8328-95e5544496dd" />

### 2. Products & Customers Visualization
Deep-dive into category performance, geographic distribution, and payment behavior.
- Top 10 Categories by Revenue and Items Sold
- Avg Order Value by Category
- Orders by State (choropleth map)
- State Summary Table (orders, revenue, avg order value)
- Payment Method Breakdown (credit card, boleto, debit, voucher)
<img width="869" height="476" alt="Screenshot 2026-05-13 225315" src="https://github.com/user-attachments/assets/81da9e43-13de-4bb9-b022-7cdf6fa2fd92" />

### 3. Delivery & Review Performance
Operational metrics focused on logistics quality and customer satisfaction.
- Late Delivery Rate · Avg Delivery Days · Avg Review Score
- Avg Delivery Days by Customer State
- Review Score Distribution
- On-Time vs Late Deliveries (donut chart)
- Top 5 and Bottom 5 Categories by Review Score
- Orders by Delivery Days (distribution curve)
<img width="869" height="486" alt="Screenshot 2026-05-13 225334" src="https://github.com/user-attachments/assets/7b8dc3a6-8fa9-478b-99f8-68c0390a0dcf" />

## 🔑 Key Findings

| Metric | Value |
|--------|-------|
| Total Revenue | $15.5M |
| Total Orders | 96,399 |
| Avg Order Value | $160.50 |
| Avg Review Score | 4.08 / 5 |
| Late Delivery Rate | 9.1% |
| Avg Delivery Days | 12.43 |

- **São Paulo (SP)** leads all states with 40,474 orders and $5.79M in revenue
- **Health & Beauty** is the top revenue-generating category ($1.41M)
- **Credit card** accounts for ~79% of all transactions
- **Fashion Children** earns the highest avg review score (5.0); **Security & Services** the lowest (2.5)
- Orders peak on **Monday–Thursday** and between **10 AM – 4 PM**

## 🗄️ Database Schema

```
customers ──< orders ──< order_items >── products
                  │                          │
                  ├──< order_payments    category_name_translation
                  └──< order_reviews
                            │
                        order_items >── sellers
```

**Tables:** `customers`, `orders`, `products`, `sellers`, `order_items`, `order_payments`, `order_reviews`, `category_name_translation`

## ⚙️ SQL Highlights

- **Master view** (`vw_fact_orders`) consolidates all 8 tables into a single denormalized fact layer for Power BI consumption
- Delivery performance computed inline using `EXTRACT(EPOCH FROM ...)` with on-time/late classification
- Category names translated from Portuguese via `COALESCE` fallback logic
- Payment method analysis with window functions for percentage share

## 📦 Data Source

[Brazil E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) — Kaggle  
~100K orders from 2016–2018 across multiple Brazilian states.

## 🛠️ Tools & Technologies

- **PostgreSQL** — Data storage, schema design, SQL queries, and view creation
- **Power BI Desktop** — Dashboard design, DAX measures, interactive visuals

