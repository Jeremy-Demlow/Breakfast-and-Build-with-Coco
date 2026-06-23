CoCo Demo — Alpine Peaks Resort — 20 Minutes
==============================================

OVERVIEW
--------
A customer-facing demo showcasing CoCo across four surfaces: Snowsight, CLI, Desktop, and CoWork. The narrative moves from discovery -> building -> deploying -> business handoff to emphasize that CoCo doesn't just answer questions — it builds production assets.

Database:   SKI_RESORT
Account:    SFSENORTHAMERICA-BADAMS_AWS
Warehouse:  ADHOC_WH
Role:       DATA_ENGINEER


PRE-DEMO CHECKLIST (10 min before)
-----------------------------------
Step  Script                              Verify
----  ----------------------------------  -----------------------------------------------
1     01_pre_setup_semantic_view.sql       SHOW SEMANTIC VIEWS IN SKI_RESORT.SEMANTIC shows SEM_COWORK_RESORT
2     02_pre_setup_cowork_agent.sql        SHOW AGENTS IN SNOWFLAKE_INTELLIGENCE.AGENTS shows SKI_RESORT_COWORK_AGENT
3     03_pre_inject_pipeline_failure.sql   Query returns 8 NULL customer_id rows
4     05_deploy_streamlit.sql (optional)   Streamlit visible in Snowsight
5     Open all four surfaces               Snowsight, CoCo Desktop, Terminal, CoWork — all logged in

Why these are pre-built (talk track): "The semantic view and agent are each a single DDL statement — I created them in about 30 seconds. I set them up ahead of time so we can focus on the interactive experience, but let me show you how simple the DDL is."


================================================================================
SEGMENT 1: CoCo in Snowsight — Discovery + Data Quality Issue (4 min)
================================================================================

Goal: Show CoCo embedded in Snowsight discovering a real problem.

STEPS:

1. Open Snowsight -> CoCo pane (right sidebar)

   Talk track: "CoCo lives right inside Snowsight. Same login, same role, same governance. No separate tool to manage."

2. Prompt: What tables are in SKI_RESORT.RAW? Give me a quick overview of the data — I'm especially interested in ticket sales and food & beverage during peak season (November through March).

   Talk track: "I just landed in this database. Instead of clicking through the object browser, I ask CoCo to give me the lay of the land — and I'm scoping to peak season right away."
   Expected: CoCo lists the 27 tables — lift scans, ticket sales, food & beverage, customers, weather, etc. — and highlights the revenue-related ones.

3. Prompt: Are there any data quality issues in LIFT_SCANS? Check for NULL values in key columns like CUSTOMER_ID.

   Talk track: "Now I want to know if anything needs my attention. CoCo queries the table directly."
   Expected: CoCo finds 8 rows with NULL CUSTOMER_ID and reports them.

4. Prompt: When were those bad rows inserted? Show me their details.

   Talk track: "CoCo digs into the data to understand scope — when did this happen, which lifts are affected?"
   Expected: Shows the 8 rows with their SCAN_IDs (SCAN_DQ_FAIL_*), timestamps, and affected lift IDs.

TRANSITION: "So we found a data quality issue — corrupted RFID scans with no customer attached. Let me switch to the terminal and fix it with CoCo CLI — that's where I do my real building."

(Optional)
Show me total ticket and F&B revenue for peak season months (Nov-Mar) compared to shoulder season.


================================================================================
SEGMENT 2: CoCo CLI — Build a Pipeline Fix (6 min)
================================================================================

Goal: Show CoCo as a builder — writing quarantine logic and dynamic tables live.

STEPS:

1. Switch to terminal (CoCo CLI already running)

   Talk track: "Same AI brain, power-user interface. I live in the terminal — and CoCo does too."

2. Prompt: How many rows in SKI_RESORT.RAW.LIFT_SCANS have a NULL CUSTOMER_ID?

   Talk track: "Let me confirm the scope of the issue before I fix it."
   Expected: Returns count of 8 rows.

3. Prompt: Write me a SQL script that: 1) creates a DATA_QUARANTINE table in SKI_RESORT.RAW if it doesn't exist, 2) quarantines the bad rows using OBJECT_CONSTRUCT to capture full row context, 3) deletes them from LIFT_SCANS. Make the quarantine table have columns: quarantine_id, source_table, quarantined_at, reason, row_data (VARIANT).

   Talk track: "Watch this — I'm telling CoCo to write production code. It creates a quarantine table, moves the bad data there for audit, and cleans the source. All in one script."
   Expected: CoCo generates a BEGIN...END block with CREATE TABLE IF NOT EXISTS, INSERT INTO DATA_QUARANTINE, DELETE FROM LIFT_SCANS WHERE CUSTOMER_ID IS NULL.

4. Execute the generated SQL

   Talk track: "Let's run it. The bad rows get quarantined — auditable, traceable — source is clean."
   Expected: SQL executes successfully. NULL rows go to zero, quarantine has 8 rows.

5. Prompt: Now create a Dynamic Table called SKI_RESORT.RAW.DT_DATA_QUALITY_MONITOR that checks ALL tables in SKI_RESORT.RAW for NULL values in their ID columns (anything ending in _ID). It should show the table name, column name, null count, total rows, and null percentage. Refresh every hour.

   Talk track: "Now I want to make sure this never happens again. I'm asking CoCo to build a reusable data quality monitor as a Dynamic Table — it auto-refreshes, zero maintenance."
   Expected: CoCo generates a CREATE DYNAMIC TABLE with UNION ALL across raw tables, NULL percentage calculations.

TRANSITION: "We went from 'something is broken' to 'fixed and monitored' in under 5 minutes. Now let me show you CoCo building something visual — a Streamlit app."


================================================================================
SEGMENT 3: CoCo Desktop — Build a Streamlit App (6 min)
================================================================================

Goal: Show CoCo generating a complete, deployable Streamlit in Snowflake app.

STEPS:

1. Switch to CoCo Desktop

   Talk track: "CoCo Desktop connects to your Snowflake account AND your local filesystem. Perfect for building apps, notebooks, and anything that needs code files."

2. Prompt:
   Build me a Streamlit in Snowflake app for a peak season operations dashboard.
   Pull data from SKI_RESORT.MARTS — combine DT_LIFT_UTILIZATION, FACT_TICKET_SALES, and FACT_FOOD_BEVERAGE. Filter to peak season months (November through March) only. Include:
   - Metric cards at the top: total ticket revenue, total F&B revenue, average lift utilization, lifts exceeding capacity
   - A horizontal bar chart showing peak utilization percentage by lift name
   - A line chart showing daily ticket + F&B revenue over the peak season
   - A table of lifts with utilization over 95%, flagged as capacity exceeded
   Use a ski-themed blue (#1E88E5) for chart colors.

   Talk track: "I'm asking CoCo to build a complete Streamlit app that ties together operations AND revenue. Lifts, tickets, and food — all in one dashboard, scoped to peak season. Watch what comes back."
   Expected: CoCo generates a full Python file (~120 lines) with Snowpark queries across multiple tables, st.metric, st.bar_chart, st.line_chart, proper formatting.

3. Review the generated code

   Talk track: "Look at this — Snowpark session, metric cards, charts, conditional formatting. All correct on the first try because CoCo knows the schema."

4. Deploy it (if time permits, otherwise show pre-deployed backup)

   Option A (live deploy): Ask CoCo: Deploy this as a Streamlit app called LIFT_UTILIZATION_DASHBOARD in SKI_RESORT.SEMANTIC
   Option B (backup): Open the pre-deployed version in Snowsight -> Streamlit

   Talk track (Option B): "I deployed this exact output yesterday — here it is running live in Snowflake. Same code CoCo just generated."

TRANSITION: "So engineers use CoCo to build pipelines and apps. But what about business users who don't write code? That's where CoWork comes in."


================================================================================
SEGMENT 4: Snowflake CoWork — Business User Handoff (4 min)
================================================================================

Goal: Show the non-technical experience — natural language -> charts -> insights.

STEPS:

1. Open CoWork -> Select "Alpine Peaks Resort"

   Talk track: "This is what your business users see. No SQL, no schema knowledge, no code. They just ask questions about the business."

2. Prompt: What is our total ticket and food & beverage revenue during peak season (November through March) this year?

   Talk track: "Watch — it generates a chart automatically. The agent chose a bar chart because it's a comparison question."
   Expected: Auto-generated bar chart showing ticket revenue vs F&B revenue for Nov-Mar.

3. Prompt: Which month during peak season had the highest combined revenue, and what was the weather like?

   Talk track: "Follow-up questions maintain context. And notice it's pulling from BOTH the revenue tables and the weather data — multi-tool query, one answer."
   Expected: Identifies the top revenue month and correlates with snow conditions and attendance.

4. Prompt: What does our safety policy say about maximum lift capacity during high winds?

   Talk track: "This is where it gets powerful — the agent combines STRUCTURED data from our fact tables with UNSTRUCTURED policy documents via Cortex Search. One question, two data types, one answer."
   Expected: Pulls relevant content from RESORT_DOCUMENTS about safety procedures.

5. Point out citations

   Talk track: "See these citations? Every answer traces back to the source query or document. Governed, auditable, same RBAC as Snowflake. Your security team will love this."


================================================================================
CLOSING (30 seconds)
================================================================================

Talk track: "In 20 minutes we went from discovering a data quality issue to fixing it, building a monitoring dashboard, deploying a Streamlit app, and handing insights to business users — all with the same AI across four surfaces. That's CoCo."


================================================================================
RECOVERY OPTIONS
================================================================================

If this happens...                     Do this...
-------------------------------------  -------------------------------------------
Snowsight CoCo is slow                 Skip prompt 2, go straight to "Are there DQ issues?"
CLI procedure generation is verbose    Say "Just show me the key SQL" and move on
Streamlit live gen takes >90s          Switch to pre-deployed backup: "Here's what that prompt produced"
CoWork agent doesn't respond           Fall back to the existing SKI_RESORT_AGENT in SEMANTIC schema
Pipeline failure already resolved      Re-run 03_pre_inject_pipeline_failure.sql in background
Semantic view creation fails           Show the existing SEM_REVENUE view and explain it


================================================================================
DEMO CLEANUP (after demo)
================================================================================

Run 06_teardown_demo_only.sql — this removes everything CoCo "built live" while keeping the pre-setup objects (semantic view + agent) intact for the next run.

Then re-run 03_pre_inject_pipeline_failure.sql before the next demo.

To fully remove all demo objects (including pre-setup):

    DROP SEMANTIC VIEW IF EXISTS SKI_RESORT.SEMANTIC.SEM_COWORK_RESORT;
    DROP AGENT IF EXISTS SNOWFLAKE_INTELLIGENCE.AGENTS.SKI_RESORT_COWORK_AGENT;


================================================================================
KEY MESSAGES TO LAND
================================================================================

Theme                  One-liner
---------------------  -------------------------------------------------------
CoCo builds            "It doesn't just answer questions — it writes procedures, dynamic tables, and apps."
Four surfaces, one     "Terminal for engineers, Desktop for developers, Snowsight
  brain                 for analysts, CoWork for business users."
Governance built in    "Every interaction respects your roles, policies, and audit trail. Nothing leaves Snowflake."
Pattern-aware          "CoCo reads your existing code and follows your conventions. It's not starting from scratch."
Zero data movement     "Compute, AI, and apps all run where the data lives. No ETL to a separate AI tool."
