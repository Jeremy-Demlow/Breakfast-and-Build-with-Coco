{{
    config(
        materialized='view',
        schema='staging'
    )
}}

-- Quarantine view: rows from lift_scans failing data quality checks
-- Surfaces bad data on every dbt build for visibility

SELECT
    scan_id,
    customer_id,
    lift_id,
    scan_timestamp,
    wait_time_minutes,
    temperature_f,
    weather_condition,
    created_at,
    'NULL customer_id' AS quarantine_reason,
    CURRENT_TIMESTAMP() AS detected_at
FROM {{ source('raw', 'lift_scans') }}
WHERE customer_id IS NULL
   OR scan_id IS NULL
   OR lift_id IS NULL
   OR scan_timestamp IS NULL
