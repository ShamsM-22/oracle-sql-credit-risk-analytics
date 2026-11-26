-- ============================================================================
-- PART 02 — SYNTHETIC CREDIT PORTFOLIO DATA
-- Oracle Database 21c XE | Synthetic banking dataset
-- Setup: Run after Part 1 in the same new, empty practice schema.
-- Snapshot balances are illustrative scenarios, not an amortization ledger.
-- ============================================================================

-- TASKS
-- ----------------------------------------------------------------------------

-- TASK 01 — Reference tables and FX rates
-- Insert branches, currencies, five synthetic customers, products, and historical AZN conversion
-- rates.

-- TASK 02 — Loan master records
-- Insert five loans across three branches and AZN/USD/EUR currencies. Total originated principal
-- in original currencies: 260,000 units.

-- TASK 03 — Generate 204 installments (12 + 24 + 36 + 60 + 72)
-- Generate installment dates with ADD_MONTHS and CONNECT BY LEVEL; adjust the final principal
-- installment to eliminate rounding drift.

-- TASK 04 — Synthetic payments
-- Record representative payments for loan-level reconciliation tasks.

-- TASK 05 — Fifteen monthly snapshots (5 loans x 3 dates)
-- Create balance and delinquency scenarios for Feb, Mar, Apr 2026.

-- TASK 06 — Reconciliation and validation
-- Check that schedule rows, principal totals and snapshot counts agree with the documented sample
-- size.

-- ============================================================================

-- SOLUTIONS
-- ============================================================================

-- TASK 01 — Reference tables and FX rates
-- ----------------------------------------------------------------------------
INSERT ALL
    INTO p02_branches (branch_id, branch_name, region, city) VALUES (1, 'Central Baku', 'Absheron', 'Baku')
    INTO p02_branches (branch_id, branch_name, region, city) VALUES (2, 'Ganca', 'West', 'Ganca')
    INTO p02_branches (branch_id, branch_name, region, city) VALUES (3, 'Sumgayit', 'Absheron', 'Sumgayit')
SELECT 1 FROM dual;

INSERT ALL
    INTO p02_currencies (currency_code, currency_name) VALUES ('AZN', 'Azerbaijani Manat')
    INTO p02_currencies (currency_code, currency_name) VALUES ('USD', 'US Dollar')
    INTO p02_currencies (currency_code, currency_name) VALUES ('EUR', 'Euro')
SELECT 1 FROM dual;

INSERT ALL
    INTO p02_customers (customer_id, customer_name, customer_type, segment, registration_date)
        VALUES (101, 'Sample Customer 101', 'INDIVIDUAL', 'RETAIL', DATE '2024-02-01')
    INTO p02_customers (customer_id, customer_name, customer_type, segment, registration_date)
        VALUES (102, 'Sample Trading 102', 'CORPORATE', 'SME', DATE '2023-06-01')
    INTO p02_customers (customer_id, customer_name, customer_type, segment, registration_date)
        VALUES (103, 'Sample Enterprise 103', 'CORPORATE', 'CORPORATE', DATE '2022-08-12')
    INTO p02_customers (customer_id, customer_name, customer_type, segment, registration_date)
        VALUES (105, 'Sample Business 105', 'SOLE_PROPRIETOR', 'SME', DATE '2023-01-14')
    INTO p02_customers (customer_id, customer_name, customer_type, segment, registration_date)
        VALUES (108, 'Sample Client 108', 'INDIVIDUAL', 'RETAIL', DATE '2024-05-20')
SELECT 1 FROM dual;

INSERT ALL
    INTO p02_loan_products (product_id, product_name, product_category, repayment_type,
                            min_amount, max_amount, base_interest_rate)
        VALUES (1, 'Personal Loan', 'CONSUMER', 'ANNUITY', 1000, 50000, 12)
    INTO p02_loan_products (product_id, product_name, product_category, repayment_type,
                            min_amount, max_amount, base_interest_rate)
        VALUES (2, 'SME Working Capital', 'BUSINESS', 'DIFFERENTIAL', 5000, 150000, 10)
    INTO p02_loan_products (product_id, product_name, product_category, repayment_type,
                            min_amount, max_amount, base_interest_rate)
        VALUES (3, 'Business Expansion', 'BUSINESS', 'DIFFERENTIAL', 10000, 250000, 8)
    INTO p02_loan_products (product_id, product_name, product_category, repayment_type,
                            min_amount, max_amount, base_interest_rate)
        VALUES (4, 'Commercial Mortgage', 'MORTGAGE', 'ANNUITY', 20000, 500000, 9.5)
    INTO p02_loan_products (product_id, product_name, product_category, repayment_type,
                            min_amount, max_amount, base_interest_rate)
        VALUES (5, 'Vehicle Finance', 'AUTO', 'ANNUITY', 5000, 75000, 11)
SELECT 1 FROM dual;

INSERT ALL
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('USD', DATE '2026-02-20', 1.680000)
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('USD', DATE '2026-03-20', 1.700000)
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('USD', DATE '2026-04-25', 1.700000)
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('EUR', DATE '2026-02-20', 1.940000)
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('EUR', DATE '2026-03-20', 1.950000)
    INTO p02_fx_rates (currency_code, rate_date, rate_to_azn) VALUES ('EUR', DATE '2026-04-25', 1.980000)
SELECT 1 FROM dual;

-- TASK 02 — Loan master records
-- ----------------------------------------------------------------------------
INSERT ALL
    INTO p02_loans (loan_id, customer_id, product_id, branch_id, currency_code,
                    loan_amount, interest_rate, start_date, maturity_date)
        VALUES (1001, 101, 1, 1, 'AZN', 10000, 12, DATE '2026-01-31', DATE '2027-01-31')
    INTO p02_loans (loan_id, customer_id, product_id, branch_id, currency_code,
                    loan_amount, interest_rate, start_date, maturity_date)
        VALUES (1002, 102, 2, 2, 'USD', 20000, 10, DATE '2025-12-31', DATE '2027-12-31')
    INTO p02_loans (loan_id, customer_id, product_id, branch_id, currency_code,
                    loan_amount, interest_rate, start_date, maturity_date)
        VALUES (1003, 105, 3, 1, 'AZN', 80000, 8, DATE '2025-10-31', DATE '2028-10-31')
    INTO p02_loans (loan_id, customer_id, product_id, branch_id, currency_code,
                    loan_amount, interest_rate, start_date, maturity_date)
        VALUES (1004, 103, 4, 3, 'AZN', 120000, 9.5, DATE '2025-06-30', DATE '2030-06-30')
    INTO p02_loans (loan_id, customer_id, product_id, branch_id, currency_code,
                    loan_amount, interest_rate, start_date, maturity_date)
        VALUES (1005, 108, 5, 2, 'EUR', 30000, 11, DATE '2025-08-31', DATE '2031-08-31')
SELECT 1 FROM dual;

-- TASK 03 — Generate 204 installments (12 + 24 + 36 + 60 + 72)
-- ----------------------------------------------------------------------------
-- Learning simplification: equal PRINCIPAL installments for all five products,
-- including products labeled ANNUITY. Interest here is illustrative, not a
-- contract-grade annuity calculation. Principal installments reconcile exactly.
INSERT INTO p02_loan_schedule (
    schedule_id, loan_id, installment_no, due_date, principal_due, interest_due
)
SELECT
    l.loan_id * 100 + seq.installment_no AS schedule_id,
    l.loan_id,
    seq.installment_no,
    ADD_MONTHS(l.start_date, seq.installment_no) AS due_date,
    CASE
        WHEN seq.installment_no = MONTHS_BETWEEN(l.maturity_date, l.start_date)
        THEN l.loan_amount -
             (seq.installment_no - 1) *
             ROUND(l.loan_amount / MONTHS_BETWEEN(l.maturity_date, l.start_date), 2)
        ELSE ROUND(l.loan_amount / MONTHS_BETWEEN(l.maturity_date, l.start_date), 2)
    END AS principal_due,
    ROUND(
        GREATEST(
            l.loan_amount - (seq.installment_no - 1) *
            ROUND(l.loan_amount / MONTHS_BETWEEN(l.maturity_date, l.start_date), 2),
            0
        ) * l.interest_rate / 1200,
        2
    ) AS interest_due
FROM p02_loans l
CROSS JOIN (
    SELECT LEVEL AS installment_no FROM dual CONNECT BY LEVEL <= 72
) seq
WHERE seq.installment_no <= MONTHS_BETWEEN(l.maturity_date, l.start_date);

-- TASK 04 — Synthetic payments
-- ----------------------------------------------------------------------------
INSERT ALL
    INTO p02_loan_payments VALUES (5001, 1001, DATE '2026-02-28', 833.33)
    INTO p02_loan_payments VALUES (5002, 1001, DATE '2026-03-31', 833.33)
    INTO p02_loan_payments VALUES (5003, 1002, DATE '2026-02-25', 833.33)
    INTO p02_loan_payments VALUES (5004, 1002, DATE '2026-03-15', 633.33)
    INTO p02_loan_payments VALUES (5005, 1003, DATE '2026-03-20', 2222.22)
    INTO p02_loan_payments VALUES (5006, 1004, DATE '2026-03-31', 1000.00)
    INTO p02_loan_payments VALUES (5007, 1004, DATE '2026-04-30', 1000.00)
    INTO p02_loan_payments VALUES (5008, 1005, DATE '2026-02-28', 833.33)
    INTO p02_loan_payments VALUES (5009, 1005, DATE '2026-03-31', 175.00)
SELECT 1 FROM dual;

-- TASK 05 — Fifteen monthly snapshots (5 loans x 3 dates)
-- ----------------------------------------------------------------------------
-- Snapshot figures are hand-authored scenarios; they intentionally do not
-- always equal the calculated amortization balance or payments-to-date.
-- DPD on Apr 30: 1001=20; 1002=46; 1003=29; 1004=0; 1005=41.
INSERT ALL
    INTO p02_loan_snapshots VALUES (1001, DATE '2026-02-28',  9166.67,  0)
    INTO p02_loan_snapshots VALUES (1002, DATE '2026-02-28', 19166.67,  0)
    INTO p02_loan_snapshots VALUES (1003, DATE '2026-02-28', 80000.00,  0)
    INTO p02_loan_snapshots VALUES (1004, DATE '2026-02-28',120000.00,  0)
    INTO p02_loan_snapshots VALUES (1005, DATE '2026-02-28', 29166.67,  0)
    INTO p02_loan_snapshots VALUES (1001, DATE '2026-03-31',  8333.34,  0)
    INTO p02_loan_snapshots VALUES (1002, DATE '2026-03-31', 18533.34, 16)
    INTO p02_loan_snapshots VALUES (1003, DATE '2026-03-31', 73333.33,  0)
    INTO p02_loan_snapshots VALUES (1004, DATE '2026-03-31',119000.00,  0)
    INTO p02_loan_snapshots VALUES (1005, DATE '2026-03-31', 28991.67, 11)
    INTO p02_loan_snapshots VALUES (1001, DATE '2026-04-30',  8333.34, 20)
    INTO p02_loan_snapshots VALUES (1002, DATE '2026-04-30', 18533.34, 46)
    INTO p02_loan_snapshots VALUES (1003, DATE '2026-04-30', 73333.33, 29)
    INTO p02_loan_snapshots VALUES (1004, DATE '2026-04-30',118000.00,  0)
    INTO p02_loan_snapshots VALUES (1005, DATE '2026-04-30', 28991.67, 41)
SELECT 1 FROM dual;

COMMIT;

-- TASK 06 — Reconciliation and validation
-- ----------------------------------------------------------------------------
-- Run each SELECT separately after the INSERTs above.
SELECT 'P02_LOANS' AS object_name, COUNT(*) AS row_count FROM p02_loans
UNION ALL SELECT 'P02_LOAN_SCHEDULE', COUNT(*) FROM p02_loan_schedule
UNION ALL SELECT 'P02_LOAN_PAYMENTS', COUNT(*) FROM p02_loan_payments
UNION ALL SELECT 'P02_LOAN_SNAPSHOTS', COUNT(*) FROM p02_loan_snapshots;
-- Expected: 5 loans, 204 schedule rows, 9 payments, 15 snapshots.

SELECT l.loan_id, l.loan_amount,
       COUNT(sc.schedule_id) AS installment_count,
       ROUND(SUM(sc.principal_due), 2) AS scheduled_principal,
       ROUND(SUM(sc.principal_due) - l.loan_amount, 2) AS principal_difference
FROM p02_loans l
JOIN p02_loan_schedule sc ON sc.loan_id = l.loan_id
GROUP BY l.loan_id, l.loan_amount
ORDER BY l.loan_id;
-- Expected PRINCIPAL_DIFFERENCE: 0 for every loan.

SELECT s.snapshot_date,
       COUNT(*) AS loan_count,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd_30_plus
FROM p02_loan_snapshots s
GROUP BY s.snapshot_date
ORDER BY s.snapshot_date;
-- Expected DPD_30_PLUS: 0, 0, 2 (Feb, Mar, Apr).

SELECT l.currency_code, COUNT(*) AS fx_missing_loans
FROM p02_loans l
WHERE l.currency_code <> 'AZN'
  AND NOT EXISTS (
      SELECT 1 FROM p02_fx_rates f
      WHERE f.currency_code = l.currency_code
        AND f.rate_date <= DATE '2026-04-30'
  )
GROUP BY l.currency_code;
-- Expected: no rows.
