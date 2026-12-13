# Digital Banking Transaction & Fraud Detection System (SQL)

A relational database and analytical engine built in **MySQL 8.0** to manage banking accounts, process ACID-compliant fund transfers, and detect suspicious transaction patterns in real time.

## Key Features
- **3NF Normalized Schema:** 5 core tables (`customers`, `accounts`, `merchants`, `transactions`, `fraud_alerts`) with strict referential integrity and `CHECK` constraints.
- **ACID-Compliant Fund Transfers:** Stored procedure (`sp_transfer_funds`) using `START TRANSACTION`, row-level locking (`FOR UPDATE`), and `ROLLBACK` on insufficient funds.
- **Automated Fraud Flagging:** `AFTER INSERT` trigger that automatically logs high-value debit alerts.
- **Advanced Fraud Analytics:** Window functions (`LAG`, `AVG() OVER`, `DENSE_RANK`) and CTEs to detect rapid-fire transactions, impossible travel (different cities within 30 mins), and spending anomalies.
- **Performance Tuning:** Composite B-Tree indexes tailored for time-series transaction lookups.

## Repository Structure
- `01_schema_and_seed.sql` – Database schema, constraints, composite indexes, and sample dataset.
- `02_procedures_triggers_analytics.sql` – Stored procedures, triggers, views, and analytical fraud queries.

## Live Demo
- Run & Test Queries Live on DB-Fiddle: [https://www.db-fiddle.com/f/e2z1JKAvKDCg4aRvLUQMvM/1]
