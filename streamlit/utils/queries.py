"""Centralized SQL queries for the Peak Season Operations Dashboard.

All data access goes through this module. Queries are cached with
@st.cache_data(ttl=3600) for 1-hour freshness.
"""

import streamlit as st
import pandas as pd


def get_session():
    """Get Snowpark session — works in both SiS and local dev."""
    try:
        from snowflake.snowpark.context import get_active_session
        return get_active_session()
    except Exception:
        conn = st.connection("snowflake")
        return conn.session()


@st.cache_data(ttl=3600)
def get_available_seasons() -> list[str]:
    session = get_session()
    df = session.sql("""
        SELECT DISTINCT SKI_SEASON
        FROM SKI_RESORT.MARTS.DIM_DATE
        WHERE IS_IN_SEASON = TRUE
        ORDER BY SKI_SEASON DESC
    """).to_pandas()
    return df["SKI_SEASON"].tolist()


@st.cache_data(ttl=3600)
def get_ticket_revenue(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            d.FULL_DATE,
            d.MONTH_NAME,
            d.MONTH_NUM,
            d.DAY_NAME,
            d.IS_WEEKEND,
            d.IS_HOLIDAY,
            SUM(ts.PURCHASE_AMOUNT) AS daily_ticket_revenue,
            COUNT(DISTINCT ts.SALE_ID) AS tickets_sold
        FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts
        JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        GROUP BY d.FULL_DATE, d.MONTH_NAME, d.MONTH_NUM, d.DAY_NAME, d.IS_WEEKEND, d.IS_HOLIDAY
        ORDER BY d.FULL_DATE
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_fnb_revenue(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            d.FULL_DATE,
            d.MONTH_NAME,
            d.MONTH_NUM,
            fb.PRODUCT_CATEGORY,
            SUM(fb.TOTAL_AMOUNT) AS daily_fnb_revenue,
            COUNT(DISTINCT fb.TRANSACTION_KEY) AS transaction_count
        FROM SKI_RESORT.MARTS.FACT_FOOD_BEVERAGE fb
        JOIN SKI_RESORT.MARTS.DIM_DATE d ON fb.TRANSACTION_DATE_KEY = d.DATE_KEY
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        GROUP BY d.FULL_DATE, d.MONTH_NAME, d.MONTH_NUM, fb.PRODUCT_CATEGORY
        ORDER BY d.FULL_DATE
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_ticket_channel_mix(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            ts.PURCHASE_CHANNEL,
            COUNT(*) AS sale_count,
            SUM(ts.PURCHASE_AMOUNT) AS total_revenue
        FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts
        JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        GROUP BY ts.PURCHASE_CHANNEL
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_lift_utilization(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            lu.LIFT_NAME,
            lu.LIFT_TYPE,
            lu.DIFFICULTY_ACCESS,
            lu.TERRAIN_TYPE,
            lu.RATED_CAPACITY,
            lu.SCAN_DATE,
            lu.SCAN_HOUR,
            lu.ACTUAL_RIDERS,
            lu.UNIQUE_RIDERS,
            lu.AVG_WAIT_MINUTES,
            lu.MAX_WAIT_MINUTES,
            lu.UTILIZATION_PCT,
            lu.UTILIZATION_LEVEL,
            lu.CAPACITY_EXCEEDED,
            lu.DAY_OF_WEEK,
            lu.IS_WEEKEND
        FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION lu
        WHERE lu.SCAN_DATE IN (
            SELECT FULL_DATE FROM SKI_RESORT.MARTS.DIM_DATE
            WHERE SKI_SEASON = '{season}' AND IS_IN_SEASON = TRUE
        )
        ORDER BY lu.SCAN_DATE, lu.SCAN_HOUR
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_weather_data(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            w.WEATHER_DATE,
            w.MOUNTAIN_ZONE,
            w.SNOW_CONDITION,
            w.SNOWFALL_INCHES,
            w.BASE_DEPTH_INCHES,
            w.TEMP_HIGH_F,
            w.TEMP_LOW_F,
            w.AVG_TEMP_F,
            w.WIND_SPEED_MPH,
            w.STORM_WARNING,
            w.IS_POWDER_DAY,
            w.IS_HIGH_WIND
        FROM SKI_RESORT.MARTS.FACT_WEATHER w
        JOIN SKI_RESORT.MARTS.DIM_DATE d ON w.DATE_KEY = d.DATE_KEY
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        ORDER BY w.WEATHER_DATE
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_incidents(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            i.INCIDENT_ID,
            i.INCIDENT_DATE,
            i.INCIDENT_TIME,
            i.INCIDENT_TYPE,
            i.SEVERITY,
            i.SEVERITY_SCORE,
            i.LIFT_ID,
            i.TRAIL_NAME,
            i.CUSTOMER_SKILL_LEVEL,
            i.CAUSE,
            i.WEATHER_FACTOR,
            i.EQUIPMENT_FACTOR,
            i.FIRST_AID_RENDERED,
            i.TRANSPORT_REQUIRED,
            i.PATROL_RESPONSE_MINUTES,
            i.RESOLUTION,
            i.DESCRIPTION
        FROM SKI_RESORT.MARTS.FACT_INCIDENTS i
        JOIN SKI_RESORT.MARTS.DIM_DATE d ON i.DATE_KEY = d.DATE_KEY
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        ORDER BY i.INCIDENT_DATE DESC, i.INCIDENT_TIME DESC
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_feedback(season: str) -> pd.DataFrame:
    session = get_session()
    return session.sql(f"""
        SELECT
            f.FEEDBACK_ID,
            f.CUSTOMER_SEGMENT,
            f.FEEDBACK_DATE,
            f.VISIT_DATE,
            f.FEEDBACK_TYPE,
            f.CATEGORY,
            f.SUBCATEGORY,
            f.RATING,
            f.SENTIMENT,
            f.SENTIMENT_SCORE,
            f.FEEDBACK_TEXT,
            f.NPS_SCORE,
            f.LIKELIHOOD_TO_RECOMMEND,
            f.LIKELIHOOD_TO_RETURN,
            f.RESOLVED,
            f.RESPONSE_TIME_DAYS,
            f.SOURCE
        FROM SKI_RESORT.MARTS.FACT_FEEDBACK f
        JOIN SKI_RESORT.MARTS.DIM_DATE d
            ON d.FULL_DATE = f.VISIT_DATE
        WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
        ORDER BY f.FEEDBACK_DATE DESC
    """).to_pandas()


@st.cache_data(ttl=3600)
def get_executive_summary(season: str) -> dict:
    """Aggregated KPIs for the home page."""
    session = get_session()
    row = session.sql(f"""
        SELECT
            (SELECT COALESCE(SUM(ts.PURCHASE_AMOUNT), 0)
             FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts
             JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY
             WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
            ) AS total_ticket_revenue,
            (SELECT COALESCE(SUM(fb.TOTAL_AMOUNT), 0)
             FROM SKI_RESORT.MARTS.FACT_FOOD_BEVERAGE fb
             JOIN SKI_RESORT.MARTS.DIM_DATE d ON fb.TRANSACTION_DATE_KEY = d.DATE_KEY
             WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
            ) AS total_fnb_revenue,
            (SELECT COALESCE(AVG(lu.UTILIZATION_PCT), 0)
             FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION lu
             WHERE lu.SCAN_DATE IN (
                SELECT FULL_DATE FROM SKI_RESORT.MARTS.DIM_DATE
                WHERE SKI_SEASON = '{season}' AND IS_IN_SEASON = TRUE
             )
            ) AS avg_lift_utilization,
            (SELECT COUNT(*)
             FROM SKI_RESORT.MARTS.DT_LIFT_UTILIZATION lu
             WHERE lu.CAPACITY_EXCEEDED = TRUE
               AND lu.SCAN_DATE IN (
                SELECT FULL_DATE FROM SKI_RESORT.MARTS.DIM_DATE
                WHERE SKI_SEASON = '{season}' AND IS_IN_SEASON = TRUE
               )
            ) AS capacity_exceeded_count,
            (SELECT COUNT(*)
             FROM SKI_RESORT.MARTS.FACT_INCIDENTS i
             JOIN SKI_RESORT.MARTS.DIM_DATE d ON i.DATE_KEY = d.DATE_KEY
             WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
            ) AS incident_count,
            (SELECT COUNT(*)
             FROM SKI_RESORT.MARTS.FACT_FEEDBACK f
             JOIN SKI_RESORT.MARTS.DIM_DATE d ON d.FULL_DATE = f.VISIT_DATE
             WHERE d.SKI_SEASON = '{season}' AND d.IS_IN_SEASON = TRUE
               AND f.RESOLVED = FALSE
            ) AS unresolved_feedback_count
    """).to_pandas()

    return row.iloc[0].to_dict()
