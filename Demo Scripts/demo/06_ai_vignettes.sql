-- ============================================================
-- AI VIGNETTES: Cortex AI Function Demos
-- Purpose: Standalone AI_COMPLETE, AI_SENTIMENT, AI_CLASSIFY demos
-- Created: 2026-06-16
-- Warehouse: ADHOC_WH
-- Demo: CLI interface — shows AI functions running inline
-- ============================================================

USE DATABASE SKI_RESORT;
USE SCHEMA RAW;
USE WAREHOUSE ADHOC_WH;

-- ============================================================
-- DEMO 1: AI_SENTIMENT on Social Media
-- Analyze guest tweets for real-time brand perception
-- TALKING POINTS:
--   • "Social media sentiment analysis running inside Snowflake.
--     No data leaving the security perimeter."
--   • "This runs on 40 tweets here, but scales to millions.
--     Same function, same governance."
-- ============================================================

SELECT
    tweet_id,
    username,
    LEFT(tweet_text, 80) AS tweet_preview,
    sentiment AS labeled_sentiment,
    SNOWFLAKE.CORTEX.SENTIMENT(tweet_text) AS ai_sentiment_score,
    CASE
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(tweet_text) > 0.3 THEN 'positive'
        WHEN SNOWFLAKE.CORTEX.SENTIMENT(tweet_text) < -0.3 THEN 'negative'
        ELSE 'neutral'
    END AS ai_sentiment_label
FROM SKI_RESORT.RAW.SOCIAL_MEDIA_TWEETS
ORDER BY ai_sentiment_score DESC
LIMIT 10;

-- ============================================================
-- DEMO 2: AI_COMPLETE — Structured JSON extraction from tweets
-- Extract actionable insights from unstructured text
-- TALKING POINTS:
--   • "Every tweet gets automatically classified into department,
--     urgency, and action item. Zero manual triage."
--   • "The JSON output feeds directly into alerting systems
--     or operational dashboards."
-- ============================================================

SELECT
    tweet_id,
    username,
    tweet_text,
    SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-8b',
        CONCAT(
            'Analyze this ski resort guest tweet and return ONLY a JSON object with these fields: ',
            'department (one of: operations, safety, food_beverage, customer_service, marketing), ',
            'urgency (low/medium/high), ',
            'actionable (true/false), ',
            'suggested_action (one sentence). ',
            'Tweet: "', tweet_text, '"'
        )
    ) AS ai_analysis
FROM SKI_RESORT.RAW.SOCIAL_MEDIA_TWEETS
WHERE sentiment = 'negative'
LIMIT 5;

-- ============================================================
-- DEMO 3: AI_CLASSIFY — Incident severity triage
-- Automatically classify safety incidents by severity
-- TALKING POINTS:
--   • "Ski patrol files an incident report. AI instantly classifies
--     severity so the right response team is dispatched."
--   • "This replaces the manual severity assignment that currently
--     takes 10-15 minutes per report."
-- ============================================================

SELECT
    i.INCIDENT_ID,
    i.INCIDENT_DATE,
    i.INCIDENT_TYPE,
    i.SEVERITY AS reported_severity,
    SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        CONCAT(i.INCIDENT_TYPE, ': ', i.DESCRIPTION),
        ['minor_injury', 'moderate_injury', 'severe_injury', 'equipment_failure', 'weather_hazard']
    ):label::STRING AS ai_classified_category,
    ROUND(SNOWFLAKE.CORTEX.CLASSIFY_TEXT(
        CONCAT(i.INCIDENT_TYPE, ': ', i.DESCRIPTION),
        ['minor_injury', 'moderate_injury', 'severe_injury', 'equipment_failure', 'weather_hazard']
    ):score::FLOAT, 3) AS confidence
FROM SKI_RESORT.RAW.INCIDENTS i
WHERE i.DESCRIPTION IS NOT NULL
LIMIT 10;

-- ============================================================
-- DEMO 4: AI_COMPLETE — Guest feedback response generation
-- Auto-draft responses to customer complaints
-- TALKING POINTS:
--   • "Guest services gets 200+ feedback responses per week.
--     AI drafts personalized responses in seconds."
--   • "Human reviews and sends — AI handles the first draft.
--     Response time drops from 48 hours to same-day."
-- ============================================================

SELECT
    f.FEEDBACK_ID,
    f.CATEGORY,
    f.SUBCATEGORY,
    f.RATING,
    f.FEEDBACK_TEXT,
    SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-8b',
        CONCAT(
            'You are a guest services manager at Alpine Peaks ski resort. ',
            'Draft a brief, empathetic response (2-3 sentences) to this guest feedback. ',
            'Category: ', f.CATEGORY, '. Rating: ', f.RATING::VARCHAR, '/5. ',
            'Feedback: "', COALESCE(f.FEEDBACK_TEXT, 'No text provided'), '"'
        )
    ) AS draft_response
FROM SKI_RESORT.MARTS.FACT_FEEDBACK f
WHERE f.RATING <= 2
  AND f.FEEDBACK_TEXT IS NOT NULL
  AND f.FEEDBACK_TEXT != ''
LIMIT 5;

-- ============================================================
-- DEMO 5: AI_COMPLETE — Weather impact narrative
-- Generate executive briefing from structured weather data
-- TALKING POINTS:
--   • "The morning ops meeting gets an AI-generated briefing
--     synthesizing weather, attendance forecasts, and staffing needs."
--   • "This is the 'so what' layer on top of raw data."
-- ============================================================

WITH recent_weather AS (
    SELECT
        w.REPORT_DATE,
        w.SNOW_CONDITION,
        w.SNOWFALL_INCHES,
        w.BASE_DEPTH_INCHES,
        w.TEMP_HIGH_F,
        w.TEMP_LOW_F,
        w.WIND_SPEED_MPH
    FROM SKI_RESORT.RAW.WEATHER_CONDITIONS w
    ORDER BY w.REPORT_DATE DESC
    LIMIT 7
)
SELECT
    SNOWFLAKE.CORTEX.COMPLETE(
        'llama3.1-8b',
        CONCAT(
            'You are the operations manager at Alpine Peaks ski resort. ',
            'Based on the last 7 days of weather data below, write a 3-sentence ',
            'executive briefing for the morning ops meeting. Include: conditions trend, ',
            'expected guest impact, and one operational recommendation. ',
            'Data (most recent first): ',
            (SELECT LISTAGG(
                CONCAT(REPORT_DATE::VARCHAR, ': ', SNOW_CONDITION, ', ',
                       SNOWFALL_INCHES, '" new snow, base ', BASE_DEPTH_INCHES, '", ',
                       'high ', TEMP_HIGH_F, 'F, wind ', WIND_SPEED_MPH, 'mph'),
                ' | '
            ) FROM recent_weather)
        )
    ) AS morning_briefing;
