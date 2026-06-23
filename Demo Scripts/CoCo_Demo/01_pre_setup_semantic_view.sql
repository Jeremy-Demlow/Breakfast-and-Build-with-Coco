/*=============================================================================
  SKI_RESORT CoCo Demo — Pre-Setup: Semantic View for CoWork

  Purpose: Creates a focused semantic view that powers the CoWork agent.
           Wraps FACT_TICKET_SALES + FACT_RENTALS + FACT_FOOD_BEVERAGE + FACT_PASS_USAGE
           with business-friendly metric definitions for revenue & attendance questions.

  Run this BEFORE the demo (takes ~30 seconds to create + index).

  Talk track: "I created this semantic view ahead of time — it's a single DDL
              that defines how business users talk about the data. Let me show
              you the YAML that drives it."
=============================================================================*/

USE DATABASE SKI_RESORT;
USE SCHEMA SEMANTIC;
USE WAREHOUSE ADHOC_WH;
USE ROLE DATA_ENGINEER;

CREATE OR REPLACE SEMANTIC VIEW SKI_RESORT.SEMANTIC.SEM_COWORK_RESORT
  TABLES (
    SKI_RESORT.MARTS.DIM_DATE
      PRIMARY KEY (DATE_KEY)
      WITH SYNONYMS = ('calendar', 'dates')
      COMMENT = 'Calendar dimension with ski season awareness',

    SKI_RESORT.MARTS.DIM_CUSTOMER
      PRIMARY KEY (CUSTOMER_KEY)
      WITH SYNONYMS = ('guests', 'visitors')
      COMMENT = 'Customer dimension with persona and pass information',

    SKI_RESORT.MARTS.DIM_LOCATION
      PRIMARY KEY (LOCATION_KEY)
      WITH SYNONYMS = ('venues', 'points_of_sale')
      COMMENT = 'On-mountain venues for sales and services',

    SKI_RESORT.MARTS.DIM_TICKET_TYPE
      PRIMARY KEY (TICKET_TYPE_KEY)
      WITH SYNONYMS = ('ticket_products')
      COMMENT = 'Ticket and pass catalog with pricing',

    SKI_RESORT.MARTS.FACT_TICKET_SALES
      PRIMARY KEY (SALE_KEY)
      WITH SYNONYMS = ('ticket_sales', 'pass_sales')
      COMMENT = 'Ticket and pass sales transactions',

    SKI_RESORT.MARTS.FACT_RENTALS
      PRIMARY KEY (RENTAL_KEY)
      WITH SYNONYMS = ('rental_transactions')
      COMMENT = 'Rental transactions with duration and revenue',

    SKI_RESORT.MARTS.FACT_FOOD_BEVERAGE
      PRIMARY KEY (TRANSACTION_KEY)
      WITH SYNONYMS = ('fnb_sales', 'dining')
      COMMENT = 'Food and beverage transactions',

    SKI_RESORT.MARTS.FACT_PASS_USAGE
      PRIMARY KEY (USAGE_KEY)
      WITH SYNONYMS = ('visits', 'attendance', 'skier_days')
      COMMENT = 'Daily visitor activity — one row per guest per ski day'
  )
  RELATIONSHIPS (
    TICKET_SALES_TO_CUSTOMER AS FACT_TICKET_SALES(CUSTOMER_KEY) REFERENCES DIM_CUSTOMER(CUSTOMER_KEY),
    TICKET_SALES_TO_DATE AS FACT_TICKET_SALES(PURCHASE_DATE_KEY) REFERENCES DIM_DATE(DATE_KEY),
    TICKET_SALES_TO_LOCATION AS FACT_TICKET_SALES(LOCATION_KEY) REFERENCES DIM_LOCATION(LOCATION_KEY),
    TICKET_SALES_TO_TICKET_TYPE AS FACT_TICKET_SALES(TICKET_TYPE_KEY) REFERENCES DIM_TICKET_TYPE(TICKET_TYPE_KEY),
    RENTALS_TO_CUSTOMER AS FACT_RENTALS(CUSTOMER_KEY) REFERENCES DIM_CUSTOMER(CUSTOMER_KEY),
    RENTALS_TO_DATE AS FACT_RENTALS(RENTAL_DATE_KEY) REFERENCES DIM_DATE(DATE_KEY),
    RENTALS_TO_LOCATION AS FACT_RENTALS(LOCATION_KEY) REFERENCES DIM_LOCATION(LOCATION_KEY),
    FNB_TO_CUSTOMER AS FACT_FOOD_BEVERAGE(CUSTOMER_KEY) REFERENCES DIM_CUSTOMER(CUSTOMER_KEY),
    FNB_TO_DATE AS FACT_FOOD_BEVERAGE(TRANSACTION_DATE_KEY) REFERENCES DIM_DATE(DATE_KEY),
    FNB_TO_LOCATION AS FACT_FOOD_BEVERAGE(LOCATION_KEY) REFERENCES DIM_LOCATION(LOCATION_KEY),
    VISITS_TO_CUSTOMER AS FACT_PASS_USAGE(CUSTOMER_KEY) REFERENCES DIM_CUSTOMER(CUSTOMER_KEY),
    VISITS_TO_DATE AS FACT_PASS_USAGE(DATE_KEY) REFERENCES DIM_DATE(DATE_KEY)
  )
  FACTS (
    FACT_TICKET_SALES.PURCHASE_AMOUNT AS PURCHASE_AMOUNT COMMENT = 'Net ticket or pass revenue collected',
    FACT_TICKET_SALES.PURCHASE_CHANNEL AS PURCHASE_CHANNEL COMMENT = 'Ticket sales channel (online, window, kiosk)',
    FACT_TICKET_SALES.IS_ADVANCE_PURCHASE AS IS_ADVANCE_PURCHASE COMMENT = 'Ticket was purchased before ski day',
    FACT_RENTALS.RENTAL_AMOUNT AS RENTAL_AMOUNT COMMENT = 'Rental revenue collected',
    FACT_FOOD_BEVERAGE.TOTAL_AMOUNT AS TOTAL_AMOUNT COMMENT = 'Total F&B revenue per transaction',
    FACT_PASS_USAGE.TOTAL_LIFT_RIDES AS TOTAL_LIFT_RIDES COMMENT = 'Lift rides taken during visit',
    FACT_PASS_USAGE.HOURS_ON_MOUNTAIN AS HOURS_ON_MOUNTAIN COMMENT = 'Time on mountain (hours)'
  )
  DIMENSIONS (
    DIM_DATE.DATE_KEY AS DATE_KEY COMMENT = 'Date surrogate key',
    DIM_DATE.FULL_DATE AS FULL_DATE WITH SYNONYMS = ('date', 'day') COMMENT = 'Calendar date',
    DIM_DATE.DAY_NAME AS DAY_NAME COMMENT = 'Day of week',
    DIM_DATE.MONTH_NAME AS MONTH_NAME COMMENT = 'Month name',
    DIM_DATE.SKI_SEASON AS SKI_SEASON WITH SYNONYMS = ('season') COMMENT = 'Ski season (YYYY-YYYY)',
    DIM_DATE.IS_WEEKEND AS IS_WEEKEND COMMENT = 'Weekend indicator',
    DIM_DATE.IS_HOLIDAY AS IS_HOLIDAY COMMENT = 'Holiday indicator',
    DIM_DATE.SNOW_CONDITION AS SNOW_CONDITION COMMENT = 'Snow quality (Excellent/Good/Fair)',
    DIM_CUSTOMER.CUSTOMER_KEY AS CUSTOMER_KEY COMMENT = 'Customer surrogate key',
    DIM_CUSTOMER.CUSTOMER_SEGMENT AS CUSTOMER_SEGMENT WITH SYNONYMS = ('persona') COMMENT = 'Customer persona',
    DIM_CUSTOMER.IS_PASS_HOLDER AS IS_PASS_HOLDER COMMENT = 'Pass holder indicator',
    DIM_CUSTOMER.PASS_TYPE AS PASS_TYPE COMMENT = 'Type of season pass',
    DIM_CUSTOMER.AGE_GROUP AS AGE_GROUP COMMENT = 'Customer age bracket',
    DIM_CUSTOMER.STATE AS STATE COMMENT = 'Customer home state',
    DIM_LOCATION.LOCATION_KEY AS LOCATION_KEY COMMENT = 'Location surrogate key',
    DIM_LOCATION.LOCATION_NAME AS LOCATION_NAME WITH SYNONYMS = ('venue') COMMENT = 'Point-of-sale location',
    DIM_LOCATION.LOCATION_TYPE AS LOCATION_TYPE COMMENT = 'Location category',
    DIM_TICKET_TYPE.TICKET_TYPE_KEY AS TICKET_TYPE_KEY COMMENT = 'Ticket type key',
    DIM_TICKET_TYPE.TICKET_CATEGORY AS TICKET_CATEGORY COMMENT = 'Ticket category (Season Pass, Day Ticket, etc.)',
    FACT_TICKET_SALES.SALE_KEY AS SALE_KEY COMMENT = 'Ticket sale key',
    FACT_TICKET_SALES.PURCHASE_DATE_KEY AS PURCHASE_DATE_KEY COMMENT = 'Ticket FK to date',
    FACT_RENTALS.RENTAL_KEY AS RENTAL_KEY COMMENT = 'Rental key',
    FACT_RENTALS.RENTAL_DATE_KEY AS RENTAL_DATE_KEY COMMENT = 'Rental FK to date',
    FACT_FOOD_BEVERAGE.TRANSACTION_KEY AS TRANSACTION_KEY COMMENT = 'F&B transaction key',
    FACT_FOOD_BEVERAGE.TRANSACTION_DATE_KEY AS TRANSACTION_DATE_KEY COMMENT = 'F&B FK to date',
    FACT_PASS_USAGE.USAGE_KEY AS USAGE_KEY COMMENT = 'Visit key'
  )
  METRICS (
    FACT_TICKET_SALES.TICKET_REVENUE AS SUM(FACT_TICKET_SALES.PURCHASE_AMOUNT)
      COMMENT = 'Total ticket and pass revenue',
    FACT_TICKET_SALES.TICKETS_SOLD AS COUNT(FACT_TICKET_SALES.SALE_KEY)
      COMMENT = 'Number of ticket transactions',
    FACT_TICKET_SALES.AVG_TICKET_PRICE AS DIV0(
      SUM(FACT_TICKET_SALES.PURCHASE_AMOUNT),
      NULLIF(COUNT(FACT_TICKET_SALES.SALE_KEY), 0)
    ) COMMENT = 'Average ticket price',
    FACT_RENTALS.RENTAL_REVENUE AS SUM(FACT_RENTALS.RENTAL_AMOUNT)
      COMMENT = 'Total rental revenue',
    FACT_RENTALS.RENTAL_TRANSACTIONS AS COUNT(FACT_RENTALS.RENTAL_KEY)
      COMMENT = 'Number of rental transactions',
    FACT_FOOD_BEVERAGE.FNB_REVENUE AS SUM(FACT_FOOD_BEVERAGE.TOTAL_AMOUNT)
      COMMENT = 'Total food & beverage revenue',
    FACT_FOOD_BEVERAGE.FNB_TRANSACTIONS AS COUNT(FACT_FOOD_BEVERAGE.TRANSACTION_KEY)
      COMMENT = 'Number of F&B transactions',
    FACT_PASS_USAGE.TOTAL_VISITS AS COUNT(FACT_PASS_USAGE.USAGE_KEY)
      COMMENT = 'Total visitor count (skier visits)',
    FACT_PASS_USAGE.UNIQUE_VISITORS AS COUNT(DISTINCT FACT_PASS_USAGE.CUSTOMER_KEY)
      COMMENT = 'Unique guests',
    FACT_PASS_USAGE.AVG_RIDES_PER_VISIT AS DIV0(
      SUM(FACT_PASS_USAGE.TOTAL_LIFT_RIDES),
      NULLIF(COUNT(FACT_PASS_USAGE.USAGE_KEY), 0)
    ) COMMENT = 'Average lift rides per visit'
  )
  COMMENT = 'Alpine Peaks Resort analytics — revenue, attendance, and guest insights for CoWork'
  WITH EXTENSION (CA = '
{
  "module_custom_instructions": {
    "question_categorization": "This semantic view handles all revenue questions (tickets, rentals, F&B) and attendance/visitation questions. For revenue, join the appropriate fact table to DIM_DATE and segment by location, ticket category, or customer persona. For attendance, use FACT_PASS_USAGE. When a question is ambiguous between revenue streams, answer for all. Route lift wait time or maintenance questions to SEM_OPERATIONS. Route safety questions to SEM_SAFETY_INCIDENTS.",
    "sql_generation": "Use DIM_DATE.FULL_DATE for daily analysis and DIM_DATE.SKI_SEASON for seasonal comparisons. Segment revenue by DIM_LOCATION.LOCATION_NAME, DIM_TICKET_TYPE.TICKET_CATEGORY, or DIM_CUSTOMER.CUSTOMER_SEGMENT. Use DIM_DATE.IS_WEEKEND for weekend vs weekday analysis. Guard division with DIV0(). For total resort revenue, SUM across all three fact tables. Default to current season when no date specified."
  },
  "verified_queries": [
    {
      "name": "revenue_by_stream",
      "question": "What is our total revenue by stream (tickets, rentals, food & beverage)?",
      "sql": "SELECT ''Tickets'' AS revenue_stream, SUM(PURCHASE_AMOUNT) AS revenue FROM SKI_RESORT.MARTS.FACT_TICKET_SALES UNION ALL SELECT ''Rentals'', SUM(RENTAL_AMOUNT) FROM SKI_RESORT.MARTS.FACT_RENTALS UNION ALL SELECT ''Food & Beverage'', SUM(TOTAL_AMOUNT) FROM SKI_RESORT.MARTS.FACT_FOOD_BEVERAGE ORDER BY revenue DESC",
      "verified_by": "Cortex Analyst",
      "verified_at": 1750000000,
      "use_as_onboarding_question": true
    },
    {
      "name": "ticket_revenue_by_category",
      "question": "What is ticket revenue by ticket category?",
      "sql": "SELECT tt.TICKET_CATEGORY, SUM(ts.PURCHASE_AMOUNT) AS revenue, COUNT(ts.SALE_KEY) AS transactions FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts JOIN SKI_RESORT.MARTS.DIM_TICKET_TYPE tt ON ts.TICKET_TYPE_KEY = tt.TICKET_TYPE_KEY GROUP BY 1 ORDER BY revenue DESC",
      "verified_by": "Cortex Analyst",
      "verified_at": 1750000000,
      "use_as_onboarding_question": true
    },
    {
      "name": "weekend_vs_weekday_revenue",
      "question": "How does weekend revenue compare to weekday revenue?",
      "sql": "SELECT CASE WHEN d.IS_WEEKEND THEN ''Weekend'' ELSE ''Weekday'' END AS day_type, SUM(ts.PURCHASE_AMOUNT) AS ticket_revenue, COUNT(ts.SALE_KEY) AS transactions FROM SKI_RESORT.MARTS.FACT_TICKET_SALES ts JOIN SKI_RESORT.MARTS.DIM_DATE d ON ts.PURCHASE_DATE_KEY = d.DATE_KEY GROUP BY 1 ORDER BY ticket_revenue DESC",
      "verified_by": "Cortex Analyst",
      "verified_at": 1750000000,
      "use_as_onboarding_question": false
    },
    {
      "name": "visits_by_season",
      "question": "What is total attendance by ski season?",
      "sql": "SELECT d.SKI_SEASON, COUNT(pu.USAGE_KEY) AS total_visits, COUNT(DISTINCT pu.CUSTOMER_KEY) AS unique_visitors FROM SKI_RESORT.MARTS.FACT_PASS_USAGE pu JOIN SKI_RESORT.MARTS.DIM_DATE d ON pu.DATE_KEY = d.DATE_KEY GROUP BY 1 ORDER BY 1 DESC",
      "verified_by": "Cortex Analyst",
      "verified_at": 1750000000,
      "use_as_onboarding_question": true
    }
  ]
}
');

-- Verify
SHOW SEMANTIC VIEWS LIKE 'SEM_COWORK_RESORT' IN SCHEMA SKI_RESORT.SEMANTIC;
