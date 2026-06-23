/*=============================================================================
  SKI_RESORT CoCo Demo — Pre-Setup: CoWork Agent

  Purpose: Creates a Cortex Agent that powers the Snowflake CoWork experience.
           Wires together the semantic view (structured data) and Cortex Search
           (unstructured resort documents — safety guides, FAQs, operations).

  IMPORTANT: The agent MUST be created in SNOWFLAKE_INTELLIGENCE.AGENTS for it
             to appear in the CoWork agent picker.

  Run this AFTER 01_pre_setup_semantic_view.sql.
  Requires: SNOWFLAKE_INTELLIGENCE_ADMIN role (or a role with CREATE AGENT on
            the SNOWFLAKE_INTELLIGENCE.AGENTS schema).

  Talk track: "This agent combines structured analytics with our resort knowledge
              base. Business users ask questions in plain English — it figures out
              whether to query the data warehouse or search the policy docs."
=============================================================================*/

USE ROLE SNOWFLAKE_INTELLIGENCE_ADMIN;
USE DATABASE SNOWFLAKE_INTELLIGENCE;
USE SCHEMA AGENTS;
USE WAREHOUSE ADHOC_WH;

-- Create the agent in the CoWork-visible schema
CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.SKI_RESORT_COWORK_AGENT
  COMMENT = 'Alpine Peaks Resort analytics agent for CoWork — revenue, attendance, and resort policies'
  PROFILE = '{"display_name": "Alpine Peaks Resort", "color": "blue"}'
  FROM SPECIFICATION
  $$
  models:
    orchestration: auto

  orchestration:
    budget:
      seconds: 120
      tokens: 100000

  instructions:
    response: "Always provide clear, concise answers. Format revenue with $ and commas. When showing trends, use charts. Suggest follow-up questions."
    orchestration: |
      You are the Alpine Peaks Resort analytics assistant. You help resort executives,
      managers, and guest services staff understand their business through data.

      GUIDELINES:
      - Always provide clear, concise answers with context
      - When showing revenue or financial data, format numbers with dollar signs and commas
      - When comparing time periods, call out the direction of change (up/down) and percentage
      - If the user asks about policies, safety procedures, or FAQs, search the resort docs
      - Proactively suggest related follow-up questions
      - Use charts when showing trends or comparisons

      CONTEXT:
      - Alpine Peaks is a ski resort with 18 lifts across 4 difficulty levels
      - Revenue streams: ticket sales, equipment rentals, food & beverage
      - Ticket categories: Season Pass, Multi-Day Pass, Day Ticket, Half Day, Group
      - Customer segments: Families, Weekend Warriors, Powder Chasers, Beginners, Seniors
      - Data covers the 2020-2021 through 2025-2026 ski seasons
      - Purchase channels: online, window, kiosk
    sample_questions:
      - question: "What is our total revenue by stream this season?"
      - question: "How does weekend attendance compare to weekday?"
      - question: "What does our safety policy say about avalanche procedures?"

  tools:
    - tool_spec:
        type: cortex_analyst_text_to_sql
        name: resort_analytics
        description: "Query structured Alpine Peaks Resort data covering ticket sales, equipment rentals, food & beverage revenue, and daily attendance across all seasons and customer segments"
    - tool_spec:
        type: cortex_search
        name: resort_documents
        description: "Search resort policy documents, safety guides, operational checklists, and FAQs. Use for questions about rules, procedures, pricing policies, or 'what does our policy say about X'"

  tool_resources:
    resort_analytics:
      semantic_view: "SKI_RESORT.SEMANTIC.SEM_COWORK_RESORT"
      execution_environment:
        type: warehouse
        warehouse: "ADHOC_WH"
    resort_documents:
      name: "SKI_RESORT.RAW.RESORT_DOCS_SEARCH"
      max_results: 3
      title_column: "TITLE"
      id_column: "DOC_ID"
  $$;

-- ============================================================
-- GRANTS: Make the agent visible in CoWork for all roles
-- ============================================================

-- Agent visibility
GRANT USAGE ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.SKI_RESORT_COWORK_AGENT TO ROLE PUBLIC;

-- Underlying data access (semantic view + Cortex Search)
USE ROLE DATA_ENGINEER;
GRANT USAGE ON DATABASE SKI_RESORT TO ROLE PUBLIC;
GRANT USAGE ON SCHEMA SKI_RESORT.SEMANTIC TO ROLE PUBLIC;
GRANT USAGE ON SCHEMA SKI_RESORT.MARTS TO ROLE PUBLIC;
GRANT USAGE ON SCHEMA SKI_RESORT.RAW TO ROLE PUBLIC;
GRANT SELECT ON SEMANTIC VIEW SKI_RESORT.SEMANTIC.SEM_COWORK_RESORT TO ROLE PUBLIC;
GRANT SELECT ON ALL TABLES IN SCHEMA SKI_RESORT.MARTS TO ROLE PUBLIC;
GRANT USAGE ON CORTEX SEARCH SERVICE SKI_RESORT.RAW.RESORT_DOCS_SEARCH TO ROLE PUBLIC;

-- Verify
SHOW AGENTS IN SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS;
SHOW GRANTS ON AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.SKI_RESORT_COWORK_AGENT;
