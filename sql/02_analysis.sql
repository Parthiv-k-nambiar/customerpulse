USE customerpulse;

-- Overall churn rate
SELECT COUNT(*) AS total, SUM(churned) AS churned,
       ROUND(100 * AVG(churned), 2) AS churn_pct
FROM customers;

-- Churn by contract type
SELECT s.contract_type, COUNT(*) AS customers,
       ROUND(100 * AVG(c.churned), 2) AS churn_pct
FROM customers c
JOIN subscriptions s USING (customer_id)
GROUP BY s.contract_type
ORDER BY churn_pct DESC;

-- Churn by tenure bucket
SELECT CASE
         WHEN TIMESTAMPDIFF(MONTH, signup_date, COALESCE(churn_date, CURDATE())) < 6  THEN '0-5'
         WHEN TIMESTAMPDIFF(MONTH, signup_date, COALESCE(churn_date, CURDATE())) < 12 THEN '6-11'
         WHEN TIMESTAMPDIFF(MONTH, signup_date, COALESCE(churn_date, CURDATE())) < 24 THEN '12-23'
         ELSE '24+'
       END AS tenure_months,
       COUNT(*) AS customers,
       ROUND(100 * AVG(churned), 2) AS churn_pct
FROM customers
GROUP BY tenure_months
ORDER BY MIN(TIMESTAMPDIFF(MONTH, signup_date, COALESCE(churn_date, CURDATE())));

-- Churn by monthly charge band
SELECT FLOOR(s.monthly_charges / 20) * 20 AS charge_band,
       COUNT(*) AS customers,
       ROUND(100 * AVG(c.churned), 2) AS churn_pct
FROM customers c
JOIN subscriptions s USING (customer_id)
GROUP BY charge_band
ORDER BY charge_band;

-- Support tickets vs churn
SELECT CASE WHEN t.n >= 3 THEN '3+' ELSE CAST(t.n AS CHAR) END AS tickets,
       COUNT(*) AS customers,
       ROUND(100 * AVG(c.churned), 2) AS churn_pct
FROM customers c
JOIN (
  SELECT c2.customer_id, COUNT(st.ticket_id) AS n
  FROM customers c2
  LEFT JOIN support_tickets st USING (customer_id)
  GROUP BY c2.customer_id
) t USING (customer_id)
GROUP BY tickets
ORDER BY tickets;

-- Monthly signup cohorts: retention
SELECT DATE_FORMAT(signup_date, '%Y-%m') AS cohort,
       COUNT(*) AS signed_up,
       SUM(1 - churned) AS retained,
       ROUND(100 * AVG(1 - churned), 2) AS retention_pct
FROM customers
GROUP BY cohort
ORDER BY cohort;

-- Usage drop: last 3 months vs prior 3 months
WITH ranked AS (
  SELECT customer_id, data_gb, logins,
         ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY log_month DESC) AS rn
  FROM usage_logs
)
SELECT customer_id,
       AVG(CASE WHEN rn <= 3 THEN logins END) AS recent_logins,
       AVG(CASE WHEN rn BETWEEN 4 AND 6 THEN logins END) AS prior_logins,
       AVG(CASE WHEN rn <= 3 THEN data_gb END) AS recent_gb,
       AVG(CASE WHEN rn BETWEEN 4 AND 6 THEN data_gb END) AS prior_gb
FROM ranked
WHERE rn <= 6
GROUP BY customer_id;

-- Feature view for the ML model
CREATE OR REPLACE VIEW churn_features AS
SELECT c.customer_id, c.gender, c.senior_citizen,
       TIMESTAMPDIFF(MONTH, c.signup_date, COALESCE(c.churn_date, CURDATE())) AS tenure_months,
       s.contract_type, s.internet_service, s.payment_method,
       s.monthly_charges, s.total_charges,
       COALESCE(u.avg_data_gb, 0) AS avg_data_gb,
       COALESCE(u.avg_logins, 0) AS avg_logins,
       COALESCE(t.ticket_count, 0) AS ticket_count,
       c.churned
FROM customers c
JOIN subscriptions s USING (customer_id)
LEFT JOIN (
  SELECT customer_id, AVG(data_gb) AS avg_data_gb, AVG(logins) AS avg_logins
  FROM usage_logs GROUP BY customer_id
) u USING (customer_id)
LEFT JOIN (
  SELECT customer_id, COUNT(*) AS ticket_count
  FROM support_tickets GROUP BY customer_id
) t USING (customer_id);
