USE banking_fraud_db;

-- =========================================================
-- 1. TRIGGER: Automated High-Value Debit Alert
-- =========================================================
DELIMITER //
CREATE TRIGGER trg_high_value_alert
AFTER INSERT ON transactions
FOR EACH ROW
BEGIN
    IF NEW.txn_type = 'DEBIT' AND NEW.amount >= 50000.00 THEN
        INSERT INTO fraud_alerts (txn_id, account_id, alert_reason, severity)
        VALUES (NEW.txn_id, NEW.account_id, 'High-value debit exceeding 50,000 threshold', 'HIGH');
    END IF;
END //
DELIMITER ;

-- =========================================================
-- 2. STORED PROCEDURE: ACID-Compliant Fund Transfer
-- =========================================================
DELIMITER //
CREATE PROCEDURE sp_transfer_funds(
    IN p_from_acc INT,
    IN p_to_acc INT,
    IN p_amount DECIMAL(12, 2),
    IN p_location VARCHAR(50)
)
BEGIN
    DECLARE v_balance DECIMAL(12, 2);

    START TRANSACTION;

    -- Row-level lock to prevent race conditions / double spending
    SELECT balance INTO v_balance
    FROM accounts
    WHERE account_id = p_from_acc AND status = 'ACTIVE'
    FOR UPDATE;

    IF v_balance IS NULL OR v_balance < p_amount THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient funds or inactive account';
    ELSE
        UPDATE accounts SET balance = balance - p_amount WHERE account_id = p_from_acc;
        UPDATE accounts SET balance = balance + p_amount WHERE account_id = p_to_acc;

        INSERT INTO transactions (account_id, txn_type, amount, txn_timestamp, location, status)
        VALUES (p_from_acc, 'TRANSFER', p_amount, NOW(), p_location, 'SUCCESS');

        COMMIT;
    END IF;
END //
DELIMITER ;

-- =========================================================
-- 3. FRAUD ANALYTICS QUERIES
-- =========================================================

-- Query A: Impossible Travel & Rapid Velocity Detection
WITH TxnSequence AS (
    SELECT 
        txn_id,
        account_id,
        amount,
        location,
        txn_timestamp,
        LAG(location) OVER (PARTITION BY account_id ORDER BY txn_timestamp) AS prev_location,
        LAG(txn_timestamp) OVER (PARTITION BY account_id ORDER BY txn_timestamp) AS prev_time
    FROM transactions
    WHERE txn_type = 'DEBIT'
)
SELECT 
    txn_id,
    account_id,
    prev_location,
    location AS current_location,
    TIMESTAMPDIFF(MINUTE, prev_time, txn_timestamp) AS mins_since_last_txn,
    CASE 
        WHEN location <> prev_location AND TIMESTAMPDIFF(MINUTE, prev_time, txn_timestamp) <= 30 
            THEN 'Impossible Travel Alert'
        WHEN TIMESTAMPDIFF(MINUTE, prev_time, txn_timestamp) <= 5 
            THEN 'Rapid Velocity Alert'
    END AS risk_flag
FROM TxnSequence
WHERE (location <> prev_location AND TIMESTAMPDIFF(MINUTE, prev_time, txn_timestamp) <= 30)
   OR TIMESTAMPDIFF(MINUTE, prev_time, txn_timestamp) <= 5;

-- Query B: Spending Anomaly Detection (> 2.5x Avg Spend)
WITH SpendStats AS (
    SELECT 
        t.txn_id,
        c.full_name,
        t.amount,
        ROUND(AVG(t.amount) OVER (PARTITION BY t.account_id), 2) AS avg_account_spend
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    WHERE t.txn_type = 'DEBIT'
)
SELECT 
    txn_id,
    full_name,
    amount,
    avg_account_spend,
    ROUND(amount / avg_account_spend, 2) AS spike_multiplier
FROM SpendStats
WHERE amount > 2.5 * avg_account_spend
ORDER BY spike_multiplier DESC;

-- Query C: Top High-Risk Customers Ranked by City
SELECT 
    c.city,
    c.full_name,
    COUNT(t.txn_id) AS flagged_txns,
    SUM(t.amount) AS total_flagged_amount,
    DENSE_RANK() OVER (PARTITION BY c.city ORDER BY SUM(t.amount) DESC) AS city_risk_rank
FROM customers c
JOIN accounts a ON c.customer_id = a.customer_id
JOIN transactions t ON a.account_id = t.account_id
WHERE t.status = 'FLAGGED'
GROUP BY c.city, c.full_name;

-- =========================================================
-- 4. COMPLIANCE DASHBOARD VIEW
-- =========================================================
CREATE OR REPLACE VIEW v_high_risk_summary AS
SELECT 
    c.full_name,
    a.account_id,
    m.merchant_name,
    m.risk_level AS merchant_risk,
    t.amount,
    t.txn_timestamp,
    t.location
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN customers c ON a.customer_id = c.customer_id
LEFT JOIN merchants m ON t.merchant_id = m.merchant_id
WHERE t.status = 'FLAGGED' OR m.risk_level = 'HIGH';
