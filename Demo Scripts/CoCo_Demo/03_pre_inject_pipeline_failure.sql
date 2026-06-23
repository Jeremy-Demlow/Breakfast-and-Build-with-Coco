/*=============================================================================
  SKI_RESORT CoCo Demo — Pre-Setup: Inject Pipeline Failure

  Purpose: Seeds a data quality issue (NULL customer_ids) into the lift scan
           pipeline so CoCo can discover and fix it live during the demo.

  Run this 5-10 minutes BEFORE the demo.

  Talk track: "Our ingestion pipeline picked up some bad RFID scans this morning
              — let me show you how CoCo helps me diagnose and fix it without
              leaving the terminal."

  NOTE: LIFT_SCANS is the largest table (9.6M rows) and feeds the
        DT_LIFT_UTILIZATION dynamic table. NULL customer_ids represent
        corrupted RFID gate reads — a realistic failure mode.
=============================================================================*/

USE DATABASE SKI_RESORT;
USE SCHEMA RAW;
USE WAREHOUSE ADHOC_WH;
USE ROLE DATA_ENGINEER;

-- Insert rows with NULL customer_id to trigger data quality checks
INSERT INTO SKI_RESORT.RAW.LIFT_SCANS
    (SCAN_ID, CUSTOMER_ID, LIFT_ID, SCAN_TIMESTAMP, WAIT_TIME_MINUTES,
     TEMPERATURE_F, WEATHER_CONDITION, CREATED_AT)
SELECT
    'SCAN_DQ_FAIL_' || LPAD(SEQ4()::VARCHAR, 4, '0'),
    NULL,  -- NULL customer_id triggers the quality check
    CASE MOD(SEQ4(), 4)
        WHEN 0 THEN 'L001'
        WHEN 1 THEN 'L005'
        WHEN 2 THEN 'L010'
        ELSE 'L015'
    END,
    DATEADD('minute', -UNIFORM(5, 120, RANDOM()), CURRENT_TIMESTAMP()),
    UNIFORM(1, 15, RANDOM())::FLOAT,
    UNIFORM(5, 25, RANDOM())::FLOAT,
    'Fresh Snow',
    CURRENT_TIMESTAMP()
FROM TABLE(GENERATOR(ROWCOUNT => 8));

-- Verify the bad rows exist
SELECT COUNT(*) AS null_customer_id_rows
FROM SKI_RESORT.RAW.LIFT_SCANS
WHERE CUSTOMER_ID IS NULL;

/*
  CLEANUP (run after demo or use 06_teardown_demo_only.sql):
  DELETE FROM SKI_RESORT.RAW.LIFT_SCANS WHERE CUSTOMER_ID IS NULL;
*/
