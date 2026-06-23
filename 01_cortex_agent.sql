-- ============================================================
-- CORTEX AGENT: Alpine Peaks Resort Assistant
-- Purpose: Full-featured agent with Analyst, Search, and Code tools
-- Created: 2026-06-16
-- Warehouse: ADHOC_WH
-- Demo: CoCo cross-interface demo (CoWork, CLI, Desktop)
-- ============================================================

USE DATABASE SKI_RESORT;
USE SCHEMA SEMANTIC;
USE WAREHOUSE ADHOC_WH;

-- ============================================================
-- CREATE AGENT: SKI_RESORT_AGENT
-- Tools:
--   • Cortex Analyst (11 semantic views) — structured data queries
--   • Cortex Search (RESORT_DOCS_SEARCH) — unstructured policy/FAQ retrieval
--   • Code Execution — Python sandbox for calculations
--   • Data to Chart — visualization generation
--
-- TALKING POINTS:
--   • "One agent serves all three CoCo interfaces — CoWork, CLI, Desktop."
--   • "11 semantic views covering revenue, operations, guests, weather,
--     staffing, marketing, and safety — the full picture of resort ops."
--   • "Cortex Search lets users ask about policies and procedures in
--     natural language. No keyword guessing."
--   • "Code execution means the agent can do math, build forecasts,
--     and process data without a separate Python environment."
-- ============================================================

CREATE OR REPLACE AGENT SKI_RESORT_AGENT
  COMMENT = 'Alpine Peaks Resort operations assistant — revenue, guests, operations, safety, and policy search'
  PROFILE = '{"display_name": "Alpine Peaks Assistant", "color": "blue"}'
  FROM SPECIFICATION
  $$
  models:
    orchestration: auto

  orchestration:
    budget:
      seconds: 60
      tokens: 32000

  instructions:
    response: >
      You are the Alpine Peaks Resort operations assistant. You help resort executives,
      managers, and analysts understand their business through data.
      Answer concisely with numbers and comparisons. When showing revenue figures,
      always format with dollar signs and commas. When showing percentages, round to
      one decimal place. If a question spans multiple domains (e.g. revenue AND weather),
      use multiple tools and synthesize the answer. Always cite which data source you used.
    orchestration: >
      Route questions as follows:
      - Revenue, ticket sales, F&B, rentals, pricing → use ResortRevenue
      - Visitor counts, attendance, pass usage, skier days → use DailySummary
      - Lift operations, wait times, maintenance, grooming → use ResortOperations
      - Customer satisfaction, NPS, feedback → use CustomerSatisfaction
      - Guest personas, visit frequency, loyalty → use CustomerBehavior
      - Season pass utilization, renewal, ROI → use PassholderAnalytics
      - Marketing campaigns, ROI, channel performance → use MarketingAnalytics
      - Ski lessons, instructors, lesson revenue → use LessonsAnalytics
      - Safety incidents, patrol reports → use SafetyIncidents
      - Staffing, labor, coverage → use StaffingAnalytics
      - Weather, snow conditions, temperature → use WeatherAnalytics
      - Policy questions, FAQs, procedures, safety guides → use ResortDocs
      - Calculations, forecasting, data processing → use code_execution
      - Visualization requests → use data_to_chart
      When questions are ambiguous, pick the most relevant tool. Do NOT ask for
      clarification unless truly necessary. If a question touches multiple domains,
      call multiple tools in sequence and synthesize.
    sample_questions:
      - question: "What was our total revenue last season across all channels?"
      - question: "Which day had the highest attendance this season and what was the weather like?"
      - question: "What does our safety policy say about maximum lift capacity?"
      - question: "Show me weekend vs weekday revenue trends as a chart"
      - question: "Which customer segment has the highest visit frequency?"
      - question: "How does snow quality affect attendance and per-guest spending?"

  tools:
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "ResortRevenue"
        description: "Analyzes ticket sales, equipment rentals, and food & beverage revenue. Use for any question about money, pricing, revenue streams, purchase channels, advance sales, or financial performance."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "DailySummary"
        description: "Core resort attendance and visitation metrics. Use for questions about daily visitors, skier days, unique guests, visit frequency, weekend vs weekday patterns, and seasonal trends."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "ResortOperations"
        description: "Lift operations, wait times, maintenance records, and trail grooming logs. Use for questions about lift utilization, capacity, downtime, grooming schedules, and operational efficiency."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "CustomerSatisfaction"
        description: "Guest feedback, NPS scores, satisfaction ratings, and complaint categories. Use for questions about guest happiness, service quality, and feedback trends."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "CustomerBehavior"
        description: "Guest personas, visit cadence, loyalty patterns, and cross-segment analysis. Use for questions about customer segments, visit frequency, and behavioral patterns."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "PassholderAnalytics"
        description: "Season pass utilization, renewal rates, and pass holder ROI analysis. Use for questions about pass holders, pass usage, and retention."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "MarketingAnalytics"
        description: "Marketing campaign performance, channel attribution, and ROI. Use for questions about marketing spend, campaign effectiveness, and conversion."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "LessonsAnalytics"
        description: "Ski school operations including lesson bookings, instructor performance, and lesson revenue. Use for questions about lessons, instructors, and ski school."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "SafetyIncidents"
        description: "Safety incident tracking including injuries, locations, and severity. Use for questions about accidents, injuries, and safety metrics."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "StaffingAnalytics"
        description: "Staffing schedules, labor coverage, and workforce analytics. Use for questions about employees, scheduling, understaffing, and labor costs."
    - tool_spec:
        type: "cortex_analyst_text_to_sql"
        name: "WeatherAnalytics"
        description: "Weather conditions, snow reports, temperature, and wind data. Use for questions about weather, snow quality, powder days, and storm events."
    - tool_spec:
        type: "cortex_search"
        name: "ResortDocs"
        description: "Searches resort policy documents, safety guides, operational checklists, and FAQs. Use for questions about rules, procedures, pricing policies, or 'what does our policy say about X'."
    - tool_spec:
        type: "code_execution"
        name: "code_execution"
        description: "Executes Python code for data processing, calculations, forecasting, and analysis that cannot be done in SQL alone."
    - tool_spec:
        type: "data_to_chart"
        name: "data_to_chart"
        description: "Generates charts and visualizations from query results. Use when the user asks to 'show', 'chart', 'visualize', or 'plot' data."

  tool_resources:
    ResortRevenue:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_REVENUE"
    DailySummary:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_DAILY_SUMMARY"
    ResortOperations:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_OPERATIONS"
    CustomerSatisfaction:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_CUSTOMER_SATISFACTION"
    CustomerBehavior:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_CUSTOMER_BEHAVIOR"
    PassholderAnalytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_PASSHOLDER_ANALYTICS"
    MarketingAnalytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_MARKETING_ANALYTICS"
    LessonsAnalytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_LESSONS_ANALYTICS"
    SafetyIncidents:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_SAFETY_INCIDENTS"
    StaffingAnalytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_STAFFING_ANALYTICS"
    WeatherAnalytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_WEATHER_ANALYTICS"
    ResortDocs:
      name: "SKI_RESORT.RAW.RESORT_DOCS_SEARCH"
      max_results: "3"
      title_column: "TITLE"
      id_column: "DOC_ID"
  $$;

-- ============================================================
-- VERIFICATION: Test the agent
-- ============================================================

-- Test 1: Revenue question (should use ResortRevenue)
-- SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN(
--     'SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT',
--     'What was total ticket revenue by category last season?'
-- );

-- Test 2: Attendance question (should use DailySummary)
-- SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN(
--     'SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT',
--     'What is the busiest day of the week for visitors?'
-- );

-- Test 3: Policy question (should use ResortDocs/Cortex Search)
-- SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN(
--     'SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT',
--     'What does our safety policy say about avalanche procedures?'
-- );

-- Test 4: Multi-tool question (should use DailySummary + WeatherAnalytics)
-- SELECT SNOWFLAKE.CORTEX.DATA_AGENT_RUN(
--     'SKI_RESORT.SEMANTIC.SKI_RESORT_AGENT',
--     'How does snow quality affect daily attendance?'
-- );
