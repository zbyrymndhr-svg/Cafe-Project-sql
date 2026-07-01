# ☕ Cafe Sales Data Cleaning & Advanced Analysis (PostgreSQL)

## 📌 Project Overview
As a Mathematics student passionate about Data Engineering, this project demonstrates a complete data cleaning and analytical pipeline implemented entirely in PostgreSQL. The dataset represents cafe sales transactions containing typical real-world discrepancies: duplicate records, corrupted text formats, improper data types, and missing financial metrics.

The goal was to transform this raw, dirty dataset into a production-ready repository to extract critical business intelligence insights.

---

## 🛠️ Data Pipeline & Cleaning Methodology

1. Deduplication: Utilized PostgreSQL system hidden attributes (ctid) to identify and purge perfectly duplicated rows while keeping unique transactions.
2. Text Cleansing & Normalization: Applied Regular Expressions (REGEXP_REPLACE) combined with TRIM and LOWER functions to strip out corrupted characters, unwanted white spaces, and standardize categorical dimensions (items, payments, locations).
3. Null Handling & Imputation: Discovered hidden error strings (ERROR, UNKNOWN) and converted them into native NULL constraints. Executed mathematical reverse-engineering to fill in missing prices and totals logically ($Total = Qty \times UnitPrice$).
4. Data Type Correction: Converted plain text descriptors (character varying) into their robust scientific types including INTEGER, NUMERIC, and DATE.

---

## 📊 Analytical Insights Generated

Through advanced analytical queries, the project answers key business operational questions:
* Core KPIs: Total accumulated revenue, total inventory volume sold, and average order value (AOV).
* Product Performance: Identifying the high-revenue vs high-volume menu items.
* Geographical Trends: Determining branch efficiency and traffic by location.
* Customer Behavior: Analyzing preferred payment mechanisms and peak consumer weekdays using date extraction functions (TO_CHAR).

---

## ⚙️ Technologies Used
* Database Management System: PostgreSQL 
* Admin Tool: pgAdmin 4
* Languages: SQL (DML, DDL, Window Functions)
