-- ============================================================
-- SKI_RESORT ANALYST WORKSHEET — Pre-Run Queries
-- These represent realistic ad-hoc queries a resort analyst
-- would have run during their normal workflow. Have these
-- visible in a Snowsight worksheet tab during the demo to
-- show "real work in progress."
-- ============================================================

USE DATABASE SKI_RESORT;
USE WAREHOUSE ADHOC_WH;
USE ROLE DATA_ENGINEER;


-- ############################################################
-- REVENUE & TICKET SALES
-- ############################################################


-- Revenue by ticket category — "How are the passes performing vs day tickets?"
-- Context: Revenue team reviews this weekly
SELECT
    tt.TICKET_CATEGORY,
    COUNT(ts.SALE_KEY) AS transactions,
    SUM(ts.PURCHASE_AMOUNT) AS total_revenue,
    ROUND(AVG(ts.PURCHASE_AMOUNT), 2) AS avg_price,
    ROUND(SUM(ts.PURCHASE_AMOUNT) / SUM(SUM(ts.PURCHASE_AMOUNT)) OVER () * 100, 1) AS pct_of_total
FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts
JOIN SKI_RESORT.MARTS.DIM_TICKET_TYPE tt ON ts.TICKET_TYPE_KEY = tt.TICKET_TYPE_KEY
JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY
WHERE d.SKI_SEASON = '2025-2026'
GROUP BY 1
ORDER BY total_revenue DESC;


-- Online vs Window vs Kiosk — "Is online growing share?"
-- Context: Digital team tracking channel migration
SELECT
    ts.PURCHASE_CHANNEL,
    COUNT(ts.SALE_KEY) AS transactions,
    SUM(ts.PURCHASE_AMOUNT) AS revenue,
    ROUND(SUM(ts.PURCHASE_AMOUNT) / SUM(SUM(ts.PURCHASE_AMOUNT)) OVER () * 100, 1) AS pct_of_total,
    ROUND(AVG(ts.PURCHASE_AMOUNT), 2) AS avg_ticket_price
FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts
JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY
WHERE d.SKI_SEASON = '2025-2026'
GROUP BY 1
ORDER BY revenue DESC;


-- ############################################################
-- LIFT OPERATIONS
-- ############################################################


-- Lift utilization summary — "Which lifts are bottlenecks?"
-- Context: Ops team morning standup
SELECT
    LIFT_NAME,
    LIFT_TYPE,
    DIFFICULTY_ACCESS,
    COUNT(*) AS hours_observed,
    ROUND(AVG(utilization_pct), 1) AS avg_utilization_pct,
    MAX(utilization_pct) AS peak_utilization_pct,
    SUM(CASE WHEN capacity_exceeded THEN 1 ELSE 0 END) AS hours_over_capacity,
    ROUND(AVG(avg_wait_minutes), 1) AS avg_wait_min
FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
WHERE scan_date >= DATEADD('day', -30, (SELECT MAX(scan_date) FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION))
GROUP BY 1, 2, 3
ORDER BY avg_utilization_pct DESC;


-- Weekend vs Weekday utilization — "How different is the weekend load?"
-- Context: Ops planning for upcoming holiday weekend
SELECT
    CASE WHEN is_weekend THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(DISTINCT scan_date) AS days,
    ROUND(AVG(utilization_pct), 1) AS avg_utilization,
    ROUND(AVG(avg_wait_minutes), 1) AS avg_wait_min,
    SUM(actual_riders) AS total_riders
FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION
WHERE scan_date >= DATEADD('day', -30, (SELECT MAX(scan_date) FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION))
GROUP BY 1
ORDER BY avg_utilization DESC;


-- ############################################################
-- WEATHER & ATTENDANCE
-- ############################################################


-- Weather impact on attendance — "Do powder days really drive visits?"
-- Context: Marketing wants to trigger campaigns on storm days
SELECT
    d.SNOW_CONDITION,
    COUNT(pu.USAGE_KEY) AS total_visits,
    COUNT(DISTINCT pu.CUSTOMER_KEY) AS unique_visitors,
    ROUND(AVG(pu.HOURS_ON_MOUNTAIN), 1) AS avg_hours_on_mountain,
    ROUND(AVG(pu.TOTAL_LIFT_RIDES), 1) AS avg_lift_rides
FROM SKI_RESORT.MARTS.FACT_PASS_USAGE pu
JOIN SKI_RESORT.MARTS.DIM_DATE d ON pu.DATE_KEY = d.DATE_KEY
WHERE d.SKI_SEASON = '2025-2026'
GROUP BY 1
ORDER BY total_visits DESC;


-- ############################################################
-- CUSTOMER FEEDBACK & AI
-- ############################################################


-- Sentiment analysis on recent feedback — "How are guests feeling?"
-- Context: Guest services weekly pulse check
SELECT
    CATEGORY,
    COUNT(*) AS feedback_count,
    ROUND(AVG(NPS_SCORE), 1) AS avg_nps,
    ROUND(AVG(SATISFACTION_SCORE), 1) AS avg_satisfaction,
    ROUND(AVG(SNOWFLAKE.CORTEX.SENTIMENT(FEEDBACK_TEXT)), 3) AS avg_ai_sentiment
FROM SKI_RESORT.RAW.CUSTOMER_FEEDBACK
WHERE FEEDBACK_TEXT IS NOT NULL
  AND FEEDBACK_DATE >= DATEADD('month', -3, CURRENT_DATE())
GROUP BY 1
HAVING COUNT(*) >= 5
ORDER BY avg_ai_sentiment ASC;


-- Summarize negative feedback themes with Cortex AI
-- Context: GM wants a quick digest of complaints
WITH recent_complaints AS (
    SELECT LISTAGG('- [' || CATEGORY || '] ' || LEFT(FEEDBACK_TEXT, 200), '\n')
        WITHIN GROUP (ORDER BY FEEDBACK_DATE DESC) AS complaints
    FROM (
        SELECT CATEGORY, FEEDBACK_TEXT, FEEDBACK_DATE
        FROM SKI_RESORT.RAW.CUSTOMER_FEEDBACK
        WHERE NPS_SCORE <= 6
          AND FEEDBACK_TEXT IS NOT NULL
        ORDER BY FEEDBACK_DATE DESC
        LIMIT 20
    )
)
SELECT SNOWFLAKE.CORTEX.COMPLETE(
    'mistral-large2',
    'Summarize the following guest complaints about Alpine Peaks ski resort into 3-5 bullet points. Focus on the most common themes and actionable improvements:\n\n' || complaints
) AS complaint_summary
FROM recent_complaints;


-- Classify feedback by urgency
-- Context: Guest services triage
SELECT
    FEEDBACK_ID,
    CATEGORY,
    LEFT(FEEDBACK_TEXT, 100) AS feedback_preview,
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        FEEDBACK_TEXT,
        ['urgent_safety_concern', 'service_complaint', 'facility_issue', 'positive_feedback', 'suggestion']
    ):label::VARCHAR AS ai_category,
    ROUND(SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        FEEDBACK_TEXT,
        ['urgent_safety_concern', 'service_complaint', 'facility_issue', 'positive_feedback', 'suggestion']
    ):score::FLOAT, 3) AS confidence
FROM SKI_RESORT.RAW.CUSTOMER_FEEDBACK
WHERE FEEDBACK_TEXT IS NOT NULL
  AND FEEDBACK_DATE >= DATEADD('day', -14, CURRENT_DATE())
ORDER BY FEEDBACK_DATE DESC
LIMIT 10;


-- ############################################################
-- SAFETY & INCIDENTS
-- ############################################################


-- Incident summary by location — "Where are injuries happening?"
-- Context: Safety team monthly review
SELECT
    i.TRAIL_NAME,
    i.SEVERITY,
    COUNT(*) AS incident_count,
    ROUND(AVG(i.PATROL_RESPONSE_MINUTES), 1) AS avg_response_min
FROM SKI_RESORT.MARTS.FACT_INCIDENTS i
JOIN SKI_RESORT.MARTS.DIM_DATE d ON i.DATE_KEY = d.DATE_KEY
WHERE d.SKI_SEASON = '2025-2026'
GROUP BY 1, 2
HAVING COUNT(*) >= 3
ORDER BY incident_count DESC;
