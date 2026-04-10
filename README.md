# Airbnb Data Analysis using SQL

## Overview
This project analyzes Airbnb-style booking data using SQL to extract insights on revenue, customer behavior, host performance, and time-based trends.

The dataset follows a star schema structure, commonly used in data warehousing.

---

## Dataset Structure
The project uses five tables:

- `fact_bookings` → Booking transactions (fact table)
- `dim_customer` → Customer details
- `dim_host` → Host information
- `dim_property` → Property details
- `dim_date` → Date attributes

---

## Key Concepts Used
- Joins (INNER JOIN, LEFT JOIN)
- GROUP BY and HAVING
- Subqueries
- Common Table Expressions (CTEs)
- Window Functions (RANK, LAG, SUM OVER)
- CASE WHEN statements
- Aggregate Functions (SUM, AVG, COUNT)

---

## Analysis Performed

### Data Validation
- Checked row counts
- Identified NULL values
- Removed duplicates
- Verified foreign key consistency

### Business Insights
- Revenue analysis by property type
- Top-performing hosts
- Customer segmentation analysis
- Monthly and yearly trends
- City and country-level performance
- Weekend vs weekday booking behavior

### Advanced Analysis
- Ranking property types by revenue
- Identifying top hosts per country
- Year-over-year revenue growth using LAG()
- Running totals using window functions

---

## Key Findings
- Villas and houses generate higher revenue per booking
- Superhosts outperform regular hosts
- Peak bookings occur during mid-year months
- Premium customers spend more per booking
- Revenue is concentrated in select cities and countries

---

## Tools Used
- PostgreSQL
- pgAdmin

---

## Project File
- `airbnb_sql_analysis.sql`

---

## How to Run
1. Load the dataset into a SQL database (PostgreSQL/pgAdmin)
2. Run queries section by section
3. Observe outputs and insights

---

## Author
Riva Chaudhary
