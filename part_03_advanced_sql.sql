-- ============================================================================
-- PART 03 — ADVANCED SQL
-- Oracle Database 21c XE | Synthetic banking dataset
-- Setup: Run individual queries after Parts 1 and 2.
-- ============================================================================

-- TASKS
-- ----------------------------------------------------------------------------

-- TASK 01 — Loan and customer profile
-- Show each loan together with its customer name, type, currency and original amount.

-- TASK 02 — Loan product and branch mapping
-- Join loans, loan products and branches to show the product and location of each loan.

-- TASK 03 — Portfolio size per branch (original currencies)
-- Count loans and sum original-currency principal per branch AND currency. Avoid summing unlike
-- currencies.

-- TASK 04 — Product mix
-- Count loans and unique borrowers by product category.

-- TASK 05 — Portfolio breakdown by currency
-- Show original loan amount and number of loans for each supported currency, including currencies
-- with no loans.

-- TASK 06 — Loans larger than portfolio average
-- Find loans above the average originated amount within their own currency.

-- TASK 07 — Above branch-and-currency average
-- Find loans larger than the average loan in the same branch and currency.

-- TASK 08 — Loans without recorded payments
-- Using NOT EXISTS, list loans for which no payment row exists.

-- TASK 09 — Loans with installments due by report date
-- List loans having at least one installment due by 2026-04-30.
-- Due installments are not necessarily unpaid installments.

-- TASK 10 — Latest available FX rate with correlated subquery
-- Find each currency last rate on or before 2026-04-30 without a window function.

-- TASK 11 — Current portfolio in AZN
-- Use a latest-rate CTE to convert April snapshot balances and return individual exposures.

-- TASK 12 — Branch DPD statistics with CTE
-- Build the April snapshot loan dataset first, then aggregate average and maximum DPD by branch.

-- TASK 13 — Scheduled principal due by April
-- Calculate installment principal due by 2026-04-30 for every loan.

-- TASK 14 — Scheduled installments versus cash payments
-- Compare scheduled principal plus interest due by April with total payments received.
-- Interpret the gap only as an illustrative cash shortfall, not contractual arrears.

-- TASK 15 — Customer portfolio by currency
-- Use a CTE to prepare original-currency amounts then aggregate by customer and currency.

-- TASK 16 — Latest snapshot by loan
-- Return each loan latest available snapshot using ROW_NUMBER.

-- TASK 17 — Rank loans by April balance within each currency
-- Rank April loans within their currency by descending principal balance.

-- TASK 18 — Month-on-month DPD movement
-- Calculate previous DPD and DPD delta for every loan snapshot.

-- TASK 19 — Next snapshot date and DPD
-- Use LEAD to identify the next recorded month-end snapshot for each loan.

-- TASK 20 — Top two loans per branch by DPD
-- Choose two highest-DPD April loans in each branch; break ties deterministically by loan ID.

-- TASK 21 — First and last observed snapshot
-- Show earliest and latest snapshot dates for each loan using analytic MIN and MAX.

-- TASK 22 — First delinquency date per loan
-- Return first observed snapshot with DPD above zero, retaining never-delinquent loans.

-- TASK 23 — Running payments per loan
-- Calculate running cumulative cash payments by date and payment ID.

-- TASK 24 — Running scheduled principal
-- Calculate the cumulative scheduled principal amount across installment numbers.

-- TASK 25 — Monthly portfolio balance and change by currency
-- Show outstanding balance by snapshot date and currency, plus month-on-month change.
-- Do not sum outstanding loan balances across reporting dates.

-- TASK 26 — Average DPD by branch and month
-- Keep loan-level rows but display the corresponding branch-month mean DPD.

-- TASK 27 — Each customer share of portfolio
-- Compute the April portfolio share of each customer after converting balances to AZN.

-- TASK 28 — Risk buckets for April
-- Classify April loans as CURRENT (0), EARLY (1-30), VKK (31-90), NPL (over 90).

-- TASK 29 — Conditional risk counts per branch
-- Calculate April loan counts, DPD above 30 and DPD above 90 by branch.

-- TASK 30 — Monthly DPD pivot using CASE
-- Show Feb, Mar and Apr DPD side by side for every loan.

-- TASK 31 — Replace missing repayment values
-- Display loans and total recorded payments; return 0 when a loan has no payments.

-- TASK 32 — Remaining time to maturity
-- As of April 2026, classify loans as matured, short-term (up to 12 months left), or long-term.

-- TASK 33 — Installment due-date status (archived task)
-- Classify scheduled installments by due date as of April 30, 2026.

-- TASK 34 — Vintage quarter with risk
-- Group April loans by origination quarter (including year); count loans and DPD >30 loans.

-- TASK 35 — DPD migration with LAG
-- Use LAG to compare March and April risk buckets for each loan. Do not discard March before
-- calculating LAG.

-- TASK 36 — March-to-April migration matrix
-- Show transitions from March to April CURRENT/EARLY/VKK/NPL and the count of loans in each
-- movement.

-- TASK 37 — Branch risk deterioration rate
-- Count branch loans moving to a higher risk category from March to April and divide by the full
-- April loan count.

-- TASK 38 — Worsening exposure converted to AZN
-- For worsening March-to-April loans, calculate branch loan counts and April principal exposure
-- in AZN using the latest FX as of April 30.

-- TASK 39 — Three-month continuous deterioration
-- Find loans where February DPD < March DPD < April DPD, then count them per branch.

-- TASK 40 — Integrated branch risk summary
-- Build an April branch-level portfolio view including count, average DPD, DPD >30 count, AZN
-- exposure, exposure-at-risk and relative exposure at risk.

-- ============================================================================

-- SOLUTIONS
-- ============================================================================

-- TASK 01 — Loan and customer profile
-- ----------------------------------------------------------------------------
SELECT l.loan_id, c.customer_id, c.customer_name, c.customer_type,
       l.currency_code, l.loan_amount
FROM p02_loans l
JOIN p02_customers c ON c.customer_id = l.customer_id
ORDER BY l.loan_id;

-- TASK 02 — Loan product and branch mapping
-- ----------------------------------------------------------------------------
SELECT l.loan_id, p.product_name, p.product_category,
       b.branch_name, b.city, l.loan_amount, l.currency_code
FROM p02_loans l
JOIN p02_loan_products p ON p.product_id = l.product_id
JOIN p02_branches b ON b.branch_id = l.branch_id
ORDER BY b.branch_id, l.loan_id;

-- TASK 03 — Portfolio size per branch (original currencies)
-- ----------------------------------------------------------------------------
SELECT b.branch_id, b.branch_name, l.currency_code,
       COUNT(*) AS loan_count, SUM(l.loan_amount) AS original_amount
FROM p02_branches b
JOIN p02_loans l ON l.branch_id = b.branch_id
GROUP BY b.branch_id, b.branch_name, l.currency_code
ORDER BY b.branch_id, l.currency_code;

-- TASK 04 — Product mix
-- ----------------------------------------------------------------------------
SELECT p.product_category,
       COUNT(l.loan_id) AS loan_count,
       COUNT(DISTINCT l.customer_id) AS borrower_count
FROM p02_loan_products p
LEFT JOIN p02_loans l ON l.product_id = p.product_id
GROUP BY p.product_category
ORDER BY p.product_category;

-- TASK 05 — Portfolio breakdown by currency
-- ----------------------------------------------------------------------------
SELECT c.currency_code, c.currency_name,
       COUNT(l.loan_id) AS loan_count,
       NVL(SUM(l.loan_amount), 0) AS principal_native
FROM p02_currencies c
LEFT JOIN p02_loans l ON l.currency_code = c.currency_code
GROUP BY c.currency_code, c.currency_name
ORDER BY c.currency_code;

-- TASK 06 — Loans larger than portfolio average
-- ----------------------------------------------------------------------------
SELECT l.loan_id, l.currency_code, l.loan_amount
FROM p02_loans l
WHERE l.loan_amount > (
    SELECT AVG(x.loan_amount)
    FROM p02_loans x
    WHERE x.currency_code = l.currency_code
)
ORDER BY l.currency_code, l.loan_amount DESC;

-- TASK 07 — Above branch-and-currency average
-- ----------------------------------------------------------------------------
SELECT l.loan_id, l.branch_id, l.currency_code, l.loan_amount
FROM p02_loans l
WHERE l.loan_amount > (
    SELECT AVG(x.loan_amount)
    FROM p02_loans x
    WHERE x.branch_id = l.branch_id
      AND x.currency_code = l.currency_code
)
ORDER BY l.branch_id, l.loan_amount DESC;

-- TASK 08 — Loans without recorded payments
-- ----------------------------------------------------------------------------
SELECT l.loan_id, l.customer_id, l.loan_amount
FROM p02_loans l
WHERE NOT EXISTS (
    SELECT 1 FROM p02_loan_payments p WHERE p.loan_id = l.loan_id
)
ORDER BY l.loan_id;

-- TASK 09 — Loans with installments due by report date
-- ----------------------------------------------------------------------------
SELECT l.loan_id, l.maturity_date
FROM p02_loans l
WHERE EXISTS (
    SELECT 1 FROM p02_loan_schedule sc
    WHERE sc.loan_id = l.loan_id
      AND sc.due_date <= DATE '2026-04-30'
)
ORDER BY l.loan_id;

-- TASK 10 — Latest available FX rate with correlated subquery
-- ----------------------------------------------------------------------------
SELECT f.currency_code, f.rate_date, f.rate_to_azn
FROM p02_fx_rates f
WHERE f.rate_date = (
    SELECT MAX(x.rate_date)
    FROM p02_fx_rates x
    WHERE x.currency_code = f.currency_code
      AND x.rate_date <= DATE '2026-04-30'
)
ORDER BY f.currency_code;

-- TASK 11 — Current portfolio in AZN
-- ----------------------------------------------------------------------------
WITH fx AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER (PARTITION BY currency_code ORDER BY rate_date DESC) AS rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
)
SELECT l.loan_id, l.branch_id, l.currency_code, s.principal_balance,
       ROUND(s.principal_balance *
             CASE WHEN l.currency_code = 'AZN' THEN 1
                  ELSE fx.rate_to_azn END, 2) AS balance_azn
FROM p02_loans l
JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
LEFT JOIN fx ON fx.currency_code = l.currency_code AND fx.rn = 1
ORDER BY l.loan_id;

-- TASK 12 — Branch DPD statistics with CTE
-- ----------------------------------------------------------------------------
WITH april AS (
    SELECT l.branch_id, s.loan_id, s.dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
    WHERE s.snapshot_date = DATE '2026-04-30'
)
SELECT branch_id, COUNT(*) AS loan_count,
       ROUND(AVG(dpd), 2) AS avg_dpd, MAX(dpd) AS max_dpd
FROM april
GROUP BY branch_id
ORDER BY branch_id;

-- TASK 13 — Scheduled principal due by April
-- ----------------------------------------------------------------------------
WITH due_principal AS (
    SELECT loan_id, SUM(principal_due) AS principal_due_to_date
    FROM p02_loan_schedule
    WHERE due_date <= DATE '2026-04-30'
    GROUP BY loan_id
)
SELECT l.loan_id, NVL(d.principal_due_to_date, 0) AS principal_due_to_date
FROM p02_loans l
LEFT JOIN due_principal d ON d.loan_id = l.loan_id
ORDER BY l.loan_id;

-- TASK 14 — Scheduled installments versus cash payments
-- ----------------------------------------------------------------------------
-- This is an illustrative aggregate cash shortfall, not contractual arrears.
-- Payment allocation and charges are not modeled in the synthetic dataset.
WITH due_cte AS (
    SELECT loan_id, SUM(principal_due + interest_due) AS scheduled_due
    FROM p02_loan_schedule
    WHERE due_date <= DATE '2026-04-30'
    GROUP BY loan_id
), paid_cte AS (
    SELECT loan_id, SUM(amount_paid) AS cash_paid
    FROM p02_loan_payments
    WHERE payment_date <= DATE '2026-04-30'
    GROUP BY loan_id
)
SELECT l.loan_id,
       NVL(d.scheduled_due, 0) AS scheduled_due,
       NVL(p.cash_paid, 0) AS cash_paid,
       GREATEST(NVL(d.scheduled_due, 0) - NVL(p.cash_paid, 0), 0)
           AS illustrative_cash_shortfall
FROM p02_loans l
LEFT JOIN due_cte d ON d.loan_id = l.loan_id
LEFT JOIN paid_cte p ON p.loan_id = l.loan_id
ORDER BY l.loan_id;

-- TASK 15 — Customer portfolio by currency
-- ----------------------------------------------------------------------------
WITH customer_loans AS (
    SELECT l.customer_id, l.currency_code, l.loan_id, l.loan_amount
    FROM p02_loans l
)
SELECT customer_id, currency_code,
       COUNT(*) AS loan_count, SUM(loan_amount) AS amount_native
FROM customer_loans
GROUP BY customer_id, currency_code
ORDER BY customer_id, currency_code;

-- TASK 16 — Latest snapshot by loan
-- ----------------------------------------------------------------------------
WITH ranked AS (
    SELECT s.*,
           ROW_NUMBER() OVER (PARTITION BY loan_id ORDER BY snapshot_date DESC) AS rn
    FROM p02_loan_snapshots s
)
SELECT loan_id, snapshot_date, principal_balance, dpd
FROM ranked
WHERE rn = 1
ORDER BY loan_id;

-- TASK 17 — Rank loans by April balance within each currency
-- ----------------------------------------------------------------------------
SELECT l.currency_code, l.loan_id, s.principal_balance,
       DENSE_RANK() OVER (
           PARTITION BY l.currency_code ORDER BY s.principal_balance DESC
       ) AS balance_rank_in_currency
FROM p02_loans l
JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
ORDER BY l.currency_code, balance_rank_in_currency, l.loan_id;

-- TASK 18 — Month-on-month DPD movement
-- ----------------------------------------------------------------------------
SELECT loan_id, snapshot_date, dpd,
       LAG(dpd) OVER (PARTITION BY loan_id ORDER BY snapshot_date) AS prev_dpd,
       dpd - LAG(dpd) OVER (PARTITION BY loan_id ORDER BY snapshot_date)
           AS dpd_change
FROM p02_loan_snapshots
ORDER BY loan_id, snapshot_date;

-- TASK 19 — Next snapshot date and DPD
-- ----------------------------------------------------------------------------
SELECT loan_id, snapshot_date, dpd,
       LEAD(snapshot_date) OVER (PARTITION BY loan_id ORDER BY snapshot_date)
           AS next_snapshot_date,
       LEAD(dpd) OVER (PARTITION BY loan_id ORDER BY snapshot_date)
           AS next_dpd
FROM p02_loan_snapshots
ORDER BY loan_id, snapshot_date;

-- TASK 20 — Top two loans per branch by DPD
-- ----------------------------------------------------------------------------
WITH ranked AS (
    SELECT l.branch_id, l.loan_id, s.dpd,
           ROW_NUMBER() OVER (
               PARTITION BY l.branch_id ORDER BY s.dpd DESC, l.loan_id
           ) AS rn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
)
SELECT branch_id, loan_id, dpd, rn AS branch_risk_rank
FROM ranked WHERE rn <= 2
ORDER BY branch_id, rn;

-- TASK 21 — First and last observed snapshot
-- ----------------------------------------------------------------------------
SELECT DISTINCT loan_id,
       MIN(snapshot_date) OVER (PARTITION BY loan_id) AS first_snapshot_date,
       MAX(snapshot_date) OVER (PARTITION BY loan_id) AS last_snapshot_date
FROM p02_loan_snapshots
ORDER BY loan_id;

-- TASK 22 — First delinquency date per loan
-- ----------------------------------------------------------------------------
SELECT l.loan_id,
       MIN(CASE WHEN s.dpd > 0 THEN s.snapshot_date END)
           AS first_delinquency_date
FROM p02_loans l
LEFT JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
GROUP BY l.loan_id
ORDER BY l.loan_id;

-- TASK 23 — Running payments per loan
-- ----------------------------------------------------------------------------
SELECT loan_id, payment_id, payment_date, amount_paid,
       SUM(amount_paid) OVER (
           PARTITION BY loan_id
           ORDER BY payment_date, payment_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_paid
FROM p02_loan_payments
ORDER BY loan_id, payment_date, payment_id;

-- TASK 24 — Running scheduled principal
-- ----------------------------------------------------------------------------
SELECT loan_id, installment_no, due_date, principal_due,
       SUM(principal_due) OVER (
           PARTITION BY loan_id ORDER BY installment_no
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_principal_due
FROM p02_loan_schedule
ORDER BY loan_id, installment_no;

-- TASK 25 — Monthly portfolio balance and change by currency
-- ----------------------------------------------------------------------------
WITH monthly AS (
    SELECT s.snapshot_date, l.currency_code,
           SUM(s.principal_balance) AS balance_native
    FROM p02_loan_snapshots s
    JOIN p02_loans l ON l.loan_id = s.loan_id
    GROUP BY s.snapshot_date, l.currency_code
)
SELECT snapshot_date, currency_code, balance_native,
       balance_native - LAG(balance_native) OVER (
           PARTITION BY currency_code ORDER BY snapshot_date
       ) AS month_on_month_change_native
FROM monthly
ORDER BY currency_code, snapshot_date;

-- TASK 26 — Average DPD by branch and month
-- ----------------------------------------------------------------------------
SELECT l.branch_id, l.loan_id, s.snapshot_date, s.dpd,
       ROUND(AVG(s.dpd) OVER (
           PARTITION BY l.branch_id, s.snapshot_date
       ), 2) AS branch_month_avg_dpd
FROM p02_loans l
JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
ORDER BY l.branch_id, s.snapshot_date, l.loan_id;

-- TASK 27 — Each customer share of portfolio
-- ----------------------------------------------------------------------------
WITH fx AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER(PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
), exposure AS (
    SELECT l.customer_id,
           SUM(s.principal_balance *
               CASE WHEN l.currency_code = 'AZN' THEN 1
                    ELSE fx.rate_to_azn END) AS exposure_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
    LEFT JOIN fx ON fx.currency_code = l.currency_code AND fx.rn = 1
    GROUP BY l.customer_id
)
SELECT customer_id, ROUND(exposure_azn, 2) AS exposure_azn,
       ROUND(exposure_azn * 100 / NULLIF(SUM(exposure_azn) OVER (), 0), 2)
           AS portfolio_share_pct
FROM exposure
ORDER BY exposure_azn DESC;

-- TASK 28 — Risk buckets for April
-- ----------------------------------------------------------------------------
SELECT loan_id, dpd,
       CASE WHEN dpd = 0 THEN 'CURRENT'
            WHEN dpd BETWEEN 1 AND 30 THEN 'EARLY'
            WHEN dpd BETWEEN 31 AND 90 THEN 'VKK'
            ELSE 'NPL' END AS risk_bucket
FROM p02_loan_snapshots
WHERE snapshot_date = DATE '2026-04-30'
ORDER BY loan_id;

-- TASK 29 — Conditional risk counts per branch
-- ----------------------------------------------------------------------------
SELECT l.branch_id, COUNT(*) AS loan_count,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd30_plus_count,
       COUNT(CASE WHEN s.dpd > 90 THEN 1 END) AS dpd90_plus_count
FROM p02_loans l
JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
GROUP BY l.branch_id
ORDER BY l.branch_id;

-- TASK 30 — Monthly DPD pivot using CASE
-- ----------------------------------------------------------------------------
SELECT loan_id,
       MAX(CASE WHEN snapshot_date = DATE '2026-02-28' THEN dpd END) AS feb_dpd,
       MAX(CASE WHEN snapshot_date = DATE '2026-03-31' THEN dpd END) AS mar_dpd,
       MAX(CASE WHEN snapshot_date = DATE '2026-04-30' THEN dpd END) AS apr_dpd
FROM p02_loan_snapshots
GROUP BY loan_id
ORDER BY loan_id;

-- TASK 31 — Replace missing repayment values
-- ----------------------------------------------------------------------------
SELECT l.loan_id,
       NVL(SUM(p.amount_paid), 0) AS total_paid,
       COUNT(p.payment_id) AS payment_count
FROM p02_loans l
LEFT JOIN p02_loan_payments p ON p.loan_id = l.loan_id
GROUP BY l.loan_id
ORDER BY l.loan_id;

-- TASK 32 — Remaining time to maturity
-- ----------------------------------------------------------------------------
SELECT loan_id, maturity_date,
       CASE WHEN maturity_date <= DATE '2026-04-30' THEN 'MATURED'
            WHEN maturity_date <= ADD_MONTHS(DATE '2026-04-30', 12)
                 THEN 'SHORT_TERM'
            ELSE 'LONG_TERM' END AS maturity_bucket,
       ROUND(MONTHS_BETWEEN(maturity_date, DATE '2026-04-30'), 1)
           AS remaining_months
FROM p02_loans
ORDER BY loan_id;

-- TASK 33 — Installment due-date status (archived task)
-- ----------------------------------------------------------------------------
SELECT sc.loan_id, sc.installment_no, sc.due_date,
       sc.principal_due, sc.interest_due,
       CASE WHEN sc.due_date < DATE '2026-04-30' THEN 'PAST_DUE_DATE'
            WHEN sc.due_date = DATE '2026-04-30' THEN 'DUE_TODAY'
            ELSE 'FUTURE_DUE_DATE' END AS date_bucket
FROM p02_loan_schedule sc
ORDER BY sc.loan_id, sc.installment_no;

-- TASK 34 — Vintage quarter with risk
-- ----------------------------------------------------------------------------
SELECT TRUNC(l.start_date, 'Q') AS vintage_quarter,
       COUNT(*) AS loan_count,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd30_plus_count
FROM p02_loans l
JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
GROUP BY TRUNC(l.start_date, 'Q')
ORDER BY vintage_quarter;

-- TASK 35 — DPD migration with LAG
-- ----------------------------------------------------------------------------
WITH monthly AS (
    SELECT loan_id, snapshot_date, dpd,
           LAG(dpd) OVER (PARTITION BY loan_id ORDER BY snapshot_date)
               AS prev_dpd
    FROM p02_loan_snapshots
    WHERE snapshot_date IN (DATE '2026-03-31', DATE '2026-04-30')
)
SELECT loan_id, prev_dpd AS mar_dpd, dpd AS apr_dpd,
       CASE WHEN prev_dpd = 0 THEN 'CURRENT'
            WHEN prev_dpd BETWEEN 1 AND 30 THEN 'EARLY'
            WHEN prev_dpd BETWEEN 31 AND 90 THEN 'VKK'
            ELSE 'NPL' END AS mar_status,
       CASE WHEN dpd = 0 THEN 'CURRENT'
            WHEN dpd BETWEEN 1 AND 30 THEN 'EARLY'
            WHEN dpd BETWEEN 31 AND 90 THEN 'VKK'
            ELSE 'NPL' END AS apr_status
FROM monthly
WHERE snapshot_date = DATE '2026-04-30'
ORDER BY loan_id;

-- TASK 36 — March-to-April migration matrix
-- ----------------------------------------------------------------------------
WITH status_cte AS (
    SELECT s.loan_id, s.snapshot_date,
           CASE WHEN s.dpd = 0 THEN 'CURRENT'
                WHEN s.dpd BETWEEN 1 AND 30 THEN 'EARLY'
                WHEN s.dpd BETWEEN 31 AND 90 THEN 'VKK'
                ELSE 'NPL' END AS risk_status
    FROM p02_loan_snapshots s
    WHERE s.snapshot_date IN (DATE '2026-03-31', DATE '2026-04-30')
)
SELECT mar.risk_status AS mar_status, apr.risk_status AS apr_status,
       COUNT(*) AS loan_count
FROM status_cte mar
JOIN status_cte apr ON apr.loan_id = mar.loan_id
WHERE mar.snapshot_date = DATE '2026-03-31'
  AND apr.snapshot_date = DATE '2026-04-30'
GROUP BY mar.risk_status, apr.risk_status
ORDER BY mar_status, apr_status;

-- TASK 37 — Branch risk deterioration rate
-- ----------------------------------------------------------------------------
WITH transitions AS (
    SELECT l.branch_id, l.loan_id,
           CASE WHEN mar.dpd = 0 THEN 0
                WHEN mar.dpd <= 30 THEN 1
                WHEN mar.dpd <= 90 THEN 2 ELSE 3 END AS mar_level,
           CASE WHEN apr.dpd = 0 THEN 0
                WHEN apr.dpd <= 30 THEN 1
                WHEN apr.dpd <= 90 THEN 2 ELSE 3 END AS apr_level
    FROM p02_loans l
    JOIN p02_loan_snapshots mar
      ON mar.loan_id = l.loan_id AND mar.snapshot_date = DATE '2026-03-31'
    JOIN p02_loan_snapshots apr
      ON apr.loan_id = l.loan_id AND apr.snapshot_date = DATE '2026-04-30'
)
SELECT b.branch_id, b.branch_name,
       COUNT(t.loan_id) AS total_loans,
       COUNT(CASE WHEN t.apr_level > t.mar_level THEN 1 END) AS worsening_loans,
       ROUND(100 * COUNT(CASE WHEN t.apr_level > t.mar_level THEN 1 END) /
             NULLIF(COUNT(t.loan_id), 0), 2) AS worsening_pct
FROM p02_branches b
LEFT JOIN transitions t ON t.branch_id = b.branch_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 38 — Worsening exposure converted to AZN
-- ----------------------------------------------------------------------------
WITH rate_cte AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER(PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
), movement AS (
    SELECT l.branch_id, l.loan_id, l.currency_code,
           apr.principal_balance,
           CASE WHEN mar.dpd = 0 THEN 0
                WHEN mar.dpd <= 30 THEN 1
                WHEN mar.dpd <= 90 THEN 2 ELSE 3 END AS mar_level,
           CASE WHEN apr.dpd = 0 THEN 0
                WHEN apr.dpd <= 30 THEN 1
                WHEN apr.dpd <= 90 THEN 2 ELSE 3 END AS apr_level
    FROM p02_loans l
    JOIN p02_loan_snapshots mar
      ON mar.loan_id = l.loan_id AND mar.snapshot_date = DATE '2026-03-31'
    JOIN p02_loan_snapshots apr
      ON apr.loan_id = l.loan_id AND apr.snapshot_date = DATE '2026-04-30'
), converted AS (
    SELECT m.branch_id, m.loan_id, m.mar_level, m.apr_level,
           m.principal_balance *
           CASE WHEN m.currency_code = 'AZN' THEN 1
                ELSE fx.rate_to_azn END AS balance_azn
    FROM movement m
    LEFT JOIN rate_cte fx
      ON fx.currency_code = m.currency_code AND fx.rn = 1
)
SELECT b.branch_id, b.branch_name,
       COUNT(CASE WHEN c.apr_level > c.mar_level THEN 1 END)
           AS worsening_loans,
       ROUND(NVL(SUM(CASE WHEN c.apr_level > c.mar_level
                          THEN c.balance_azn ELSE 0 END), 0), 2)
           AS worsening_exposure_azn
FROM p02_branches b
LEFT JOIN converted c ON c.branch_id = b.branch_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 39 — Three-month continuous deterioration
-- ----------------------------------------------------------------------------
WITH trend AS (
    SELECT loan_id,
           MAX(CASE WHEN snapshot_date = DATE '2026-02-28' THEN dpd END) AS feb_dpd,
           MAX(CASE WHEN snapshot_date = DATE '2026-03-31' THEN dpd END) AS mar_dpd,
           MAX(CASE WHEN snapshot_date = DATE '2026-04-30' THEN dpd END) AS apr_dpd
    FROM p02_loan_snapshots
    GROUP BY loan_id
)
SELECT b.branch_id, b.branch_name,
       COUNT(CASE WHEN t.feb_dpd < t.mar_dpd
                       AND t.mar_dpd < t.apr_dpd THEN 1 END)
           AS continuously_worsening_loans
FROM p02_branches b
LEFT JOIN p02_loans l ON l.branch_id = b.branch_id
LEFT JOIN trend t ON t.loan_id = l.loan_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 40 — Integrated branch risk summary
-- ----------------------------------------------------------------------------
WITH rates AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER(PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
), april AS (
    SELECT l.branch_id, l.loan_id, s.dpd,
           s.principal_balance *
           CASE WHEN l.currency_code = 'AZN' THEN 1
                ELSE r.rate_to_azn END AS balance_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
    LEFT JOIN rates r
      ON r.currency_code = l.currency_code AND r.rn = 1
), grouped AS (
    SELECT branch_id, COUNT(*) AS loan_count,
           AVG(dpd) AS avg_dpd,
           COUNT(CASE WHEN dpd > 30 THEN 1 END) AS dpd30_plus_count,
           SUM(balance_azn) AS portfolio_azn,
           SUM(CASE WHEN dpd > 30 THEN balance_azn ELSE 0 END)
               AS par30_balance_azn
    FROM april
    GROUP BY branch_id
)
SELECT branch_id, loan_count, ROUND(avg_dpd, 2) AS avg_dpd,
       dpd30_plus_count,
       ROUND(portfolio_azn, 2) AS portfolio_azn,
       ROUND(par30_balance_azn, 2) AS par30_balance_azn,
       ROUND(100 * par30_balance_azn / NULLIF(portfolio_azn, 0), 2)
           AS par30_pct
FROM grouped
ORDER BY par30_pct DESC NULLS LAST, branch_id;
