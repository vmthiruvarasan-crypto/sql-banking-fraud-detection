-- =========================================================
-- 1. SCHEMA DESIGN (3NF Normalized - MySQL 8.0)
-- =========================================================
CREATE DATABASE IF NOT EXISTS banking_fraud_db;
USE banking_fraud_db;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    city VARCHAR(50) NOT NULL,
    kyc_status ENUM('VERIFIED', 'PENDING') DEFAULT 'VERIFIED',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE accounts (
    account_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    account_type ENUM('SAVINGS', 'CURRENT') NOT NULL,
    balance DECIMAL(12, 2) NOT NULL CHECK (balance >= 0),
    status ENUM('ACTIVE', 'FROZEN', 'CLOSED') DEFAULT 'ACTIVE',
    opened_date DATE NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE merchants (
    merchant_id INT PRIMARY KEY AUTO_INCREMENT,
    merchant_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    city VARCHAR(50) NOT NULL,
    risk_level ENUM('LOW', 'MEDIUM', 'HIGH') DEFAULT 'LOW'
);

CREATE TABLE transactions (
    txn_id INT PRIMARY KEY AUTO_INCREMENT,
    account_id INT NOT NULL,
    merchant_id INT NULL,
    txn_type ENUM('DEBIT', 'CREDIT', 'TRANSFER') NOT NULL,
    amount DECIMAL(12, 2) NOT NULL CHECK (amount > 0),
    txn_timestamp DATETIME NOT NULL,
    location VARCHAR(50) NOT NULL,
    status ENUM('SUCCESS', 'FAILED', 'FLAGGED') DEFAULT 'SUCCESS',
    FOREIGN KEY (account_id) REFERENCES accounts(account_id),
    FOREIGN KEY (merchant_id) REFERENCES merchants(merchant_id)
);

CREATE TABLE fraud_alerts (
    alert_id INT PRIMARY KEY AUTO_INCREMENT,
    txn_id INT NOT NULL,
    account_id INT NOT NULL,
    alert_reason VARCHAR(255) NOT NULL,
    severity ENUM('MEDIUM', 'HIGH', 'CRITICAL') NOT NULL,
    flagged_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (txn_id) REFERENCES transactions(txn_id),
    FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

-- Composite Index for fast time-series & account lookups
CREATE INDEX idx_txn_account_time ON transactions(account_id, txn_timestamp);
CREATE INDEX idx_txn_merchant ON transactions(merchant_id);

-- =========================================================
-- 2. SAMPLE DATA
-- =========================================================
INSERT INTO customers (full_name, email, city, kyc_status) VALUES
('Aravind Krishnan', 'aravind@mail.com', 'Chennai', 'VERIFIED'),
('Divya Nair', 'divya@mail.com', 'Bengaluru', 'VERIFIED'),
('Rohan Verma', 'rohan@mail.com', 'Mumbai', 'VERIFIED'),
('Sneha Iyer', 'sneha@mail.com', 'Chennai', 'PENDING');

INSERT INTO accounts (customer_id, account_type, balance, opened_date) VALUES
(1, 'SAVINGS', 125000.00, '2024-03-10'),
(2, 'SAVINGS', 85000.00, '2024-06-15'),
(3, 'CURRENT', 340000.00, '2023-11-01'),
(4, 'SAVINGS', 42000.00, '2025-01-20');

INSERT INTO merchants (merchant_name, category, city, risk_level) VALUES
('TechZone Electronics', 'Electronics', 'Chennai', 'MEDIUM'),
('QuickPay Crypto', 'Digital Assets', 'Mumbai', 'HIGH'),
('FreshMart Superstore', 'Groceries', 'Bengaluru', 'LOW'),
('SkyHigh Travels', 'Travel', 'Delhi', 'MEDIUM');

INSERT INTO transactions (account_id, merchant_id, txn_type, amount, txn_timestamp, location, status) VALUES
(1, 1, 'DEBIT', 3500.00, '2026-11-01 10:00:00', 'Chennai', 'SUCCESS'),
(1, 1, 'DEBIT', 4200.00, '2026-11-05 14:20:00', 'Chennai', 'SUCCESS'),
(1, 4, 'DEBIT', 28000.00, '2026-11-05 14:35:00', 'Delhi', 'FLAGGED'),
(2, 3, 'DEBIT', 1800.00, '2026-11-02 09:15:00', 'Bengaluru', 'SUCCESS'),
(2, 3, 'DEBIT', 2100.00, '2026-11-04 18:10:00', 'Bengaluru', 'SUCCESS'),
(2, 2, 'DEBIT', 62000.00, '2026-11-06 23:45:00', 'Mumbai', 'FLAGGED'),
(3, 2, 'DEBIT', 45000.00, '2026-11-03 11:00:00', 'Mumbai', 'SUCCESS'),
(3, 2, 'DEBIT', 48000.00, '2026-11-03 11:04:00', 'Mumbai', 'FLAGGED');
