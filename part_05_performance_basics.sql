-- ============================================================================
-- PART 05 — SQL PERFORMANCE BASICS
-- Oracle Database 21c XE | Synthetic banking dataset
-- Setup: Run individual examples in an Oracle session after Parts 1 and 2.
-- ============================================================================

-- TASKS
-- ----------------------------------------------------------------------------

-- TASK 01 — Execution Plan basics
-- Review an Oracle execution plan for a SELECT against `P02_LOANS`. Explain `TABLE ACCESS FULL`,
-- estimated `Rows`, and `Cost`. Why is `TABLE ACCESS FULL` not always a defect?

-- TASK 02 — SARGable date filter
-- Rewrite the predicate `TRUNC(snapshot_date) = DATE '2026-04-30'` while retaining `dpd > 30`.
-- Include all times on April 30 without applying a function to the table column.

-- TASK 03 — Index vs full table scan
-- Given millions of loans and an indexed, unique LOAN_ID, which access path is likely to work
-- better for an equality lookup? Explain why the exact same WHERE clause can still lead to
-- different access paths.

-- ============================================================================

-- SOLUTIONS
-- ============================================================================

-- TASK 01 — Execution Plan basics
-- ----------------------------------------------------------------------------
-- Explain the optimizer's planned access path (not actual execution time).
EXPLAIN PLAN FOR
SELECT * FROM p02_loans;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Rows and Cost are estimates; TABLE ACCESS FULL may be efficient for small tables.

-- TASK 02 — SARGable date filter
-- ----------------------------------------------------------------------------
SELECT loan_id, snapshot_date, dpd, principal_balance
FROM p02_loan_snapshots
WHERE snapshot_date >= DATE '2026-04-30'
  AND snapshot_date < DATE '2026-05-01'
  AND dpd > 30;

-- A range predicate enables ordinary date index access where useful.
-- It does not guarantee the optimizer will use an index.

-- TASK 03 — Index vs full table scan
-- ----------------------------------------------------------------------------
-- LOAN_ID is a primary key in this schema.
EXPLAIN PLAN FOR
SELECT * FROM p02_loans WHERE loan_id = 1001;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- INDEX UNIQUE SCAN is typically attractive for a selective PK lookup.
-- The plan is determined by Oracle's cost-based optimizer.
-- For a tiny table, TABLE ACCESS FULL can still be reasonable.
