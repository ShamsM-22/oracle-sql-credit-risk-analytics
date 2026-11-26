-- ============================================================================
-- PART 04 — BANKING RISK ANALYTICS
-- Oracle Database 21c XE | Synthetic banking dataset
-- Setup: Run individual queries after Parts 1 and 2.
-- ============================================================================

-- TASKS
-- ----------------------------------------------------------------------------

-- TASK 01 — April risk buckets including empty categories
-- For 2026-04-30 show CURRENT / EARLY / VKK / NPL categories, loan counts and original-currency
-- balances by category and currency. Include zero-count buckets where possible.

-- TASK 02 — Branch average and maximum DPD
-- At 2026-04-30 return branch loan count, average DPD, and maximum DPD.

-- TASK 03 — Branch 30+ and 90+ delinquency counts
-- At 2026-04-30 count loans with DPD >30 and DPD >90 for every branch.

-- TASK 04 — Monthly DPD trend
-- Compare loan counts, average DPD, maximum DPD, and DPD >30 loans for February, March, April
-- 2026.

-- TASK 05 — March to April branch DPD >30 change
-- By branch calculate number of DPD >30 loans in March and April and the difference.

-- TASK 06 — Branch delinquent exposure in AZN
-- Convert April balances into AZN at the last available FX date. Calculate DPD >30 exposure,
-- overall branch portfolio and its exposure-weighted risk percentage.

-- TASK 07 — Risk by loan product
-- Return product-level total loans, DPD >30 loan ratio and mean DPD for April.

-- TASK 08 — Product risk ranking
-- Rank product types by April mean DPD using DENSE_RANK.

-- TASK 09 — Two riskiest loans in each branch
-- At April snapshot return top two loans per branch by DPD using ROW_NUMBER.

-- TASK 10 — Large DPD jumps
-- Count loans per branch with April DPD at least 25 days above March, plus share of branch loans.

-- TASK 11 — Branch average DPD movement
-- For each branch compare March and April average DPD and calculate the change.

-- TASK 12 — First observed delinquency by loan
-- Show the earliest snapshot where DPD >0 for each loan, retaining never-delayed loans as NULL.

-- TASK 13 — First delinquency events by branch
-- Count loans grouped by branch and the date on which each loan was first observed delinquent.

-- TASK 14 — March-to-April delinquency transitions
-- By branch count NEW_DELAYED (March 0, April >0), CONTINUING_DELAY (both >0), and RECOVERED
-- (March >0, April 0).

-- TASK 15 — Risk migration matrix with April exposure
-- Count loans by March and April risk status and compute April balance in AZN for each migration
-- cell.

-- TASK 16 — Vintage Analysis
-- For February, March and April 2026 snapshots, group loans by their origination quarter and
-- snapshot date. Return loan counts, loans with DPD > 30, average DPD and the percentage of DPD >
-- 30 loans.

-- TASK 17 — Customer Exposure Concentration
-- As of 2026-04-30, calculate each customer’s total loan principal exposure in AZN at the latest
-- available FX rates up to the reporting date, then return the top 3 customers and their shares
-- of the entire bank portfolio.

-- TASK 18 — Branch Concentration Risk — HHI
-- For 2026-04-30 calculate exposure for each branch-customer combination in AZN, then the branch
-- total, unique customer count and Herfindahl-Hirschman Index (HHI) on the 0–10,000 scale.

-- TASK 19 — Portfolio Stress Testing
-- Add 30 days to the DPD of every loan at the April 2026 snapshot. Compare current NPL count (DPD
-- > 90), stressed NPL count, additional NPL loans, and percentage increase for each branch.

-- TASK 20 — Final Banking Risk Dashboard
-- Compare March and April 2026 portfolios by branch: balances in AZN, exposure-weighted PAR30
-- ratios, percentage-point change, newly DPD30+ loans and dense risk-change rank. Use 2026-04-30
-- FX rates for both dates.

-- ============================================================================

-- SOLUTIONS
-- ============================================================================

-- TASK 01 — April risk buckets including empty categories
-- ----------------------------------------------------------------------------
WITH categories AS (
    SELECT 'CURRENT' AS risk_bucket, 1 AS bucket_order FROM dual UNION ALL
    SELECT 'EARLY', 2 FROM dual UNION ALL
    SELECT 'VKK', 3 FROM dual UNION ALL
    SELECT 'NPL', 4 FROM dual
), classified AS (
    SELECT l.currency_code, s.loan_id, s.principal_balance,
           CASE WHEN s.dpd = 0 THEN 'CURRENT'
                WHEN s.dpd BETWEEN 1 AND 30 THEN 'EARLY'
                WHEN s.dpd BETWEEN 31 AND 90 THEN 'VKK'
                ELSE 'NPL' END AS risk_bucket
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
)
SELECT c.currency_code, cat.risk_bucket,
       COUNT(cl.loan_id) AS loan_count,
       NVL(SUM(cl.principal_balance), 0) AS balance_native
FROM p02_currencies c
CROSS JOIN categories cat
LEFT JOIN classified cl
  ON cl.currency_code = c.currency_code AND cl.risk_bucket = cat.risk_bucket
GROUP BY c.currency_code, cat.bucket_order, cat.risk_bucket
ORDER BY c.currency_code, cat.bucket_order;

-- TASK 02 — Branch average and maximum DPD
-- ----------------------------------------------------------------------------
SELECT b.branch_id, b.branch_name,
       COUNT(s.loan_id) AS loan_count,
       ROUND(AVG(s.dpd), 2) AS avg_dpd,
       MAX(s.dpd) AS max_dpd
FROM p02_branches b
LEFT JOIN p02_loans l ON l.branch_id = b.branch_id
LEFT JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 03 — Branch 30+ and 90+ delinquency counts
-- ----------------------------------------------------------------------------
SELECT b.branch_id, b.branch_name,
       COUNT(s.loan_id) AS total_loans,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd30_plus,
       COUNT(CASE WHEN s.dpd > 90 THEN 1 END) AS dpd90_plus
FROM p02_branches b
LEFT JOIN p02_loans l ON l.branch_id = b.branch_id
LEFT JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 04 — Monthly DPD trend
-- ----------------------------------------------------------------------------
SELECT s.snapshot_date, COUNT(*) AS loan_count,
       ROUND(AVG(s.dpd), 2) AS avg_dpd,
       MAX(s.dpd) AS max_dpd,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd30_plus
FROM p02_loan_snapshots s
WHERE s.snapshot_date IN (
    DATE '2026-02-28', DATE '2026-03-31', DATE '2026-04-30'
)
GROUP BY s.snapshot_date
ORDER BY s.snapshot_date;

-- TASK 05 — March to April branch DPD >30 change
-- ----------------------------------------------------------------------------
SELECT b.branch_id, b.branch_name,
       COUNT(CASE WHEN s.snapshot_date = DATE '2026-03-31' AND s.dpd > 30
                  THEN 1 END) AS mar_dpd30_plus,
       COUNT(CASE WHEN s.snapshot_date = DATE '2026-04-30' AND s.dpd > 30
                  THEN 1 END) AS apr_dpd30_plus,
       COUNT(CASE WHEN s.snapshot_date = DATE '2026-04-30' AND s.dpd > 30
                  THEN 1 END) -
       COUNT(CASE WHEN s.snapshot_date = DATE '2026-03-31' AND s.dpd > 30
                  THEN 1 END) AS change_in_loan_count
FROM p02_branches b
LEFT JOIN p02_loans l ON l.branch_id = b.branch_id
LEFT JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id
 AND s.snapshot_date IN (DATE '2026-03-31', DATE '2026-04-30')
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- TASK 06 — Branch delinquent exposure in AZN
-- ----------------------------------------------------------------------------
WITH fx AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER(PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
), loan_balance AS (
    SELECT l.branch_id, s.dpd,
           s.principal_balance *
           CASE WHEN l.currency_code = 'AZN' THEN 1
                ELSE f.rate_to_azn END AS balance_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
    LEFT JOIN fx f ON f.currency_code = l.currency_code AND f.rn = 1
), branch_totals AS (
    SELECT branch_id,
           SUM(balance_azn) AS portfolio_azn,
           SUM(CASE WHEN dpd > 30 THEN balance_azn ELSE 0 END)
               AS risk_balance_azn
    FROM loan_balance GROUP BY branch_id
)
SELECT branch_id, ROUND(portfolio_azn, 2) AS portfolio_azn,
       ROUND(risk_balance_azn, 2) AS risk_balance_azn,
       ROUND(100 * risk_balance_azn / NULLIF(portfolio_azn, 0), 2)
           AS risk_ratio_pct
FROM branch_totals
ORDER BY branch_id;

-- TASK 07 — Risk by loan product
-- ----------------------------------------------------------------------------
SELECT p.product_id, p.product_name,
       COUNT(s.loan_id) AS loan_count,
       COUNT(CASE WHEN s.dpd > 30 THEN 1 END) AS dpd30_plus,
       ROUND(100 * COUNT(CASE WHEN s.dpd > 30 THEN 1 END) /
             NULLIF(COUNT(s.loan_id), 0), 2) AS risk_ratio_pct,
       ROUND(AVG(s.dpd), 2) AS avg_dpd
FROM p02_loan_products p
LEFT JOIN p02_loans l ON l.product_id = p.product_id
LEFT JOIN p02_loan_snapshots s
  ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
GROUP BY p.product_id, p.product_name
ORDER BY p.product_id;

-- TASK 08 — Product risk ranking
-- ----------------------------------------------------------------------------
WITH product_risk AS (
    SELECT p.product_id, p.product_name,
           ROUND(AVG(s.dpd), 2) AS avg_dpd
    FROM p02_loan_products p
    JOIN p02_loans l ON l.product_id = p.product_id
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
    GROUP BY p.product_id, p.product_name
)
SELECT product_id, product_name, avg_dpd,
       DENSE_RANK() OVER (ORDER BY avg_dpd DESC) AS risk_rank
FROM product_risk
ORDER BY risk_rank, product_id;

-- TASK 09 — Two riskiest loans in each branch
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

-- TASK 10 — Large DPD jumps
-- ----------------------------------------------------------------------------
WITH paired AS (
    SELECT l.branch_id, l.loan_id,
           mar.dpd AS mar_dpd, apr.dpd AS apr_dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots mar
      ON mar.loan_id = l.loan_id AND mar.snapshot_date = DATE '2026-03-31'
    JOIN p02_loan_snapshots apr
      ON apr.loan_id = l.loan_id AND apr.snapshot_date = DATE '2026-04-30'
)
SELECT branch_id, COUNT(*) AS total_loans,
       COUNT(CASE WHEN apr_dpd - mar_dpd >= 25 THEN 1 END) AS big_jump_count,
       ROUND(100 * COUNT(CASE WHEN apr_dpd - mar_dpd >= 25 THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS big_jump_pct
FROM paired GROUP BY branch_id
ORDER BY branch_id;

-- TASK 11 — Branch average DPD movement
-- ----------------------------------------------------------------------------
WITH branch_month AS (
    SELECT l.branch_id, s.snapshot_date, AVG(s.dpd) AS avg_dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
    WHERE s.snapshot_date IN (DATE '2026-03-31', DATE '2026-04-30')
    GROUP BY l.branch_id, s.snapshot_date
), pivoted AS (
    SELECT branch_id,
           MAX(CASE WHEN snapshot_date = DATE '2026-03-31' THEN avg_dpd END)
               AS mar_avg_dpd,
           MAX(CASE WHEN snapshot_date = DATE '2026-04-30' THEN avg_dpd END)
               AS apr_avg_dpd
    FROM branch_month GROUP BY branch_id
)
SELECT branch_id, ROUND(mar_avg_dpd, 2) AS mar_avg_dpd,
       ROUND(apr_avg_dpd, 2) AS apr_avg_dpd,
       ROUND(apr_avg_dpd - mar_avg_dpd, 2) AS avg_dpd_change
FROM pivoted ORDER BY branch_id;

-- TASK 12 — First observed delinquency by loan
-- ----------------------------------------------------------------------------
SELECT l.loan_id,
       MIN(CASE WHEN s.dpd > 0 THEN s.snapshot_date END)
           AS first_delayed_snapshot
FROM p02_loans l
LEFT JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
GROUP BY l.loan_id
ORDER BY l.loan_id;

-- TASK 13 — First delinquency events by branch
-- ----------------------------------------------------------------------------
WITH first_delay AS (
    SELECT l.branch_id, l.loan_id,
           MIN(CASE WHEN s.dpd > 0 THEN s.snapshot_date END)
               AS first_delay_date
    FROM p02_loans l
    LEFT JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
    GROUP BY l.branch_id, l.loan_id
)
SELECT branch_id, first_delay_date, COUNT(*) AS loans_first_delayed
FROM first_delay
WHERE first_delay_date IS NOT NULL
GROUP BY branch_id, first_delay_date
ORDER BY branch_id, first_delay_date;

-- TASK 14 — March-to-April delinquency transitions
-- ----------------------------------------------------------------------------
WITH paired AS (
    SELECT l.branch_id, l.loan_id,
           mar.dpd AS mar_dpd, apr.dpd AS apr_dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots mar
      ON mar.loan_id = l.loan_id AND mar.snapshot_date = DATE '2026-03-31'
    JOIN p02_loan_snapshots apr
      ON apr.loan_id = l.loan_id AND apr.snapshot_date = DATE '2026-04-30'
)
SELECT branch_id,
       COUNT(CASE WHEN mar_dpd = 0 AND apr_dpd > 0 THEN 1 END)
           AS new_delayed,
       COUNT(CASE WHEN mar_dpd > 0 AND apr_dpd > 0 THEN 1 END)
           AS continuing_delay,
       COUNT(CASE WHEN mar_dpd > 0 AND apr_dpd = 0 THEN 1 END)
           AS recovered_loans
FROM paired GROUP BY branch_id
ORDER BY branch_id;

-- TASK 15 — Risk migration matrix with April exposure
-- ----------------------------------------------------------------------------
WITH fx AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER (PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
), paired AS (
    SELECT l.loan_id,
           CASE WHEN mar.dpd = 0 THEN 'CURRENT'
                WHEN mar.dpd <= 30 THEN 'EARLY'
                WHEN mar.dpd <= 90 THEN 'VKK' ELSE 'NPL' END AS mar_status,
           CASE WHEN apr.dpd = 0 THEN 'CURRENT'
                WHEN apr.dpd <= 30 THEN 'EARLY'
                WHEN apr.dpd <= 90 THEN 'VKK' ELSE 'NPL' END AS apr_status,
           apr.principal_balance *
               CASE WHEN l.currency_code = 'AZN' THEN 1
                    ELSE fx.rate_to_azn END AS apr_balance_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots mar
      ON mar.loan_id = l.loan_id AND mar.snapshot_date = DATE '2026-03-31'
    JOIN p02_loan_snapshots apr
      ON apr.loan_id = l.loan_id AND apr.snapshot_date = DATE '2026-04-30'
    LEFT JOIN fx ON fx.currency_code = l.currency_code AND fx.rn = 1
)
SELECT mar_status, apr_status, COUNT(*) AS loan_count,
       ROUND(SUM(apr_balance_azn), 2) AS april_balance_azn
FROM paired
GROUP BY mar_status, apr_status
ORDER BY mar_status, apr_status;

-- TASK 16 — Vintage Analysis
-- ----------------------------------------------------------------------------
-- Cohort vintage by origination quarter and report date.
-- Ratio is loan-count based, not exposure-weighted.
WITH vintage_cte AS (
    SELECT l.loan_id, TRUNC(l.start_date, 'Q') AS vintage_quarter,
           s.snapshot_date, s.dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots s ON s.loan_id = l.loan_id
    WHERE s.snapshot_date IN (
        DATE '2026-02-28', DATE '2026-03-31', DATE '2026-04-30'
    )
)
SELECT vintage_quarter, snapshot_date,
       COUNT(*) AS total_loans,
       COUNT(CASE WHEN dpd > 30 THEN 1 END) AS dpd_30_plus,
       ROUND(COUNT(CASE WHEN dpd > 30 THEN 1 END) * 100 /
             NULLIF(COUNT(*), 0), 2) AS risk_ratio_pct,
       ROUND(AVG(dpd), 2) AS avg_dpd
FROM vintage_cte
GROUP BY vintage_quarter, snapshot_date
ORDER BY vintage_quarter, snapshot_date;

-- TASK 17 — Customer Exposure Concentration
-- ----------------------------------------------------------------------------
-- Top-3 customer exposure as at 2026-04-30, converted to AZN.
-- Uses the last FX quote up to the reporting date; AZN needs no rate row.
WITH rate_cte AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER (
               PARTITION BY currency_code ORDER BY rate_date DESC
           ) AS rn
    FROM p02_fx_rates
    WHERE rate_date <= DATE '2026-04-30'
),
exposure_cte AS (
    SELECT l.customer_id,
           SUM(s.principal_balance *
               CASE WHEN l.currency_code = 'AZN' THEN 1
                    ELSE r.rate_to_azn END) AS total_exposure_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id
     AND s.snapshot_date = DATE '2026-04-30'
    LEFT JOIN rate_cte r
      ON r.currency_code = l.currency_code AND r.rn = 1
    GROUP BY l.customer_id
),
ranked AS (
    SELECT customer_id, total_exposure_azn,
           SUM(total_exposure_azn) OVER () AS bank_total_azn,
           ROW_NUMBER() OVER (
               ORDER BY total_exposure_azn DESC NULLS LAST, customer_id
           ) AS exposure_rank
    FROM exposure_cte
)
SELECT customer_id,
       ROUND(total_exposure_azn, 2) AS total_exposure_azn,
       ROUND(total_exposure_azn * 100 / NULLIF(bank_total_azn, 0), 2)
           AS portfolio_share_pct,
       exposure_rank
FROM ranked
WHERE exposure_rank <= 3
ORDER BY exposure_rank;

-- TASK 18 — Branch Concentration Risk — HHI
-- ----------------------------------------------------------------------------
-- Branch concentration, HHI on 0..10,000 scale.
-- Values are not rounded before squaring shares.
WITH rate_cte AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER(PARTITION BY currency_code ORDER BY rate_date DESC) rn
    FROM p02_fx_rates WHERE rate_date <= DATE '2026-04-30'
),
customer_exposure AS (
    SELECT l.branch_id, l.customer_id,
           SUM(s.principal_balance *
               CASE WHEN l.currency_code = 'AZN' THEN 1
                    ELSE r.rate_to_azn END) AS customer_exposure_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
    LEFT JOIN rate_cte r
      ON r.currency_code = l.currency_code AND r.rn = 1
    GROUP BY l.branch_id, l.customer_id
),
branch_exposure AS (
    SELECT branch_id, customer_id, customer_exposure_azn,
           SUM(customer_exposure_azn) OVER(PARTITION BY branch_id) AS branch_total_azn
    FROM customer_exposure
)
SELECT branch_id,
       ROUND(MAX(branch_total_azn), 2) AS branch_total_azn,
       COUNT(*) AS customer_count,
       ROUND(SUM(POWER(customer_exposure_azn /
                       NULLIF(branch_total_azn, 0), 2)) * 10000, 2) AS hhi
FROM branch_exposure
GROUP BY branch_id
ORDER BY hhi DESC NULLS LAST, branch_id;

-- TASK 19 — Portfolio Stress Testing
-- ----------------------------------------------------------------------------
-- Illustrative stress: add 30 DPD to the April snapshot of each loan.
-- Relative NPL increase is undefined (NULL) when baseline NPL count is zero.
WITH stress_cte AS (
    SELECT l.branch_id, l.loan_id, s.dpd, s.dpd + 30 AS stressed_dpd
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id AND s.snapshot_date = DATE '2026-04-30'
),
branch_npl AS (
    SELECT branch_id,
           COUNT(CASE WHEN dpd > 90 THEN 1 END) AS current_npl_count,
           COUNT(CASE WHEN stressed_dpd > 90 THEN 1 END) AS stressed_npl_count
    FROM stress_cte GROUP BY branch_id
)
SELECT branch_id, current_npl_count, stressed_npl_count,
       stressed_npl_count - current_npl_count AS additional_npl,
       ROUND((stressed_npl_count - current_npl_count) * 100 /
             NULLIF(current_npl_count, 0), 2) AS npl_increase_pct
FROM branch_npl
ORDER BY branch_id;

-- TASK 20 — Final Banking Risk Dashboard
-- ----------------------------------------------------------------------------
-- March / April 2026 branch risk dashboard.
-- PAR30 is an EXPOSURE-WEIGHTED share; do not confuse with count-based delinquency.
-- Common 2026-04-30 FX valuation for both months, for comparability.
WITH rate_cte AS (
    SELECT currency_code, rate_to_azn,
           ROW_NUMBER() OVER (
               PARTITION BY currency_code ORDER BY rate_date DESC
           ) AS rn
    FROM p02_fx_rates
    WHERE rate_date <= DATE '2026-04-30'
),
loan_risk AS (
    SELECT l.branch_id, l.loan_id, s.snapshot_date, s.dpd,
           LAG(s.dpd) OVER (
               PARTITION BY l.loan_id ORDER BY s.snapshot_date
           ) AS prev_dpd,
           s.principal_balance *
               CASE WHEN l.currency_code = 'AZN' THEN 1
                    ELSE r.rate_to_azn END AS balance_azn
    FROM p02_loans l
    JOIN p02_loan_snapshots s
      ON s.loan_id = l.loan_id
     AND s.snapshot_date IN (
         DATE '2026-02-28', DATE '2026-03-31', DATE '2026-04-30'
     )
    LEFT JOIN rate_cte r
      ON r.currency_code = l.currency_code AND r.rn = 1
),
branch_risk AS (
    SELECT branch_id,
           SUM(CASE WHEN snapshot_date = DATE '2026-03-31'
                    THEN balance_azn ELSE 0 END) AS mar_portfolio_azn,
           SUM(CASE WHEN snapshot_date = DATE '2026-04-30'
                    THEN balance_azn ELSE 0 END) AS apr_portfolio_azn,
           SUM(CASE WHEN snapshot_date = DATE '2026-03-31' AND dpd > 30
                    THEN balance_azn ELSE 0 END) AS mar_par30_balance_azn,
           SUM(CASE WHEN snapshot_date = DATE '2026-04-30' AND dpd > 30
                    THEN balance_azn ELSE 0 END) AS apr_par30_balance_azn,
           COUNT(CASE WHEN snapshot_date = DATE '2026-04-30'
                           AND prev_dpd <= 30 AND dpd > 30 THEN 1 END)
               AS new_dpd30_plus
    FROM loan_risk
    WHERE snapshot_date IN (DATE '2026-03-31', DATE '2026-04-30')
    GROUP BY branch_id
),
metrics AS (
    SELECT branch_id, mar_portfolio_azn, apr_portfolio_azn, new_dpd30_plus,
           mar_par30_balance_azn / NULLIF(mar_portfolio_azn, 0) AS mar_par30_ratio,
           apr_par30_balance_azn / NULLIF(apr_portfolio_azn, 0) AS apr_par30_ratio
    FROM branch_risk
)
SELECT branch_id,
       ROUND(mar_portfolio_azn, 2) AS mar_portfolio_azn,
       ROUND(apr_portfolio_azn, 2) AS apr_portfolio_azn,
       ROUND(mar_par30_ratio * 100, 2) AS mar_par30_pct,
       ROUND(apr_par30_ratio * 100, 2) AS apr_par30_pct,
       ROUND((apr_par30_ratio - mar_par30_ratio) * 100, 2) AS par30_change_pp,
       new_dpd30_plus,
       DENSE_RANK() OVER (
           ORDER BY (apr_par30_ratio - mar_par30_ratio) DESC NULLS LAST
       ) AS risk_rank
FROM metrics
ORDER BY risk_rank, branch_id;
