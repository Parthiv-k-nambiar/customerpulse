CREATE DATABASE IF NOT EXISTS customerpulse;
USE customerpulse;

CREATE TABLE customers (
  customer_id INT PRIMARY KEY AUTO_INCREMENT,
  gender ENUM('Male','Female','Other'),
  senior_citizen TINYINT(1) DEFAULT 0,
  signup_date DATE NOT NULL,
  churned TINYINT(1) DEFAULT 0,
  churn_date DATE NULL
);

CREATE TABLE subscriptions (
  subscription_id INT PRIMARY KEY AUTO_INCREMENT,
  customer_id INT NOT NULL,
  contract_type ENUM('Month-to-month','One year','Two year'),
  internet_service ENUM('DSL','Fiber optic','None'),
  payment_method VARCHAR(40),
  monthly_charges DECIMAL(8,2),
  total_charges DECIMAL(10,2),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE usage_logs (
  log_id INT PRIMARY KEY AUTO_INCREMENT,
  customer_id INT NOT NULL,
  log_month DATE,
  data_gb DECIMAL(8,2),
  call_minutes INT,
  logins INT,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE support_tickets (
  ticket_id INT PRIMARY KEY AUTO_INCREMENT,
  customer_id INT NOT NULL,
  created_at DATE,
  category VARCHAR(40),
  resolved TINYINT(1),
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE INDEX idx_usage_cust ON usage_logs(customer_id, log_month);
CREATE INDEX idx_tix_cust ON support_tickets(customer_id);
