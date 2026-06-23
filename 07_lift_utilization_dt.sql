-- ============================================================
-- LIFT UTILIZATION DYNAMIC TABLE
-- Purpose: Hourly lift utilization rates + capacity alerts
-- Created: 2026-06-16
-- Warehouse: ADHOC_WH
-- Demo: CLI "build a pipeline" demo beat
-- TALKING POINTS:
--   • "This is a live pipeline. Ask CoCo to build it, watch it
--     generate the SQL, deploy it, and it auto-refreshes."
--   • "No Airflow. No dbt scheduler. No orchestration code.
--     Just declare what you want and Snowflake keeps it fresh."
--   • "The capacity_exceeded flag feeds into alerts. When a lift
--     hits 95%+ utilization, ops gets notified automatically."
-- ============================================================

USE DATABASE SKI_RESORT;
USE SCHEMA MARTS;
USE WAREHOUSE ADHOC_WH;

-- ============================================================
-- DYNAMIC TABLE: Hourly Lift Utilization
-- Compares actual scans per hour to rated capacity
-- Identifies overcrowding and underutilization
-- ============================================================

CREATE OR REPLACE DYNAMIC TABLE SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
    TARGET_LAG = '1 hour'
    WAREHOUSE = ADHOC_WH
AS
WITH hourly_scans AS (
    SELECT
        ls.LIFT_ID,
        ls.SCAN_TIMESTAMP::DATE AS scan_date,
        EXTRACT(HOUR FROM ls.SCAN_TIMESTAMP) AS scan_hour,
        COUNT(*) AS scans_in_hour,
        AVG(ls.WAIT_TIME_MINUTES) AS avg_wait_minutes,
        MAX(ls.WAIT_TIME_MINUTES) AS max_wait_minutes,
        COUNT(DISTINCT ls.CUSTOMER_ID) AS unique_riders
    FROM SKI_RESORT.RAW.LIFT_SCANS ls
    GROUP BY ls.LIFT_ID, ls.SCAN_TIMESTAMP::DATE, EXTRACT(HOUR FROM ls.SCAN_TIMESTAMP)
)
SELECT
    hs.LIFT_ID,
    lm.LIFT_NAME,
    lm.LIFT_TYPE,
    lm.CAPACITY_PER_HOUR AS rated_capacity,
    lm.TERRAIN_TYPE,
    lm.DIFFICULTY_ACCESS,
    hs.scan_date,
    hs.scan_hour,
    hs.scans_in_hour AS actual_riders,
    hs.unique_riders,
    hs.avg_wait_minutes,
    hs.max_wait_minutes,
    ROUND(hs.scans_in_hour / NULLIF(lm.CAPACITY_PER_HOUR, 0) * 100, 1) AS utilization_pct,
    CASE
        WHEN hs.scans_in_hour >= lm.CAPACITY_PER_HOUR * 0.95 THEN 'CRITICAL'
        WHEN hs.scans_in_hour >= lm.CAPACITY_PER_HOUR * 0.80 THEN 'HIGH'
        WHEN hs.scans_in_hour >= lm.CAPACITY_PER_HOUR * 0.50 THEN 'MODERATE'
        ELSE 'LOW'
    END AS utilization_level,
    hs.scans_in_hour >= lm.CAPACITY_PER_HOUR * 0.95 AS capacity_exceeded,
    DAYNAME(hs.scan_date) AS day_of_week,
    CASE WHEN DAYOFWEEK(hs.scan_date) IN (0, 6) THEN TRUE ELSE FALSE END AS is_weekend
FROM hourly_scans hs
JOIN SKI_RESORT.RAW.LIFT_METADATA lm ON hs.LIFT_ID = lm.LIFT_ID;

-- ============================================================
-- VERIFICATION QUERIES
-- Run these after the DT refreshes to confirm data quality
-- ============================================================

-- Check: utilization distribution
-- SELECT utilization_level, COUNT(*) as hours, ROUND(AVG(utilization_pct),1) as avg_util
-- FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
-- GROUP BY 1 ORDER BY avg_util DESC;

-- Check: busiest lifts
-- SELECT LIFT_NAME, LIFT_TYPE,
--        ROUND(AVG(utilization_pct),1) as avg_utilization,
--        COUNT(CASE WHEN capacity_exceeded THEN 1 END) as hours_over_capacity,
--        ROUND(AVG(avg_wait_minutes),1) as avg_wait
-- FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
-- GROUP BY 1, 2
-- ORDER BY avg_utilization DESC;

-- Check: peak hours
-- SELECT scan_hour, is_weekend,
--        ROUND(AVG(utilization_pct),1) as avg_utilization,
--        ROUND(AVG(avg_wait_minutes),1) as avg_wait
-- FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
-- GROUP BY 1, 2
-- ORDER BY 1;
