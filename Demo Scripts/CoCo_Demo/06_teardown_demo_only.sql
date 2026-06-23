/*=============================================================================
  SKI_RESORT CoCo Demo — Teardown (Post-Demo Reset)

  Purpose: Removes everything CoCo "built live" during the demo, leaving all
           pre-setup objects intact for the next run.

  PRESERVES (do NOT touch):
    - SKI_RESORT.SEMANTIC.SEM_COWORK_RESORT (semantic view)
    - SNOWFLAKE_INTELLIGENCE.AGENTS.SKI_RESORT_COWORK_AGENT (CoWork agent)
    - SKI_RESORT.RAW.RESORT_DOCS_SEARCH (Cortex Search service)
    - SKI_RESORT.MARTS.DT_LIFT_UTILIZATION (existing dynamic table)
    - SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT (existing agent)
    - All grants

  REMOVES (live-demo artifacts only):
    - NULL customer_id rows injected for the pipeline failure demo
    - Any Dynamic Table CoCo created live (DT_DATA_QUALITY_MONITOR)
    - Any stored procedure CoCo created live
    - Any Streamlit app CoCo deployed live

  Run this AFTER each demo to reset for the next one.
  Then re-run 03_pre_inject_pipeline_failure.sql before the next demo.
=============================================================================*/

USE DATABASE SKI_RESORT;
USE WAREHOUSE ADHOC_WH;
USE ROLE DATA_ENGINEER;

-- ============================================================
-- 1. Remove injected bad data (pipeline failure seed)
-- ============================================================
DELETE FROM SKI_RESORT.RAW.LIFT_SCANS WHERE CUSTOMER_ID IS NULL;

-- ============================================================
-- 2. Drop any Dynamic Table CoCo created live in CLI segment
-- ============================================================
DROP DYNAMIC TABLE IF EXISTS SKI_RESORT.RAW.DT_DATA_QUALITY_MONITOR;
DROP DYNAMIC TABLE IF EXISTS SKI_RESORT.MARTS.DT_DATA_QUALITY_MONITOR;
DROP DYNAMIC TABLE IF EXISTS SKI_RESORT.SEMANTIC.DT_DATA_QUALITY_MONITOR;

-- ============================================================
-- 3. Drop any stored procedure CoCo created live in CLI segment
--    (common names CoCo might generate — all use IF EXISTS)
-- ============================================================
DROP PROCEDURE IF EXISTS SKI_RESORT.RAW.SP_QUARANTINE_NULL_CUSTOMERS();
DROP PROCEDURE IF EXISTS SKI_RESORT.RAW.SP_FIX_NULL_CUSTOMER_IDS();
DROP PROCEDURE IF EXISTS SKI_RESORT.RAW.SP_REMEDIATE_LIFT_SCANS();
DROP PROCEDURE IF EXISTS SKI_RESORT.SEMANTIC.SP_QUARANTINE_NULL_CUSTOMERS();

-- ============================================================
-- 4. Drop any quarantine table CoCo created live
-- ============================================================
DROP TABLE IF EXISTS SKI_RESORT.RAW.DATA_QUARANTINE;
DROP TABLE IF EXISTS SKI_RESORT.SEMANTIC.DATA_QUARANTINE;

-- ============================================================
-- 5. Drop Streamlit app if created live in Desktop segment
-- ============================================================
DROP STREAMLIT IF EXISTS SKI_RESORT.SEMANTIC.LIFT_UTILIZATION_DASHBOARD;

-- ============================================================
-- 6. Clean up stage files (only if stage exists)
-- ============================================================
CREATE STAGE IF NOT EXISTS SKI_RESORT.SEMANTIC.STREAMLIT_STAGE
    DIRECTORY = (ENABLE = TRUE);
REMOVE @SKI_RESORT.SEMANTIC.STREAMLIT_STAGE/lift_utilization_dashboard/;

-- ============================================================
-- VERIFY: Confirm clean state for next demo run
-- ============================================================
SELECT 'NULL customer_id rows' AS check_item, COUNT(*) AS value
FROM SKI_RESORT.RAW.LIFT_SCANS WHERE CUSTOMER_ID IS NULL
UNION ALL
SELECT 'Total lift scans', COUNT(*)
FROM SKI_RESORT.RAW.LIFT_SCANS;

-- Confirm pre-setup objects still intact:
SHOW SEMANTIC VIEWS LIKE 'SEM_COWORK_RESORT' IN SCHEMA SKI_RESORT.SEMANTIC;
SHOW AGENTS LIKE 'SKI_RESORT_COWORK_AGENT' IN SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS;
