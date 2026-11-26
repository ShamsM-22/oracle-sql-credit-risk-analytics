-- ============================================================================
-- PART 01 — DATABASE DESIGN
-- Oracle Database 21c XE | Synthetic banking dataset
-- Setup: Execute once in an empty Oracle schema.
-- ============================================================================

-- TASKS
-- ----------------------------------------------------------------------------

-- TASK 01 — Branches
-- Define a branch reference table with a unique branch ID, mandatory name, location fields, and
-- active/inactive status.

-- TASK 02 — Customers
-- Create a customer dimension with individual, sole proprietor and corporate customer types.

-- TASK 03 — Loan products
-- Model loan product categories, repayment types, minimum and maximum amounts, interest rates,
-- and active status.

-- TASK 04 — Currencies
-- Define supported currencies (AZN, USD, EUR) with code and descriptive name; constrain valid
-- status values.

-- TASK 05 — Foreign exchange rates
-- Store exchange rates by currency and rate date; prevent duplicate currency-date pairs and
-- nonpositive rates.

-- TASK 06 — Loans
-- Create the central loan table with links to customers, products, branches and currencies. Add
-- amount, interest-rate and maturity-date rules.

-- TASK 07 — Repayment schedule
-- Model loan installments with unique loan/installment combinations, due dates and nonnegative
-- principal and interest amounts.

-- TASK 08 — Loan payments
-- Capture actual loan payments with payment date, positive paid amount and parent-loan
-- relationship.

-- TASK 09 — Monthly loan snapshots
-- Store loan balances and days past due (DPD) by snapshot date; enforce one row per loan-date
-- pair and nonnegative metrics.

-- ============================================================================

-- SOLUTIONS
-- ============================================================================

-- TASK 01 — Branches
-- ----------------------------------------------------------------------------
CREATE TABLE p02_branches (
    branch_id NUMBER,
    branch_name VARCHAR2(100) NOT NULL,
    region VARCHAR2(50),
    city VARCHAR2(50),
    status VARCHAR2(20) DEFAULT 'ACTIVE' NOT NULL,
    CONSTRAINT pk_p02_branches PRIMARY KEY (branch_id),
    CONSTRAINT ck_p02_branches_status CHECK (status IN ('ACTIVE', 'INACTIVE'))
);

-- TASK 02 — Customers
-- ----------------------------------------------------------------------------
CREATE TABLE p02_customers (
    customer_id NUMBER,
    customer_name VARCHAR2(200) NOT NULL,
    customer_type VARCHAR2(20) NOT NULL,
    segment VARCHAR2(50),
    registration_date DATE,
    status VARCHAR2(20) DEFAULT 'ACTIVE',
    CONSTRAINT pk_p02_customers PRIMARY KEY (customer_id),
    CONSTRAINT ck_p02_customers_type CHECK (
        customer_type IN ('INDIVIDUAL', 'SOLE_PROPRIETOR', 'CORPORATE')
    )
);

-- TASK 03 — Loan products
-- ----------------------------------------------------------------------------
CREATE TABLE p02_loan_products (
    product_id NUMBER,
    product_name VARCHAR2(100) NOT NULL,
    product_category VARCHAR2(30) NOT NULL,
    repayment_type VARCHAR2(20) NOT NULL,
    min_amount NUMBER(15,2),
    max_amount NUMBER(15,2),
    base_interest_rate NUMBER(5,2),
    status VARCHAR2(20) DEFAULT 'ACTIVE' NOT NULL,
    CONSTRAINT pk_p02_loan_products PRIMARY KEY (product_id),
    CONSTRAINT ck_p02_prod_category CHECK (
        product_category IN ('CONSUMER', 'BUSINESS', 'MORTGAGE', 'AUTO')
    ),
    CONSTRAINT ck_p02_prod_repayment CHECK (
        repayment_type IN ('ANNUITY', 'DIFFERENTIAL', 'BULLET')
    ),
    CONSTRAINT ck_p02_prod_min_amount CHECK (min_amount > 0),
    CONSTRAINT ck_p02_prod_interest CHECK (base_interest_rate BETWEEN 0 AND 100),
    CONSTRAINT ck_p02_prod_status CHECK (status IN ('ACTIVE', 'INACTIVE')),
    CONSTRAINT ck_p02_prod_amount_range CHECK (max_amount >= min_amount)
);

-- TASK 04 — Currencies
-- ----------------------------------------------------------------------------
CREATE TABLE p02_currencies (
    currency_code VARCHAR2(3),
    currency_name VARCHAR2(50) NOT NULL,
    status VARCHAR2(20) DEFAULT 'ACTIVE' NOT NULL,
    CONSTRAINT pk_p02_currencies PRIMARY KEY (currency_code),
    CONSTRAINT ck_p02_currencies_code CHECK (currency_code IN ('AZN', 'USD', 'EUR')),
    CONSTRAINT ck_p02_currencies_status CHECK (status IN ('ACTIVE', 'INACTIVE'))
);

-- TASK 05 — Foreign exchange rates
-- ----------------------------------------------------------------------------
CREATE TABLE p02_fx_rates (
    currency_code VARCHAR2(3),
    rate_date DATE,
    rate_to_azn NUMBER(12,6) NOT NULL,
    CONSTRAINT pk_fx_rates PRIMARY KEY (currency_code, rate_date),
    CONSTRAINT ck_p02_fx_rate_positive CHECK (rate_to_azn > 0),
    CONSTRAINT fk_fx_currency FOREIGN KEY (currency_code)
        REFERENCES p02_currencies(currency_code)
);

-- TASK 06 — Loans
-- ----------------------------------------------------------------------------
CREATE TABLE p02_loans (
    loan_id NUMBER(10,0),
    customer_id NUMBER NOT NULL,
    product_id NUMBER NOT NULL,
    branch_id NUMBER NOT NULL,
    currency_code VARCHAR2(3) NOT NULL,
    loan_amount NUMBER(18,2) NOT NULL,
    interest_rate NUMBER(5,2) NOT NULL,
    start_date DATE NOT NULL,
    maturity_date DATE NOT NULL,
    closure_date DATE,
    write_off_date DATE,
    CONSTRAINT pk_p02_loans PRIMARY KEY (loan_id),
    CONSTRAINT ck_p02_loans_amount CHECK (loan_amount > 0),
    CONSTRAINT ck_p02_loans_interest CHECK (interest_rate BETWEEN 0 AND 100),
    CONSTRAINT chk_p02_loans_dates CHECK (maturity_date > start_date),
    CONSTRAINT fk_p02_loans_customer FOREIGN KEY (customer_id)
        REFERENCES p02_customers(customer_id),
    CONSTRAINT fk_p02_loans_product FOREIGN KEY (product_id)
        REFERENCES p02_loan_products(product_id),
    CONSTRAINT fk_p02_loans_branch FOREIGN KEY (branch_id)
        REFERENCES p02_branches(branch_id),
    CONSTRAINT fk_p02_loans_currency FOREIGN KEY (currency_code)
        REFERENCES p02_currencies(currency_code)
);

-- TASK 07 — Repayment schedule
-- ----------------------------------------------------------------------------
CREATE TABLE p02_loan_schedule (
    schedule_id NUMBER(10,0),
    loan_id NUMBER(10,0) NOT NULL,
    installment_no NUMBER(3,0) NOT NULL,
    due_date DATE NOT NULL,
    principal_due NUMBER(18,2) NOT NULL,
    interest_due NUMBER(18,2) NOT NULL,
    CONSTRAINT pk_p02_loan_schedule PRIMARY KEY (schedule_id),
    CONSTRAINT ck_p02_schedule_inst_positive CHECK (installment_no > 0),
    CONSTRAINT ck_p02_schedule_principal CHECK (principal_due >= 0),
    CONSTRAINT ck_p02_schedule_interest CHECK (interest_due >= 0),
    CONSTRAINT uq_loan_installment UNIQUE (loan_id, installment_no),
    CONSTRAINT fk_p02_schedule_loan FOREIGN KEY (loan_id)
        REFERENCES p02_loans(loan_id)
);

-- TASK 08 — Loan payments
-- ----------------------------------------------------------------------------
CREATE TABLE p02_loan_payments (
    payment_id NUMBER(10,0),
    loan_id NUMBER(10,0) NOT NULL,
    payment_date DATE NOT NULL,
    amount_paid NUMBER(18,2) NOT NULL,
    CONSTRAINT pk_p02_loan_payments PRIMARY KEY (payment_id),
    CONSTRAINT ck_p02_payments_positive CHECK (amount_paid > 0),
    CONSTRAINT fk_p02_payments_loan FOREIGN KEY (loan_id)
        REFERENCES p02_loans(loan_id)
);

-- TASK 09 — Monthly loan snapshots
-- ----------------------------------------------------------------------------
CREATE TABLE p02_loan_snapshots (
    loan_id NUMBER(10,0) NOT NULL,
    snapshot_date DATE NOT NULL,
    principal_balance NUMBER(18,2) NOT NULL,
    dpd NUMBER(4,0) NOT NULL,
    CONSTRAINT pk_p02_loan_snapshots PRIMARY KEY (loan_id, snapshot_date),
    CONSTRAINT ck_p02_snapshots_balance CHECK (principal_balance >= 0),
    CONSTRAINT ck_p02_snapshots_dpd CHECK (dpd >= 0),
    CONSTRAINT fk_p02_snapshots_loan FOREIGN KEY (loan_id)
        REFERENCES p02_loans(loan_id)
);
